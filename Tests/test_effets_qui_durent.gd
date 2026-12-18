extends Node

## LES DEUX MÉCANISMES RÉPARÉS LE 18 DÉC. 2026, éprouvés par ce qu'ils FONT, et non par ce qu'une fiche
## annonce :
##
##   1. UN ÉTAT QUI RONGE MORD UNE FOIS, PUIS S'ÉTEINT. La « Melf's Acid Arrow » de l'auteur touche sa
##      cible, puis continue de l'attaquer au tour suivant — c'est un pouvoir qui POSE UN ÉTAT, et
##      l'état emprunte la formule et l'ÉLÉMENT DU POUVOIR qui l'a posé (voir FicheEntite._effet_par_tour :
##      « une morsure glaciale n'est pas le poison du catalogue »). On vérifie donc qu'il mord vraiment,
##      qu'il s'arrête de lui-même, et qu'il ne mord plus après.
##
##   2. UNE SEULE LIGNE DE DISSIPATION PAR ÉTAT. `etats_actifs` porte UNE ENTRÉE PAR EFFET (l'état
##      « Défense » en a deux : +2 en CA et +2 aux sauvegardes), et le journal annonçait deux fois la
##      même phrase quand un personnage sortait de sa posture. On décompte toujours entrée par entrée,
##      mais la phrase ne se répète plus.
##
## ⚠️⚠️ CE TEST NE RECOPIE AUCUNE DONNÉE DU CATALOGUE. Il n'écrit ni « Defense », ni « ongoing », ni
## « 2d4 », ni une durée de sort : il CHERCHE son état PAR SA PROPRIÉTÉ (le premier état qui ronge, le
## premier état à plusieurs effets), MONTE sa propre fiche et son propre pouvoir, et regarde si le
## mécanisme bouge. Si le catalogue ne porte plus un tel état, la vérification se saute au lieu de
## tomber — c'est la règle des tests du projet : ils ne dépendent pas d'une ressource de contenu.

var echecs: Array[String] = []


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


## ⭐ LA FICHE D'ESSAI SE MONTE ELLE-MÊME : aucune créature du catalogue n'est nommée, donc aucune
## valeur de l'auteur n'est recopiée — et si l'on retire un monstre du bestiaire, ce test ne s'en
## aperçoit pas.
func _fiche_d_essai() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Sujet d'essai"
	fiche.pv_max = 100
	fiche.pv_actuels = 100
	return fiche


## ⭐⭐⭐ LE PREMIER ÉTAT DU CATALOGUE QUI RÉPOND À UNE CONDITION — trouvé PAR SA PROPRIÉTÉ, jamais par son
## identifiant : l'auteur peut renommer un état ou changer ses valeurs, ce test ne doit pas s'en apercevoir.
func _etat_qui(condition: Callable) -> Statut:
	for statut: Statut in Statuts.get_tous():
		if statut != null and bool(condition.call(statut)):
			return statut
	return null


## ==============================================================================
## 1. UN ÉTAT QUI RONGE MORD UNE FOIS, PUIS S'ÉTEINT
## ==============================================================================

func test_un_etat_qui_ronge_mord_une_fois_puis_s_eteint() -> void:
	_debut("Un état qui ronge mord une fois, puis s'éteint")

	# ⭐ ON LE CHERCHE PAR SA PROPRIÉTÉ : « un état qui frappe à chaque début de tour ».
	var rongeant := _etat_qui(func(s: Statut) -> bool:
		for e: EffetCapacite in s.effets:
			if e != null and e.declencher_chaque_tour and e.type == GameConstants.Effect.DAMAGE:
				return true
		return false)
	_verifier(rongeant != null, "le catalogue porte un état qui ronge à chaque tour")
	if rongeant == null:
		_fin("Un état qui ronge mord une fois, puis s'éteint")
		return

	# ⭐ LE POUVOIR QUI LE POSE, monté ici : c'est LUI qui décide de la formule et de l'élément du tic
	# (voir FicheEntite._effet_par_tour). Une formule plate rend le contrôle net, sans recopier les dés
	# d'une fiche du catalogue.
	var source := EffetCapacite.new()
	source.declencher_chaque_tour = true
	source.type_degats = GameConstants.TypeDegats.ACIDE
	source.formule = "6"

	var sujet := _fiche_d_essai()
	var pv_avant := sujet.pv_actuels
	var pose := sujet.appliquer_statut(rongeant.id, 1, "Pouvoir d'essai", source, false, 0, true)
	_verifier(sujet.a_le_statut(rongeant.id), "l'état est posé sur la fiche (« %s »)" % " | ".join(pose))

	var premier := sujet.traiter_debut_tour()
	_verifier(sujet.pv_actuels < pv_avant, "il mord au premier début de tour : %d -> %d PV" % [pv_avant, sujet.pv_actuels])
	_verifier(not sujet.a_le_statut(rongeant.id), "il s'éteint de lui-même (« %s »)" % " | ".join(premier))

	var pv_apres_le_tic := sujet.pv_actuels
	sujet.traiter_debut_tour()
	_egal(sujet.pv_actuels, pv_apres_le_tic, "et il ne mord PLUS ensuite : les PV ne bougent plus")

	_fin("Un état qui ronge mord une fois, puis s'éteint")


## ==============================================================================
## 2. UNE SEULE LIGNE PAR ÉTAT QUI SE DISSIPE
## ==============================================================================

func test_une_seule_ligne_par_etat_qui_se_dissipe() -> void:
	_debut("Une seule ligne par état qui se dissipe")

	# ⭐ ON CHERCHE UN ÉTAT À PLUSIEURS EFFETS, quel qu'il soit : c'est cette forme-là qui faisait écrire
	# la même phrase deux fois. On écarte ceux qui emportent leur porteur (`reserve_aux_morts`) : leur
	# mort efface la liste, et il n'y aurait plus rien à annoncer.
	var multiple := _etat_qui(func(s: Statut) -> bool:
		if s.reserve_aux_morts or s.effets.size() < 2:
			return false
		for e: EffetCapacite in s.effets:
			if e == null:
				return false
		return true)
	_verifier(multiple != null, "le catalogue porte un état à plusieurs effets qui n'emporte pas son porteur")
	if multiple == null:
		_fin("Une seule ligne par état qui se dissipe")
		return

	var sujet := _fiche_d_essai()
	sujet.appliquer_statut(multiple.id, 1, "Pouvoir d'essai", null, false, 0, false)
	_egal(sujet.etats_actifs.size(), multiple.effets.size(), "l'état pose bien une entrée par effet")

	var logs := sujet.traiter_debut_tour()
	var lignes := 0
	for ligne: String in logs:
		if ligne.ends_with("se dissipe."):
			lignes += 1
	_egal(lignes, 1, "la dissipation ne s'annonce qu'UNE fois, même à plusieurs effets")
	_egal(sujet.etats_actifs.size(), 0, "et toutes ses entrées sont bel et bien retirées")

	_fin("Une seule ligne par état qui se dissipe")
