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

const COMBAT_TACTICAL: String = "res://Scenes/Battle/combat_tactical.tscn"
## LA FENÊTRE D'UN COUP : c'est la scène que l'écran ouvre lui-même (voir `CombatTactique._ouvrir_la_fenetre_du_coup`), donc
## celle dont le duel parle. Un essai qui prendrait une autre scène ne dirait rien du jeu.
const POPUP_DU_COUP: String = "res://Scenes/Battle/popup_du_coup.tscn"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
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


## Pose le système et le mode d'un essai de la fenêtre d'un coup, SANS contaminer la configuration en
## cache : `ConfigurationPartie.charger` rend toujours la même ressource, donc on travaille sur une copie.
func _configurer_pour_la_fenetre_du_coup(systeme: int, mode: int) -> void:
	var copie := ConfigurationPartie.get_active().duplicate() as ConfigurationPartie
	ConfigurationPartie.active = copie
	copie.mode_de_combat = mode
	GameState.systeme_de_regles = systeme


## Pose les deux conditions auxquelles la fenêtre d'un coup est réservée : le SYSTÈME SRPG et le MODE
## STRATÉGIQUE (voir `CombatTactique._ouvrir_la_fenetre_du_coup`).
func _preparer_la_fenetre_srpg_strategique() -> void:
	_configurer_pour_la_fenetre_du_coup(
		GameConstants.SystemeRegles.SRPG, GameConstants.ModeDeCombat.STRATEGIQUE
	)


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
	# ⭐⭐⭐ UNE GRAINE FIXE, ET C'EST TOUT CE QUI MANQUAIT POUR QUE CES ESSAIS SOIENT DÉTERMINISTES (16 déc. 2026) :
	# le déploiement MÉLANGE ses cases au hasard (`DeploiementTactique.placer`), donc la troupe et les monstres ne
	# tombaient jamais aux mêmes endroits d'un montage à l'autre — et trois essais rougissaient ou verdissaient sur
	# un code IDENTIQUE (les étiquettes superposées, l'aperçu du mur rogné, le clic une case à côté). ⚠️ On la pose
	# AVANT l'add_child, donc avant le _ready de l'écran : après, le déploiement est déjà fait et la graine ne sert
	# plus à rien. Et c'est bien une GRAINE, pas la fin du hasard : le jeu, lui, continue de tirer (0 par défaut).
	ecran.graine_du_deploiement = 20261216
	add_child(ecran)
	return ecran


## ⭐⭐⭐ UNE ZONE SE LANCE À SA PORTÉE, ET 0 VEUT DIRE « SUR LE LANCEUR » (16 déc. 2026, retour de l'auteur :
## « même avec une portée de 0 le pouvoir me permet de sélectionner une zone dans la portée de l'arme portée »).
## Sa fiche de capacité le dit pourtant noir sur blanc : « la portée de lancement est range_squares […] et 0 de
## portée veut dire la zone se pose sur le lanceur ». Le repli sur la bande `portee` transformait ce 0 en 1.
##
## ⚠️ LA SECONDE VÉRIFICATION EST LÀ POUR ÇA : une ATTAQUE (forme SINGLE) doit continuer de lire sa bande de portée,
## donc l'allonge de l'arme. Sans elle, on pourrait « réparer » la zone en cassant les attaques sans le voir.
func test_une_zone_de_portee_zero_se_pose_sur_le_lanceur() -> void:
	_debut("Une zone de portée 0 se pose sur le lanceur, pas dans l'allonge de l'arme")

	var ecran: Variant = _une_partie()

	var zone := FicheCapacite.new()
	zone.nom = "Zone de l'essai"
	zone.forme_de_zone = GameConstants.FormeDeZone.BURST
	zone.taille_de_zone = 1
	# La bande dit LONG : si le repli existe encore, c'est elle qu'il lit, et l'essai rougit. C'est exactement la
	# question de l'auteur — « la portée de l'arme », c'est-à-dire une bande qui n'a rien à dire ici.
	zone.range_squares = 0
	zone.portee = GameConstants.Distance.LONG
	_egal(ecran._portee_d_un_pouvoir(zone), 0, "Une zone de portée 0 se lance à 0 : sur le lanceur")

	var attaque := FicheCapacite.new()
	attaque.nom = "Attaque de l'essai"
	attaque.range_squares = 0
	attaque.portee = GameConstants.Distance.LONG
	_egal(
		ecran._portee_d_un_pouvoir(attaque), int(GameConstants.Distance.LONG),
		"…tandis qu'une attaque sans forme garde sa bande de portée, comme avant"
	)

	ecran.queue_free()
	_fin("Une zone de portée 0 se pose sur le lanceur, pas dans l'allonge de l'arme")


## ⭐⭐⭐ UN POUVOIR SERVI PAR UN OBJET SE LANCE À LA PORTÉE DE CET OBJET (16 déc. 2026, demande de l'auteur :
## « prendre en compte le range également dans les items pour la distance d'attaque »). C'est l'OBJET qu'on jette,
## donc c'est lui qui porte la distance — et `FicheItem.portee` est écrit exactement pour ça.
##
## ⚠️ LA SECONDE VÉRIFICATION EST LA PLUS IMPORTANTE DES DEUX : la règle du zéro doit survivre. Un objet à 1 — le
## défaut, « mêlée » — ne dit rien de plus que la capacité, qui parle alors comme avant. Sans cette face, on
## pourrait « réparer » les objets jetables en écrasant la portée de TOUS les pouvoirs, y compris ceux qu'un anneau
## ou un parchemin sert sans allonge.
##
## ⚠️ ET LE REÇU : cette assertion rougirait sur l'ancien code, qui ne lisait que la capacité et rendait donc 3 au
## lieu de 6 — le cas de l'objet à 6 est celui qui prouve la règle, et il n'existait pas avant elle.
func test_un_pouvoir_servi_par_un_objet_se_lance_a_la_portee_de_l_objet() -> void:
	_debut("Un pouvoir servi par un objet se lance à la portée de l'objet")

	var ecran: Variant = _une_partie()

	var cap := FicheCapacite.new()
	cap.nom = "Pouvoir de l'essai"
	cap.range_squares = 3
	cap.portee = GameConstants.Distance.CLOSE

	var objet := FicheItem.new()
	objet.nom = "Objet de l'essai"
	objet.portee = 6

	ecran.pouvoir_choisi = { "capacite": cap, "objet": objet }
	_egal(ecran._portee_du_pouvoir_choisi(), 6, "C'est l'OBJET qui porte la distance, et elle l'emporte")

	objet.portee = 1
	_egal(
		ecran._portee_du_pouvoir_choisi(), 3,
		"…tandis qu'un objet muet (portée 1, le défaut) laisse la capacité décider"
	)

	# ⭐⭐⭐ LES CASES L'EMPORTENT SUR LA BANDE (16 déc. 2026, le boomerang de l'auteur : « une portée de 6 en mode
	# tactique mais prend toujours la valeur du combat classique, long = 3 »). C'est EXACTEMENT son objet : une bande
	# de 3 (le combat classique) et 6 CASES (la grille). Sur une grille, c'est la case qui compte — la bande ne parle
	# qu'à défaut, quand l'objet ne dit rien en cases.
	objet.portee = int(GameConstants.Distance.LONG)
	objet.range_squares = 6
	_egal(
		ecran._portee_du_pouvoir_choisi(), 6,
		"Un objet qui déclare des cases porte en cases, et pas à la bande du combat classique"
	)

	# …et s'il ne dit RIEN en cases, la bande reprend la main : le repli existe toujours.
	objet.range_squares = 0
	_egal(
		ecran._portee_du_pouvoir_choisi(), int(GameConstants.Distance.LONG),
		"…tandis qu'un objet muet en cases retombe sur sa bande, comme avant"
	)

	ecran.queue_free()
	_fin("Un pouvoir servi par un objet se lance à la portée de l'objet")


## ⭐⭐⭐ LA ZONE DE MENACE D'UN ADVERSAIRE AU SURVOL (16 déc. 2026, troisième demande de l'auteur) : « ajouter la
## zone de menace d'un ennemi au survol — vert pour son déplacement, jaune pour la portée de sa plus grande
## attaque/capacité — seulement quand on survole sans avoir armé d'option ».
##
## ⚠️⚠️ LES VÉRIFICATIONS PORTENT SUR LE MÉCANISME, PAS SUR LA DONNÉE : le vert se compare à ce que LA RÈGLE rend
## (plateau.cases_accessibles, la même fonction que le bleu du héros), et le jaune se MESURE — chaque case à une
## distance que la portée annoncée permet. Aucune liste recopiée, aucun chiffre en dur : le jour où l'auteur change
## une portée ou une arme, cet essai continue de dire la vérité.
##
## ⚠️ ET LA FACE QUI COMPTE AUTANT QUE L'AUTRE : une option armée ÉTEINT la nappe. C'est cette face-là qu'une
## mutation du garde fait rougir, et c'est elle qui empêche le vert fantôme de rester sous une attaque en cours.
func test_la_portee_effective_d_une_capacite_compte_sa_zone() -> void:
	_debut("La portée d'une capacité compte sa zone : range + 0.5*zone, la zone seule pour un cône ou un blast")

	# ⚠️⚠️ LA RÈGLE EST DE L'AUTEUR, mot pour mot (17 déc. 2026) : « on prend le range + 0.5*zone pour une attaque
	# de zone en général sauf pour un cone/blast où on prend la zone et range = 0 ». L'essai MONTE donc ses propres
	# capacités et interroge la règle — il ne recopie aucun chiffre du catalogue.
	var simple := FicheCapacite.new()
	simple.nom = "Attaque simple"
	simple.forme_de_zone = GameConstants.FormeDeZone.SINGLE
	simple.range_squares = 2
	_egal(
		ReglesTactiques.portee_effective_d_une_capacite(simple),
		2,
		"Une attaque simple porte à sa portée, sans plus"
	)

	var posee := FicheCapacite.new()
	posee.nom = "Zone posée"
	posee.forme_de_zone = GameConstants.FormeDeZone.BURST
	posee.range_squares = 3
	posee.taille_de_zone = 4
	_egal(
		ReglesTactiques.portee_effective_d_une_capacite(posee),
		3 + int(4 * 0.5),
		"⭐⭐ Une zone posée déborde de la moitié de son côté (range + 0.5*zone)"
	)

	var cone := FicheCapacite.new()
	cone.nom = "Cône"
	cone.forme_de_zone = GameConstants.FormeDeZone.CONE
	cone.range_squares = 1
	cone.taille_de_zone = 5
	_egal(
		ReglesTactiques.portee_effective_d_une_capacite(cone),
		5,
		"⭐⭐ Un cône part du lanceur : c'est SA LONGUEUR qui compte, pas sa portée de visée"
	)

	for forme in [GameConstants.FormeDeZone.LINE, GameConstants.FormeDeZone.BLAST]:
		var directionnelle := FicheCapacite.new()
		directionnelle.nom = "Directionnelle"
		directionnelle.forme_de_zone = forme
		directionnelle.range_squares = 1
		directionnelle.taille_de_zone = 3
		_egal(
			ReglesTactiques.portee_effective_d_une_capacite(directionnelle),
			3,
			"⭐⭐ …et c'est vrai de toutes les formes directionnelles (%s)" % GameConstants.FormeDeZone.find_key(forme)
		)

	_egal(
		ReglesTactiques.portee_effective_d_une_capacite(null),
		0,
		"Sans capacité, aucune portée"
	)

	_fin("La portée d'une capacité compte sa zone : range + 0.5*zone, la zone seule pour un cône ou un blast")


func test_la_zone_de_menace_d_un_ennemi_se_montre_au_survol() -> void:
	_debut("La zone de menace d'un ennemi se montre au survol, et se tait dès qu'une option est armée")

	var ecran: Variant = _une_partie()
	_au_tour_de(ecran, ecran.equipe[0])

	# ⚠️ L'ADVERSAIRE SE CHERCHE PAR LE CAMP, JAMAIS PAR UN NOM NI UN INDEX : c'est ce que la règle fait, et un
	# essai qui prendrait « le deuxième » tomberait le jour où le déploiement change d'ordre.
	var ennemi: FicheEntite = null
	for combattant in ecran.plateaux_occupants():
		if not ecran.equipe.has(combattant) and combattant.est_vivant():
			ennemi = combattant
			break
	_verifier(ennemi != null, "L'essai a un adversaire posé, sans quoi il ne prouverait rien")

	var ou: Vector2i = ecran.plateau.origine_de(ennemi)
	ecran.case_survolee = ou

	var menace: Dictionary = ecran._la_menace_survolee()
	_verifier(not menace.is_empty(), "Rien d'armé, la souris sur un adversaire : sa menace se montre")
	if menace.is_empty():
		ecran.queue_free()
		_fin("La zone de menace d'un ennemi se montre au survol, et se tait dès qu'une option est armée")
		return

	# LE VERT : ce que la RÈGLE donne à cet adversaire, et rien d'autre.
	var attendu: Array = ecran.plateau.cases_accessibles(
		ou, ReglesTactiques.points_de_mouvement(ennemi), [] as Array[Vector2i], ennemi
	).keys()
	var vu: Array = menace["deplacement"].duplicate()
	attendu.sort()
	vu.sort()
	_egal(vu, attendu, "Le vert est exactement ce que la RÈGLE donne à cet adversaire")

	# LE JAUNE : mesuré case par case, jamais comparé à une liste écrite d'avance.
	var portee: int = ecran._la_plus_grande_portee_de(ennemi)
	var son_arme: int = ecran._portee_de(ennemi)
	_verifier(
		portee >= son_arme,
		"Sa plus grande portée ne peut pas être plus courte que son arme (annoncée %d, arme %d)" % [portee, son_arme]
	)
	var jaune: Array = menace["portee"]
	_verifier(not jaune.is_empty(), "Le jaune dit quelque chose de sa menace")

	# ⭐⭐⭐ LE JAUNE EST SA ZONE DE MENACE (17 déc. 2026, demande de l'auteur) : DÉPLACEMENT À FOND, PUIS la plus
	# grande attaque. Chaque case jaune doit donc se trouver à portée d'une case OÙ IL PEUT S'ARRÊTER — jamais
	# depuis sa case de départ ni depuis un point du trajet, parce qu'une créature s'arrête pour frapper.
	var arrets: Array = menace["deplacement"]
	for case_visee in jaune:
		var atteignable: bool = arrets.has(case_visee)
		for arret in arrets:
			if atteignable:
				break
			var ecart: int = ecran.plateau.distance_des_corps(
				arret, ecran.plateau.taille_de(ennemi), case_visee, Vector2i(1, 1)
			)
			if ecart >= 1 and ecart <= portee:
				atteignable = true
		_verifier(
			atteignable,
			"Chaque case du jaune part d'une case d'arrêt (portée %d)" % portee
		)

	# ⭐⭐ « LE JAUNE VIENT EN SUPPLÉMENT DU VERT » : il le contient, et il DÉBORDE — sinon il ne montrerait rien de
	# plus que le vert, et la nappe ne répondrait pas à la question posée.
	for case_verte in arrets:
		_verifier(jaune.has(case_verte), "⭐⭐ Le jaune contient le vert : c'est un supplément, pas un remplacement")
	var deborde := false
	for case_visee in jaune:
		if not arrets.has(case_visee):
			deborde = true
			break
	_verifier(deborde, "⭐⭐ …et il déborde du vert, sans quoi il n'apprendrait rien")

	# ARMÉE, L'OPTION LA FAIT TAIRE.
	ecran.attaque_armee = true
	_verifier(
		ecran._la_menace_survolee().is_empty(),
		"« Attaquer » armé : elle se tait, place à ce que le joueur s'apprête à faire"
	)
	ecran.attaque_armee = false
	ecran.pouvoir_choisi = {
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_zone(GameConstants.FormeDeZone.WALL, 3),
		"objet": null,
		"utilisable": true,
	}
	_verifier(ecran._la_menace_survolee().is_empty(), "Un pouvoir choisi : elle se tait aussi")
	ecran.pouvoir_choisi = {}

	# ⭐⭐⭐ ELLE PARLE AUSSI D'UN ALLIÉ, MAIS JAMAIS DE L'UNITÉ ACTIVE (17 déc. 2026, retour de l'auteur : « mes
	# héros n'ont pas de zone de menace dessinée (mineur) »). Elle se taisait sur TOUT le camp de l'unité active : au
	# tour d'un héros, on ne pouvait donc pas lire ce qu'un AUTRE héros pouvait atteindre ce tour-ci — or c'est la
	# question qu'on se pose en préparant son tour. ⚠️ L'UNITÉ ACTIVE garde son silence : elle a déjà sa nappe et son
	# bleu sous la souris, et sa propre menace doublerait les deux.
	ecran.case_survolee = ecran.plateau.origine_de(ecran.equipe[0])
	_verifier(
		ecran._la_menace_survolee().is_empty(),
		"Survoler l'unité active ne montre rien : elle a déjà son bleu et sa nappe"
	)
	var un_autre_heros: FicheEntite = null
	for candidat: FicheEntite in ecran.equipe:
		if candidat != ecran.equipe[0] and candidat.est_vivant():
			un_autre_heros = candidat
			break
	_verifier(un_autre_heros != null, "L'essai a un second héros, sans quoi l'alliance ne prouverait rien")
	if un_autre_heros != null:
		ecran.case_survolee = ecran.plateau.origine_de(un_autre_heros)
		var sienne: Dictionary = ecran._la_menace_survolee()
		_verifier(not sienne.is_empty(), "Survoler un AUTRE héros montre sa menace, comme pour un adversaire")
		# ⚠️ ET C'EST LA RÈGLE QUI LA DONNE, jamais une liste écrite d'avance : le vert est exactement ce que
		# `cases_accessibles` accorde à ce héros-là.
		var ses_arrets: Array = ecran.plateau.cases_accessibles(
			ecran.plateau.origine_de(un_autre_heros),
			ReglesTactiques.points_de_mouvement(un_autre_heros),
			[] as Array[Vector2i], un_autre_heros
		).keys()
		var son_vert: Array = sienne.get("deplacement", []).duplicate()
		ses_arrets.sort()
		son_vert.sort()
		_egal(son_vert, ses_arrets, "…et ce vert est exactement son déplacement, lu sur la règle")
	ecran.case_survolee = Vector2i(-1, -1)
	_verifier(ecran._la_menace_survolee().is_empty(), "Hors du plateau, rien non plus")

	ecran.queue_free()
	_fin("La zone de menace d'un ennemi se montre au survol, et se tait dès qu'une option est armée")


## ⭐⭐⭐ LA MENACE DU HÉROS ACTIF (17 déc. 2026, demande de l'auteur : « pour le héros ACTIF en cours on peut afficher
## en plus de son déplacement ses cases potentielles de menaces ? Ca peut aider à juger lors de son déplacement où on se
## met »).
##
## ⭐ ELLE NE PEINT QUE LE JAUNE : son vert est déjà son déplacement bleu, et le repeindre n'apprendrait rien. ⭐⭐ ET
## C'EST LA MÊME RÈGLE QUE LA MENACE D'UN ADVERSAIRE SURVOLÉ — la même fonction, mesurée de la même façon (voir
## `test_la_zone_de_menace_d_un_ennemi_se_montre_au_survol`). Une règle, un essai de chaque côté.
func test_la_menace_du_heros_actif_se_montre_avec_son_deplacement() -> void:
	_debut("Pendant son déplacement, le héros actif montre aussi ses cases de menace")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# Ses cases bleues sont ouvertes : c'est là qu'on juge où se mettre.
	var bleu: Dictionary = ecran.positions_atteignables
	_verifier(not bleu.is_empty(), "Le héros a bien du déplacement à montrer")

	var jaune: Array = ecran._la_menace_de_l_unite_active()
	_verifier(not jaune.is_empty(), "Rien d'armé : sa menace se montre EN PLUS de son déplacement")

	# ⭐ ELLE CONTIENT SON BLEU : on peut toujours frapper d'où l'on s'arrête, donc une menace qui ne contiendrait pas
	# les cases bleues serait absurde.
	for case_bleue in bleu.keys():
		_verifier(jaune.has(case_bleue), "…et elle contient son bleu (la case %s)" % str(case_bleue))

	# ⭐⭐⭐ ET CHAQUE CASE VIENT D'UN ARRÊT, à portée de sa plus grande attaque — jamais d'un point du trajet, et jamais
	# depuis sa case de départ : c'est la règle de toute menace sur ce plateau (voir `_la_zone_de_menace_depuis`).
	var portee: int = ecran._la_plus_grande_portee_de(heros)
	var taille: Vector2i = ecran.plateau.taille_de(heros)
	for case_jaune in jaune:
		var atteignable: bool = bleu.has(case_jaune)
		for arret in bleu.keys():
			if atteignable:
				break
			var ecart: int = ecran.plateau.distance_des_corps(arret, taille, case_jaune, Vector2i(1, 1))
			if ecart >= 1 and ecart <= portee:
				atteignable = true
		_verifier(atteignable, "Chaque case de sa menace part d'une case d'arrêt (portée %d)" % portee)

	# ⭐ ELLE SE TAIT DÈS QU'UNE OPTION EST ARMÉE : c'est alors la nappe jaune du JOUEUR qui parle, et elle dit déjà où
	# il peut frapper depuis sa case.
	ecran.attaque_armee = true
	_verifier(ecran._la_menace_de_l_unite_active().is_empty(),
		"« Attaquer » armé : sa menace personnelle se tait, place à ce que le joueur prépare")
	ecran.attaque_armee = false

	# ⭐⭐ ET ELLE NE PARLE QUE D'UN HÉROS : un monstre n'a pas de « où se mettre » à préparer, son tour se joue seul.
	var ennemi: FicheEntite = null
	for combattant in ecran.plateaux_occupants():
		if not ecran.equipe.has(combattant) and combattant.est_vivant():
			ennemi = combattant
			break
	_verifier(ennemi != null, "L'essai a un adversaire posé, sans quoi le dernier point ne prouverait rien")
	if ennemi != null:
		ecran.unite_active = ennemi
		_verifier(ecran._la_menace_de_l_unite_active().is_empty(),
			"Au tour d'un monstre, cette nappe ne dit rien")

	ecran.queue_free()
	_fin("Pendant son déplacement, le héros actif montre aussi ses cases de menace")


## ⭐⭐⭐ CE QUE LE MODE DE COMBAT CHANGE, ET CE QU'IL NE CHANGE PAS (16 déc. 2026, règle de l'auteur : « les
## pouvoirs doivent exercer leurs effets comme c'était défini dans le combat original ; la seule chose que le mode
## change, ce sont les cibles affectées »).
##
## Côté plateau, les cibles sont donc : ce que la ZONE contient, et que le CIBLAGE DU PLATEAU accepte. C'est ce que
## cet essai épingle, sur les deux ciblages que le plateau n'avait encore jamais exercés :
##   • SELF — un pouvoir sur SOI : même à dix cases, il ne prend que son lanceur (c'est le seul cas où la distance
##     ne compte pas, sans quoi un soin sur soi serait toujours hors de portée) ;
##   • ALL_ALLY — un soin de camp : il prend les ALLIÉS, et jamais un adversaire, même à portée.
##
## ⚠️ LA RÈGLE EST LUE, PAS RECOPIÉE : les listes viennent de `_cibles_du_pouvoir`, qui interroge `_le_pouvoir_peut_viser`
## — la même fonction que la POSE de la zone et que le rouge du plateau. Un essai qui recopierait « un allié, c'est
## celui qui est dans `equipe` » passerait même si le jeu jugeait autrement.
func test_le_plateau_respecte_le_ciblage_sur_soi_et_sur_les_allies() -> void:
	_debut("Sur le plateau, un pouvoir sur soi ne prend que son lanceur, et un soin ne prend que les alliés")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# SUR SOI : un pouvoir de zone sur soi-même, posé à l'autre bout du plateau par rapport à sa position réelle.
	var sur_soi := FicheCapacite.new()
	sur_soi.nom = "Pouvoir sur soi de l'essai"
	sur_soi.forme_de_zone = GameConstants.FormeDeZone.BURST
	sur_soi.taille_de_zone = 1
	sur_soi.cible_plateau = GameConstants.Target.SELF
	sur_soi.range_squares = 0
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE, "capacite": sur_soi, "objet": null, "utilisable": true,
	})
	var pour_soi: Array = ecran._cibles_du_pouvoir(sur_soi)
	_egal(pour_soi.size(), 1, "Sur soi : une seule créature est prenable")
	if pour_soi.size() == 1:
		_egal(pour_soi[0], heros, "…et c'est bien le lanceur lui-même")
	var adversaire: FicheEntite = null
	for combattant in ecran.plateaux_occupants():
		if not ecran.equipe.has(combattant):
			adversaire = combattant
			break
	_verifier(adversaire != null, "L'essai a un adversaire posé")
	if adversaire != null:
		_egal(
			ecran._le_pouvoir_peut_viser(sur_soi, heros, adversaire), false,
			"…et jamais un adversaire : un pouvoir sur soi ne se pose pas ailleurs"
		)

	# SUR LES ALLIÉS : un soin de camp prend les siens, et personne d'autre.
	var soin := FicheCapacite.new()
	soin.nom = "Soin de l'essai"
	soin.forme_de_zone = GameConstants.FormeDeZone.BURST
	soin.taille_de_zone = 6
	soin.cible_plateau = GameConstants.Target.ALL_ALLY
	soin.range_squares = 12
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE, "capacite": soin, "objet": null, "utilisable": true,
	})
	var pour_les_siens: Array = ecran._cibles_du_pouvoir(soin)
	_verifier(not pour_les_siens.is_empty(), "Un soin trouve quelqu'un à soigner dans son camp")
	for combattant in pour_les_siens:
		_verifier(
			ecran.equipe.has(combattant),
			"Le soin ne prend que des alliés (%s en est un)" % combattant.nom
		)
	if adversaire != null:
		_egal(
			ecran._le_pouvoir_peut_viser(soin, heros, adversaire), false,
			"…et un adversaire n'est jamais une cible de soin, même à portée"
		)

	# ⚠️ ET LA POSE DE LA ZONE SUIT LA MÊME RÈGLE : une zone posée LÀ OÙ PERSONNE N'EST ne prend personne, et le
	# dit — c'est le croisement des zones et des camps, et c'est là que les deux moitiés de la règle de l'auteur se
	# rencontrent.
	# ⭐⭐⭐ LA CASE EST CHOISIE HORS DE LA ZONE DE TOUT LE MONDE (6 janv. 2027), ET C'EST UNE CORRECTION : l'essai
	# prenait « une case vide À CÔTÉ du héros », donc DANS la zone de 6 du soin — il ne passait que par accident,
	# parce qu'un sort qui n'écrivait pas son `niveau_slot` valait un emplacement de niveau 1 et que le héros de
	# l'essai n'a aucun emplacement : le refus venait du COÛT, jamais des cibles, alors que c'est ce que l'essai
	# annonce. Depuis que le défaut de `niveau_slot` est -1 (« ceci n'est pas un sort », 6 janv. 2027), ce soin ne
	# coûte plus rien : la pose passait, l'action partait, et l'assertion est tombée. On rétrécit donc la zone (3 ×
	# 3) et on choisit la case par la GÉOMÉTRIE, pour que « une case vide » veuille enfin dire « une case où la
	# zone ne prend personne ».
	soin.taille_de_zone = 1
	var vide := _une_case_libre_hors_de_la_zone_de_tout_le_monde(
		ecran, soin.taille_de_zone, heros, soin.range_squares
	)
	_verifier(
		ecran.plateau.est_dans_la_carte(vide),
		"L'essai trouve une case vide dont la zone ne prend personne"
	)
	var prise_avant: bool = ecran.action_prise
	if ecran.plateau.est_dans_la_carte(vide):
		ecran.case_survolee = vide
		ecran._poser_la_zone(vide)
		_egal(
			ecran.action_prise, prise_avant,
			"La zone vise une case vide : rien n'est dépensé, la règle des cibles a tenu"
		)
		# ⭐⭐ ET LE REFUS DIT POURQUOI (la leçon du 6 janv. 2027) : sans cette seconde vérification, l'assertion
		# ci-dessus se contenterait d'un refus de COÛT (un sort impayable ne dépense rien lui aussi) et l'essai
		# repasserait par accident au premier changement de prix — c'est exactement ce qui vient d'arriver.
		_verifier(
			ecran.label_journal.text.contains("La zone ne prend personne"),
			"…et c'est bien la règle des CIBLES qui l'a refusée, jamais un coût : le journal le dit"
		)

	ecran.queue_free()
	_fin("Sur le plateau, un pouvoir sur soi ne prend que son lanceur, et un soin ne prend que les alliés")


## ⭐⭐ LE CONSEIL D'ANNULATION NE PROMET QUE CE QUI EST POSSIBLE (16 déc. 2026). Il disait « cliquez une case bleue
## pour avancer, ou Attaquer pour frapper » dans TOUTES les situations — donc il mentait à un héros qui n'avait plus
## de points de mouvement, ou aucune cible à portée. Le projet refuse le message trompeur autant que le silence.
##
## ⚠️ LES QUATRE SITUATIONS SONT FORCÉES PAR L'ESSAI, et c'est ce qui le rend déterministe : la règle LIT deux
## listes (`positions_atteignables`, `cibles_possibles`) et ne les recalcule pas, donc l'essai peut les remplir comme
## il veut, sans dépendre du déploiement ni d'une portée particulière.
##
## ⚠️ LE REÇU : l'ANCIEN texte est exactement celui du cas « les deux ». Les trois autres faces auraient donc rougi
## sur le code d'avant — c'est certain par construction, mais je ne l'ai pas vu rougir : je le dis plutôt que de le
## taire.
func test_le_conseil_du_tour_ne_promet_pas_ce_qui_est_impossible() -> void:
	_debut("Le conseil du tour ne promet pas ce qui est impossible")

	var ecran: Variant = _une_partie()
	_au_tour_de(ecran, ecran.equipe[0])
	var heros: FicheEntite = ecran.equipe[0]

	# LES DEUX : le conseil complet, et rien de plus.
	ecran.positions_atteignables = { Vector2i(1, 1): [] as Array[Vector2i] }
	ecran.cibles_possibles = [heros] as Array[FicheEntite]
	var les_deux: String = ecran._le_conseil_du_tour()
	_verifier(
		les_deux.contains("bleue") and les_deux.contains("Attaquer"),
		"Avec du déplacement ET des cibles, il dit les deux : « %s »" % les_deux
	)

	# LE DÉPLACEMENT SEUL : il ne doit PLUS promettre de frapper.
	ecran.cibles_possibles = [] as Array[FicheEntite]
	var avancer_seul: String = ecran._le_conseil_du_tour()
	_verifier(avancer_seul.contains("bleue"), "Sans cible, il parle d'avancer : « %s »" % avancer_seul)
	_verifier(not avancer_seul.contains("Attaquer"), "…et il ne promet PAS de frapper")

	# LES CIBLES SEULES : il ne doit PLUS promettre d'avancer.
	ecran.positions_atteignables = {}
	ecran.cibles_possibles = [heros] as Array[FicheEntite]
	var frapper_seul: String = ecran._le_conseil_du_tour()
	_verifier(frapper_seul.contains("Attaquer"), "Sans déplacement, il parle de frapper : « %s »" % frapper_seul)
	_verifier(not frapper_seul.contains("bleue"), "…et il ne promet PAS d'avancer")

	# PLUS RIEN : le seul conseil honnête est de passer la main.
	ecran.cibles_possibles = [] as Array[FicheEntite]
	var rien: String = ecran._le_conseil_du_tour()
	_verifier(rien.contains("Fin du tour"), "Quand il n'y a plus rien, il renvoie à « Fin du tour » : « %s »" % rien)
	_verifier(
		not rien.contains("bleue") and not rien.contains("Attaquer"),
		"…sans rien promettre d'autre"
	)

	ecran.queue_free()
	_fin("Le conseil du tour ne promet pas ce qui est impossible")


## ==============================================================================
## 4 quater. LA CONTRE-ATTAQUE DU MODE STRATÉGIQUE (24 déc. 2026)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA RIPOSTE D'ARME ÉPROUVÉE SUR LE PLATEAU : une attaque portée par une donnée qui l'annonce (le drapeau
## `riposte_active`, voir FicheItem) fait écrire UNE LIGNE DE PLUS au journal — celle de la réponse, rôles inversés,
## sous celle du coup reçu et dans la même passe (le joueur ne clique qu'à la fin de l'échange).
##
## ⚠️⚠️ ELLE NE PARIE SUR AUCUN DÉ, et c'est la règle de cette suite (voir `test_on_ne_frappe_qu_une_fois_par_tour`) :
## le second coup peut porter comme rater, donc une assertion sur les points de vie serait verte une fois sur deux pour
## la mauvaise raison. La mesure est le NOMBRE DE LIGNES ÉCRITES : il ne dépend ni du jet, ni des dégâts, ni du texte —
## une riposte qui se déclenche écrit sa ligne, qu'elle touche ou non.
##
## ⭐⭐ ET L'AUTRE MOITIÉ DE L'ESSAI COMPTE AUTANT : la MÊME situation, drapeau éteint, n'écrit qu'une ligne. C'est la
## comparaison des deux qui dit que c'est bien le drapeau qui ouvre la riposte, et non l'attaque ordinaire.
##
## ⚠️ C'EST UN MONSTRE QUI FRAPPE, ET PAS UN HÉROS : un coup des siens attend le clic du joueur (voir `_frapper`),
## qu'un essai n'a personne pour donner. Un coup d'adversaire se déroule entièrement, riposte comprise — c'est donc
## bien la même règle qui est éprouvée ici, sur le seul chemin qu'un essai peut parcourir jusqu'au bout.
func test_une_arme_qui_ouvre_une_riposte_ecrit_une_ligne_de_plus() -> void:
	var titre := "Une arme qui ouvre une riposte écrit une ligne de plus, rôles inversés"
	_debut(titre)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran.groupes[0].membres[0]

	var voisine := _case_libre_voisine(ecran, heros)
	_verifier(voisine != Vector2i(-1, -1), "Il y a une case libre à côté du héros")
	if voisine == Vector2i(-1, -1):
		ecran.queue_free()
		_fin(titre)
		return
	ecran._deplacer(monstre, voisine)
	ecran._on_mouvement_termine()

	# ⭐ L'ARME DE L'ESSAI EST MONTÉE À LA MAIN : aucun fichier de l'auteur n'est ouvert, et le drapeau est la SEULE
	# chose qui distingue les deux moitiés de cet essai. ⚠️ SANS `emplacement`, `equiper_item` la REFUSE (« Cet objet ne
	# peut pas être équipé. ») : la main droite la rend équipable, comme n'importe quelle arme du jeu.
	var arme := FicheItem.new()
	arme.nom = "Arme de l'essai"
	arme.emplacement = GameConstants.SlotType.MAIN_D
	var equipee: Dictionary = monstre.equiper_item(arme, GameConstants.SlotType.MAIN_D)
	_verifier(
		bool(equipee.get("succes", false)),
		"L'arme de l'essai s'équipe (sinon l'essai ne dit rien) : %s" % str(equipee.get("message", ""))
	)
	_egal(monstre.get_arme_equipee(), arme, "…et c'est bien elle que la créature tient")

	# ⚠️⚠️ LE HÉROS REÇOIT UN RÉSERVOIR LARGE POUR TOUT L'ESSAI : c'est LUI qui doit riposter, et un premier coup qui le
	# tuerait éteindrait la règle qu'on vient mesurer (un mort ne riposte pas) — l'essai tomberait alors pour un jet
	# malheureux, c'est-à-dire pour une donnée. On écarte la question au lieu de l'espérer.
	heros.pv_max = 500
	heros.pv_actuels = 500

	# Drapeau ÉTEINT : le monstre frappe, et personne ne lui répond.
	ecran.label_journal.text = ""
	await ecran._frapper(monstre, heros)
	_verifier(
		not _le_journal_donne_la_parole_a(ecran, heros, monstre),
		"Sans le drapeau, personne ne riposte : aucune ligne ne fait parler le héros (journal : <<%s>>)"
		% ecran.label_journal.text
	)

	# Drapeau ALLUMÉ : le défenseur riposte, et sa ligne s'ajoute SOUS la première.
	arme.riposte_active = true
	# ⚠️ ON REMET LES DEUX DEBOUT AVANT LE SECOND ESSAI, réservoir compris (voir plus haut) : c'est la SEULE chose qui
	# change entre les deux moitiés de cet essai — plus le drapeau, bien sûr, et c'est lui qu'on mesure.
	heros.pv_actuels = heros.pv_max
	monstre.pv_actuels = monstre.pv_max
	ecran.label_journal.text = ""
	await ecran._frapper(monstre, heros)
	_verifier(
		_le_journal_donne_la_parole_a(ecran, heros, monstre),
		"Avec le drapeau, le héros riposte : une ligne le nomme AVANT le monstre, rôles inversés (journal : <<%s>>)"
		% ecran.label_journal.text
	)

	ecran.queue_free()
	_fin(titre)


## ⭐⭐⭐⭐ LES DEUX FLASHS NEUFS (24 déc. 2026, demande de l'auteur : « lors de la mort d'un personnage dans l'écran
## popup tu peux accentuer légèrement le flash du coup ? Pareil sur un coup critique qu'on puisse bien les distinguer »).
##
## ⚠️⚠️ LA MESURE EST LA COULEUR DU NŒUD, et c'est la seule chose que le joueur voit d'un flash : aucune planche FE ne
## contient l'image d'un coup subi, donc l'impact se lit là et nulle part ailleurs.
## ⚠️ ELLE SE LIT SUR LES CONSTANTES DE LA FENÊTRE, JAMAIS RECOPIÉE : l'auteur les règle à l'œil, et un essai qui
## figerait un blanc un peu plus chaud rougirait pour rien. Ce qui est éprouvé ici, c'est le MÉCANISME — trois coups,
## trois flashes, et le critique comme la mort se distinguent.
func test_les_flashs_d_un_critique_et_d_une_mort_se_distinguent() -> void:
	var titre := "Un critique et une mort ont chacun leur flash, distinct du coup ordinaire"
	_debut(titre)

	var fenetre: Variant = (load(POPUP_DU_COUP) as PackedScene).instantiate()
	add_child(fenetre)

	fenetre.jouer_la_reaction_du_defenseur(true)
	var ordinaire := _la_couleur_du_flash(fenetre)
	_egal(ordinaire, PopupDuCoup.FLASH_DU_COUP, "Un coup ordinaire a le flash ordinaire")

	fenetre.jouer_la_reaction_du_defenseur(true, false, true)
	var critique := _la_couleur_du_flash(fenetre)
	_egal(critique, PopupDuCoup.FLASH_DU_CRITIQUE, "Un critique a le sien")
	_verifier(critique != ordinaire, "…et il se distingue à l'œil d'un coup ordinaire")

	fenetre.jouer_la_reaction_du_defenseur(true, true)
	var mort := _la_couleur_du_flash(fenetre)
	_egal(mort, PopupDuCoup.FLASH_DE_LA_MORT, "Une mort a le sien aussi")
	_verifier(mort != ordinaire and mort != critique, "…et elle se distingue des deux autres")

	remove_child(fenetre)
	fenetre.free()
	_fin(titre)


## La couleur du flash en cours — le seul témoin visuel d'un impact. ⚠️ Le nœud se crée au PREMIER coup (voir
## `PopupDuCoup._flasher`) : avant lui, il n'y a rien à lire, et c'est normal.
func _la_couleur_du_flash(fenetre: Variant) -> Color:
	var flash := fenetre.find_child("Flash", true, false) as ColorRect
	_verifier(flash != null, "Le flash existe après la réaction")
	return Color.BLACK if flash == null else flash.color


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


## LE JOURNAL DONNE-T-IL LA PAROLE À CETTE CRÉATURE — une ligne où SON nom vient AVANT celui de l'autre ? C'EST LA
## MESURE DE LA CONTRE-ATTAQUE, et la plus sûre qui soit (24 déc. 2026).
##
## ⚠️⚠️ LA LIGNE PARTAGÉE NOMME TOUJOURS L'ATTAQUANT EN PREMIER (`JournalDeCombat.ligne_attaque`), et la riposte l'écrit
## RÔLES INVERSÉS : voir le héros nommé avant le monstre ne peut donc vouloir dire qu'une chose — c'est LUI qui a
## frappé, à un moment de l'échange.
##
## ⚠️ ET CE N'EST PAS UN DÉTAIL DE MÉTHODE : COMPTER LES LIGNES MARCHERAIT PRESQUE TOUJOURS, mais un mort, un état
## infligé ou un critique en écrivent une de plus — un essai sain rougirait alors pour un jet malheureux, c'est-à-dire
## pour une donnée, jamais pour la règle éprouvée. C'est la leçon déjà écrite dans `test_on_ne_frappe_qu_une_fois_par_tour`.
func _le_journal_donne_la_parole_a(ecran: Variant, qui: FicheEntite, autre: FicheEntite) -> bool:
	for ligne in (ecran.label_journal.text as String).split("\n"):
		var sienne := ligne.find(qui.nom)
		var celle_de_l_autre := ligne.find(autre.nom)
		if sienne >= 0 and (celle_de_l_autre < 0 or sienne < celle_de_l_autre):
			return true
	return false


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
## 1bis. LE BOUTON « SE DÉPLACER » S'ÉTEINT QUAND TOUT EST DÉPENSÉ
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR (21 déc. 2026) : « griser le bouton déplacement quand une unité a dépensé toutes ses
## cases ». ⚠️⚠️ LE PIÈGE EST ICI : `PlateauTactique.cases_accessibles` rend TOUJOURS la case de départ (« 0 — on ne
## bouge pas : seule la position de départ est rendue »), donc la liste n'est JAMAIS vide à la fin d'un déplacement —
## un bouton qui demanderait « la liste est-elle vide » resterait allumé à jamais.
##
## ⭐ CE QUE CE TEST VERROUILLE : la liste garde bien sa case de départ (le piège, montré tel quel), et le bouton est
## éteint quand même — parce qu'il n'y a plus une case à un prix strictement positif (voir `_il_reste_du_chemin`).
func test_le_bouton_se_deplacer_s_eteint_quand_tout_est_depense() -> void:
	_debut("« Se déplacer » s'éteint quand il ne reste plus une case à parcourir")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	if ecran.bouton_se_deplacer == null:
		ecran.queue_free()
		_fin("« Se déplacer » s'éteint quand il ne reste plus une case à parcourir")
		return

	var depart: Vector2i = ecran.plateau.origine_de(heros)
	_verifier(not ecran.bouton_se_deplacer.disabled, "Avec du chemin devant lui, le bouton est allumé")

	# ⭐ ON ÉPUISE LE BUDGET COMME LE FAIT UN DÉPLACEMENT COMPLET : `deplacement_depense` compte les demi-cases, et la
	# zone se recalcule avec ce qui reste — ici, zéro. C'est EXACTEMENT ce que `_unhandled_input` fait après chaque pas
	# (seul endroit qui écrit ces deux choses), donc l'essai éprouve l'état vrai d'une unité qui a tout dépensé, sans
	# attendre une animation case par case.
	ecran.deplacement_depense = ReglesTactiques.points_de_mouvement(heros) * 2
	ecran.positions_atteignables = ecran.plateau.cases_accessibles(
		depart, 0, [] as Array[Vector2i], heros
	)
	ecran._mettre_les_boutons_a_jour()

	_verifier(
		not ecran.positions_atteignables.is_empty(),
		"La zone porte encore la case de départ — c'est le piège d'origine, montré tel quel"
	)
	_verifier(ecran.positions_atteignables.has(depart), "…et c'est bien la sienne, à un prix nul")
	_verifier(ecran.bouton_se_deplacer.disabled, "Malgré cela, le bouton est ÉTEINT : il n'y a plus où aller")

	ecran.queue_free()
	_fin("« Se déplacer » s'éteint quand il ne reste plus une case à parcourir")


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

	# ⭐⭐⭐ ON PRESSÉ « SE DÉPLACER » AVANT DE CLIQUER (21 déc. 2026, demande de l'auteur) : depuis que le déplacement
	# s'ouvre par un BOUTON, un clic sur une case bleue ne fait plus rien — c'est justement ce que l'auteur voulait, un
	# clic qui ferme un message ne doit plus déplacer son personnage. L'essai éprouve donc LA PORTE, et ce qu'elle
	# ouvre : le bouton d'abord, le clic ensuite.
	ecran._on_se_deplacer()
	_clic(ecran, arrivee)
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
	# ⭐⭐ LA RÈGLE A CHANGÉ ICI (14 déc. 2026, demande de l'auteur) : « si on utilise pas tout son déplacement
	# d'un coup laisse ce qu'il reste en possibilité — se déplacer en plusieurs fois, réduire la zone bleue au
	# fur et à mesure ». Cette assertion disait exactement le contraire (« le mouvement est dépensé : il ne peut
	# plus avancer ce tour-ci »), et c'est LUI qui a demandé qu'elle change : un combattant avance tant qu'il lui
	# reste des points. Les deux vérifications ci-dessous tiennent la nouvelle règle sans recopier un seul chiffre.
	var cout_du_pas := 0
	for case_du_chemin in ecran.dernier_chemin:
		cout_du_pas += ecran.plateau.cout_de(case_du_chemin)
	_verifier(cout_du_pas > 0, "Marcher depuis une case coûte au moins un point")
	# ⚠️⚠️ LE COÛT EST MESURÉ, PAS DÉCLARÉ : on le recalcule ici à partir du chemin réellement parcouru, et on le
	# compare à ce que l'écran a retenu. Un simple nombre de cases ne suffirait pas — le terrain difficile coûte
	# plus cher, et c'est justement ce que `cout_de` sait dire.
	_egal(ecran.deplacement_depense, cout_du_pas, "Ce qui a été dépensé est le prix du chemin parcouru")
	# ⭐ ET LE RESTE EST TOMBÉ DANS LA ZONE BLEUE : on redemande la même chose au plateau avec ce qui reste. Si
	# l'écran vidait encore sa zone, la comparaison rougirait.
	# ⚠️⚠️ LA MÊME CONVERSION D'UNITÉ QUE L'ÉCRAN (16 déc. 2026) : le budget et la zone comptent en CASES, le prix
	# d'un chemin en DEMI-CASES. Cet essai recopiait l'ancienne soustraction directe — il affirmait donc un reste faux,
	# et c'est très exactement pourquoi il a rougi le jour où l'écran, lui, a été corrigé. Il lit maintenant le prix du
	# chemin (la règle) et refait la conversion comme l'écran la fait : les deux doivent dire la même chose.
	var reste := maxi(
		0, ReglesTactiques.points_de_mouvement(heros) * 2 - cout_du_pas
	) / 2
	var attendues: Dictionary = ecran.plateau.cases_accessibles(
		ecran.plateau.origine_de(heros), reste, [] as Array[Vector2i], heros
	)
	_egal(
		ecran.positions_atteignables.size(), attendues.size(),
		"…et la zone bleue est recalculée avec les points qui restent"
	)

	ecran.queue_free()
	_fin("Un clic sur une case bleue déplace le héros, et son image suit")


## ⭐⭐⭐⭐⭐ LE DÉCOR D'UN DUEL VIENT DU TERRAIN DE LA CASE (23 déc. 2026, idée de l'auteur, mot pour mot : « sur la
## fiche terrain c'est là qu'il faut spécifier le fond d'écran spécifique qu'on veut jouer pour l'animation (1 carte
## peut ainsi avoir plusieurs fonds ^^) »).
##
## ⚠️⚠️ ON ÉPROUVE LA CHAÎNE TELLE QUE L'ÉCRAN L'EMPLOIE, avec des `PlaceholderTexture2D` : ce qui se vérifie ici est
## QUELLE image est choisie, jamais son dessin — un essai n'a pas de rendu, et une image ne se juge pas sur son nom.
## ⭐ Et on lui passe une RÉSERVE explicite, parce que la dernière marche du jeu est un TIRAGE AU SORT parmi ses
## captures : un essai qui la laisserait faire comparerait deux tirages différents.
func test_le_decor_du_duel_suit_le_terrain_de_la_case() -> void:
	_debut("Le décor de la fenêtre d'un coup vient du terrain de la case")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var sa_case: Vector2i = ecran.plateau.origine_de(heros)
	var reserve := PlaceholderTexture2D.new()

	# ⚠️ LE TYPE EST ÉCRIT, ET PAS SEULEMENT INFÉRÉ : cet écran est tenu dans un `Variant` par cette suite, donc le
	# retour d'une de ses fonctions n'a aucun type à déduire — et ce projet refuse cet avertissement.
	var sans_terrain: Texture2D = ecran._la_chaine_des_fonds(reserve, sa_case)
	var le_fond_de_l_eau := PlaceholderTexture2D.new()
	var eau := FicheTypeDeTerrain.new()
	eau.id = "eau"
	eau.nom = "Eau"
	eau.fond = le_fond_de_l_eau
	ecran.plateau.types[sa_case] = eau

	_egal(
		ecran._la_chaine_des_fonds(reserve, sa_case), le_fond_de_l_eau,
		"Un terrain qui déclare un fond le montre, et il passe AVANT tout le reste"
	)
	_verifier(
		ecran._la_chaine_des_fonds(reserve, sa_case) != sans_terrain,
		"…poser ce terrain a donc bien changé le décor de cette case"
	)
	_egal(
		ecran._l_image_du_popup(sa_case), le_fond_de_l_eau,
		"…et c'est lui que la fenêtre du duel affiche"
	)
	_verifier(
		ecran._l_image_du_decor() != le_fond_de_l_eau,
		"…sans toucher au fond du PLATEAU, qui n'a aucune case à interroger"
	)

	# ⚠️ UN TERRAIN QUI NE DÉCLARE AUCUN DÉCOR NE CHANGE RIEN — le silence, et c'est ce qui rend cette ouverture
	# ADDITIVE : aucun terrain du jeu n'en déclare un aujourd'hui.
	var colline := FicheTypeDeTerrain.new()
	colline.id = "colline"
	ecran.plateau.types[sa_case] = colline
	_egal(
		ecran._la_chaine_des_fonds(reserve, sa_case), sans_terrain,
		"Un terrain sans décor laisse la chaîne d'hier intacte"
	)

	# ⭐ LA CASE DU COUP EST CELLE DE LA CIBLE : c'est là que le coup tombe, donc là que se joue l'animation.
	_egal(ecran._la_case_du_combat(heros, heros), sa_case, "Le duel se joue sur la case de la cible")
	_egal(
		ecran._la_case_du_combat(heros, null), sa_case,
		"…et quand la cible n'est pas sur le plateau, le repli est la case de qui frappe"
	)

	ecran.queue_free()
	_fin("Le décor de la fenêtre d'un coup vient du terrain de la case")


## ⭐⭐⭐ UNE CRÉATURE DE PLUSIEURS CASES SE PEINT ET SE CLIQUE PAR SA CARCASSE (17 déc. 2026, retour de l'auteur :
## « de même sa zone de déplacement est buggée (mais ça à mon avis toutes les créatures qui font plus d'une case
## doivent être dans le même cas) … on dirait qu'elle ne part pas bien de sa base (normalement les cases sous ses
## pieds 3x3 aucune ne devrait être en vert) »). L'auteur a raison sur les deux points, et c'est le MÊME : on peignait
## et on cliquait la CASE D'ORIGINE — le coin haut-gauche — au lieu du corps.
##
## ⚠️ AUCUNE POSITION N'EST ÉCRITE D'AVANCE : la case à cliquer et ce qu'on attend sont DÉDUITS de la règle
## (`arrivee_pour_case`, `cellules_du_corps`), et l'essai vérifie la PROPRIÉTÉ — la nouvelle carcasse couvre la case
## cliquée — plutôt qu'un numéro de case.
func test_une_grande_carcasse_se_peint_et_se_clique_en_entier() -> void:
	_debut("Une créature de plusieurs cases se peint et se clique par sa carcasse, jamais par son coin")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	# ⚠️ ON LUI DONNE UN VRAI CORPS DE 3×3, comme le patron de l'auteur, et on écarte les autres : un corps large posé
	# à l'aveugle recouvrirait la case d'un voisin, et l'essai ne mesurerait plus ce qu'il croit mesurer.
	var camp: int = ecran.plateau.camp_de(heros)
	for autre in ecran.plateaux_occupants():
		if autre != heros:
			ecran.plateau.retirer(autre)
	ecran.plateau.retirer(heros)
	var trois_par_trois := Vector2i(3, 3)
	var depart := Vector2i(2, 2)
	_verifier(
		ecran.plateau.poser(heros, depart, camp, trois_par_trois),
		"Le héros tient sur neuf cases"
	)
	ecran.positions_atteignables = ecran.plateau.cases_accessibles(
		depart, ReglesTactiques.points_de_mouvement(heros), [] as Array[Vector2i], heros
	)
	_verifier(ecran.positions_atteignables.size() > 1, "Sa zone a de quoi faire")

	# ⭐⭐⭐ LA ZONE PEINTE EST SA CARCASSE, MOINS SES PIEDS (« les cases sous ses pieds 3x3, aucune ne devrait être en
	# vert »). ⚠️ `_les_cases_du_ployage` est LA porte du dessin : c'est elle que les deux nappes lisent.
	var peintes: Array = ecran._les_cases_du_ployage(ecran.positions_atteignables.keys(), heros)
	_verifier(not peintes.is_empty(), "La zone peint quelque chose")
	var ses_pieds: Array = ecran.plateau.cellules_du_corps(depart, trois_par_trois)
	_verifier(ses_pieds.size() > 1, "Ses pieds couvrent plusieurs cases")
	for cellule in ses_pieds:
		_verifier(not peintes.has(cellule), "Aucune case sous ses pieds n'est peinte")
	# ⭐ ET CE QUI EST PEINT EST UNE CARCASSE ENTIÈRE, pas un semis de coins : chaque case peinte appartient au bloc
	# d'un arrêt possible.
	for cellule in peintes:
		var dans_un_bloc := false
		for arret: Vector2i in ecran.positions_atteignables:
			if ecran.plateau.cellules_du_corps(arret, trois_par_trois).has(cellule):
				dans_un_bloc = true
				break
		_verifier(dans_un_bloc, "Chaque case peinte appartient à la carcasse d'un arrêt possible")

	# ⭐⭐ ET LE CLIC AU MILIEU DE SA ZONE LE DÉPLACE VRAIMENT : seconde moitié du bug — la zone ne se cliquait que sur
	# son coin haut-gauche, et tout le reste du bleu ne faisait rien du tout.
	var cible := Vector2i(-1, -1)
	for arret: Vector2i in ecran.positions_atteignables:
		if arret == depart:
			continue
		for cellule in ecran.plateau.cellules_du_corps(arret, trois_par_trois):
			if ses_pieds.has(cellule):
				continue
			cible = cellule
			break
		if cible != Vector2i(-1, -1):
			break
	_verifier(cible != Vector2i(-1, -1), "L'essai a une case à cliquer hors de ses pieds")
	if cible != Vector2i(-1, -1):
		# ⚠️ LE BOUTON D'ABORD (21 déc. 2026) : le déplacement ne s'ouvre plus de lui-même (voir le test du clic bleu).
		ecran._on_se_deplacer()
		_clic(ecran, cible)
		var rendu: Vector2i = ecran.plateau.origine_de(heros)
		_verifier(rendu != depart, "Le clic au milieu de la zone déplace bien la carcasse")
		_verifier(
			ecran.plateau.cellules_du_corps(rendu, trois_par_trois).has(cible),
			"…et sa nouvelle carcasse couvre la case cliquée"
		)
	# ⚠️ ET CET ÉCRAN A SES PROPRES PORTES DE PLACEMENT pour les patrons d'IA qui font naître, fusionner ou
	# transformer une créature (voir `test_les_portes_de_la_grille_placent_et_rejoignent`, juste en dessous) : elles
	# n'ont plus rien à voir avec la ligne du couloir, qui n'existe pas ici.

	ecran.queue_free()
	_fin("Une créature de plusieurs cases se peint et se clique par sa carcasse, jamais par son coin")


## ⭐⭐⭐ LES PORTES DE PLACEMENT DES PATRONS, EN VERSION GRILLE (17 déc. 2026, règles dictées par l'auteur)
##
## « Une case LIBRE à une distance de 2-3 cases de l'invocateur », et pour les fusions « on l'exécute si elles sont
## dans un rayon de déplacement (6 cases) l'une de l'autre ? ». C'est ce que ces portes répondent — et l'essai les
## interroge SANS recopier un seul chiffre du jeu : il monte ses propres créatures, pose sa propre vitesse, et compare
## ce qu'il a posé à ce que la porte répond.
func test_les_portes_de_la_grille_placent_et_rejoignent() -> void:
	_debut("Sur la grille : une invocation naît à 2-3 cases, une fusion ne se fait qu'à portée de déplacement")

	var ecran: Variant = _une_partie()
	var plateau: Variant = ecran.plateau
	var invocateur: FicheEntite = ecran.groupes[0].membres[0]
	var camarade: FicheEntite = ecran.groupes[1].membres[0]
	var son_camp: int = plateau.camp_de(invocateur)
	var sa_taille: Vector2i = plateau.taille_de(invocateur)

	# ---- OÙ NAÎT UNE CRÉATURE INVOQUÉE ------------------------------------------------
	var case: Vector2i = ecran.la_case_d_invocation(invocateur)
	_verifier(case != ecran.AUCUNE_CASE, "Il y a une case libre à 2-3 cases de l'invocateur")
	var ecart: int = plateau.distance_des_corps(
		plateau.origine_de(invocateur), sa_taille, case, Vector2i.ONE
	)
	_verifier(ecart == 2 or ecart == 3, "…et elle est à 2 ou 3 cases de son corps (mesuré : %d)" % ecart)
	_verifier(plateau.est_libre_pour(case, Vector2i.ONE, null, [] as Array[Vector2i]),
		"…et c'est bien une case LIBRE")

	var avant: int = ecran.groupes[0].membres.size()
	var nee: FicheEntite = ecran.faire_naitre_pres_de(invocateur, _un_monstre("Renfort"))
	_verifier(nee != null, "L'écran la fait naître")
	_egal(ecran.groupes[0].membres.size(), avant + 1, "…dans le groupe de son invocateur")
	_verifier(plateau.est_posee(nee), "…et sur le plateau")
	_egal(plateau.origine_de(nee), case, "…exactement sur la case annoncée")
	_verifier(ecran.ordre.has(nee), "…et elle entre dans l'ordre du tour (sinon elle ne jouerait jamais)")
	_verifier(ecran.sprites.has(nee), "…avec son image")
	_verifier(ecran.etiquettes.has(nee), "…et son étiquette")

	# ---- UNE CRÉATURE CONSOMMÉE QUITTE LE TERRAIN -------------------------------------
	var ses_cases: Array[Vector2i] = plateau.cellules_de(nee)
	ecran.enlever_du_champ(nee)
	_verifier(not plateau.est_posee(nee), "Une créature consommée quitte le plateau")
	for cellule in ses_cases:
		_verifier(not plateau.est_occupee(cellule),
			"…et ses cases se rouvrent (une mine qui explose ne bloque plus le passage)")
	_verifier(not ecran.sprites.has(nee), "…son image s'en va")
	_verifier(not ecran.etiquettes.has(nee), "…et son étiquette avec")

	# ---- UNE MÉTAMORPHOSE SE POSE SUR LES MÊMES CASES ---------------------------------
	var sa_place: Vector2i = plateau.origine_de(invocateur)
	var obtenue: FicheEntite = ecran.remplacer_par(invocateur, _un_monstre("Forme nouvelle"))
	_verifier(obtenue != null, "La métamorphose a lieu")
	if obtenue != null:
		_egal(plateau.origine_de(obtenue), sa_place,
			"…sur les MÊMES cases : la bête ne se téléporte pas en changeant de forme")
		_verifier(not ecran.ordre.has(invocateur), "…l'ancienne quitte l'ordre du tour")
		_verifier(ecran.ordre.has(obtenue), "…et la nouvelle y prend sa place")

	# ---- LA FUSION : UN RAYON DE DÉPLACEMENT, LU SUR LA FICHE -------------------------
	# ⚠️ LA VITESSE EST CELLE DE L'ESSAI, jamais un chiffre du jeu : la porte doit lire CELLE DE LA CRÉATURE, et
	# l'essai compare ce qu'il a posé à ce que la porte répond.
	var vitesse_de_l_essai := 3
	var referente: FicheEntite = obtenue if obtenue != null else invocateur
	referente.vitesse_cases = vitesse_de_l_essai
	_egal(ReglesTactiques.points_de_mouvement(referente), vitesse_de_l_essai,
		"La porte lit la vitesse de la créature, et rien d'autre")
	var rayon := ReglesTactiques.points_de_mouvement(referente)

	# 1. CÔTÉ À CÔTÉ : la fusion est permise.
	var voisine := _une_case_libre_contre(ecran, camarade, referente)
	_verifier(voisine != Vector2i(-1, -1), "L'essai trouve une case libre contre l'invocateur")
	if voisine != Vector2i(-1, -1):
		var taille_camarade: Vector2i = plateau.taille_de(camarade)
		plateau.retirer(camarade)
		plateau.poser(camarade, voisine, son_camp, taille_camarade)
		_egal(plateau.distance_des_corps(
			plateau.origine_de(referente), plateau.taille_de(referente),
			plateau.origine_de(camarade), taille_camarade
		), 1, "…et le voisin est bien à une case")
		_verifier(ecran.les_deux_peuvent_fusionner(referente, camarade),
			"Collés l'un à l'autre, deux pendants peuvent fusionner")

		# 2. HORS DU RAYON : la fusion n'a pas lieu.
		var loin := _une_case_libre_hors_de(ecran, camarade, referente, rayon)
		_verifier(loin != Vector2i(-1, -1), "Le plateau a une case libre hors du rayon de déplacement")
		if loin != Vector2i(-1, -1):
			plateau.retirer(camarade)
			plateau.poser(camarade, loin, son_camp, taille_camarade)
			_verifier(not ecran.les_deux_peuvent_fusionner(referente, camarade),
				"Hors de ce rayon, la fusion n'a pas lieu")

	# 3. UN PENDANT QUI N'EST PAS SUR LE PLATEAU NE FUSIONNE PAS.
	plateau.retirer(camarade)
	_verifier(not ecran.les_deux_peuvent_fusionner(referente, camarade),
		"Une créature absente du plateau ne peut pas fusionner")

	ecran.queue_free()
	_fin("Sur la grille : une invocation naît à 2-3 cases, une fusion ne se fait qu'à portée de déplacement")


## Une case libre COLLÉE au corps de `reference` (une des huit cases qui le bordent), ou `Vector2i(-1, -1)`.
func _une_case_libre_contre(ecran: Variant, unite: FicheEntite, reference: FicheEntite) -> Vector2i:
	var plateau: Variant = ecran.plateau
	var taille: Vector2i = plateau.taille_de(unite)
	for autour in [
		Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 0),
		Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1),
	]:
		var case: Vector2i = plateau.origine_de(reference) + autour
		if plateau.est_libre_pour(case, taille, null, [] as Array[Vector2i]):
			return case
	return Vector2i(-1, -1)


## Une case libre ASSEZ LOIN de `reference` pour sortir de `rayon`, ou `Vector2i(-1, -1)`.
func _une_case_libre_hors_de(ecran: Variant, unite: FicheEntite, reference: FicheEntite, rayon: int) -> Vector2i:
	var plateau: Variant = ecran.plateau
	var taille: Vector2i = plateau.taille_de(unite)
	var sienne: Vector2i = plateau.taille_de(reference)
	for y in range(plateau.hauteur):
		for x in range(plateau.largeur):
			var case := Vector2i(x, y)
			if not plateau.est_libre_pour(case, taille, null, [] as Array[Vector2i]):
				continue
			if plateau.distance_des_corps(
				plateau.origine_de(reference), sienne, case, taille
			) > rayon:
				return case
	return Vector2i(-1, -1)


## ⭐⭐⭐ UNE CASE LIBRE À UNE DISTANCE EXACTE DU CORPS DE `reference` (24 déc. 2026), ou `Vector2i(-1, -1)`.
##
## ⚠️⚠️ « AU MOINS » NE SUFFIRAIT PAS, ET C'EST TOUT L'INTÉRÊT : les essais du duel à distance ont besoin d'une distance
## CHOISIE, parce que c'est la SEULE qui sépare deux règles — une arme de portée 2 qui frappe à deux cases. ⚠️ La carte est
## balayée dans un ordre FIXE (donc deux essais identiques trouvent la même case), et c'est à l'appelant de dire quand il
## n'y en a pas.
func _une_case_libre_a_distance(ecran: Variant, unite: FicheEntite, reference: FicheEntite, voulue: int) -> Vector2i:
	var plateau: Variant = ecran.plateau
	var taille: Vector2i = plateau.taille_de(unite)
	var sienne: Vector2i = plateau.taille_de(reference)
	for y in range(plateau.hauteur):
		for x in range(plateau.largeur):
			var case := Vector2i(x, y)
			if not plateau.est_libre_pour(case, taille, null, [] as Array[Vector2i]):
				continue
			if plateau.distance_des_corps(plateau.origine_de(reference), sienne, case, taille) == voulue:
				return case
	return Vector2i(-1, -1)


## ⭐ L'ARME TENUE, MONTÉE ICI : un objet se porte par son TYPE et son EMPLACEMENT (`equiper_item` refuse un objet sans
## emplacement), et il doit être au sac avant d'être pris en main.
##
## ⚠️⚠️ AUCUNE ARME DU CATALOGUE N'EST CITÉE : c'est sa PORTÉE qui compte, et c'est l'essai qui la demande — la portée 2
## étant celle qui distingue une arme de contact d'une arme de jet (voir les essais du duel à distance).
func _une_arme_de_l_essai(fiche: FicheEntite, portee: int) -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "L'arme de l'essai"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.portee = portee
	fiche.inventaire.append(arme)
	fiche.equiper_item(arme)
	return arme


## LES DEUX COMBATTANTS DOIVENT AVOIR UNE IMAGE DE COMBAT : la fenêtre d'un duel ne montre rien d'autre, et c'est sur eux
## que se posent ses réglages (l'échelle, la descente, le resserrement). ⚠️ L'image elle-même n'a aucune importance — c'est
## sa PLACE qui est mesurée, et un portrait sans série ferait disparaître ce qu'on regarde.
func _ses_images_du_duel(attaquant: FicheEntite, defenseur: FicheEntite) -> void:
	for pour in [attaquant, defenseur]:
		if pour.sprite == null:
			pour.sprite = load("res://Assets/Icons/icon.svg") as Texture2D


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

	# ⚠️⚠️⚠️ L'ATTAQUE DE BASE DEMANDE D'AVOIR CHOISI (14 déc. 2026, demande de l'auteur : « je veux que ce soit
	# un choix, pas quelque chose qui peut arriver sur une erreur de clic »). Un clic sur une créature à portée,
	# sans avoir armé le coup, ne doit donc RIEN frapper — et c'est la moitié de l'essai qui le prouve, l'autre
	# moitié étant que le même clic, une fois le bouton pressé, porte bel et bien.
	# ⚠️⚠️ ON N'ÉPROUVE PAS LES POINTS DE VIE ICI, ET C'EST VOULU : un coup qui RATE ne change aucun point de vie,
	# donc une assertion sur les PV passerait au vert pour la mauvaise raison une fois sur plusieurs — du hasard
	# non semé, exactement ce qu'un essai ne doit jamais contenir. Les deux marques qui suivent, elles, sont
	# DÉTERMINISTES : frapper dépense l'action et vide la liste des cibles, rater comme toucher.
	_verifier(not ecran.action_prise, "Sans avoir armé, rien n'est frappé : l'action est intacte")
	_verifier(not ecran.cibles_possibles.is_empty(), "…et les cibles restent proposées")

	ecran._on_attaquer()
	_verifier(ecran.attaque_armee, "Le bouton arme le coup")
	_clic(ecran, ecran.plateau.origine_de(monstre))

	_verifier(ecran.label_journal.text != journal_avant, "L'écran annonce quelque chose après le coup")
	# ⚠️ ON N'EXIGE PAS QUE LE JOURNAL NOMME LA CIBLE : selon le jet, la ligne partagée peut dire « Raté » comme
	# « Échec critique » ou « CRITIQUE : 6 dégâts » — et le raté nomme l'attaquant sans rien dire de la cible.
	# Exiger un mot précis ferait tomber le test pour un jet malheureux, pas pour un défaut de l'écran : c'est la
	# leçon des données de l'auteur, appliquée au texte d'un écran. ⭐ C'est la FORME de cette ligne qui est éprouvée,
	# et à tous les coups : voir test_le_journal_d_un_coup_est_celui_du_combat_classique.
	_verifier(ecran.cibles_possibles.is_empty(), "L'action est dépensée : plus aucune cible cliquable")
	# ⭐⭐ ET LE DÉPLACEMENT, LUI, RESTE OUVERT (décision de l'auteur, 16 déc. 2026 : « on peut agir et se déplacer
	# ensuite »). ⚠️⚠️ CETTE VÉRIFICATION DISAIT EXACTEMENT LE CONTRAIRE jusqu'à ce jour : elle exigeait que
	# frapper vide AUSSI les cases bleues, ce que `_depenser_l_action` faisait en une ligne. C'est cette ligne-là
	# qui a disparu — pas le besoin d'éprouver l'après-coup, qui devient même plus intéressant ainsi.
	_verifier(
		not ecran.positions_atteignables.is_empty(),
		"…et les cases bleues restent cliquables : frapper ne ferme pas le déplacement"
	)

	var pv_apres_le_coup: int = monstre.pv_actuels
	_clic(ecran, ecran.plateau.origine_de(monstre))
	_egal(
		monstre.pv_actuels, pv_apres_le_coup,
		"Un second clic sur le même ennemi ne le frappe pas une deuxième fois"
	)

	ecran.queue_free()
	_fin("Un clic sur un ennemi à portée frappe — une fois, et pas deux")


## ==============================================================================
## 4 ter. LA FENÊTRE D'UN COUP, SUR LE PLATEAU
## ==============================================================================

## ⭐⭐⭐ LE CÂBLAGE DE LA FENÊTRE D'UN COUP (21 déc. 2026, décision de l'auteur : « (a) à chaque coup — l'animation
## démarre quand on confirme l'attaque/sort »).
##
## ⚠️⚠️ C'EST L'ÉCRAN QUI EST ÉPROUVÉ ICI, PAS LA FENÊTRE : que la fenêtre se remplisse, se teinte et se referme a sa
## propre suite (`Tests/test_apercu_du_coup.gd`). Ce qui se joue ici, c'est qu'elle S'OUVRE, que le coup N'EST PAS
## joué tant qu'elle est ouverte, et qu'il l'est dès qu'on la referme.
##
## ⚠️ LA MESURE EST DIRECTE, ET ELLE NE PARIE SUR AUCUN DÉ : le journal est vidé avant l'appel, il doit rester VIDE
## tant que la fenêtre est ouverte (c'est cela, « le coup attend »), et il doit porter la ligne du coup après le clic —
## qu'il ait porté ou raté, puisque toute issue s'écrit.
func test_la_fenetre_du_coup_retient_le_coup_jusqu_au_clic() -> void:
	var nom := "La fenêtre du coup s'ouvre avant la frappe, et le tour reprend quand on la referme"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ ASSEZ DE POINTS DE VIE POUR SURVIVRE AU COUP : on veut la ligne DU COUP, pas celle d'une chute derrière.
	monstre.pv_max = 9999
	monstre.pv_actuels = 9999
	_au_tour_de(ecran, heros)
	ecran.label_journal.text = ""

	# ⚠️ ALLUMÉE, ET L'APPEL N'ATTEND PAS : c'est justement l'instant où le coup est suspendu qu'on veut regarder.
	# ⚠️⚠️ ET AVEC LES CONDITIONS DE LA FENÊTRE : système SRPG et mode STRATÉGIQUE (voir `fenetre_du_coup`).
	ecran.regles = ReglesStrategiques.new()
	ecran.fenetre_du_coup = true
	_preparer_la_fenetre_srpg_strategique()
	ecran._frapper(heros, monstre)

	var fenetre: PopupDuCoup = ecran._fenetre_du_coup
	_verifier(fenetre != null, "L'écran se dote d'une fenêtre de coup")
	if fenetre == null:
		ecran.queue_free()
		_fin(nom)
		return
	_verifier(fenetre.visible, "…elle s'ouvre sur le coup")
	# ⭐⭐⭐⭐ LE COUP S'ÉCRIT MAINTENANT À L'INSTANT OÙ IL PORTE, ET PLUS APRÈS LE CLIC (22 déc. 2026, demande de
	# l'auteur : « on synchronise également l'affichage du journal et de la barre de vie avec cet instant ») : le récit
	# suit l'animation au lieu d'arriver une fois la fenêtre refermée.
	#
	# ⚠️⚠️ ET SANS GESTE À REGARDER, CET INSTANT EST IMMÉDIAT : les créatures d'ici n'ont aucune série — c'est le cas de
	# tout le catalogue aujourd'hui, deux fiches mises à part —, donc la fenêtre n'a rien à attendre et la ligne part
	# avec l'ouverture. C'est l'essai du duel qui mesure l'attente quand il y a vraiment un geste (voir le 5. et le 6.).
	#
	# ⚠️ LA FENÊTRE N'EN RETIENT PAS MOINS LE TOUR : l'écran attend toujours son clic, et c'est ce que la suite éprouve.
	_verifier(
		not ecran.label_journal.text.is_empty(),
		"⭐⭐ Le coup s'écrit à l'instant où il porte — sans geste à regarder, cet instant est immédiat"
	)

	# ⭐ LE CLIC DU JOUEUR — la seule chose qui libère le tour (voir PopupDuCoup.fermer).
	fenetre.fermer()
	await get_tree().process_frame
	await get_tree().process_frame

	_verifier(not fenetre.visible, "Elle se referme au clic")
	_verifier(
		not ecran.label_journal.text.is_empty(),
		"…et le coup se joue alors, et s'écrit (porté ou raté, toute issue s'écrit)"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LA FENÊTRE D'UN COUP EST RÉSERVÉE AU SYSTÈME SRPG ET AU MODE STRATÉGIQUE (25 déc. 2026, demande de
## l'auteur : « uniquement système SRPG + mode STRATÉGIQUE pour cette fenêtre »). Ses vignettes sont les sprites du
## SRPG, pas ceux des autres systèmes, et les animations de combat appartiennent au mode stratégique.
##
## ⚠️ LES TROIS FACES QUI DOIVENT LA FERMER SONT ÉPROUVÉES : un autre système en stratégique (d100, et d20 qui
## n'entre déjà pas dans la famille d100), et le SRPG hors du mode stratégique. La fenêtre ne doit même pas être
## construite dans ces cas-là.
func test_la_fenetre_du_coup_est_reservee_au_srpg_en_mode_strategique() -> void:
	var nom := "La fenêtre du coup ne s'ouvre qu'au système SRPG et en mode stratégique"
	_debut(nom)
	var configuration_avant := ConfigurationPartie.get_active()
	var systeme_avant: int = GameState.systeme_de_regles
	var essais: Array = [
		{
			"libelle": "d100 en stratégique",
			"systeme": GameConstants.SystemeRegles.D100,
			"mode": GameConstants.ModeDeCombat.STRATEGIQUE,
			"regles": ReglesD100.new(),
		},
		{
			"libelle": "SRPG hors stratégique",
			"systeme": GameConstants.SystemeRegles.SRPG,
			"mode": GameConstants.ModeDeCombat.CLASSIQUE,
			"regles": ReglesStrategiques.new(),
		},
		{
			"libelle": "d20 en stratégique",
			"systeme": GameConstants.SystemeRegles.D20,
			"mode": GameConstants.ModeDeCombat.STRATEGIQUE,
			"regles": ReglesD20.new(),
		},
	]
	for essai in essais:
		_configurer_pour_la_fenetre_du_coup(essai["systeme"], essai["mode"])
		var ecran: Variant = _une_partie()
		ecran.regles = essai["regles"]
		ecran.fenetre_du_coup = true
		var heros: FicheEntite = ecran.equipe[0]
		var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
		_verifier(monstre != null, "Un adversaire est posé pour l'essai « %s »" % essai["libelle"])
		if monstre != null:
			_verifier(
				not ecran._ouvrir_la_fenetre_du_coup(heros, monstre),
				"La fenêtre reste fermée pour « %s »" % essai["libelle"]
			)
			_verifier(
				ecran._fenetre_du_coup == null,
				"…et aucune fenêtre n'est même construite pour « %s »" % essai["libelle"]
			)
		ecran.queue_free()
		await get_tree().process_frame

	_preparer_la_fenetre_srpg_strategique()
	var ecran_ok: Variant = _une_partie()
	ecran_ok.regles = ReglesStrategiques.new()
	ecran_ok.fenetre_du_coup = true
	var heros_ok: FicheEntite = ecran_ok.equipe[0]
	var monstre_ok: FicheEntite = ecran_ok._cible_la_plus_proche(heros_ok)
	_verifier(monstre_ok != null, "Un adversaire est posé pour l'essai SRPG en stratégique")
	if monstre_ok != null:
		_verifier(
			ecran_ok._ouvrir_la_fenetre_du_coup(heros_ok, monstre_ok),
			"La fenêtre s'ouvre au système SRPG en mode stratégique"
		)
		_verifier(
			ecran_ok._fenetre_du_coup != null and ecran_ok._fenetre_du_coup.visible,
			"…et elle est bien visible"
		)
	ecran_ok.queue_free()
	await get_tree().process_frame
	GameState.systeme_de_regles = systeme_avant
	ConfigurationPartie.active = configuration_avant
	_fin(nom)


## ==============================================================================
## 4 ter. LA FENÊTRE NE MONTRE QUE LES SPRITES, SES INFORMATIONS SONT DANS SA BANDE
## ==============================================================================

## ⭐⭐⭐ (22 déc. 2026, demande de l'auteur : « dans cette fenêtre ce serait bien d'avoir uniquement le sprite et
## d'afficher les infos ailleurs »).
##
## ⚠️⚠️ CE QUI EST REGARDÉ ICI, C'EST LA SÉPARATION : la vignette ne montre plus que son image (son habillage est éteint,
## voir `HeroBattleCard.cacher_les_infos`), et chaque côté porte une BANDE où l'on retrouve son nom, ses deux réserves et
## ses chiffres — plus ses états en cours, qui se lisaient sur le sprite.
##
## ⚠️ LA GÉOMÉTRIE EST VERROUILLÉE DU MÊME COUP : cacher l'habillage ne doit ni déplacer ni redimensionner l'image (le
## ×2,5 du duel et le resserrement des corps à corps se règlent dessus). ⭐ ET L'IMAGE DOIT RESTER VISIBLE : un Control
## caché plutôt que rendu invisible sort de la mise en page, la place de l'image s'effondre, et le sprite DISPARAÎT —
## c'est arrivé pendant l'écriture de cette fonction, et c'est pour cela que l'essai le regarde.
##
## ⚠️ L'ESSAI NE RECOPIE AUCUNE MISE EN FORME : le texte attendu d'une réserve est celui de la RÈGLE (`texte_des_pv` /
## `texte_des_mp`, dans `hero_battle_card.gd`), et le nombre de pastilles attendu est celui que la fiche déclare
## (`get_effets_actifs`). Une réserve écrite deux fois finirait par dire deux choses différentes.
func test_le_duel_ne_montre_que_les_sprites_et_range_ses_infos_dans_sa_bande() -> void:
	var nom := "La fenêtre d'un duel ne montre que les sprites, et range ses informations dans sa bande"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ ASSEZ DE POINTS DE VIE POUR SURVIVRE AU COUP : on regarde la fenêtre, pas une chute derrière.
	monstre.pv_max = 9999
	monstre.pv_actuels = 9999

	# ⚠️ LES DEUX COMBATTANTS DOIVENT AVOIR UNE IMAGE DE COMBAT : le miroir du duel ne s'applique qu'à elle (un portrait
	# se donne de face et n'est jamais retourné, voir `PopupDuCoup._remplir_un_cote`) — sans quoi l'essai regarderait un
	# cas qui ne se produit pas en jeu. L'image elle-même n'a aucune importance : c'est le SENS qui est éprouvé.
	for pour in [heros, monstre]:
		if pour.sprite == null:
			pour.sprite = load("res://Assets/Icons/icon.svg") as Texture2D

	# ⭐ UN ÉTAT EN COURS, posé par la PORTE DU JEU (la même que le bouton « Défense » du plateau) : c'est ce qui se
	# lisait sur le sprite, et qui doit maintenant se lire dans la bande.
	ActionsDeCombat.poser_la_defense(monstre)
	_au_tour_de(ecran, heros)
	ecran.regles = ReglesStrategiques.new()
	ecran.fenetre_du_coup = true
	_preparer_la_fenetre_srpg_strategique()
	ecran._frapper(heros, monstre)

	var fenetre: PopupDuCoup = ecran._fenetre_du_coup
	_verifier(fenetre != null, "L'écran se dote d'une fenêtre de coup")
	if fenetre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ DEUX IMAGES, LE TEMPS QUE LES BANDES ET LES VIGNETTES AIENT LEUR TAILLE : c'est d'elle que se déduit la place
	# de l'image (voir `HeroBattleCard._placer_l_image`).
	await get_tree().process_frame
	await get_tree().process_frame

	# 1. LES DEUX SPRITES, ET RIEN D'AUTRE : l'habillage des vignettes est éteint, et leur image est toujours là.
	for cote in [["attaquant", fenetre.vignette_attaquant], ["défenseur", fenetre.vignette_defenseur]]:
		var vignette: Variant = cote[1]
		_verifier(vignette != null, "La fenêtre a sa vignette de %s" % cote[0])
		if vignette == null:
			continue
		_verifier(
			vignette.a_les_infos_cachees(),
			"⭐ La vignette de %s ne montre plus que son image" % cote[0]
		)
		var image := vignette.find_child("ImagePerso", true, false) as Node2D
		_verifier(
			image != null and image.is_visible_in_tree(),
			"⭐⭐ …et son image reste VISIBLE (c'est le piège de cette séparation)"
		)
		var etiquette_nom := vignette.find_child("LabelNom", true, false) as Label
		_verifier(
			etiquette_nom != null and is_zero_approx(etiquette_nom.modulate.a),
			"…et le nom de la vignette ne se dessine plus sur le sprite"
		)

	# 2. LES INFORMATIONS SONT DANS LA BANDE, des deux côtés : le nom, la barre de vie et celle de magie (avec la valeur
	# de la règle écrite dessus), les états en cours, et les chiffres du coup.
	var regle_de_la_vignette := load("res://Scenes/Hub/hero_battle_card.gd")
	for cote in [["attaquant", fenetre.lignes_attaquant, heros], ["défenseur", fenetre.lignes_defenseur, monstre]]:
		var bande: VBoxContainer = cote[1]
		var fiche: FicheEntite = cote[2]
		_verifier(bande != null, "La fenêtre a sa bande de %s" % cote[0])
		if bande == null:
			continue
		_verifier(_la_bande_ecrit(bande, fiche.nom), "⭐⭐ La bande de %s porte son nom" % cote[0])
		var vie := bande.find_child("ReservePV", true, false) as TextureProgressBar
		_verifier(vie != null, "…sa barre de vie")
		if vie != null:
			_egal(
				(vie.get_node("Valeur") as Label).text,
				regle_de_la_vignette.texte_des_pv(fiche),
				"⭐ …dont la valeur est écrite comme la règle l'écrit (les PV empruntés compris)"
			)
		var magie := bande.find_child("ReserveMP", true, false) as TextureProgressBar
		_verifier(magie != null, "…sa barre de magie")
		if magie != null:
			_egal(
				(magie.get_node("Valeur") as Label).text,
				regle_de_la_vignette.texte_des_mp(fiche),
				"…et celle de magie, écrite par la même règle"
			)
		_verifier(
			_la_bande_ecrit(bande, Traduction.texte(PopupDuCoup.MOT_DE_DEGATS)),
			"…et les chiffres du coup (les dégâts au moins, quel que soit le système de règles)"
		)

	# 3. LES ÉTATS EN COURS ONT SUIVI : le défenseur se met en garde, sa pastille apparaît dans SA bande — c'est le
	# défaut de l'auteur, qui les voyait se dessiner sur le sprite (« son animation n'est plus alignée »).
	var a_une_pastille := false
	var pastilles := fenetre.lignes_defenseur.find_child("Pastilles", true, false) as HBoxContainer
	_verifier(pastilles != null, "La bande du défenseur a sa place pour les états en cours")
	if pastilles != null:
		a_une_pastille = pastilles.get_child_count() > 0
		_egal(
			pastilles.get_child_count(),
			monstre.get_effets_actifs().size(),
			"⭐ La bande montre une pastille par état en cours de la fiche"
		)
	_verifier(a_une_pastille, "⭐⭐ …et la garde du défenseur s'y voit (elle ne se dessine plus sur le sprite)")

	# 4. LE SENS DU DUEL : LES DEUX SE FONT FACE (22 déc. 2026, retour de l'auteur : « l'animation d'attaque se fait du
	# mauvais côté (et l'idle aussi en fait tout semble inversé) »).
	#
	# ⚠️⚠️ LE DESSIN DE COMBAT REGARDE À GAUCHE — mesuré sur une planche-contact agrandie des images extraites (la hache
	# part vers la gauche, la convention de Fire Emblem où l'arme pointe vers l'adversaire), et c'est le MÊME sens que le
	# profil des bandes de map que l'auteur a validé en jeu. C'est donc l'ATTAQUANT — celui de gauche — qu'on retourne :
	# sans ce miroir il tournerait le dos à sa cible, et son animation d'attaque partirait du mauvais côté. Le défenseur
	# garde le dessin tel quel, et il regarde vers l'attaquant.
	var image_attaquant := fenetre.vignette_attaquant.find_child("ImagePerso", true, false) as Node2D
	var image_defenseur := fenetre.vignette_defenseur.find_child("ImagePerso", true, false) as Node2D
	_verifier(image_attaquant != null and image_defenseur != null, "Les deux vignettes ont leur image")
	if image_attaquant != null and image_defenseur != null:
		_verifier(
			_est_retournee(image_attaquant),
			"⭐⭐ L'attaquant, à gauche, est retourné : il regarde vers sa cible"
		)
		_verifier(
			not _est_retournee(image_defenseur),
			"⭐⭐ …et le défenseur, à droite, garde son dessin : il regarde vers l'attaquant"
		)

	# 5. UN COUP RATÉ, PUIS UN COUP PORTÉ (22 déc. 2026, retour de l'auteur : « je ne vois toujours pas d'esquive quand
	# il devrait y en avoir une »).
	#
	# ⚠️⚠️ L'ESSAI FABRIQUE LA SÉRIE QU'IL ÉPROUVE : les clips du raté et de l'esquive ne doivent exister que pour lui,
	# et une planche du catalogue changerait sous ses pieds (l'auteur réimporte ses classes une par une). C'est aussi ce
	# qui rend l'essai déterministe — il ne parie sur aucun dé.
	#
	# ⭐⭐⭐ ET LE RATÉ SE VOIT DES DEUX CÔTÉS : le défenseur joue son esquive, et l'ATTAQUANT joue le geste de son coup
	# raté (le mode 12 de sa planche, `attack_missed`) — sans quoi un raté n'aurait AUCUN témoin quand la planche d'en
	# face ne sait pas esquiver, ce qui est le cas de presque tout le catalogue aujourd'hui.
	var gestes := _une_serie_de_gestes([
		&"idle", &"attack", &"attack_missed", &"attack_critical", &"attack_ranged", &"attack_critical_ranged",
		&"dodge", &"hurt",
	])
	for pour in [heros, monstre]:
		pour.animations = gestes
	fenetre.ouvrir(ecran.regles, heros, monstre, null, true, false)
	await get_tree().process_frame
	await get_tree().process_frame

	fenetre.jouer_les_gestes(false)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack_missed",
		"⭐⭐ UN COUP RATÉ joue le geste du raté, du côté de celui qui frappe"
	)
	# ⭐⭐⭐⭐ MAIS LE DÉFENSEUR, LUI, N'A PAS ENCORE BOUGÉ (22 déc. 2026, demande de l'auteur : « comme ça se joue
	# exactement en même temps c'est un peu bancal »).
	#
	# ⚠️⚠️ C'EST TOUT LE CORRECTIF, ET IL SE MESURE ICI : l'attaquant part TOUT DE SUITE (il lève sa hache), l'autre
	# encaisse PLUS TARD — jamais les deux ensemble. Autrement dit l'animation du défenseur n'est pas déclenchée par
	# `jouer_les_gestes` mais par l'INSTANT DU COUP, qui est le seul à savoir quand la hache descend (voir le 6.).
	_egal(
		_le_clip_joue(fenetre.vignette_defenseur), &"idle",
		"⭐⭐⭐ À CET INSTANT, LE DÉFENSEUR TIENT ENCORE SON REPOS : il ne réagit pas en même temps que le coup part"
	)
	fenetre.jouer_la_reaction_du_defenseur(false)
	_egal(
		_le_clip_joue(fenetre.vignette_defenseur), &"dodge",
		"⭐⭐ …et c'est À L'INSTANT DU COUP qu'il ESQUIVE, du côté de celui qui l'a évité"
	)

	fenetre.jouer_les_gestes(true)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack",
		"…et un coup PORTÉ joue l'attaque ordinaire, pas le geste du raté"
	)
	fenetre.jouer_la_reaction_du_defenseur(true)
	_egal(
		_le_clip_joue(fenetre.vignette_defenseur), &"hurt",
		"…tandis que le défenseur joue ce qu'il a pour encaisser (`hurt` — « touche » dans les mots de l'auteur)"
	)

	# ⭐⭐⭐⭐⭐ UN COUP CRITIQUE A SON PROPRE GESTE (22 déc. 2026, demande de l'auteur : « Celle-ci il faut qu'on la
	# branche sur un coup critique du coup »).
	#
	# ⚠️⚠️ LE GESTE EXISTAIT DEPUIS LE DÉBUT, ET RIEN NE LE JOUAIT : la planche de FE décrit son attaque critique à part
	# entière (mode 3 du `.txt` — la hache tourne longuement avant de descendre, 75 images contre 22), l'extraction
	# l'avait retenue sous le nom `attack_critical`, et un coup critique se racontait donc comme un coup ordinaire.
	#
	# ⚠️⚠️ ET LE COUP N'Y PORTE PAS AU MÊME ENDROIT DU GESTE (0,44 contre 0,37, deux parts mesurées sur le `.txt` de la
	# planche) : c'est la seconde vérification, et elle seule dit si la part suit bien le CLIP joué.
	fenetre.jouer_les_gestes(true, false, true)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack_critical",
		"⭐⭐⭐ Un COUP CRITIQUE joue le geste critique de la planche, celui que rien ne jouait"
	)
	_egal(
		fenetre.instant_de_l_impact(),
		fenetre.vignette_attaquant.duree_du_geste_en_cours() * GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE_CRITIQUE,
		"⭐⭐ …et l'instant du coup est celui du CRITIQUE : la part suit le clip joué, pas le verdict du coup"
	)

	# ⭐⭐⭐⭐⭐ ET UN COUP À PLUS D'UNE CASE JOUE LE GESTE LANCÉ (22 déc. 2026, règle de l'auteur : « exactement dès qu'on
	# est à plus d'une case » ; noms validés par lui : « attack_ranged / attack_critical_ranged c'est parfait avec ces
	# noms »).
	#
	# ⚠️⚠️ LA DISTANCE EST CELLE DU COUP, EN CASES, ET C'EST L'ÉCRAN QUI LA DONNE : au contact (le seuil vit dans
	# `GameConstants.CASES_DU_CONTACT`, et l'essai le LIT au lieu de recopier « 1 ») l'arme frappe, au-delà elle est
	# lancée. C'est la même hache qui frappe ou qui se jette — jamais une autre arme, et c'est bien pour ça que la
	# portée de l'arme ne suffirait pas à décider.
	fenetre.jouer_les_gestes(true, false, false, GameConstants.CASES_DU_CONTACT + 1)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack_ranged",
		"⭐⭐⭐ Un coup à plus d'une case joue le geste LANCÉ de l'arme"
	)
	fenetre.jouer_les_gestes(true, false, true, GameConstants.CASES_DU_CONTACT + 1)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack_critical_ranged",
		"⭐⭐ …et une critique lancée joue la sienne (le mode 6 de la planche FE)"
	)
	fenetre.jouer_les_gestes(true, false, false, GameConstants.CASES_DU_CONTACT)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack",
		"⭐⭐ …tandis qu'AU CONTACT c'est le geste de contact, au seuil même"
	)
	fenetre.jouer_les_gestes(false, false, false, GameConstants.CASES_DU_CONTACT + 1)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack_ranged",
		"⭐⭐⭐ UN JET QUI RATE RESTE UN JET : la planche n'a pas de geste de raté à distance, on garde le lancer"
	)

	# ⚠️ ET UNE PLANCHE QUI IGNORE LE RATÉ NE TOMBE PAS SUR SON REPOS : elle reçoit son attaque ordinaire (sans quoi un
	# raté ferait s'asseoir le combattant, voir `PopupDuCoup._geste_de_l_attaquant`).
	var sans_rate := _une_serie_de_gestes([&"idle", &"attack"])
	for pour in [heros, monstre]:
		pour.animations = sans_rate
	fenetre.ouvrir(ecran.regles, heros, monstre, null, true, false)
	await get_tree().process_frame
	await get_tree().process_frame
	fenetre.jouer_les_gestes(false)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack",
		"⭐ Une planche sans geste de raté joue son attaque ordinaire, jamais son repos"
	)
	# ⭐⭐⭐⭐ ET ELLE FAIT DE MÊME SUR UN CRITIQUE : le geste critique se DEMANDE à la planche, et une planche qui ne l'a
	# pas reçoit son attaque ordinaire — jamais son repos (le piège que `sait_jouer` évite), et l'instant du coup reste
	# alors celui de l'attaque ordinaire. C'est la preuve que la part appartient au CLIP, et pas au verdict du coup.
	fenetre.jouer_les_gestes(false, false, true)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack",
		"⭐⭐⭐ Une planche SANS geste critique joue son attaque ordinaire, elle aussi"
	)
	fenetre.jouer_les_gestes(true, false, false, GameConstants.CASES_DU_CONTACT + 1)
	_egal(
		_le_clip_joue(fenetre.vignette_attaquant), &"attack",
		"⭐⭐⭐ …et une planche SANS geste lancé garde son geste de contact, même à distance"
	)
	_egal(
		fenetre.instant_de_l_impact(),
		fenetre.vignette_attaquant.duree_du_geste_en_cours() * GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE,
		"⭐⭐ …et l'instant reste celui de l'attaque ordinaire : la part suit le clip qui part vraiment"
	)

	# 6. L'INSTANT DU COUP, ET LA BARRE DE VIE QUI TOMBE AVEC LUI (22 déc. 2026, demande de l'auteur : « pourrais-tu
	# estimer en regardant l'animation de l'attaque l'instant où la hache est légèrement "coupée" […] et on synchronise
	# également l'affichage du journal et de la barre de vie avec cet instant »).
	#
	# ⚠️⚠️ L'ESSAI NE RECOPIE PAS LA PART MESURÉE SUR LA PLANCHE FE : il la LIT où elle vit
	# (`GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE`) et vérifie que c'est bien elle qui décide — la même règle que pour
	# toutes les valeurs du catalogue, qui sont « amenées à être modifiées ». Il ne recopie pas davantage la durée du
	# geste : il la demande à la vignette.
	_egal(
		fenetre.instant_de_l_impact(),
		fenetre.vignette_attaquant.duree_du_geste_en_cours() * GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE,
		"⭐⭐⭐ L'instant du coup se mesure SUR LE GESTE de l'attaquant, à la part que porte GameConstants"
	)
	_verifier(
		fenetre.instant_de_l_impact() > 0.0,
		"⭐⭐ …et il n'est pas nul : le coup ne porte pas au premier centième du geste"
	)

	# ⚠️⚠️ LA BLESSURE EST FABRIQUÉE À LA MAIN, ET C'EST VOULU : ce que l'essai éprouve n'est pas la règle des dégâts —
	# elle a les siennes, et d'autres essais les couvrent —, mais l'AFFICHAGE : la bande montre la vie d'AVANT tant que
	# la hache n'est pas descendue, puis relit la fiche. Il n'emprunte donc aucune donnée du catalogue.
	var vie_d_avant := monstre.pv_actuels
	monstre.pv_actuels = maxi(1, vie_d_avant - 5)
	_verifier(
		monstre.pv_actuels < vie_d_avant,
		"L'essai a bien blessé le défenseur (sans quoi sa barre ne pourrait pas baisser)"
	)
	fenetre.ouvrir(ecran.regles, heros, monstre, null, true, false, null, vie_d_avant)
	await get_tree().process_frame
	await get_tree().process_frame
	var barre_de_vie := fenetre.lignes_defenseur.find_child("ReservePV", true, false) as TextureProgressBar
	_verifier(barre_de_vie != null, "La bande du défenseur porte bien sa barre de vie")
	if barre_de_vie != null:
		_egal(
			int(barre_de_vie.value), vie_d_avant,
			"⭐⭐ LA BANDE MONTRE D'ABORD LA VIE D'AVANT LE COUP, celle que l'écran lui a donnée en l'ouvrant"
		)
		fenetre.jouer_la_reaction_du_defenseur(true)
		_egal(
			int(barre_de_vie.value), monstre.pv_actuels,
			"⭐⭐⭐ …ET ELLE TOMBE À L'INSTANT DU COUP, en relisant la fiche (les dégâts, eux, étaient appliqués depuis le début)"
		)
		var valeur := barre_de_vie.get_node_or_null("Valeur") as Label
		_verifier(valeur != null, "…et le chiffre écrit sur la barre suit la même règle")
		if valeur != null:
			# ⚠️ LA RÈGLE EST CHARGÉE, PAS RECOPIÉE (même porte que la section 2) : c'est elle qui écrit une réserve,
			# une seule fois dans tout le jeu, les PV empruntés compris.
			var la_regle_de_la_vignette := load("res://Scenes/Hub/hero_battle_card.gd")
			_egal(
				valeur.text, la_regle_de_la_vignette.texte_des_pv(monstre),
				"…il est écrit par la règle de la vignette, une seule fois dans tout le jeu"
			)

	# 7. LE VERDICT D'UN COUP DIT AUSSI S'IL EST CRITIQUE, ET C'EST TOUT CE QUE L'ÉCRAN LIT (22 déc. 2026).
	#
	# ⚠️⚠️ LA FENÊTRE NE DEVINE PAS UN CRITIQUE : elle le REÇOIT (voir `CombatTactique._frapper`, qui passe
	# `coup["critique"]`). Encore faut-il que le verdict le porte — c'est ce que cette vérification tient, et c'est un
	# CONTRAT entre la résolution des règles et l'affichage, pas une donnée du catalogue : elle frappe pour de vrai, avec
	# les règles de la partie, et regarde ce que le rapport contient.
	var rapport := ActionsDeCombat.resoudre_un_coup(ecran.regles, heros, monstre)
	_verifier(
		rapport.has("critique"),
		"⭐⭐⭐ Le verdict d'un coup dit AUSSI s'il est critique — c'est la clé que la fenêtre lit"
	)
	_verifier(
		not bool(rapport["critique"]) or bool(rapport["touche"]),
		"⭐⭐ …et un critique est toujours un coup qui touche (les règles donnent les deux par la même issue)"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 4 quinquies. LA HAUTEUR DES SPRITES DANS LE DUEL (23 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ LA FENÊTRE D'UN DUEL DESCEND SES DEUX SPRITES (23 déc. 2026, demande de l'auteur, mesurée sur une capture de
## cette fenêtre : « on peut baisser les herocard qui affichent l'animation du sprite de 24px »).
##
## ⚠️⚠️ L'ESSAI NE RECOPIE PAS LE CHIFFRE : il lit `GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL` là où il vit (les
## réglages « sont amenés à être modifiés ») et vérifie que c'est bien LUI que la fenêtre a posé — sur les DEUX vignettes,
## puisqu'un duel en descend deux.
##
## ⚠️ CE QUI EST TENU ICI, C'EST LE BRANCHEMENT : une ligne qu'on peut perdre en retouchant `ouvrir`, et rien ne le dirait
## avant que l'auteur ne le voie à l'écran. La valeur elle-même est éprouvée par la suite de la vignette
## (`Tests/test_images_de_combat.gd::test_la_vignette_descend_son_image_sur_commande`).
##
## ⚠️ ELLE SE MESURE CONTRE ZÉRO DANS LE MÊME ÉTAT DE MISE EN PAGE : c'est le seul moyen d'isoler la descente sans
## recopier la formule de placement de la vignette (place, grossissement, cadrage du corps et des pieds).
func test_le_duel_descend_ses_deux_sprites() -> void:
	var nom := "La fenêtre d'un duel descend ses deux sprites, et zéro les remet en place"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ ASSEZ DE POINTS DE VIE POUR SURVIVRE AU COUP : on regarde la hauteur de la fenêtre, pas une chute derrière.
	monstre.pv_max = 9999
	monstre.pv_actuels = 9999
	# ⚠️ LES DEUX COMBATTANTS DOIVENT AVOIR UNE IMAGE DE COMBAT : la descente porte sur elle, et le duel ne montre rien
	# d'autre. L'image elle-même n'a aucune importance.
	for pour in [heros, monstre]:
		if pour.sprite == null:
			pour.sprite = load("res://Assets/Icons/icon.svg") as Texture2D

	_au_tour_de(ecran, heros)
	ecran.regles = ReglesStrategiques.new()
	ecran.fenetre_du_coup = true
	_preparer_la_fenetre_srpg_strategique()
	ecran._frapper(heros, monstre)

	var fenetre: PopupDuCoup = ecran._fenetre_du_coup
	_verifier(fenetre != null, "L'écran se dote d'une fenêtre de coup")
	if fenetre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ DEUX IMAGES, LE TEMPS QUE LES VIGNETTES AIENT LEUR TAILLE : c'est d'elle que se déduit la place de l'image.
	await get_tree().process_frame
	await get_tree().process_frame

	var descente: float = GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL
	for cote in [["attaquant", fenetre.vignette_attaquant], ["défenseur", fenetre.vignette_defenseur]]:
		var vignette: Variant = cote[1]
		_verifier(vignette != null, "La fenêtre a sa vignette de %s" % cote[0])
		if vignette == null:
			continue
		var image := vignette.find_child("ImagePerso", true, false) as Node2D
		_verifier(image != null, "…et son image")
		if image == null:
			continue
		var pose := image.position
		vignette.descendre_l_image(0.0)
		_verifier(
			is_equal_approx(pose.y - image.position.y, descente),
			"⭐⭐ Le sprite de %s est descendu d'exactement la descente du duel (%.1f px)" % [cote[0], descente]
		)
		_verifier(
			is_equal_approx(pose.x, image.position.x),
			"…et la descente ne l'a pas déplacé sur le côté"
		)
		vignette.descendre_l_image(descente)
		_verifier(
			image.position.is_equal_approx(pose),
			"…et la redemander le remet exactement où la fenêtre l'avait posé"
		)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 4 quinquies. LA PLACE DES DEUX CORPS DANS LE DUEL (24 déc. 2026)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE DUEL NE RAPPROCHE SES DEUX CORPS QUE QUAND LE COUP SE PORTE DE PRÈS (24 déc. 2026, défaut signalé par
## l'auteur : « attaques à distance : les distances des sprites sont fausses, les deux combattants sont l'un sur l'autre »,
## capture d'un duel « hachette contre hache de fer » à l'appui).
##
## ⚠️⚠️ LA CAUSE ÉTAIT UNE CONFUSION ENTRE DEUX NOTIONS QUE LE PROJET SÉPARE PARTOUT AILLEURS : la fenêtre se resserrait
## sur la **PORTÉE DE L'ARME** (le « range = 1/2 » de la demande du 22 déc.) pendant que le geste, lui, se choisissait par
## la **DISTANCE EN CASES** (voir `GameConstants.CASES_DU_CONTACT`). Une hachette — portée 2, donc resserrée — jetée
## depuis deux cases mettait donc les deux figures au même endroit.
##
## ⚠️ LA PORTÉE DE L'ARME DE L'ESSAI EST 2, ET C'EST LA SEULE QUI DISTINGUE LES DEUX RÈGLES : à 1, les deux resserrent ;
## à 3 et plus, aucune ne resserre. Un essai qui prendrait une arme de portée 5 passerait avec l'ancien code comme avec le
## nouveau — il ne prouverait rien.
##
## ⚠️ LA MESURE SE FAIT CONTRE ZÉRO, DANS LE MÊME ÉTAT DE MISE EN PAGE : c'est le seul moyen d'isoler l'écart sans
## recopier la formule de placement de la vignette (place, grossissement, cadrage du corps et des pieds).
func test_le_duel_ne_resserre_que_les_coups_portes_de_pres() -> void:
	var nom := "Le duel ne rapproche ses deux corps que quand le coup se porte de près"
	_debut(nom)

	var regles := ReglesStrategiques.new()
	var attaquant := _un_heros("L'attaquant de l'essai")
	var defenseur := _un_monstre("Le défenseur de l'essai")
	_ses_images_du_duel(attaquant, defenseur)
	var arme := _une_arme_de_l_essai(attaquant, 2)
	_verifier(
		arme != null and attaquant.get_arme_equipee() == arme,
		"L'attaquant tient une arme de portée 2 (le cas de la hachette de l'auteur)"
	)

	var fenetre := (load(POPUP_DU_COUP) as PackedScene).instantiate() as PopupDuCoup
	_verifier(fenetre != null, "La fenêtre du duel se charge")
	if fenetre == null:
		_fin(nom)
		return
	add_child(fenetre)
	var decor := _une_image_du_combat(
		int(GameConstants.FORMAT_DES_DECORS_DE_COMBAT.x), int(GameConstants.FORMAT_DES_DECORS_DE_COMBAT.y)
	)

	# 1. AU CONTACT : les deux corps viennent vers le centre, chacun de son côté.
	fenetre.ouvrir(regles, attaquant, defenseur, decor, true, false, null, -1, GameConstants.CASES_DU_CONTACT)
	await get_tree().process_frame
	await get_tree().process_frame
	_le_duel_ecarte(fenetre, PopupDuCoup.RESSERREMENT_DU_CORPS_A_CORPS, "au contact")

	# 2. AU-DELÀ, PLUS RIEN — le cas de la hachette jetée, et celui du javelot.
	for distance in [GameConstants.CASES_DU_CONTACT + 1, GameConstants.CASES_DU_CONTACT + 4]:
		fenetre.ouvrir(regles, attaquant, defenseur, decor, true, false, null, -1, distance)
		await get_tree().process_frame
		await get_tree().process_frame
		_le_duel_ecarte(fenetre, 0.0, "un coup à %d case(s), avec une arme de portée %d" % [distance, arme.portee])

	remove_child(fenetre)
	fenetre.queue_free()
	_fin(nom)


## ⭐⭐⭐⭐⭐ ET C'EST L'ÉCRAN QUI LUI DIT DE QUELLE DISTANCE LE COUP PART (24 déc. 2026) : la fenêtre ne voit pas le
## plateau, donc une distance qu'on oublierait de lui transmettre la ferait retomber sur la portée de l'arme — le défaut
## ci-dessus, pris par l'autre bout.
##
## ⚠️⚠️ L'ESSAI PASSE PAR `_frapper`, LA VRAIE PORTE D'UN COUP : c'est le BRANCHEMENT qu'il éprouve (l'écran mesure, la
## fenêtre reçoit), pas la règle — celle-ci est tenue par l'essai précédent, qui monte la fenêtre seul.
func test_l_ecran_donne_la_distance_du_coup_a_la_fenetre() -> void:
	var nom := "L'écran donne la distance du coup à la fenêtre du duel"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ ASSEZ DE POINTS DE VIE POUR ENCAISSER LE COUP : on regarde la place des deux corps, pas une chute derrière.
	monstre.pv_max = 9999
	monstre.pv_actuels = 9999
	_ses_images_du_duel(heros, monstre)

	# ⭐⭐⭐ ON L'ÉLOIGNE À LA DISTANCE QUI SÉPARE LES DEUX RÈGLES, et on la LIT ensuite sur le plateau : l'essai ne parie
	# sur aucune case du déploiement, il en CHERCHE une libre à la bonne distance. ⚠️ On écarte les autres occupants
	# d'abord — un corps large posé à l'aveugle recouvrirait la case d'un voisin.
	var voulue := GameConstants.CASES_DU_CONTACT + 1
	var camp: int = ecran.plateau.camp_de(monstre)
	var taille: Vector2i = ecran.plateau.taille_de(monstre)
	for autre in ecran.plateaux_occupants():
		if autre != heros and autre != monstre:
			ecran.plateau.retirer(autre)
	var ailleurs := _une_case_libre_a_distance(ecran, monstre, heros, voulue)
	_verifier(ailleurs != Vector2i(-1, -1), "Le plateau a une case libre à %d cases du héros" % voulue)
	if ailleurs == Vector2i(-1, -1):
		ecran.queue_free()
		_fin(nom)
		return
	ecran.plateau.retirer(monstre)
	_verifier(ecran.plateau.poser(monstre, ailleurs, camp, taille), "L'adversaire s'y tient")
	var distance: int = ecran.plateau.distance_des_corps(
		ecran.plateau.origine_de(heros), ecran.plateau.taille_de(heros),
		ecran.plateau.origine_de(monstre), taille
	)
	_egal(distance, voulue, "…et les deux corps sont bien à cette distance")

	_au_tour_de(ecran, heros)
	ecran.regles = ReglesStrategiques.new()
	ecran.fenetre_du_coup = true
	_preparer_la_fenetre_srpg_strategique()
	# ⚠️ UNE ARME DE PORTÉE 2 À LA MAIN : à portée 1 le coup serait hors d'allonge, et à 3 et plus les deux règles
	# s'accorderaient — on ne regarderait alors rien du tout.
	_une_arme_de_l_essai(heros, 2)
	ecran._frapper(heros, monstre)

	var fenetre: PopupDuCoup = ecran._fenetre_du_coup
	_verifier(fenetre != null, "L'écran se dote d'une fenêtre de coup")
	if fenetre == null:
		ecran.queue_free()
		_fin(nom)
		return
	await get_tree().process_frame
	await get_tree().process_frame

	_egal(
		fenetre._distance_du_coup, distance,
		"⭐⭐⭐ La fenêtre a reçu la distance du coup, telle que le plateau la voit"
	)
	_le_duel_ecarte(fenetre, 0.0, "un coup porté à %d case(s) avec une arme de portée 2" % distance)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐⭐⭐ LA FENÊTRE D'UN DUEL NE GRISE UN MORT QU'À L'INSTANT DU COUP (24 déc. 2026, défaut signalé par l'auteur :
## « un personnage qui meurt sur une attaque est grisé dès le DÉBUT de l'action, avant d'avoir reçu le coup fatal »).
##
## ⚠️⚠️ LA FICHE EST DÉJÀ MORTE QUAND LA FENÊTRE S'OUVRE — les règles ont résolu le coup avant (voir
## `ActionsDeCombat.resoudre_un_coup`) —, et la vignette, qui relit `est_vivant()` à chaque rafraîchissement, annonçait
## donc la chute avant même que la hache descende. L'essai regarde les DEUX moments, et il ne recopie pas la couleur du
## deuil : il vérifie qu'elle N'EST PAS là à l'ouverture, et qu'elle EST là à l'impact.
func test_le_duel_ne_grise_un_mort_qu_a_l_instant_du_coup() -> void:
	var nom := "La fenêtre d'un duel ne grise un mort qu'à l'instant du coup"
	_debut(nom)

	var regles := ReglesStrategiques.new()
	var attaquant := _un_heros("L'attaquant de l'essai")
	var defenseur := _un_monstre("Le défenseur de l'essai")
	_ses_images_du_duel(attaquant, defenseur)
	# ⚠️ LA CIBLE EST MORTE, ET DÉJÀ : c'est exactement l'état dans lequel la fenêtre la reçoit en jeu, puisque le coup
	# est jugé avant qu'elle s'ouvre.
	defenseur.pv_actuels = 0
	_verifier(not defenseur.est_vivant(), "La cible est morte avant l'ouverture")

	var fenetre := (load(POPUP_DU_COUP) as PackedScene).instantiate() as PopupDuCoup
	_verifier(fenetre != null, "La fenêtre du duel se charge")
	if fenetre == null:
		_fin(nom)
		return
	add_child(fenetre)
	var decor := _une_image_du_combat(
		int(GameConstants.FORMAT_DES_DECORS_DE_COMBAT.x), int(GameConstants.FORMAT_DES_DECORS_DE_COMBAT.y)
	)
	fenetre.ouvrir(
		regles, attaquant, defenseur, decor, true, false, null, -1, GameConstants.CASES_DU_CONTACT
	)
	await get_tree().process_frame
	await get_tree().process_frame

	_verifier(
		fenetre.vignette_defenseur != null and fenetre.vignette_defenseur.modulate.is_equal_approx(Color.WHITE),
		"⭐⭐⭐ À l'ouverture, le mort garde sa teinte ordinaire : sa chute n'est pas encore annoncée"
	)
	_verifier(
		fenetre.vignette_attaquant != null and fenetre.vignette_attaquant.modulate.is_equal_approx(Color.WHITE),
		"…et le vivant d'en face est blanc, comme partout ailleurs"
	)

	# ⭐ L'IMPACT — la seule porte qui ait le droit de le griser (voir `jouer_la_reaction_du_defenseur`).
	fenetre.jouer_la_reaction_du_defenseur(true, true)
	_verifier(
		fenetre.vignette_defenseur != null and not fenetre.vignette_defenseur.modulate.is_equal_approx(Color.WHITE),
		"⭐⭐⭐ C'est l'impact qui le grise, et pas l'ouverture"
	)
	_verifier(
		fenetre.vignette_attaquant != null and fenetre.vignette_attaquant.modulate.is_equal_approx(Color.WHITE),
		"…et le vivant d'en face reste blanc après le coup"
	)

	remove_child(fenetre)
	fenetre.queue_free()
	_fin(nom)


## OÙ SONT LES DEUX CORPS, MESURÉ (voir les trois essais du duel) : chaque vignette est remise à zéro pour lire sa place,
## puis reçoit l'écart qu'on attend — l'essai ne recopie donc AUCUNE formule de placement.
##
## ⚠️⚠️ LE SENS COMPTE AUTANT QUE LA VALEUR : l'attaquant va vers la DROITE, le défenseur vers la GAUCHE. Et l'écart ne
## doit JAMAIS bouger la hauteur, sans quoi les deux personnages ne seraient plus sur le même sol.
func _le_duel_ecarte(fenetre: PopupDuCoup, ecart: float, quand: String) -> void:
	for cote in [["attaquant", 1.0], ["défenseur", -1.0]]:
		var nom_du_cote: String = cote[0]
		var sens: float = cote[1]
		var vignette: Variant = fenetre.vignette_attaquant if sens > 0.0 else fenetre.vignette_defenseur
		_verifier(vignette != null, "La fenêtre a sa vignette de %s" % nom_du_cote)
		if vignette == null:
			continue
		var image := vignette.find_child("ImagePerso", true, false) as Node2D
		_verifier(image != null, "…et son image")
		if image == null:
			continue
		var pose := image.position
		vignette.decaler_l_image(0.0)
		var sans_ecart := image.position
		vignette.decaler_l_image(sens * ecart)
		_verifier(
			is_equal_approx(pose.x - sans_ecart.x, sens * ecart),
			"⭐⭐⭐ %s : l'écart du %s vaut %.1f px, vers %s" % [
				nom_du_cote, quand, ecart,
				"la droite" if sens > 0.0 else "la gauche",
			]
		)
		_verifier(
			is_equal_approx(pose.y, sans_ecart.y),
			"…et il ne l'a pas bougé d'un pixel en hauteur (les deux corps restent sur le même sol)"
		)


## ==============================================================================
## 4 sexies. LE CADRAGE DU FOND (23 déc. 2026)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA FENÊTRE DU DUEL A LE FORMAT DU DÉCOR, ET LE FOND SE CALE SUR SON BAS (23 déc. 2026).
##
## ⚠️⚠️ CE QUI EST TENU ICI, C'EST LA DÉCISION — elle a deux moitiés, et l'essai les regarde toutes les deux :
##   • **le rapport** : un décor ne peut pas remplir une fenêtre d'un autre rapport sans qu'on en perde une bande. C'est ce
##     qui faisait dépasser les deux cartes d'informations de 45 px AU-DESSUS du sol quand la fenêtre était en 880×470 (le
##     décor, lui, fait 240×160 — voir `GameConstants.FORMAT_DES_DECORS_DE_COMBAT`). L'auteur a choisi « le B » : la
##     fenêtre fait 840×560, soit exactement 3,5 fois ce format, et **plus une seule ligne du décor n'est coupée** ;
##   • **la règle de rechange** (`PopupDuCoup.calage_du_fond`), qui reste en place pour tout décor d'un autre format (une
##     mission apporte le sien) : elle cale le fond sur le BAS de la fenêtre, ce qui rend le sol entier.
##
## ⚠️ L'ESSAI NE RECOPIE AUCUNE TAILLE DU CATALOGUE : il lit le format des décors dans `GameConstants`, et la fenêtre dans
## la scène du jeu. Il fabrique ses images (une du format des décors, une plus courte que la fenêtre, une très large).
func test_le_fond_du_duel_est_cale_sur_le_bas_de_la_fenetre() -> void:
	var nom := "La fenêtre du duel a le format du décor, et le fond se cale sur le bas de la fenêtre"
	_debut(nom)

	var fenetre: Variant = (load(POPUP_DU_COUP) as PackedScene).instantiate()
	add_child(fenetre)
	var cadre := fenetre.find_child("Cadre", true, false) as Control
	_verifier(cadre != null, "La fenêtre a son cadre")
	if cadre == null:
		fenetre.queue_free()
		_fin(nom)
		return
	# ⚠️ SANS COUPE, LE DÉCOR DÉBORDERAIT PAR-DESSUS LE RESTE DE L'ÉCRAN : c'est le cadre qui l'arrête, et c'est la moitié
	# du réglage — l'autre moitié est le décalage, plus bas.
	_verifier(
		cadre.clip_contents,
		"⭐⭐ Le cadre COUPE ce qui dépasse (sans quoi le décor sortirait de la fenêtre)"
	)

	# 1. LE RAPPORT, VERROUILLÉ : c'est LUI qui garantit qu'aucune ligne du décor n'est coupée, et rien d'autre.
	var format: Vector2 = GameConstants.FORMAT_DES_DECORS_DE_COMBAT
	var sienne := cadre.get_rect().size
	_verifier(
		format.x > 0.0 and format.y > 0.0 and is_equal_approx(sienne.x / sienne.y, format.x / format.y),
		"⭐⭐⭐⭐ La fenêtre a EXACTEMENT le rapport du décor (%.0f×%.0f pour %.0f×%.0f) : aucune ligne n'est coupée" % [
			sienne.x, sienne.y, format.x, format.y]
	)

	# 2. LA RÈGLE, ÉPROUVÉE SUR UNE FENÊTRE QUI N'A PAS CE RAPPORT : c'est le cas d'un décor de mission, ou d'un cadre
	# retouché. On lui donne la fenêtre d'hier pour la faire parler.
	var autre := Rect2(Vector2.ZERO, Vector2(880.0, 470.0))
	var decor_court := _une_image_du_combat(int(format.x), int(format.y))
	var decalage := PopupDuCoup.calage_du_fond(autre, decor_court)
	var dessine := format.y * maxf(autre.size.x / format.x, autre.size.y / format.y)
	_verifier(decalage < 0.0, "⭐⭐ Un décor plus court que la fenêtre est décollé vers le haut")
	_verifier(
		is_equal_approx(dessine + decalage, autre.size.y),
		"⭐⭐ …d'exactement ce qu'il faut pour que son BAS tombe sur celui de la fenêtre (%.1f px dessinés, %.1f de décalage)" % [
			dessine, decalage]
	)
	# ⚠️ ET SUR LA FENÊTRE DU JEU, QUI A CE RAPPORT, IL N'Y A RIEN À DÉCALER : le décor la remplit exactement, ligne pour
	# ligne. C'est le résultat attendu — si l'essai tombait ici, c'est que quelqu'un a retouché la taille du cadre.
	_verifier(
		is_zero_approx(PopupDuCoup.calage_du_fond(cadre.get_rect(), decor_court)),
		"⭐ …tandis que la fenêtre du duel, qui a ce rapport, n'a RIEN à décaler : le décor la remplit exactement"
	)
	# ⚠️ UN DÉCOR QUI COUVRE DÉJÀ LA FENÊTRE PAR SA HAUTEUR N'EST PAS TOUCHÉ NON PLUS : la règle ne change rien à ce
	# qu'elle n'a pas à changer (le cas d'une image très large et courte).
	_verifier(
		is_zero_approx(PopupDuCoup.calage_du_fond(autre, _une_image_du_combat(int(format.x), 60))),
		"⭐ …et un décor qui tient déjà la hauteur garde son cadrage d'origine (décalage nul)"
	)
	_verifier(
		is_zero_approx(PopupDuCoup.calage_du_fond(autre, null)),
		"…sans décor du tout (une fenêtre ouverte hors d'un combat), il n'y a rien à caler"
	)

	fenetre.queue_free()
	_fin(nom)


## LE CLIP QUE LA VIGNETTE JOUE EN CE MOMENT — `&""` quand elle ne montre qu'une image fixe (ou rien du tout), ce qui est
## justement la réponse attendue d'un défenseur dont la planche ne sait pas encaisser.
func _le_clip_joue(vignette: Node) -> StringName:
	if vignette == null:
		return &""
	var image := vignette.find_child("ImagePerso", true, false)
	if image is AnimatedSprite2D:
		return (image as AnimatedSprite2D).animation
	return &""


## UNE SÉRIE DE L'ESSAI : les clips demandés, une image unie de 8 pixels chacun, la même pour tous.
## ⚠️ Un `SpriteFrames` neuf porte déjà une animation « default » VIDE : on la retire, sinon « la première animation de
## la série » serait la sienne (voir Tests/test_animations_des_creatures.gd).
func _une_serie_de_gestes(clips: Array[StringName]) -> SpriteFrames:
	var serie := SpriteFrames.new()
	serie.remove_animation(&"default")
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.8, 0.3, 0.3, 1.0))
	var texture := ImageTexture.create_from_image(image)
	for clip in clips:
		serie.add_animation(clip)
		serie.add_frame(clip, texture)
	return serie


## UNE IMAGE DE L'ESSAI, aux dimensions demandées : c'est sa TAILLE qui compte, jamais son contenu (voir l'essai du cadrage
## du fond, qui n'a besoin que d'un rapport largeur/hauteur).
func _une_image_du_combat(largeur: int, hauteur: int) -> ImageTexture:
	var image := Image.create_empty(largeur, hauteur, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.2, 0.3, 0.4, 1.0))
	return ImageTexture.create_from_image(image)


## L'IMAGE EST-ELLE RETOURNÉE ? `flip_h` existe sur les deux sortes d'image qu'une vignette monte (un `Sprite2D`, et un
## `AnimatedSprite2D` quand la fiche apporte une série) : c'est la seule raison de ces deux branches.
func _est_retournee(image: Node2D) -> bool:
	if image is AnimatedSprite2D:
		return (image as AnimatedSprite2D).flip_h
	if image is Sprite2D:
		return (image as Sprite2D).flip_h
	return false


## UNE BANDE ÉCRIT-ELLE CETTE LIGNE ? Un simple balayage de ses étiquettes — l'essai ne parie donc pas sur l'ordre des
## lignes, ni sur leur nombre (le d20 n'a pas de pourcentages, le d100 en a deux).
func _la_bande_ecrit(bande: VBoxContainer, texte: String) -> bool:
	for enfant in bande.get_children():
		var etiquette := enfant as Label
		if etiquette != null and etiquette.text.contains(texte):
			return true
	return false


## ==============================================================================
## 4 quater. L'INFO DE SURVOL
## ==============================================================================

## ⭐⭐⭐ LES CHANCES DE TOUCHER AU SURVOL (21 déc. 2026, demande de l'auteur : « afficher une courte info sur les
## chances de toucher […] un tooltip serait suffisant »).
##
## ⚠️⚠️ CE QUE CE RETOUR A APPRIS, ET QUI EST ÉPROUVÉ ICI : un `tooltip_text` NE POUVAIT PAS s'afficher sur cet écran.
## Il IGNORE la souris (`MOUSE_FILTER_IGNORE`, posé exprès pour que ses clics lui parviennent), et Godot ne montre
## l'info-bulle d'un contrôle que s'il REÇOIT la souris. L'écran écrit donc la sienne, et c'est cette étiquette-là qui
## est regardée.
##
## ⚠️ LA VALEUR ELLE-MÊME EST CELLE DE LA PORTE (`ChancesDeToucher`, éprouvée contre les dés par sa propre suite) : ici
## on regarde qu'elle ARRIVE à l'écran, et qu'elle se TAISE sur les siens.
func test_l_info_de_survol_ecrit_les_chances_de_toucher() -> void:
	var nom := "L'info de survol écrit les chances de toucher, et se tait sur les siens"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	ecran.unite_active = heros

	# ⭐ SUR UN ADVERSAIRE : l'info dit le POURCENTAGE, et rien d'autre (« il est beaucoup trop long ! Affiche
	# uniquement le % quand on survole un ennemi, pas besoin de faire une phrase »).
	ecran._accorder_l_info_de_survol(monstre)
	var etiquette: Label = ecran.label_survol
	_verifier(etiquette != null, "L'écran se dote d'une étiquette de survol")
	if etiquette != null:
		_verifier(etiquette.visible, "…qui s'allume sur un adversaire")
		_verifier(
			etiquette.text.ends_with("%"),
			"…et qui n'écrit que le pourcentage (« %s »)" % etiquette.text
		)
		_verifier(not etiquette.text.contains(monstre.nom), "…sans refaire une phrase")

	# ⚠️⚠️ ET ELLE S'ÉTEINT — c'est LE défaut qu'il a vu (« le tooltip ne disparaît plus une fois affiché »). L'info
	# suit désormais la case sous la souris, et plus le dessin de la nappe : sans proie, il n'y a plus rien à dire.
	ecran._accorder_l_info_de_survol(null)
	_verifier(not ecran.label_survol.visible, "Sans proie sous la souris, l'info s'éteint")

	# ⚠️ SUR UN DES SIENS : même silence — survoler un allié ne demande pas de le frapper.
	var allie: FicheEntite = null
	for membre in ecran.equipe:
		if membre != heros:
			allie = membre
			break
	if allie != null:
		ecran._accorder_l_info_de_survol(allie)
		_verifier(not ecran.label_survol.visible, "Sur un allié, l'info se tait")

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 4 bis. LE JOURNAL D'UN COUP EST CELUI DU COMBAT CLASSIQUE
## ==============================================================================

## ⭐⭐⭐ LES JETS DE DÉS ET LES COULEURS ARRIVENT SUR LE PLATEAU (16 déc. 2026, point A du chantier) : la ligne d'un
## coup vient de `JournalDeCombat.ligne_attaque`, la MÊME que celle du crawler. Avant elle, le plateau écrivait ses
## propres phrases — « Alpha touche Griffu : 4 dégâts. » — et le joueur n'y voyait NI le dé, NI la couleur du bilan.
##
## ⚠️⚠️ ON LIT LES ÉTIQUETTES SUR `GameConstants`, JAMAIS EN DUR : le journal parle la langue du système affiché
## (« Attaque +3 | CA 14 » en d20, « Att 42 | Déf 30 » en d100), et c'est LUI qui la porte. Recopier « CA » ferait
## rougir cet essai le jour où l'auteur bascule le jeu en d100 — c'est déjà arrivé à un essai de ce projet.
##
## ⚠️⚠️ ON N'ÉPROUVE AUCUN RÉSULTAT DU COUP, ET C'EST VOULU : le dé est un vrai dé, non semé, donc la ligne peut
## dire « Raté » comme « CRITIQUE ». Ce qui est vrai À TOUS LES COUPS, et qui est donc éprouvable ici : la FORME de
## la ligne (le dé, les deux étiquettes, une couleur) et les deux camps qui ne s'écrivent pas de la même couleur.
## Exiger « 8 dégâts » ferait rougir l'essai pour un jet malheureux, pas pour un défaut de l'écran.
func test_le_journal_d_un_coup_est_celui_du_combat_classique() -> void:
	var nom := "Le journal du plateau écrit la ligne partagée : le dé, les étiquettes du système et les couleurs"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ ASSEZ DE POINTS DE VIE POUR SURVIVRE AU COUP : on veut UNE entrée de journal — celle du coup —, pas la
	# ligne « s'effondre » qu'un coup mortel ajouterait derrière. C'est un objet de l'essai, jamais une donnée du jeu.
	monstre.pv_max = 9999
	monstre.pv_actuels = 9999
	_au_tour_de(ecran, heros)

	# On vide ce que le début du tour a pu dire : ce qui suit ne parle que du coup.
	ecran.label_journal.text = ""
	# ⚠️⚠️ SANS FENÊTRE DE COUP (21 déc. 2026) : elle attend un CLIC du joueur entre le coup et la suite, et un essai
	# n'a personne pour cliquer — il resterait suspendu jusqu'au délai. ⭐ Éteinte, `_frapper` reste SYNCHRONE, et le
	# journal se lit juste après l'appel, comme avant.
	ecran.fenetre_du_coup = false
	ecran._frapper(heros, monstre)

	var ligne: String = ecran.label_journal.text
	print("   ", ligne.replace("\n", " / "))

	# ⭐⭐⭐ LA LIGNE PARTAGÉE TIENT EN UN SEUL TEMPS (16 déc. 2026, demande de l'auteur : « les détails de l'attaque
	# entre parenthèses après celle-ci, sans une ligne XXXX attaque en plus »). ⚠️ ELLE EN FAISAIT DEUX — l'annonce,
	# puis les chiffres à la ligne suivante : c'est cette forme que l'essai protégeait, et c'est celle que l'auteur a
	# demandé de replier. Ce qui reste vrai, et que l'essai continue de protéger : la ligne est UNE, elle finit par
	# sa parenthèse, et les quatre chiffres y sont dans l'ordre.
	var morceaux := ligne.split("\n")
	_egal(morceaux.size(), 1, "La ligne du coup tient en UNE ligne (l'annonce et ses chiffres ensemble)")
	_verifier(
		ligne.contains("(") and ligne.ends_with(")"),
		"…et les détails sont dans la parenthèse de la fin (« %s »)" % ligne
	)
	if morceaux.size() != 1:
		ecran.queue_free()
		_fin(nom)
		return

	# ⚠️ On prend SOUS la PREMIÈRE parenthèse et on retire la dernière : le bilan peut en contenir lui-même (un jet
	# de dégâts s'écrit « 3 dégâts (1d6) »), donc `split("(")` compterait trois morceaux et l'essai mentirait.
	var interieur: String = ligne.substr(ligne.find("(") + 1)
	interieur = interieur.substr(0, interieur.length() - 1)
	var chiffres := interieur.split(" | ")
	_egal(chiffres.size(), 4, "…et les chiffres se lisent en quatre temps (jet, attaque, défense, bilan)")
	if chiffres.size() != 4:
		ecran.queue_free()
		_fin(nom)
		return

	# ⭐⭐⭐ LE CŒUR DE LA DEMANDE DE L'AUTEUR : LE DÉ. Sans lui, le joueur ne sait pas sur quoi son coup s'est joué.
	# ⚠️ `MOT_DU_JET` est une CLÉ de traduction (voir `JournalDeCombat`) : le mot réellement écrit est son texte.
	var mot_du_jet: String = Traduction.texte(JournalDeCombat.MOT_DU_JET)
	_verifier(
		str(chiffres[0]).begins_with("%s " % mot_du_jet),
		"Le DÉ est écrit dans le journal (« %s »)" % chiffres[0]
	)
	_verifier(
		str(chiffres[0]).replace("%s " % mot_du_jet, "").is_valid_int(),
		"…et c'est bien un nombre (« %s »)" % chiffres[0]
	)
	# ⭐⭐⭐ LES DEUX ÉTIQUETTES SUIVENT LE SYSTÈME **ET LA STATISTIQUE JOUÉE** (5 janv. 2027 — retour de l'auteur :
	# « il indique att def pour la touche alors que c'est dextérité agilité mais les valeurs semblent bonnes juste
	# les labels des stats ») : la ligne porte maintenant le nom de la stat que la RÈGLE a lue — « Dextérité » contre
	# « Agilité » pour une attaque de personnage, « Att »/« Déf » pour un pouvoir du classeur —, et les mots du
	# système ne restent que le DÉFAUT (voir GameConstants.get_nom_de_la_stat_de_touche).
	#
	# ⚠️⚠️ L'ESSAI NE SAIT PAS LAQUELLE SANS REFAIRE LE JET — et refaire le jet est justement ce qu'il ne doit pas
	# faire (voir plus haut) : il éprouve donc ce qui est vrai À TOUS LES COUPS, une ÉTIQUETTE puis une VALEUR, et
	# laisse le CHOIX du mot à `Tests/test_stats_de_touche_du_journal`, qui le mesure sans lancer un seul dé.
	for place in [chiffres[1], chiffres[2]]:
		var etiquette := str(place).rsplit(" ", true, 1)
		_verifier(
			etiquette.size() == 2
			and not str(etiquette[0]).is_empty()
			and not str(etiquette[0]).is_valid_int()
			and str(etiquette[1]).is_valid_int(),
			"« %s » s'écrit « étiquette + valeur » : c'est le nom de la stat que la règle a lue" % place
		)
	# ⭐ LE BILAN EST COLORÉ : c'est sa couleur qui fait sauter les dégâts aux yeux, et c'est ce que le plateau
	# n'avait pas. On éprouve la BALISE, jamais une teinte recopiée (voir Tests/test_journal_colore.gd).
	_verifier(
		str(chiffres[3]).contains("[color=#") and str(chiffres[3]).contains("[/color]"),
		"Le bilan du coup est coloré (« %s »)" % chiffres[3]
	)
	# ⭐⭐ ET LES DEUX CAMPS NE S'ÉCRIVENT PAS DE LA MÊME COULEUR : c'est la seule chose que le journal ne peut pas
	# deviner, et c'est donc l'écran qui la lui donne (voir _nom_colore). On la vérifie sur la VRAIE ligne du journal.
	var heros_ecrit := JournalDeCombat.nom_de(heros.nom, true)
	var monstre_ecrit := JournalDeCombat.nom_de(monstre.nom, false)
	_verifier(ligne.contains(heros_ecrit), "Le nom du héros est coloré comme un héros (« %s »)" % heros_ecrit)
	_verifier(ligne.contains(monstre_ecrit), "…et celui du monstre comme un monstre (« %s »)" % monstre_ecrit)
	_verifier(
		heros_ecrit != monstre_ecrit,
		"…deux teintes différentes, sans quoi rien ne distingue les deux camps dans le journal"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 4 ter. LE JOURNAL D'UN POUVOIR EST CELUI DU COMBAT CLASSIQUE
## ==============================================================================

## ⭐⭐⭐ LA LIGNE D'UN POUVOIR VIENT DU JOURNAL PARTAGÉ (16 déc. 2026, point D du chantier). Le plateau écrivait la
## sienne — « Aarakocra A lance « Talon » sur Héros B. » — puis poussait UNE LIGNE PAR PHRASE rendue par la couche :
## deux vérités à corriger séparément. La ligne partagée dit la même chose en UNE fois — le nom coloré du lanceur, le
## VERBE de son camp, le nom du sort dans sa couleur, « sur … », puis les bilans après la flèche.
##
## ⚠️⚠️ LES DEUX FACES SONT ÉPROUVÉES, ET LA SECONDE EST CELLE QUI MORD : un héros UTILISE, une créature LANCE. Un
## écran qui passerait toujours le même verbe passerait au vert avec une seule face — et mentirait sur la moitié des
## lignes d'un combat. ⭐ La face de la créature passe par le MÊME chemin que l'IA : `_jouer_le_monstre` met l'unité
## active sur la créature avant de lancer son pouvoir, et c'est exactement ce que fait cet essai.
##
## ⚠️ RIEN N'EST RECOPIÉ : le verbe, les noms, la couleur du sort et la flèche sont DEMANDÉS au journal partagé, comme
## l'écran les lui demande. Écrire « utilise » ou « → » en dur ferait rougir l'essai le jour où l'auteur change la
## formule — et ce n'est pas ce qu'on veut savoir.
func test_la_ligne_d_un_pouvoir_est_celle_du_combat_classique() -> void:
	var nom := "La ligne d'un pouvoir vient du journal partagé, et le verbe suit le camp qui agit"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran.groupes[1].get_premier_vivant()
	_verifier(monstre != null, "L'essai a bien un monstre éloigné")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ ASSEZ DE POINTS DE VIE POUR SURVIVRE AU POUVOIR, DES DEUX CÔTÉS : on éprouve la ligne du pouvoir, pas celle
	# d'une créature qui s'effondre — une mort ajouterait sa propre ligne et fausserait le compte.
	monstre.pv_max = 9999
	monstre.pv_actuels = 9999
	heros.pv_max = 9999
	heros.pv_actuels = 9999

	# --- PREMIÈRE FACE : un HÉROS lance son pouvoir sur un monstre ---
	_au_tour_de(ecran, heros)
	var pouvoir := _un_pouvoir_de_degats(40)
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": pouvoir,
		"objet": null,
		"utilisable": true,
	})
	ecran.label_journal.text = ""
	_clic(ecran, ecran.plateau.origine_de(monstre))

	var du_heros: String = ecran.label_journal.text
	print("   héros   : ", du_heros.replace("\n", " / "))
	_verifier(
		du_heros.contains("%s %s" % [
			JournalDeCombat.nom_de(heros.nom, true), JournalDeCombat.verbe_de_capacite(true)
		]),
		"Le héros UTILISE son pouvoir, sous sa couleur de héros : « %s »" % du_heros
	)
	_verifier(
		du_heros.contains(JournalDeCombat.nom_de_capacite(pouvoir.nom)),
		"Le nom du sort porte la couleur des capacités : « %s »" % du_heros
	)
	_verifier(
		du_heros.contains(" sur %s" % JournalDeCombat.nom_de(monstre.nom, false)),
		"…et la victime est NOMMÉE, sous la couleur du camp d'en face : « %s »" % du_heros
	)

	# --- SECONDE FACE : une CRÉATURE lance ce même pouvoir sur un héros ---
	ecran.action_prise = false
	ecran.pouvoir_choisi = { "capacite": pouvoir, "objet": null }
	ecran.unite_active = monstre
	ecran.label_journal.text = ""
	ecran._lancer_sur([heros] as Array[FicheEntite])

	var du_monstre: String = ecran.label_journal.text
	print("   créature : ", du_monstre.replace("\n", " / "))
	_verifier(
		du_monstre.contains("%s %s" % [
			JournalDeCombat.nom_de(monstre.nom, false), JournalDeCombat.verbe_de_capacite(false)
		]),
		"Une créature LANCE le sien, sous sa couleur d'adversaire : « %s »" % du_monstre
	)
	_verifier(
		JournalDeCombat.verbe_de_capacite(true) != JournalDeCombat.verbe_de_capacite(false),
		"…et les deux verbes diffèrent : sans cela, le journal ne dirait rien du camp qui agit"
	)

	# ⭐⭐ LE BILAN SE REND DANS LA PARENTHÈSE, ET LE JOURNAL NE LA LAISSE PAS VIDE : c'est ce que la ligne partagée
	# promet — une seule ligne, avec ce qui s'est passé au bout. ⭐⭐ ET C'EST BIEN UNE SEULE LIGNE : les phrases de la
	# couche étaient poussées une par une avant ce chantier, et c'est ce que cet essai compte.
	# ⚠️⚠️ LA FLÈCHE A DISPARU (16 déc. 2026, demande de l'auteur : les détails « entre parenthèses après celle-ci ») :
	# la ligne se termine par sa parenthèse, et c'est là que tout se lit désormais. Ce que l'essai protège n'a pas
	# changé — le détail ne doit pas être vide, et il ne doit pas faire une seconde ligne.
	var morceaux := du_monstre.split("\n")
	_egal(morceaux.size(), 1, "La ligne du pouvoir tient en UNE ligne, bilans compris")
	_verifier(
		du_monstre.contains("(") and du_monstre.ends_with(")"),
		"Le détail du pouvoir se rend dans la parenthèse de la fin : « %s »" % du_monstre
	)
	if du_monstre.contains("("):
		var dedans := du_monstre.substr(du_monstre.find("(") + 1)
		_verifier(
			not dedans.strip_edges().is_empty(),
			"…et la parenthèse ne mène pas au vide : « %s »" % du_monstre
		)

	ecran.queue_free()
	_fin(nom)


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

	# ⭐⭐ ET LE CONTENU DU PANNEAU, PAS SEULEMENT SON EXISTENCE (14 déc. 2026) : cet essai disait que le combat
	# finissait, jamais ce que l'écran montrait ensuite — un panneau vide, un titre muet ou un rapport jamais
	# rempli seraient donc passés sans un mot.
	var panneau := ecran.get_node_or_null("FinDeCombat") as Control
	_verifier(panneau != null, "Le panneau de fin est monté")
	_verifier(ecran.rapport_de_fin != null, "Le rapport de la règle est gardé par l'écran")
	var titre := panneau.find_child("Titre", true, false) as Label
	var details := panneau.find_child("Details", true, false) as Label
	var bouton := panneau.find_child("Continuer", true, false) as Button
	_egal(titre.text if titre != null else "", "VICTOIRE !", "…et le panneau annonce la victoire")
	_verifier(bouton != null and bouton.text != "", "…avec de quoi continuer")
	# ⚠️ L'ATTENDU EST LU DANS LE RAPPORT, jamais écrit ici : c'est la règle qui dit combien d'expérience a été
	# donnée, et le panneau doit montrer CE chiffre-là. Le jour où la formule change, l'essai suit.
	_verifier(
		details != null and details.text.contains(str(ecran.rapport_de_fin.xp_par_survivant)),
		"…et le détail dit l'expérience que la règle a donnée"
	)

	# ⭐⚠️ LE VERROU MÉRITE SA PREUVE : _verifier_la_fin ne se protège pas lui-même, et la règle
	# APPLIQUE les gains — un second appel ne doit donc ni redonner l'expérience, ni monter un
	# panneau de plus.
	# ⚠️⚠️ ET LE COMPTAGE SE FAIT PAR CLASSE, JAMAIS PAR NOM : Godot RENOMME un nœud dont le nom est
	# déjà pris (FinDeCombat2), donc un comptage par nom trouvait toujours un seul panneau même
	# quand il y en avait deux — l'essai était aveugle, et c'est la mutation qui l'a montré. Et
	# l'écran a DÉJÀ son panneau de tour : le seul chiffre qui ait un sens est la DIFFÉRENCE.
	var xp_avant := 0
	var panneaux_avant := 0
	for membre in ecran.equipe:
		if membre != null:
			xp_avant += membre.xp_actuelle
	for enfant in ecran.get_children():
		if enfant is PanelContainer:
			panneaux_avant += 1

	ecran._annoncer_la_fin(true)

	var xp_apres := 0
	var panneaux_apres := 0
	for membre in ecran.equipe:
		if membre != null:
			xp_apres += membre.xp_actuelle
	for enfant in ecran.get_children():
		if enfant is PanelContainer:
			panneaux_apres += 1

	_egal(xp_apres, xp_avant, "Annoncer la fin deux fois ne redonne pas d'expérience")
	_egal(panneaux_apres, panneaux_avant, "…ni ne monte pas un panneau de plus")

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
	# ⚠️⚠️ ET LE BOUTON EST PRESSÉ AVANT LE CLIC (21 déc. 2026) : le déplacement s'ouvre désormais par « Se déplacer »,
	# comme le reste des actions — un clic seul ne fait plus avancer personne. ⭐ C'est ce test-ci qui compte le plus
	# pour cette porte : il traverse les Controls, donc il prouve que le bouton ET le clic arrivent tous les deux au
	# vrai joueur, par la vraie route.
	ecran._on_se_deplacer()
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
		# ⚠️⚠️ LA VOISINE SE LIT SUR LA TABLE DES DIRECTIONS, ELLE NE SE COMPTE PLUS (15 déc. 2026) : cette
		# assertion mesurait un Manhattan (abs dx + abs dy == 1), donc elle refusait tout pas EN DIAGONALE — elle a
		# rougi dès que la marche a su avancer en coin (« attendu : 1, obtenu : 2 »), et c'est ELLE qui avait tort :
		# un pas en diagonale va bien d'une case à une case voisine. Lue sur PlateauTactique.DIRECTIONS, elle reste
		# juste le jour où une direction s'ajoute — et elle garde son sens premier : jamais de BOND.
		_verifier(
			PlateauTactique.DIRECTIONS.has(apres - avant),
			"Le pas %d va d'une case à une VOISINE (l'une des %d directions), jamais d'un bond" % [
				i, PlateauTactique.DIRECTIONS.size()
			]
		)

	ecran.queue_free()
	_fin("Le trajet montré à l'écran contourne les murs")


## ==============================================================================
## 9 bis. LE REGARD DU REPOS SUIT LE DERNIER PAS
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE REGARD SUIT LE DERNIER PAS, PAS LE PREMIER (22 déc. 2026, demande de l'auteur : « pour la marche sur la
## map, il est possible d'afficher le idle dans l'orientation du dernier pas réalisé ou du dernier adversaire attaqué ?
## pour le moment j'ai l'impression qu'il garde le premier pas comme orientation »).
##
## ⚠️⚠️ LA DÉMARCHE ET LE REGARD SONT DEUX CHOSES, ET C'EST VOULU (voir `_deplacer_l_image`) : le CLIP joué pendant le
## trajet reste celui du premier pas — on ne recoupe pas l'animation à chaque virage — tandis que le CARNET du plateau
## retient le DERNIER, et c'est lui que le retour au repos relit. Les deux sont donc vérifiés ici.
##
## ⚠️ L'ESSAI REFUSE UN TRAJET DROIT, et le dit s'il n'en trouve pas d'autre : c'est un trajet qui TOURNE qui montre la
## différence entre les deux regards. Un trajet droit rendrait les deux identiques et ne prouverait rien.
func test_le_regard_du_repos_suit_le_dernier_pas() -> void:
	var nom := "Le repos regarde où le dernier pas a mené, et non d'où il vient"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	# ⭐ UNE PLANCHE QUI CONNAÎT SES TROIS MARCHES ET SES TROIS REPOS ORIENTÉS : sans eux, il n'y a aucun regard à
	# regarder, et l'essai ne pourrait rien dire du défaut signalé.
	# ⚠️⚠️ C'EST LA SÉRIE TACTIQUE QU'IL FAUT DONNER, ET PAS `animations` : le plateau lit `animations_tactiques` (sa
	# porte est `AnimationsDeCreature.serie_de(fiche, true)`, et les deux séries ne se remplacent jamais). Sans cela le
	# pion resterait une image FIXE, et l'essai ne pourrait rien regarder du tout.
	heros.animations_tactiques = _une_serie_de_gestes([
		&"idle", &"idle_down", &"idle_up", &"idle_right",
		&"walk_down", &"walk_up", &"walk_right",
	])
	ecran._rafraichir_l_image_de(heros)
	_verifier(
		ecran.sprites[heros] is AnimatedSprite2D,
		"⚠️ Le héros de l'essai joue une série d'images (sinon il n'y a rien à orienter)"
	)

	# ⚠️ ON CHERCHE UN TRAJET QUI TOURNE, en demandant son chemin au plateau SANS bouger personne : le premier candidat
	# libre dont le premier pas et le dernier pas ne vont pas du même côté.
	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var arrivee := Vector2i(-1, -1)
	for essai in [Vector2i(2, 3), Vector2i(2, 2), Vector2i(-2, 3), Vector2i(3, -2), Vector2i(-3, 2),
			Vector2i(3, 3), Vector2i(-3, -3)]:
		var cible: Vector2i = depart + essai
		if not ecran.plateau.est_libre_pour(cible, Vector2i(1, 1), heros):
			continue
		var trajet: Array[Vector2i] = ecran.plateau.chemin_vers(
			depart, cible, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], heros
		)
		if trajet.size() < 2:
			continue
		if AnimationsDeCreature.direction_du_pas(trajet[0], trajet[1]) \
				== AnimationsDeCreature.direction_du_pas(trajet[trajet.size() - 2], trajet[trajet.size() - 1]):
			continue
		arrivee = cible
		break
	_verifier(arrivee.x >= 0, "⚠️ Un trajet de l'essai TOURNE (sinon il ne prouverait rien du défaut signalé)")
	if arrivee.x < 0:
		ecran.queue_free()
		_fin(nom)
		return

	ecran._deplacer(heros, arrivee)
	var chemin: Array = ecran.dernier_chemin
	var premier: int = AnimationsDeCreature.direction_du_pas(chemin[0], chemin[1])
	var dernier: int = AnimationsDeCreature.direction_du_pas(chemin[chemin.size() - 2], chemin[chemin.size() - 1])
	var sprite: AnimatedSprite2D = ecran.sprites[heros]
	# ⚠️ ON DEMANDE LE CLIP ATTENDU À LA RÈGLE (`nom_de`), on ne recopie pas un nom : c'est elle qui sait quel dessin
	# sert une direction, et l'essai ne peut donc pas se tromper avec elle.
	_egal(
		sprite.animation,
		AnimationsDeCreature.nom_de(sprite.sprite_frames, &"walk", null, premier),
		"⭐ Pendant le trajet, la marche joue le clip du PREMIER pas (la démarche ne se recoupe pas en route)"
	)

	# ⭐⭐⭐ LE MOMENT DU DÉFAUT : la fin du trajet (c'est le signal du tween qui l'appelle en jeu, voir
	# `_deplacer_l_image`), et la créature retombe au repos SANS qu'on lui redise où elle regarde.
	ecran._on_mouvement_termine()
	_egal(
		sprite.animation,
		AnimationsDeCreature.nom_de(sprite.sprite_frames, AnimationsDeCreature.REPOS, null, dernier),
		"⭐⭐⭐ …et au repos elle regarde où le DERNIER pas a mené"
	)
	_verifier(
		sprite.animation != AnimationsDeCreature.nom_de(sprite.sprite_frames, AnimationsDeCreature.REPOS, null, premier),
		"⭐⭐ …donc PAS d'où elle vient : c'est exactement le défaut signalé"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 11. LES ACTIONS DU TOUR SE PAIENT
## ==============================================================================

## ⭐⭐ LA POSTURE DÉFENSIVE EST UNE ACTION, et une action se paie : l'état est posé sur la fiche (les règles le
## liront à leur tour), et les boutons du tour s'éteignent.
##
## ⭐⭐⭐ MAIS ELLE NE FERME PAS LE DÉPLACEMENT (décision de l'auteur, 16 déc. 2026 : « déplacements et actions
## doivent être bien séparés dans le code (on peut agir et se déplacer ensuite, ou encore se déplacer en partie,
## agir et terminer son déplacement) ») : se défendre laisse ses cases bleues, et la case qui était là avant
## l'action y est encore. ⚠️⚠️ Cet essai s'appelait « …et ferme le tour » jusqu'à ce jour, et il exigeait
## exactement le contraire de ce que l'auteur veut.
func test_la_defense_se_paie_et_laisse_le_deplacement() -> void:
	_debut("La défense pose un état, dépense l'action, et laisse le déplacement ouvert")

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

	# ⚠️⚠️ LA LISTE COMPTE DES ENTRÉES, PAS DES ÉTATS (17 déc. 2026) : `etats_actifs` écrit une entrée PAR EFFET,
	# donc un état à deux effets en ajoute deux d'un coup. La posture de défense en a maintenant deux (la CA
	# **et** les jets de sauvegarde : voir son .tres), et l'ancien « + 1 » mesurait donc le nombre d'effets de
	# l'état plutôt que le fait qu'il soit posé. C'est ce que ce test veut savoir : quelque chose est posé.
	_verifier(heros.etats_actifs.size() > etats_avant, "L'état de défense est posé sur la fiche")
	_verifier(ecran.action_prise, "…et l'action du tour est dépensée")
	# ⭐⭐⭐ LA CASE BLEUE SURVIT À L'ACTION, ET C'EST TOUT CE QUE L'AUTEUR DEMANDE : on peut agir PUIS se déplacer,
	# ou se déplacer en partie, agir, et finir son mouvement.
	_verifier(
		not ecran.positions_atteignables.is_empty(),
		"…et les cases bleues restent là : se défendre ne ferme pas le déplacement"
	)
	_verifier(
		ecran.positions_atteignables.has(une_case_bleue),
		"…celle qui était là avant l'action y est encore"
	)

	# ⭐⭐ LA VÉRIFICATION QUI COMPTE : les boutons du tour s'ÉTEIGNENT — c'est ce que le joueur voit, et c'est ce
	# qui l'empêche de rejouer une action dans le même tour. ⚠️ Elle porte donc sur les BOUTONS, et non sur les
	# cases : une case ne prouverait plus rien ici, puisque l'auteur veut justement qu'elle reste cliquable.
	_verifier(ecran.bouton_defense.disabled, "Le bouton Défense s'éteint une fois l'action prise")
	_verifier(ecran.bouton_cacher.disabled, "Le bouton Se cacher s'éteint aussi")
	# ⚠️⚠️ TOUS LES BOUTONS D'ACTION, SANS EXCEPTION : « Objet » est arrivé après les autres (16 déc. 2026) et
	# personne ne l'avait inscrit dans `_mettre_les_boutons_a_jour` — il restait donc ILLUMINÉ après une action,
	# exactement ce que l'auteur a vu en jouant. ⭐ Un bouton oublié dans cette fonction ne se voit pas dans le
	# code : il se voit à l'écran, et seulement là — d'où cette vérification.
	_verifier(ecran.bouton_objet.disabled, "…et le bouton Objet s'éteint comme les autres")

	# ⭐⭐⭐ ET LE GESTE, PAS SEULEMENT LA LISTE (leçon du 16 déc. 2026, retour de l'auteur : « je ne peux pas me
	# déplacer de nouveau après avoir agi, mais la zone bleue m'indique bien un déplacement restant »). ⚠️⚠️ Les
	# deux vérifications du dessus éprouvaient la LISTE — et la liste survivait. Un garde du clic, plus haut dans
	# le fichier, refusait TOUT après une action : le héros ne bougeait plus d'un pouce, la zone bleue continuait
	# pourtant de s'afficher. ⭐⭐ Une liste qui survit ne prouve rien tant que le GESTE est refusé.
	# ⚠️ ET LE BOUTON DE DÉPLACEMENT AUSSI (21 déc. 2026) : après une action, c'est « Se déplacer » qui rouvre les cases
	# bleues — et l'essai le presse, parce que c'est le geste que le joueur fera.
	ecran._on_se_deplacer()
	_clic(ecran, une_case_bleue)
	_egal(
		ecran.plateau.origine_de(heros), une_case_bleue,
		"…et le héros se DÉPLACE vraiment après avoir agi : cliquer sa case bleue l'y amène"
	)
	_verifier(ecran.bouton_cacher.disabled, "…et celui de la cachette aussi")

	ecran.queue_free()
	_fin("La défense pose un état, et dépense l'action du tour")


## ⭐⭐⭐ ÉQUIPER EN COMBAT TACTIQUE (demande de l'auteur, 16 déc. 2026 : « règle équiper », et « on réutilise
## toujours le même écran d'inventaire »). Trois faces, et la troisième est celle qu'on oublierait :
##   • ouvrir sa fiche et la refermer SANS RIEN TOUCHER ne coûte rien — on a seulement regardé son sac ;
##   • y changer un objet paie l'ACTION ;
##   • et le DÉPLACEMENT, lui, reste entièrement ouvert — c'est la nuance que l'auteur a demandée pour Équiper.
##
## ⚠️⚠️ L'ESSAI PASSE PAR LES VRAIS SIGNAUX DE LA FICHE, et non par des drapeaux posés à la main : `_on_equiper`
## ouvre la vraie fiche (celle de la taverne, en mode équipement), puis on la rend INVISIBLE comme le fait Godot
## quand elle se ferme — c'est le signal `visibility_changed` qui doit parler, et `fiche_modifiee` qui doit dire
## si quelque chose a changé. Un essai qui appellerait `_depenser_l_action` lui-même ne prouverait rien.
func test_equiper_coute_l_action_et_laisse_le_deplacement() -> void:
	var nom := "Équiper paie l'action, laisse le déplacement ouvert, et ne coûte rien si rien n'a changé"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	_verifier(ecran.bouton_equiper != null, "Le bouton Équiper est monté dans le panneau")
	_verifier(ecran.popup_fiche_perso != null, "…et la fiche de personnage est montée avec l'écran")
	_verifier(
		not ecran.positions_atteignables.is_empty(),
		"Le héros a des cases bleues AVANT d'équiper (sans quoi la suite ne prouverait rien)"
	)
	var cases_avant: int = ecran.positions_atteignables.size()

	# 1. On ouvre, on regarde son sac, on referme sans rien toucher.
	ecran._on_equiper()
	_verifier(ecran._equipement_en_cours, "Le bouton ouvre la fiche, en mode équipement")
	ecran.popup_fiche_perso.visible = false
	ecran._sur_equipement_ferme()
	_verifier(
		not ecran.action_prise,
		"…refermée sans rien changer : le tour ne coûte RIEN, on a seulement regardé"
	)

	# 2. On rouvre, on change un objet (la fiche l'aurait annoncé par son signal), on referme.
	ecran._on_equiper()
	ecran._sur_equipement_modifie()
	ecran.popup_fiche_perso.visible = false
	ecran._sur_equipement_ferme()

	_verifier(ecran.action_prise, "…et changer un objet paie l'ACTION du tour")
	_egal(
		ecran.positions_atteignables.size(), cases_avant,
		"…sans fermer le déplacement : les cases bleues sont intactes"
	)
	_verifier(ecran.bouton_equiper.disabled, "…et le bouton Équiper s'éteint comme les autres")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UN COUP SE VOIT (16 déc. 2026, demande de l'auteur : « j'ai branché une animation sur le hunt knife que
## Chaz utilise »). ⚠️ L'écran tactique ne jouait AUCUNE animation : les champs `anim_tactical` des fiches
## existaient depuis le 16 déc. 2026, les effets étaient importés, et personne ne les lisait. Le coup de mêlée est
## donc le premier endroit qui les joue.
##
## ⭐⭐ CE QU'ON ÉPROUVE, ET C'EST DU GESTE : l'effet est joué À L'ENDROIT DU DÉFENSEUR — c'est là qu'un coup
## porte, et c'est la vérification qui mord le plus fort, car la position est calculée, pas recopiée —, il porte
## l'animation que l'essai a montée, il joue vraiment, et il est TOURNÉ vers la cible.
##
## ⭐ L'ESSAI MONTE SON ANIMATION (un des effets importés, désigné par son chemin) : il ne dépend donc d'aucun des
## `.tres` de l'auteur, qui changent tous les jours.
##
## ⚠️⚠️ CE QUI N'EST PAS ÉPROUVÉ ICI, ET IL FAUT LE DIRE PLUTÔT QUE DE LE LAISSER CROIRE : la PRÉCÉDENCE de
## l'arme tenue. Monter une arme équipée demande de connaître son emplacement et de passer par `equiper_item` ;
## c'est la même porte qui la lit (`_l_animation_d_un_coup`), et c'est ici la face « la créature parle à défaut »
## qui est prouvée — celle d'un héros qui frappe à mains nues.
func test_un_coup_joue_l_animation_de_l_attaquant_sur_le_defenseur() -> void:
	var nom := "Un coup joue l'animation de l'attaquant, à l'endroit du défenseur et tournée vers lui"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre == null:
		ecran.queue_free()
		return

	var scenario: PackedScene = load(
		"res://Assets/VFX/melee/dagger-slash/dagger-slash.tscn"
	) as PackedScene
	_verifier(scenario != null, "L'effet monté par l'essai se charge")
	heros.anim_tactical = scenario

	var enfants_avant: int = ecran.get_child_count()
	# ⚠️ Même raison qu'au-dessus : une fenêtre de coup attend un clic, et l'essai regarde les gestes joués dans la
	# foulée de l'appel (voir `fenetre_du_coup`).
	ecran.fenetre_du_coup = false
	ecran._frapper(heros, monstre)

	var jouee: AnimatedSprite2D = null
	for enfant in ecran.get_children():
		if enfant is AnimatedSprite2D and not enfant.is_queued_for_deletion():
			jouee = enfant as AnimatedSprite2D
	_verifier(jouee != null, "Le coup a joué une animation")
	if jouee != null:
		_verifier(jouee.is_playing(), "…et elle joue vraiment")
		_egal(
			str(jouee.sprite_frames.get_animation_names()[0]), "dagger-slash",
			"…celle que l'essai avait montée sur la fiche"
		)
		var attendu: Vector2 = ecran._centre_en_pixels(monstre)
		_egal(jouee.global_position, attendu, "…à l'endroit du DÉFENSEUR, pas ailleurs")
		var direction: Vector2 = attendu - ecran._centre_en_pixels(heros)
		_egal(jouee.rotation, direction.angle(), "…et tournée vers lui")
	_verifier(
		ecran.get_child_count() > enfants_avant,
		"L'effet est bien un nœud de plus dans l'écran"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UNE ZONE SE VOIT AU SOL (16 déc. 2026, demande de l'auteur : brancher les pouvoirs et les zones).
## ⭐⭐ CE QU'ON ÉPROUVE, ET C'EST DU GESTE : la FORME déclarée par le pouvoir fait charger le bon telegraph, et
## une zone directionnelle est posée AU PIED DU LANCEUR — c'est là qu'est sa pointe — et TOURNÉE vers la case
## visée. ⚠️⚠️ LA DIRECTION EST LA VÉRIFICATION QUI MORD : sans elle, un cône part vers la droite quoi qu'il
## arrive, et un cône qui pointe à droite pendant que la cible est en bas à gauche, c'est un mensonge à l'écran.
## La position, elle, tombe forcément juste : elle ne dépend pas de la forme.
##
## ⭐ L'ESSAI MONTE SON POUVOIR (`FicheCapacite.new()`) : aucune donnée de l'auteur n'est lue ni recopiée, et le
## jour où il retouche ses pouvoirs, cet essai ne bouge pas d'une virgule.
func test_une_zone_joue_le_telegraph_de_sa_forme_au_pied_du_lanceur() -> void:
	var nom := "Une zone joue le telegraph de sa forme, au pied du lanceur et tourné vers la case visée"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# ⭐⭐ LA FORME VIENT DU POUVOIR, PAS DE L'ESSAI : c'est la RÈGLE que l'écran lit.
	var cap := FicheCapacite.new()
	cap.forme_de_zone = GameConstants.FormeDeZone.CONE
	cap.taille_de_zone = 3
	# ⚠️⚠️ LA PORTÉE EN CASES EST `range_squares`, PAS `portee` : `portee` est la BANDE du combat classique
	# (l'énumééré Distance CLOSE / MOYENNE / LONGUE) et vaut LONG par défaut. L'essai s'était trompé de champ — un
	# int dans un énuméré passe sans rien dire — et la zone sortait aussitôt par le garde de portée.
	cap.range_squares = 12
	ecran.pouvoir_choisi = { "capacite": cap, "objet": null }

	var mienne: Vector2i = ecran.plateau.origine_de(heros)
	# ⭐⭐ LE TELEGRAPH SUIT LA VISÉE (16 déc. 2026, demande de l'auteur) : il n'y a plus de POSE, il y a un
	# SURVOL. On donne la case survolée comme la souris le ferait, puis on demande à l'écran de suivre — c'est la
	# même porte que celle du jeu.
	ecran.case_survolee = mienne + Vector2i(1, 1)
	ecran._suivre_la_zone_du_regard(cap)

	var jouee: AnimatedSprite2D = null
	for enfant in ecran.get_children():
		if enfant is AnimatedSprite2D and not enfant.is_queued_for_deletion():
			jouee = enfant as AnimatedSprite2D
	_verifier(jouee != null, "La zone a joué un telegraph")
	if jouee != null:
		_egal(
			str(jouee.sprite_frames.get_animation_names()[0]), "aoe-cone-warn",
			"…celui de la FORME déclarée par le pouvoir"
		)
		_egal(
			jouee.global_position, ecran._centre_en_pixels(heros),
			"…posé AU PIED DU LANCEUR : c'est là qu'est sa pointe"
		)
		_verifier(
			not is_zero_approx(jouee.rotation),
			"…et TOURNÉ vers la case visée, pas laissé vers la droite"
		)

	# ⭐⭐ UN SEUL NŒUD, DÉPLACÉ : on survole une AUTRE case et le telegraph doit SUIVRE, pas s'empiler. ⚠️ C'est la
	# règle qui compte pour le joueur : un mouvement de souris arrive des dizaines de fois par seconde, et viser une
	# grande zone empilerait cinquante telegraphs si chaque case survolée en posait un neuf.
	var premier_noeud: Variant = jouee
	ecran.case_survolee = mienne + Vector2i(0, 1)
	ecran._suivre_la_zone_du_regard(cap)
	_verifier(
		is_instance_valid(ecran.telegraph_survole) and ecran.telegraph_survole == premier_noeud,
		"Un deuxième survol DÉPLACE le même telegraph au lieu d'en empiler un second"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐ CHAQUE FORME DE ZONE A SON TELEGRAPH, ET LE FICHIER EXISTE VRAIMENT — plus le pouvoir, qui lit son propre
## `effet_visuel` (le même champ que l'écran classique). ⚠️ C'est une vérification de CHEMIN, et elle compte : un
## `load` sur une scène absente ne casse rien (l'écran ne joue simplement rien), donc un telegraph manquant se
## tairait sans que personne ne s'en aperçoive. ⚠️ SINGLE n'est pas une zone : elle n'en a pas.
func test_les_formes_de_zone_ont_un_telegraph_qui_existe() -> void:
	var nom := "Chaque forme de zone a un telegraph qui existe, et un pouvoir lit son effet visuel"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var formes: Array[GameConstants.FormeDeZone] = [
		GameConstants.FormeDeZone.CONE,
		GameConstants.FormeDeZone.LINE,
		GameConstants.FormeDeZone.WALL,
		GameConstants.FormeDeZone.BLAST,
		GameConstants.FormeDeZone.BURST,
		GameConstants.FormeDeZone.EXPLOSION,
	]
	for forme in formes:
		_verifier(
			ecran._le_telegraph_d_une_forme(forme) != null,
			"La forme %d a un telegraph qui se charge vraiment" % int(forme)
		)
	_egal(
		ecran._le_telegraph_d_une_forme(GameConstants.FormeDeZone.SINGLE), null,
		"Une cible unique n'est pas une zone : elle n'a pas de telegraph"
	)

	# ⭐ LE POUVOIR LIT SON PROPRE CHAMP : l'essai le monte, puis le relit par la porte de l'écran.
	var scenario: PackedScene = load(
		"res://Assets/VFX/melee/dagger-slash/dagger-slash.tscn"
	) as PackedScene
	var cap := FicheCapacite.new()
	cap.effet_visuel = scenario
	_egal(ecran._l_effet_d_un_pouvoir(cap), scenario, "Un pouvoir lit l'effet visuel qu'il déclare")
	_egal(ecran._l_effet_d_un_pouvoir(null), null, "…et un pouvoir absent ne fait rien planter")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UN PROJECTILE PART DU LANCEUR ET L'IMPACT TOMBE À L'AUTRE BOUT (16 déc. 2026, demande de l'auteur).
## C'est la porte `EffetsVisuels.lancer` qui est éprouvée ici, directement : elle ne dépend d'aucune donnée, et
## c'est elle qui porte la règle du trajet (sa durée est celle du clip du projectile, pas une vitesse écrite).
##
## ⭐⭐ CE QUI MORD : le projectile doit être À L'ENDROIT DU LANCEUR au premier instant — le mutant qui le pose
## directement sur la cible est attrapé ici — il doit être TOURNÉ vers elle, et un Tween doit être en route. Puis
## le cas SANS PROJECTILE : l'impact doit se jouer À L'ARRIVÉE, jamais au départ.
##
## ⚠️ L'ESSAI PREND UNE SEULE SCÈNE POUR LES DEUX RÔLES (le même effet sert de projectile et d'impact) : c'est
## volontaire, la porte ne se soucie pas de l'art — et ça évite de dépendre du nom d'un fichier du pack.
func test_un_projectile_part_du_lanceur_et_un_impact_sans_projectile_se_pose_a_l_arrivee() -> void:
	var nom := "Un projectile part du lanceur, tourné vers sa cible — et sans projectile, l'impact tombe à l'arrivée"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var effet: PackedScene = load(
		"res://Assets/VFX/melee/dagger-slash/dagger-slash.tscn"
	) as PackedScene
	_verifier(effet != null, "L'effet monté par l'essai se charge")

	var depuis := Vector2(200.0, 800.0)
	var jusqu_a := Vector2(520.0, 600.0)
	var projectile: Node = EffetsVisuels.lancer(ecran, effet, effet, depuis, jusqu_a, 2.0)
	_verifier(projectile != null, "Un projectile a été lancé")
	if projectile != null:
		_egal(projectile.global_position, depuis, "…il part DU LANCEUR, pas de la cible")
		_egal((projectile as Node2D).scale, Vector2(2.0, 2.0), "…à l'échelle de l'écran")
		_egal(
			(projectile as Node2D).rotation, (jusqu_a - depuis).angle(),
			"…et il est TOURNÉ vers sa cible"
		)
		_verifier(
			not ecran.get_tree().get_processed_tweens().is_empty(),
			"…et il est bien en route : un Tween tourne"
		)

	# ⭐⭐ SANS PROJECTILE : rien ne voyage, et l'impact se pose LÀ OÙ IL DOIT TOMBER. C'est ce chemin qui fait que
	# tous les pouvoirs d'aujourd'hui (un `effet_visuel` et rien d'autre) gardent leur comportement.
	# ⭐⭐⭐ ET L'ORIENTATION DE L'IMPACT EST MAINTENANT LE CHOIX DE L'APPELANT (16 déc. 2026, demande de l'auteur :
	# « En mode tactique appliquer l'animation d'impact sans orientation (laisser l'orientation sur l'animation de
	# projectile) »). ⚠️⚠️ LES DEUX CAS SONT ICI, parce qu'ils coexistent : le GESTE d'un coup d'arme garde son sens
	# (une entaille part du bon côté, règle du 16 déc. 2026), l'ATTERRISSAGE d'un pouvoir se pose tel quel — le
	# projectile, lui, a dit d'où venait le coup.
	var pose: Node = EffetsVisuels.lancer(ecran, null, effet, depuis, jusqu_a)
	_verifier(pose != null, "Sans projectile, l'impact se joue quand même")
	if pose != null:
		_egal(pose.global_position, jusqu_a, "…À L'ARRIVÉE, pas au départ du lanceur")
		_egal(
			(pose as Node2D).rotation, (jusqu_a - depuis).angle(),
			"…et par DÉFAUT il est orienté : c'est le geste d'un coup d'arme, qui a un sens"
		)

	var pose_sans_orientation: Node = EffetsVisuels.lancer(
		ecran, null, effet, depuis, jusqu_a, 1.0, 1.0, false
	)
	_verifier(pose_sans_orientation != null, "…et il se joue aussi sans orientation")
	if pose_sans_orientation != null:
		_egal(
			(pose_sans_orientation as Node2D).rotation, 0.0,
			"…tourné à ZÉRO quand l'appelant le demande : l'impact d'un pouvoir se pose tel qu'il est dessiné"
		)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LE CLIC DROIT SUR UN COMBATTANT OUVRE SA FICHE (16 déc. 2026, demande de l'auteur : « comme en mode
## classique ») : un héros en LECTURE SEULE, une créature avec sa fiche ENTIÈRE.
## ⭐⭐⭐ ET DEPUIS LE 18 DÉC. 2026 (demande de l'auteur) : les plateaux n'ont PAS d'identification — en échange,
## la fiche d'un monstre s'ouvre sans « ??? » (rang maximal passé à `PopupFicheAdversaire`), même avec un
## bestiaire vide, là où le combat classique exige le jet de connaissance pour dévoiler ses détails.
##
## ⭐⭐ CE QU'ON ÉPROUVE, ET C'EST LE GESTE COMPLET : l'événement part par la VRAIE route (`_unhandled_input`, comme
## la souris l'emporte), il tombe SUR un combattant désigné par sa position à l'écran, et la bonne fiche s'ouvre.
## ⚠️⚠️ ET LES DEUX GARDES SONT ÉPROUVÉS AUSSI : sur de la case vide la fiche ne s'ouvre pas (c'est l'annulation
## qui reprend la main), et PENDANT UNE VISÉE non plus — c'est littéralement la règle du classique, où le clic
## droit annule dès qu'un sous-menu est ouvert et n'ouvre une fiche qu'au menu principal.
func test_le_clic_droit_ouvre_la_fiche_du_combattant_sous_la_souris() -> void:
	var nom := "Le clic droit ouvre la fiche du combattant sous la souris — sauf case vide, et sauf pendant une visée"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var bestiaire_avant: Dictionary = GameState.bestiaire.duplicate(true)

	# ⭐⭐ LA POSITION N'EST PAS RECOPIÉE : elle se lit à l'écran, au centre en pixels de l'empreinte du héros.
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_RIGHT
	clic.pressed = true
	clic.position = ecran._centre_en_pixels(heros)

	ecran._unhandled_input(clic)
	_verifier(ecran.popup_fiche_perso.visible, "Le clic droit sur un héros ouvre SA fiche")
	ecran.popup_fiche_perso.hide()

	# ⭐ UNE CRÉATURE : la fiche de l'adversaire — ENTIÈRE, sans identification (les plateaux n'en font pas).
	var monstre: FicheEntite = ecran._cible_la_plus_proche(heros)
	_verifier(monstre != null, "Un adversaire est posé sur le plateau")
	if monstre != null:
		GameState.bestiaire[Identification.get_cle(monstre)] = 0
		_egal(Identification.get_rang_connu(monstre), 0,
			"La créature n'est pas identifiée (aucun jet de connaissance sur un plateau)")
		var clic_ennemi := InputEventMouseButton.new()
		clic_ennemi.button_index = MOUSE_BUTTON_RIGHT
		clic_ennemi.pressed = true
		clic_ennemi.position = ecran._centre_en_pixels(monstre)
		ecran._unhandled_input(clic_ennemi)
		_verifier(
			ecran._fiche_adversaire != null and ecran._fiche_adversaire.visible,
			"…et sur une créature, c'est la sienne qui s'ouvre"
		)
		if ecran._fiche_adversaire != null:
			var fiche: PopupFicheAdversaire = ecran._fiche_adversaire
			var rang_max := DescriptionAdversaire.get_rang_maximal()
			_egal(fiche.get_rang_affiche(), rang_max,
				"La fiche s'ouvre au rang maximal : pas d'identification sur les plateaux")
			_egal(fiche._label_titre.text, DescriptionAdversaire.get_titre(monstre, rang_max),
				"…le vrai nom est lisible, même au rang 0 du bestiaire")
			_egal(fiche._label_corps.text, DescriptionAdversaire.get_corps(monstre, rang_max),
				"…et toutes ses sections sont ouvertes")
	if ecran._fiche_adversaire != null:
		ecran._fiche_adversaire.hide()
	GameState.bestiaire = bestiaire_avant

	# ⚠️⚠️ PREMIER GARDE : sur de la case vide, aucune fiche — c'est l'annulation qui reprend la main.
	var vide := InputEventMouseButton.new()
	vide.button_index = MOUSE_BUTTON_RIGHT
	vide.pressed = true
	vide.position = Vector2(1.0, 1.0)
	ecran._unhandled_input(vide)
	_verifier(not ecran.popup_fiche_perso.visible, "Sur de la case vide, aucune fiche ne s'ouvre")

	# ⚠️⚠️ SECOND GARDE : pendant une visée, le clic droit annule et n'ouvre rien. C'est le geste qui compte — une
	# fiche ouverte au milieu d'une visée ferait perdre le choix en cours pour lire un portrait.
	var cap := FicheCapacite.new()
	ecran.pouvoir_choisi = { "capacite": cap, "objet": null }
	ecran._unhandled_input(clic)
	_verifier(
		not ecran.popup_fiche_perso.visible,
		"Pendant une visée, le clic droit annule sans ouvrir de fiche"
	)
	_verifier(ecran.pouvoir_choisi.is_empty(), "…et la visée est bien annulée")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LE DÉPLACEMENT EN DIAGONALE — ET CE N'ÉTAIT PAS UN ARRONDI (16 déc. 2026, DEUX signalements de l'auteur :
## d'abord « il me reste encore une case », puis, après ma correction, « il ne m'en reste plus que 2 »).
##
## ⚠️⚠️ IL Y A DEUX UNITÉS, ET C'EST TOUT LE PIÈGE : le BUDGET et la ZONE comptent en CASES — avec l'alternance
## 1-2-1-2 des diagonales, celle que l'auteur a demandée —, tandis que le PRIX d'un chemin se compte en DEMI-CASES
## (un pas droit vaut 2, une diagonale 3, voir PlateauTactique._cout_d_un_pas). Soustraire l'un de l'autre donne un
## reste faux, dans un sens comme dans l'autre : c'est ce que l'auteur a vu deux fois de suite.
##
## ⭐⭐⭐ L'INVARIANT EST CELUI QU'IL A ÉNONCÉ LUI-MÊME : « si j'ai 4 cases de déplacement en diagonale à
## l'origine ». Les cases parcourues en diagonale, ajoutées à celles qui restent atteignables en diagonale, doivent
## donc toujours faire QUATRE — à chaque pas, et pas seulement au départ. ⭐ Mesuré le 18 déc. (execute_script sur
## une vraie partie) : budget 6 cases, pas droit 2 demi-cases, diagonale 3, et 4 diagonales atteignables au départ.
func test_la_diagonale_disponible_ne_se_perd_pas_en_chemin() -> void:
	var nom := "Le total des cases atteignables en diagonale ne change pas quand on en parcourt une partie"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# ⭐ LE DÉPART : combien de cases en diagonale la zone calculée par l'écran laisse-t-elle atteindre ?
	var disponibles := _diagonale_max(ecran, ecran.plateau.origine_de(heros))
	_verifier(disponibles > 1, "Au départ, plusieurs cases sont atteignables en diagonale")
	var faites := 0

	# ⭐⭐ PAS À PAS, ET L'INVARIANT DOIT TENIR À CHAQUE FOIS : parcourues + encore atteignables = disponibles.
	while faites < disponibles:
		var avant: Vector2i = ecran.plateau.origine_de(heros)
		_click_sur_case(ecran, avant + Vector2i(1, 1))
		# ⚠️ On ne compte un pas que si le héros a VRAIMENT bougé : un clic refusé ne doit pas fausser l'invariant.
		if ecran.plateau.origine_de(heros) == avant:
			break
		faites += 1
		var restantes := _diagonale_max(ecran, ecran.plateau.origine_de(heros))
		_egal(
			faites + restantes, disponibles,
			"Après %d case(s) en diagonale il en reste %d : le total ne doit pas bouger" % [faites, restantes]
		)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ DEUX BUGS SIGNALÉS PAR L'AUTEUR, ET LEURS DEUX CAUSES RÉELLES (16 déc. 2026).


func _diagonale_max(ecran: Variant, depuis: Vector2i) -> int:
	var loin := 0
	for etape in range(1, 8):
		if ecran.positions_atteignables.has(depuis + Vector2i(etape, etape)):
			loin = etape
	return loin


func _click_sur_case(ecran: Variant, cellule: Vector2i) -> void:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	var coin: Vector2 = Vector2(ecran.carte.position)
	clic.position = coin + (
		Vector2(cellule) + Vector2(0.5, 0.5)
	) * float(GameConstants.PIXELS_PAR_CASE)
	ecran._unhandled_input(clic)
##
## ① LE DÉPLACEMENT EN DIAGONALE LAISSAIT UNE CASE, et ce n'était PAS un arrondi : l'écran payait chaque case du
## chemin à 1 (son prix d'ENTRÉE) alors que la règle du plateau compte un pas droit 2 et une diagonale 3 — et il
## payait en plus la case de DÉPART. ⭐⭐ ON ÉPROUVE LA RÈGLE À SA SOURCE : `prix_du_chemin` doit rendre 0 pour un
## chemin d'une seule case, 2 pour un pas droit, 3 pour une diagonale.
##
## ② LA FICHE EN LECTURE SEULE LAISSAIT CHANGER LE PORTRAIT — et c'était plus grave qu'un défaut d'affichage :
## changer le portrait ÉCRIT sur la fiche, donc le signal de modification part, et en tactique ce signal fait payer
## l'action au héros. Regarder une fiche pouvait coûter un tour. ⭐⭐ ON ÉPROUVE LE BOUTON, pas le drapeau, et dans
## LES DEUX SENS : éteint en lecture seule, rallumé quand la fiche passe en écriture.
func test_le_diagonal_se_paie_juste_et_la_fiche_en_lecture_seule_ferme_le_portrait() -> void:
	var nom := "Le pas diagonal se paie 3, et une fiche en lecture seule ne laisse pas changer le portrait"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# ① LA RÈGLE DU DÉPLACEMENT. ⭐ Les chiffres sont ceux que la règle du plateau ÉCRIT (pas droit 2, diagonale 3,
	# en unités doublées), et un chemin d'une seule case vaut 0 : c'est le départ, on ne le parcourt pas.
	var seule: Array[Vector2i] = [Vector2i.ZERO]
	var droit: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0)]
	var diagonale: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 1)]
	_egal(
		ecran.plateau.prix_du_chemin(seule, heros), 0,
		"Un chemin d'une seule case ne paie rien : c'est la case de départ"
	)
	_egal(ecran.plateau.prix_du_chemin(droit, heros), 2, "Un pas droit vaut 2")
	_egal(
		ecran.plateau.prix_du_chemin(diagonale, heros), 3,
		"Une diagonale vaut 3 — la case et demie de l'auteur"
	)

	# ② LA FICHE EN LECTURE SEULE. ⭐⭐ Le BOUTON décide si un clic passe : c'est lui qu'on interroge.
	ecran.popup_fiche_perso.ouvrir(heros, true)
	_verifier(
		ecran.popup_fiche_perso.btn_portrait.disabled,
		"En LECTURE SEULE, le bouton du portrait est éteint : on ne modifie pas ce qu'on vient consulter"
	)
	_verifier(
		ecran.popup_fiche_perso.btn_portrait.visible,
		"…mais il reste VISIBLE, parce qu'il MONTRE le portrait — c'est l'intérêt d'une fiche"
	)
	ecran.popup_fiche_perso.ouvrir(heros, false)
	_verifier(
		not ecran.popup_fiche_perso.btn_portrait.disabled,
		"En écriture (la taverne), le bouton du portrait se rallume"
	)

	ecran.queue_free()
	_fin(nom)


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


## ==============================================================================
## 11. LES POUVOIRS DU TOUR (les sorts, les capacités, les objets)
## ==============================================================================

## Un pouvoir d'essai, gratuit, qui frappe les PV. ⚠️ AUCUN FICHIER DU CATALOGUE N'EST OUVERT, et « 0 » pour la
## portée en cases veut dire « je ne dis rien » — la convention du projet : c'est alors la bande qui parle.
func _un_pouvoir_de_degats(portee_en_cases: int, cible: GameConstants.Target = GameConstants.Target.ENEMY) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Le pouvoir de l'essai"
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.range_squares = portee_en_cases
	cap.cible = cible
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "1d4"
	cap.effets = ([effet] as Array[EffetCapacite])
	return cap


## ⭐⭐⭐ LA PORTÉE SE LIT, ELLE NE S'INVENTE PAS : la portée chiffrée du projet quand elle est écrite (« 0 » =
## « je ne dis rien »), sinon la BANDE — qui se lit en cases, comme son propre énuméré le dit. Et jamais moins
## d'une case, sans quoi un pouvoir de contact n'atteindrait que lui-même.
func test_la_portee_d_un_pouvoir_se_lit_en_cases() -> void:
	_debut("La portée d'un pouvoir se lit en cases, de la plus précise à la plus générale")

	var ecran: Variant = _une_partie()
	var cap := _un_pouvoir_de_degats(0)
	cap.portee = GameConstants.Distance.LONG
	_egal(
		ecran._portee_d_un_pouvoir(cap), int(GameConstants.Distance.LONG),
		"Sans portée chiffrée, c'est la bande qui parle — et elle se lit en cases"
	)

	cap.range_squares = 5
	_egal(ecran._portee_d_un_pouvoir(cap), 5, "…et la portée chiffrée l'emporte dès qu'elle est écrite")

	cap.range_squares = 0
	cap.portee = GameConstants.Distance.CLOSE
	_egal(ecran._portee_d_un_pouvoir(cap), 1, "Un pouvoir de contact vaut UNE case, jamais zéro")

	ecran.queue_free()
	_fin("La portée d'un pouvoir se lit en cases, de la plus précise à la plus générale")


## ⭐⭐⭐ LE CIBLAGE D'UN POUVOIR, ÉPROUVÉ DES DEUX CÔTÉS : il prend ce qu'il déclare, et RIEN d'autre. Un test qui
## ne vérifierait que le cas favorable passerait aussi bien si le pouvoir prenait tout le monde.
##
## ⚠️⚠️⚠️ ET IL JUGE LE CHAMP DU PLATEAU, PAS CELUI DU CLASSEUR (15 déc. 2026) : les deux existent, et l'auteur a
## voulu qu'ils soient SÉPARÉS — « certains pouvoirs touchant un groupe d'ennemis dans le mode actuel pourraient
## toucher tout le monde en mode plateau (boule de feu), je ne veux pas que les deux puissent se marcher dessus ».
## Cet essai affirmait l'inverse (le plateau lisait `cible`) : il a rougi, avec trois reçus — un pouvoir d'allié ne
## prenait plus son compagnon, un pouvoir sur soi ne se prenait plus. C'est l'auteur qui a tranché, et l'essai suit.
func test_un_pouvoir_ne_prend_que_ce_qu_il_vise() -> void:
	_debut("Un pouvoir ne prend que ce que son ciblage de plateau déclare")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var compagnon: FicheEntite = ecran.equipe[1]
	var monstre: FicheEntite = ecran.groupes[0].get_premier_vivant()
	_verifier(monstre != null, "L'essai a bien un monstre à viser")

	var cap := _un_pouvoir_de_degats(40)
	cap.cible_plateau = GameConstants.Target.ENEMY
	_verifier(ecran._le_pouvoir_peut_viser(cap, heros, monstre), "Un pouvoir d'ennemi prend un monstre")
	_verifier(not ecran._le_pouvoir_peut_viser(cap, heros, compagnon), "…et jamais un compagnon")

	cap.cible_plateau = GameConstants.Target.ALLY
	_verifier(ecran._le_pouvoir_peut_viser(cap, heros, compagnon), "Un pouvoir d'allié prend un compagnon")
	_verifier(not ecran._le_pouvoir_peut_viser(cap, heros, monstre), "…et jamais un ennemi")

	cap.cible_plateau = GameConstants.Target.SELF
	_verifier(ecran._le_pouvoir_peut_viser(cap, heros, heros), "Un pouvoir sur soi se prend soi-même")
	_verifier(not ecran._le_pouvoir_peut_viser(cap, heros, compagnon), "…et personne d'autre")

	ecran.queue_free()
	_fin("Un pouvoir ne prend que ce que son ciblage de plateau déclare")


## ⭐⭐⭐ LE GESTE COMPLET, PAR LE MÊME GUICHET QUE LA SOURIS : on choisit un pouvoir, la créature lointaine
## apparaît comme cible, on clique dessus, et le pouvoir PART — les PV descendent, le journal parle, l'action est
## dépensée. C'est la règle de la couche qui travaille ; l'écran ne fait que la servir.
func test_un_clic_lance_le_pouvoir_choisi() -> void:
	_debut("Un pouvoir choisi se lance en cliquant sa cible, et le tour est dépensé")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	# ⚠️ Un héros de l'essai n'a ni sort ni objet : le bouton des pouvoirs doit donc rester éteint pour lui.
	_egal(ecran._a_un_pouvoir(heros), false, "Sans sort ni objet, l'écran ne promet aucun pouvoir")

	var lointain: FicheEntite = ecran.groupes[1].get_premier_vivant()
	_verifier(lointain != null, "L'essai a bien un monstre éloigné")
	var pv_avant := lointain.pv_actuels

	# ⭐ LA PORTÉE EST CELLE DU POUVOIR (40 cases) et non celle de l'arme : c'est ce que ce choix démontre.
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_degats(40),
		"objet": null,
		"utilisable": true,
	})
	_verifier(
		ecran.cibles_possibles.has(lointain),
		"Le monstre éloigné est à portée de CE pouvoir, alors qu'il ne l'est pas d'une arme"
	)

	_clic(ecran, ecran.plateau.origine_de(lointain))

	_verifier(lointain.pv_actuels < pv_avant, "Le pouvoir a marqué sa cible")
	_egal(ecran.action_prise, true, "Lancer un pouvoir dépense l'action du tour")
	_verifier(
		not str(ecran.label_journal.text).is_empty(),
		"…et le journal a raconté ce qui s'est passé"
	)
	_verifier(
		(ecran.pouvoir_choisi as Dictionary).is_empty(),
		"Le pouvoir choisi est oublié une fois lancé : le tour suivant repart à neuf"
	)

	ecran.queue_free()
	_fin("Un pouvoir choisi se lance en cliquant sa cible, et le tour est dépensé")


## ⭐⚠️⚠️ LE REFUS S'EXPLIQUE, encore et toujours (la leçon du 13 déc.) : un pouvoir qui ne porte pas jusque-là
## doit le DIRE, avec l'écart et la portée lus sur le plateau. Un refus muet ferait croire à un jeu bloqué.
func test_cliquer_hors_de_portee_d_un_pouvoir_s_explique() -> void:
	_debut("Cliquer hors de portée d'un pouvoir s'explique, et ne fait rien")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	var lointain: FicheEntite = ecran.groupes[1].get_premier_vivant()
	var pv_avant := lointain.pv_actuels
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_degats(1),
		"objet": null,
		"utilisable": true,
	})
	# ⚠️ SANS CETTE VÉRIFICATION, LE TEST NE PROUVERAIT RIEN : si le monstre se trouvait à une case, il serait à
	# portée et le refus n'aurait pas lieu d'être.
	_verifier(
		not ecran.cibles_possibles.has(lointain),
		"Le monstre éloigné est bien HORS de portée d'un pouvoir qui ne porte qu'à une case"
	)
	ecran.label_journal.text = ""

	_clic(ecran, ecran.plateau.origine_de(lointain))

	_verifier(
		not str(ecran.label_journal.text).is_empty(),
		"Le refus est EXPLIQUÉ au lieu de rester muet"
	)
	_egal(lointain.pv_actuels, pv_avant, "…et la créature n'a rien subi")
	_egal(ecran.action_prise, false, "Le tour n'est pas dépensé : le joueur n'a rien fait")

	ecran.queue_free()
	_fin("Cliquer hors de portée d'un pouvoir s'explique, et ne fait rien")


## ⭐⭐⭐ UN POUVOIR QUI PREND « TOUS LES ENNEMIS » LES PREND TOUS : c'est la règle de l'écran d'origine (voir
## ActionsDeCombat.la_cible_prend_tout_le_camp), et le plateau l'ignorait — le sort ne tombait que sur la
## créature cliquée. ⚠️ Le test regarde AUSSI nos gens, sans quoi il passerait si le sort prenait tout le monde.
func test_un_pouvoir_de_camp_prend_tout_le_camp() -> void:
	_debut("Un pouvoir qui prend tous les ennemis les prend tous, et laisse nos gens tranquilles")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var premier: FicheEntite = ecran.groupes[0].get_premier_vivant()
	var second: FicheEntite = ecran.groupes[1].get_premier_vivant()
	_verifier(premier != null and second != null, "L'essai a bien deux groupes en face")
	var pv_heros := heros.pv_actuels
	var pv_premier := premier.pv_actuels
	var pv_second := second.pv_actuels

	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_degats(40, GameConstants.Target.ALL_ENEMY),
		"objet": null,
		"utilisable": true,
	})
	_clic(ecran, ecran.plateau.origine_de(premier))

	_verifier(premier.pv_actuels < pv_premier, "Le premier ennemi encaisse")
	_verifier(second.pv_actuels < pv_second, "…et le SECOND aussi, sans avoir été cliqué")
	_egal(heros.pv_actuels, pv_heros, "Nos gens, eux, n'ont rien subi")

	ecran.queue_free()
	_fin("Un pouvoir qui prend tous les ennemis les prend tous, et laisse nos gens tranquilles")


## ⭐⭐ ET LE CONTRAIRE EST VRAI AUSSI : le MÊME pouvoir, avec un ciblage d'UNE créature, ne prend que celle
## qu'on a cliquée. C'est cette paire qui prouve que la distinction est réelle, et non un hasard du décor.
func test_un_pouvoir_d_une_seule_cible_ne_prend_que_la_sienne() -> void:
	_debut("Un pouvoir d'une seule cible ne prend que la créature cliquée")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var premier: FicheEntite = ecran.groupes[0].get_premier_vivant()
	var second: FicheEntite = ecran.groupes[1].get_premier_vivant()
	var pv_premier := premier.pv_actuels
	var pv_second := second.pv_actuels

	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_degats(40, GameConstants.Target.ENEMY),
		"objet": null,
		"utilisable": true,
	})
	_clic(ecran, ecran.plateau.origine_de(premier))

	_verifier(premier.pv_actuels < pv_premier, "La créature cliquée encaisse")
	_egal(second.pv_actuels, pv_second, "…et l'autre n'est pas touchée")

	ecran.queue_free()
	_fin("Un pouvoir d'une seule cible ne prend que la créature cliquée")


## ⭐⚠️⚠️ UNE CASE VIDE NE RESTE PLUS MUETTE : cliquer une case sans personne n'avait AUCUNE réponse, ce qui fait
## croire à un jeu bloqué. On éprouve les DEUX cas — sans pouvoir choisi, puis avec (c'est la porte des sorts
## de zone, le jour où l'auteur décidera qu'un pouvoir tombe sur une case).
func test_cliquer_une_case_vide_repond_quelque_chose() -> void:
	_debut("Cliquer une case vide répond quelque chose au lieu de rester muet")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# Le coin opposé de la carte : personne ne s'y tient, et personne n'y arrive en un tour.
	var case_vide := Vector2i(ecran.plateau.largeur - 1, ecran.plateau.hauteur - 1)
	_verifier(ecran.plateau.unite_sur(case_vide) == null, "La case visée est bien vide")
	# ⚠️ SANS CETTE VÉRIFICATION, LE TEST NE PROUVERAIT RIEN : une case atteignable déplacerait le héros et
	# l'écran parlerait pour une autre raison (le déplacement n'est pas un refus).
	_verifier(
		not ecran.positions_atteignables.has(case_vide),
		"…et elle est bien HORS d'atteinte de ce tour"
	)

	ecran.label_journal.text = ""
	_clic(ecran, case_vide)
	_verifier(not str(ecran.label_journal.text).is_empty(), "Sans pouvoir choisi, l'écran répond")

	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_degats(1),
		"objet": null,
		"utilisable": true,
	})
	ecran.label_journal.text = ""
	_clic(ecran, case_vide)
	_verifier(
		not str(ecran.label_journal.text).is_empty(),
		"Avec un pouvoir choisi, l'écran répond aussi"
	)

	ecran.queue_free()
	_fin("Cliquer une case vide répond quelque chose au lieu de rester muet")


## ==============================================================================
## 12. LES POUVOIRS DE ZONE (les formes de la 4e, demandées par l'auteur)
## ==============================================================================

## Un pouvoir de ZONE d'essai : la forme et sa taille, et une portée généreuse — c'est la ZONE qui doit décider
## de qui elle prend, et non la portée du lanceur. À remettre par-dessus le pouvoir de dégâts de l'essai.
func _un_pouvoir_de_zone(forme: GameConstants.FormeDeZone, taille: int) -> FicheCapacite:
	var cap := _un_pouvoir_de_degats(40, GameConstants.Target.ENEMY)
	cap.nom = "La zone de l'essai"
	cap.forme_de_zone = forme
	cap.taille_de_zone = taille
	return cap


## Une case VOISINE de celle-ci où personne ne se tient. C'est ce qu'il faut pour éprouver qu'une zone S'ÉTEND,
## et non qu'elle vise une créature : viser la créature elle-même ne prouverait rien.
func _une_case_vide_autour_de(ecran: Variant, ou: Vector2i) -> Vector2i:
	for pas in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var case_visee: Vector2i = ou + pas
		if (
			ecran.plateau.est_dans_la_carte(case_visee)
			and ecran.plateau.unite_sur(case_visee) == null
		):
			return case_visee
	return ou


## ⭐ UNE CASE LIBRE ASSEZ LOIN D'UN POINT : c'est ce qu'il faut pour ÉCARTER une créature d'une zone qu'on veut
## éprouver. On balaie la carte dans un ordre FIXE — donc deux essais identiques trouvent la même case — et on
## rend la première qui convient. Rend (-1, -1) s'il n'y en a pas : c'est à l'appelant de le dire, jamais à cette
## fonction de mentir sur ce qu'elle a trouvé.
func _une_case_libre_loin_de(ecran: Variant, point: Vector2i, distance_minimale: int) -> Vector2i:
	for y in range(ecran.plateau.hauteur):
		for x in range(ecran.plateau.largeur):
			var case_visee := Vector2i(x, y)
			if not ecran.plateau.est_libre_pour(case_visee):
				continue
			if PlateauTactique.distance_carree(case_visee, point) < distance_minimale:
				continue
			return case_visee
	return Vector2i(-1, -1)


## ⭐⭐⭐ LA PREMIÈRE CASE LIBRE DONT LA ZONE NE PREND PERSONNE (6 janv. 2027). On balaie la carte dans un ordre
## FIXE — deux montages identiques trouvent donc la même case —, et on exige que TOUTES les cases de la forme
## demandée (le carré de `rayon` autour de la case, comme `ReglesTactiques.cases_d_une_forme` le dessine pour un
## BURST) soient vides. C'est la géométrie qui parle, jamais une distance approximative : un « à côté » peut être
## DANS la zone, et c'est précisément l'erreur que cet outil existe pour ne plus commettre.
##
## ⚠️ LA CASE RESTE À PORTÉE DU LANCEUR (`portee`) : sinon le refus viendrait de la portée, et l'essai croirait
## avoir éprouvé la règle des cibles. Rend (-1, -1) quand la carte n'offre pas une telle case — c'est à l'appelant
## de le dire, jamais à cette fonction de mentir sur ce qu'elle a trouvé.
func _une_case_libre_hors_de_la_zone_de_tout_le_monde(
	ecran: Variant, rayon: int, lanceur: FicheEntite, portee: int
) -> Vector2i:
	var occupees := {}
	for occupe in ecran.plateaux_occupants():
		if occupe == null:
			continue
		var depart: Vector2i = ecran.plateau.origine_de(occupe)
		var taille: Vector2i = ecran.plateau.taille_de(occupe)
		for cy in range(maxi(1, taille.y)):
			for cx in range(maxi(1, taille.x)):
				occupees[depart + Vector2i(cx, cy)] = true
	for y in range(ecran.plateau.hauteur):
		for x in range(ecran.plateau.largeur):
			var case_visee := Vector2i(x, y)
			if not ecran.plateau.est_libre_pour(case_visee):
				continue
			if PlateauTactique.distance_carree(case_visee, ecran.plateau.origine_de(lanceur)) > portee:
				continue
			var vide := true
			for dy in range(-rayon, rayon + 1):
				for dx in range(-rayon, rayon + 1):
					if occupees.has(case_visee + Vector2i(dx, dy)):
						vide = false
						break
				if not vide:
					break
			if vide:
				return case_visee
	return Vector2i(-1, -1)


## ⭐⭐⭐ UNE ZONE S'ÉTEND AUTOUR DE LA CASE CLIQUÉE : on clique une case VIDE à côté d'un ennemi, et il doit
## encaisser quand même. C'est la seule façon de prouver qu'il y a une zone — cliquer la créature elle-même
## passerait aussi bien si le sort ne prenait qu'une case. Et l'ennemi qui est ailleurs dans la salle doit être
## épargné, sans quoi un sort qui frappe « tout ce qui est à portée » passerait aussi.
func test_une_zone_prend_ce_qui_s_y_trouve() -> void:
	_debut("Une zone s'étend autour de la case cliquée, et laisse le reste de la salle")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var proche: FicheEntite = ecran.groupes[0].get_premier_vivant()
	var loin: FicheEntite = ecran.groupes[1].get_premier_vivant()
	_verifier(proche != null and loin != null, "L'essai a bien deux groupes en face")
	var pv_proche := proche.pv_actuels
	var pv_loin := loin.pv_actuels
	var sa_case: Vector2i = ecran.plateau.origine_de(loin)
	var a_cote := _une_case_vide_autour_de(ecran, sa_case)
	_verifier(
		a_cote != sa_case,
		"On a bien trouvé une case VOISINE et vide : sans elle, ce test ne prouverait rien de la zone"
	)

	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1),
		"objet": null,
		"utilisable": true,
	})
	# ⚠️ Un pouvoir de zone ne surligne AUCUNE créature : c'est la case cliquée qui décide (voir _poser_la_zone).
	_egal(
		(ecran.cibles_possibles as Array).size(), 0,
		"Un pouvoir de zone ne désigne pas de créature : il se pose sur une case"
	)

	_clic(ecran, a_cote)

	_verifier(
		loin.pv_actuels < pv_loin,
		"L'ennemi encaisse alors qu'on a cliqué la case VIDE d'à côté : la zone s'étend bien"
	)
	_egal(proche.pv_actuels, pv_proche, "…et celui qui est ailleurs dans la salle est épargné")
	_egal(ecran.action_prise, true, "Poser une zone dépense l'action du tour")

	ecran.queue_free()
	_fin("Une zone s'étend autour de la case cliquée, et laisse le reste de la salle")


## ⭐⭐⭐ LE PLANTAGE VU PAR L'AUTEUR EN PLEIN ESSAI (15 déc. 2026, en d100) : « Invalid access to property or key
## 'type_degat' on a base object of type 'Resource (FicheCapacite)' ». Le placement d'une zone demandait à la fiche
## un champ qui n'existe sur AUCUNE fiche ; il demande maintenant `FicheCapacite.get_element_declare`, dont la
## lecture est éprouvée à part (voir Tests/test_element_des_pouvoirs.gd).
##
## ⚠️⚠️ CE QU'IL FAUT COMPRENDRE AVANT DE TOUCHER À CET ESSAI : une fonction GDScript qui tombe sur une lecture
## invalide S'ARRÊTE LÀ et rend la valeur par DÉFAUT de son type — mesuré : `Vector2i(0, 0)` — au lieu du
## `Vector2i(-1, -1)` du renoncement. La créature « posait » donc sa zone au coin de la carte, et l'écran lui
## répondait ensuite que la case était hors de portée. C'est ce (0,0) que l'essai refuse, en montant la situation
## où la SEULE réponse juste est le renoncement.
##
## ⚠️ LA SITUATION EST MONTÉE À LA MAIN, PARCE QUE LE DÉFAUT NE SE VOYAIT QUE LÀ : il fallait une créature du CAMP
## du lanceur sur une case de la zone possible — sans allié dedans, la ligne fautive n'était jamais atteinte. On
## colle donc l'allié au contact, on écarte les héros, et le pouvoir ne porte que sur la case du lanceur (portée 0,
## taille 1) : dedans, il n'y a que des alliés — donc il n'y a rien à faire.
func test_le_placement_de_zone_ne_plante_pas_sur_un_allie() -> void:
	var nom := "Le placement de zone lit l'élément sur la fiche, et renonce au lieu de planter sur un allié"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = ecran.groupes[0].get_premier_vivant()
	var allie: FicheEntite = ecran.groupes[1].get_premier_vivant()
	# ⚠️ TOUS LES MONSTRES SONT DU MÊME CAMP (GameConstants.CampTactique.ENNEMIS, voir DeploiementTactique) : le
	# second groupe est donc bien un allié du premier, et c'est ce que la ligne fautive cherchait à reconnaître.
	_verifier(monstre != null and allie != null, "L'essai a deux monstres : le premier a donc un allié")
	if monstre == null or allie == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⚠️ L'ALLIÉ N'EST PAS RÉSISTANT : c'est le cas ordinaire, celui où il PÈSE contre — donc celui où l'écran doit
	# lire son élément pour de vrai (voir ChoixDesPouvoirs.resiste_un_allie).
	allie.resistances = {}

	var cap := _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1)
	# ⭐ LA ZONE NE PORTE QUE SUR LA CASE DU LANCEUR : à portée 0, aucune autre case n'est candidate, et ce qu'elle
	# prend est donc exactement ce qui l'entoure. C'est la règle du zéro de l'auteur, éprouvée ailleurs.
	cap.range_squares = 0

	var sienne: Vector2i = ecran.plateau.origine_de(monstre)
	var voisine := _case_libre_voisine(ecran, monstre)
	_verifier(voisine != Vector2i(-1, -1), "Il y a une case libre à côté du monstre, pour y poser son allié")
	if voisine == Vector2i(-1, -1):
		ecran.queue_free()
		_fin(nom)
		return
	ecran._deplacer(allie, voisine)
	ecran._on_mouvement_termine()
	_egal(ecran.plateau.origine_de(allie), voisine, "L'allié est au contact du monstre, donc dans sa zone")

	# …et les héros, tous, assez loin pour n'entrer dans aucune zone possible.
	for heros in ecran.equipe:
		var loin := _une_case_libre_loin_de(ecran, sienne, 4)
		_verifier(loin != Vector2i(-1, -1), "L'essai trouve de quoi écarter %s" % heros.nom)
		if loin == Vector2i(-1, -1):
			continue
		ecran._deplacer(heros, loin)
		ecran._on_mouvement_termine()

	var ancre: Vector2i = ecran._placement_de_zone(monstre, cap)
	_egal(
		ancre, Vector2i(-1, -1),
		"Personne à prendre, un allié dans la zone : elle RENONCE — jamais une case qu'elle n'a pas choisie"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## LA FORME DE LA ZONE SE MONTRE SOUS LE SURVOL (14 déc. 2026, demande de l'auteur)
##
## ⭐⭐⭐ CE QU'ON JUGE ICI N'EST PAS UNE COULEUR, MAIS UN CALCUL : les cases que l'écran montrerait doivent être
## exactement celles que la RÈGLE rend, moins ce qui déborde de la carte. C'est la seule façon de tenir la promesse
## d'un aperçu — un aperçu qui se trompe est pire que pas d'aperçu du tout, puisque le joueur vise de bonne foi.
func test_la_forme_de_la_zone_se_montre_sous_le_survol() -> void:
	_debut("La forme d'une zone se montre sur la case survolée, avant qu'on la pose")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var mienne: Vector2i = ecran.plateau.origine_de(heros)
	var voisine := _une_case_vide_autour_de(ecran, mienne)
	_verifier(voisine != mienne, "L'essai a une case voisine où viser")

	# ⚠️ Le pouvoir est FABRIQUÉ PAR L'ESSAI (voir _un_pouvoir_de_zone) : sa forme ni sa taille ne sont pêchées dans
	# le catalogue de l'auteur, qui les modifiera — et un essai ne doit pas rougir pour un réglage.
	var pouvoir: FicheCapacite = _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1)
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": pouvoir,
		"objet": null,
		"utilisable": true,
	})
	_egal(
		(ecran._la_forme_visee() as Array).size(), 0,
		"Sans survol, l'écran ne montre AUCUNE forme"
	)

	# ⭐⭐ LA SOURIS PASSE AU-DESSUS D'UNE CASE : un vrai mouvement de souris, au même endroit et dans le même repère
	# que ceux qui arrivent en jeu.
	# ⚠️⚠️ IL PASSE PAR `_input` DEPUIS LE 19 DÉC. 2026, ET C'EST LA VRAIE ROUTE : le suivi du survol y a déménagé
	# (voir `_suivre_la_souris`), parce que le panneau du bas avale les mouvements qui le traversent — ce
	# guichet-ci ne les reçoit jamais. C'est cette dispersion qui avait fait naître le défaut du survol (19 déc.).
	ecran._input(_un_mouvement_a(ecran, voisine))

	_egal(ecran.case_survolee, voisine, "La souris qui passe au-dessus d'une case est retenue")

	# ⭐ ET LA FORME MONTÉE EST CELLE DE LA RÈGLE, au détail près : on la redemande au plateau, puis on compare les
	# deux listes case par case. Un chiffre recopié ne prouverait rien — la forme d'une burst dépend de sa taille et
	# des bords de la carte.
	var attendues: Array[Vector2i] = []
	for cellule in ReglesTactiques.cases_d_une_forme(
		pouvoir.forme_de_zone, pouvoir.taille_de_zone, voisine, mienne
	):
		if ecran.plateau.est_dans_la_carte(cellule):
			attendues.append(cellule)
	var montrees: Array = ecran._la_forme_visee()
	_egal(montrees.size(), attendues.size(), "La forme montrée a exactement les cases de la règle")
	var toutes_dedans := true
	for attendue in attendues:
		if not montrees.has(attendue):
			toutes_dedans = false
	_verifier(toutes_dedans, "…les mêmes, une par une")
	_verifier(montrees.has(voisine), "La case visée elle-même est dans la zone montrée")

	# ⭐⭐⭐ LA LARGEUR PASSE JUSQU'À L'APERÇU : le même pouvoir avec `largeur_de_zone` montre un VRAI RECTANGLE,
	# plus large que le carré par défaut — et toujours exactement les cases de la règle.
	pouvoir.largeur_de_zone = 5
	var attendues_larges: Array[Vector2i] = []
	for cellule in ReglesTactiques.cases_d_une_forme(
		pouvoir.forme_de_zone, pouvoir.taille_de_zone, voisine, mienne,
		Vector2i.ZERO, ecran.plateau, ecran._largeur_de_zone(pouvoir)
	):
		if ecran.plateau.est_dans_la_carte(cellule):
			attendues_larges.append(cellule)
	var montrees_larges: Array = ecran._la_forme_visee()
	_egal(montrees_larges.size(), attendues_larges.size(),
		"Avec une largeur, l'aperçu montre exactement les cases de la règle élargie")
	var larges_dedans := true
	for attendue in attendues_larges:
		if not montrees_larges.has(attendue):
			larges_dedans = false
	_verifier(larges_dedans, "…les mêmes, une par une")
	_verifier(montrees_larges.size() > montrees.size(),
		"…et la zone montrée est plus large que le carré sans largeur")

	ecran.queue_free()
	_fin("La forme d'une zone se montre sur la case survolée, avant qu'on la pose")


## ==============================================================================
## LES DEUX DÉFAUTS SIGNALÉS PAR L'AUTEUR SUR LE BOUTON D'ATTAQUE (15 déc. 2026)
##
## ⭐⭐ ILS VONT ENSEMBLE PARCE QUE C'EST LE MÊME BOUTON, mais ils sont jugés séparément : le bouton qui ne
## s'éteint pas, et le pouvoir choisi qui survit à l'attaque. Deux mécanismes, deux témoins.
func test_le_bouton_d_attaque_s_eteint_et_chasse_le_pouvoir() -> void:
	_debut("Le bouton d'attaque s'éteint quand l'action est prise, et efface le pouvoir choisi")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	_verifier(not ecran.bouton_attaquer.disabled, "Au début du tour, le bouton d'attaque est allumé")

	# ⭐⭐ DÉFAUT 2 : une capacité choisie, PUIS « Attaquer ». Le pouvoir doit être oublié — sans quoi le clic qui
	# suit ferait autre chose que ce que le bouton vient d'annoncer, et c'est exactement le reproche de l'auteur.
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1),
		"objet": null,
		"utilisable": true,
	})
	_verifier(not (ecran.pouvoir_choisi as Dictionary).is_empty(), "Le pouvoir est bien choisi")
	# ⚠️⚠️ ET ON POSE UNE LISTE PÉRIMÉE, EXPRÈS : c'est ce qu'un pouvoir à cible unique laisse derrière lui — la
	# créature qu'il visait. Si _on_attaquer levait le drapeau sans refaire la liste, ce vestige resterait à l'écran
	# et le bouton annoncerait qu'on peut frapper en désignant la mauvaise cible.
	# ⚠️⚠️⚠️ SANS CE VESTIGE, LA VÉRIFICATION NE POUVAIT PAS ÉCHOUER : sur un déploiement où nul ennemi n'est à
	# portée, la liste refaite est vide elle aussi, et « 0 == 0 » restait vert alors que la ligne avait été
	# supprimée du code (constaté, mutation à l'appui). Une assertion qui ne peut pas rougir ne prouve rien.
	var vestige: FicheEntite = ecran.groupes[0].get_premier_vivant()
	_verifier(vestige != null, "L'essai a un ennemi pour poser un vestige de ciblage")
	ecran.cibles_possibles = [vestige] as Array[FicheEntite]
	ecran._on_attaquer()
	_verifier((ecran.pouvoir_choisi as Dictionary).is_empty(), "…et « Attaquer » le chasse")
	_verifier(ecran.attaque_armee, "…car c'est l'attaque qui est armée, elle")
	# ⚠️⚠️ ET LA LISTE DES CIBLES EST REFAITE, PAS SEULEMENT LE DRAPEAU : le pouvoir de zone qu'on vient de chasser
	# ne désignait AUCUNE créature (c'est ce que l'essai de la zone affirme déjà). Si _on_attaquer levait le drapeau
	# sans refaire la liste, le bouton annoncerait qu'on peut frapper alors que RIEN ne serait en rouge — et cette
	# ligne-là a été effacée deux fois de suite par accident pendant que j'écrivais ce correctif, sans qu'aucun
	# essai ne s'en aperçoive. C'est ce qui a fait ajouter cette vérification.
	# ⭐ On compare à ce que la règle rend, jamais à un nombre : le déploiement du jour décide de qui est à portée.
	var a_portee: Array = ecran._cibles_a_portee(heros)
	_egal(
		(ecran.cibles_possibles as Array).size(), a_portee.size(),
		"…et les créatures à portée sont refaites, pas seulement le drapeau levé"
	)

	# ⭐⭐ DÉFAUT 1 : une fois l'action prise, le bouton s'éteint — comme la défense et la cachette, qui passent
	# pourtant par le même _depenser_l_action depuis toujours.
	ecran._depenser_l_action()
	_verifier(ecran.bouton_attaquer.disabled, "Une fois l'action prise, le bouton d'attaque est ÉTEINT")

	ecran.queue_free()
	_fin("Le bouton d'attaque s'éteint quand l'action est prise, et efface le pouvoir choisi")


## ==============================================================================
## CE QUE LE PLATEAU PEUT PRENDRE : UN CHAMP À LUI (15 déc. 2026, décision de l'auteur)
##
## ⭐⭐⭐ LA BOULE DE FEU EST LE CAS D'ÉCOLE : le classeur la lance sur un GROUPE de monstres, le plateau la pose
## sur des cases — et dans le cercle, il y a qui s'y trouve. Les deux questions se ressemblent et ne sont pas la
## même, et l'auteur ne veut pas qu'elles se marchent dessus : le plateau lit donc `cible_plateau`, jamais `cible`.
func test_le_plateau_a_ses_propres_cibles() -> void:
	_debut("Le plateau prend ses cibles sur son propre champ, et son défaut est l'ennemi")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var allie: FicheEntite = ecran.equipe[1]
	var ennemi: FicheEntite = ecran.groupes[0].get_premier_vivant()
	_verifier(allie != null and ennemi != null, "L'essai a un allié et un ennemi pour juger les deux camps")

	# ⚠️ Le pouvoir est FABRIQUÉ PAR L'ESSAI et personne n'écrit ses champs : c'est donc le DÉFAUT qu'on juge, celui
	# que l'auteur a demandé (« défaut sur ennemi »).
	var cap: FicheCapacite = _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1)
	_egal(
		cap.cible_plateau, GameConstants.Target.ENEMY,
		"Par défaut, une capacité du plateau ne peut prendre que des ENNEMIS"
	)
	_verifier(ecran._le_pouvoir_peut_viser(cap, heros, ennemi), "…elle prend donc l'ennemi")
	_verifier(
		not ecran._le_pouvoir_peut_viser(cap, heros, allie),
		"…et elle ne prend PAS son propre camp"
	)

	# ⭐ ET LE CHAMP EST ÉCOUTÉ : on le change, et le verdict change avec lui — sans quoi il ne servirait à rien.
	cap.cible_plateau = GameConstants.Target.ALLY
	_verifier(ecran._le_pouvoir_peut_viser(cap, heros, allie), "Un soin qui dit ALLY prend son allié")
	_verifier(
		not ecran._le_pouvoir_peut_viser(cap, heros, ennemi),
		"…et il ne prend plus l'ennemi"
	)
	cap.cible_plateau = GameConstants.Target.ALL
	_verifier(
		ecran._le_pouvoir_peut_viser(cap, heros, allie)
			and ecran._le_pouvoir_peut_viser(cap, heros, ennemi),
		"Un sort qui dit ALL prend tout le monde, des deux camps"
	)

	ecran.queue_free()
	_fin("Le plateau prend ses cibles sur son propre champ, et son défaut est l'ennemi")


## ==============================================================================
## LE CLIC DROIT ANNULE LA SÉLECTION, ET LA TOUCHE R FAIT PIVOTER LE MUR (16 déc. 2026, demande de l'auteur)
##
## ⭐⭐⭐ LE CLIC DROIT NE FAIT PLUS PIVOTER LE MUR : il ANNULE la dernière sélection (cliquer un pouvoir et se
## raviser, ou désarmer un coup). La rotation du mur a donc déménagé sur la touche R. Cet essai couvre les DEUX
## faces, par la même porte que le joueur — la souris ET le clavier —, et surtout L'APERÇU QUI SUIT la touche :
## parce que c'est l'aperçu que le joueur regarde, et qu'un compteur qui avance sans que la forme tourne ne
## servirait à rien.
func test_le_clic_droit_annule_la_selection_et_R_fait_pivoter_le_mur() -> void:
	_debut("Le clic droit annule la sélection, et la touche R fait pivoter le mur")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var mienne: Vector2i = ecran.plateau.origine_de(heros)
	var vise := _une_case_vide_autour_de(ecran, mienne)
	_verifier(vise != mienne, "L'essai a une case voisine où viser")

	# ⭐⭐⭐ LE GESTE DU CLIC DROIT, fabriqué par l'essai et poussé par la même porte que la souris du joueur.
	var droit := InputEventMouseButton.new()
	droit.button_index = MOUSE_BUTTON_RIGHT
	droit.pressed = true
	# ⭐⭐⭐ ET LE GESTE DE LA TOUCHE R, par la même porte que le clavier du joueur.
	var touche_r := InputEventKey.new()
	touche_r.keycode = KEY_R
	touche_r.pressed = true

	# ---- FACE 1 : UN POUVOIR CHOISI, PUIS UN CLIC DROIT — LE CLIC DROIT ANNULE -------------------------------
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1),
		"objet": null,
		"utilisable": true,
	})
	_verifier(not (ecran.pouvoir_choisi as Dictionary).is_empty(), "Un pouvoir est bien choisi avant le clic droit")
	ecran._unhandled_input(droit)
	_verifier((ecran.pouvoir_choisi as Dictionary).is_empty(), "Le clic droit annule le pouvoir choisi")
	_verifier(not ecran.attaque_armee, "…et rien n'est armé après lui : on revient à « rien de choisi »")

	# ---- FACE 2 : UN COUP ARMÉ, PUIS UN CLIC DROIT — LE CLIC DROIT LE DÉSARME --------------------------------
	# ⚠️ On ARME « Attaquer » : le drapeau est alors LEVÉ, et c'est la seule façon de prouver que l'annulation
	# l'éteint vraiment, plutôt que de constater qu'il était déjà éteint. Le pouvoir et l'attaque ne peuvent pas
	# être armés ensemble (voir _on_attaquer), donc les deux faces se suivent au lieu de se confondre.
	ecran._on_attaquer()
	_verifier(ecran.attaque_armee, "Un coup est bien armé avant le clic droit")
	ecran._unhandled_input(droit)
	_verifier(not ecran.attaque_armee, "Le clic droit désarme le coup")
	# ⭐ ET LES CIBLES REVIENNENT À CELLES DE L'ARME : l'annulation remet l'état « rien de choisi », comme le fait
	# déjà _on_attaquer ou _depenser_l_action.
	_egal(
		ecran.cibles_possibles, ecran._cibles_a_portee(heros),
		"…et les cibles proposées redeviennent celles de l'arme"
	)

	# ---- FACE 3 : UNE CAPACITÉ DE MUR, PUIS UN CLIC DROIT — LE CLIC DROIT ANNULE QUAND MÊME -----------------
	# ⭐⭐ C'EST LA FIN DU CONFLIT (16 déc. 2026) : autrefois le clic droit faisait pivoter le mur, donc il ne
	# pouvait pas servir à annuler ce même pouvoir. Désormais il annule TOUJOURS — c'est la touche R qui pivote.
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_zone(GameConstants.FormeDeZone.WALL, 3),
		"objet": null,
		"utilisable": true,
	})
	ecran.case_survolee = vise
	# ⚠️ ON FAIT D'ABORD PIVOTER LE MUR, pour que l'annulation ait vraiment une rotation à effacer : sans cela,
	# vérifier qu'elle remet la rotation à zéro ne prouverait rien, puisque zéro elle l'était déjà.
	ecran._unhandled_input(touche_r)
	_egal(ecran.rotation_du_mur, 1, "La touche R fait pivoter le mur d'un huitième, même juste avant une annulation")
	_verifier(not (ecran.pouvoir_choisi as Dictionary).is_empty(), "Le mur est bien choisi avant le clic droit")
	ecran._unhandled_input(droit)
	_verifier((ecran.pouvoir_choisi as Dictionary).is_empty(), "Sur un MUR aussi, le clic droit annule le pouvoir")
	_egal(ecran.rotation_du_mur, 0, "…et il remet la rotation du mur à zéro")

	# ---- FACE 4 : UNE CAPACITÉ DE MUR, PUIS LA TOUCHE R — LE MUR PIVOTE --------------------------------------
	# ⭐⭐⭐ LA ROTATION A DÉMÉNAGÉ SUR LE CLAVIER : on renvoie un VRAI événement de touche, par la même porte que le
	# clavier du joueur.
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_zone(GameConstants.FormeDeZone.WALL, 3),
		"objet": null,
		"utilisable": true,
	})
	ecran.case_survolee = vise
	_egal(ecran.rotation_du_mur, 0, "Au départ, le mur suit le clic : aucune direction imposée")

	ecran._unhandled_input(touche_r)

	_egal(ecran.rotation_du_mur, 1, "La touche R fait avancer le tour d'un huitième")
	var impose := ReglesTactiques.PAS_DES_HUIT_DIRECTIONS[1]
	var apercu: Array = ecran._la_forme_visee()
	# ⭐⭐⭐ L'APERÇU SE COMPARE À LA RÈGLE, PAS À UNE CASE DEVINÉE (16 déc. 2026, révélé par la standardisation de la
	# diagonale). Cette assertion cherchait la case `vise + impose` : c'était vrai tant qu'un mur de 3 posé en coin
	# faisait 3 cases. Depuis, un mur de 3 en diagonale en fait DEUX — trois pas en coin coûtent 4 points — donc il
	# part de la case visée VERS LE LANCEUR, et la case cherchée n'existe plus. On demande donc à la RÈGLE ce qu'elle
	# rend pour cette direction, et l'aperçu doit dire exactement la même chose, rogné à la carte comme il l'est
	# toujours. C'est le même principe que l'essai qui compare la nappe jaune au rouge : jamais une couleur, jamais
	# une case devinée — la règle, et elle seule.
	var attendues: Array[Vector2i] = []
	for cellule in ReglesTactiques.cases_d_une_forme(
		GameConstants.FormeDeZone.WALL, 3, vise, mienne, impose
	):
		if ecran.plateau.est_dans_la_carte(cellule):
			attendues.append(cellule)
	attendues.sort()
	var vues: Array[Vector2i] = []
	for cellule in apercu:
		vues.append(cellule)
	vues.sort()
	_egal(vues, attendues, "L'aperçu du mur est EXACTEMENT ce que la règle rend pour la direction imposée")
	# ⚠️⚠️ L'AUTRE CÔTÉ PEUT TOMBER HORS DE LA CARTE, et l'aperçu le rogne alors — comme il rogne toute forme qui
	# déborde. L'assertion n'est donc faite que s'il est sur la carte, MAIS l'essai vérifie d'abord qu'au moins un
	# côté y est : sans cette précondition, la vérification pourrait ne jamais s'exécuter et ne rien prouver.
	_verifier(
		ecran.plateau.est_dans_la_carte(vise + impose)
			or ecran.plateau.est_dans_la_carte(vise - impose),
		"L'essai a au moins un côté du mur SUR la carte, sans quoi il ne prouverait rien"
	)
	if ecran.plateau.est_dans_la_carte(vise - impose):
		_verifier(
			apercu.has(vise - impose),
			"…des deux côtés de la case visée, qui reste son milieu"
		)
	_verifier(apercu.has(vise), "La case visée reste le MILIEU du mur, donc elle est dedans")

	# ⭐ ET AU HUITIÈME APPUI IL REVIENT À LA DIRECTION DU CLIC : sans ce retour, on ne pourrait plus jamais lui
	# rendre son orientation d'origine, et la touche R deviendrait un piège à sens unique.
	for i in range(7):
		ecran._unhandled_input(touche_r)
	_egal(ecran.rotation_du_mur, 0, "Au huitième appui de R, le mur reprend la direction du clic")

	# ---- FACE 5 : UN CLIC DROIT SANS SÉLECTION ACTIVE NE CHANGE RIEN -----------------------------------------
	# ⚠️⚠️ RIEN À ANNULER, RIEN À DIRE : un clic droit là où il n'y a ni pouvoir choisi ni coup armé doit rester
	# MUET — un message ferait croire au joueur qu'il vient d'effacer quelque chose. On part donc d'un état « rien
	# de choisi », et l'on pose un TÉMOIN sur le conseil pour voir qu'il n'a PAS bougé.
	ecran.pouvoir_choisi = {}
	ecran.attaque_armee = false
	ecran.rotation_du_mur = 0
	ecran.cibles_possibles = ecran._cibles_a_portee(heros)
	ecran.label_aide.text = "Témoin de l'essai : ce texte ne doit pas bouger."
	var aide_avant: String = ecran.label_aide.text
	ecran._unhandled_input(droit)
	_egal(ecran.label_aide.text, aide_avant, "Sans sélection active, un clic droit ne dit RIEN")
	_egal(ecran.rotation_du_mur, 0, "…et il ne fait pas pivoter de mur non plus")

	ecran.queue_free()
	_fin("Le clic droit annule la sélection, et la touche R fait pivoter le mur")


## ==============================================================================
## LA DISTANCE DU PLATEAU : UNE DIAGONALE VAUT 1,5 (15 déc. 2026, demande de l'auteur)
##
## ⭐⭐⭐ CE N'EST PAS UN DÉTAIL DE CONFORT : cette distance sert aux PORTÉES des armes et des pouvoirs, au ciblage
## rouge, au rapprochement de l'IA et à la distance entre deux corps. La changer, c'est changer tout ce qui se
## mesure en cases — d'où l'intérêt de la juger sur ses propres mots, et pas sur une impression.
func test_une_diagonale_vaut_un_et_demi() -> void:
	_debut("Une diagonale vaut une case et demie, arrondie vers le bas")

	var plateau := PlateauTactique.new(24, 14)
	var origine := Vector2i(10, 10)

	# ⭐ LES QUATRE VALEURS QU'IL A DONNÉES LUI-MÊME, de la première diagonale à la quatrième.
	_egal(plateau.distance(origine, origine + Vector2i(1, 1)), 1, "La 1re diagonale vaut 1")
	_egal(plateau.distance(origine, origine + Vector2i(2, 2)), 3, "La 2e porte le total à 3")
	_egal(plateau.distance(origine, origine + Vector2i(3, 3)), 4, "La 3e au total à 4")
	_egal(plateau.distance(origine, origine + Vector2i(4, 4)), 6, "La 4e au total à 6")

	# ⭐ ET LE MÉLANGE COMPTE AUTANT : c'est là qu'une formule fausse se voit. Sous l'ancien Manhattan, (3,1) valait
	# 4 pas ; sous cette règle il en vaut 3, parce que la diagonale ne coûte pas deux pas.
	_egal(plateau.distance(origine, origine + Vector2i(3, 0)), 3, "Trois cases tout droit valent 3")
	_egal(plateau.distance(origine, origine + Vector2i(3, 1)), 3, "…et les mêmes trois plus une en coin, 3 aussi")

	_fin("Une diagonale vaut une case et demie, arrondie vers le bas")


## ==============================================================================
## LE PRIX D'UN CHEMIN QUI CONTIENT DES DIAGONALES (15 déc. 2026, demande de l'auteur)
##
## ⭐⭐⭐ ON FABRIQUE LE CHEMIN À LA MAIN, et c'est nécessaire : la marche du jeu ne connaît encore que QUATRE
## directions (voir PlateauTactique.DIRECTIONS), donc aucun chemin réel ne contient de diagonale aujourd'hui. Ce
## prix n'en est pas moins écrit, et c'est ici qu'on le juge — sur les trois valeurs que sa règle implique : la
## première diagonale vaut 1, la deuxième porte le total à 3, et un pas droit intercalé compte 1.
func test_le_prix_d_un_chemin_avec_diagonales() -> void:
	_debut("Un chemin avec des diagonales paie 1 puis 2 par diagonale")

	var plateau := PlateauTactique.new(12, 12)
	var depart := Vector2i(2, 2)

	var une_diagonale: Array[Vector2i] = [depart, depart + Vector2i(1, 1)]
	_egal(plateau.cout_du_chemin(une_diagonale), 1, "La première diagonale vaut 1 point")

	var deux_diagonales: Array[Vector2i] = [
		depart, depart + Vector2i(1, 1), depart + Vector2i(2, 2)
	]
	_egal(plateau.cout_du_chemin(deux_diagonales), 3, "La deuxième porte le total à 3")

	# ⚠️ LE MÉLANGE EST LE CAS QUI COMPTE : c'est lui qui distingue « 1,5 par diagonale, arrondi à la fin » d'un
	# simple point par diagonale. Une diagonale puis un pas droit valent 2, jamais 3.
	var melange: Array[Vector2i] = [depart, depart + Vector2i(1, 1), depart + Vector2i(2, 1)]
	_egal(plateau.cout_du_chemin(melange), 2, "Une diagonale puis un pas droit valent 2")

	_fin("Un chemin avec des diagonales paie 1 puis 2 par diagonale")


## ==============================================================================
## LE CRAN DES ÉTIQUETTES, JUGÉ SUR LA FORMULE ELLE-MÊME (15 déc. 2026)
##
## ⚠️⚠️⚠️ POURQUOI CET ESSAI EXISTE EN PLUS DE L'AUTRE : celui du dessus PREND la paire que le déploiement lui
## donne, et ne la plante pas. Il a bien attrapé le défaut du 15 déc., mais quand on remet deux niveaux de cran, il
## repasse VERT — il ne le garantit donc pas. Ici on ne dépend d'AUCUNE troupe : on interroge la formule pour les
## trois premières colonnes d'une même ligne, et c'est exactement le cas qu'aucune partie n'avait montré.
func test_le_cran_separe_les_trois_premieres_colonnes() -> void:
	_debut("Le cran des étiquettes sépare trois colonnes voisines, même ligne")

	var ecran: Variant = _une_partie()
	var hauteurs: Array[float] = []
	for colonne in range(3):
		hauteurs.append(
			ecran._place_de_l_etiquette_sur(Vector2i(colonne + 4, 5), Vector2i.ONE).y
		)

	# ⚠️ 25 px EST LA HAUTEUR RÉELLE D'UNE ÉTIQUETTE, mesurée à l'écran (elle est demandée à 22, mais la police et
	# son contour la font grandir). Deux noms séparés de moins que ça se chevauchent, quel que soit leur écart.
	for i in range(3):
		for j in range(i + 1, 3):
			_verifier(
				absi(hauteurs[i] - hauteurs[j]) >= 25.0,
				"Deux des trois premières colonnes partagent la même hauteur : leurs noms se chevauchent"
			)

	ecran.queue_free()
	_fin("Le cran des étiquettes sépare trois colonnes voisines, même ligne")


## ⭐⭐⭐ UN GROS CORPS NE COLLE PAS SON NOM À CELUI D'UN PETIT (15 déc. 2026) : le défaut que cet essai plante
## avait besoin d'un 2×2 pour apparaître — un corps de cette taille est centré un DEMI-pas plus loin que son
## origine, donc son étiquette se décale de 32 px vers la droite, et deux origines séparées de trois colonnes
## (192 px) ramenaient les deux noms à 160 px l'un de l'autre, MOINS que la largeur d'une étiquette (180).
## ⚠️⚠️ ET ILS ÉTAIENT À LA MÊME HAUTEUR, parce que le cran se déduisait alors de l'origine et non de l'étiquette :
## deux noms superposés de 20 px. C'est ce qui faisait rougir l'essai voisin par INTERMITTENCE — il fallait qu'un
## gros corps se trouve là où le déploiement le place, et l'essai passait ou rougissait sur un code identique. Ici la
## position est PLANTÉE : le rouge est reproductible, donc la suite ne dépend plus de la chance.
func test_un_grand_corps_ne_colle_pas_son_nom_a_celui_d_un_voisin() -> void:
	_debut("Le nom d'un corps de 2×2 ne se colle pas à celui d'un petit, trois colonnes plus loin")

	var ecran: Variant = _une_partie()
	var gabarit: Control = ecran.etiquettes[ecran._tous_les_combattants()[0]]

	# ⚠️ La taille de l'étiquette est LUE sur une étiquette réelle, jamais recopiée : le jour où l'auteur change
	# LARGEUR_ETIQUETTE, cet essai suit tout seul (et c'est elle qui décide s'il y a recouvrement).
	# ⚠️⚠️ LE SENS COMPTE, ET JE M'Y SUIS TROMPÉ UNE FOIS : un 2×2 se décale vers la DROITE (+32 px). Si le gros
	# corps est à DROITE de la paire, l'écart GRANDIT (192 + 32 = 224 px, aucun recouvrement) ; c'est le gros corps à
	# GAUCHE qui rapproche les deux noms, à 192 − 32 = 160 px — sous les 180 px d'une étiquette, donc l'un sur
	# l'autre. C'est ce cas-là que l'essai plante, et c'est le seul des deux qui prouve quelque chose.
	var nom_du_gros: Vector2 = ecran._place_de_l_etiquette_sur(Vector2i(0, 5), Vector2i(2, 2))
	var nom_du_petit: Vector2 = ecran._place_de_l_etiquette_sur(Vector2i(3, 5), Vector2i.ONE)

	_verifier(
		not Rect2(nom_du_petit, gabarit.size).intersects(Rect2(nom_du_gros, gabarit.size)),
		"Un 2×2, trois colonnes plus loin, pose son nom ailleurs (x : %d et %d — écart %d pour une étiquette de %d ; y : %d et %d)"
		% [int(nom_du_petit.x), int(nom_du_gros.x), int(absf(nom_du_petit.x - nom_du_gros.x)),
			int(gabarit.size.x), int(nom_du_petit.y), int(nom_du_gros.y)]
	)
	ecran.queue_free()
	_fin("Le nom d'un corps de 2×2 ne se colle pas à celui d'un petit, trois colonnes plus loin")


## ⭐⭐⭐ UNE ZONE SE POSE À PORTÉE DU LANCEUR, ET PAS PLUS LOIN : on vise la case voisine d'un ennemi ÉLOIGNÉ,
## avec un pouvoir qui ne porte qu'à une case. Le refus doit être EXPLIQUÉ, la créature intacte, et le tour
## intact — un pouvoir refusé qui coûterait quelque chose serait le pire des deux mondes.
func test_une_zone_hors_de_portee_ne_coute_rien() -> void:
	_debut("Une zone qu'on ne peut pas poser assez loin ne coûte rien, et le dit")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var loin: FicheEntite = ecran.groupes[1].get_premier_vivant()
	var pv_avant := loin.pv_actuels
	var a_cote := _une_case_vide_autour_de(ecran, ecran.plateau.origine_de(loin))
	# ⚠️ SANS CETTE VÉRIFICATION, LE TEST NE PROUVERAIT RIEN : si la case était à portée, il n'y aurait pas de
	# refus du tout, et l'échec du sort aurait une autre cause.
	_verifier(
		ecran.plateau.distance(ecran.plateau.origine_de(heros), a_cote) > 1,
		"La case visée est bien HORS de la portée d'un pouvoir qui ne porte qu'à une case"
	)

	var cap := _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1)
	cap.range_squares = 1
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE, "capacite": cap, "objet": null, "utilisable": true,
	})
	ecran.label_journal.text = ""
	_clic(ecran, a_cote)

	_verifier(not str(ecran.label_journal.text).is_empty(), "Le refus est EXPLIQUÉ, pas muet")
	_egal(loin.pv_actuels, pv_avant, "…et la créature juste à côté de la zone n'a rien subi")
	_egal(ecran.action_prise, false, "Rien n'est dépensé : le joueur garde son tour")

	ecran.queue_free()
	_fin("Une zone qu'on ne peut pas poser assez loin ne coûte rien, et le dit")


## ⭐⚠️⚠️ ET UNE ZONE QUI NE PREND PERSONNE N'EST PAS LANCÉE : le joueur garde son tour ET son coût. C'est la
## différence entre « le sort part dans le vide » et « le sort n'est pas lancé » — la seconde seule est juste.
func test_une_zone_vide_ne_coute_rien() -> void:
	_debut("Une zone qui ne prend personne ne coûte rien, et le dit")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# ⚠️⚠️⚠️ CETTE PRÉCONDITION ÉTAIT INSTABLE (15 déc. 2026), ET LE HASARD DU DÉPLOIEMENT L'A DIT : elle supposait
	# que la case (0,0) est vide — vrai la plupart du temps, faux quand une créature y tombe. Deux passages du MÊME
	# code l'ont vue verte puis rouge, ce qui est la signature exacte d'un essai qui dépend de la chance.
	# On CHERCHE donc une case réellement vide, et dont les huit voisines le sont aussi : sans cela la zone ne
	# serait pas « vide », et l'essai ne prouverait plus ce qu'il annonce.
	var case_vide := Vector2i(-1, -1)
	for y in range(1, ecran.plateau.hauteur - 1):
		for x in range(1, ecran.plateau.largeur - 1):
			var libre := true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if ecran.plateau.unite_sur(Vector2i(x + dx, y + dy)) != null:
						libre = false
			if libre:
				case_vide = Vector2i(x, y)
				break
		if case_vide != Vector2i(-1, -1):
			break
	_verifier(
		case_vide != Vector2i(-1, -1),
		"L'essai a trouvé une case vide, et ses huit voisines avec"
	)

	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": _un_pouvoir_de_zone(GameConstants.FormeDeZone.BURST, 1),
		"objet": null,
		"utilisable": true,
	})
	ecran.label_journal.text = ""
	_clic(ecran, case_vide)

	_verifier(not str(ecran.label_journal.text).is_empty(), "Le refus est EXPLIQUÉ, pas muet")
	_egal(ecran.action_prise, false, "Rien n'est dépensé : le joueur garde son tour")

	ecran.queue_free()
	_fin("Une zone qui ne prend personne ne coûte rien, et le dit")


## ==============================================================================
## DEUX ÉTIQUETTES NE SE RECOUVRENT PAS
## ==============================================================================

## ⭐ LE DÉFAUT QUE L'ŒIL A VU ET QU'AUCUN ESSAI NE REGARDAIT (14 déc. 2026) : l'auteur a lu
## « HÉROS D HÉROS C » sur le plateau. Ce n'était pas un placement raté mais une ARITHMÉTIQUE : une
## étiquette fait LARGEUR_ETIQUETTE (180 px), une case GameConstants.PIXELS_PAR_CASE (64), et chacune
## se pose CENTRÉE sur son pion — deux voisines se chevauchaient donc de 116 px, quoi qu'on fasse
## horizontalement. Le remède est un CRAN vertical, une colonne sur deux (CRAN_DES_ETIQUETTES_VOISINES).
##
## L'essai regarde TOUTES les paires, pas seulement les voisines : deux étiquettes qui se recouvrent
## sont un défaut partout, et une paire verticale (un cran identique, mais une case d'écart) doit
## passer toute seule.
func test_deux_etiquettes_ne_se_recouvrent_pas() -> void:
	_debut("Deux créatures proches peuvent lire leur nom en même temps")

	var ecran: Variant = _une_partie()
	var combattants: Array[FicheEntite] = ecran._tous_les_combattants()
	_verifier(combattants.size() > 1, "Il y a au moins deux créatures à comparer")

	# ⚠️⚠️ CE QUE CET ESSAI A DÛ APPRENDRE SUR LUI-MÊME (14 déc. 2026) : sa première version comparait les
	# étiquettes de la partie montée, et elle passait MÊME LE CRAN RETIRÉ — parce que la partie d'essai pose
	# les deux camps à distance et qu'aucune de ses paires n'est voisine. Un essai qui ne peut pas échouer ne
	# prouve rien. Celui-ci demande donc à l'écran OÙ IL POSERAIT deux étiquettes sur deux colonnes VOISINES
	# de la même ligne, ce qui est exactement la situation du défaut.
	# ⚠️ La taille de l'étiquette est LUE sur une étiquette réelle, jamais recopiée : le jour où l'auteur
	# change LARGEUR_ETIQUETTE, cet essai suit tout seul.
	var gabarit: Control = ecran.etiquettes[combattants[0]]
	var corps := Vector2i(1, 1)

	for colonne in [Vector2i(3, 2), Vector2i(-3, 2), Vector2i(0, 0)]:
		var ici: Vector2 = ecran._place_de_l_etiquette_sur(colonne, corps)
		var voisine: Vector2 = ecran._place_de_l_etiquette_sur(colonne + Vector2i(1, 0), corps)
		_verifier(
			not Rect2(ici, gabarit.size).intersects(Rect2(voisine, gabarit.size)),
			"En %s, deux colonnes voisines posent leur nom à des hauteurs différentes (y : %d et %d — une étiquette de %d px pour une case de %d)"
			% [str(colonne), int(ici.y), int(voisine.y), int(gabarit.size.x), int(GameConstants.PIXELS_PAR_CASE)]
		)

	# ⭐ Et un tour d'horizon réel, en prime : sur la partie montée, aucune paire ne doit se recouvrir non plus.
	var comparees := 0
	for i in range(combattants.size()):
		for j in range(i + 1, combattants.size()):
			var une: Control = ecran.etiquettes[combattants[i]]
			var autre: Control = ecran.etiquettes[combattants[j]]
			comparees += 1
			_verifier(
				not une.get_rect().intersects(autre.get_rect()),
				"« %s » et « %s » ne se recouvrent pas (haut : %d contre %d, écart horizontal : %d)" % [
					combattants[i].nom, combattants[j].nom,
					int(une.position.y), int(autre.position.y), int(absf(une.position.x - autre.position.x))
				]
			)
	_egal(comparees, (combattants.size() * (combattants.size() - 1)) / 2, "Toutes les paires ont été comparées")
	# ⚠️⚠️ SANS CE _fin, TOUT CE QUI PRÉCÈDE NE COMPTE PAS : le harnais ne juge les _verifier et les _egal
	# qu'ici. Mon premier essai s'arrêtait avant, et il passait même avec une assertion volontairement fausse.
	_fin("Deux créatures proches peuvent lire leur nom en même temps")


## ==============================================================================
## LA VUE QUI DÉFILE
## ==============================================================================

## ⭐⭐ Le plateau déborde de l'écran (24 x 14 cases font 1536 x 896 px pour une zone d'environ 1868 x 581) : on
## le fait glisser. Ce qui rend ce défilement presque gratuit, c'est que RIEN ne dépend de la place du plateau
## sauf la carte elle-même — la correspondance clic -> case est déjà relative à la carte, et les images comme
## les étiquettes sont ses enfants. Cet essai éprouve donc les deux moitiés : la carte bouge, et les clics
## suivent, tandis que le défilement reste borné.
func test_la_vue_se_deplace_et_les_clics_suivent() -> void:
	_debut("Faire défiler la vue déplace le plateau, et les clics suivent")

	var ecran: Variant = _une_partie()
	var cote := GameConstants.PIXELS_PAR_CASE

	# ⚠️⚠️ ON DONNE À L'ÉCRAN UN PLATEAU QUI DÉBORDE VRAIMENT : la fenêtre d'un essai est si grande que le
	# plateau du jeu (24 x 14 cases = 1536 x 896 px) y tient tout entier — il n'y aurait donc RIEN à faire
	# défiler et l'essai ne prouverait rien du défilement. Le plateau est donc monté ici (voir PlateauTactique),
	# à la seule taille qui compte pour cet essai.
	# ⚠️⚠️ ET IL DOIT DÉBORDER DE PLUS D'UNE CASE (16 déc. 2026) : depuis que le panneau est passé À DROITE et que
	# la barre d'initiative a remplacé la bande du bas, la zone verticale est bien plus haute — 30 rangs ne
	# débordaient plus que de la hauteur de la barre, et le pas d'une case (64 px) demandé plus bas aurait été
	# RAMENÉ à ce débordement par le bornage. 40 x 40 cases débordent donc franchement, des deux côtés.
	var grand := PlateauTactique.new(40, 40)
	ecran.plateau = grand

	var pas := 64.0
	# ⚠️⚠️ LA ZONE UTILE A CHANGÉ DE FORME (16 déc. 2026) : la barre d'initiative est passée tout en haut, et le
	# panneau s'est resserré sur la droite. Le défilement maximal se calcule donc dans la MÊME zone que
	# `_placer_la_carte` — toute la largeur à gauche du panneau, toute la hauteur sous la barre. ⭐ L'essai ne
	# recopie ni un chiffre ni la formule : il lit les deux constantes de disposition de l'écran.
	var zone: Vector2 = ecran.get_viewport_rect().size - Vector2(ecran.LARGEUR_PANNEAU, ecran.HAUTEUR_BARRE_INITIATIVE)
	var debordement := Vector2(
		maxf(0.0, grand.largeur * cote - zone.x),
		maxf(0.0, grand.hauteur * cote - zone.y)
	)
	_verifier(debordement.y > 0.0, "Le plateau de l'essai déborde de l'écran (%s)" % str(debordement))

	ecran.defilement = Vector2.ZERO
	ecran._placer_la_carte()
	var centre: Vector2 = ecran.carte.position

	ecran.defilement = Vector2(0, pas)
	ecran._placer_la_carte()
	_egal(ecran.carte.position, centre - Vector2(0, pas), "Le plateau s'est déplacé de ce qu'on a demandé")

	# ⭐⭐ ET LES CLICS SUIVENT, ce qui est toute la raison pour laquelle ce défilement ne coûte rien : c'est
	# l'écran qui soustrait la place de la carte avant de demander la case (voir _unhandled_input). Un clic posé
	# au MÊME endroit de l'écran vise donc une case déplacée d'exactement un cran de défilement — vers le BAS du
	# plateau quand la vue remonte, puisque c'est le rang suivant que l'on découvre.
	var clic_fixe := Vector2(400, 300)
	var case_avant: Vector2i = ecran.plateau.case_de_pixels(clic_fixe - centre)
	var case_apres: Vector2i = ecran.plateau.case_de_pixels(clic_fixe - ecran.carte.position)
	_egal(
		case_apres, case_avant + Vector2i(0, 1),
		"Le même clic vise la case d'une ligne plus bas après un cran de défilement"
	)

	# ⚠️ LE BORNAGE DANS LES DEUX SENS : on ne tire pas le plateau vers le vide, on ne le pousse pas non plus
	# au-delà de ce qui dépasse. Un défilement fou doit ressortir borné.
	ecran.defilement = Vector2(-99999, -99999)
	ecran._placer_la_carte()
	_egal(ecran.defilement, Vector2.ZERO, "Le défilement ne part jamais dans le négatif")
	ecran.defilement = Vector2(99999, 99999)
	ecran._placer_la_carte()
	_egal(ecran.defilement, debordement, "…ni ne dépasse ce que le plateau a de trop")

	ecran.queue_free()
	_fin("Faire défiler la vue déplace le plateau, et les clics suivent")


## ==============================================================================
## L'ORDRE SURLIGNÉ
## ==============================================================================

## La couleur qui précède un nom dans une liste en BBCode : ce qu'il y a entre « [color=# » et la balise fermante
## qui le précède. Vide quand le nom n'est pas coloré.
## ⚠️ ON COMPARE DES COULEURS, JAMAIS LES PHRASES : deux phrases qui nomment des créatures différentes diffèrent
## de toute façon, par leur nom — c'est la leçon de l'essai des couleurs du journal, et elle vaut ici.
func _la_couleur_de(texte: String, nom: String) -> String:
	var la_ou := texte.find("]" + nom)
	if la_ou < 0:
		return ""
	var debut := texte.rfind("[color=#", la_ou)
	if debut < 0:
		return ""
	return texte.substr(debut + 7, la_ou - debut - 7)


## ⭐⭐ Demande de l'auteur (14 déc. 2026) : dans la liste d'ordre, le combattant qui JOUE doit ressortir en rouge
## et les MORTS en gris sombre. C'est de la présentation pure — aucune règle n'est touchée — et l'essai regarde le
## texte PRODUIT plutôt que la façon dont Godot le range ensuite : on éprouve le mécanisme, pas le rendu.
func test_l_ordre_surligne_l_actif_et_gris_les_morts() -> void:
	_debut("La liste d'ordre surligne le combattant actif et grise les morts")

	var ecran: Variant = _une_partie()
	var actif: FicheEntite = ecran.equipe[0]

	var autre: FicheEntite = null
	for combattant in ecran.ordre:
		if combattant == null or combattant == actif or not combattant.est_vivant():
			continue
		# ⚠️⚠️ UN NOM QUI CONTIENT L'AUTRE RENDRAIT L'ESSAI FAUX, ET INSTABLE : la recherche de « ] » suivi du nom
		# trouverait le MAUVAIS personnage si l'un s'appelle « Griffu » et l'autre « Griffu B » — et comme le
		# déploiement change d'une partie à l'autre, l'essai passerait un jour sur deux. C'est du hasard déguisé,
		# et un essai doit être déterministe : on écarte ces cas-là.
		if actif.nom.contains(combattant.nom) or combattant.nom.contains(actif.nom):
			continue
		autre = combattant
		break

	# Un mort monté sur place, à la manière de la fin d'un combat : on ne tue personne de la partie de l'auteur.
	var mort: FicheEntite = null
	for groupe in ecran.groupes:
		for monstre in groupe.membres:
			if mort == null:
				mort = monstre
	if mort != null:
		mort.subir_degats(mort.pv_actuels + mort.pv_max)

	_au_tour_de(ecran, actif)
	var liste: String = ecran._l_ordre_en_rich()

	_verifier(liste.contains(actif.nom), "L'actif est dans la liste")
	_verifier(liste.contains("]" + actif.nom), "…et il est SURLIGNÉ")
	_verifier(mort == null or liste.contains(mort.nom), "Les morts restent dans la liste")
	_verifier(mort == null or liste.contains("]" + mort.nom), "…et ils sont grisés, eux aussi")
	# ⚠️⚠️ ET LE COMPTAGE REMPLACE DEUX ASSERTIONS QUI ÉTAIENT FRAGILES (14 déc. 2026) : elles cherchaient « ] »
	# suivi du nom d'un AUTRE combattant, ce qui dépendait de QUI tombe où dans la liste — donc du déploiement du
	# jour — et elles ont rougi sur une partie où le nom d'un voisin se trouvait placé devant. Le compte, lui, est
	# déterministe et dit la même chose en mieux : seuls l'ACTIF et LES MORTS portent une couleur, tous les autres
	# sont laissés nus. Deux passages colorés, et pas un de plus.
	_egal(
		liste.count("[color=#"),
		1 + (1 if mort != null else 0),
		"Seuls l'actif et les morts portent une couleur"
	)
	# ⚠️ ET LES DEUX NE PORTENT PAS LA MÊME COULEUR : sans quoi « surligner » ne voudrait rien dire.
	_verifier(
		mort == null or _la_couleur_de(liste, actif.nom) != _la_couleur_de(liste, mort.nom),
		"…d'une couleur différente de celle de l'actif"
	)

	# ⚠️ Et l'étiquette qui l'affiche est bien celle qui comprend le BBCode : un Label aurait montré les balises
	# en clair, ce que l'auteur n'a pas demandé.
	_verifier(ecran.label_ordre is RichTextLabel, "La liste est affichée en texte riche")
	_verifier(ecran.label_ordre.bbcode_enabled, "…et le BBCode y est actif")

	ecran.queue_free()
	_fin("La liste d'ordre surligne le combattant actif et grise les morts")


## ==============================================================================
## LES CASES À PORTÉE
## ==============================================================================

## ⭐⭐ Demande de l'auteur (14 déc. 2026) : afficher les CASES À PORTÉE en jaune/orangé clair, quand un coup est
## armé ou qu'un pouvoir est choisi. L'essai n'éprouve pas des pixels mais la LISTE des cases — et il l'éprouve
## par des RELATIONS : c'est plateau.distance_des_corps qui décide qui est à portée (la règle dont se sert déjà
## _cibles_a_portee pour allumer le rouge), donc le test compare la nappe au rouge au lieu de recopier une
## distance quelconque. Si les deux disaient des choses différentes, l'aide visuelle mentirait.
func test_les_cases_a_portee_disent_la_meme_chose_que_le_rouge() -> void:
	_debut("Les cases à portée entourent l'unité active, et disent la même chose que le rouge")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var voisine := _case_libre_voisine(ecran, heros)
	_verifier(voisine != Vector2i(-1, -1), "Il y a une case libre à côté du héros")
	if voisine == Vector2i(-1, -1):
		ecran.queue_free()
		_fin("Les cases à portée entourent l'unité active, et disent la même chose que le rouge")
		return
	ecran._deplacer(monstre, voisine)
	ecran._on_mouvement_termine()
	_au_tour_de(ecran, heros)

	var nappe: Array[Vector2i] = ecran._cases_a_portee()
	_verifier(not nappe.is_empty(), "La nappe des cases à portée n'est pas vide")

	# ⚠️ LA CASE DU HÉROS N'Y EST PAS : on ne se vise pas soi-même, et c'est ce que « écart >= 1 » veut dire.
	_verifier(
		not nappe.has(ecran.plateau.origine_de(heros)),
		"…et elle ne contient pas la case de l'unité elle-même"
	)
	# ⭐⭐ ET TOUT CE QUI EST FRAPPABLE EST DANS LA NAPPE : le rouge et le jaune disent la même chose. C'est
	# l'assertion qui compte — elle tient les deux aides ensemble, et aucune des deux ne peut dériver seule.
	_verifier(
		not ecran.cibles_possibles.is_empty(),
		"Un ennemi est bien à portée (sinon le reste ne prouve rien)"
	)
	for cible in ecran.cibles_possibles:
		for cellule in ecran.plateau.cellules_de(cible):
			_verifier(
				nappe.has(cellule),
				"La case de %s est dans la nappe jaune" % cible.nom
			)

	ecran.queue_free()
	_fin("Les cases à portée entourent l'unité active, et disent la même chose que le rouge")


## ⭐⭐⭐ LES ICÔNES DES BOUTONS D'ACTION (demande de l'auteur, 16 déc. 2026 : « tu arriverais à ajouter des
## icônes aux menus en combat ? »). L'écran tactique bâtit ses boutons EN CODE (voir `_construire_le_panneau`) :
## l'essai monte donc une partie complète, comme les autres essais de ce fichier, puis lit les quatre boutons.
##
## ⭐⭐⭐ CE QU'ON ÉPROUVE EST LE MÉCANISME, PAS LE DESSIN : chaque bouton d'action porte une icône NON NULLE, et
## les quatre images sont QUATRE FICHIERS DIFFÉRENTS — la preuve que la table des actions ne s'est pas effondrée
## sur une seule image (un copier-coller fautif dans `IconesDesActionsDeCombat` donnerait quatre fois la même, et
## l'œil ne le verrait pas sur un plateau chargé ; un bouton cloué sur la mauvaise icône non plus).
func test_les_boutons_d_action_portent_leurs_icones() -> void:
	var nom := "Les quatre boutons d'action du plateau portent une icône, et quatre fichiers distincts"
	_debut(nom)

	var ecran: Variant = _une_partie()

	# ⚠️ LES QUATRE BOUTONS QUE L'AUTEUR A HABILLÉS, et EUX SEULS : « Fin du tour », le cinquième de la ligne,
	# n'a pas d'icône fournie — la table ne doit pas s'étendre toute seule au-delà des quatre images posées.
	# ⭐⭐⭐ ET LA CACHETTE A LAISSÉ SA PLACE À LA CATÉGORIE (18 déc. 2026, décision de l'auteur) : « Se cacher » n'est
	# plus un bouton de la colonne, c'est « Compétences & Aptitudes » qui porte l'image de la cachette, renommée. Ce
	# sont donc toujours quatre boutons et quatre fichiers distincts — le mécanisme éprouvé n'a pas changé.
	var boutons: Array[Button] = [
		ecran.bouton_attaquer,
		ecran.bouton_pouvoirs,
		ecran.bouton_defense,
		ecran.bouton_aptitudes,
	]
	var fichiers := {}
	for indice in range(boutons.size()):
		var bouton: Button = boutons[indice]
		_verifier(bouton != null, "Le bouton d'action n°%d existe" % indice)
		if bouton == null:
			continue
		_verifier(bouton.icon != null, "Le bouton « %s » porte une icône" % bouton.text)
		if bouton.icon != null:
			fichiers[bouton.icon.resource_path] = true
	_egal(
		fichiers.size(), 4,
		"Les quatre icônes sont quatre fichiers différents : %s" % [fichiers.keys()]
	)

	# ⭐⭐ ET L'INFOBULLE, CAR L'ICÔNE EST SEULE (demande de l'auteur : « juste les icônes pour les boutons ») :
	# un bouton sans texte DOIT porter son libellé en infobulle, sinon plus personne ne sait ce qu'il fait. C'est
	# le compagnon obligatoire de l'icône seule, et c'est ce que cet essai défend.
	for bouton in boutons:
		if bouton == null:
			continue
		_egal(bouton.text, "", "Le bouton d'action est en icône seule, sans texte")
		_verifier(
			not bouton.tooltip_text.is_empty(),
			"…et il porte son libellé en infobulle (obtenu : « %s »)" % bouton.tooltip_text
		)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ « OBJET » EST UN BOUTON À PART, ET LES DEUX LISTES SE PARTAGENT CELLES DE LA RÈGLE (demande de l'auteur,
## 16 déc. 2026 : « objet, equiper, fuir à ajouter côté tactique », puis « un bouton Objet à part »). Harmoniser
## les options des deux combats veut donc dire la même chose ici : les sorts d'un côté, les objets de l'autre,
## comme « Magie » et « Objet » dans le crawler.
##
## ⭐⭐⭐ CE QU'ON ÉPROUVE EST LE PARTAGE, PAS LE CONTENU — le contenu est la DONNÉE de l'auteur, qui change d'un
## jour à l'autre. ⚠️⚠️ ET L'ESSAI MONTE DONC SES PROPRES ENTRÉES, au lieu d'interroger le menu : la partie montée
## ici n'arme ni capacité ni objet, si bien qu'un essai qui se contenterait de lire le menu ne verrait que du VIDE
## et resterait vert même le filtre arraché — c'est exactement ce qui est arrivé le 16 déc. 2026, filtre retiré
## exprès. On éprouve donc le partage lui-même, sur des entrées fabriquées : ⭐ un essai monte ses objets.
func test_le_menu_se_partage_entre_pouvoirs_et_objets() -> void:
	var nom := "« Pouvoirs » et « Objet » se partagent les entrées de la règle sans se recouvrir"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var acteur: FicheEntite = ecran.unite_active
	_verifier(acteur != null, "Une unité active est en place")
	if acteur == null:
		ecran.queue_free()
		return

	# Les trois entrées que la règle propose à tout le monde : une action de base (sans pouvoir à lancer), une
	# capacité, et un objet qui porte lui aussi une capacité — c'est la forme exacte d'`actions_possibles`.
	var une_capacite := FicheCapacite.new()
	une_capacite.nom = "Éclat de l'essai"
	# ⭐⭐ ET UNE CAPACITÉ QUE NULLE OBJET NE SERT : c'est l'autre moitié de la règle (« un pouvoir porté par un
	# objet équipé remonte par deux chemins » — celui-ci n'en prend qu'un, il doit donc rester sous « Pouvoirs »).
	var une_capacite_libre := FicheCapacite.new()
	une_capacite_libre.nom = "Éclat libre de l'essai"
	var un_objet := FicheItem.new()
	un_objet.nom = "Parchemin de l'essai"
	var proposees: Array = [
		{ "type": ActionsDeCombat.ATTAQUE, "capacite": null, "objet": null, "utilisable": true },
		{ "type": ActionsDeCombat.CAPACITE, "capacite": une_capacite, "objet": null, "utilisable": true },
		{ "type": ActionsDeCombat.CAPACITE, "capacite": une_capacite_libre, "objet": null, "utilisable": true },
		{ "type": ActionsDeCombat.OBJET, "capacite": une_capacite, "objet": un_objet, "utilisable": true },
	]

	var capacites: Array = ecran._les_entrees_du_type(proposees, ActionsDeCombat.CAPACITE)
	var objets: Array = ecran._les_entrees_du_type(proposees, ActionsDeCombat.OBJET)

	# ⚠️⚠️ UN POUVOIR QU'UN OBJET SERT NE SE LISTE PAS AUSSI SOUS « POUVOIRS » (retour de l'auteur, 16 déc. 2026 :
	# « les objets utilisables apparaissent dans la liste des pouvoirs et des objets », son bâton WoodCane, qui
	# soigne par un pouvoir ET s'utilise comme objet). Il est proposé par le menu des objets, et c'est tout.
	_egal(capacites.size(), 1, "Le partage ne garde que la capacité qu'aucun objet ne sert")
	if capacites.size() == 1:
		_egal(str(capacites[0]["capacite"].nom), "Éclat libre de l'essai", "…et c'est bien la capacité LIBRE")
		_egal(str(capacites[0]["type"]), ActionsDeCombat.CAPACITE, "…et ce qu'il garde est bien une CAPACITÉ")
		_verifier(capacites[0]["objet"] == null, "…sans l'objet, qui a son propre bouton")
	if objets.size() == 1:
		_egal(str(objets[0]["type"]), ActionsDeCombat.OBJET, "…et ce qu'il garde est bien un OBJET")
		_egal(str(objets[0]["objet"].nom), "Parchemin de l'essai", "…celui de l'essai, pas un autre")
	_egal(
		ecran._les_entrees_du_type(proposees, ActionsDeCombat.ATTAQUE).size(), 0,
		"Une action de base n'est jamais listée : elle n'a aucun pouvoir à lancer"
	)
	_egal(
		ecran._les_entrees_du_type(proposees, "TYPE_QUE_PERSONNE_NE_PROPOSE").size(), 0,
		"Un type que la règle ne propose pas ne rend RIEN — c'est ce qui prouve que le filtre filtre"
	)

	# ⭐⭐ ET LE MENU RÉEL SE REMPLIT PAR CE PARTAGE, sans erreur — même vide, et sans se tromper de type.
	# ⚠️ `_remplir_le_menu_des_pouvoirs` rend `entrees_du_menu` LUI-MÊME et le vide à chaque appel : sans ce
	# `duplicate()`, le second appel effacerait la liste qu'on vient de lire.
	var du_menu: Array = ecran._remplir_le_menu_des_pouvoirs(ActionsDeCombat.CAPACITE).duplicate()
	var du_menu_objets: Array = ecran._remplir_le_menu_des_pouvoirs(ActionsDeCombat.OBJET).duplicate()
	for entree in du_menu:
		_egal(str(entree["type"]), ActionsDeCombat.CAPACITE, "Sous « Pouvoirs », seules des CAPACITÉS sont listées")
	for entree in du_menu_objets:
		_egal(str(entree["type"]), ActionsDeCombat.OBJET, "Sous « Objet », seuls des OBJETS sont listés")

	var attendu := 0
	for action in ActionsDeCombat.actions_possibles(acteur):
		if action["capacite"] != null:
			attendu += 1
	_egal(
		du_menu.size() + du_menu_objets.size(), attendu,
		"Les deux listes réunies font exactement ce que la règle propose (%d entrées)" % attendu
	)

	# Le bouton lui-même : il existe, et il n'est JAMAIS muet. ⚠️ Aujourd'hui l'auteur n'a pas encore posé son
	# icône : le bouton porte donc son mot. Le jour où elle arrive, il passera en icône seule avec son libellé en
	# infobulle — et cette vérification restera vraie, car c'est la RÈGLE du filet qu'elle défend, pas un état.
	_verifier(ecran.bouton_objet != null, "Le bouton « Objet » est monté dans le panneau")
	if ecran.bouton_objet != null:
		_verifier(
			ecran.bouton_objet.icon != null or not ecran.bouton_objet.text.is_empty(),
			"Le bouton « Objet » n'est jamais muet : une icône, ou à défaut son mot (ici : « %s »)"
			% ecran.bouton_objet.text
		)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LA DISPOSITION DEMANDÉE PAR L'AUTEUR (16 déc. 2026) : « resserrer le menu sur la droite avec le journal,
## le tout en vertical », et « pour la barre d'initiative placée tout en haut de l'écran ». Cet essai éprouve les
## trois choses d'un coup, et sur les PROPRIÉTÉS QUI LES PRODUISENT — jamais sur une taille mesurée, car aucune mise
## en page n'a encore eu lieu au moment où l'essai regarde (les Controls se remettent en page à l'image suivante).
##
## ⚠️⚠️ LA ZONE DU PLATEAU EST ÉPROUVÉE ELLE AUSSI, PAR LE TEST DE DÉFILEMENT : sans elle, le panneau pourrait
## recouvrir les dernières colonnes de la grille sans que rien ne le dise — le joueur ne verrait plus ses cases, et
## cet essai serait passé au vert.
func test_le_panneau_est_a_droite_et_le_journal_defile() -> void:
	var nom := "La barre d'initiative est en haut, le panneau est resserré à droite, et le journal défile"
	_debut(nom)

	var ecran: Variant = _une_partie()

	# La barre d'initiative : toute la largeur, collée en haut, et c'est bien la liste d'ordre qu'elle porte.
	_verifier(ecran.barre_initiative != null, "La barre d'initiative est montée")
	if ecran.barre_initiative != null:
		_egal(ecran.barre_initiative.anchor_left, 0.0, "…elle part du bord gauche")
		_egal(ecran.barre_initiative.anchor_right, 1.0, "…et va jusqu'au bord droit")
		_egal(ecran.barre_initiative.anchor_top, 0.0, "…collée tout en haut de l'écran")
		_verifier(
			ecran.barre_initiative.is_ancestor_of(ecran.label_ordre),
			"…et c'est bien elle qui porte la liste d'initiative"
		)

	# Le panneau : collé à droite, et resserré — sa largeur est un nombre de l'écran, pas toute la fenêtre.
	_verifier(ecran.panneau_du_tour != null, "Le panneau du tour est monté")
	if ecran.panneau_du_tour != null:
		_egal(ecran.panneau_du_tour.anchor_left, 1.0, "…le panneau est collé au bord droit")
		_egal(
			ecran.panneau_du_tour.offset_left, -ecran.LARGEUR_PANNEAU,
			"…et sa largeur vaut LARGEUR_PANNEAU (resserré)"
		)

	# Le journal : borné (il ne prend PAS la hauteur de son contenu) et défilant, avec descente automatique.
	_verifier(ecran.label_journal != null, "Le journal existe")
	if ecran.label_journal != null:
		_verifier(not ecran.label_journal.fit_content, "Le journal ne prend PAS la hauteur de son contenu")
		_verifier(ecran.label_journal.scroll_active, "…il est défilant")
		_verifier(ecran.label_journal.scroll_following, "…et il descend tout seul sur la dernière ligne")
		_egal(
			ecran.label_journal.custom_minimum_size.y, ecran.HAUTEUR_JOURNAL,
			"…sa hauteur est BORNÉE par HAUTEUR_JOURNAL"
		)

	# ⭐ ET LE JOURNAL GARDE UN HISTORIQUE : deux phrases S'AJOUTENT au lieu de se remplacer — c'est ce qui donne au
	# défilement sa raison d'être, et ce qu'un journal d'une seule ligne n'aurait pas.
	ecran.label_journal.text = ""
	ecran._dire("Première ligne de l'essai.")
	ecran._dire("Seconde ligne de l'essai.")
	_verifier(
		ecran.label_journal.text.contains("Première ligne")
			and ecran.label_journal.text.contains("Seconde ligne"),
		"Le journal AJOUTE les phrases au lieu de les remplacer (obtenu : « %s »)" % ecran.label_journal.text
	)

	ecran.queue_free()
	_fin(nom)


## LE PREMIER ADVERSAIRE POSÉ, cherché PAR LE CAMP et jamais par un nom ni par un index : c'est ce que la règle
## fait, et un essai qui prendrait « le deuxième » tomberait le jour où le déploiement change d'ordre.
## ⭐⭐⭐ SES ATTAQUES DE BASE, SUR LE PLATEAU AUSSI (16 déc. 2026, retour de l'auteur, ses mots : « Je t'invite à
## relire la façon dont l'IA joue en classique : en tactique on doit arriver à un résultat similaire mais avec une
## gestion des zones en plus dans la sélection des pouvoirs (la sélection des pouvoirs et les déplacements de l'IA
## sont les seules choses qui changent en mode tactique […] mais les modes de calculs/limitations etc n'ont aucune
## raison d'être différents ! »).
##
## ⚠️⚠️ LE DÉFAUT QU'ON FERME : cet écran frappait TOUJOURS par `_frapper` — l'attaque PAR DÉFAUT de la fiche
## (`resoudre_un_coup`) — sans jamais lire les ATTAQUES DE BASE de la créature. Un Lashiec qui déclare
## « Thunder halbert » comme attaque de base frappait donc ici d'une attaque nue que le couloir ne lui fait jamais
## jouer : « une attaque vraiment basique qu'il n'est même pas censé utiliser », ses mots.
##
## ⭐ LA PREUVE EST DANS LA DÉPENSE : l'attaque de l'essai coûte UN usage par rencontre, comme celle de Lashiec. Si le
## plateau la joue, elle est dépensée et `peut_lancer` devient faux ; s'il frappe de son attaque par défaut, elle
## reste intacte. ⚠️ C'est exactement la mesure du couloir (FicheEntite.peut_lancer), jamais une valeur recopiée.
func test_un_monstre_frappe_de_ses_attaques_de_base() -> void:
	var nom := "Un monstre frappe de ses attaques de base, comme dans le couloir"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	var cible: FicheEntite = ecran.equipe[0]

	# L'attaque de base de l'essai : elle attaque, elle est DÉCLARÉE comme attaque de base, et elle se dépense.
	var attaque := _un_pouvoir_de_degats(4)
	attaque.nom = "Attaque de base de l'essai"
	attaque.basic_attack = true
	attaque.cost = GameConstants.AbilityCost.ENCOUNTER
	attaque.usages_max = 1
	monstre.capacites_innées.append(attaque)
	_egal(monstre.get_attaques_de_base().size(), 1, "Sa fiche déclare bien une attaque de base")
	_verifier(monstre.peut_lancer(attaque), "…et elle est payable au départ")

	# ⚠️ ON LUI DONNE LA MAIN : `_lancer_sur` lance POUR l'unité active, c'est son contrat.
	ecran.unite_active = monstre
	# ⚠️ LA LIGNE DU JOURNAL ATTEND UN CLIC, comme dans le jeu : on joue le joueur, sinon l'essai attendrait pour
	# rien. ⚠️ La boucle s'arrête si l'écran est libéré, sinon elle réveillerait une scène morte.
	var cliquer := func() -> void:
		for _trame in range(300):
			if not is_instance_valid(ecran):
				return
			await get_tree().process_frame
			# ⚠️⚠️ ELLE SE VÉRIFIE AUSSI APRÈS L'ATTENTE (16 déc. 2026) : la trame rend la main au moteur, qui peut
			# libérer l'écran entre les deux — et l'essai lève alors « Invalid access to property ... on a base object
			# of type 'previously freed' ». ⚠️ Le défaut ne se voit QU'EN SUITE COMPLÈTE : face seule, la libération
			# tombe après la dernière trame. Il ne dit donc rien de ce que l'essai éprouve.
			if not is_instance_valid(ecran):
				return
			if ecran.en_attente_validation:
				ecran.validation_log_recue.emit()
	cliquer.call()
	await ecran._porter_ses_coups(monstre, cible)

	_verifier(
		not monstre.peut_lancer(attaque),
		"L'attaque de base a été JOUÉE : elle est dépensée, donc ce n'est pas l'attaque par défaut qui a servi"
	)
	var ecrit: String = ecran.label_journal.text
	_verifier(
		ecrit.contains(attaque.nom),
		"…et le journal la nomme : obtenu « %s »" % ecrit.replace("\n", " | ")
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UN POUVOIR, PUIS SES COUPS ? NON — UNE ACTION PAR TOUR (16 déc. 2026, vu par l'auteur : « il a encore
## effectué deux actions dans le même tour », le journal montrant « Legeon sur le groupe » suivi de « Thunder halbert
## sur Chaz »).
##
## ⚠️⚠️ LA CAUSE ÉTAIT UN GARDE QUI LISAIT `pouvoir_choisi` : l'écran le VIDE en dépensant l'action (voir
## `_depenser_l_action`), donc il est vide après un pouvoir LANCÉ comme après un pouvoir REFUSÉ. Le tour croyait donc
## n'avoir rien lancé, et retombait sur ses coups. La question « ai-je agi ? » se lit maintenant sur ce que
## `_lancer_sur` RÉPOND — c'est tout ce que ce correctif change.
##
## ⭐ LE TÉMOIN EST LA DÉPENSE, comme pour l'attaque de base : l'attaque de base de l'essai coûte un usage par
## rencontre. Si le tour ne fait qu'UNE action, elle reste intacte (le pouvoir part, elle non) ; s'il en fait deux,
## elle est consommée — et l'essai le dit.
func test_un_monstre_qui_lance_un_pouvoir_ne_frappe_pas_en_plus() -> void:
	var nom := "Un monstre qui lance un pouvoir ne frappe pas en plus"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	# ⚠️ LES HÉROS NE DOIVENT PAS MOURIR DU POUVOIR : une victoire terminerait le combat avant la seconde action, et
	# l'essai passerait sans rien prouver. On leur donne de quoi encaisser, quel que soit le système de règles.
	for heros in ecran.equipe:
		if heros != null:
			heros.pv_max = 9999
			heros.pv_actuels = 9999

	# ⚠️⚠️ ET IL DOIT ÊTRE AU CONTACT, exactement comme le Lashiec de l'auteur : c'est par là que passait la SECONDE
	# action (le tour retombait sur la mêlée si elle était à sa portée). Un monstre resté à distance ne frapperait
	# pas en plus, même avec le défaut — et l'essai passerait alors sans rien prouver.
	var cible: FicheEntite = ecran.equipe[0]
	for occupant in ecran.plateaux_occupants():
		if occupant != monstre and occupant != cible:
			ecran.plateau.retirer(occupant)
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_de_la_cible: int = ecran.plateau.camp_de(cible)
	for pose in [monstre, cible]:
		if ecran.plateau.est_posee(pose):
			ecran.plateau.retirer(pose)
	ecran.plateau.poser(monstre, Vector2i(5, 5), camp_du_monstre, Vector2i(1, 1))
	ecran.plateau.poser(cible, Vector2i(4, 5), camp_de_la_cible, Vector2i(1, 1))
	ecran.carte.queue_redraw()
	_verifier(
		ecran._cibles_a_portee(monstre).has(cible),
		"Le monstre est au contact de sa cible (sinon la seconde action ne pourrait pas se produire)"
	)

	# LE POUVOIR DU TOUR : hostile, payable, à grande portée — et il sortira (ai_bit au maximum).
	var pouvoir := _un_pouvoir_de_degats(12)
	pouvoir.nom = "Le pouvoir du tour de l'essai"
	pouvoir.poids_ia = 9
	monstre.capacites_innées.append(pouvoir)
	# L'ATTAQUE DE BASE TÉMOIN : déclarée comme telle, payable, à un seul usage — c'est elle qui dira si le tour a
	# joué une action ou deux.
	var attaque := _un_pouvoir_de_degats(1)
	attaque.nom = "Attaque de base témoin"
	attaque.basic_attack = true
	attaque.cost = GameConstants.AbilityCost.ENCOUNTER
	attaque.usages_max = 1
	monstre.capacites_innées.append(attaque)
	monstre.ai_bit = 100
	_verifier(monstre.peut_lancer(attaque), "L'attaque témoin est payable au départ")

	# ⭐ ON LUI DONNE LA MAIN SUR SON INDEX (l'initiative est un vrai jet, on ne parie donc pas sur un ordre), et on
	# joue le joueur pendant tout le tour : l'IA attend un clic pour chaque ligne qu'elle écrit.
	var index: int = ecran.ordre.find(monstre)
	_verifier(index >= 0, "Le monstre est bien dans l'ordre du tour")
	ecran.index_du_tour = index
	var cliquer := func() -> void:
		for _trame in range(900):
			if not is_instance_valid(ecran):
				return
			await get_tree().process_frame
			if not is_instance_valid(ecran):
				return
			if ecran.en_attente_validation:
				ecran.validation_log_recue.emit()
	cliquer.call()
	ecran._commencer_le_tour()
	for _trame in range(900):
		if not is_instance_valid(ecran) or ecran.combat_fini or ecran.unite_active != monstre:
			break
		await get_tree().process_frame

	var ecrit: String = ecran.label_journal.text
	_verifier(
		ecrit.contains(pouvoir.nom),
		"Le monstre a bien lancé son pouvoir (sinon l'essai ne prouve rien) : « %s »" % ecrit.replace("\n", " | ")
	)
	_verifier(
		monstre.peut_lancer(attaque),
		"…et il n'a PAS frappé en plus : l'attaque témoin est intacte, donc une seule action a été jouée"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ SUR LE PLATEAU, CE QUI CIBLE C'EST LA ZONE — PAS LE GROUPE DU CLASSIQUE (16 déc. 2026, correction de
## l'auteur : « sur le plateau thunder halbert normalement a une zone d'action, elle cible tout ceux qui sont dans la
## zone pas tout le groupe. C'est la différence entre le tactique et le classique on n'utilise pas le même système de
## ciblage »).
##
## ⚠️⚠️ ON ÉPROUVE DONC LA LIMITE, ET C'EST ELLE QUI COMPTE : deux héros DANS la zone sont pris, un troisième tenu à
## l'écart de la zone NE L'EST PAS. La règle du classeur (ce que j'avais posé un instant plus tôt, et qui était faux
## ici) les prendrait tous les trois — `ENEMY_GROUP` et `ALL_ENEMY` désignent des groupes de joueurs, pas des cases.
func test_une_attaque_de_base_de_zone_prend_ce_qui_est_dans_sa_zone() -> void:
	var nom := "Une attaque de base de zone prend ce qui est dans sa zone, et personne d'autre"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(
		monstre != null and ecran.equipe.size() >= 2,
		"L'essai a un monstre et deux héros (sinon il ne prouve rien)"
	)
	if monstre == null or ecran.equipe.size() < 2:
		ecran.queue_free()
		_fin(nom)
		return
	var un: FicheEntite = ecran.equipe[0]
	var autre: FicheEntite = ecran.equipe[1]

	# ⚠️ ON LES COLLE AU MONSTRE, ET ON ÉCARTE TOUT LE RESTE : c'est là que la règle se voit, et le compte des dégâts
	# ne doit parler que des héros regardés.
	var loin: FicheEntite = _un_heros("Gamma")
	ecran.equipe.append(loin)
	for occupant in ecran.plateaux_occupants():
		if occupant != monstre and occupant != un and occupant != autre and occupant != loin:
			ecran.plateau.retirer(occupant)
	# ⚠️ LES CAMPS SE LISENT AVANT DE RETIRER : `camp_de` ne répond plus une fois l'unité enlevée du plateau.
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_des_heros: int = ecran.plateau.camp_de(un)
	for pose in [monstre, un, autre, loin]:
		if ecran.plateau.est_posee(pose):
			ecran.plateau.retirer(pose)
	ecran.plateau.poser(monstre, Vector2i(1, ecran.plateau.hauteur / 2), camp_du_monstre, Vector2i(1, 1))
	# ⚠️⚠️ LES DEUX PREMIERS SE TOUCHENT, ET LE TROISIÈME EST À L'AUTRE BOUT : une zone qui prend les deux premiers
	# ne peut pas atteindre le dernier, et c'est exactement la limite qu'on mesure.
	# ⚠️ ET ILS SONT À TROIS CASES DU MONSTRE, PAS À CÔTÉ : une zone centrée sur eux ne doit pas contenir le LANCEUR
	# — sinon la règle de placement la refuse (« sans sacrifier les siens »), et l'essai ne mesurerait rien.
	var visee := Vector2i(4, ecran.plateau.hauteur / 2)
	ecran.plateau.poser(un, visee, camp_des_heros, Vector2i(1, 1))
	ecran.plateau.poser(autre, visee + Vector2i(0, 1), camp_des_heros, Vector2i(1, 1))
	ecran.plateau.poser(loin, Vector2i(ecran.plateau.largeur - 1, 0), camp_des_heros, Vector2i(1, 1))
	ecran.carte.queue_redraw()
	_verifier(
		ecran.plateau.est_posee(loin),
		"Le témoin écarté est bien posé sur le plateau (sinon son épargne ne prouverait rien)"
	)

	var attaque := _un_pouvoir_de_degats(4)
	attaque.nom = "Zone de l'essai"
	attaque.basic_attack = true
	# ⚠️ SANS JET DE TOUCHE (`no_attack`) : l'essai mesure QUI la zone prend, pas si le dé touche — comme les
	# capacités de zone du catalogue. Depuis que le jet de touche commande les effets de base (30 déc. 2026), un
	# raté sur ce dé laisserait les héros intacts et l'essai rougirait au hasard.
	attaque.no_attack = true
	# ⭐⭐⭐ LA ZONE, TELLE QUE LE PLATEAU LA LIT : la forme et la taille d'un côté, le filtre de l'autre
	# (`cible_plateau` — self, ally, enemy, all). L'énuméré `cible` du classeur n'entre pas dans ce choix (voir
	# `_le_pouvoir_peut_viser`).
	attaque.forme_de_zone = GameConstants.FormeDeZone.BURST
	attaque.taille_de_zone = 1
	attaque.cible_plateau = GameConstants.Target.ENEMY
	monstre.capacites_innées.append(attaque)
	_verifier(ecran._le_pouvoir_vise_une_zone(attaque), "L'essai a bien affaire à un pouvoir de zone")
	_verifier(
		ecran.plateau.distance(ecran.plateau.origine_de(monstre), visee)
			<= ecran._portee_de_visee_d_une_zone(attaque),
		"La grappe de héros est à portée de visée du monstre (sinon aucun placement ne serait trouvé)"
	)
	_verifier(
		ecran._placement_de_zone(monstre, attaque) != Vector2i(-1, -1),
		"La règle de placement trouve une case (sinon il n'y a rien à éprouver ici)"
	)

	ecran.unite_active = monstre
	var avant_un: int = un.pv_actuels
	var avant_autre: int = autre.pv_actuels
	var avant_loin: int = loin.pv_actuels
	var cliquer := func() -> void:
		for _trame in range(600):
			if not is_instance_valid(ecran):
				return
			await get_tree().process_frame
			if not is_instance_valid(ecran):
				return
			if ecran.en_attente_validation:
				ecran.validation_log_recue.emit()
	cliquer.call()
	await ecran._porter_ses_coups(monstre, un)

	_verifier(un.pv_actuels < avant_un, "Le héros au contact du monstre est pris (il est dans la zone)")
	_verifier(autre.pv_actuels < avant_autre, "…et l'autre, à un pas, l'est aussi : la zone les couvre tous les deux")
	_verifier(
		loin.pv_actuels == avant_loin,
		"…mais celui qui se tient HORS de la zone ne l'est pas : c'est la zone qui cible, pas le groupe entier"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ ET UNE ZONE DIRECTIONNELLE SE VISE AUSSI (16 déc. 2026, le cas de Thunder halbert : « Forme De Zone : Cone,
## Taille De Zone : 7, Cible Plateau : Enemy ») — c'était le vrai sujet de sa capture.
##
## ⚠️⚠️ CET ÉCRAN ÉCARTAIT LES FORMES DIRECTIONNELLES (« l'IA n'a pas encore de viseur », disait le code) : un cône
## n'était donc JAMAIS lancé par un monstre. ⭐ Le viseur, c'est la case visée qui le donne — pour un cône, une ligne
## ou un blast, elle ne dit pas « où » mais « vers où » (voir ReglesTactiques.cases_d_une_forme), et
## `_placement_de_zone` essaie donc toutes les orientations accessibles en gardant celle qui couvre le plus
## d'ennemis. C'est la MÊME boucle que pour une zone centrée, et une seule règle de rentabilité.
func test_la_portee_vient_aussi_des_attaques_de_base() -> void:
	var nom := "La portée d'une créature vient de son arme ET de ses attaques de base"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	# ⚠️⚠️ ON LUI RETIRE SON ARME, et c'est exactement le cas de Lashiec : sa fiche ne lui en donne aucune. C'était
	# tout le défaut — la porte ne lisait que l'arme ÉQUIPÉE, donc une créature sans arme était crue au corps à corps.
	monstre.equipement.erase(GameConstants.SlotType.MAIN_D)
	var portee_sans_attaque: int = ecran._portee_de(monstre)

	# ⭐ SON ATTAQUE DE BASE PORTE LOIN : un cône, comme le Thunder halbert de Lashiec.
	var cone := _un_pouvoir_de_degats(0)
	cone.nom = "Cône de l'essai"
	cone.basic_attack = true
	cone.forme_de_zone = GameConstants.FormeDeZone.CONE
	cone.taille_de_zone = 7
	cone.cible_plateau = GameConstants.Target.ENEMY
	monstre.capacites_innées.append(cone)
	_egal(monstre.get_attaques_de_base().size(), 1, "Sa fiche déclare bien une attaque de base")

	var portee_avec_attaque: int = ecran._portee_de(monstre)
	_egal(portee_avec_attaque, cone.taille_de_zone,
		"Une forme directionnelle porte à sa taille de zone (la règle de l'auteur, pour un cône)")
	_verifier(portee_avec_attaque > portee_sans_attaque,
		"…et la portée reconnue grandit avec elle (%d sans, %d avec)" % [
			portee_sans_attaque, portee_avec_attaque
		])

	# ⚠️⚠️ ET ELLE SE LIT SUR LA DISTANCE DES CORPS : une cible posée DANS cette portée est maintenant vue comme
	# atteignable — c'est ce qui fait frapper la créature de loin au lieu de la faire foncer au contact.
	var cible: FicheEntite = ecran.equipe[0]
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_de_la_cible: int = ecran.plateau.camp_de(cible)
	for occupant in ecran.plateaux_occupants():
		if occupant != monstre and occupant != cible:
			ecran.plateau.retirer(occupant)
	ecran.plateau.retirer(monstre)
	ecran.plateau.retirer(cible)
	var une_case := Vector2i(1, 1)
	ecran.plateau.poser(monstre, Vector2i(5, 5), camp_du_monstre, une_case)
	ecran.plateau.poser(
		cible, Vector2i(5, 5) + Vector2i(0, cone.taille_de_zone), camp_de_la_cible, une_case
	)
	var ecart: int = ecran.plateau.distance_des_corps(
		ecran.plateau.origine_de(monstre), une_case,
		ecran.plateau.origine_de(cible), une_case
	)
	_egal(ecart, cone.taille_de_zone, "La cible est à la portée exacte du cône")
	_verifier(ecran._cibles_a_portee(monstre).has(cible),
		"…et elle est jugée À PORTÉE (c'est ce qui le fait frapper au lieu de se coller à elle)")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ L'IA DU PLATEAU NE VISE PAS CE QUI NE RÉPOND PAS À SON POUVOIR (17 déc. 2026 — retour de l'auteur :
## « lashiec a tenté encore une fois un deathspell sur wren alors que celui-ci est immunisé (l'IA est censé tester
## les résistances pour choisir ses cibles) »).
##
## ⚠️⚠️ LE MAILLON MANQUANT N'ÉTAIT PAS LE CHOIX DU POUVOIR : `_cibles_a_portee_par_le_pouvoir` écartait DÉJÀ les
## insensibles, avec la règle du classeur (`ReglesCombat.la_cible_repond_au_pouvoir`). C'est l'ÉCRAN qui la défaisait
## au moment de TIRER, en visant « l'ennemi le plus proche » — donc l'insensible dès qu'il était un peu plus près.
## ⭐⭐ L'essai place donc l'insensible PLUS PRÈS, et le dit : c'est le piège, et c'est ce que l'ancien code visait.
func test_l_ia_du_plateau_ne_vise_pas_une_creature_insensible() -> void:
	var nom := "L'IA du plateau ne vise pas une créature insensible"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	var insensible: FicheEntite = ecran.equipe[0]
	var ordinaire: FicheEntite = ecran.equipe[1]

	# ⚠️⚠️ LES CAMPS SE LISENT AVANT DE RETIRER QUOI QUE CE SOIT (sinon les deux héros passent pour des alliés).
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_de_l_equipe: int = ecran.plateau.camp_de(insensible)
	var une_case := Vector2i(1, 1)

	# LE POUVOIR DE L'ESSAI : il blesse, il porte loin, et son ÉLÉMENT DE TOUCHE est celui que l'insensible encaisse
	# à 100 %. ⚠️ L'essai le DEMANDE à la règle du jeu en cours (`element_touche`) : il ne parie donc pas sur le
	# système de règles de la partie, et il n'a besoin d'aucune constante.
	var sort := _un_pouvoir_de_degats(6)
	sort.nom = "Le sort de l'essai"
	sort.cible_plateau = GameConstants.Target.ENEMY
	var element: GameConstants.TypeDegats = GameConstants.TypeDegats.MAGIQUE
	sort.effets[0].type_degats = element
	var params := ParametresD100.new()
	params.element_touche = element
	sort.parametres_d100 = params
	monstre.capacites_innées.append(sort)
	monstre.ai_bit = 100
	# ⚠️⚠️ UNE RÉSISTANCE QUI ÉCARTE SANS ANNULER LES DÉGÂTS : c'est ce qui rend l'essai DÉCISIF. À 100 %, la
	# cible encaisserait zéro et resterait à ses PV pleins même visée — l'essai serait vert sans rien prouver.
	# Le seuil se LIT (`RESISTANCE_QUI_ECARTE_UNE_CIBLE`), il ne se recopie pas : l'auteur le règle quand il veut.
	insensible.resistances = { element: GameConstants.RESISTANCE_QUI_ECARTE_UNE_CIBLE + 1 }

	for occupant in ecran.plateaux_occupants():
		ecran.plateau.retirer(occupant)
	ecran.plateau.poser(monstre, Vector2i(1, 5), camp_du_monstre, une_case)
	ecran.plateau.poser(insensible, Vector2i(3, 5), camp_de_l_equipe, une_case)
	ecran.plateau.poser(ordinaire, Vector2i(6, 5), camp_de_l_equipe, une_case)

	var ecart_insensible: int = ecran.plateau.distance_des_corps(
		Vector2i(1, 5), une_case, Vector2i(3, 5), une_case
	)
	var ecart_ordinaire: int = ecran.plateau.distance_des_corps(
		Vector2i(1, 5), une_case, Vector2i(6, 5), une_case
	)
	_verifier(
		ecart_insensible < ecart_ordinaire,
		"L'insensible est le PLUS PROCHE (%d cases contre %d) : c'est le piège" % [
			ecart_insensible, ecart_ordinaire
		]
	)
	_verifier(
		not ecran.regles.la_cible_repond_au_pouvoir(monstre, sort, insensible),
		"Le montage est bon : l'insensible ne répond pas au pouvoir"
	)
	_verifier(
		ecran.regles.la_cible_repond_au_pouvoir(monstre, sort, ordinaire),
		"…et l'autre y répond (sinon l'essai ne prouverait rien)"
	)
	# ⚠️ CE QUE L'ANCIEN ÉCRAN VISait : le plus proche, sans rien demander. C'est armé, et c'est le correctif qui
	# doit l'empêcher de tirer.
	_egal(
		ecran._cible_la_plus_proche(monstre), insensible,
		"…et « le plus proche » EST l'insensible : le piège est bien armé"
	)

	# LA CRÉATURE JOUE SON TOUR, avec le joueur qui relâche les clics du journal (voir l'essai des attaques de base).
	# ⚠️⚠️ ELLE EST IMMOBILE, ET CE N'EST PAS UN DÉTAIL : sans cela elle peut avancer et frapper au CONTACT le plus
	# proche — c'est-à-dire l'insensible — et l'essai ne parlerait plus du ciblage d'un POUVOIR.
	monstre.vitesse_cases = 0
	ecran.unite_active = monstre
	var cliquer := func() -> void:
		for _trame in range(400):
			if not is_instance_valid(ecran):
				return
			await get_tree().process_frame
			if not is_instance_valid(ecran):
				return
			if ecran.en_attente_validation:
				ecran.validation_log_recue.emit()

	# ⚠️⚠️ PLUSIEURS TOURS, PARCE QUE LE TIRAGE DU CLASSEUR NE DONNE PAS FORCÉMENT UN POUVOIR À CHAQUE TOUR (ses
	# seuils sont des probabilités, et la garde de puissance ne fait que les majorer) : mesuré — un seul tour rendait
	# l'essai instable. On joue donc jusqu'à voir le pouvoir PARTIR, et c'est cette mesure-là qu'on juge.
	var parti := false
	for _tour in range(20):
		cliquer.call()
		await ecran._jouer_le_monstre(monstre)
		if not is_instance_valid(ecran):
			break
		if ordinaire.pv_actuels < ordinaire.pv_max:
			parti = true
			break

	_verifier(parti, "Le pouvoir est bien parti au moins une fois (sinon l'essai ne prouve rien)")
	_verifier(
		insensible.pv_actuels == insensible.pv_max,
		"…et l'insensible, qui était le PLUS PROCHE, n'a jamais rien pris (%d/%d PV)" % [
			insensible.pv_actuels, insensible.pv_max
		]
	)
	_verifier(
		parti,
		"…tandis que le pouvoir est parti sur celui qui répond (%d/%d PV)" % [
			ordinaire.pv_actuels, ordinaire.pv_max
		]
	)

	ecran.queue_free()
	_fin(nom)

## ⭐⭐⭐ LE TOUR D'UN ADVERSAIRE NE DEMANDE QU'UN CLIC, À LA FIN (17 déc. 2026 — demande de l'auteur : « pour le tour
## d'un adversaire on doit cliquer après leur déplacement et après leur action -> possible de mettre un seul clic à
## la fin de son tour »).
##
## ⚠️⚠️ LA CONSTANTE SE LIT, ELLE NE SE RECOPIE PAS : allumée (le défaut), un adversaire attend UN clic — celui de
## la fin de son tour — et son déplacement ne laisse passer qu'un battement ; éteinte, il joue son tour seul et n'en
## attend AUCUN. L'essai éprouve donc la même règle dans les deux cas, et il reste vrai quel que soit le réglage.
func test_un_adversaire_ne_demande_qu_un_clic_par_tour() -> void:
	var nom := "Un adversaire ne demande qu'un clic par tour (ou aucun, si le clic est éteint)"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	var cible: FicheEntite = ecran.equipe[0]
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	# ⚠️ ON LUI FAIT FAIRE UN VRAI DÉPLACEMENT : c'est la question — avant, la marche demandait son propre clic. On
	# pose donc la bête LOIN de sa proie (hors de son allonge) et de quoi marcher jusqu'à elle.
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_de_l_equipe: int = ecran.plateau.camp_de(cible)
	for occupant in ecran.plateaux_occupants():
		ecran.plateau.retirer(occupant)
	var une_case := Vector2i(1, 1)
	ecran.plateau.poser(monstre, Vector2i(1, 5), camp_du_monstre, une_case)
	ecran.plateau.poser(cible, Vector2i(7, 5), camp_de_l_equipe, une_case)
	monstre.vitesse_cases = 6
	# ⚠️⚠️ ON GÈLE D'ABORD LE DÉROULÉ DE L'ÉCRAN (18 déc. 2026), PUIS ON FORCE SON TOUR. L'écran JOUE TOUT SEUL : il
	# est en attente de clic, et c'est l'essai lui-même qui libère cette attente en émettant `validation_log_recue`.
	# Sans gel, forcer un tour faisait tourner LE MÊME MONSTRE DEUX FOIS DANS LA MÊME MANCHE — mesuré à la trace
	# (`_jouer_le_monstre` ligne 2922, `unite=Griffu tour=2`, deux fois) — et le compte dépendait alors de
	# l'entrelacement : VERT seul, ROUGE dans la suite entière, sur un code identique. Un essai qui change de verdict
	# selon qui l'entoure ne prouve rien.
	# ⭐ `combat_fini` EST la porte du gel : chaque attente la consulte et rend la main, et `_tour_suivant` ne passe plus
	# la main. On laisse donc les attentes DÉJÀ ouvertes se vider, puis on rouvre le jeu : il ne reste QUE le tour qu'on
	# vient de forcer, et son compte devient une vérité.
	ecran.combat_fini = true
	for _trame in range(120):
		await get_tree().process_frame
		if ecran.en_attente_validation:
			ecran.validation_log_recue.emit()
	ecran.combat_fini = false

	var index: int = ecran.ordre.find(monstre)
	_verifier(index >= 0, "Le monstre est bien dans l'ordre du tour")
	ecran.index_du_tour = index
	ecran._commencer_le_tour()

	# ⚠️ ON COMPTE LES MONTÉES DE L'ATTENTE, PAS LES TRAMES : `en_attente_validation` reste vrai tant que le joueur
	# n'a pas cliqué — la compter à chaque trame donnerait des dizaines.
	var attentes := 0
	var attendait := false
	var son_tour_a_commence := false
	for _trame in range(900):
		await get_tree().process_frame
		if not is_instance_valid(ecran) or ecran.combat_fini:
			break
		if ecran.unite_active == monstre:
			if not son_tour_a_commence:
				son_tour_a_commence = true
				# ⚠️ L'attente ouverte pour la main PRÉCÉDENTE (celle d'un héros) n'appartient pas à ce tour-ci : on
				# repart d'une base propre, sinon son ouverture compterait comme un clic de ce monstre.
				attendait = ecran.en_attente_validation
		elif son_tour_a_commence:
			break
		if son_tour_a_commence and ecran.en_attente_validation and not attendait:
			attentes += 1
		attendait = ecran.en_attente_validation
		if ecran.en_attente_validation:
			ecran.validation_log_recue.emit()

	var attendu := 1 if GameConstants.CLIC_A_CHAQUE_ACTION else 0
	_egal(
		attentes, attendu,
		"Le tour du monstre a demandé %d clic(s) (le réglage `CLIC_A_CHAQUE_ACTION` vaut %s)" % [
			attentes, str(GameConstants.CLIC_A_CHAQUE_ACTION)
		]
	)
	_verifier(attentes <= 1, "…et jamais un clic après son déplacement ET un après son action")

	# ⭐⭐ LA RÈGLE ELLE-MÊME, MESURÉE SANS DÉROULÉ (18 déc. 2026). ⚠️ Le compte ci-dessus ne suffisait pas : le monstre
	# de ce scénario MARCHE mais n'arrive pas au contact, donc sa salve n'est jamais tirée et la ligne qui demande un
	# clic sur ses propres lignes n'était jamais atteinte — sabotée exprès, elle laissait l'essai VERT. ⭐ On pose donc
	# la question à la porte qui décide (`_attendre_le_repos`) : pour un adversaire, elle doit rendre la main TOUT DE
	# SUITE. ⚠️ ON NE L'ATTEND PAS exprès : s'il s'arrête, c'est exactement le défaut qu'on traque, et la trame
	# suivante le dira.
	ecran.en_attente_validation = false
	ecran.unite_active = monstre
	ecran._attendre_le_repos()
	await get_tree().process_frame
	await get_tree().process_frame
	_verifier(
		not ecran.en_attente_validation,
		"Les lignes d'un adversaire ne demandent aucun clic : `_attendre_le_repos` rend la main tout de suite"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LA POSTURE HYBRIDE SE PLACE POUR COUVRIR (règle de l'auteur, 17 déc. 2026 : « comme lashiec, elle ne
## cherche pas forcément à reculer mais cherche à se placer pour inclure le maximum d'adversaire dans ses attaques
## de zone »).
##
## ⚠️⚠️ DEUX CHOSES À ÉPROUVER, ET ELLES SONT SÉPARÉES : la RÈGLE DE PLACEMENT (`IaTactique.case_qui_couvre_le_plus`,
## qui ne connaît que la grille — on la nourrit donc d'une note de mon cru), et la NOTE QUE L'ÉCRAN LUI DONNE
## (`_couverture_depuis`, qui, elle, lit la forme du pouvoir et les ennemis du plateau).
func test_la_posture_hybride_se_place_pour_couvrir() -> void:
	var nom := "La posture hybride se place pour couvrir"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	# ⚠️ ON DONNE UN PLATEAU PROPRE : la créature seule, à une case connue, sans obstacle. Les cases atteignables
	# sont donc celles à moins de `points` cases, et la note peut les désigner une par une.
	# ⚠️⚠️ LES CAMPS SE LISENT AVANT DE RETIRER QUI QUE CE SOIT : un `camp_de` d'une créature non posée rend
	# CAMP_AUCUN, et les deux héros seraient alors dans le MÊME camp que le monstre — donc comptés comme des alliés,
	# et jamais couverts. (C'est exactement l'erreur que cet essai a attrapée du premier coup.)
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_de_l_equipe: int = ecran.plateau.camp_de(ecran.equipe[0])
	for occupant in ecran.plateaux_occupants():
		ecran.plateau.retirer(occupant)
	var ici := Vector2i(5, 5)
	var une_case := Vector2i(1, 1)
	ecran.plateau.poser(monstre, ici, camp_du_monstre, une_case)
	var points := 3

	# ⭐ A) LA RÈGLE DE PLACEMENT, NOURRIE D'UNE NOTE DE MON CRU. ⚠️ Les cases sont celles du plateau, en clair :
	# (5,6) est à UNE case (donc la moins chère), (3,5) à DEUX — et les deux couvrent autant. C'est ce qui doit
	# faire gagner la moins chère, alors que (3,5) est examinée AVANT elle (l'ordre est fixe : haut en bas, puis
	# gauche à droite) : sans la préférence du coût, c'est (3,5) qui l'emporterait.
	var notes := {
		Vector2i(5, 6): 3,
		Vector2i(3, 5): 3,
	}
	var note_a_mon_cru := func(cellule: Vector2i) -> int:
		return int(notes.get(cellule, 0))
	var choisie: Vector2i = IaTactique.case_qui_couvre_le_plus(ecran.plateau, monstre, points, note_a_mon_cru)
	_egal(choisie, Vector2i(5, 6), "à couverture égale, elle prend la case la MOINS chère, pas la première venue")

	# ⭐⭐ ELLE NE SE DÉPLACE QUE POUR FAIRE STRICTEMENT MIEUX. Sa propre case couvre 2 : aucune autre ne fait
	# mieux, donc elle RESTE — c'est le « elle ne cherche pas forcément à reculer » de l'auteur.
	var notes_sur_place := {ici: 2, Vector2i(5, 6): 2, Vector2i(4, 4): 2}
	var note_sur_place := func(cellule: Vector2i) -> int:
		return int(notes_sur_place.get(cellule, 0))
	_egal(
		IaTactique.case_qui_couvre_le_plus(ecran.plateau, monstre, points, note_sur_place), ici,
		"à couverture égale avec celle qu'elle tient déjà, elle ne bouge pas"
	)

	# ⭐⭐⭐ ET QUAND RIEN NE COUVRE RIEN, ELLE N'EST PAS PLACÉE DU TOUT : c'est `(-1, -1)`, et l'appelant garde son
	# placement ordinaire (un hybride qui ne couvre rien doit pouvoir avancer et frapper, pas rester planté).
	var note_vide := func(_cellule: Vector2i) -> int:
		return 0
	_egal(
		IaTactique.case_qui_couvre_le_plus(ecran.plateau, monstre, points, note_vide), Vector2i(-1, -1),
		"aucune couverture nulle part : ce n'est pas à cette règle de décider où se tenir"
	)

	# ⭐ B) LA NOTE DE L'ÉCRAN, SUR UNE VRAIE FORME ET DE VRAIS ENNEMIS. Les deux héros sont alignés sur la MÊME
	# LIGNE que la créature : une ligne de 7 qui part d'elle les traverse tous les deux dans l'axe, et un seul si
	# elle tire de biais. C'est toute la question de l'auteur — « inclure le maximum d'adversaire ».
	# ⚠️⚠️ UNE LIGNE, PAS UN CÔNE, ET C'EST MESURÉ : depuis une case en diagonale, un cône de 7 couvre QUAND MÊME
	# les deux héros (il s'élargit en s'éloignant — voir `ReglesTactiques.cases_d_une_forme`). L'essai veut une
	# forme dont la direction se voie, donc une ligne, qui est large d'une seule case.
	var cible_a: FicheEntite = ecran.equipe[0]
	var cible_b: FicheEntite = ecran.equipe[1]
	ecran.plateau.retirer(cible_a)
	ecran.plateau.retirer(cible_b)
	ecran.plateau.poser(cible_a, Vector2i(5, 5), camp_de_l_equipe, une_case)
	ecran.plateau.poser(cible_b, Vector2i(6, 5), camp_de_l_equipe, une_case)
	var ligne := _un_pouvoir_de_zone(GameConstants.FormeDeZone.LINE, 7)
	_verifier(ecran._le_pouvoir_vise_une_zone(ligne), "L'essai a bien une attaque de zone")

	# ⚠️ LA CRÉATURE SE REPOSE À L'OUEST DES DEUX HÉROS — elle ne peut pas se tenir sur la case qu'ils occupent.
	var dans_l_axe_case := Vector2i(2, 5)
	var de_biais_case := Vector2i(2, 2)
	ecran.plateau.retirer(monstre)
	ecran.plateau.poser(monstre, dans_l_axe_case, camp_du_monstre, une_case)
	var dans_l_axe: int = ecran._couverture_depuis(dans_l_axe_case, monstre, [ligne])
	var de_biais: int = ecran._couverture_depuis(de_biais_case, monstre, [ligne])
	_egal(dans_l_axe, 2, "dans l'axe, la ligne traverse les DEUX héros")
	_egal(de_biais, 1, "de biais, elle n'en traverse qu'un — c'est la CASE qui change tout")

	# ⭐⭐⭐ ET LA RÈGLE COMPLÈTE, AVEC CETTE NOTE-LÀ : posée de biais (elle n'y couvre qu'un héros), la créature
	# doit SORTIR de sa case pour aller là où sa ligne les traverse tous les deux. C'est la posture hybride, mesurée.
	ecran.plateau.retirer(monstre)
	ecran.plateau.poser(monstre, de_biais_case, camp_du_monstre, une_case)
	var ou: Vector2i = IaTactique.case_qui_couvre_le_plus(
		ecran.plateau, monstre, ReglesTactiques.points_de_mouvement(monstre),
		Callable(ecran, "_couverture_depuis").bind(monstre, [ligne])
	)
	_verifier(ou != Vector2i(-1, -1), "avec deux héros alignés, elle trouve une case qui les couvre")
	_egal(
		ecran._couverture_depuis(ou, monstre, [ligne]), dans_l_axe,
		"…et la case trouvée couvre autant que dans l'axe (%s, depuis %s)" % [str(ou), str(dans_l_axe_case)]
	)
	_verifier(ou != de_biais_case, "…ce n'est PAS celle qu'elle tenait : elle se déplace pour couvrir")

	ecran.queue_free()
	_fin(nom)


func test_une_attaque_de_base_en_cone_se_vise_et_prend_la_bonne_direction() -> void:
	var nom := "Une attaque de base en cône se vise, et ne prend que sa direction"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return
	var ouest_proche: FicheEntite = ecran.equipe[0]
	var ouest_loin: FicheEntite = ecran.equipe[1]
	# ⚠️ UN TROISIÈME TÉMOIN, DE L'AUTRE CÔTÉ : c'est lui qui prouve que le cône a une DIRECTION — s'il était pris,
	# le cône frapperait dans tous les sens.
	var est: FicheEntite = _un_heros("Gamma")
	ecran.equipe.append(est)

	for occupant in ecran.plateaux_occupants():
		if occupant != monstre and occupant != ouest_proche and occupant != ouest_loin:
			ecran.plateau.retirer(occupant)
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_des_heros: int = ecran.plateau.camp_de(ouest_proche)
	for pose in [monstre, ouest_proche, ouest_loin]:
		if ecran.plateau.est_posee(pose):
			ecran.plateau.retirer(pose)
	ecran.plateau.poser(monstre, Vector2i(5, 5), camp_du_monstre, Vector2i(1, 1))
	ecran.plateau.poser(ouest_proche, Vector2i(4, 5), camp_des_heros, Vector2i(1, 1))
	ecran.plateau.poser(ouest_loin, Vector2i(3, 5), camp_des_heros, Vector2i(1, 1))
	ecran.plateau.poser(est, Vector2i(6, 5), camp_des_heros, Vector2i(1, 1))
	ecran.carte.queue_redraw()

	var cone := _un_pouvoir_de_degats(0)
	cone.nom = "Cône de l'essai"
	cone.basic_attack = true
	# ⚠️ SANS JET DE TOUCHE (`no_attack`), comme l'essai voisin : c'est la DIRECTION du cône qu'on mesure, pas le
	# dé de touche (qui, raté, laisserait tout le monde intact depuis que le jet de touche commande les effets de
	# base — 30 déc. 2026).
	cone.no_attack = true
	cone.forme_de_zone = GameConstants.FormeDeZone.CONE
	cone.taille_de_zone = 3
	cone.cible_plateau = GameConstants.Target.ENEMY
	monstre.capacites_innées.append(cone)
	_verifier(ecran._le_pouvoir_vise_une_zone(cone), "L'essai a bien affaire à un pouvoir de zone")
	_verifier(
		ecran._le_pouvoir_part_d_ici(monstre, cone),
		"Le cône est jugé lançable d'ici : les formes directionnelles ne sont plus écartées"
	)
	var ancre: Vector2i = ecran._placement_de_zone(monstre, cone)
	_verifier(ancre != Vector2i(-1, -1), "…et la règle de placement lui trouve une orientation")

	ecran.unite_active = monstre
	var avant_proche: int = ouest_proche.pv_actuels
	var avant_loin: int = ouest_loin.pv_actuels
	var avant_est: int = est.pv_actuels
	var cliquer := func() -> void:
		for _trame in range(600):
			if not is_instance_valid(ecran):
				return
			await get_tree().process_frame
			if not is_instance_valid(ecran):
				return
			if ecran.en_attente_validation:
				ecran.validation_log_recue.emit()
	cliquer.call()
	await ecran._porter_ses_coups(monstre, ouest_proche)

	_verifier(ouest_proche.pv_actuels < avant_proche, "Le héros juste devant est pris")
	_verifier(ouest_loin.pv_actuels < avant_loin, "…celui qui est plus loin dans le même axe aussi : le cône s'ouvre")
	_verifier(
		est.pv_actuels == avant_est,
		"…et celui de l'AUTRE CÔTÉ ne l'est pas : le cône a une direction, il ne balaie pas tout autour"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LE PLATEAU JUGE COMME LE COULOIR : LE SOIN PASSE AVANT, MÊME CONTRE UN POUVOIR PLUS FORT (16 déc. 2026).
## Doctrine de l'auteur, ses mots : « la sélection des pouvoirs et les déplacements de l'IA sont les seules choses qui
## changent en mode tactique […] mais les modes de calculs/limitations etc n'ont aucune raison d'être différents ! »
##
## ⚠️⚠️ CE QU'ON ÉPROUVE ICI, ET IL Y A DEUX MORCEAUX : ① la PRIORITÉ — un monstre sous 45 % de ses PV se soigne AVANT
## de songer à frapper — et ② la CIBLE, `sur_allie` : il se soigne LUI. ⚠️ AVANT L'ALIGNEMENT, CET ÉCRAN PRENAIT LE
## PLUS FORT POIDS : avec un soin à 1 contre une attaque à 99, il choisissait l'attaque à tous les coups. Le voici donc
## avec ces deux poids-là, et c'est ce déséquilibre qui fait la preuve — si la priorité tombait, les soins tombent.
##
## ⚠️ ON COMPTE, ON NE DEMANDE PAS UN COUP UNIQUE : la priorité de soin passe par un jet à 90 %, et cette face doit
## rester verte sans graine (même idiôme que test_ai_bit.gd, qui mesure « sur 40 tours »).
func test_le_soin_passe_avant_un_pouvoir_plus_fort() -> void:
	var nom := "Le soin passe avant, même contre un pouvoir plus fort"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	var soin := FicheCapacite.new()
	soin.nom = "Second souffle de l'essai"
	soin.cost = GameConstants.AbilityCost.ATWILL
	soin.cible = GameConstants.Target.SELF
	soin.poids_ia = 1
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "2d6"
	soin.effets = ([effet] as Array[EffetCapacite])

	var attaque := _un_pouvoir_de_degats(1)
	attaque.poids_ia = 99

	monstre.ai_bit = 100
	monstre.capacites_innées.append(soin)
	monstre.capacites_innées.append(attaque)
	monstre.pv_actuels = maxi(1, int(float(monstre.get_pv_max_totale()) * 0.30))
	_verifier(
		monstre.est_vivant() and monstre.pv_actuels * 100 / monstre.get_pv_max_totale() <= 45,
		"Le monstre est bien sous 45 % de ses PV (sinon la priorité de soin ne s'applique pas)"
	)

	var soins := 0
	var sur_lui := 0
	var tours := 40
	for i in range(tours):
		var choix: Dictionary = ecran._choix_du_pouvoir(monstre)
		if choix.get("capacite") != soin:
			continue
		soins += 1
		if bool(choix.get("sur_allie", false)) and (choix.get("cibles", []) as Array).has(monstre):
			sur_lui += 1
	print("  sur %d décisions : %d soin(s), dont %d sur lui-même" % [tours, soins, sur_lui])
	_verifier(
		soins >= 25,
		"La priorité de soin s'applique : %d soins sur %d décisions (soin à poids 1 contre attaque à 99)"
			% [soins, tours]
	)
	_egal(
		sur_lui, soins,
		"…et il se soigne LUI : c'est ce que sur_allie dit au plateau, qui visait l'ennemi le plus proche avant l'alignement"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LE BUG DU JOURNAL (auteur, mode stratégique) : « Ils avaient tous des cibles à portée » mais les lignes
## disaient « garde [Death Ward / Bless / Shield of Faith] pour plus tard : aucune cible à N cases ou moins ».
##
## La cause : `_jouer_une_action_de_monstre` demandait à `_cibles_a_portee_par_le_pouvoir`, qui ne regarde QUE le
## camp adverse, si un SOIN ou un RENFORT sur soi avait une cible. La réponse était toujours « aucune » — le sort
## n'était jamais lancé, son action standard était perdue, et la créature ne frappait même pas si elle était hors
## de portée de son arme.
##
## Ce que l'essai éprouve : un monstre blessé, SEUL pouvoir un soin sur lui-même, un adversaire à l'autre bout du
## plateau (hors de portée de son bâton). Le soin doit VRAIMENT partir : ses PV montent, et son nom est au journal.
## ⚠️ Le tirage de priorité de soin est à 90 % : on retente jusqu'à ce qu'il sorte (40 essais, une chance sur 10^40
## de tout manquer) plutôt que de parier sur un seul jet.
func test_un_soin_sur_soi_se_lance_vraiment_meme_sans_cible_a_portee() -> void:
	var nom := "Un soin sur soi se lance vraiment, même sans adversaire à portée de l'arme"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	# Un seul adversaire, à l'autre bout du plateau : HORS de portée du bâton du monstre.
	var heros: FicheEntite = ecran.equipe[0]
	for occupant in ecran.plateaux_occupants():
		if occupant != monstre and occupant != heros:
			ecran.plateau.retirer(occupant)
	heros.pv_max = 9999
	heros.pv_actuels = 9999
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_du_heros: int = ecran.plateau.camp_de(heros)
	if ecran.plateau.est_posee(monstre):
		ecran.plateau.retirer(monstre)
	if ecran.plateau.est_posee(heros):
		ecran.plateau.retirer(heros)
	ecran.plateau.poser(monstre, Vector2i(0, 0), camp_du_monstre, Vector2i.ONE)
	ecran.plateau.poser(
		heros, Vector2i(ecran.plateau.largeur - 1, ecran.plateau.hauteur - 1), camp_du_heros, Vector2i.ONE
	)
	ecran.carte.queue_redraw()
	_verifier(
		not ecran._cibles_a_portee(monstre).has(heros),
		"L'adversaire est hors de portée de l'arme du monstre (sinon l'essai ne prouve rien)"
	)

	# Le seul pouvoir du monstre : un soin SUR LUI-MÊME, d'une valeur fixe pour que la hausse des PV soit lisible.
	monstre.capacites_innées.clear()
	var soin := FicheCapacite.new()
	soin.nom = "Second souffle de l'essai"
	soin.cost = GameConstants.AbilityCost.ATWILL
	soin.cible = GameConstants.Target.SELF
	soin.type_action = GameConstants.TypeAction.STANDARD
	soin.poids_ia = 1
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "3"
	soin.effets = ([effet] as Array[EffetCapacite])
	monstre.capacites_innées.append(soin)
	ecran.unite_active = monstre

	var bas := maxi(1, int(float(monstre.get_pv_max_totale()) * 0.20))
	var lance := false
	for tentative in range(40):
		monstre.pv_actuels = bas
		ActionsDeCombat.reinitialiser_le_tour(monstre)
		# Le déplacement est déjà dépensé : le monstre ne bouge pas, l'adversaire reste hors de portée.
		monstre.mouvement_utilise = true
		ecran.label_journal.text = ""
		await ecran._jouer_une_action_de_monstre(monstre)
		if monstre.pv_actuels > bas:
			lance = true
			break

	_verifier(lance, "Le monstre a fini par lancer son soin sur lui-même (PV toujours à %d)" % monstre.pv_actuels)
	_verifier(
		ecran.label_journal.text.contains(soin.nom),
		"…et le journal nomme le pouvoir lancé : « %s »" % ecran.label_journal.text.replace("\n", " | ")
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ L'IDENTIFICATION EST RÉSERVÉE AU COMBAT CLASSIQUE (demande de l'auteur) : ni le plateau tactique ni le
## plateau stratégique ne roulent de jet de connaissance à l'entrée du combat. Le témoin est le BESTIAIRE, où
## `Identification.identifier_pour_le_combat` écrit chaque espèce rencontrée, même ratée (rang 0) : s'il reste vide,
## c'est qu'aucune identification n'a eu lieu.
func test_le_plateau_n_identifie_pas_les_creatures() -> void:
	var nom := "Le plateau tactique/stratégique ne roule aucune identification"
	_debut(nom)
	var bestiaire_avant: Dictionary = GameState.bestiaire.duplicate(true)
	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.bestiaire.clear()
	# En d20, l'identification n'est PAS automatique : si le plateau la lançait, le bestiaire se garnirait.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_verifier(not Identification.est_automatique(), "En d20, l'identification se joue vraiment")

	var ecran: Variant = _une_partie()
	_verifier(
		GameState.bestiaire.is_empty(),
		"Entrer sur le plateau n'écrit rien dans le bestiaire (l'identification est réservée au combat classique) : %s"
			% str(GameState.bestiaire)
	)
	ecran.queue_free()
	GameState.bestiaire = bestiaire_avant
	GameState.systeme_de_regles = systeme_avant
	_fin(nom)


func _un_adversaire_pose(ecran: Variant) -> FicheEntite:
	for combattant in ecran.plateaux_occupants():
		if not ecran.equipe.has(combattant) and combattant.est_vivant():
			return combattant
	return null


## UN MOUVEMENT DE SOURIS, à l'endroit du plateau où se trouve cette case : le pendant exact de `_un_clic_a`. Il
## part par `_input`, la porte où Godot livre TOUS les mouvements — et où l'écran les écoute (voir `_suivre_la_souris`).
func _un_mouvement_a(ecran: Variant, ou: Vector2i) -> InputEventMouseMotion:
	return _un_mouvement_a_ces_pixels(
		ecran.carte.position + ecran.plateau.centre_du_corps_en_pixels(ou, Vector2i(1, 1))
	)


## Le même mouvement, mais à des pixels choisis : c'est ainsi qu'on sort de la carte (le joueur qui quitte le
## plateau par un coin, ou qui passe sur le panneau du bas).
func _un_mouvement_a_ces_pixels(position: Vector2) -> InputEventMouseMotion:
	var bouge := InputEventMouseMotion.new()
	bouge.position = position
	return bouge


## ⭐⭐⭐ LE SURVOL SUIT VRAIMENT LA SOURIS (16 déc. 2026, retour de l'auteur).
##
## Ce qu'il a vu, mot pour mot : « quand je survole un ennemi avec la souris sa zone de déplacement + menace doit
## s'afficher en vert/jaune (et disparaître si la souris quitte cet ennemi) mais ce n'est pas le cas. Cette zone
## s'est affichée une fois et est restée. »
##
## ⚠️⚠️ LE DÉFAUT N'ÉTAIT PAS DANS LA RÈGLE — `_la_menace_survolee` la portait entière, et l'essai du dessus le
## prouve — MAIS DANS QUI LA NOURRIT : la case survolée n'était retenue que PENDANT une visée de zone (la branche
## `not pouvoir_choisi.is_empty()` de `_unhandled_input`). Rien ne s'affichait donc au survol ordinaire, et la case
## restait figée sur la dernière visée : la nappe apparaissait au moment où l'on annulait cette visée — le « une
## fois » de l'auteur — et ne s'éteignait plus jamais.
##
## ⚠️ L'ESSAI PASSE PAR LA VRAIE ROUTE (`_input`, un InputEventMouseMotion comme Godot les envoie), exactement
## comme les essais de clic passent par `_unhandled_input` : écrire `case_survolee` à la main, comme le fait
## l'essai du dessus, ne pourrait pas voir ce défaut-là.
func test_le_survol_de_la_souris_se_suit_et_s_eteint() -> void:
	var nom := "La zone de menace suit la souris, et s'éteint quand elle quitte l'ennemi"
	_debut(nom)

	var ecran: Variant = _une_partie()
	# Un HÉROS au tour : la menace ne parle que de l'adversaire, et il faut un camp en face du sien.
	_au_tour_de(ecran, ecran.equipe[0])
	var ennemi := _un_adversaire_pose(ecran)
	_verifier(ennemi != null, "L'essai a un adversaire posé, sans quoi il ne prouverait rien")
	if ennemi == null:
		ecran.queue_free()
		_fin(nom)
		return

	# RIEN N'EST ARMÉ : la souris arrive sur l'adversaire, et la nappe doit se montrer.
	var sur_l_ennemi: Vector2i = ecran.plateau.origine_de(ennemi)
	ecran._input(_un_mouvement_a(ecran, sur_l_ennemi))
	_egal(ecran.case_survolee, sur_l_ennemi, "Le survol retient la case sous la souris, même sans rien d'armé")
	_verifier(
		not ecran._la_menace_survolee().is_empty(),
		"…et la menace de l'adversaire se montre, sans qu'aucune option soit armée"
	)

	# LA SOURIS S'EN VA, sur une case LIBRE de la carte : la nappe s'éteint.
	var ailleurs := _une_case_libre_loin_de(ecran, sur_l_ennemi, 1)
	_verifier(ailleurs != Vector2i(-1, -1), "L'essai a une case libre où emmener la souris")
	if ailleurs != Vector2i(-1, -1):
		ecran._input(_un_mouvement_a(ecran, ailleurs))
		_egal(ecran.case_survolee, ailleurs, "Le survol suit : il retient la nouvelle case")
		_verifier(
			ecran._la_menace_survolee().is_empty(),
			"…et la menace s'éteint dès que la souris quitte l'adversaire"
		)

	# ET LA SORTIE DE LA CARTE AUSSI : c'est le joueur qui quitte le plateau, ou qui passe sur le panneau.
	ecran._input(_un_mouvement_a_ces_pixels(Vector2(-1000.0, -1000.0)))
	_egal(ecran.case_survolee, Vector2i(-1, -1), "Hors du plateau, plus rien n'est survolé")
	_verifier(ecran._la_menace_survolee().is_empty(), "…et la menace ne se montre plus")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LE TOUR D'UN MONSTRE ATTEND LE CLIC DU JOUEUR (16 déc. 2026, demande de l'auteur : « j'aimerais qu'on ait
## besoin de cliquer entre chaque action (quand le log affiche le texte de l'action) comme en mode classique, pour
## le moment les ennemis enchaînent leurs actions sans repos »).
##
## ⚠️⚠️ C'EST LE MÊME CONTRAT QUE L'ÉCRAN CLASSIQUE : un signal `validation_log_recue`, un drapeau
## `en_attente_validation`, et l'indicateur « clic pour continuer » — c'est celui que la suite du combat classique
## pilote déjà (`test_tour_de_combat._valider_les_journaux`).
##
## ⚠️⚠️ LE REÇU DE CET ESSAI EST LE COMPTE DES ATTENTES : sur l'ancien code, le monstre jouait son tour ENTIER sans
## une seule attente (les pauses fixes de PAUSE_DE_L_IA), donc le compte restait à 0.
func test_le_tour_d_un_monstre_attend_le_clic_du_joueur() -> void:
	var nom := "Le tour d'un monstre attend le clic du joueur avant de poursuivre"
	_debut(nom)

	var ecran: Variant = _une_partie()

	# ⚠️⚠️ ON NE RELANCE PAS UN TOUR SI CELUI DU _READY EST DÉJÀ À UN MONSTRE : deux coroutines d'IA tourneraient
	# alors ENSEMBLE — celle que `_ready` a lancée et celle qu'on forcerait ici —, chacune avec ses propres attentes,
	# et l'essai ne saurait plus à quel tour appartiennent les clics qu'il envoie (l'initiative est un vrai jet, donc
	# le premier tour change d'un montage à l'autre). Les essais voisins peuvent se le permettre : ils ne laissent
	# filer aucune trame, donc l'IA du _ready n'a pas le temps d'ouvrir une seule attente.
	var monstre: FicheEntite = null
	if ecran.unite_active != null and not ecran._est_un_heros(ecran.unite_active):
		monstre = ecran.unite_active
	else:
		monstre = _un_adversaire_pose(ecran)
		_verifier(monstre != null, "L'essai a un monstre posé, sans quoi il ne prouverait rien")
		if monstre == null:
			ecran.queue_free()
			_fin(nom)
			return
		# ⭐ ON FORCE SON TOUR : l'initiative est un vrai jet, donc l'essai ne parie pas sur un ordre — il met
		# l'index du tour là où il veut regarder, comme `_au_tour_de` le fait pour un héros.
		var index: int = ecran.ordre.find(monstre)
		_verifier(index >= 0, "Le monstre est bien dans l'ordre du tour")
		ecran.index_du_tour = index
		ecran._commencer_le_tour()

	# ⚠️⚠️ ON COMPTE AVANT DE CLIQUER : c'est l'ATTENTE qui manquait, et un essai qui cliquerait à chaque trame
	# sans rien regarder ne la verrait jamais. Le joueur absent est remplacé, comme dans l'autre suite.
	var attentes := 0
	for _trame in range(900):
		await get_tree().process_frame
		if ecran.combat_fini or ecran.unite_active != monstre:
			break
		if ecran.en_attente_validation:
			attentes += 1
			_verifier(
				ecran.indicateur_attente != null and ecran.indicateur_attente.visible,
				"Pendant l'attente, l'écran DIT qu'il attend un clic"
			)
			ecran.validation_log_recue.emit()

	# ⭐⭐⭐ LE NOMBRE D'ATTENTES SE LIT DANS LA CONSTANTE, il ne se recopie pas (convention du projet) : à
	# `CLIC_A_CHAQUE_ACTION` FAUX (17 déc. 2026), la grille ne réclame AUCUN clic — le monstre joue son tour d'un
	# trait, séparé par `PAUSE_ENTRE_LES_ACTIONS`. Exiger un clic ferait rougir l'essai pour un réglage de l'auteur.
	# ⚠️ CE QUI RESTE ÉPROUVÉ DANS LES DEUX MODES, et c'est l'essentiel : le tour du monstre VA AU BOUT (il rend la
	# main), et il ne laisse AUCUNE attente ouverte derrière lui. Quand l'écran demande, c'est la boucle ci-dessus qui
	# l'a vérifié — elle exige que l'indicateur soit allumé pendant l'attente.
	var attendu := 1 if GameConstants.CLIC_A_CHAQUE_ACTION else 0
	_egal(
		attentes, attendu,
		"Le tour du monstre a demandé %d clic(s), réglage `CLIC_A_CHAQUE_ACTION` = %s (attendu : %d — UN SEUL clic, à la fin de son tour)" % [
			attentes, str(GameConstants.CLIC_A_CHAQUE_ACTION), attendu
		]
	)
	_verifier(ecran.unite_active != monstre, "…et il a bien rendu la main ensuite")
	_verifier(not ecran.en_attente_validation, "…sans laisser une attente ouverte derrière lui")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LES DEUX CAMPS JOUENT LEURS ANIMATIONS À LA VITESSE DE LA GRILLE (16 déc. 2026 : « quand un ennemi agit,
## j'aimerais qu'on ralentisse un peu la vitesse des animations (projectiles) » ; ⚠️ étendu aux HÉROS le 17 déc. 2026
## — « inclus les animations des joueurs également stp je ne sais pas pourquoi on a séparé »).
##
## ⚠️⚠️ L'ESSAI NE RECOPIE PAS LE NOMBRE : il LIT celui du jeu (GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE) et
## éprouve le MÉCANISME — les DEUX camps la reçoivent. L'auteur peut donc la régler entre deux essais sans que cet
## essai rougisse, tant qu'elle reste différente de la vitesse d'origine.
func test_les_deux_camps_ralentissent_leurs_animations() -> void:
	var nom := "Les deux camps jouent leurs animations à la vitesse de la grille"
	_debut(nom)

	var ecran: Variant = _une_partie()

	# ⚠️ LE RÉGLAGE SE LIT, ET ON LE QUALIFIE : l'essai n'aurait aucun sens si la constante valait 1 (rien ne
	# serait ralenti) — c'est ce qui le rend vrai quel que soit le nombre qu'il choisit.
	_verifier(
		GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE < 1.0,
		"Le réglage de la grille est bien PLUS LENT que l'origine (obtenu : %f)"
			% GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE
	)

	# LE HÉROS : c'est la face que l'auteur a demandé d'inclure, et celle qui valait 1 avant.
	_au_tour_de(ecran, ecran.equipe[0])
	_egal(
		ecran._vitesse_des_effets(), GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE,
		"Le tour d'un héros lit la vitesse de la grille (il gardait 1 avant le 17 déc. 2026)"
	)

	# LE MONSTRE.
	var monstre := _un_adversaire_pose(ecran)
	_verifier(monstre != null, "L'essai a un monstre posé, sans quoi il ne prouverait rien")
	if monstre != null:
		ecran.unite_active = monstre
		_egal(
			ecran._vitesse_des_effets(), GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE,
			"…et celui d'un monstre lit la même"
		)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## LE RETOUR DE L'AUTEUR DU 19 DÉC. 2026 (six points d'un coup)
## ==============================================================================

## ⭐⭐⭐ L'IMPACT D'UN POUVOIR EST SON ANIMATION TACTIQUE (retour de l'auteur : « les animations d'impact ne sont pas
## jouées »).
##
## ⚠️⚠️ LA MESURE EST LA PREUVE, et elle est sans appel : sur les 200 pouvoirs de l'auteur, AUCUN ne remplit
## `effet_visuel` — le seul champ que le plateau lisait — et SIX remplissent `anim_tactical`, celui que la fiche de
## capacité destine à CET écran. Les projectiles partaient donc (leur champ, lui, était lu) et les impacts
## n'arrivaient jamais, sans qu'aucune erreur ne le dise.
##
## ⭐ LE REPLI GARDE SON SENS : un pouvoir qui n'a que l'animation de l'autre écran joue celle-là. La correction ne
## peut donc qu'AJOUTER un effet là où il n'y en avait aucun, jamais en retirer un.
func test_l_impact_d_un_pouvoir_est_son_animation_tactique() -> void:
	var nom := "Un pouvoir joue l'animation tactique de son impact, et retombe sur celle de l'autre écran"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var tactique := PackedScene.new()
	var classique := PackedScene.new()

	var cap := FicheCapacite.new()
	cap.nom = "Impact de l'essai"
	cap.effet_visuel = classique
	cap.anim_tactical = tactique
	_egal(
		ecran._l_effet_d_un_pouvoir(cap), tactique,
		"Le plateau joue l'animation que la fiche destine à SON écran"
	)

	# ⚠️ SANS ELLE, LE REPLI : c'est le seul cas que le plateau lisait avant, et il doit continuer de marcher.
	cap.anim_tactical = null
	_egal(
		ecran._l_effet_d_un_pouvoir(cap), classique,
		"Sans animation tactique, celle de l'autre écran se joue"
	)

	cap.anim_tactical = tactique
	_egal(ecran._l_effet_d_un_pouvoir(cap), tactique, "Quand les deux sont écrites, la tactique l'emporte")
	_egal(ecran._l_effet_d_un_pouvoir(null), null, "Un pouvoir absent n'a aucune animation")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ LE MENU D'UN POUVOIR DIT SON COÛT, ET CE QU'IL EN RESTAIT (retour de l'auteur : « la liste de sélection des
## sorts ne donne pas les coûts ou usages restants comme en classique »).
##
## ⚠️⚠️ LES MOTS NE SONT PAS RECOPIÉS ICI : ils viennent de `FicheEntite.get_cout_texte` et `get_reserve_texte`, la
## règle partagée que l'écran classique lit déjà pour habiller ses propres boutons (« Nom (coût) »). L'essai vérifie
## donc que le libellé PORTE ce que la fiche annonce — pas qu'il dit un mot que l'auteur peut changer demain.
func test_le_menu_d_un_pouvoir_dit_son_cout_et_ce_qu_il_restait() -> void:
	var nom := "Le menu d'un pouvoir dit son coût et ce qu'il restait de sa réserve"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	ecran.unite_active = heros
	# ⚠️ DE QUOI PAYER : sans réserve, la couche écarte le sort de ses propositions (elle ne montre que du possible),
	# et l'essai ne verrait alors jamais la vraie entrée du menu.
	heros.mp_max = 10
	heros.mp_actuels = 10

	var cap := FicheCapacite.new()
	cap.nom = "Sort de l'essai"
	cap.description = "Un sort qui ne sert à rien, sinon à être lu."
	cap.cost = GameConstants.AbilityCost.MP
	cap.cout_mana = 5
	heros.capacites_innées.append(cap)

	var cout := heros.get_cout_texte(cap)
	_verifier(not cout.is_empty(), "L'essai a un coût à dire (sinon il ne prouve rien)")

	# ⚠️ L'ENTRÉE VIENT DE LA COUCHE ELLE-MÊME (`ActionsDeCombat.actions_possibles`) : c'est celle que l'écran
	# habille, avec ses clés et son verdict d'utilisabilité. Un dictionnaire monté à la main ici pourrait oublier un
	# champ que l'écran lit, et l'essai ne prouverait alors plus rien du chemin réel.
	var action := {}
	for proposition in ActionsDeCombat.actions_possibles(heros):
		if proposition["capacite"] == cap:
			action = proposition
			break
	_verifier(not action.is_empty(), "La couche propose bien ce pouvoir (sinon l'essai ne prouve rien)")

	var libelle: String = ecran._libelle_du_pouvoir(action)
	_verifier(libelle.begins_with(cap.nom), "Le libellé commence par le nom du pouvoir : « %s »" % libelle)
	_verifier(
		libelle.contains(cout),
		"…et porte le coût que la fiche annonce (« %s ») : obtenu « %s »" % [cout, libelle]
	)

	var infobulle: String = ecran._infobulle_du_pouvoir(action)
	_verifier(
		infobulle.contains(cap.description),
		"Au survol, la description du pouvoir : obtenu « %s »" % infobulle
	)
	var reserve := heros.get_reserve_texte(cap)
	_verifier(not reserve.is_empty(), "L'essai a une réserve à dire (sinon il ne prouve rien)")
	_verifier(
		infobulle.contains(reserve),
		"…et ce qu'il en reste (« %s ») : obtenu « %s »" % [reserve, infobulle]
	)

	# ⚠️ SANS UNITÉ ACTIVE, PERSONNE NE PAIE : l'écran n'invente aucun coût.
	ecran.unite_active = null
	_egal(ecran._libelle_du_pouvoir(action), cap.nom, "Sans unité active, le libellé reste le seul nom")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UN POUVOIR QUI VISE LES MORTS TROUVE LE CADAVRE (retour de l'auteur : « les sorts permettant de cibler un
## mort ne fonctionnent pas »).
##
## ⚠️⚠️ DEUX VERROUS POUR UN SEUL DÉFAUT, ET LES DEUX SONT ICI : le plateau ÉCARTAIT tout mort sans rien demander à
## personne (`cible_les_morts` — le P_DEAD du classeur — n'était jamais lu), et il RETIRAIT le corps de sa case, donc
## il n'y avait même plus rien à cliquer. La question est de la couche : `LancementsDeCamp.peut_viser_un_mort` est la
## porte que les deux systèmes interrogent déjà.
func test_un_pouvoir_qui_vise_les_morts_trouve_le_cadavre() -> void:
	var nom := "Un pouvoir qui vise les morts trouve le cadavre, et le corps reste sur sa case"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var tombe: FicheEntite = ecran.equipe[1]
	ecran.unite_active = heros

	# Le camarade tombe : le corps RESTE à sa case (c'est ce qui rend la chose cliquable du tout).
	tombe.pv_actuels = 0
	ecran._laisser_le_corps(tombe)
	_verifier(not tombe.est_vivant(), "Le camarade est bien mort")
	_verifier(
		ecran.plateau.est_posee(tombe),
		"…et son corps reste sur le plateau (sans quoi aucun pouvoir ne pourrait le viser)"
	)

	var rappel := FicheCapacite.new()
	rappel.nom = "Rappel de l'essai"
	rappel.cible_plateau = GameConstants.Target.ALLY
	rappel.range_squares = 40
	rappel.cible_les_morts = true
	_verifier(
		LancementsDeCamp.peut_viser_un_mort(rappel),
		"L'essai a bien un pouvoir qui vise les morts (sinon il ne prouve rien)"
	)
	_verifier(
		ecran._cibles_du_pouvoir(rappel).has(tombe),
		"Le cadavre se laisse viser par un pouvoir qui le permet"
	)

	# ⚠️ ET LE CONTRAIRE, SINON L'ESSAI NE PROUVERAIT RIEN : un pouvoir ordinaire ne prend pas un corps.
	var ordinaire := FicheCapacite.new()
	ordinaire.nom = "Coup de l'essai"
	ordinaire.cible_plateau = GameConstants.Target.ALLY
	ordinaire.range_squares = 40
	_verifier(
		not ecran._cibles_du_pouvoir(ordinaire).has(tombe),
		"Sans le drapeau, un corps ne se vise pas"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UN CORPS RELEVÉ REPREND SON IMAGE (17 déc. 2026 — le pendant de `_laisser_le_corps`, qui manquait).
##
## ⚠️⚠️ LE DÉFAUT EST APPARU LE JOUR OÙ UN POUVOIR A PU RELEVER UN MORT : la grille grise le pion d'un corps et
## l'arrête sur son clip de mort (c'est voulu, et c'est ce qui permet de le viser) — mais RIEN ne défaisait ce gris.
## Un héros remis debout se battait donc GRIS et affaissé à terre, avec des PV pleins.
##
## ⚠️⚠️ L'ESSAI PASSE PAR LE VRAI GESTE — un pouvoir choisi, un clic sur la case — et il vérifie LES DEUX FACES :
## gris AVANT, blanc APRÈS, et de nouveau compté parmi les vivants. Des PV rendus sans l'image, ou l'image sans les
## PV, seraient chacun un demi-défaut.
func test_un_cadavre_releve_reprend_son_image() -> void:
	var nom := "Un cadavre relevé reprend son image et reprend sa place parmi les vivants"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var tombe: FicheEntite = ecran.equipe[1]
	_au_tour_de(ecran, heros)

	# Le camarade tombe : son pion reste sur sa case, grisé, arrêté sur son clip de mort.
	tombe.pv_actuels = 0
	ecran._laisser_le_corps(tombe)
	_verifier(not tombe.est_vivant(), "Le camarade est bien tombé")
	var pion: Node2D = ecran.sprites.get(tombe)
	_verifier(pion != null, "L'essai a un pion pour le corps (sinon il ne prouverait rien)")
	if pion == null:
		ecran.queue_free()
		_fin(nom)
		return
	_verifier(pion.modulate != Color.WHITE, "…et son pion est bien grisé (obtenu : %s)" % str(pion.modulate))

	# LE POUVOIR QUI LE RELÈVE, monté ici : un soin qui DÉCLARE viser les morts.
	var soin := EffetCapacite.new()
	soin.type = GameConstants.Effect.HEAL
	soin.cible_stat = GameConstants.EffectTarget.HP
	soin.formule = "20"
	var rappel := FicheCapacite.new()
	rappel.nom = "Le réveil de l'essai"
	rappel.cost = GameConstants.AbilityCost.ATWILL
	rappel.cible = GameConstants.Target.ALLY
	rappel.cible_plateau = GameConstants.Target.ALLY
	rappel.range_squares = 40
	rappel.cible_les_morts = true
	rappel.effets = ([soin] as Array[EffetCapacite])
	ecran._choisir_un_pouvoir({
		"type": ActionsDeCombat.CAPACITE,
		"capacite": rappel,
		"objet": null,
		"utilisable": true,
	})
	_clic(ecran, ecran.plateau.origine_de(tombe))

	_verifier(tombe.est_vivant(), "Le camarade est relevé (%d PV)" % tombe.pv_actuels)
	_egal(pion.modulate, Color.WHITE, "…et son pion a repris ses couleurs")
	_verifier(ecran._vivants().has(tombe), "…et il compte de nouveau parmi les vivants du plateau")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐⭐ UN PION GRISÉ NE FERME PLUS LE PASSAGE, ET RIEN NE QUITTE LA GRILLE (22 déc. 2026, question de l'auteur :
## « peux tu vérifier qu'un ennemi grisé ne bloque pas le passage d'une autre unité dans les modes tactique et
## strategique ? Sinon on devra trouver une solution (cela pourrait bloquer un passage étroit), faire disparaître un
## ennemi mort n'est pas trop gênant, mais un allié mort qui disparaît pour "faire de la place", on ne pourrait plus le
## ressuciter en combat… »).
##
## ⚠️⚠️ LA GÉOMÉTRIE EST ÉPROUVÉE CHEZ ELLE — `test_plateau_tactique.gd::test_un_gisant_ne_ferme_plus_le_passage`, un
## couloir d'UNE case, plus son grand corps. ICI ON ÉPROUVE LE CÂBLAGE, ET C'EST LUI QUI POURRAIT MANQUER : la meilleure
## règle du monde ne sert à rien si le geste de l'écran ne l'apprend pas au plateau. Les deux portes sont donc exercées,
## sur les VRAIS combattants de la partie.
##
## ⚠️ ET LES DEUX MODES SONT COUVERTS PAR CETTE MÊME SCÈNE : TACTIQUE et STRATEGIQUE jouent `combat_tactical.tscn` (voir
## `Tests/sonde_mission.gd`, qui monte une mission stratégique dans cette scène) — donc la même grille et les mêmes
## portes, la correction vaut pour les deux.
func test_un_pion_grise_ne_ferme_plus_le_passage_et_reste_sur_sa_case() -> void:
	var nom := "Un pion grisé ne ferme plus le passage, et son corps reste sur sa case"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var tombe: FicheEntite = ecran.equipe[1]
	_au_tour_de(ecran, heros)

	var sa_case: Vector2i = ecran.plateau.origine_de(tombe)
	_verifier(not ecran.plateau.est_gisant(tombe), "Posée vivante, une unité n'est pas gisante")

	tombe.pv_actuels = 0
	ecran._laisser_le_corps(tombe)

	_verifier(ecran.plateau.est_gisant(tombe), "Le geste qui grise le pion apprend la mort au plateau")
	_verifier(ecran.plateau.est_gisant_sur(sa_case), "…et c'est bien SA case qui porte désormais un gisant")
	_verifier(ecran.plateau.est_posee(tombe), "⚠️ Le corps n'a PAS quitté la grille : rien ne disparaît")
	_egal(ecran.plateau.origine_de(tombe), sa_case, "…et il n'a pas bougé d'une case")
	_verifier(
		ecran.plateau.unite_sur(sa_case) == tombe,
		"…si bien qu'un pouvoir qui relève les morts le trouve encore (voir l'essai du cadavre visé)"
	)
	_verifier(not ecran.plateau.est_libre_pour(sa_case, Vector2i.ONE, heros), "⚠️ Mais on ne s'arrête pas sur un mort")

	# ⭐ ET SON RELEVEMENT DÉFAIT TOUT : un revenant retient sa case, sinon il resterait franchissable par ses adversaires
	# jusqu'à la fin du combat — sans que rien ne le raconte.
	tombe.pv_actuels = 1
	ecran._reprendre_le_corps(tombe)
	_verifier(not ecran.plateau.est_gisant(tombe), "Relevé, le corps n'est plus gisant")
	_verifier(ecran.plateau.est_posee(tombe), "…et il est toujours posé")
	_egal(ecran.plateau.origine_de(tombe), sa_case, "…à la même case")

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UN POUVOIR SE MESURE AU CORPS DE LA CRÉATURE, PAS AU COIN DE SA CASE (passe de l'auteur sur les choix de
## l'IA : « j'ai fait un test avec Lashiec et il y a eu un tour où il n'a rien fait »).
##
## ⚠️⚠️ L'ABERRATION, MESURÉE : le plateau comptait de COIN À COIN (`plateau.distance` sur les origines) pour savoir
## si un pouvoir portait, alors que la mêlée (`_cibles_a_portee`), le ciblage du joueur (`_cibles_du_pouvoir`) et le
## refus expliqué comptent déjà de CORPS À CORPS (`distance_des_corps`). Pour une créature de plusieurs cases, la
## cible collée à son flanc était donc comptée une ou deux cases plus loin qu'elle ne l'est : le monstre croyait son
## pouvoir hors de portée et ne lançait rien.
func test_un_grand_corps_atteint_ce_que_son_corps_touche() -> void:
	var nom := "Un pouvoir se mesure au corps de la créature, pas au coin de sa case"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var monstre: FicheEntite = _un_adversaire_pose(ecran)
	var heros: FicheEntite = ecran.equipe[0]
	_verifier(monstre != null, "L'essai a un monstre posé (sinon il ne prouve rien)")
	if monstre == null:
		ecran.queue_free()
		_fin(nom)
		return

	# ⚠️ UNE SEULE PAIRE SUR LE PLATEAU : tout le reste est écarté, sans quoi un autre combattant pourrait rendre le
	# pouvoir « atteignable » pour une raison qui n'a rien à voir avec ce que l'on regarde.
	for occupant in ecran.plateaux_occupants():
		if occupant != monstre and occupant != heros:
			ecran.plateau.retirer(occupant)

	# Un GRAND corps (deux cases sur deux) et une cible collée à son flanc.
	# ⚠️ LES CAMPS SE LISENT AVANT DE RETIRER : `camp_de` ne répond plus une fois l'unité enlevée du plateau, et
	# deux camps « aucun » se ressembleraient — la cible passerait alors pour une alliée, et l'essai ne prouverait
	# plus rien de la distance.
	var camp_du_monstre: int = ecran.plateau.camp_de(monstre)
	var camp_du_heros: int = ecran.plateau.camp_de(heros)
	ecran.plateau.retirer(monstre)
	ecran.plateau.retirer(heros)
	ecran.plateau.poser(monstre, Vector2i(5, 5), camp_du_monstre, Vector2i(2, 2))
	ecran.plateau.poser(heros, Vector2i(6, 7), camp_du_heros, Vector2i(1, 1))

	var cap := FicheCapacite.new()
	cap.nom = "Souffle de l'essai"
	cap.type = GameConstants.TypeCapacite.ACTIF
	# ⚠️ LE COÛT SE DIT, SINON RIEN NE PASSE : le défaut d'une fiche neuve est un EMPLACEMENT de sort (SLOT), que
	# cette créature n'a pas — la couche écarterait donc le pouvoir avant même que l'IA le regarde, et l'essai ne
	# prouverait plus rien de la distance.
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.range_squares = 1
	cap.poids_ia = 9
	# ⭐⭐⭐ UN POUVOIR DOIT FAIRE QUELQUE CHOSE POUR ÊTRE HOSTILE (16 déc. 2026) : l'IA du plateau exige désormais ce
	# que le couloir exige (`ReglesCombat.est_hostile` — « ce pouvoir s'en prend-il au camp d'en face, ET FAIT-IL
	# quelque chose ? »). ⚠️⚠️ L'ANCIEN CHOIX D'ICI SE CONTENTAIT D'UN POIDS ET D'UNE PORTÉE : un pouvoir SANS EFFET y
	# passait donc pour un pouvoir, et la face l'a dit dès que les deux écrans ont partagé la règle (« obtenu null »).
	# Le sujet d'ici est la DISTANCE, pas la vacuité d'un pouvoir : on lui donne donc de quoi faire son métier.
	var effet_de_l_essai := EffetCapacite.new()
	effet_de_l_essai.type = GameConstants.Effect.DAMAGE
	effet_de_l_essai.cible_stat = GameConstants.EffectTarget.HP
	effet_de_l_essai.formule = "1d6"
	cap.cible = GameConstants.Target.ENEMY
	cap.effets = ([effet_de_l_essai] as Array[EffetCapacite])
	# ⚠️⚠️ LE TIRAGE DE L'AI-BIT EST ALÉATOIRE (`DiceUtils.random_int(1, 100) <= ai_bit`, et le défaut d'une fiche
	# est 50) : sans ce réglage, CET ESSAI ROUGIT UNE FOIS SUR DEUX — et c'est arrivé, en suite complète, sans
	# qu'aucune règle ait bougé (16 déc. 2026 : « attendu <cap>, obtenu null », alors que la face passe seule).
	# ⭐ LE SUJET D'ICI EST LA DISTANCE, PAS LA CHANCE : on met donc la chance de son côté en déclarant le maximum
	# qu'une fiche puisse dire (100 = toujours). La porte de l'ai_bit a son propre filet (test_ai_bit.gd) ; cette
	# face-ci n'a pas à la mesurer, elle a besoin d'un témoin fiable.
	monstre.ai_bit = 100
	monstre.capacites_innées.append(cap)
	_verifier(
		# ⭐⭐⭐ C'EST LA LISTE DE L'IA QUE L'ON INTERROGE (16 déc. 2026) : celle des capacités réellement lançables —
		# sa documentation dit « du menu de magie, de la liste des capacités utilisables, des attaques de base ET DE
		# L'IA ». L'ancienne liste d'affichage (`get_capacites_a_proposer_en_combat`, qui suit le réglage
		# GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES) laissait passer un sort impayable.
		monstre.get_capacites_utilisables().has(cap),
		"Le pouvoir est bien proposé à l'IA (sinon l'essai ne prouve rien)"
	)

	# ⚠️⚠️ L'ÉCART DOIT ÊTRE RÉEL, SINON L'ESSAI NE PROUVE RIEN : de coin à coin, la cible est HORS de portée, alors
	# que son corps la touche. C'est exactement la situation où l'IA perdait son tour.
	var portee: int = ecran._portee_d_un_pouvoir(cap)
	var coin_a_coin := PlateauTactique.distance_carree(
		ecran.plateau.origine_de(monstre), ecran.plateau.origine_de(heros)
	)
	_verifier(
		coin_a_coin > portee,
		"De coin à coin, la cible est hors de portée (%d > %d) : c'est là que l'IA se trompait"
			% [coin_a_coin, portee]
	)
	var corps: int = ecran.plateau.distance_des_corps(
		ecran.plateau.origine_de(monstre), ecran.plateau.taille_de(monstre),
		ecran.plateau.origine_de(heros), ecran.plateau.taille_de(heros)
	)
	_verifier(corps <= portee, "…alors que les deux corps se touchent (%d cases)" % corps)

	_verifier(
		ecran._cibles_a_portee_par_le_pouvoir(monstre, cap).has(heros),
		"Le pouvoir est jugé à portée, et la cible est dedans"
	)
	_egal(
		# ⚠️ LE CHOIX SE LIT MAINTENANT DANS UN DICTIONNAIRE (16 déc. 2026) : la décision est celle de tout le monde
		# (`IaDeMonstre.pouvoir_du_tour`), et elle rend la capacité AVEC ses cibles — au plateau de les appliquer.
		ecran._choix_du_pouvoir(monstre).get("capacite"), cap,
		"…et l'IA le CHOISIT, au lieu de laisser passer son tour"
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ UN ÉTAT QUI BLOQUE L'ACTION EST RECONNU, ET LA SÉQUENCE DU PLATEAU LE LIT (retour de l'auteur : « Rune a été
## endormi par une possession […] il y a un gros problème avec la gestion des tours »).
##
## ⚠️⚠️ CE QUI MANQUAIT, C'EST UNE SÉQUENCE ENTIÈRE : l'écran classique fait `traiter_debut_tour` → les recharges →
## `tenter_sauvegardes_d_etats` → `est_incapable_d_agir`, et le plateau ne faisait AUCUNE des quatre. Un héros
## endormi jouait donc normalement, et un sommeil qu'on venait de lui jeter ne se terminait jamais.
##
## ⚠️⚠️⚠️ ET VOICI POURQUOI CET ESSAI N'A PLUS D'ÉCRAN DEDANS, APRÈS QUATRE MONTAGES MESURÉS (16 déc. 2026) : ouvrir
## le tour d'un héros dans un écran TACTIQUE réel finit toujours par mettre une coroutine en vol — l'IA attend son
## battement d'entrée par un minuteur de l'ARBRE (`get_tree().create_timer`, qui survit à l'écran), et le moindre
## tour rendu finit par le verdict de fin de combat, dont le panneau porte un rappel lié à un bouton. Libérer
## l'écran dans ces conditions fait tomber « Lambda capture at index 0 was freed », et l'erreur retombe sur l'ESSAI :
## la suite devenait rouge sans qu'aucun comportement du jeu soit en cause (mesuré : vert une fois sur deux, puis
## rouge trois fois sur trois selon le correctif).
## ⭐ CE QUI RESTE ICI EST DONC CE QUI EST SÛR, ET C'EST DÉJÀ LE CŒUR DU DÉFAUT : le catalogue dit ce qui bloque, la
## fiche le reconnaît ET DIT POURQUOI — les deux portes que la séquence ouvre et que le plateau n'ouvrait jamais.
## ⚠️ Le rendu lui-même (la phrase au journal, le clic attendu, le tour perdu) se vérifie EN JEU : un héros endormi.
func test_un_etat_qui_bloque_l_action_est_reconnu_par_la_fiche() -> void:
	var nom := "Un état qui bloque l'action est reconnu par la fiche, et il dit pourquoi"
	_debut(nom)

	# ⚠️ L'ÉTAT SE CHERCHE PAR SA PROPRIÉTÉ : c'est le catalogue qui dit lesquels bloquent l'action, jamais un nom
	# écrit ici (l'auteur renomme et rééquilibre ses données).
	var bloquants := Statuts.get_bloquants()
	_verifier(not bloquants.is_empty(), "Le catalogue a au moins un état qui bloque l'action")
	if bloquants.is_empty():
		_fin(nom)
		return
	var statut: Statut = bloquants[0]

	var heros := _un_heros("Alpha")
	_verifier(not heros.est_incapable_d_agir(), "Un héros sans état agit normalement (sinon l'essai ne prouve rien)")

	heros.appliquer_statut(statut.id, 5, "essai")
	_verifier(
		heros.est_incapable_d_agir(),
		"…et il ne peut plus agir dès qu'il porte « %s » (la porte que le plateau n'interrogeait pas)" % statut.nom
	)
	_verifier(
		heros.get_raison_blocage().contains(statut.nom),
		"…et la fiche dit POURQUOI : « %s »" % heros.get_raison_blocage()
	)

	_fin(nom)


## ⭐⭐⭐ LE BILAN D'UN POUVOIR DIT LE JET ET L'ÉLÉMENT (16 déc. 2026, retour de l'auteur : « sur les capacités
## j'aimerais avoir des détails dans le journal (on n'a aucun jet, sauvegarde, etc...) »).
##
## ⚠️⚠️ LE DÉFAUT, MESURÉ : le classeur d100 écrit LUI-MÊME la phrase du coup — « X subit N dégâts. » (voir
## `ActionsDeCombat.lancer_une_capacite`) : pas d'élément, pas de critique, pas de « raté », et RIEN DU TOUT quand le
## coup rate. C'est la seule phrase que le plateau lisait (`detail["phrases"]` en bloc, une par une) — d'où
## l'impression qu'aucun jet n'avait eu lieu.
##
## ⚠️ CE POINT N'A PAS DE REÇU ROUGE SUR L'ANCIEN CODE, ET JE LE DIS PLUTÔT QUE DE LE LAISSER CROIRE : la correction
## est un PORTAGE vers JournalDeCombat (le plateau bâtit ses bilans comme l'écran classique), et l'essai qui
## l'entourait était vert avant comme après — le défaut tenait au TEXTE des bilans, pas à leur présence. La mesure
## est écrite au-dessus, et l'essai ci-dessous verrouille désormais le résultat.
func test_le_bilan_d_un_pouvoir_dit_le_jet_et_l_element() -> void:
	var nom := "Le bilan d'un pouvoir dit l'élément et le critique, comme l'écran classique"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var cible: FicheEntite = ecran.equipe[1]

	# ⚠️ Un rapport de COUCHE, monté comme `ActionsDeCombat` le rend : c'est le RÉSULTAT (et l'élément) qui doit
	# parler — les phrases brutes, elles, ne disent ni l'un ni l'autre.
	var resultat := ResultatAttaque.new()
	resultat.issue = ResultatAttaque.Issue.CRITIQUE
	resultat.degats = 12
	var rapport := {
		"par_cible": [{
			"cible": cible,
			"resiste": false,
			"resultat": resultat,
			"element": GameConstants.TypeDegats.FEU,
			"lignes": [],
			"phrases": ["%s subit 12 dégâts." % cible.nom],
			"touche": true,
			"etat_pose": false,
		}],
	}
	var bilans := JournalDeCombat.bilans_de_capacite(
		JournalDeCombat.bilans_du_rapport(rapport, null, ecran._nom_colore)
	)
	var texte := "\n".join(bilans)
	_verifier(
		texte.contains("12 dégâts de feu"),
		"Le bilan dit les dégâts ET leur élément : obtenu « %s »" % texte
	)
	_verifier(texte.contains("CRITIQUE"), "…et le coup critique, comme l'autre écran : « %s »" % texte)
	_verifier(
		not texte.contains("subit"),
		"…et il ne reprend PAS la phrase brute de la couche (« subit ») : obtenu « %s »" % texte
	)

	ecran.queue_free()
	_fin(nom)


## ⭐⭐⭐ L'ATTAQUE ARMÉE D'UNE ARME À CÔNE (19 déc. 2026). Retour de l'auteur, après avoir essayé : « en mode
## tactique si j'utilise attaque cela touche une seule cible, en revanche si je l'utilise en mode objet j'ai bien
## un beau cône comme il faut … juste dommage que l'attaque normale se trouve sans cône ».
##
## CE QUI EST ÉPROUVÉ : le bouton « Attaquer » ARME la ZONE quand l'unité a une attaque de base de zone (le tir en
## cône d'une arme), et l'ORDINAIRE ne bouge pas quand elle n'en a pas. C'est la règle du moteur appliquée au
## bouton : une créature qui déclare une attaque de base frappe AVEC ELLE (voir FicheEntite.get_attaques_de_base).
##
## ⚠️ L'ARME DE L'ESSAI EST MONTÉE À LA MAIN, et c'est voulu : aucun identifiant du catalogue n'est écrit ici, donc
## l'auteur peut régler ses armes — les trois « pulse » comprises — sans faire tomber cet essai.
func test_l_attaque_d_une_arme_a_cone_se_vise_en_zone() -> void:
	var nom := "L'attaque d'une arme à cône se vise comme une zone, et l'ordinaire ne bouge pas"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	_verifier(ecran.unite_active == heros, "L'essai a bien le héros au tour")
	_verifier(not ecran.action_prise, "…et son action est libre")

	# 1. SANS ARME À CÔNE : le bouton arme le coup ordinaire, exactement comme avant.
	ecran._on_attaquer()
	_verifier(ecran.attaque_armee, "Sans attaque de base de zone, « Attaquer » arme le coup ordinaire")
	_verifier(ecran.pouvoir_choisi.is_empty(), "…et ne choisit aucun pouvoir")

	# 2. L'ARME À CÔNE : un pouvoir marqué `basic_attack`, de forme CONE — le montage des trois armes « pulse ».
	var cone := FicheCapacite.new()
	cone.nom = "Tir en cône de l'essai"
	cone.cost = GameConstants.AbilityCost.ATWILL
	cone.cible = GameConstants.Target.ENEMY_GROUP
	cone.basic_attack = true
	cone.forme_de_zone = GameConstants.FormeDeZone.CONE
	cone.taille_de_zone = 10
	cone.range_squares = 0

	var capacites: Array[FicheCapacite] = [cone]
	var regime: Array[String] = ["-1"]
	var arme := FicheItem.new()
	arme.nom = "Arme à cône de l'essai"
	arme.type = GameConstants.TypeItem.ARME
	arme.capacites_octroyees = capacites
	arme.power_use = regime
	for cle in heros.equipement.keys():
		if heros.equipement[cle] == null:
			arme.emplacement = cle
			break
	heros.equipement[arme.emplacement] = arme
	_verifier(
		arme.emplacement != GameConstants.SlotType.AUCUN,
		"L'arme de l'essai a trouvé un emplacement libre sur son porteur"
	)

	# 3. LE BOUTON ARME LA ZONE. ⚠️ On demande d'abord à quelle entrée le choix correspond : l'écran doit prendre
	# celle qui PORTE L'OBJET quand il en existe une — c'est celle du menu objets, celle que l'auteur a essayée.
	var entree_avec_objet := false
	for action in ActionsDeCombat.actions_possibles(heros):
		if action.get("capacite", null) == cone and action.get("objet", null) != null:
			entree_avec_objet = true

	ecran.action_prise = false
	ecran._on_attaquer()
	_egal(ecran.attaque_armee, false, "Avec une attaque de base de zone, le coup ordinaire n'est plus armé")
	var choisi: FicheCapacite = ecran.pouvoir_choisi.get("capacite", null)
	_verifier(choisi == cone, "…c'est la ZONE qui est armée (obtenu : %s)" % str(choisi))
	_verifier(
		ecran.cibles_possibles.is_empty(),
		"…et aucune créature n'est surlignée : c'est la CASE qui décide des cibles"
	)
	_verifier(
		ecran.label_aide.text.contains("CASE"),
		"La phrase annonce une case à viser : « %s »" % ecran.label_aide.text
	)
	_egal(
		ecran.pouvoir_choisi.get("objet", null) != null, entree_avec_objet,
		"L'entrée choisie est celle qui porte l'objet, quand il en existe une"
	)
	_verifier(
		ReglesTactiques.est_directionnelle(choisi.forme_de_zone),
		"Une attaque de base de zone est DIRECTIONNELLE : sa portée est sa taille, jamais un range_squares"
	)
	_egal(
		ReglesTactiques.portee_effective_d_une_capacite(choisi), cone.taille_de_zone,
		"…et elle porte exactement ce que la fiche déclare"
	)

	# 4. L'ACTION EST BIEN CELLE DU TOUR : sans zone, le même bouton rend la main au coup ordinaire — la
	#    vérification qui empêche de croire que le bouton a changé pour tout le monde.
	heros.equipement.erase(arme.emplacement)
	ecran.pouvoir_choisi = {}
	ecran._on_attaquer()
	_verifier(ecran.attaque_armee, "Arme retirée, « Attaquer » redevient le coup ordinaire")

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 40. LES EFFETS DE LA CASE OÙ L'ON S'ARRÊTE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE SOL PORTE SES EFFETS, ET LES REPREND (23 déc. 2026, ses mots : un « effet statique : effet appliqué
## à l'unité qui se tient sur la case », « à chaque tour : dégâts, soins », et « evenement pour un effet unique
## (première unité arrivée) »).
##
## ⚠️⚠️ CE QUE CET ESSAI ÉPROUVE EST LE PASSAGE COMPLET, DU PAS AU RETRAIT : le type de terrain est posé sur une
## case du plateau, le héros y MARCHE par la porte de la souris, et on regarde ce que le sol lui a fait — puis ce
## qu'il lui REPREND quand il s'en va, et ce qu'il refuse de refaire la deuxième fois.
## ⚠️ Le premier pas passe par le VRAI guichet (le bouton, puis le clic) ; les suivants appellent `_deplacer`
## directement, parce que la présentation (une image qui marche) n'est pas ce qu'on éprouve ici.
##
## ⚠️ LES TROIS EFFETS SONT MONTÉS ICI : aucun type du catalogue de l'auteur n'est ouvert, aucune formule
## d'équilibrage n'est recopiée. C'est la MÉCANIQUE qui est en jeu — poser, reprendre, une seule fois.
func test_le_sol_dune_case_donne_son_effet_et_le_reprend() -> void:
	var nom := "Le sol d'une case pose son effet, le reprend quand on part, et son événement ne sert qu'une fois"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var classe_posee: int = ecran.plateau.classe_de(heros)

	# 1. UNE CASE DE LA ZONE BLEUE DU HÉROS, autre que la sienne : c'est là que le marais sera peint, donc celle où
	#    il marchera.
	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var marais := Vector2i(-1, -1)
	for cle: Vector2i in ecran.positions_atteignables.keys():
		if cle != depart:
			marais = cle
			break
	_verifier(marais != Vector2i(-1, -1), "Le héros a une case bleue où aller, autre que la sienne")
	if marais == Vector2i(-1, -1):
		ecran.queue_free()
		_fin(nom)
		return

	# 2. LE TYPE EST PEINT SUR CETTE CASE : un effet qui DURE, un événement qui mord, et un effet de tour.
	#    ⚠️ Le statique s'écrit PERMANENT — sa fin, c'est la CASE, pas une durée (voir `FicheTypeDeTerrain`).
	var type_du_sol := FicheTypeDeTerrain.new()
	type_du_sol.id = "marais_de_l_essai"
	type_du_sol.nom = "Marais de l'essai"
	type_du_sol.effet_statique = [
		_un_effet_du_sol(GameConstants.Effect.BOOST, GameConstants.EffectDuration.PERMANENT, "2", GameConstants.EffectTarget.AC)
	] as Array[EffetCapacite]
	type_du_sol.a_chaque_tour = [
		_un_effet_du_sol(GameConstants.Effect.DAMAGE, GameConstants.EffectDuration.INSTANT, "1")
	] as Array[EffetCapacite]
	type_du_sol.evenement = [
		_un_effet_du_sol(GameConstants.Effect.DAMAGE, GameConstants.EffectDuration.INSTANT, "3")
	] as Array[EffetCapacite]
	ecran.plateau.types[marais] = type_du_sol

	var source := EffetsDuTerrain.source_de(ecran.plateau, marais)
	_verifier(not source.is_empty(), "La case de l'essai a un nom de source — sans lui, rien ne pourrait être repris")

	# 3. LE PREMIER PAS, PAR LE VRAI GUICHET : le bouton, puis le clic.
	var pv_avant: int = heros.pv_actuels
	ecran._on_se_deplacer()
	_clic(ecran, marais)

	_egal(ecran.plateau.origine_de(heros), marais, "Le héros est arrivé sur la case peinte")
	_verifier(
		_porte_un_etat_de(heros, source),
		"L'effet STATIQUE de la case est posé, et il porte le nom de sa source"
	)
	_verifier(
		heros.pv_actuels < pv_avant,
		"L'ÉVÉNEMENT a eu lieu à la PREMIÈRE unité arrivée (%d PV avant, %d après)" % [pv_avant, heros.pv_actuels]
	)
	var pv_apres_l_evenement: int = heros.pv_actuels

	# 4. ON REPART, ET LE SOL REPREND CE QU'IL AVAIT DONNÉ. ⚠️ C'est LA vérification qui compte le plus : sans elle,
	#    s'éloigner d'une colline garderait son bonus pour toujours.
	var ailleurs: Vector2i = _case_libre_voisine(ecran, heros)
	_verifier(ailleurs != Vector2i(-1, -1), "Le héros a une case libre à côté, pour repartir")
	if ailleurs == Vector2i(-1, -1):
		ecran.queue_free()
		_fin(nom)
		return
	ecran._deplacer(heros, ailleurs)
	_egal(ecran.plateau.origine_de(heros), ailleurs, "Le héros a quitté la case peinte")
	_verifier(
		not _porte_un_etat_de(heros, source),
		"…et le sol a REPRIS ce qu'il avait posé : plus rien ne le suit"
	)

	# 5. ⭐⭐⭐⭐⭐ ET L'ÉVÉNEMENT NE SE REJOUE PAS : on revient sur la case, elle repose son effet statique, et son
	#    événement — celui de la PREMIÈRE unité — reste muet.
	ecran._deplacer(heros, marais)
	_egal(ecran.plateau.origine_de(heros), marais, "Le héros est revenu sur la case peinte")
	_egal(
		heros.pv_actuels, pv_apres_l_evenement,
		"Revenir sur la case ne rejoue PAS son événement : il est unique"
	)
	_verifier(_porte_un_etat_de(heros, source), "…mais son effet statique, lui, se repose à l'arrivée")

	# ⭐⭐⭐ ET LE DÉBUT DU TOUR FAIT PARLER LA CASE (des dégâts, des soins, ses mots). ⚠️ On appelle la RÈGLE
	# directement : le passage de l'écran attend chaque phrase (c'est une présentation), et c'est la règle qu'on
	# mesure ici.
	var avant_le_tour: int = heros.pv_actuels
	ecran.effets_du_terrain.effets_du_tour(heros, ecran.plateau, ecran.regles)
	_verifier(
		heros.pv_actuels < avant_le_tour,
		"Au début d'un tour passé là, la case fait ce qu'elle a à faire (%d PV avant, %d après)" % [
			avant_le_tour, heros.pv_actuels
		]
	)

	# 6. ⚠️⚠️ ET LA CLASSE DU COMBATTANT SURVIT AUX PAS : le plateau ne la connaît que parce qu'on la lui repose avec
	#    le corps, donc un pas qui l'oublierait ferait d'un elfe un monstre anonyme dès son premier déplacement — et
	#    une case réservée aux elfes se refermerait derrière lui.
	_egal(
		ecran.plateau.classe_de(heros), classe_posee,
		"Après avoir marché, le combattant porte toujours la classe qu'on lui avait posée"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 41. UN OBJET TROUVÉ SUR UNE CASE — ET LA PLACE QU'IL FAUT LUI FAIRE
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'OBJET D'UNE CASE (23 déc. 2026, sa demande : « un effet pourrait-il faire "gagner" ou "prendre" un
## objet (FicheItem) ? » → oui, et voici le chemin entier).
##
## ⚠️⚠️ TROIS CHOSES SONT ÉPROUVÉES ICI, ET CE SONT CELLES QUI COMPTENT : l'objet entre DANS LE SAC et jamais
## équipé (« l'objet va dans le sac (jamais équipé automatiquement) », ses mots) ; il en entre une COPIE, jamais
## la ressource du catalogue ; et quand il n'y a plus de place, la règle le DIT au lieu de faire disparaître
## l'objet — c'est ce « dit » qui permet ensuite de proposer de jeter quelque chose.
##
## ⚠️ L'OBJET DE L'ESSAI EST MONTÉ ICI : aucun objet du catalogue de l'auteur n'est ouvert.
func test_un_objet_de_case_entre_dans_le_sac_et_la_place_se_demande() -> void:
	var nom := "Un objet trouvé entre dans le sac — et quand il n'y a plus de place, la question se pose"
	_debut(nom)

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var la_case := Vector2i(-1, -1)
	for cle: Vector2i in ecran.positions_atteignables.keys():
		if cle != depart:
			la_case = cle
			break
	_verifier(la_case != Vector2i(-1, -1), "Le héros a une case bleue où aller, autre que la sienne")
	if la_case == Vector2i(-1, -1):
		ecran.queue_free()
		_fin(nom)
		return

	var tresor := FicheItem.new()
	tresor.id = "tresor_de_l_essai"
	tresor.nom = "Le trésor de l'essai"
	var l_effet := _un_effet_du_sol(GameConstants.Effect.OBJET, GameConstants.EffectDuration.INSTANT, "0")
	l_effet.objet = tresor
	var type_du_sol := FicheTypeDeTerrain.new()
	type_du_sol.id = "cache_de_l_essai"
	type_du_sol.nom = "Cache de l'essai"
	type_du_sol.evenement = [l_effet] as Array[EffetCapacite]
	# ⭐⭐⭐⭐ ET UN SCRIPT D'ÉVÉNEMENT SUR LA MÊME CASE, POUR PROUVER L'ORDRE (sa consigne : « on joue toujours le
	# script avant les eventuels "effets" de la case »). ⚠️ Le moteur ne connaît encore aucun patron (c'est la
	# vérité du projet) : l'écran l'annonce donc au journal, et c'est CETTE phrase qui doit précéder celle de l'objet.
	type_du_sol.script_d_evenement = "SC_essai_introuvable"
	ecran.plateau.types[la_case] = type_du_sol

	# 1. LE SAC EST VIDE : il n'y a pas de place à faire, donc aucune fenêtre ne s'ouvre — et tout reste synchrone.
	_verifier(Charge.peut_recevoir(heros, tresor), "Le héros a la place de prendre l'objet")
	var sac_avant: int = heros.inventaire.size()
	ecran._on_se_deplacer()
	_clic(ecran, la_case)

	_egal(ecran.plateau.origine_de(heros), la_case, "Le héros est arrivé sur la case")
	_egal(heros.inventaire.size(), sac_avant + 1, "L'objet de la case est entré dans le sac")
	if heros.inventaire.size() == sac_avant + 1:
		var trouve: FicheItem = heros.inventaire[sac_avant]
		_egal(trouve.id, tresor.id, "…et c'est bien l'objet de la case")
		_verifier(trouve != tresor, "…mais une COPIE : la fiche du catalogue n'est pas dans le sac")
		_verifier(not heros.est_equipe(trouve), "…et il n'est PAS équipé (la règle de l'auteur)")

	# ⭐⭐⭐⭐⭐ L'ORDRE, MESURÉ AU JOURNAL : la phrase du SCRIPT vient avant celle de l'objet. C'est la seule façon
	# d'éprouver « le script d'abord » sans écrire un patron pour l'essai.
	var journal: String = str(ecran.label_journal.text)
	var rang_du_script: int = journal.find("ne connaît pas encore")
	var rang_de_l_objet: int = journal.find(tresor.nom)
	_verifier(rang_du_script >= 0, "L'écran annonce le script inconnu de la case : journal = « %s »" % journal)
	_verifier(rang_de_l_objet >= 0, "…et il annonce l'objet trouvé : journal = « %s »" % journal)
	if rang_du_script >= 0 and rang_de_l_objet >= 0:
		_verifier(
			rang_du_script < rang_de_l_objet,
			"LE SCRIPT PASSE AVANT LES EFFETS (script à %d, objet à %d)" % [rang_du_script, rang_de_l_objet]
		)

	# 2. LE SAC PLEIN — la vraie question de l'auteur. ⚠️ On passe au système SRPG le temps de la mesure : c'est le
	#    seul dont la limite est un NOMBRE d'objets (INVENTAIRE_MAX_SRPG) — les deux autres pèsent au kilo et ne
	#    refusent rien tant qu'on n'est pas surchargé. La constante se LIT, elle ne s'écrit pas ici. On rétablit
	#    aussitôt : c'est le système de la partie qui joue, pas celui de l'essai.
	var systeme_du_jeu: int = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	while Charge.a_de_la_place_pour(heros):
		var bouchon := FicheItem.new()
		bouchon.id = "bouchon_de_l_essai"
		bouchon.nom = "Bouchon"
		heros.recevoir_item(bouchon)
	_verifier(
		not Charge.peut_recevoir(heros, tresor),
		"Le sac plein refuse l'objet : c'est là que la question peut se poser"
	)

	# ⭐⭐⭐⭐⭐ ET LA RÈGLE LE DIT, ELLE, SANS FENÊTRE : c'est la phrase qui reste quand personne n'a demandé au
	# joueur (un sort, un autel, un événement de route) — l'objet est laissé sur la case, jamais perdu en silence.
	var phrases: Array[String] = ecran.effets_du_terrain.appliquer_l_evenement(heros, ecran.plateau, ecran.regles)
	_verifier(
		"".join(phrases).contains("plus de place"),
		"La règle annonce honnêtement qu'il n'y a plus de place : %s" % str(phrases)
	)

	# ⭐⭐ CE QUE LA FENÊTRE PROPOSERAIT, ET LA RÉPONSE DU JOUEUR. ⚠️ On éprouve la LISTE et la CONSÉQUENCE, pas
	# l'affichage : un menu ne s'ouvre pas dans un essai sans écran, et c'est le choix qui compte.
	var cle := FicheItem.new()
	cle.id = "cle_de_l_essai"
	cle.nom = "Clé de l'essai"
	cle.droppable = false
	heros.recevoir_item(cle)
	var jetables: Array[FicheItem] = ecran._les_objets_jetables(heros)
	_verifier(not jetables.has(cle), "Un objet qui ne se jette pas n'est jamais proposé")
	_egal(
		jetables.size(), heros.inventaire.size() - 1,
		"…et tout le reste du sac l'est (chaque objet jetable est proposé)"
	)
	# ⚠️ ET LA VRAIE QUESTION PASSE PAR `_proposer_de_jeter` : c'est ELLE qui dresse la liste et retient à qui
	# l'on demande. On l'appelle donc vraiment (elle s'arrête sur l'attente de la fenêtre, qui ne s'ouvre pas dans
	# un essai), puis on répond comme le ferait le menu.
	var sac_plein: int = heros.inventaire.size()
	ecran._proposer_de_jeter(heros, tresor)
	ecran._on_objet_a_jeter(-1)
	_egal(heros.inventaire.size(), sac_plein, "« Renoncer » ne jette rien : l'objet restera où il est")
	ecran._on_objet_a_jeter(0)
	_egal(heros.inventaire.size(), sac_plein - 1, "Choisir un objet le sort du sac — et un seul")
	# ⚠️ UNE FOIS NE SUFFIT PAS ICI : le sac était rempli JUSQU'À LA LIMITE, et l'essai y a ajouté un objet non
	# jetable pour éprouver le filtre. Il faut donc une SECONDE question pour repasser vraiment sous la limite —
	# et c'est la question qui redresse la liste, exactement comme le fait le menu rouvert.
	ecran._proposer_de_jeter(heros, tresor)
	ecran._on_objet_a_jeter(0)
	_verifier(
		Charge.peut_recevoir(heros, tresor),
		"…et l'objet trouvé a désormais sa place : c'est tout l'intérêt de la question"
	)
	GameState.systeme_de_regles = systeme_du_jeu

	ecran.queue_free()
	_fin(nom)


## ⭐ L'UNITÉ PORTE-T-ELLE un état venu de cette source ? C'est très exactement la question que
## `retirer_etats_de_source` pose au nom (voir `FicheEntite`), et on la pose sur les entrées BRUTES — donc sans
## passer par la mécanique qu'on éprouve.
func _porte_un_etat_de(unite: FicheEntite, source: String) -> bool:
	for etat in unite.etats_actifs:
		if str(etat.get("nom", "")) == source:
			return true
	return false


## UN EFFET MONTÉ ICI : son type, sa durée, sa formule et sa cible. ⚠️ Aucune valeur d'équilibrage du jeu n'est
## recopiée : l'essai mesure un mécanisme, pas un barème.
func _un_effet_du_sol(
	type_effet: GameConstants.Effect,
	duree: int,
	formule: String,
	cible: GameConstants.EffectTarget = GameConstants.EffectTarget.HP
) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = cible
	effet.formule = formule
	effet.duree_type = duree
	return effet
