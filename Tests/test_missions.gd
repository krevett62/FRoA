extends Node

## ⭐⭐⭐ LA MISSION (21 déc. 2026) : ce qu'elle apporte à l'écran du plateau, et RIEN de plus.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI : une mission est un objet de DONNÉES — elle dit qui se bat, où, et pour quoi —
## et elle ne contient aucune règle. L'essai monte donc SES missions (`FicheMission.new()`) et ne lit aucun .tres :
## les fichiers de l'auteur ne sont pas des données de test, et ils ne bougent pas d'un octet.
##
## ⚠️ ET IL VÉRIFIE LE ZÉRO DU PROJET : une mission VIDE est une mission jouable (plateau par défaut, camps vides),
## parce qu'un champ muet ne doit jamais empêcher un combat de se jouer — c'est la règle des terrains, des étages
## et des régions, et une mission n'a pas à être mieux lotie qu'eux.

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


## UN GROUPE À LA FORME DE TOUT LE JEU — celle d'une rencontre de table, plus le plan quand on en donne un.
## ⚠️ On n'écrit jamais « 3 » ni « CLOSE » : le nombre et la distance sont ceux qu'on passe, et l'essai les relit.
func _un_groupe_montre(quantite: int, positions: Array = []) -> Dictionary:
	var fiche := FicheEntite.new()
	fiche.nom = "Unité d'essai"
	return {
		"fiche": fiche,
		"quantite": quantite,
		"distance": GameConstants.Distance.CLOSE,
		"positions": positions,
	}


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ LE ZÉRO DU PROJET : une mission qui ne dit RIEN est une mission jouable. Elle n'a pas de carte (le plateau
## prendra la taille d'arène du jeu), pas un camp, pas un objectif nommé — et rien de tout cela n'est une erreur.
func test_une_mission_vide_se_joue() -> void:
	_debut("une mission qui ne dit rien est jouable")
	var mission := FicheMission.new()

	_egal(mission.id, "", "une mission neuve ne se nomme pas")
	_egal(mission.terrain, null, "…et n'apporte aucune carte")
	_egal(mission.creer_plateau(), null, "…donc elle n'en fabrique aucune : c'est l'écran qui décide du plateau")
	_egal(mission.unites.size(), 0, "…et elle n'aligne aucune unité")
	_egal(mission.ennemis.size(), 0, "…ni aucun adversaire")
	_egal(
		mission.objectif, GameConstants.ObjectifDeMission.BALAYER,
		"…et son objectif est celui que le moteur sait juger"
	)
	# ⭐⭐ ET LA TROUPE DE LA PARTIE EST LÀ PAR DÉFAUT : c'est la campagne, où les personnages qu'on a formés SONT
	# l'armée. Une mission d'essai qui ne veut pas d'elle le dit explicitement.
	_verifier(mission.la_troupe_participe, "la troupe de la partie participe par défaut")
	_egal(FicheMission.compter_les_creatures(mission.unites), 0, "et rien n'est compté quand il n'y a personne")
	_fin("une mission qui ne dit rien est jouable")


## ⭐⭐⭐ OÙ CHACUN SE TIENT : c'est LA clé qui donne les deux façons de l'auteur — « soit une zone déterminée, soit un
## placement déjà manuel (pour les ennemis) sur des points de la map ».
##
## ⚠️⚠️ VIDE VEUT DIRE « JE NE DIS RIEN » (le déploiement par zone s'applique), et une position d'un autre type
## qu'une case est IGNORÉE : un plan d'auteur mal recopié ne doit pas faire tomber un combat.
func test_la_mission_dit_ou_chacun_se_tient() -> void:
	_debut("la mission dit où chacun se tient, et se taire est permis")
	var sans_plan := _un_groupe_montre(3)
	_egal(
		FicheMission.positions_du_groupe(sans_plan).size(), 0,
		"sans plan, la mission ne dit rien : le déploiement par zone s'appliquera"
	)

	var avec_plan := _un_groupe_montre(2, [Vector2i(1, 1), Vector2i(4, 6)])
	var positions := FicheMission.positions_du_groupe(avec_plan)
	_egal(positions.size(), 2, "un plan fourni est lu, case par case")
	_egal(positions[0], Vector2i(1, 1), "…dans l'ordre : la première créature sur la première case")
	_egal(positions[1], Vector2i(4, 6), "…et la seconde sur la seconde")

	# ⚠️ Un plan abîmé (une valeur qui n'est pas une case) se trie au lieu de tomber : les vraies cases sont gardées.
	var abime := _un_groupe_montre(2, [Vector2i(2, 2), "patatra", 3])
	_egal(
		FicheMission.positions_du_groupe(abime).size(), 1,
		"une position d'un autre type est ignorée, pas fatale"
	)
	_egal(FicheMission.positions_du_groupe({}).size(), 0, "…et un groupe sans clé du tout ne dit rien non plus")

	# ⭐ LE PLAN PAR GROUPE, DANS L'ORDRE : c'est ce dont un déploiement a besoin, un plan par groupe.
	var plans := FicheMission.positions_des_groupes([avec_plan, sans_plan, abime])
	_egal(plans.size(), 3, "un plan par groupe")
	_egal((plans[0] as Array).size(), 2, "…le premier a le sien")
	_egal((plans[1] as Array).size(), 0, "…le second se tait")
	_egal((plans[2] as Array).size(), 1, "…le troisième garde ce qu'il a de lisible")
	_fin("la mission dit où chacun se tient, et se taire est permis")


## ⭐⭐⭐ LA CARTE DE LA MISSION : elle se règle comme une SALLE — c'est le même `FicheTerrainCombat`, donc le même
## chemin de fabrication (`creer_plateau`). Une mission dessine donc son champ de bataille sans que l'écran de
## combat ait une ligne de plus.
func test_la_carte_de_la_mission_fait_son_plateau() -> void:
	_debut("la carte de la mission fabrique son plateau, comme une salle")
	var terrain := FicheTerrainCombat.new()
	terrain.id = "champ_d_essai"
	terrain.largeur = 9
	terrain.hauteur = 7
	var mur := Vector2i(4, 3)
	terrain.murs = [mur] as Array[Vector2i]
	terrain.couts = { Vector2i(1, 1): 2 }

	var mission := FicheMission.new()
	mission.terrain = terrain
	var plateau: PlateauTactique = mission.creer_plateau()
	_verifier(plateau != null, "la mission fabrique bien un plateau")
	_egal(plateau.largeur, 9, "…de la largeur de sa carte")
	_egal(plateau.hauteur, 7, "…et de sa hauteur")
	_verifier(plateau.est_obstacle(mur), "…avec son mur, qui arrête les corps")
	_egal(plateau.cout_de(Vector2i(1, 1)), 2, "…et son terrain difficile, qui se paie")

	# ⚠️ UNE CARTE MUETTE (des dimensions à zéro) PREND LA TAILLE D'ARÈNE DU JEU : c'est le zéro du projet, et il est
	# lu ici sur la CONSTANTE — jamais recopié, elle est amenée à changer.
	var muette := FicheMission.new()
	muette.terrain = FicheTerrainCombat.new()
	var ouverte: PlateauTactique = muette.creer_plateau()
	_egal(
		ouverte.largeur, GameConstants.LARGEUR_ARENE_PAR_DEFAUT,
		"une carte sans dimensions prend la taille d'arène du jeu"
	)
	_verifier(ouverte.hauteur > 0, "…et une hauteur, elle aussi")
	_fin("la carte de la mission fabrique son plateau, comme une salle")


## ⭐⭐ COMBIEN DE CRÉATURES UNE MISSION ALIGNE : c'est le nombre dont un déploiement doit avoir la place, et c'est LA
## question de l'auteur (« pas de limites au nombre d'unités par camp »). On lit `quantite`, la clé de toutes les
## rencontres du jeu.
func test_la_mission_compte_son_monde() -> void:
	_debut("la mission compte son monde, camp par camp")
	var mission := FicheMission.new()
	mission.unites = [_un_groupe_montre(4), _un_groupe_montre(3)]
	mission.ennemis = [_un_groupe_montre(6)]
	_egal(FicheMission.compter_les_creatures(mission.unites), 7, "sept unités d'un côté")
	_egal(FicheMission.compter_les_creatures(mission.ennemis), 6, "…et six de l'autre")
	_egal(FicheMission.compter_les_creatures([]), 0, "…et rien du tout quand il n'y a personne")

	# ⚠️ Une quantité absente ou absurde ne compte pas NÉGATIVEMENT : un groupe incomplet vaut zéro, jamais moins.
	_egal(FicheMission.compter_les_creatures([{ "fiche": null }]), 0, "un groupe sans quantité vaut zéro")
	_egal(FicheMission.compter_les_creatures([{ "quantite": -3 }]), 0, "…et une quantité négative aussi")
	_fin("la mission compte son monde, camp par camp")


## ⭐⭐⭐ ET LA MISSION EN COURS SE RANGE AVEC LES DONNÉES TEMPORAIRES DE LA PARTIE : elle se pose pour un combat, et
## s'efface. ⚠️ C'est ce qui garantit qu'aucun fichier de sauvegarde n'en garde la trace (voir GameState) : une
## mission n'est pas un état de partie, c'est un combat qu'on joue.
func test_la_mission_en_cours_est_temporaire() -> void:
	_debut("la mission en cours se pose et s'efface")
	var avant: FicheMission = GameState.mission_en_cours
	var mission := FicheMission.new()
	mission.id = "essai_temporaire"
	GameState.mission_en_cours = mission
	_egal(GameState.mission_en_cours.id, "essai_temporaire", "la mission en cours est celle qu'on vient de poser")
	GameState.mission_en_cours = avant
	_egal(GameState.mission_en_cours, avant, "…et l'essai rend la partie comme il l'a trouvée")
	_fin("la mission en cours se pose et s'efface")
