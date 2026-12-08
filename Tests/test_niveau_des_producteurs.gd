extends Node

## ⭐⭐ LES PRODUCTEURS DONNENT LEUR NIVEAU À L'ÉTAT QU'ILS POSENT (demande de l'auteur, 7 déc. 2026 :
## « vas-y pour les producteurs »).
##
## Un état porte des effets (le « 1d3 par tour » d'un poison) ; jusqu'ici, il les portait toujours à sa
## force de catalogue. Désormais, celui qui le POSE peut prêter la sienne : une capacité, une arme, un
## piège ou un événement disent « je pose CET état, à CE niveau » (champ `niveau_effet`, le jumeau de
## `statut_inflige`). Le niveau multiplie la formule de base des effets de l'état — c'est
## `EffetCapacite.formule_effective` qui le fait, et le pourcentage d'arme en est exclu.
##
## ⚠️ ON MESURE LA VALEUR « SANS NIVEAU » au lieu de la déduire : un effet qui ronge à chaque tic part de
## ZÉRO (« ce qui ronge ne ronge pas d'avance ») — le moteur est le seul à savoir, donc on le lui demande.
## ⚠️ UNE VICTIME DOIT ÊTRE VIVANTE : une fiche neuve a 0 PV, et un état ne se pose que sur un vivant.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (obtenu : %s, attendu : %s)" % [message, str(obtenu), str(attendu)])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


## L'ÉTAT TÉMOIN, trouvé PAR SA PROPRIÉTÉ : le premier du catalogue dont un effet porte un nombre entier
## non nul — et qui n'est pas un pourcentage d'arme, celui-là ne se multipliant jamais.
func _etat_a_effet_chiffre() -> Statut:
	for etat in Statuts.get_tous():
		if etat == null:
			continue
		for effet in etat.effets:
			if effet == null or effet.type == GameConstants.Effect.WEAPON_DAMAGE:
				continue
			var texte := effet.formule.strip_edges()
			if texte.is_valid_int() and texte.to_int() != 0:
				return etat
	return null


## Une victime EN VIE — un état ne se pose que sur un vivant.
func _vivant() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Victime"
	fiche.pv_max = 10
	fiche.pv_actuels = 10
	return fiche


## La valeur que cet état donne SANS aucun niveau : on la MESURE en le posant pour de vrai, jamais en la
## déduisant de sa formule.
func _valeur_sans_niveau(etat: Statut) -> int:
	var fiche := _vivant()
	fiche.appliquer_statut(etat.id)
	if fiche.etats_actifs.is_empty():
		return 0
	return int(fiche.etats_actifs[0].get("valeur", 0))


## ==============================================================================
## 1. LE PIÈGE — LE CHEMIN D'APPLICATIONEFFETS
## ==============================================================================

func test_le_piege_prete_son_niveau() -> void:
	_debut("Un piège pose son état au niveau qu'il annonce, et rien ne change sans niveau")
	var temoin := _etat_a_effet_chiffre()
	_verifier(temoin != null, "Le catalogue a un état dont un effet porte un nombre entier")
	if temoin == null:
		_fin("Un piège pose son état au niveau qu'il annonce, et rien ne change sans niveau")
		return
	var base := _valeur_sans_niveau(temoin)

	# --- LE PIÈGE QUI ANNONCE UN NIVEAU ---
	var piege := FichePiege.new()
	piege.nom = "Dards du couloir"
	piege.statut_inflige = temoin.id
	piege.niveau_effet = 3
	var victime := _vivant()
	var victimes: Array[FicheEntite] = [victime]
	Piege.appliquer_les_effets(piege, victimes, null)
	_verifier(not victime.etats_actifs.is_empty(), "Le piège pose son état (même sans effet de dégâts)")
	if not victime.etats_actifs.is_empty():
		var entree: Dictionary = victime.etats_actifs[0]
		_egal(int(entree.get("niveau", -1)), 3, "…avec le niveau que le piège annonce")
		_egal(int(entree.get("valeur", 0)), base * 3, "…et une valeur trois fois plus forte")

	# --- LE MÊME PIÈGE SANS NIVEAU : RIEN NE CHANGE (les fiches d'aujourd'hui ne bougent pas) ---
	var piege_nu := FichePiege.new()
	piege_nu.nom = "Dards ordinaires"
	piege_nu.statut_inflige = temoin.id
	var victime_nue := _vivant()
	var victimes_nues: Array[FicheEntite] = [victime_nue]
	Piege.appliquer_les_effets(piege_nu, victimes_nues, null)
	_verifier(not victime_nue.etats_actifs.is_empty(), "Le piège sans niveau pose aussi son état")
	if not victime_nue.etats_actifs.is_empty():
		_egal(int(victime_nue.etats_actifs[0].get("niveau", -1)), 0, "…au niveau 0")
		_egal(int(victime_nue.etats_actifs[0].get("valeur", 0)), base, "…et à sa valeur de catalogue")

	_fin("Un piège pose son état au niveau qu'il annonce, et rien ne change sans niveau")


## ==============================================================================
## 2. LA CAPACITÉ — LE CHEMIN DU COMBAT
## ==============================================================================

## ⚠️ Le script du combat s'instancie SANS sa scène : c'est justement pourquoi
## `appliquer_statut_de_capacite` a été séparé de la boucle de résolution (« pour être vérifiable sans
## la scène », dit son propre commentaire). On ne touche donc ni aux portraits ni au journal.
func test_la_capacite_prete_son_niveau() -> void:
	_debut("Une capacité pose son état au niveau qu'elle annonce")
	var temoin := _etat_a_effet_chiffre()
	_verifier(temoin != null, "Le catalogue a un état dont un effet porte un nombre entier")
	if temoin == null:
		_fin("Une capacité pose son état au niveau qu'elle annonce")
		return
	var base := _valeur_sans_niveau(temoin)

	var combat: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	_verifier(combat != null, "Le script du combat s'instancie hors de sa scène")
	if combat == null:
		_fin("Une capacité pose son état au niveau qu'elle annonce")
		return

	var capacite := FicheCapacite.new()
	capacite.nom = "Morsure venimeuse"
	capacite.statut_inflige = temoin.id
	capacite.niveau_effet = 4
	var proie := _vivant()
	var phrase: String = combat.appliquer_statut_de_capacite(proie, capacite)
	_verifier(not phrase.is_empty(), "La capacité annonce l'état qu'elle pose")
	_verifier(not proie.etats_actifs.is_empty(), "La capacité pose bien son état")
	if not proie.etats_actifs.is_empty():
		var entree: Dictionary = proie.etats_actifs[0]
		_egal(int(entree.get("niveau", -1)), 4, "…avec le niveau que la capacité annonce")
		_egal(int(entree.get("valeur", 0)), base * 4, "…et une valeur quatre fois plus forte")

	# ⚠️ Sans niveau : la capacité se conduit exactement comme avant.
	var ordinaire := FicheCapacite.new()
	ordinaire.nom = "Morsure ordinaire"
	ordinaire.statut_inflige = temoin.id
	var proie2 := _vivant()
	combat.appliquer_statut_de_capacite(proie2, ordinaire)
	_verifier(not proie2.etats_actifs.is_empty(), "La capacité sans niveau pose aussi son état")
	if not proie2.etats_actifs.is_empty():
		_egal(int(proie2.etats_actifs[0].get("niveau", -1)), 0, "…au niveau 0")

	combat.free()
	_fin("Une capacité pose son état au niveau qu'elle annonce")
