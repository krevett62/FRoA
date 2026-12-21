extends Node

## ⭐⭐⭐ LE PONT CARTE → MISSION (21 déc. 2026) : ce qu'une carte PEINTE apporte à l'écran du plateau.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI, ET C'EST LE DÉFAUT QUE L'AUTEUR A VU : une carte qui peint une ZONE DE DÉPLOIEMENT
## sous son équipe voit cette zone devenir les places de la troupe — et NON « une case par unité ». Mesuré chez lui :
## trois cases pour trois héros, toutes occupées par eux, donc une zone cachée sous les sprites et plus rien qui bouge.
##
## ⚠️ LA CARTE EST MONTÉE ICI, EN CODE, JAMAIS LUE DANS LES RESSOURCES DE L'AUTEUR : ses fichiers ne sont pas des
## données de test, et ils ne bougent pas d'un octet. Et elle est lue HORS DE L'ARBRE, exactement comme le fait le jeu
## (voir `CarteStrategique._lire` — c'est sa raison d'être, et c'est ce qui rend l'essai possible sans scène).

var echecs: Array[String] = []

## La taille de case de tous les jeux du projet (voir CarteStrategique.TAILLE_DE_CASE_PAR_DEFAUT).
const COTE: int = 16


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


# ==============================================================================
# LA CARTE MONTÉE À LA MAIN
# ==============================================================================

## ⚠️⚠️ LES POSITIONS SONT EN PIXELS, COMME DANS L'ÉDITEUR : le coin d'une case est « x · 16 », et une unité se pose au
## CENTRE de la sienne (+8) — c'est la règle que `CarteStrategique._la_case_de` lit (`floori`, jamais un arrondi).
func _une_carte(avec_zone: bool, slots: int = 3) -> Node2D:
	var racine := Node2D.new()
	var equipe := EquipeDeNiveau.new()
	racine.add_child(equipe)

	if avec_zone:
		var zone := ZoneDeDeploiement.new()
		zone.taille_en_cases = Vector2i(3, 2)
		zone.position = Vector2(COTE * 2, COTE * 3)
		equipe.add_child(zone)

	for i in range(slots):
		var unite := UniteStrategique.new()
		unite.position = Vector2(COTE * 6, COTE * (2 + i)) + Vector2(COTE, COTE) / 2.0
		equipe.add_child(unite)
	return racine


## Les cases d'un rectangle peint : « coin » puis sa taille, dans l'ordre de lecture du projet (lignes, puis colonnes).
func _les_cases_de(coin: Vector2i, taille: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for y in range(taille.y):
		for x in range(taille.x):
			liste.append(coin + Vector2i(x, y))
	return liste


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT DE L'AUTEUR, VERROUILLÉ (21 déc. 2026 : « je n'ai toujours aucune zone de déploiement qui apparaît sur
## ma carte »). Sa carte peint sa zone SOUS le nœud « Equipe » — la place que la classe `ZoneDeDeploiement` lui donne —
## et cette zone doit devenir les places de la troupe, telles quelles.
func test_la_zone_peinte_devient_la_zone_du_joueur() -> void:
	_debut("la zone peinte devient la zone du joueur, et les places restent celles des slots")

	var carte := _une_carte(true)
	var mission: FicheMission = CarteStrategique._lire(carte)
	# ⚠️⚠️ ON LIBÈRE LA CARTE MONTÉE, ET C'EST OBLIGATOIRE : cette lecture se fait HORS DE L'ARBRE (c'est sa règle),
	# donc personne d'autre ne la libérera — et un essai qui laisse ses nœuds derrière lui fait échouer le lanceur en
	# fin de parcours (« N resources still in use at exit »), ce qui se lit comme un rouge alors que tout est vert.
	carte.free()
	_verifier(mission != null, "La carte se lit")
	if mission == null:
		_fin("la zone peinte devient la zone du joueur, et les places restent celles des slots")
		return

	# ⚠️⚠️ LA ZONE, ET RIEN QU'ELLE : les six cases du rectangle peint (la zone commence à la case (2, 3) et fait 3 × 2).
	var attendues := _les_cases_de(Vector2i(2, 3), Vector2i(3, 2))
	_egal(
		mission.zone_de_la_troupe.size(), attendues.size(),
		"la zone donne TOUTES ses cases, pas une par unité"
	)
	for case_visee in attendues:
		_verifier(
			mission.zone_de_la_troupe.has(case_visee),
			"la case %s de la zone est une place du joueur" % str(case_visee)
		)

	# ⭐⭐⭐ ET LES PLACES, ELLES, RESTENT CELLES DES SLOTS (21 déc. 2026) : c'est D'OÙ LA TROUPE PART, et c'est une autre
	# question que celle de la zone. ⚠️⚠️ Les confondre a donné les deux défauts successifs de l'auteur : sa zone cachée
	# sous ses sprites, puis ses unités posées n'importe où au lieu de leurs trois points.
	var attendues_des_slots := _les_cases_de(Vector2i(6, 2), Vector2i(1, 3))
	_egal(
		mission.cases_de_la_troupe.size(), attendues_des_slots.size(),
		"une place par slot, comme avant : la zone ne les remplace pas"
	)
	for case_du_slot in attendues_des_slots:
		_verifier(
			mission.cases_de_la_troupe.has(case_du_slot),
			"la case %s du slot est une place de départ" % str(case_du_slot)
		)

	_fin("la zone peinte devient la zone du joueur, et les places restent celles des slots")


## ⚠️⚠️ LE REPLI D'HIER GARDE SA PLACE, ET SA RAISON : une carte SANS zone peinte se joue comme avant — « selon le
## positionnement des nodes unite1, unite2, etc. », une case par unité. C'est la seule chose que cette lecture faisait
## jusqu'au 21 déc. 2026, et une carte de l'auteur qui ne peint pas de zone ne doit rien voir changer.
func test_sans_zone_peinte_les_places_restent_la_pre_disposition() -> void:
	_debut("sans zone peinte, les places restent celles des slots")

	var carte := _une_carte(false)
	var mission: FicheMission = CarteStrategique._lire(carte)
	carte.free()
	_verifier(mission != null, "La carte se lit")
	if mission == null:
		_fin("sans zone peinte, les places restent celles des slots")
		return

	_egal(mission.cases_de_la_troupe.size(), 3, "une place par slot, comme avant")
	for case_du_slot in _les_cases_de(Vector2i(6, 2), Vector2i(1, 3)):
		_verifier(
			mission.cases_de_la_troupe.has(case_du_slot),
			"la case %s du slot est une place" % str(case_du_slot)
		)

	_fin("sans zone peinte, les places restent celles des slots")


## ⭐⭐ LE CAMPEMENT DÉCIDE, ET C'EST LA MÊME RÈGLE DES DEUX CÔTÉS : sous l'équipe, c'est le joueur ; ailleurs, c'est
## l'adversaire (voir `_ramasser_les_zones`). La carte de l'auteur a exactement ces deux zones-là, et aucune ne doit
## déborder sur l'autre.
func test_les_deux_zones_ne_se_melangent_pas() -> void:
	_debut("la zone du joueur n'est pas celle d'en face")

	var racine := _une_carte(true)
	# Une zone DU CAMP D'EN FACE, posée ailleurs que sous l'équipe — la carte de l'auteur a exactement ça.
	var ennemis := Node2D.new()
	racine.add_child(ennemis)
	var zone_ennemie := ZoneDeDeploiement.new()
	zone_ennemie.taille_en_cases = Vector2i(2, 2)
	zone_ennemie.position = Vector2(COTE * 10, COTE * 10)
	ennemis.add_child(zone_ennemie)

	var mission: FicheMission = CarteStrategique._lire(racine)
	racine.free()
	_verifier(mission != null, "La carte se lit")
	if mission == null:
		_fin("la zone du joueur n'est pas celle d'en face")
		return

	for case_visee in mission.cases_des_ennemis:
		_verifier(
			not mission.zone_de_la_troupe.has(case_visee),
			"la case %s d'en face n'est pas une place du joueur" % str(case_visee)
		)
	for case_visee in mission.zone_de_la_troupe:
		_verifier(
			not mission.cases_des_ennemis.has(case_visee),
			"la case %s du joueur n'est pas d'en face" % str(case_visee)
		)
	_egal(
		mission.cases_des_ennemis.size(), 4,
		"la zone d'en face donne ses quatre cases"
	)
	_egal(
		mission.zone_de_la_troupe.size(), 6,
		"…et celle du joueur, ses six"
	)

	_fin("la zone du joueur n'est pas celle d'en face")
