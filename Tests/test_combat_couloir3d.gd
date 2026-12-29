extends Node
## ⭐⭐⭐ LE COMBAT DANS LE COULOIR 3D — la zone de pose suit la VUE RÉELLE de l'étage.
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UNE VALEUR, C'EST LA MÉCANIQUE :
##   • la profondeur du couloir de combat s'arrête MARGE_DEVANT_LE_MUR avant le PREMIER MUR que voit la
##     caméra (un mur juste devant, un couloir court) — aucune créature n'est posée dans un mur ou derrière ;
##   • les profondeurs sont la PROJECTION de la vue 3D : le sol du premier plan est plus bas à l'écran que
##     celui du fond, et la ligne des pieds la plus lointaine reste DEVANT le pied du mur vu ;
##   • la disposition (DispositionCombat) garde chaque créature dans la largeur libre du couloir à sa
##     profondeur, les pieds sur le sol de cette profondeur.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE ICI : les codes se lisent sur `CodesDonjon`, les distances et
## champs sur `VueCouloir3D` et `ZoneDePoseCombat`.

const ECRAN := Vector2(1920, 1080)
const HUMAIN := Vector2(114, 162)

var echecs: Array[String] = []


func test_la_profondeur_du_combat_s_arrete_avant_le_premier_mur() -> void:
	var titre := "La profondeur du combat s'arrête avant le premier mur vu par la caméra 3D"
	_debut(titre)
	var recul := VueCouloir3D.RECUL_COMBAT
	var pos := Vector2i(1, 1)
	var direction := 1 # Est

	# 1. UN MUR JUSTE DEVANT (la case voisine à l'Est est un mur) : le cas « mur / angle » signalé.
	var mur_proche := _etage(["# # # #", "# . # #", "# # # #"])
	mur_proche.id_etage = "essai_mur_proche"
	var d_mur := VueCouloir3D.distance_du_mur(mur_proche, pos, direction, recul)
	_verifier(
		absf(d_mur - (recul + 0.5 * VueCouloir3D.CASE)) < 0.001,
		"⭐ Un mur juste devant : la caméra reculée le voit à recul + 0,5 × CASE (%.2f)" % d_mur
	)
	var zone := ZoneDePoseCombat.creer_couloir(mur_proche, pos, direction, recul)
	_egal(zone.distance_du_mur, d_mur, "La zone de pose reçoit la distance au premier mur de la vue")

	# La profondeur la plus lointaine (t = 1) reste MARGE_DEVANT_LE_MUR avant le mur, et jamais plus près que
	# METRES_PROCHE (le premier plan reste au-dessus de la barre d'équipe).
	var plus_loin := _distance_de(zone, 1.0)
	_verifier(
		plus_loin <= d_mur - ZoneDePoseCombat.MARGE_DEVANT_LE_MUR + 0.001,
		"⭐⭐⭐ Aucune créature dans le mur : la plus lointaine est à %.2f m, le mur à %.2f m (marge %.2f)"
		% [plus_loin, d_mur, ZoneDePoseCombat.MARGE_DEVANT_LE_MUR]
	)
	_verifier(
		plus_loin >= ZoneDePoseCombat.METRES_PROCHE - 0.001,
		"…et le fond reste au moins à METRES_PROCHE (%.2f m)" % plus_loin
	)
	var y_pres: float = float(zone.pour_profondeur(0.0)["y_sol"])
	var y_loin: float = float(zone.pour_profondeur(1.0)["y_sol"])
	_verifier(y_pres > y_loin, "⭐⭐ Le sol du premier plan est plus bas à l'écran que celui du fond")
	_verifier(
		y_pres <= ZoneDePoseCombat.SOL_MAX + 0.001,
		"…et les pieds du premier plan restent au-dessus de la barre d'équipe (%.3f ≤ %.3f)"
		% [y_pres, ZoneDePoseCombat.SOL_MAX]
	)
	var pied_du_mur := _y_sur_l_ecran(d_mur)
	_verifier(
		y_loin >= pied_du_mur,
		"⭐⭐⭐ Le pied de la créature la plus lointaine reste DEVANT le pied du mur (écran : %.3f ≥ %.3f)"
		% [y_loin, pied_du_mur]
	)

	# 2. UN LONG COULOIR : la profondeur va jusqu'à METRES_LOINTAIN, comme le couloir nominal.
	var long_couloir := _etage([
		"# # # # # # # #",
		"# %s %s %s %s %s %s #" % [CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL],
		"# # # # # # # #",
	])
	long_couloir.id_etage = "essai_long"
	var zone_longue := ZoneDePoseCombat.creer_couloir(long_couloir, pos, direction, recul)
	_verifier(
		absf(_distance_de(zone_longue, 1.0) - ZoneDePoseCombat.METRES_LOINTAIN) < 0.001,
		"⭐ Un long couloir garde la profondeur nominale (METRES_LOINTAIN = %.1f m)" % ZoneDePoseCombat.METRES_LOINTAIN
	)
	# Le couloir SANS étage (les essais qui appellent creer_couloir() sans arguments) est le couloir nominal.
	var nominal := ZoneDePoseCombat.creer_couloir()
	_egal(nominal.distance_du_mur, 0.0, "Sans étage, la zone ne borne pas la profondeur")
	_verifier(
		absf(_distance_de(nominal, 1.0) - ZoneDePoseCombat.METRES_LOINTAIN) < 0.001,
		"…et va jusqu'à METRES_LOINTAIN"
	)
	_fin(titre)


func test_les_groupes_se_tiennent_dans_le_couloir_et_devant_le_mur() -> void:
	var titre := "Plusieurs groupes (contact, moyenne, lointaine) se tiennent dans le couloir vu, devant le mur"
	_debut(titre)
	var distances: Array[GameConstants.Distance] = [
		GameConstants.Distance.CLOSE,
		GameConstants.Distance.MEDIUM,
		GameConstants.Distance.LONG,
	]
	var tailles: Array[Vector2] = [HUMAIN, HUMAIN, HUMAIN]
	var mur_proche := _etage(["# # # #", "# . # #", "# # # #"])
	mur_proche.id_etage = "essai_groupes"
	var zone := ZoneDePoseCombat.creer_couloir(
		mur_proche, Vector2i(1, 1), 1, VueCouloir3D.RECUL_COMBAT)
	var places := DispositionCombat.calculer(zone, distances, tailles, ECRAN)
	_egal(places.size(), 3, "Trois groupes, trois places")
	var pied_du_mur := _y_sur_l_ecran(zone.distance_du_mur) * ECRAN.y
	for place in places:
		var t: float = place["profondeur"]
		var rect := place["rect_sprite"] as Rect2
		var espace := zone.pour_profondeur(t)
		# 1. Les pieds touchent le sol de leur profondeur (règle de DispositionCombat) et restent DEVANT le mur.
		_verifier(
			absf(rect.end.y - float(espace["y_sol"]) * ECRAN.y) <= 1.0,
			"À la profondeur %.2f, les pieds sont sur le sol de la vue" % t
		)
		_verifier(
			rect.end.y >= pied_du_mur - 1.0,
			"⭐ Un groupe à la profondeur %.2f est posé DEVANT le mur (pieds %.0f px, pied du mur %.0f px)"
			% [t, rect.end.y, pied_du_mur]
		)
		# 2. Il reste dans la largeur libre du couloir à sa profondeur.
		_verifier(
			rect.position.x >= float(espace["x_gauche"]) * ECRAN.x - 1.0
				and rect.end.x <= float(espace["x_droite"]) * ECRAN.x + 1.0,
			"⭐ Le groupe (profondeur %.2f) reste entre les murs : %s dans [%.0f, %.0f]"
			% [t, str(rect), float(espace["x_gauche"]) * ECRAN.x, float(espace["x_droite"]) * ECRAN.x]
		)
	# La taille décroît avec la profondeur : contact plus grand que moyenne, moyenne plus grande que lointaine.
	var hauteurs: Array[float] = []
	for place in places:
		hauteurs.append((place["rect_sprite"] as Rect2).size.y)
	_verifier(
		hauteurs[0] > hauteurs[1] and hauteurs[1] > hauteurs[2],
		"Contact (%.0f px) > moyenne (%.0f px) > lointaine (%.0f px)" % [hauteurs[0], hauteurs[1], hauteurs[2]]
	)
	_fin(titre)


func test_les_rangs_se_lisent_sur_le_sol_meme_pres_d_un_mur() -> void:
	var titre := "Les trois distances posent leurs pieds sur trois lignes de sol distinctes, même devant un mur proche"
	_debut(titre)
	var distances: Array[GameConstants.Distance] = [
		GameConstants.Distance.CLOSE,
		GameConstants.Distance.MEDIUM,
		GameConstants.Distance.LONG,
	]
	var tailles: Array[Vector2] = [HUMAIN, HUMAIN, HUMAIN]
	# Le cas signalé par l'auteur : un mur juste devant (tout se tassait sur une ligne, seule la taille
	# changeait) — comparé à un long couloir.
	var cas: Dictionary = {
		"mur juste devant": _etage(["# # # #", "# . # #", "# # # #"]),
		"long couloir": _etage([
			"# # # # # # # #",
			"# %s %s %s %s %s %s #" % [CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL, CodesDonjon.SOL],
			"# # # # # # # #",
		]),
	}
	for nom: String in cas:
		var etage: DonjonEtage = cas[nom]
		etage.id_etage = "essai_rangs_" + nom.replace(" ", "_")
		var zone := ZoneDePoseCombat.creer_couloir(
			etage, Vector2i(1, 1), 1, VueCouloir3D.RECUL_COMBAT)
		var places := DispositionCombat.calculer(zone, distances, tailles, ECRAN)
		_egal(places.size(), 3, "[%s] Trois groupes, trois places" % nom)
		var y_proche := float(zone.pour_profondeur(0.0)["y_sol"]) * ECRAN.y
		var y_loin := float(zone.pour_profondeur(1.0)["y_sol"]) * ECRAN.y
		var bande := maxf(1.0, y_proche - y_loin)
		var pieds: Array[float] = []
		for i in range(places.size()):
			pieds.append((places[i]["rect_sprite"] as Rect2).end.y)
		# places est trié du plus proche au plus lointain (slot 0 = contact).
		_verifier(
			pieds[0] > pieds[1] and pieds[1] > pieds[2],
			"⭐ [%s] Les pieds DESCENDENT du plus proche au plus lointain (contact %.0f > moyenne %.0f > lointaine %.0f px)"
			% [nom, pieds[0], pieds[1], pieds[2]]
		)
		_verifier(
			pieds[0] - pieds[1] >= bande * 0.25,
			"⭐⭐ [%s] Contact → moyenne : %.0f px d'écart (bande de sol %.0f px)"
			% [nom, pieds[0] - pieds[1], bande]
		)
		_verifier(
			pieds[1] - pieds[2] >= bande * 0.25,
			"⭐⭐ [%s] Moyenne → lointaine : %.0f px d'écart (bande de sol %.0f px)"
			% [nom, pieds[1] - pieds[2], bande]
		)
		# ⭐⭐ Le premier rang (t = 0) pose ses pieds SUR le plancher de la scène : aucun vide laissé sous le
		# contact entre lui et les cartes d'équipe (SOL_MAX est calé juste au-dessus du haut visible des cartes).
		_verifier(
			absf(pieds[0] - float(zone.pour_profondeur(0.0)["y_sol"]) * ECRAN.y) <= 0.5,
			"⭐⭐ [%s] Le contact pose ses pieds sur le plancher de la scène (%.1f px pour le plancher %.1f px)"
			% [nom, pieds[0], float(zone.pour_profondeur(0.0)["y_sol"]) * ECRAN.y]
		)
		# Les lignes occupent vraiment la bande de sol (du bas pour le contact au haut pour la lointaine).
		_verifier(
			(pieds[0] - pieds[2]) >= bande * 0.55,
			"⭐⭐ [%s] Les trois rangs s'étalent sur %.0f %% de la bande de sol"
			% [nom, (pieds[0] - pieds[2]) / bande * 100.0]
		)
		# La TAILLE suit la même projection que la ligne : le rapport des hauteurs est celui des distances
		# impliquées (× le facteur de distance de la règle du jeu, qui élargit l'écart).
		var hauteurs: Array[float] = []
		var distances_m: Array[float] = []
		for i in range(places.size()):
			hauteurs.append((places[i]["rect_sprite"] as Rect2).size.y)
			distances_m.append(_distance_de(zone, float(places[i]["profondeur"])))
		var attendu_moyenne := (distances_m[0] / distances_m[1]) 			* float(DispositionCombat.FACTEURS_DISTANCE[GameConstants.Distance.MEDIUM]) 			/ float(DispositionCombat.FACTEURS_DISTANCE[GameConstants.Distance.CLOSE])
		_verifier(
			absf(hauteurs[1] / hauteurs[0] - attendu_moyenne) < 0.03,
			"⭐⭐ [%s] La taille de la moyenne suit sa ligne de sol : %.2f du contact (projection × facteur = %.2f)"
			% [nom, hauteurs[1] / hauteurs[0], attendu_moyenne]
		)
		_verifier(hauteurs[0] > hauteurs[1] and hauteurs[1] > hauteurs[2],
			"[%s] Contact (%.0f px) > moyenne (%.0f px) > lointaine (%.0f px)"
			% [nom, hauteurs[0], hauteurs[1], hauteurs[2]])
	_fin(titre)


## ==============================================================================
## LES OUTILS
## ==============================================================================

func _etage(lignes: Array) -> DonjonEtage:
	var etage := DonjonEtage.new()
	var grille: Array[String] = []
	for ligne in lignes:
		grille.append(str(ligne))
	etage.carte_grille = grille
	return etage


## La DISTANCE (en mètres) que la projection de la vue associe à la profondeur `t` — lue sur la ligne de sol
## par les statiques de la zone (même source que la vue : aucune trigonométrie recopiée ici).
func _distance_de(zone: ZoneDePoseCombat, t: float) -> float:
	return ZoneDePoseCombat.distance_de_la_ligne(float(zone.pour_profondeur(t)["y_sol"]))


## La portion d'écran (0 = haut, 1 = bas) où le sol rejoint un mur situé à `distance` mètres devant la caméra.
func _y_sur_l_ecran(distance: float) -> float:
	return ZoneDePoseCombat.y_du_sol(distance)


func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	for echec in echecs:
		print("    ✗ %s" % echec)
	push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])
