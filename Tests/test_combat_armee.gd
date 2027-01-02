extends Node

## ⭐⭐⭐ LE COMBAT D'ARMÉE DU MODE TACTIQUE (7 janv. 2027) : un pion = plusieurs créatures.
##
## Ce que l'auteur a demandé : « utiliser le mode tactique pour un style d'affrontement particulier,
## un système de combat par unités groupées comme en mode couloir (plusieurs personnages/ennemis
## représentés par un même sprite), aussi bien côté héros que monstres […] le tour est partagé par le
## groupe de sprite et plus individuel ».
##
## ⚠️⚠️ CE QUI DOIT ÊTRE PROUVÉ, ET RIEN DE PLUS :
##   • en mode TACTIQUE, un pion par unité (pas un par créature) — héros comme monstres — sur le
##     plateau ET dans l'ordre du tour, avec le nombre affiché sur son étiquette ;
##   • quand le membre actif tombe, le suivant prend le pion à la MÊME case, l'ordre du tour garde
##     sa place, et le nombre décroît — le tour reste donc partagé par le pion ;
##   • en mode STRATÉGIQUE, rien ne change : chaque créature reste une unité individuelle ;
##   • l'arène de mise au point porte la case « nombre » de la troupe, la transmet à la fiche engagée
##     en tactique ; en stratégique, la même case engage autant d'unités INDIVIDUELLES (une copie chacune) ;
##     et le sélecteur de mode de l'arène permet d'essayer les trois modes.
##
## ⚠️ IL MONTE SES PROPRES COMBATTANTS : aucun fichier du catalogue de l'auteur n'est ouvert.
## ⚠️ AUCUNE VALEUR DU JEU N'EST RECOPIÉE : les nombres de créatures et les PV sont ceux de l'essai.
## ⚠️ RIEN N'EST SAUVEGARDÉ.

const COMBAT_TACTICAL: String = "res://Scenes/Battle/combat_tactical.tscn"
const ARENE: String = "res://Scenes/Debug/combat_debug.tscn"

var echecs: Array[String] = []


## ⚠️ LA RÈGLE DE L'ESSAI : un dé qui ne se jette pas, pour que le test regarde le MÉCANISME
## (qui frappe, combien de dégâts, combien de pertes) et jamais un jet de chance. Les dégâts fixes
## sont ceux de l'essai, pas une valeur du jeu.
class ReglesFixes extends ReglesCombat:
	var degats_fixes: int = 0
	var touche: bool = true
	## Compte les jets demandés par la règle : c'est la preuve qu'un membre à plusieurs
	## attaques en porte vraiment autant, et pas un seul coup multiplié.
	var appels: int = 0
	## Jets de sauvegarde déterministes : un motif qui tourne (vide = tout rate), et le compte
	## des jets réellement demandés (pour vérifier qu'un seul jet sert à plusieurs lancers).
	var sauvegardes_reussies: Array[bool] = []
	var jets_de_sauvegarde: int = 0

	func resoudre_attaque(_attaquant: FicheEntite, defenseur: FicheEntite,
			_main_secondaire: bool = false) -> ResultatAttaque:
		appels += 1
		var resultat := ResultatAttaque.new()
		if defenseur == null or not defenseur.est_vivant():
			resultat.valide = false
			return resultat
		resultat.valide = true
		resultat.issue = ResultatAttaque.Issue.TOUCHE if touche else ResultatAttaque.Issue.RATE
		resultat.degats = degats_fixes if touche else 0
		resultat.jet = 10
		resultat.attaque = 10
		resultat.defense = 5
		return resultat

	func details_jet_de_sauvegarde(_cible: FicheEntite, effet: EffetCapacite, difficulte: int,
			_source: FicheCapacite = null, _source_entite: FicheEntite = null) -> Dictionary:
		if effet == null or effet.sauvegarde == GameConstants.TypeSauvegarde.AUCUNE:
			return {
				"a_sauvegarde": false, "tire": false, "jet": 0, "valeur": 0,
				"dd": difficulte, "stat": "", "reussi": false,
			}
		jets_de_sauvegarde += 1
		var reussi := false
		if not sauvegardes_reussies.is_empty():
			reussi = sauvegardes_reussies[(jets_de_sauvegarde - 1) % sauvegardes_reussies.size()]
		return {
			"a_sauvegarde": true, "tire": true, "jet": 10, "valeur": 0,
			"dd": difficulte, "stat": "", "reussi": reussi,
		}


## Pour les capacités à JET DE TOUCHE (d20) : mêmes sauvegardes déterministes, et un jet de
## touche compté qui réussit toujours (ou jamais, selon `touche`).
class ReglesD20Fixes extends ReglesD20:
	var touche: bool = true
	var appels_touche: int = 0
	var sauvegardes_reussies: Array[bool] = []
	var jets_de_sauvegarde: int = 0

	func resoudre_touche_de_capacite(_attaquant: FicheEntite, defenseur: FicheEntite,
			_capacite: FicheCapacite) -> ResultatAttaque:
		appels_touche += 1
		var resultat := ResultatAttaque.new()
		if defenseur == null or not defenseur.est_vivant():
			resultat.valide = false
			return resultat
		resultat.valide = true
		resultat.issue = ResultatAttaque.Issue.TOUCHE if touche else ResultatAttaque.Issue.RATE
		resultat.jet = 10
		resultat.attaque = 10
		resultat.defense = 5
		return resultat

	func details_jet_de_sauvegarde(_cible: FicheEntite, effet: EffetCapacite, difficulte: int,
			_source: FicheCapacite = null, _source_entite: FicheEntite = null) -> Dictionary:
		if effet == null or effet.sauvegarde == GameConstants.TypeSauvegarde.AUCUNE:
			return {
				"a_sauvegarde": false, "tire": false, "jet": 0, "valeur": 0,
				"dd": difficulte, "stat": "", "reussi": false,
			}
		jets_de_sauvegarde += 1
		var reussi := false
		if not sauvegardes_reussies.is_empty():
			reussi = sauvegardes_reussies[(jets_de_sauvegarde - 1) % sauvegardes_reussies.size()]
		return {
			"a_sauvegarde": true, "tire": true, "jet": 10, "valeur": 0,
			"dd": difficulte, "stat": "", "reussi": reussi,
		}


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# Chaque essai repart du projet entier (système, configuration active, dossiers, régions).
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


## Pose le mode de l'essai sur la configuration ACTIVE, comme le fait l'arène de mise au point.
## Rend le mode précédent pour que l'essai le rende en partant.
func _poser_le_mode(mode: int) -> int:
	var active := ConfigurationPartie.get_active()
	if active == null:
		return -1
	var avant := active.mode_de_combat
	active.mode_de_combat = mode
	return avant


func _rendre_le_mode(avant: int) -> void:
	var active := ConfigurationPartie.get_active()
	if active != null and avant >= 0:
		active.mode_de_combat = avant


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


## L'écran tactique monté comme le fait le jeu : deux héros (dont UN groupé de plusieurs créatures),
## un groupe de monstres de plusieurs têtes. La graine est fixe pour que le déploiement soit
## reproductible. `mode` est posé sur la configuration active le temps de l'essai.
func _une_partie(mode: int, nombre_du_heros: int = 3, quantite_du_monstre: int = 3,
		groupes_supplementaires: Array = []) -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "L'armée de l'essai"
	var alpha := _un_heros("Alpha")
	alpha.nombre_dans_l_unite = nombre_du_heros
	equipe.membres = [alpha, _un_heros("Beta")] as Array[FicheEntite]
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_armee_du_test"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]
	GameState.mission_en_cours = null
	GameState.rencontre_en_cours = [
		{ "fiche": _un_monstre("Griffu"), "quantite": quantite_du_monstre,
			"distance": GameConstants.Distance.CLOSE },
	] as Array[Dictionary]
	for groupe in groupes_supplementaires:
		GameState.rencontre_en_cours.append(groupe as Dictionary)

	var ecran: Variant = (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	ecran.graine_du_deploiement = 20261216
	add_child(ecran)
	return ecran


## Un vrai événement de souris, à l'endroit du plateau où se trouve cette case.
func _clic(ecran: Variant, ou: Vector2i) -> void:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = ecran.carte.position + ecran.plateau.centre_du_corps_en_pixels(ou, Vector2i(1, 1))
	ecran._unhandled_input(clic)


## Une case LIBRE à la distance demandée d'une créature, pour amener un groupe au contact sans
## dépendre du déploiement tiré au sort.
func _case_libre_a_distance(ecran: Variant, de: FicheEntite, distance_voulue: int) -> Vector2i:
	var plateau: PlateauTactique = ecran.plateau
	var origine: Vector2i = plateau.origine_de(de)
	var taille: Vector2i = plateau.taille_de(de)
	for y in range(plateau.hauteur):
		for x in range(plateau.largeur):
			var case := Vector2i(x, y)
			if not plateau.est_dans_la_carte(case):
				continue
			if plateau.unite_sur(case) != null:
				continue
			if plateau.distance_des_corps(origine, taille, case, Vector2i.ONE) != distance_voulue:
				continue
			if plateau.est_libre_pour(case, Vector2i.ONE):
				return case
	return Vector2i(-1, -1)


## Amener un groupe au contact d'un autre par le vrai déplacement de l'écran ; rend faux quand
## aucune place n'a été trouvée.
func _amener_au_contact(ecran: Variant, qui: FicheEntite, contre: FicheEntite) -> bool:
	var case := _case_libre_a_distance(ecran, contre, GameConstants.CASES_DU_CONTACT)
	if case == Vector2i(-1, -1):
		return false
	ecran._deplacer(qui, case)
	ecran._on_mouvement_termine()
	return (
		ecran.plateau.distance_des_corps(
			ecran.plateau.origine_de(qui), ecran.plateau.taille_de(qui),
			ecran.plateau.origine_de(contre), ecran.plateau.taille_de(contre)
		) == GameConstants.CASES_DU_CONTACT
	)


## Mettre tous les membres d'une unité à un réservoir de PV choisi par l'essai (pour survivre aux
## coups ou mesurer les pertes sans dépendre des PV du catalogue).
func _mettre_les_pv_de_l_unite(unite: UniteGroupee, pv: int) -> void:
	for membre in unite.membres:
		if membre == null:
			continue
		membre.pv_max = pv
		membre.pv_actuels = pv


## Un arc de l'essai, monté à la main : aucune donnée du catalogue n'est ouverte. La propriété
## DISTANCE est ce qui en fait une arme à distance (voir FicheItem.est_de_melange).
func _un_arc_de_l_essai() -> FicheItem:
	var arc := FicheItem.new()
	arc.nom = "Arc de l'essai"
	arc.type = GameConstants.TypeItem.ARME
	arc.emplacement = GameConstants.SlotType.MAIN_D
	var proprietes: Array[GameConstants.ProprieteArme] = [GameConstants.ProprieteArme.DISTANCE]
	arc.proprietes = proprietes
	return arc


## ==============================================================================
## 1. UN PION PAR UNITÉ, LE TOUR PARTAGÉ PAR LE PION
## ==============================================================================

func test_le_mode_tactique_groupe_les_deux_camps_sous_un_pion() -> void:
	_debut("En mode tactique, chaque camp tient sous un pion par unité, avec son nombre")

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 3, 3)

	_verifier(ecran._mode_armee, "L'écran reconnaît le combat d'armée du mode tactique")

	var total_attendu: int = 0
	for heros in ecran.equipe:
		total_attendu += 1 + maxi(0, int(heros.nombre_dans_l_unite) - 1)
	for groupe in ecran.groupes:
		total_attendu += (groupe.membres as Array).size()
	var unites: int = int(ecran.equipe.size()) + int(ecran.groupes.size())
	_verifier(total_attendu > unites, "L'essai met bien PLUS de créatures que de pions")

	# UNE entrée d'initiative par pion, et un seul corps posé par pion.
	_egal(ecran.ordre.size(), unites, "L'ordre du tour a une entrée par unité")
	_egal(
		ecran.plateaux_occupants().size(), unites,
		"Le plateau ne porte qu'un corps par unité, pas un par créature"
	)

	# Chaque pion est son membre ACTIF, vivant et posé ; son étiquette dit son nombre.
	for unite in ecran._unites_armee:
		var actif: FicheEntite = unite.get_actif()
		_verifier(actif != null, "Chaque unité a un membre actif")
		if actif == null:
			continue
		_verifier(ecran.plateau.est_posee(actif), "Le membre actif du pion est posé sur le plateau")
		_egal(ecran.ordre.count(actif), 1, "Il est une seule fois dans l'ordre du tour")
		var etiquette: Label = ecran.etiquettes.get(actif, null)
		_verifier(etiquette != null, "Le pion porte une étiquette")
		if etiquette != null and unite.nombre_de_vivants() > 1:
			_verifier(
				etiquette.text.contains("(%d)" % unite.nombre_de_vivants()),
				"L'étiquette du pion montre son nombre (%s)" % etiquette.text
			)

	# Le pion de la troupe est la fiche de la PARTIE elle-même (celle à qui l'XP revient).
	var alpha: FicheEntite = ecran.equipe[0]
	_egal(ecran.plateau.camp_de(alpha), GameConstants.CampTactique.HEROS, "Alpha tient son pion côté héros")
	_egal(ecran._nombre_de_l_unite(alpha), 3, "Alpha commande trois créatures")

	# Une créature seule garde le texte d'étiquette d'hier (aucun nombre entre parenthèses).
	var beta: FicheEntite = ecran.equipe[1]
	var etiquette_beta: Label = ecran.etiquettes.get(beta, null)
	_verifier(
		etiquette_beta != null and not etiquette_beta.text.contains("("),
		"Un pion d'une seule créature n'affiche pas de nombre"
	)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin("En mode tactique, chaque camp tient sous un pion par unité, avec son nombre")


## ==============================================================================
## 2. LA CHUTE D'UN MEMBRE : LE PION RESTE, LE NOMBRE DÉCROÎT
## ==============================================================================

func test_le_tour_reste_au_pion_quand_un_membre_tombe() -> void:
	_debut("Quand un membre tombe, le suivant prend le pion à la même case et le tour reste au pion")

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 3, 3)

	var unite_en_face = null
	for unite in ecran._unites_armee:
		if not unite.est_de_la_troupe:
			unite_en_face = unite
			break
	_verifier(unite_en_face != null, "L'essai a une unité d'en face")
	if unite_en_face == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin("Quand un membre tombe, le suivant prend le pion à la même case et le tour reste au pion")
		return

	var vivants_au_depart: int = unite_en_face.nombre_de_vivants()
	_verifier(vivants_au_depart > 1, "Le groupe de l'essai a plus d'une créature")
	var actif: FicheEntite = unite_en_face.get_actif()
	var case_du_pion: Vector2i = ecran.plateau.origine_de(actif)
	var rang_avant: int = ecran.ordre.find(actif)

	# Le membre actif tombe, par la porte que tous les coups empruntent.
	actif.subir_degats(actif.pv_actuels + actif.get_pv_max_totale() + 1000)
	ecran._laisser_le_corps(actif)

	var suivant: FicheEntite = unite_en_face.get_actif()
	_verifier(suivant != null and suivant != actif, "Le pion a changé de membre actif")
	_egal(unite_en_face.nombre_de_vivants(), vivants_au_depart - 1, "Le nombre du pion a décru de un")
	_egal(
		ecran.plateau.origine_de(suivant), case_du_pion,
		"Le nouveau membre tient la MÊME case que le tombé"
	)
	_egal(
		ecran.plateau.camp_de(suivant), GameConstants.CampTactique.ENNEMIS,
		"…et le camp du pion est conservé"
	)
	_verifier(not ecran.plateau.est_posee(actif), "Le mort a quitté le plateau (pas de cadavre sous le pion)")
	_egal(
		ecran.ordre.rfind(suivant), rang_avant,
		"Le tour reste au pion : le relais garde le rang du tombé dans l'ordre"
	)
	_egal(ecran.ordre.size(), ecran.equipe.size() + ecran.groupes.size(),
		"L'ordre du tour n'a pas gagné d'entrée : le pion reste une seule unité")
	var etiquette: Label = ecran.etiquettes.get(suivant, null)
	_verifier(
		etiquette != null and etiquette.text.contains("(%d)" % unite_en_face.nombre_de_vivants()),
		"L'étiquette du pion montre le nombre décrémenté"
	)

	# On achève le groupe : le dernier tombé reste posé en cadavre, et l'unité est éliminée.
	for i in range(vivants_au_depart - 1):
		var dernier: FicheEntite = unite_en_face.get_actif()
		if dernier == null:
			break
		dernier.subir_degats(dernier.pv_actuels + dernier.get_pv_max_totale() + 1000)
		ecran._laisser_le_corps(dernier)
	_verifier(unite_en_face.est_eliminee(), "Le groupe est éliminé quand son dernier membre tombe")

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin("Quand un membre tombe, le suivant prend le pion à la même case et le tour reste au pion")


## Combat d'armée : tuer le membre ACTIF d'un paquet ne doit pas rendre des réserves pleines.
## Le successeur reprend les réserves PARTAGÉES du groupe (MP/SP, emplacements, usages, charges
## d'objets, actions du tour) et garde seulement SES PV.
func test_le_successeur_reprend_les_reserves_partagees_et_garde_ses_pv() -> void:
	var titre := "Le successeur d'un pion reprend les réserves partagées du tombé et garde ses PV"
	_debut(titre)
	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 2, 2)
	var heros: FicheEntite = ecran.equipe[0]
	var unite: UniteGroupee = ecran._unite_de(heros)
	if unite == null or unite.membres.size() < 2:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	var actif: FicheEntite = unite.get_actif()
	var suivant: FicheEntite = null
	for membre in unite.membres:
		if membre != null and membre != actif and membre.est_vivant():
			suivant = membre
			break
	if actif == null or suivant == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	# Des réserves bien distinctes sur les deux fiches : l'actif a DÉJÀ dépensé, le suivant est neuf.
	actif.mp_actuels = 2
	actif.sp_actuels = 1
	actif.spell_slots_actuels[0] = 1
	actif.usages_rencontre = {"essai_capacite": 1}
	actif.usages_jour = {"essai_capacite": 2}
	actif.actions_restantes = 0
	actif.minor_actions_restantes = 0
	actif.mouvement_utilise = true
	suivant.mp_actuels = 9
	suivant.sp_actuels = 8
	suivant.spell_slots_actuels[0] = 4
	suivant.usages_rencontre = {"essai_capacite": 5}
	suivant.usages_jour = {"essai_capacite": 6}
	suivant.actions_restantes = 1
	suivant.minor_actions_restantes = 1
	suivant.mouvement_utilise = false
	# Les charges d'un objet équipé suivent aussi le groupe ; celui du suivant est intact.
	var objet_use := FicheItem.new()
	objet_use.nom = "Baguette de l'essai"
	objet_use.charges_actuelles = 1
	objet_use.usages_restants.append(1)
	actif.equipement[GameConstants.SlotType.MAIN_D] = objet_use
	var objet_neuf := FicheItem.new()
	objet_neuf.nom = "Baguette de l'essai"
	objet_neuf.charges_actuelles = 5
	objet_neuf.usages_restants.append(4)
	suivant.equipement[GameConstants.SlotType.MAIN_D] = objet_neuf
	# PV individuels : le tombé n'a presque plus de PV, le suivant en a beaucoup.
	actif.pv_max = 40
	actif.pv_actuels = 10
	suivant.pv_max = 60
	suivant.pv_actuels = 45

	actif.subir_degats(actif.pv_actuels + 1000)
	ecran._laisser_le_corps(actif)

	var nouveau: FicheEntite = unite.get_actif()
	_egal(nouveau, suivant, "Le successeur est bien celui qui prend le pion")
	if nouveau == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	_egal(nouveau.mp_actuels, 2, "Les MP dépensés du paquet passent au successeur")
	_egal(nouveau.sp_actuels, 1, "Les SP dépensés du paquet passent au successeur")
	_egal(nouveau.spell_slots_actuels[0], 1, "Les emplacements de sorts entamés passent au successeur")
	_egal(int(nouveau.usages_rencontre.get("essai_capacite", -1)), 1,
		"Les usages par rencontre entamés passent au successeur")
	_egal(int(nouveau.usages_jour.get("essai_capacite", -1)), 2,
		"Les usages journaliers entamés passent au successeur")
	_egal(nouveau.actions_restantes, 0, "L'action standard déjà dépensée reste dépensée")
	_egal(nouveau.minor_actions_restantes, 0, "L'action mineure déjà dépensée reste dépensée")
	_verifier(nouveau.mouvement_utilise, "Le déplacement déjà consommé reste consommé")
	var objet_repris: FicheItem = nouveau.equipement.get(GameConstants.SlotType.MAIN_D)
	_verifier(objet_repris != null, "L'objet équipé du successeur reste en place")
	if objet_repris != null:
		_egal(objet_repris.charges_actuelles, 1, "Les charges de l'objet sont celles déjà dépensées")
		_egal(objet_repris.usages_restants.size(), 1, "Le tableau d'usages de l'objet est conservé")
		if not objet_repris.usages_restants.is_empty():
			_egal(objet_repris.usages_restants[0], 1, "Les usages de l'objet sont ceux déjà dépensés")
	_egal(nouveau.pv_actuels, 45, "Le successeur garde SES PV, pas ceux du tombé")
	_egal(nouveau.pv_max, 60, "Sa réserve de PV maximale reste aussi la sienne")

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## ==============================================================================
## 3. LE MODE STRATÉGIQUE N'EST PAS TOUCHÉ
## ==============================================================================

func test_le_mode_strategique_garde_les_unites_individuelles() -> void:
	_debut("En mode stratégique, chaque créature reste une unité individuelle")

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.STRATEGIQUE, 3, 3)

	_verifier(not ecran._mode_armee, "Le mode stratégique n'est pas le combat d'armée")

	var total := 0
	for membre in ecran.equipe:
		total += 1
	for groupe in ecran.groupes:
		for membre in groupe.membres:
			total += 1
	# Les copies d'un héros groupé n'existent QU'EN combat d'armée : ici Alpha reste seule.
	_egal(ecran.plateaux_occupants().size(), total, "Chaque créature a son corps sur le plateau")
	_egal(ecran.ordre.size(), total, "…et sa propre entrée dans l'ordre du tour")

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin("En mode stratégique, chaque créature reste une unité individuelle")


## ==============================================================================
## 4. L'ARÈNE DE MISE AU POINT : LA CASE « NOMBRE » ET LE MODE TACTIQUE
## ==============================================================================

func test_l_arene_porte_la_case_nombre_et_le_mode_tactique() -> void:
	_debut("L'arène porte la case « nombre » de la troupe et le sélecteur du mode tactique")

	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	var ecran: Control = (load(ARENE) as PackedScene).instantiate()
	add_child(ecran)

	_egal(ecran._nombres_joueur.size(), ecran._choix_joueur.size(),
		"Chaque rangée de la troupe a son compteur « nombre »")
	_egal(ecran._etiquettes_nombre_joueur.size(), ecran._choix_joueur.size(),
		"…avec son libellé")
	_verifier(ecran._choix_mode != null, "L'arène propose un sélecteur de mode d'essai")

	# Le mode TACTIQUE se choisit par le sélecteur, et le mode annoncé suit.
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.TACTIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	_egal(ecran._le_mode_de_l_essai(), GameConstants.ModeDeCombat.TACTIQUE,
		"Le sélecteur impose le mode tactique à l'essai")
	_verifier(ecran._nombres_joueur[0].visible, "La case « nombre » se montre en mode tactique")

	# Le compteur voyage jusqu'à la fiche engagée.
	ecran._choix_joueur[0].selected = 1
	var nombre_voulu := 4
	ecran._nombres_joueur[0].value = nombre_voulu
	var choisis: Array[FicheEntite] = ecran._joueurs_choisis()
	_verifier(not choisis.is_empty(), "La rangée garnie donne un héros")
	if not choisis.is_empty():
		_egal(choisis[0].nombre_dans_l_unite, nombre_voulu,
			"Le nombre réglé arrive sur la fiche engagée")

	# En STRATÉGIQUE, la case reste offerte : le nombre y engage des UNITÉS INDIVIDUELLES, chacune avec sa
	# propre fiche (son corps et son tour sur le plateau), comme la quantité du camp d'en face.
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.STRATEGIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	_egal(ecran._le_mode_de_l_essai(), GameConstants.ModeDeCombat.STRATEGIQUE,
		"Le sélecteur change de mode")
	_verifier(ecran._nombres_joueur[0].visible, "La case « nombre » reste offerte en mode stratégique")
	_verifier(ecran._etiquettes_nombre_joueur[0].visible, "…avec son libellé")
	ecran._choix_joueur[0].selected = 1
	ecran._nombres_joueur[0].value = nombre_voulu
	var strategiques: Array[FicheEntite] = ecran._joueurs_choisis()
	_egal(strategiques.size(), nombre_voulu,
		"En stratégique, la case « nombre » engage autant d'unités individuelles")
	var toutes_individuelles := true
	for unite in strategiques:
		if unite == null or unite.nombre_dans_l_unite != 1:
			toutes_individuelles = false
	_verifier(toutes_individuelles, "Chacune est une unité individuelle (nombre_dans_l_unite à 1)")
	if strategiques.size() >= 2:
		_verifier(strategiques[0] != strategiques[1],
			"…et chaque exemplaire est une fiche distincte")

	# En CLASSIQUE seulement, la case se cache : ce mode applique les plafonds du jeu, sans rien à y régler.
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.CLASSIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	_verifier(not ecran._nombres_joueur[0].visible, "La case « nombre » se cache en mode classique")

	# L'arène retient le mode choisi et le nombre d'un passage à l'autre.
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.TACTIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	ecran.memoriser_les_choix()
	remove_child(ecran)
	ecran.free()
	var second: Control = (load(ARENE) as PackedScene).instantiate()
	add_child(second)
	_egal(second._le_mode_de_l_essai(), GameConstants.ModeDeCombat.TACTIQUE,
		"Le mode d'essai retenu est repris à l'ouverture suivante")
	_egal(int(second._nombres_joueur[0].value), nombre_voulu,
		"…et le nombre de la troupe aussi")

	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	remove_child(second)
	second.free()
	_fin("L'arène porte la case « nombre » de la troupe et le sélecteur du mode tactique")


## ⭐⭐⭐ LA CASE « NOMBRE » DE LA TROUPE EN STRATÉGIQUE (demande de l'auteur) : elle duplique la créature en
## UNITÉS INDIVIDUELLES, comme la quantité du camp d'en face — pas des copies rangées sous un même pion.
## L'essai va jusqu'à la troupe d'essai : l'arène étant un outil de test, elle n'est pas bornée par le plafond
## d'une équipe de la partie (`GameState.MAX_MEMBRES_PAR_EQUIPE`), quand bien même le compteur le dépasse.
func test_le_nombre_de_la_troupe_en_strategique_engage_des_unites_individuelles() -> void:
	var titre := "En stratégique, la case « nombre » de la troupe engage autant d'unités individuelles"
	_debut(titre)
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	var ecran: Control = (load(ARENE) as PackedScene).instantiate()
	add_child(ecran)

	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.STRATEGIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	ecran._choix_joueur[0].selected = 1
	# Le nombre dépasse exprès le plafond d'une équipe de la partie : le compteur du camp d'en face, lui, n'est
	# jamais borné par le plafond de cinq dans ce mode.
	var nombre_voulu: int = GameState.MAX_MEMBRES_PAR_EQUIPE + 2
	ecran._nombres_joueur[0].value = nombre_voulu
	_verifier(ecran._nombres_joueur[0].visible, "La case « nombre » est offerte en stratégique")

	var choisis: Array[FicheEntite] = ecran._joueurs_choisis()
	_egal(choisis.size(), nombre_voulu, "La rangée engage autant d'unités que le nombre réglé")
	var individuelles := true
	var fiches_distinctes: Dictionary = {}
	for unite in choisis:
		if unite == null or unite.nombre_dans_l_unite != 1:
			individuelles = false
		if unite != null:
			fiches_distinctes[unite] = true
	_verifier(individuelles, "Chacune est une unité individuelle (nombre_dans_l_unite à 1)")
	_egal(fiches_distinctes.size(), choisis.size(), "Chaque exemplaire est une fiche distincte, pas la même partagée")

	# Un monstre d'en face : sans lui, l'arène refuse de préparer un essai ordinaire (aucune rencontre).
	ecran._choix_monstre[0].selected = 1
	var systeme_du_projet: GameConstants.SystemeRegles = GameState.systeme_de_regles
	var equipe_du_projet: PartyData = GameState.equipe_active
	var slot_du_projet: int = GameState.slot_actuel
	_verifier(ecran.preparer_l_essai(), "L'essai stratégique se prépare")
	if GameState.equipe_active != null:
		_egal(GameState.equipe_active.membres.size(), nombre_voulu,
			"La troupe d'essai engage toutes les unités, même au-delà du plafond d'équipe de la partie")
	ecran._restituer()
	GameState.slot_actuel = slot_du_projet
	GameState.systeme_de_regles = systeme_du_projet
	GameState.equipe_active = equipe_du_projet

	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	remove_child(ecran)
	ecran.free()
	_fin(titre)


## ==============================================================================
## 5. L'ATTAQUE DE GROUPE : TOUT LE MONDE FRAPPE, LE JOURNAL DIT LE TOTAL ET LES PERTES
## ==============================================================================

func test_une_attaque_de_groupe_frappe_avec_tous_les_siens_et_donne_le_total_et_les_pertes() -> void:
	var titre := "Une attaque de groupe frappe avec tous les vivants, et le journal dit le total et les pertes"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 3, 4)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	_verifier(unite_hero != null and unite_monstre != null, "L'essai a ses deux unités groupées")
	if unite_hero == null or unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return

	var pv_par_membre := 10
	_mettre_les_pv_de_l_unite(unite_monstre, pv_par_membre)
	var degats_par_coup := 4
	var regles_fixes := ReglesFixes.new()
	regles_fixes.degats_fixes = degats_par_coup
	ecran.regles = regles_fixes
	# Aucune riposte dans cet essai : on regarde le coup du groupe attaquant, pas la réponse.
	unite_monstre.ripostes_restantes = 0

	var nombre_d_attaquants: int = unite_hero.nombre_de_vivants()
	var degats_attendus := degats_par_coup * nombre_d_attaquants
	var pertes_attendues := int(degats_attendus / pv_par_membre)
	var reste := degats_attendus - pertes_attendues * pv_par_membre
	var nom_attaquant_attendu: String = ecran._nom_colore_du_pion(heros)
	var nom_defenseur_attendu: String = ecran._nom_colore_du_pion(monstre)

	ecran.label_journal.text = ""
	# On passe par la VRAIE porte du clic d'un héros sur une cible (celle de `_unhandled_input`).
	await ecran._porter_les_coups_de_l_arme(heros, monstre)

	_egal(
		unite_monstre.nombre_de_vivants(), 4 - pertes_attendues,
		"Le groupe visé perd autant de membres que ses PV le permettent, pas un de plus"
	)
	var suivant: FicheEntite = unite_monstre.get_actif()
	_verifier(suivant != null, "Le groupe visé a encore un membre actif")
	if suivant != null and reste > 0:
		_egal(
			suivant.pv_actuels, pv_par_membre - reste,
			"Le surplus du coup passe au membre suivant, qui prend le pion"
		)
	var ligne_attendue := JournalDeCombat.ligne_attaque_en_groupe(
		nom_attaquant_attendu, nom_defenseur_attendu, degats_attendus, pertes_attendues, true,
		nombre_d_attaquants
	)
	_egal(
		ecran.label_journal.text, ligne_attendue,
		"Le journal du combat d'armée écrit une seule ligne : total des dégâts et pertes"
	)
	_verifier(
		not ecran.label_journal.text.contains(Traduction.texte(JournalDeCombat.MOT_DU_JET)),
		"Ce n'est pas la ligne d'un coup ordinaire : elle ne raconte pas les jets un par un"
	)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## ==============================================================================
## 6. LA RIPOSTE D'UN GROUPE : UNE PAR DÉFAUT, AU CONTACT, REMISE AU DÉBUT DE SON TOUR
## ==============================================================================

func test_un_groupe_riposte_au_contact_une_fois_puis_retrouve_sa_riposte_a_son_tour() -> void:
	var titre := "Un groupe riposte au contact, s'épuise, ne riposte pas dehors, et retrouve sa riposte à son tour"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 3, 4)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	_verifier(unite_hero != null and unite_monstre != null, "L'essai a ses deux unités groupées")
	if unite_hero == null or unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return

	_mettre_les_pv_de_l_unite(unite_hero, 100)
	_mettre_les_pv_de_l_unite(unite_monstre, 100)
	var degats_par_coup := 2
	var regles_fixes := ReglesFixes.new()
	regles_fixes.degats_fixes = degats_par_coup
	ecran.regles = regles_fixes

	_egal(
		unite_hero.ripostes_restantes, ReglesArmee.RIPOSTES_PAR_DEFAUT,
		"Un groupe commence son combat avec le nombre de ripostes par défaut"
	)
	var monstre_actif: FicheEntite = unite_monstre.get_actif()
	var heros_actif: FicheEntite = unite_hero.get_actif()
	_verifier(
		_amener_au_contact(ecran, monstre_actif, heros_actif),
		"Le groupe d'en face peut se placer au contact du héros"
	)

	# 1. ATTAQUE AU CONTACT : le groupe visé riposte, une seule fois, avec son attaque de base.
	# La porte du monstre (`_porter_ses_coups`, celle de l'IA) paie son action puis frappe en groupe.
	# `unite_active` est le monstre : c'est le contrat de son tour (l'attente de fin de coup est
	# celle d'un adversaire, jamais celle d'un héros).
	ecran.unite_active = monstre_actif
	ecran.label_journal.text = ""
	await ecran._porter_ses_coups(monstre_actif, heros_actif)
	_egal(
		unite_hero.ripostes_restantes, 0,
		"Le groupe attaqué a dépensé UNE riposte"
	)
	_egal(
		unite_monstre.ripostes_restantes, ReglesArmee.RIPOSTES_PAR_DEFAUT,
		"La riposte du héros ne donne pas lieu à une riposte du monstre : pas de riposte sur une riposte"
	)
	var lignes: PackedStringArray = ecran.label_journal.text.split("\n")
	_egal(lignes.size(), 2, "Le journal porte la ligne de l'attaque ET celle de la riposte")
	if lignes.size() == 2:
		var ligne_riposte_attendue := JournalDeCombat.ligne_riposte_en_groupe(
			ecran._nom_colore_du_pion(heros_actif),
			ecran._nom_colore_du_pion(monstre_actif),
			degats_par_coup * unite_hero.nombre_de_vivants(),
			0,
			true,
			0,
			unite_hero.nombre_de_vivants()
		)
		_egal(lignes[1], ligne_riposte_attendue,
			"La riposte dit son auteur, son total de dégâts et ce qu'il reste de ripostes")

	# 2. DEUXIÈME ATTAQUE DU MÊME TOUR : plus de riposte à dépenser.
	ActionsDeCombat.reinitialiser_le_tour(monstre_actif)
	ecran.unite_active = monstre_actif
	ecran.label_journal.text = ""
	await ecran._porter_ses_coups(monstre_actif, heros_actif)
	_egal(
		ecran.label_journal.text.split("\n").size(), 1,
		"Sans riposte restante, la seconde attaque n'écrit que sa propre ligne"
	)
	var mot_riposte := String(TranslationServer.translate("COMBAT_LOG_LIGNE_RIPOSTE_EN_GROUPE_TEXT_RIPOSTES_RESTANTES")).get_slice(" ", 0)
	_verifier(
		not ecran.label_journal.text.contains(mot_riposte),
		"…et ne mentionne aucune riposte"
	)

	# 3. LE DÉBUT DU TOUR DU GROUPE LUI REND TOUTES SES RIPOSTES.
	ecran.unite_active = heros_actif
	ecran._ouvrir_la_main()
	_egal(
		unite_hero.ripostes_restantes, ReglesArmee.RIPOSTES_PAR_DEFAUT,
		"Le début du tour du groupe remet ses ripostes à neuf"
	)

	# 4. HORS DU CONTACT : un groupe ne riposte pas à un tir à distance.
	var loin := _case_libre_a_distance(ecran, heros_actif, GameConstants.CASES_DU_CONTACT + 1)
	_verifier(loin != Vector2i(-1, -1), "Une case libre existe à une distance au-delà du contact")
	if loin != Vector2i(-1, -1):
		ecran._deplacer(monstre_actif, loin)
		ecran._on_mouvement_termine()
		ActionsDeCombat.reinitialiser_le_tour(monstre_actif)
		ecran.unite_active = monstre_actif
		ecran.label_journal.text = ""
		await ecran._porter_ses_coups(monstre_actif, heros_actif)
		_egal(
			unite_hero.ripostes_restantes, ReglesArmee.RIPOSTES_PAR_DEFAUT,
			"Une attaque hors du contact ne consomme aucune riposte"
		)
		_verifier(
			not ecran.label_journal.text.contains(Traduction.texte("riposte")),
			"…et le journal n'écrit pas de riposte"
		)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## ==============================================================================
## 7. L'ARME À DISTANCE AU CORPS À CORPS : LA MOITIÉ DES DÉGÂTS, SAUF CAPACITÉ SPÉCIALE
## ==============================================================================

func test_une_arme_a_distance_perd_la_moitie_au_contact_sauf_capacite_speciale() -> void:
	var titre := "Une arme à distance au contact divise ses dégâts par deux, sauf avec la capacité qui l'exempte"
	_debut(titre)

	# 1. LA RÈGLE PURE : qui est à distance, où la pénalité s'applique, et ce qui l'annule.
	var archer := _un_heros("Tireur de l'essai")
	var arc := _un_arc_de_l_essai()
	var pose: Dictionary = archer.equiper_item(arc, GameConstants.SlotType.MAIN_D)
	_verifier(bool(pose.get("succes", false)), "L'arc de l'essai s'équipe dans la main droite")
	_verifier(ReglesArmee.arme_a_distance(archer), "La propriété DISTANCE fait de cet arc une arme à distance")

	var contact := GameConstants.CASES_DU_CONTACT
	_egal(
		ReglesArmee.facteur_des_degats(archer, contact),
		ReglesArmee.FACTEUR_ARME_A_DISTANCE_AU_CONTACT,
		"Au contact, l'arme à distance encaisse la pénalité"
	)
	_egal(
		ReglesArmee.facteur_des_degats(archer, contact + 1), 1.0,
		"Au-delà du contact, la pénalité ne s'applique pas"
	)
	var degats_essai := 5
	_egal(
		ReglesArmee.appliquer_le_facteur(degats_essai, ReglesArmee.FACTEUR_ARME_A_DISTANCE_AU_CONTACT),
		int(float(degats_essai) * ReglesArmee.FACTEUR_ARME_A_DISTANCE_AU_CONTACT),
		"Le facteur divise les dégâts, arrondis vers le bas"
	)

	var technique := FicheCapacite.new()
	technique.nom = "Tir à bout portant de l'essai"
	technique.ignore_la_penalite_de_contact = true
	archer.capacites_innées.append(technique)
	_verifier(
		ReglesArmee.ignore_la_penalite_de_contact(archer),
		"La capacité spéciale est lue sur les capacités connues du porteur"
	)
	_egal(
		ReglesArmee.facteur_des_degats(archer, contact), 1.0,
		"…et elle annule la pénalité au contact"
	)

	var epeiste := _un_heros("Bretteur de l'essai")
	var epee := FicheItem.new()
	epee.nom = "Épée de l'essai"
	epee.type = GameConstants.TypeItem.ARME
	epee.emplacement = GameConstants.SlotType.MAIN_D
	epeiste.equiper_item(epee, GameConstants.SlotType.MAIN_D)
	_egal(
		ReglesArmee.facteur_des_degats(epeiste, contact), 1.0,
		"Une arme de mêlée ne subit aucune pénalité au contact"
	)

	# 2. LE MÊME ESSAI PAR L'ÉCRAN : la pénalité est bien celle du coup de groupe.
	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 2, 2)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	_verifier(unite_hero != null and unite_monstre != null, "L'essai d'écran a ses deux unités")
	if unite_hero != null and unite_monstre != null:
		_mettre_les_pv_de_l_unite(unite_hero, 100)
		_mettre_les_pv_de_l_unite(unite_monstre, 100)
		for membre in unite_hero.membres:
			if membre != null:
				membre.equiper_item(_un_arc_de_l_essai(), GameConstants.SlotType.MAIN_D)
		var degats_fixes := 5
		var regles_fixes := ReglesFixes.new()
		regles_fixes.degats_fixes = degats_fixes
		ecran.regles = regles_fixes
		unite_monstre.ripostes_restantes = 0
		var heros_actif: FicheEntite = unite_hero.get_actif()
		var monstre_actif: FicheEntite = unite_monstre.get_actif()
		_verifier(
			_amener_au_contact(ecran, heros_actif, monstre_actif),
			"Le groupe tireur peut venir au contact de sa cible"
		)
		var membres_du_tireur: int = unite_hero.nombre_de_vivants()
		var degats_contact := ReglesArmee.appliquer_le_facteur(
			degats_fixes, ReglesArmee.FACTEUR_ARME_A_DISTANCE_AU_CONTACT
		) * membres_du_tireur
		ecran.label_journal.text = ""
		await ecran._porter_les_coups_de_l_arme(heros_actif, monstre_actif)
		_verifier(
			ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(degats_contact, 0)),
			"Au contact, le journal du groupe annonce la moitié des dégâts (%s)"
			% ecran.label_journal.text
		)

		# La même attaque, la capacité spéciale en plus : les dégâts sont entiers.
		for membre in unite_hero.membres:
			if membre == null:
				continue
			var exemption := FicheCapacite.new()
			exemption.nom = "Tir à bout portant de l'essai"
			exemption.ignore_la_penalite_de_contact = true
			membre.capacites_innées.append(exemption)
		var degats_sans_penalite := degats_fixes * membres_du_tireur
		ecran.label_journal.text = ""
		await ecran._porter_les_coups_de_l_arme(heros_actif, monstre_actif)
		_verifier(
			ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(degats_sans_penalite, 0)),
			"Avec la capacité spéciale, le journal annonce les dégâts entiers (%s)"
			% ecran.label_journal.text
		)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## ==============================================================================
## 8. LES ATTAQUES MULTIPLES PAR MEMBRE : TOUS LES COUPS SONT PORTÉS
## ==============================================================================

func test_chaque_membre_d_un_groupe_porte_toutes_ses_attaques() -> void:
	var titre := "Chaque membre d'un groupe porte toutes ses attaques du tour (4 guerriers × 4 attaques = 16)"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 4, 4)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	_verifier(unite_hero != null and unite_monstre != null, "L'essai a ses deux unités groupées")
	if unite_hero == null or unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return

	# L'essai FIXE le nombre d'attaques par membre (une valeur d'essai, pas une donnée du jeu).
	var attaques_par_membre := 4
	for membre in unite_hero.membres:
		if membre != null:
			membre.nb_attaques = attaques_par_membre
	_mettre_les_pv_de_l_unite(unite_monstre, 1000)
	var degats_par_coup := 2
	var regles_fixes := ReglesFixes.new()
	regles_fixes.degats_fixes = degats_par_coup
	ecran.regles = regles_fixes
	unite_monstre.ripostes_restantes = 0

	var membres_actifs: int = unite_hero.nombre_de_vivants()
	var coups_attendus: int = membres_actifs * attaques_par_membre
	var degats_attendus: int = coups_attendus * degats_par_coup
	ecran.label_journal.text = ""
	await ecran._porter_les_coups_de_l_arme(heros, monstre)
	_egal(
		regles_fixes.appels, coups_attendus,
		"La résolution jette bien tous les coups de tous les membres du groupe"
	)
	_verifier(
		ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(degats_attendus, 0)),
		"Le journal compte la totalité des coups (%s)" % ecran.label_journal.text
	)
	_verifier(
		ecran.label_journal.text.contains("(%d " % coups_attendus),
		"…et il annonce le nombre d'attaques du groupe (%s)" % ecran.label_journal.text
	)

	# Le même mécanisme pour une créature à plusieurs attaques naturelles (`_porter_ses_coups`).
	var monstre_actif: FicheEntite = unite_monstre.get_actif()
	for membre in unite_monstre.membres:
		if membre != null:
			membre.nb_attaques = attaques_par_membre
	_mettre_les_pv_de_l_unite(unite_hero, 1000)
	unite_hero.ripostes_restantes = 0
	regles_fixes.appels = 0
	ActionsDeCombat.reinitialiser_le_tour(monstre_actif)
	ecran.unite_active = monstre_actif
	ecran.label_journal.text = ""
	await ecran._porter_ses_coups(monstre_actif, heros)
	var coups_monstre: int = unite_monstre.nombre_de_vivants() * attaques_par_membre
	_egal(
		regles_fixes.appels, coups_monstre,
		"Une créature groupée porte, elle aussi, toutes ses attaques par membre"
	)
	_verifier(
		ecran.label_journal.text.contains(
			JournalDeCombat.bilan_du_groupe(coups_monstre * degats_par_coup, 0)
		),
		"…et le journal en donne le total (%s)" % ecran.label_journal.text
	)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## ==============================================================================
## 9. LA GRILLE HEXAGONALE DU MODE TACTIQUE
## ==============================================================================

func test_le_mode_tactique_joue_sur_une_grille_hexagonale() -> void:
	var titre := "Le mode TACTIQUE joue sur une grille hexagonale à six voisines ; STRATÉGIQUE garde la carrée"
	_debut(titre)

	# 1. LA GÉOMÉTRIE PURE : six voisines, distance cubique, un pas = un anneau.
	var plateau := PlateauTactique.new(9, 9, PlateauTactique.Geometrie.HEXAGONALE)
	_verifier(plateau.est_hexagonale(), "Un plateau hexagonal le dit")
	var centre := Vector2i(4, 4)
	_egal(plateau.distance(centre, centre), 0, "Une case hexagonale est à zéro d'elle-même")
	var voisines: Array[Vector2i] = plateau.voisines_de(centre)
	_egal(voisines.size(), 6, "Une case hexagonale a SIX voisines, pas huit")
	for voisine in voisines:
		_egal(plateau.distance(centre, voisine), 1, "Chaque voisine est à un hexagone")
	var atteignables := plateau.cases_accessibles(centre, 1, [] as Array[Vector2i], null)
	_egal(atteignables.size(), 7, "Avec un point de mouvement : la case et ses six voisines")
	_egal(
		plateau.cases_a_portee(centre, 1, 1).size(), 6,
		"À portée 1, exactement les six voisines"
	)
	_egal(
		plateau.cases_a_portee(centre, 0, 1).size(), 7,
		"À portée 0..1, la case comprise"
	)
	# La conversion pixel ↔ hexagone retrouve CHAQUE centre du plateau.
	for y in range(plateau.hauteur):
		for x in range(plateau.largeur):
			var case_visee := Vector2i(x, y)
			_egal(
				plateau.case_de_pixels(plateau.centre_en_pixels(case_visee)), case_visee,
				"Le centre d'un hexagone retombe sur sa case %s" % str(case_visee)
			)
	_egal(plateau.polygone_de_case(centre).size(), 6, "Une case hexagonale se dessine en six sommets")
	_verifier(plateau.taille_en_pixels().x > 0.0 and plateau.taille_en_pixels().y > 0.0,
		"Le plateau hexagonal annonce une taille en pixels")

	# Une forme de zone hexagonale suit les anneaux : un burst 1 = centre + six voisines.
	var burst := ReglesTactiques.cases_d_une_forme(
		GameConstants.FormeDeZone.BURST, 1, centre, centre, Vector2i.ZERO, plateau
	)
	_egal(burst.size(), 7, "Un burst 1 sur grille hexagonale couvre le centre et ses six voisines")

	# 2. L'ÉCRAN : le mode TACTIQUE crée un plateau hexagonal, STRATÉGIQUE un plateau carré.
	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 1, 1)
	_verifier(ecran.plateau.est_hexagonale(), "En mode TACTIQUE, l'écran joue sur la grille hexagonale")
	ecran.queue_free()
	_rendre_le_mode(avant)

	avant = _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE)
	var strategique: Variant = _une_partie(GameConstants.ModeDeCombat.STRATEGIQUE, 1, 1)
	_verifier(not strategique.plateau.est_hexagonale(),
		"En mode STRATÉGIQUE, la grille reste carrée")
	_egal(
		strategique.plateau.distance(Vector2i(0, 0), Vector2i(1, 1)),
		PlateauTactique.distance_carree(Vector2i(0, 0), Vector2i(1, 1)),
		"…et sa distance reste la diagonale à 1,5 case d'avant"
	)
	strategique.queue_free()
	_rendre_le_mode(avant)

	_fin(titre)


## ==============================================================================
## 10. L'IA VOIT UN GROUPE COMME UN SEUL PERSONNAGE
## ==============================================================================

func test_l_ia_voit_un_groupe_comme_un_seul_personnage() -> void:
	var titre := "Un groupe de centaines de membres ne présente qu'UN occupant à l'IA et au ciblage"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var quantite_du_groupe := 250
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 2, quantite_du_groupe)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	_verifier(unite_monstre != null and unite_monstre.membres.size() == quantite_du_groupe,
		"L'essai monte un groupe de %d créatures" % quantite_du_groupe)
	if unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return

	var unites_attendues: int = int(ecran.equipe.size()) + int(ecran.groupes.size())
	var occupants: Array = ecran.plateaux_occupants()
	_egal(
		occupants.size(), unites_attendues,
		"Le ciblage ne voit qu'un pion par unité, jamais les réserves du groupe"
	)
	var active: FicheEntite = unite_monstre.get_actif()
	_verifier(occupants.has(active), "C'est le membre ACTIF du groupe qui occupe le plateau")
	for occupant in occupants:
		_verifier(
			ecran.plateau.est_posee(occupant),
			"Chaque occupant rendu par `plateaux_occupants` est bien un corps posé"
		)
	# Tous les membres (même les réserves) retrouvent leur unité par l'index, sans balayage.
	for membre in unite_monstre.membres:
		_egal(ecran._unite_de(membre), unite_monstre, "Un membre du groupe retrouve son unité")
	# L'initiative ne compte qu'une entrée par pion.
	var pour_l_initiative: Array = ecran._les_combattants_pour_l_initiative()
	_egal(pour_l_initiative.size(), unites_attendues, "L'initiative compte un pion par unité")
	# La cible la plus proche est un représentant posé, pas un membre en réserve.
	var heros_actif: FicheEntite = ecran.equipe[0]
	var cible: FicheEntite = ecran._cible_la_plus_proche(heros_actif)
	_verifier(cible != null and ecran.plateau.est_posee(cible),
		"L'IA cible un occupant du plateau, pas une réserve invisible")

	# La décision complète d'un monstre contre ce groupe reste rapide (le défaut mesuré était
	# de plusieurs SECONDES contre 1000 membres). Le seuil est large exprès : il garde la
	# régression O(n²) sans jamais gêner une machine lente.
	var debut := Time.get_ticks_msec()
	ecran._cible_la_plus_proche(heros_actif)
	ecran._choix_du_pouvoir(heros_actif)
	ecran._cibles_a_portee(heros_actif)
	var duree := Time.get_ticks_msec() - debut
	_verifier(duree < 1500, "Le ciblage d'un groupe de %d reste instantané (%d ms)" % [quantite_du_groupe, duree])

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## ==============================================================================
## 11. LES CAPACITÉS EN MODE ARMÉE — RÈGLES DE PAQUET (A à E)
## ==============================================================================

## Une capacité d'essai qui porte UN effet — aucun identifiant ni nom du catalogue n'est lu.
func _capacite_d_essai(nom: String, effet: EffetCapacite) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.type_action = GameConstants.TypeAction.STANDARD
	cap.cible = GameConstants.Target.ENEMY
	cap.cible_plateau = GameConstants.Target.ENEMY
	cap.no_attack = true
	cap.range_squares = 10
	cap.effets.append(effet)
	return cap


func _effet_d_essai(type_effet: GameConstants.Effect, formule: String = "4") -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	effet.chance = 100
	return effet


func _statut_d_essai() -> String:
	var tous := Statuts.get_tous()
	return str(tous[0].id) if not tous.is_empty() else ""


## A) Dégâts sur cible UNIQUE : chaque créature du paquet lance, avec son jet d'attaque et ses
## dégâts à elle, et les dégâts se répartissent sur le paquet visé.
func test_les_degats_d_une_cible_unique_lancent_autant_de_fois_que_de_lanceurs() -> void:
	var titre := "A) Dégâts cible unique : chaque créature du paquet lance (jet d'attaque et dégâts à elle)"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 3, 4)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	if unite_hero == null or unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	_mettre_les_pv_de_l_unite(unite_monstre, 20)
	var regles_fixes := ReglesD20Fixes.new()
	regles_fixes.touche = true
	ecran.regles = regles_fixes

	var effet := _effet_d_essai(GameConstants.Effect.DAMAGE, "4")
	var cap := _capacite_d_essai("Trait de l'essai", effet)
	cap.no_attack = false
	cap.is_spell_attack = true
	# Un pouvoir à JET D'ATTAQUE : chaque membre en jette un (règle des attaques de groupe).
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap }
	ecran.label_journal.text = ""
	var parti: bool = ecran._lancer_sur([monstre] as Array[FicheEntite])
	_verifier(parti, "La capacité part depuis le paquet")
	var nb_lanceurs: int = unite_hero.nombre_de_vivants()
	_egal(regles_fixes.appels_touche, nb_lanceurs,
		"Un jet d'attaque par créature du paquet (attendu %d)" % nb_lanceurs)
	var degats_attendus := 4 * nb_lanceurs
	_egal(unite_monstre.get_actif().pv_actuels, 20 - degats_attendus,
		"Les dégâts de tous les lanceurs se cumulent sur le paquet visé")
	_verifier(
		ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(degats_attendus, 0)),
		"Le journal donne le total et les pertes du paquet (%s)" % ecran.label_journal.text
	)
	_verifier(
		ecran.label_journal.text.contains("(%d lancers)" % nb_lanceurs),
		"…et le nombre de lancers (%s)" % ecran.label_journal.text
	)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## B) Dégâts de ZONE : zone réduite de moitié, dégâts STANDARDS (aucun +20 %), X lancers pour X
## lanceurs, mais UN SEUL jet de sauvegarde par créature AFFECTÉE (le résultat vaut pour tous les
## lancers). Le journal donne aussi le taux de sauvegardes réussies et les créatures affectées.
func test_les_degats_de_zone_reduisent_la_zone_et_ne_lancent_qu_une_sauvegarde_par_creature() -> void:
	var titre := "B) Zone : moitié de zone, dégâts standards, X lancers et une seule sauvegarde par créature"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 2, 4)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	if unite_hero == null or unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	_mettre_les_pv_de_l_unite(unite_monstre, 100)

	# La règle PURE de la zone : 4 → 2 (moitié), jamais zéro.
	var effet := _effet_d_essai(GameConstants.Effect.DAMAGE, "10")
	effet.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	var cap := _capacite_d_essai("Souffle de l'essai", effet)
	cap.forme_de_zone = GameConstants.FormeDeZone.BURST
	cap.taille_de_zone = 4
	_egal(ReglesArmee.taille_de_zone_armee(cap), 2, "La zone de 4 est réduite de moitié à 2")
	_egal(ecran._taille_de_zone(cap), 2, "L'écran lit la taille réduite en mode TACTIQUE")
	cap.largeur_de_zone = 6
	_egal(ReglesArmee.largeur_de_zone_armee(cap), 3, "La largeur de 6 est réduite de moitié à 3, comme la taille")
	_egal(ecran._largeur_de_zone(cap), 3, "L'écran lit la largeur réduite en mode TACTIQUE")
	cap.largeur_de_zone = 0
	_egal(ReglesArmee.largeur_de_zone_armee(cap), 0, "Une largeur de fiche à 0 reste AUTOMATIQUE en TACTIQUE")
	_egal(ecran._largeur_de_zone(cap), 0, "…et l'écran la transmet telle quelle à la règle des formes")
	_egal(ReglesArmee.famille_de_la_capacite(cap), ReglesArmee.FamilleDeCapacite.DEGATS_ZONE,
		"La capacité est reconnue comme dégâts de zone")

	# 4 créatures adverses : 2 ratent, 2 réussissent — le motif est consommé UNE fois par créature.
	var regles_fixes := ReglesFixes.new()
	regles_fixes.sauvegardes_reussies = [false, true, false, true] as Array[bool]
	ecran.regles = regles_fixes
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap }
	ecran.label_journal.text = ""
	var parti: bool = ecran._lancer_sur([monstre] as Array[FicheEntite])
	_verifier(parti, "La capacité de zone part depuis le paquet")
	var nb_lanceurs: int = unite_hero.nombre_de_vivants()
	var nb_creatures: int = unite_monstre.nombre_de_vivants()
	_egal(regles_fixes.jets_de_sauvegarde, nb_creatures,
		"Un seul jet de sauvegarde par créature adverse, quel que soit le nombre de lancers")
	_verifier(nb_lanceurs > 1, "L'essai a bien plusieurs lanceurs dans le paquet")
	# 10 dégâts STANDARDS par lancer : deux lancers = 20 pour une créature qui rate, 10 pour celle
	# qui réussit (5 par lancer, moitié de la valeur tirée avant tout bonus).
	var par_lancer := 10
	var par_lancer_reussi := int(float(par_lancer) / 2.0)
	var total_attendu := 0
	for i in range(unite_monstre.membres.size()):
		var membre: FicheEntite = unite_monstre.membres[i]
		if membre == null:
			continue
		var a_rate: bool = not bool(regles_fixes.sauvegardes_reussies[i % regles_fixes.sauvegardes_reussies.size()])
		var degats_membre := (par_lancer if a_rate else par_lancer_reussi) * nb_lanceurs
		total_attendu += degats_membre
		_egal(membre.pv_actuels, 100 - degats_membre,
			"La créature %d encaisse le total de tous les lancers, moitié si elle a réussi sa sauvegarde" % i)
	_verifier(
		ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(total_attendu, 0)),
		"Le journal donne le total de la zone (%s)" % ecran.label_journal.text
	)
	_verifier(
		ecran.label_journal.text.contains(JournalDeCombat.mention_des_sauvegardes_et_des_affectees(2, 4, 4)),
		"Le journal précise les sauvegardes réussies et les créatures affectées (%s)" % ecran.label_journal.text
	)
	_verifier(
		ecran.label_journal.text.contains("(%d lancers)" % nb_lanceurs),
		"…et le nombre de lancers (%s)" % ecran.label_journal.text
	)
	ecran.queue_free()

	# Cas d'une sauvegarde qui ANNULE les dégâts : les créatures qui ont réussi ne prennent RIEN,
	# celles qui ont raté prennent tout le cumul des lancers, sans bonus de zone.
	ecran = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 2, 4)
	heros = ecran.equipe[0]
	unite_hero = ecran._unite_de(heros)
	monstre = ecran.groupes[0].membres[0]
	unite_monstre = ecran._unite_de(monstre)
	_mettre_les_pv_de_l_unite(unite_monstre, 100)
	var effet_annule := _effet_d_essai(GameConstants.Effect.DAMAGE, "10")
	effet_annule.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet_annule.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	var cap_annule := _capacite_d_essai("Souffle annulable de l'essai", effet_annule)
	cap_annule.forme_de_zone = GameConstants.FormeDeZone.BURST
	cap_annule.taille_de_zone = 4
	regles_fixes = ReglesFixes.new()
	regles_fixes.sauvegardes_reussies = [false, true, false, true] as Array[bool]
	ecran.regles = regles_fixes
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap_annule }
	_verifier(ecran._lancer_sur([monstre] as Array[FicheEntite]), "Le souffle annulable part")
	_egal(regles_fixes.jets_de_sauvegarde, 4, "Toujours un seul jet de sauvegarde par créature")
	var total_annule := 0
	for i in range(unite_monstre.membres.size()):
		var membre_annule: FicheEntite = unite_monstre.membres[i]
		var a_rate_annule: bool = not bool(regles_fixes.sauvegardes_reussies[i % regles_fixes.sauvegardes_reussies.size()])
		var degats_annule := (par_lancer * unite_hero.nombre_de_vivants()) if a_rate_annule else 0
		total_annule += degats_annule
		_egal(membre_annule.pv_actuels, 100 - degats_annule,
			"Sauvegarde ANNULE : la créature %d ne prend rien si elle réussit, tout si elle rate" % i)
	_verifier(ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(total_annule, 0)),
		"Le journal compte le total réellement encaissé (%s)" % ecran.label_journal.text)
	_verifier(
		ecran.label_journal.text.contains(JournalDeCombat.mention_des_sauvegardes_et_des_affectees(2, 4, 4)),
		"Le journal annonce 50 %% de sauvegardes réussies et 4 créatures affectées (%s)" % ecran.label_journal.text)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## B) Une zone qui achève toutes ses cibles avant le dernier lanceur garde quand même le compte
## des X lanceurs du paquet dans le journal : le paquet a lancé X fois, pas seulement les lancers
## qui avaient encore une cible vivante.
func test_une_zone_qui_acheve_ses_cibles_compte_quand_meme_tous_les_lanceurs_du_paquet() -> void:
	var titre := "B) Zone : X lancers annoncés même si les cibles tombent avant le dernier lanceur"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 4, 3)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	if unite_hero == null or unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	var par_lancer := 10
	var pv_des_cibles := par_lancer + int(float(par_lancer) / 2.0)
	_mettre_les_pv_de_l_unite(unite_monstre, pv_des_cibles)
	var nb_creatures: int = unite_monstre.nombre_de_vivants()
	var nb_lanceurs: int = unite_hero.nombre_de_vivants()
	_verifier(nb_lanceurs > 2, "L'essai a plus de lanceurs que de lancers utiles")
	var effet := _effet_d_essai(GameConstants.Effect.DAMAGE, str(par_lancer))
	var cap := _capacite_d_essai("Zone qui achève ses cibles", effet)
	cap.forme_de_zone = GameConstants.FormeDeZone.BURST
	cap.taille_de_zone = 4
	var regles_fixes := ReglesFixes.new()
	ecran.regles = regles_fixes
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap }
	ecran.label_journal.text = ""
	_verifier(ecran._lancer_sur([monstre] as Array[FicheEntite]), "La capacité de zone part depuis le paquet")
	_verifier(unite_monstre.est_eliminee(), "Les créatures de la zone tombent avant le dernier lanceur")
	var total_attendu := par_lancer * nb_creatures * 2
	_verifier(
		ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(total_attendu, nb_creatures)),
		"Le journal donne le total réellement encaissé (%s)" % ecran.label_journal.text
	)
	_verifier(
		ecran.label_journal.text.contains("(%d lancers)" % nb_lanceurs),
		"Le journal compte tous les lanceurs du paquet (%s)" % ecran.label_journal.text
	)
	_verifier(
		ecran.label_journal.text.contains(
			JournalDeCombat.mention_des_sauvegardes_et_des_affectees(0, 0, nb_creatures)),
		"Le journal annonce les créatures affectées (%s)" % ecran.label_journal.text
	)
	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## B, valeurs) La sauvegarde d'une créature d'une zone se juge sur la VALEUR TIRÉE, avant le bonus du
## lanceur : moitié d'abord, puis bonus, puis mitigation. C'est l'ordre de tout le jeu (voir
## `ApplicationEffets.degats_finaux_sur_les_pv`) ; l'ancien calcul qui coupait en deux le dégât DÉJÀ
## augmenté du lanceur donnait un nombre différent dès qu'il y avait un bonus.
func test_les_degats_de_zone_d_une_creature_qui_reussit_sa_sauvegarde_suivent_la_regle_de_la_moitie() -> void:
	var titre := "B) Zone : la sauvegarde réussie coupe la valeur AVANT le bonus de dégâts du lanceur"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 2, 2)
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	if unite_hero == null or unite_monstre == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	_mettre_les_pv_de_l_unite(unite_monstre, 100)
	for membre_hero: FicheEntite in unite_hero.membres:
		if membre_hero != null:
			membre_hero.bonus_degats += 3
	var bonus: int = heros.degats_augmentes(0, monstre)
	_verifier(bonus > 0, "Le lanceur porte un bonus de dégâts pour l'essai")

	var effet := _effet_d_essai(GameConstants.Effect.DAMAGE, "10")
	effet.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	var cap := _capacite_d_essai("Souffle avec bonus de l'essai", effet)
	cap.forme_de_zone = GameConstants.FormeDeZone.BURST
	cap.taille_de_zone = 4

	# Le crash signalé : `IaDeMonstre` rend un Array NU dans `choix["cibles"]`, que GDScript refuse
	# d'affecter à un `Array[FicheEntite]` — `_cibles_du_choix` le convertit et écarte le reste.
	var cibles_brutes: Array = [monstre, "pas une fiche"] as Array
	var cibles_typees: Array[FicheEntite] = ecran._cibles_du_choix({"cibles": cibles_brutes})
	_egal(cibles_typees.size(), 1, "Un choix d'IA rend une liste typée, sans les intrus")
	if not cibles_typees.is_empty():
		_egal(cibles_typees[0], monstre, "…et elle garde la cible du choix")

	var regles_fixes := ReglesFixes.new()
	regles_fixes.sauvegardes_reussies = [false, true] as Array[bool]
	ecran.regles = regles_fixes
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap }
	_verifier(ecran._lancer_sur([monstre] as Array[FicheEntite]), "La capacité de zone avec bonus part")
	var nb_lanceurs: int = unite_hero.nombre_de_vivants()
	var valeur := 10
	var par_lancer_rate := valeur + bonus
	var par_lancer_reussi := int(float(valeur) / 2.0) + bonus
	_verifier(par_lancer_reussi != int(float(par_lancer_rate) / 2.0),
		"L'essai distingue bien la moitié AVANT bonus de la moitié APRÈS bonus")
	for i in range(unite_monstre.membres.size()):
		var membre: FicheEntite = unite_monstre.membres[i]
		if membre == null:
			continue
		var reussi: bool = bool(regles_fixes.sauvegardes_reussies[i % regles_fixes.sauvegardes_reussies.size()])
		var attendu := (par_lancer_reussi if reussi else par_lancer_rate) * nb_lanceurs
		_egal(membre.pv_actuels, 100 - attendu,
			"La créature %d encaisse la valeur de chaque lancer, moitié avant bonus si elle réussit" % i)

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## B, plafond) Le nombre de créatures affectées par une zone est plafonné au ratio attaquant /
## défenseur : X lanceurs × Y' CASES de la surface de la zone effective (la forme réduite, comptée
## en cases couvertes — pas son rayon). Les créatures hors plafond ne font même pas de jet de
## sauvegarde et gardent tous leurs PV.
func test_une_zone_plafonne_les_creatures_affectees_au_ratio_attaquants_surface() -> void:
	var titre := "B) Zone : plafond de créatures affectées = X lanceurs × Y' cases de surface"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var second_groupe := {
		"fiche": _un_monstre("Second Griffu"),
		"quantite": 20,
		"distance": GameConstants.Distance.CLOSE,
	}
	# UN lanceur : avec une surface réduite de quelques cases, le plafond tombe sous les 30 créatures.
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 1, 10, [second_groupe])
	var heros: FicheEntite = ecran.equipe[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	if unite_hero == null or ecran.groupes.size() < 2:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	var unite_a: UniteGroupee = ecran._unite_de(ecran.groupes[0].membres[0])
	var unite_b: UniteGroupee = ecran._unite_de(ecran.groupes[1].membres[0])
	if unite_a == null or unite_b == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	_mettre_les_pv_de_l_unite(unite_a, 100)
	_mettre_les_pv_de_l_unite(unite_b, 100)

	var effet := _effet_d_essai(GameConstants.Effect.DAMAGE, "10")
	effet.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	var cap := _capacite_d_essai("Souffle plafonné de l'essai", effet)
	cap.forme_de_zone = GameConstants.FormeDeZone.BURST
	# Taille brute 2 → réduite 1 : un burst d'UN anneau couvre PLUSIEURS cases sur la grille
	# hexagonale (le centre et ses voisins), et c'est cette SURFACE en cases qui compte.
	cap.taille_de_zone = 2
	var taille_reduite := ReglesArmee.taille_de_zone_armee(cap)
	_egal(taille_reduite, 1, "La taille réduite du burst de l'essai vaut 1")
	var centre := Vector2i(int(ecran.plateau.largeur) / 2, int(ecran.plateau.hauteur) / 2)
	var cases: Array[Vector2i] = []
	for cellule in ReglesTactiques.cases_d_une_forme(
			cap.forme_de_zone, ecran._taille_de_zone(cap), centre, centre, Vector2i.ZERO, ecran.plateau):
		if ecran.plateau.est_dans_la_carte(cellule):
			cases.append(cellule)
	var surface: int = ecran._surface_de_la_zone(cap, cases)
	_verifier(surface > taille_reduite,
		"La surface en cases (%d) dépasse la taille/rayon réduit (%d)" % [surface, taille_reduite])
	var nb_lanceurs: int = unite_hero.nombre_de_vivants()
	var plafond: int = ReglesArmee.creatures_maximales_affectees(nb_lanceurs, surface)
	_egal(plafond, nb_lanceurs * surface,
		"Le plafond vaut X × Y' (X lanceurs, Y' = surface en cases de la zone réduite)")
	_verifier(plafond < unite_a.nombre_de_vivants() + unite_b.nombre_de_vivants(),
		"Le plafond coupe bien les 30 créatures des deux paquets (%d affectées au plus)" % plafond)
	var repartition: Array[int] = ReglesArmee.repartir_les_creatures_affectees([10, 20] as Array, plafond)
	_egal(repartition[0] + repartition[1], plafond,
		"Le total affecté ne dépasse pas le plafond")
	_verifier(repartition[0] > 0 and repartition[1] > 0,
		"Chaque paquet non vide reçoit une part des créatures affectées")

	var vivants_a: Array[FicheEntite] = unite_a.get_vivants()
	var vivants_b: Array[FicheEntite] = unite_b.get_vivants()
	var motif: Array[bool] = []
	for i in range(plafond):
		motif.append(i % 2 == 0)
	var regles_fixes := ReglesFixes.new()
	regles_fixes.sauvegardes_reussies = motif
	ecran.regles = regles_fixes
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap }
	ecran.label_journal.text = ""
	var rep_a: FicheEntite = unite_a.get_actif()
	var rep_b: FicheEntite = unite_b.get_actif()
	_verifier(ecran._lancer_sur([rep_a, rep_b] as Array[FicheEntite], cases),
		"La capacité de zone part sur les deux paquets")
	_egal(regles_fixes.jets_de_sauvegarde, plafond,
		"Seules les créatures sous le plafond font un jet de sauvegarde")

	var par_lancer := 10
	var par_lancer_reussi := int(float(par_lancer) / 2.0)
	var part_a: int = repartition[0]
	var part_b: int = repartition[1]
	var curseur := 0
	var total_a := 0
	var reussites_a := 0
	for i in range(vivants_a.size()):
		if i < part_a:
			var reussi := bool(motif[curseur])
			curseur += 1
			if reussi:
				reussites_a += 1
			var degats := (par_lancer_reussi if reussi else par_lancer) * nb_lanceurs
			total_a += degats
			_egal(vivants_a[i].pv_actuels, 100 - degats,
				"Paquet A, créature %d : affectée sous le plafond" % i)
		else:
			_egal(vivants_a[i].pv_actuels, 100,
				"Paquet A, créature %d : hors plafond, intacte" % i)
	var total_b := 0
	var reussites_b := 0
	for i in range(vivants_b.size()):
		if i < part_b:
			var reussi := bool(motif[curseur])
			curseur += 1
			if reussi:
				reussites_b += 1
			var degats := (par_lancer_reussi if reussi else par_lancer) * nb_lanceurs
			total_b += degats
			_egal(vivants_b[i].pv_actuels, 100 - degats,
				"Paquet B, créature %d : affectée sous le plafond" % i)
		else:
			_egal(vivants_b[i].pv_actuels, 100,
				"Paquet B, créature %d : hors plafond, intacte" % i)

	_verifier(ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(total_a, 0)),
		"Le journal compte les dégâts du paquet A (%s)" % ecran.label_journal.text)
	_verifier(ecran.label_journal.text.contains(JournalDeCombat.bilan_du_groupe(total_b, 0)),
		"Le journal compte les dégâts du paquet B (%s)" % ecran.label_journal.text)
	_verifier(ecran.label_journal.text.contains(
		JournalDeCombat.mention_des_sauvegardes_et_des_affectees(reussites_a, part_a, part_a)),
		"Le journal du paquet A donne son taux de sauvegardes réussies et %d créatures affectées (%s)"
		% [part_a, ecran.label_journal.text])
	_verifier(ecran.label_journal.text.contains(
		JournalDeCombat.mention_des_sauvegardes_et_des_affectees(reussites_b, part_b, part_b)),
		"Le journal du paquet B donne son taux de sauvegardes réussies et %d créatures affectées (%s)"
		% [part_b, ecran.label_journal.text])

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## C) RENFORT (BOOST) : en mode TACTIQUE, il ne vise plus que son lanceur (`self`).
func test_un_renfort_ne_vise_que_son_lanceur_en_mode_armee() -> void:
	var titre := "C) Boost : en mode TACTIQUE, le renfort ne cible que son lanceur"
	_debut(titre)

	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 3, 2)
	var heros: FicheEntite = ecran.equipe[0]
	var allie: FicheEntite = ecran.equipe[1]
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_hero: UniteGroupee = ecran._unite_de(heros)
	if unite_hero == null:
		ecran.queue_free()
		_rendre_le_mode(avant)
		_fin(titre)
		return
	var effet := _effet_d_essai(GameConstants.Effect.BOOST, "2")
	effet.cible_stat = GameConstants.EffectTarget.FOR
	effet.duree_type = GameConstants.EffectDuration.ROUNDS
	effet.duree_tours = 3
	var cap := _capacite_d_essai("Bénédiction de l'essai", effet)
	cap.cible = GameConstants.Target.ALL_ALLY
	cap.cible_plateau = GameConstants.Target.ALL_ALLY
	_egal(ReglesArmee.famille_de_la_capacite(cap), ReglesArmee.FamilleDeCapacite.BOOST,
		"La capacité est reconnue comme un renfort")
	_verifier(ecran._le_pouvoir_peut_viser(cap, heros, heros),
		"Le lanceur reste une cible valable du renfort")
	_verifier(not ecran._le_pouvoir_peut_viser(cap, heros, allie),
		"Un allié n'est plus une cible du renfort en mode armée")
	_verifier(not ecran._le_pouvoir_peut_viser(cap, heros, monstre),
		"Un ennemi non plus")
	ecran.unite_active = heros
	var cibles: Array = ecran._cibles_du_pouvoir(cap)
	_egal(cibles.size(), 1, "Le pouvoir ne propose qu'une cible")
	if not cibles.is_empty():
		_egal(cibles[0], heros, "…et c'est le lanceur lui-même")
	var avant_etats := heros.etats_actifs.size()
	var avant_copies := 0
	for membre in unite_hero.membres:
		if membre != null and membre != heros:
			avant_copies += membre.etats_actifs.size()
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap }
	_verifier(ecran._lancer_sur([allie] as Array[FicheEntite]),
		"Un clic sur un allié est ramené au lanceur en mode armée")
	_verifier(heros.etats_actifs.size() > avant_etats, "Le renfort se pose sur le lanceur")
	var apres_copies := 0
	for membre in unite_hero.membres:
		if membre != null and membre != heros:
			apres_copies += membre.etats_actifs.size()
	_egal(apres_copies, avant_copies, "Les autres membres du paquet ne reçoivent pas le renfort")
	_egal(allie.etats_actifs.size(), 0, "L'allié cliqué n'est pas renforcé")

	ecran.queue_free()
	_rendre_le_mode(avant)
	_fin(titre)


## D/E) STATUT et MALÉDICTION : seuil de 25 % du paquet adverse, en lanceurs ET en sauvegardes
## ratées ; quand le seuil est atteint, TOUT le paquet est affecté. Les exemples de Hold Person :
## 25 lanceurs contre 101 soldats (25 < 25,25 → aucun effet), 25 contre 100 (25 jets, effet
## seulement si les 25 ratent), et plus de lanceurs que le seuil (25 échecs suffisent).
func test_un_statut_ou_une_malediction_exige_le_seuil_de_25_pour_cent_du_paquet() -> void:
	var titre := "D/E) Statut et malédiction : seuil de 25 % du paquet en lanceurs et en échecs de sauvegarde"
	_debut(titre)

	var id_statut := _statut_d_essai()
	_verifier(not id_statut.is_empty(), "Le catalogue fournit un état à infliger")
	if id_statut.is_empty():
		_fin(titre)
		return
	var avant := _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE)

	# 1. 25 lanceurs contre 101 soldats : le seuil est 26, le paquet attaquant est trop peu nombreux.
	var ecran: Variant = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 25, 101)
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran.groupes[0].membres[0]
	var unite_monstre: UniteGroupee = ecran._unite_de(monstre)
	var regles_fixes := ReglesFixes.new()
	regles_fixes.sauvegardes_reussies = [false] as Array[bool]
	ecran.regles = regles_fixes
	var effet_statut := _effet_d_essai(GameConstants.Effect.STATUT, "1")
	effet_statut.statuts_infliges = PackedStringArray([id_statut])
	effet_statut.sauvegarde = GameConstants.TypeSauvegarde.VOLONTE
	effet_statut.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	effet_statut.duree_type = GameConstants.EffectDuration.ROUNDS
	effet_statut.duree_tours = 3
	var cap_statut := _capacite_d_essai("Paralysie de l'essai", effet_statut)
	_egal(ReglesArmee.famille_de_la_capacite(cap_statut), ReglesArmee.FamilleDeCapacite.STATUT,
		"La capacité est reconnue comme un statut")
	_egal(ReglesArmee.seuil_du_paquet(101), 26, "25 % de 101 = 25,25 → il faut 26")
	_egal(ReglesArmee.seuil_du_paquet(100), 25, "25 % de 100 = 25")
	_verifier(not ReglesArmee.paquet_assez_nombreux(25, 101), "25 lanceurs ne suffisent pas contre 101")
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap_statut }
	ecran.label_journal.text = ""
	_verifier(ecran._lancer_sur([monstre] as Array[FicheEntite]), "Le sort part malgré le trop-peu de lanceurs")
	_egal(regles_fixes.jets_de_sauvegarde, 0, "Trop peu de lanceurs : aucun jet de sauvegarde n'est joué")
	_egal(unite_monstre.nombre_de_vivants(), 101, "Le paquet de 101 soldats n'est pas entamé")
	var affectes_101 := 0
	for membre in unite_monstre.get_vivants():
		if membre.a_le_statut(id_statut):
			affectes_101 += 1
	_egal(affectes_101, 0, "Aucun soldat n'est affecté par le sort (25 < 26 requis)")
	_verifier(ecran.label_journal.text.contains("aucun effet"),
		"Le journal dit que le sort reste sans effet (%s)" % ecran.label_journal.text)
	ecran.queue_free()

	# 2. 25 lanceurs contre 100 soldats : 25 jets, 24 ratés ne suffisent pas (il en faut 25).
	ecran = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 25, 100)
	heros = ecran.equipe[0]
	monstre = ecran.groupes[0].membres[0]
	unite_monstre = ecran._unite_de(monstre)
	regles_fixes = ReglesFixes.new()
	var motif_24_sur_25: Array[bool] = []
	for i in range(25):
		motif_24_sur_25.append(i == 24)
	regles_fixes.sauvegardes_reussies = motif_24_sur_25
	ecran.regles = regles_fixes
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap_statut }
	_verifier(ecran._lancer_sur([monstre] as Array[FicheEntite]), "Le sort part contre les 100 soldats")
	_egal(regles_fixes.jets_de_sauvegarde, 25, "25 lancers = 25 jets de sauvegarde")
	var affectes_100a := 0
	for membre in unite_monstre.get_vivants():
		if membre.a_le_statut(id_statut):
			affectes_100a += 1
	_egal(affectes_100a, 0, "24 échecs sur 25 requis : personne n'est paralysé")
	ecran.queue_free()

	# 3. 30 lanceurs contre 100 soldats, 25 échecs : le seuil est atteint, TOUT le paquet est affecté.
	ecran = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 30, 100)
	heros = ecran.equipe[0]
	monstre = ecran.groupes[0].membres[0]
	unite_monstre = ecran._unite_de(monstre)
	regles_fixes = ReglesFixes.new()
	var motif_25_sur_30: Array[bool] = []
	for i in range(30):
		motif_25_sur_30.append(i >= 25)
	regles_fixes.sauvegardes_reussies = motif_25_sur_30
	ecran.regles = regles_fixes
	ecran.unite_active = heros
	ActionsDeCombat.reinitialiser_le_tour(heros)
	ecran.pouvoir_choisi = { "capacite": cap_statut }
	_verifier(ecran._lancer_sur([monstre] as Array[FicheEntite]), "Le sort part avec 30 lanceurs contre 100")
	_egal(regles_fixes.jets_de_sauvegarde, 30, "Un jet par lanceur (30 jets)")
	var affectes_100b := 0
	for membre in unite_monstre.get_vivants():
		if membre.a_le_statut(id_statut):
			affectes_100b += 1
	_egal(affectes_100b, 100, "25 échecs suffisent : l'unité ENTIÈRE de 100 est affectée")
	ecran.queue_free()

	# 4. MALÉDICTION : un seul paquet visé, même quand la fiche dit « tous les ennemis ».
	var second_groupe := {
		"fiche": _un_monstre("Griffu B"), "quantite": 4,
		"distance": GameConstants.Distance.CLOSE,
	} as Dictionary
	ecran = _une_partie(GameConstants.ModeDeCombat.TACTIQUE, 2, 4, [second_groupe])
	heros = ecran.equipe[0]
	var unite_1: UniteGroupee = ecran._unite_de(ecran.groupes[0].membres[0])
	var unite_2: UniteGroupee = ecran._unite_de(ecran.groupes[1].membres[0])
	_verifier(unite_1 != null and unite_2 != null, "L'essai a deux paquets en face")
	if unite_1 != null and unite_2 != null:
		var effet_malediction := _effet_d_essai(GameConstants.Effect.CURSE, "2")
		effet_malediction.cible_stat = GameConstants.EffectTarget.FOR
		effet_malediction.duree_type = GameConstants.EffectDuration.ROUNDS
		effet_malediction.duree_tours = 3
		effet_malediction.sauvegarde = GameConstants.TypeSauvegarde.VOLONTE
		effet_malediction.si_reussite = GameConstants.EffetSauvegarde.ANNULE
		var cap_malediction := _capacite_d_essai("Malédiction de l'essai", effet_malediction)
		cap_malediction.cible = GameConstants.Target.ALL_ENEMY
		cap_malediction.cible_plateau = GameConstants.Target.ALL_ENEMY
		_egal(ReglesArmee.famille_de_la_capacite(cap_malediction),
			ReglesArmee.FamilleDeCapacite.CURSE, "La capacité est reconnue comme une malédiction")
		regles_fixes = ReglesFixes.new()
		regles_fixes.sauvegardes_reussies = [false] as Array[bool]
		ecran.regles = regles_fixes
		ecran.unite_active = heros
		ActionsDeCombat.reinitialiser_le_tour(heros)
		ecran.pouvoir_choisi = { "capacite": cap_malediction }
		ecran._lancer_le_pouvoir(unite_1.get_actif())
		var touches_1 := 0
		for membre in unite_1.membres:
			if membre != null and not membre.etats_actifs.is_empty():
				touches_1 += 1
		var touches_2 := 0
		for membre in unite_2.membres:
			if membre != null and not membre.etats_actifs.is_empty():
				touches_2 += 1
		_egal(touches_1, unite_1.membres.size(), "La malédiction affecte tout le paquet cliqué")
		_egal(touches_2, 0, "…et AUCUN membre de l'autre paquet, même avec « tous les ennemis »")
	ecran.queue_free()

	_rendre_le_mode(avant)
	_fin(titre)
