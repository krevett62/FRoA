extends Node

## ⭐⭐⭐ LA POSTURE D'UNE CRÉATURE SUR LE PLATEAU (demande de l'auteur, 16 déc. 2026 : « ajouter au poids
## des pouvoirs leur portée et leur zone dans l'analyse que la créature va en faire »).
##
## ⚠️⚠️ CE QUE CE FICHIER ÉPROUVE, ET RIEN DE PLUS :
##   • c'est le POIDS qui tranche, jamais le NOMBRE de capacités (trois attaques de contact à poids 1 comptent
##     moins qu'UN sort à distance à poids 30) ;
##   • le seuil est un vrai seuil : il se lit sur `SEUIL_DE_MAJORITE`, et de part et d'autre la créature est
##     HYBRIDE — les trois postures de l'auteur (17 déc. 2026 : corps à corps, ranged, hybride) ;
##   • ce que chaque posture VEUT, quand elle se place : le corps à corps se rapproche, le ranged reste le plus
##     loin possible, l'hybride ne recule pas (c'est son PLACEMENT qui le distingue, pas sa distance) ;
##   • la PORTÉE seule parle : une zone à portée 0 est du corps à corps, et une capacité dont l'auteur n'a rien
##     renseigné (range_squares = 0) compte comme du contact — c'est ce qu'il a annoncé.
##
## ⚠️ IL NE LIT AUCUNE DONNÉE DE L'AUTEUR : il monte ses poids lui-même (`posture_des_poids`), et il monte ses
## capacités (`FicheCapacite.new()`) pour les questions de portée. Aucun catalogue, aucun .tres.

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


## Une capacité avec sa portée en cases, et rien d'autre.
func _capacite(range_squares: int) -> FicheCapacite:
	var capacite := FicheCapacite.new()
	capacite.range_squares = range_squares
	return capacite


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ LE CŒUR DE LA RÈGLE DE L'AUTEUR : le POIDS, pas le nombre. Trois attaques de contact (poids 1 chacune)
## contre UN seul sort à distance (poids 30) : c'est une LANCEUSE, et c'est le poids qui le dit.
func test_le_poids_compte_plus_que_le_nombre() -> void:
	_debut("le poids compte plus que le nombre")
	_egal(PosturesDeCombat.posture_des_poids(3.0, 30.0), PosturesDeCombat.Posture.A_DISTANCE,
		"trois poids 1 au contact contre un poids 30 à distance : elle reste à distance")
	_egal(PosturesDeCombat.posture_des_poids(30.0, 3.0), PosturesDeCombat.Posture.AU_CORPS,
		"…et l'inverse la met au corps à corps")
	_fin("le poids compte plus que le nombre")


## ⭐⭐ LES TROIS POSTURES, ET LEURS BORDS. Le seuil est un vrai seuil : à 74 % de contact on est encore
## MÉLANGÉ, à 75 % on est au corps à corps (et symétriquement de l'autre côté).
func test_les_trois_postures_et_leurs_bords() -> void:
	_debut("les trois postures et leurs bords")
	var seuil := PosturesDeCombat.SEUIL_DE_MAJORITE
	# ⚠️ LE SEUIL EST ATTEINT, PAS DÉPASSÉ : à exactement 75 % de poids d'un côté, c'est ce côté qui l'emporte
	# (le code teste « part_contact >= seuil » puis « part_contact <= 100 - seuil »). Les DEUX bords sont donc
	# épinglés ici, à un cheveu près.
	_egal(PosturesDeCombat.posture_des_poids(100.0 - seuil, seuil), PosturesDeCombat.Posture.A_DISTANCE,
		"pile au seuil (%.0f %% de distance), elle est à distance" % seuil)
	_egal(PosturesDeCombat.posture_des_poids(100.0 - seuil + 0.1, seuil - 0.1),
		PosturesDeCombat.Posture.HYBRIDE,
		"un cheveu en deçà du seuil, elle est hybride")
	_egal(PosturesDeCombat.posture_des_poids(seuil, 100.0 - seuil), PosturesDeCombat.Posture.AU_CORPS,
		"pile au seuil de l'autre côté, au corps à corps")
	_egal(PosturesDeCombat.posture_des_poids(0.0, 100.0), PosturesDeCombat.Posture.A_DISTANCE,
		"que du poids à distance : à distance")
	_egal(PosturesDeCombat.posture_des_poids(100.0, 0.0), PosturesDeCombat.Posture.AU_CORPS,
		"que du poids au contact : au corps à corps")
	_egal(PosturesDeCombat.posture_des_poids(0.0, 0.0), PosturesDeCombat.Posture.AU_CORPS,
		"aucun poids : au corps à corps (elle n'a que ses mains)")
	_fin("les trois postures et leurs bords")


## ⭐⭐⭐ CE QUE CHAQUE POSTURE VEUT, QUAND ELLE SE PLACE (règle de l'auteur, 17 déc. 2026) :
##   • CORPS À CORPS : « la créature cherche toujours à se rapprocher de ses cibles » ⇒ une case ;
##   • RANGED : « la créature reste le plus loin possible de ses cibles » ⇒ la PLUS GRANDE portée qu'elle sait
##     utiliser, jamais la plus petite ;
##   • HYBRIDE : « elle ne cherche pas forcément à reculer » ⇒ une case aussi, et c'est son PLACEMENT qui la
##     distingue (`IaTactique.case_qui_couvre_le_plus`, éprouvé dans test_combat_tactical).
func test_ce_que_chaque_posture_veut() -> void:
	_debut("ce que chaque posture veut")
	var portees: Array[int] = [3, 7]
	_egal(PosturesDeCombat.portee_voulue_des_portees(PosturesDeCombat.Posture.AU_CORPS, portees), 1,
		"au corps à corps, elle vient à la case voisine")
	_egal(PosturesDeCombat.portee_voulue_des_portees(PosturesDeCombat.Posture.HYBRIDE, portees), 1,
		"hybride : elle ne recule pas — elle se place pour couvrir, ce qui est une autre règle")
	_egal(PosturesDeCombat.portee_voulue_des_portees(PosturesDeCombat.Posture.A_DISTANCE, portees), 7,
		"ranged : le PLUS LOIN possible, donc sa plus grande portée (7), pas la plus petite (3)")
	# ⚠️⚠️ LE RANGED VOULAIT LA PLUS PETITE (3) JUSQU'AU 17 DÉC. 2026 — « assez loin pour porter sans se coller » —
	# c'est-à-dire l'exact contraire de ce que l'auteur demande. Le cas est donc épinglé DEUX fois : ici la valeur
	# attendue, et juste après l'inégalité qui dit le sens de la règle.
	_verifier(
		PosturesDeCombat.portee_voulue_des_portees(PosturesDeCombat.Posture.A_DISTANCE, portees)
			> PosturesDeCombat.portee_voulue_des_portees(PosturesDeCombat.Posture.AU_CORPS, portees),
		"et elle tient plus loin que le corps à corps"
	)
	_egal(PosturesDeCombat.portee_voulue_des_portees(PosturesDeCombat.Posture.A_DISTANCE, [] as Array[int]), 2,
		"sans aucune portée déclarée, un lanceur ne se met pas DANS la case voisine : deux cases")
	_egal(PosturesDeCombat.portee_voulue_des_portees(PosturesDeCombat.Posture.A_DISTANCE, [2] as Array[int]), 2,
		"sa plus petite portée utile reste tenue telle quelle quand c'est la seule")
	_fin("ce que chaque posture veut")


## ⭐⭐⭐ LA PORTÉE SEULE PARLE, JAMAIS LA FORME : une zone dont la portée de lancement est 0 (un cône qui part
## du monstre) est une attaque de CONTACT, et une capacité non renseignée (range_squares = 0) aussi.
func test_la_portee_seule_parle() -> void:
	_debut("la portée seule parle")
	_verifier(not PosturesDeCombat.est_a_distance(_capacite(0)),
		"une capacité non renseignée compte comme du contact")
	_verifier(not PosturesDeCombat.est_a_distance(_capacite(1)),
		"la case voisine, c'est encore le contact")
	_verifier(PosturesDeCombat.est_a_distance(_capacite(2)),
		"deux cases : c'est déjà de la distance")
	_egal(PosturesDeCombat.portee_en_cases(_capacite(0)), 1, "non renseignée : une case, donc le contact")
	_egal(PosturesDeCombat.portee_en_cases(_capacite(6)), 6, "renseignée : sa vraie portée")
	_fin("la portée seule parle")
