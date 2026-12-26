extends Node

## LA RÉGÉNÉRATION, ET D'OÙ VIENT SA FORCE.
##
## L'état lui-même est au catalogue depuis toujours (« regeneration », un soin par tour : voir
## Statuts). La question que ce fichier tranche est celle de sa VALEUR :
##   • le catalogue en donne une par défaut (1d3) ;
##   • une CAPACITÉ qui l'inflige peut annoncer la sienne (« Régénération 1d6 ») — c'est
##     `FicheCapacite.get_source_de_l_etat`, le pendant de ce qu'une arme annonce déjà de son état
##     (voir Combat.effet_de_l_etat_de_l_arme) ;
##   • un ÉQUIPEMENT peut la donner à qui le PORTE (l'anneau de régénération), tant qu'il le porte —
##     c'est `FicheItem.statut_porte`, posé à l'équipement et retiré au déséquipement.
##
## ⭐ La quantité passe par `DiceUtils.get_value` À CHAQUE TOUR : « 1d6 » ne rend pas toujours 6.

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


## Un combattant large d'épaules : les PV sont si hauts que la régénération ne les remplit jamais, et
## le gain d'un tour se lit donc dans la différence — sans butée ni plafond pour fausser la mesure.
func _blesse(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 5000
	fiche.pv_actuels = 100
	return fiche


## Le gain d'un tour de régénération, tel qu'il se voit.
func _gain_du_tour(fiche: FicheEntite) -> int:
	var avant := fiche.pv_actuels
	fiche.traiter_debut_tour()
	return fiche.pv_actuels - avant


## Le plus PETIT et le plus GRAND gain observés sur une série de tours : c'est ce qui dit à la fois la
## valeur d'un dé (son maximum) et qu'il est bien tiré (l'écart entre les deux).
func _extremes(fiche: FicheEntite, tours: int) -> Array[int]:
	var petit := 1 << 30
	var grand := -1
	for _tour in tours:
		var gain := _gain_du_tour(fiche)
		petit = mini(petit, gain)
		grand = maxi(grand, gain)
	return [petit, grand]


## Une capacité de régénération : elle inflige l'état ET annonce la force de ce qu'il fera tour après
## tour (un effet qui se DÉCLENCHE CHAQUE TOUR — c'est ce drapeau, et sa formule, que lit la fiche).
func _sort_de_regeneration(formule: String) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Régénération"
	cap.type = GameConstants.TypeCapacite.ACTIF
	# ⭐⭐⭐⭐⭐ L'ÉTAT QUE LA CAPACITÉ POSE SE RANGE DANS UN EFFET (5 janv. 2027) : le champ
	# `FicheCapacite.statut_inflige` a été RETIRÉ, et un état de capacité vit désormais dans l'effet qui le
	# porte — rangé dans `effets_hit`, exactement ce que valait le champ : un état qui ne tombe que si le coup
	# touche (voir `FicheCapacite.get_effets_pour`). Ici l'effet ne fait QUE poser l'état, le soin par tour
	# reste à l'effet de la liste `effets` juste en dessous.
	var pose_l_etat := EffetCapacite.new()
	pose_l_etat.type = GameConstants.Effect.STATUT
	pose_l_etat.statuts_infliges = PackedStringArray(["regeneration"])
	cap.effets_hit.append(pose_l_etat)
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	effet.declencher_chaque_tour = true
	cap.effets.append(effet)
	return cap


## L'anneau de régénération : un objet qui donne l'état à QUI LE PORTE.
func _anneau(valeur: String) -> FicheItem:
	var objet := FicheItem.new()
	objet.nom = "Anneau de régénération"
	objet.emplacement = GameConstants.SlotType.ANNEAU_D
	objet.statut_porte = "regeneration"
	objet.statut_porte_valeur = valeur
	return objet


## ==============================================================================
## 1. LE CATALOGUE : UNE VALEUR PAR DÉFAUT, QUI SE TIRE CHAQUE TOUR
## ==============================================================================

func test_la_regeneration_du_catalogue() -> void:
	_debut("La régénération rend des PV à chaque tour, et sa valeur se tire")

	var perso := _blesse("Blaise")
	_verifier(not perso.a_le_statut("regeneration"), "Aucun état au départ")

	var logs := perso.appliquer_statut("regeneration")
	_verifier(perso.a_le_statut("regeneration"), "L'état du catalogue s'installe")
	_verifier("\n".join(logs).contains("Régénération"), "Le journal le nomme")

	# ⚠️ L'ÉTAT DU CATALOGUE PORTE SA PROPRE DURÉE (six tours) : passé ce temps il se dissipe, et le
	# silence qui suit n'est pas une régénération à zéro. C'est ce qu'on mesure d'abord, sur dix tours.
	var court := _blesse("Blaise, dix tours")
	court.appliquer_statut("regeneration")
	var tours_actifs := 0
	for _tour in 10:
		if _gain_du_tour(court) > 0:
			tours_actifs += 1
	_egal(tours_actifs, 6, "L'état du catalogue agit six tours, puis se dissipe")

	# La VALEUR, elle, se lit sur une durée qui couvre la mesure.
	var perso_long := _blesse("Blaise")
	perso_long.appliquer_statut("regeneration", 999)
	var extremes := _extremes(perso_long, 60)
	_verifier(extremes[1] <= 3, "La valeur du catalogue ne dépasse pas 1d3 (max vu : %d)" % extremes[1])
	_verifier(extremes[0] < extremes[1], "…et elle est bien TIRÉE, pas figée")
	_verifier(extremes[0] >= 1, "Un tour de régénération rend toujours au moins 1 PV")

	_fin("La régénération rend des PV à chaque tour, et sa valeur se tire")


## ==============================================================================
## 2. LA CAPACITÉ PORTE SA FORCE
## ==============================================================================

func test_la_capacite_donne_sa_force() -> void:
	_debut("Un sort de régénération annonce SA force : « 1d6 », et non les 1d3 du catalogue")

	var sort := _sort_de_regeneration("1d6")
	var source := sort.get_source_de_l_etat()
	_verifier(source != null, "La capacité sait quel effet décrit la vie de l'état")
	if source == null:
		_fin("Un sort de régénération annonce SA force : « 1d6 », et non les 1d3 du catalogue")
		return
	_egal(source.formule, "1d6", "…et c'est le bon effet")

	var perso := _blesse("Alys")
	perso.appliquer_statut("regeneration", 999, sort.nom, source)

	# ⭐ LA MESURE QUI COMPTE : le dé monte jusqu'à 6 — impossible avec le 1d3 du catalogue. C'est la
	# preuve que la quantité vient bien du sort, et qu'elle est retirée à chaque tour.
	var extremes := _extremes(perso, 120)
	_egal(extremes[1], 6, "Le dé va bien jusqu'à 6")
	_verifier(extremes[0] >= 1, "…et chaque tour rend au moins 1 PV")

	# Témoin : le MÊME état, sans source, retombe sur la valeur du catalogue.
	var temoin := _blesse("Témoin")
	temoin.appliquer_statut("regeneration", 999)
	var extremes_temoin := _extremes(temoin, 60)
	_egal(extremes_temoin[1], 3, "Sans source, l'état garde la valeur de son catalogue")

	_fin("Un sort de régénération annonce SA force : « 1d6 », et non les 1d3 du catalogue")


func test_un_effet_a_sauvegarde_garde_la_priorite() -> void:
	_debut("L'effet qui JUGE l'état passe avant celui qui l'entretient")

	# L'ordre est la règle : la sauvegarde est juge, donc c'est elle qui décrit l'état — et un sort qui
	# se contente d'entretenir l'état (sans sauvegarde) ne prend la main qu'à défaut.
	var sort := _sort_de_regeneration("1d6")
	var juge := EffetCapacite.new()
	juge.type = GameConstants.Effect.HEAL
	juge.cible_stat = GameConstants.EffectTarget.HP
	juge.formule = "1d2"
	juge.sauvegarde = GameConstants.TypeSauvegarde.VIGUEUR
	sort.effets_hit.append(juge)

	_egal(sort.get_source_de_l_etat(), juge, "L'effet à sauvegarde décrit l'état")
	_egal(sort.get_effet_de_l_etat(), juge, "…et c'est bien lui qui le juge")

	_fin("L'effet qui JUGE l'état passe avant celui qui l'entretient")


## ==============================================================================
## 3. L'ÉQUIPEMENT LE DONNE À QUI LE PORTE
## ==============================================================================

func test_l_objet_porte_donne_l_etat() -> void:
	_debut("Un anneau de régénération soigne qui le porte, et cesse dès qu'on l'enlève")

	var perso := _blesse("Ragnar")
	var objet := _anneau("2")
	_egal(objet.get_bonus_texte(), "Régénération 2", "Le détail de l'objet annonce ce qu'il donne")

	var pose := perso.equiper_item(objet)
	_verifier(bool(pose.get("succes", false)),
		"L'anneau se porte (%s)" % str(pose.get("message", "")))
	_verifier(perso.a_le_statut("regeneration"), "Le porteur reçoit l'état")
	_egal(_gain_du_tour(perso), 2, "Sa force est celle qu'annonce l'anneau")

	# ⚠️ L'ÉTAT D'UN OBJET EST PERMANENT : il ne se décompte pas, il tient tant qu'on le porte.
	_egal(
		int(perso.etats_actifs[0].get("tours_restants", 0)), FicheEntite.PERMANENT,
		"L'état porté est PERMANENT"
	)
	for _tour in 20:
		perso.traiter_debut_tour()
	_verifier(perso.a_le_statut("regeneration"), "Vingt tours ne l'enlèvent pas")
	_egal(_gain_du_tour(perso), 2, "…et il soigne toujours autant")

	# Le retrait : l'état s'en va avec l'objet, et la régénération avec lui.
	var retire := perso.desequiper_slot(GameConstants.SlotType.ANNEAU_D)
	_verifier(bool(retire.get("succes", false)), "L'anneau s'enlève")
	_verifier(not perso.a_le_statut("regeneration"), "…et l'état part avec lui")
	_egal(_gain_du_tour(perso), 0, "Sans anneau, plus aucune régénération")

	_fin("Un anneau de régénération soigne qui le porte, et cesse dès qu'on l'enlève")


func test_le_remplacement_retire_l_etat() -> void:
	_debut("Remplacer l'objet porté retire l'état du précédent")

	var perso := _blesse("Ragnar")
	perso.equiper_item(_anneau("2"))
	_verifier(perso.a_le_statut("regeneration"), "Le premier anneau agit")

	# ⭐⭐ UN ANNEAU SE PORTE AUX DEUX DOIGTS (voir FicheItem.peut_aller_dans, demande de l'auteur) : le
	# deuxième anneau s'AJOUTE au premier, il ne le remplace pas. Le remplacement n'arrive donc qu'une fois
	# les DEUX doigts pris — et c'est alors l'anneau du doigt DROIT qui cède (FicheEntite._emplacement_pour).
	var pacotille := FicheItem.new()
	pacotille.nom = "Anneau de pacotille"
	pacotille.emplacement = GameConstants.SlotType.ANNEAU_D
	perso.equiper_item(pacotille)
	_verifier(perso.a_le_statut("regeneration"), "Un doigt restait libre : le premier anneau reste porté")

	# Le remplacement passe par le même chemin que le déséquipement : c'est le SEUL endroit qui écrit
	# un emplacement (voir FicheEntite._definir_slot), et c'est donc là que l'état se retire.
	var quelconque := FicheItem.new()
	quelconque.nom = "Anneau de pacotille"
	quelconque.emplacement = GameConstants.SlotType.ANNEAU_D
	perso.equiper_item(quelconque)
	_verifier(not perso.a_le_statut("regeneration"), "L'état du premier anneau est retiré")
	_egal(_gain_du_tour(perso), 0, "…et il ne soigne plus")

	_fin("Remplacer l'objet porté retire l'état du précédent")


func test_un_objet_sans_force_suit_le_catalogue() -> void:
	_debut("Un objet qui ne dit pas sa force suit celle du catalogue")

	var perso := _blesse("Ragnar")
	perso.equiper_item(_anneau(""))
	_verifier(perso.a_le_statut("regeneration"), "L'état est posé quand même")

	var extremes := _extremes(perso, 60)
	_egal(extremes[1], 3, "La valeur du catalogue (1d3) s'applique")
	_verifier(extremes[0] >= 1, "…et elle est bien tirée")

	_fin("Un objet qui ne dit pas sa force suit celle du catalogue")
