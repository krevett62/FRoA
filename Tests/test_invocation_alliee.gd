extends Node
## ⭐⭐⭐ L'ALLIÉ INVOQUÉ : SA PLACE, SON CAMP, ET QUI LE MÈNE (21 déc. 2026 — demande de l'auteur : « dans le
## couloir tu penses qu'on pourrait avoir un slot "allié" pour les joueurs (1 seul slot disponible) ? […] je préfère
## (a) et (b) dans un premier temps, en insérant un bool qu'on peut désactiver si on veut avoir le contrôle manuel »
## et « pour la grille il faut inclure le range de la capacité qui invoque […] il faut juste que la case visée soit
## vide »).
##
## CE QUE CES ESSAIS PROTÈGENT :
##   • sur la GRILLE, la case où naît une créature invoquée se cherche dans la PORTÉE DE LA CAPACITÉ (et non dans les
##     2-3 cases des patrons d'IA), et JAMAIS sur une case occupée ;
##   • un HÉROS peut faire naître un allié : duplicata, au camp des héros, dans `allies` — et surtout PAS dans la
##     troupe, qui est la sauvegarde elle-même ;
##   • mené par l'IA, cet allié prend les créatures d'EN FACE pour cibles, jamais ses propres héros ;
##   • dans le COULOIR, qui n'avait pas de camp jusqu'ici, les mêmes réponses valent — c'est `_adversaires_de` et
##     `_les_siens_de` qui les donnent, et `_resoudre_cibles_pour_monstre` les suit.
##
## ⚠️ AUCUNE DONNÉE DU CATALOGUE N'EST RECOPIÉE : les combattants sont montés ici (une fiche et son nom), les
## capacités aussi, et l'arène est celle du jeu. L'auteur peut réorganiser son bestiaire sans faire rougir ceci.
## ⚠️ RIEN N'EST SAUVEGARDÉ : ces essais ne touchent ni les slots ni les options du joueur.

const COMBAT := "res://Scenes/Battle/combat.gd"
const COMBAT_TACTICAL := "res://Scenes/Battle/Tactical/combat_tactical.tscn"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom)


func _fin(nom: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## ==============================================================================
## LE MATÉRIEL — MONTÉ À LA MAIN
## ==============================================================================

## Une créature d'essai : une fiche neuve et son nom. Elle est vivante d'elle-même (10 PV, la valeur par défaut de
## `FicheEntite`), et d'une seule case — les essais n'ont pas besoin de plus.
func _un_combattant(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche


## Une bande d'essai : ses membres sont les fiches reçues TELLES QUELLES (la duplication d'un vrai groupe est
## éprouvée ailleurs, par `test_invocation.gd`).
func _un_groupe(creatures: Array[FicheEntite]) -> GroupeEnnemis:
	var groupe := GroupeEnnemis.new(0, creatures[0], 0, GameConstants.Distance.CLOSE)
	groupe.membres.clear()
	groupe.membres.append_array(creatures)
	return groupe


## LE COULOIR, EN NUE : les portes éprouvées ici ne lisent que des champs (`equipe_joueurs`, `groupes_ennemis`,
## `groupe_des_allies`) — ni image, ni étiquette, ni scène. On ne l'ajoute donc jamais à l'arbre.
func _le_couloir() -> Variant:
	return (load(COMBAT) as GDScript).new()


## LA GRILLE : le VRAI écran, déployé sur l'arène du jeu, avec sa troupe d'essai — la même mise en place que
## `test_combat_tactical.gd`, graine comprise (sans elle, le déploiement mélange et deux montages ne se ressemblent
## pas).
func _la_grille() -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux de l'essai"
	var membres: Array[FicheEntite] = [_un_combattant("Alpha"), _un_combattant("Beta")]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_invocation_du_test"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	var rencontre: Array[Dictionary] = [
		{ "fiche": _un_combattant("Griffu"), "quantite": 2, "distance": GameConstants.Distance.CLOSE },
	]
	GameState.rencontre_en_cours = rencontre

	var ecran: Variant = (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	ecran.graine_du_deploiement = 20261221
	add_child(ecran)
	return ecran


## ==============================================================================
## 1. SUR LA GRILLE, LA PORTÉE DE LA CAPACITÉ DÉCIDE OÙ L'ON POSE
## ==============================================================================

func test_la_case_d_invocation_respecte_la_portee_de_la_capacite() -> void:
	var nom := "Sur la grille, la case d'invocation se cherche dans la portée de la CAPACITÉ"
	_debut(nom)

	var ecran: Variant = _la_grille()
	var heros: FicheEntite = ecran.equipe[0]
	var origine: Vector2i = ecran.plateau.origine_de(heros)
	var taille: Vector2i = ecran.plateau.taille_de(heros)

	# ⭐⭐⭐ LA PORTÉE SE LIT SUR LA CAPACITÉ, et non dans les 2-3 cases des patrons d'IA : c'est la demande de
	# l'auteur, mot pour mot. Deux capacités, deux règles, la même scène.
	var courte := FicheCapacite.new()
	courte.nom = "Invocation de l'essai"
	courte.range_squares = 1
	var lointaine := FicheCapacite.new()
	lointaine.nom = "Invocation lointaine de l'essai"
	lointaine.range_squares = 6

	var ou_courte: Vector2i = ecran._la_case_d_une_invocation(heros, courte, [] as Array[Vector2i])
	_verifier(ou_courte != ecran.AUCUNE_CASE, "Une case libre a été trouvée pour une portée de 1")
	var ecart_court: int = ecran.plateau.distance_des_corps(origine, taille, ou_courte, Vector2i.ONE)
	print("  portée 1 -> %s (écart %d)" % [str(ou_courte), ecart_court])
	_verifier(ecart_court >= 1 and ecart_court <= 1, "…et elle est bien À PORTÉE de 1 (écart %d)" % ecart_court)
	_verifier(
		ecran.plateau.est_libre_pour(ou_courte, Vector2i.ONE, null, [] as Array[Vector2i]),
		"…et elle est LIBRE"
	)

	var ou_loin: Vector2i = ecran._la_case_d_une_invocation(heros, lointaine, [] as Array[Vector2i])
	_verifier(ou_loin != ecran.AUCUNE_CASE, "Une case libre a été trouvée pour une portée de 6")
	var ecart_long: int = ecran.plateau.distance_des_corps(origine, taille, ou_loin, Vector2i.ONE)
	print("  portée 6 -> %s (écart %d)" % [str(ou_loin), ecart_long])
	_verifier(ecart_long <= 6, "…et elle reste DANS la portée de 6 (écart %d)" % ecart_long)
	_verifier(
		ecran.plateau.est_libre_pour(ou_loin, Vector2i.ONE, null, [] as Array[Vector2i]),
		"…et elle est LIBRE"
	)

	# ⚠️ ET LA PORTÉE SE LIT PAR LA RÈGLE PARTAGÉE, celle qui sert partout ailleurs sur la grille : une capacité qui
	# ne chiffre rien retombe sur sa BANDE du combat classique.
	var bande := FicheCapacite.new()
	bande.nom = "Invocation à bande de l'essai"
	bande.portee = GameConstants.Distance.CLOSE
	_egal(
		ReglesTactiques.portee_effective_d_une_capacite(bande), 1,
		"Une capacité sans range_squares porte sa bande, en cases"
	)
	var ou_bande: Vector2i = ecran._la_case_d_une_invocation(heros, bande, [] as Array[Vector2i])
	_verifier(
		ou_bande == ecran.AUCUNE_CASE
		or ecran.plateau.distance_des_corps(origine, taille, ou_bande, Vector2i.ONE) == 1,
		"…et la case trouvée est alors collée au lanceur"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 2. ON N'INVOQUE JAMAIS SUR UNE CASE OCCUPÉE
## ==============================================================================

func test_on_n_invoque_pas_sur_une_case_occupee() -> void:
	var nom := "Une case visée occupée est écartée, et une case occupée n'est jamais choisie"
	_debut(nom)

	var ecran: Variant = _la_grille()
	var heros: FicheEntite = ecran.equipe[0]
	var cap := FicheCapacite.new()
	cap.nom = "Invocation de l'essai"
	cap.range_squares = 1

	# 1. LA PREMIÈRE CASE LIBRE À PORTÉE 1.
	var libre: Vector2i = ecran._la_case_d_une_invocation(heros, cap, [] as Array[Vector2i])
	_verifier(libre != ecran.AUCUNE_CASE, "Une case libre existe autour du lanceur")

	# 2. ON L'OCCUPE : la porte doit alors trouver AUTRE CHOSE, et jamais la reprendre.
	var bouchon := _un_combattant("Bouchon")
	_verifier(
		ecran.plateau.poser(bouchon, libre, GameConstants.CampTactique.HEROS, Vector2i.ONE),
		"L'essai a pu occuper la case libre"
	)
	var autre: Vector2i = ecran._la_case_d_une_invocation(heros, cap, [] as Array[Vector2i])
	_verifier(autre != libre, "La case occupée n'est plus proposée")
	_verifier(
		autre == ecran.AUCUNE_CASE
		or ecran.plateau.est_libre_pour(autre, Vector2i.ONE, null, [] as Array[Vector2i]),
		"…et celle qui est proposée est bien libre"
	)

	# 3. ⭐⭐⭐ LA CASE VISÉE OCCUPÉE EST ÉCARTÉE, SANS FAIRE ÉCHOUER L'INVOCATION (« on n'invoque pas sur une case
	# occupée ») : on vise explicitement la case bouchée, et la porte doit poser ailleurs.
	var visees: Array[Vector2i] = [libre]
	var ailleurs: Vector2i = ecran._la_case_d_une_invocation(heros, cap, visees)
	_verifier(ailleurs != libre, "Une case visée OCCUPÉE est refusée, même demandée")
	_verifier(
		ailleurs == ecran.AUCUNE_CASE or ecran.plateau.est_libre_pour(ailleurs, Vector2i.ONE, null, [] as Array[Vector2i]),
		"…et la porte cherche alors une vraie place"
	)

	# 4. ⭐⭐ ET UNE CASE VISÉE LIBRE MAIS HORS DE PORTÉE EST REFUSÉE AUSSI : la portée de la capacité est la limite,
	# pas une suggestion.
	var loin := FicheCapacite.new()
	loin.nom = "Invocation lointaine de l'essai"
	loin.range_squares = 2
	var toutes: Array[Vector2i] = []
	for y in range(ecran.plateau.hauteur):
		for x in range(ecran.plateau.largeur):
			toutes.append(Vector2i(x, y))
	var hors_portee := Vector2i(-1, -1)
	var origine: Vector2i = ecran.plateau.origine_de(heros)
	var taille: Vector2i = ecran.plateau.taille_de(heros)
	for case in toutes:
		if not ecran.plateau.est_libre_pour(case, Vector2i.ONE, null, [] as Array[Vector2i]):
			continue
		if ecran.plateau.distance_des_corps(origine, taille, case, Vector2i.ONE) > 2:
			hors_portee = case
			break
	if hors_portee != Vector2i(-1, -1):
		var visee_loin: Array[Vector2i] = [hors_portee]
		var repondue: Vector2i = ecran._la_case_d_une_invocation(heros, loin, visee_loin)
		_verifier(repondue != hors_portee, "Une case visée HORS DE PORTÉE est refusée (demandée %s)" % str(hors_portee))
		_verifier(
			repondue == ecran.AUCUNE_CASE
			or ecran.plateau.distance_des_corps(origine, taille, repondue, Vector2i.ONE) <= 2,
			"…et ce qui est rendu reste dans la portée"
		)
	else:
		_verifier(true, "Le plateau de l'essai n'a pas de case libre hors de portée à éprouver")

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 3. UN HÉROS FAIT NAÎTRE UN ALLIÉ DE LA TROUPE — ET PAS UN MEMBRE DE LA PARTIE
## ==============================================================================

func test_un_heros_fait_naitre_un_allie_de_la_troupe() -> void:
	var nom := "Un héros fait naître un allié : duplicata, camp des héros, jamais dans la troupe"
	_debut(nom)

	var ecran: Variant = _la_grille()
	var heros: FicheEntite = ecran.equipe[0]
	var modele := _un_combattant("Kobold")
	var cap := FicheCapacite.new()
	cap.nom = "Invocation de l'essai"
	cap.range_squares = 3

	var bete: FicheEntite = ecran.faire_naitre_pres_de(heros, modele, cap, [] as Array[Vector2i])

	_verifier(bete != null, "La créature est née")
	if bete == null:
		ecran.queue_free()
		_fin(nom)
		return
	# ⭐⭐⭐ LA PARTIE N'EST PAS TOUCHÉE : la troupe EST la sauvegarde, et le catalogue sert toutes les rencontres. La
	# créature naît donc DUPLIQUÉE, et elle entre dans les alliés, pas dans la troupe.
	_verifier(bete != modele, "C'est un duplicata, jamais la fiche reçue")
	_egal(bete.nom, "Kobold", "…qui porte le nom de son espèce")
	_verifier(not ecran.equipe.has(bete), "⚠️ Elle n'entre PAS dans la troupe : la sauvegarde est intacte")
	_verifier(ecran.allies.has(bete), "…elle entre dans les ALLIÉS de la troupe")

	_egal(
		ecran.plateau.camp_de(bete), GameConstants.CampTactique.HEROS,
		"Elle est posée au camp des HÉROS : c'est ce qui la rend alliée de tout le monde"
	)
	_verifier(ecran._est_un_allie_invoque(bete), "L'écran la reconnaît comme un allié invoqué")
	_verifier(ecran._est_du_cote_des_heros(bete), "…et elle se lit du côté des héros")
	_verifier(ecran._tous_les_combattants().has(bete), "Elle est visible de tout l'écran (cibles, zones, images)")
	_verifier(ecran.ordre.has(bete), "Elle entre dans l'ordre du tour : elle jouera son tour")

	# ⭐⭐⭐ LA VOIE (b) DE L'AUTEUR — « gérée elle-même par son IA (mais ciblant les adversaires et considérant les
	# joueurs en alliés) » : c'est la CONSTANTE qui répond, et le camp qui fait le reste.
	_verifier(ecran._est_commande_par_le_joueur(heros), "Un héros est TOUJOURS commandé par le joueur")
	if GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA:
		_verifier(not ecran._est_commande_par_le_joueur(bete), "La constante par défaut la laisse à l'IA")
	else:
		_verifier(ecran._est_commande_par_le_joueur(bete), "La constante mise à FAUX la donne au joueur")

	var cible: FicheEntite = ecran._cible_la_plus_proche(bete)
	_verifier(cible != null, "Menée par l'IA, elle a quelqu'un en face")
	_verifier(
		cible != null and ecran.plateau.camp_de(cible) == GameConstants.CampTactique.ENNEMIS,
		"…et c'est une créature du camp d'EN FACE"
	)
	for membre in ecran.equipe:
		_verifier(cible != membre, "…jamais un héros de la troupe")

	# ⚠️ ET L'ALLIÉ EST ATTAQUABLE, LUI AUSSI : les créatures d'en face le voient (même porte, même camp).
	var en_face_d_un_monstre: FicheEntite = ecran._cible_la_plus_proche(ecran.groupes[0].membres[0])
	_verifier(en_face_d_un_monstre != null, "Une créature a une cible")
	_egal(
		ecran.plateau.camp_de(en_face_d_un_monstre), GameConstants.CampTactique.HEROS,
		"…et elle est du camp des héros — l'allié en fait partie"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 4. DANS LE COULOIR, L'ALLIÉ A LES MONSTRES EN FACE
## ==============================================================================

func test_le_couloir_donne_un_camp_a_son_allie() -> void:
	var nom := "Dans le couloir, l'allié invoqué a les monstres en face et la troupe à ses côtés"
	_debut(nom)

	var ecran: Variant = _le_couloir()
	var alpha := _un_combattant("Alpha")
	var beta := _un_combattant("Beta")
	var equipe: Array[FicheEntite] = [alpha, beta]
	ecran.equipe_joueurs = equipe

	var griffu := _un_combattant("Griffu")
	var groupes: Array[GroupeEnnemis] = [_un_groupe([griffu] as Array[FicheEntite])]
	ecran.groupes_ennemis = groupes

	# ⭐⭐⭐ ON LE FAIT NAÎTRE PAR LA VRAIE PORTE DU COULOIR : l'emplacement d'allié est un GROUPE (voir
	# `groupe_des_allies`), et c'est `_faire_naitre_un_allie_invoque` qui l'ouvre à la première invocation.
	var allie: FicheEntite = ecran._faire_naitre_un_allie_invoque(_un_combattant("Kobold"))
	_verifier(allie != null, "L'allié est né dans l'emplacement de la troupe")
	_verifier(ecran._est_un_allie_invoque(allie), "L'allié est reconnu comme un allié invoqué")
	_verifier(not ecran._est_un_allie_invoque(alpha), "…et un héros n'en est pas un")
	_verifier(not ecran._est_un_allie_invoque(griffu), "…ni une créature d'en face")

	# ⭐⭐⭐ QUI EST EN FACE DE QUI : c'est TOUTE la question de l'auteur, et la réponse est l'inverse selon le camp.
	var en_face_de_l_allie: Array[FicheEntite] = ecran._adversaires_de(allie)
	_verifier(en_face_de_l_allie.has(griffu), "En face de l'ALLIÉ : les monstres")
	_verifier(not en_face_de_l_allie.has(alpha), "…et surtout AUCUN héros")
	_egal(en_face_de_l_allie.size(), 1, "…il n'y a que lui")

	var en_face_du_monstre: Array[FicheEntite] = ecran._adversaires_de(griffu)
	_verifier(en_face_du_monstre.has(alpha) and en_face_du_monstre.has(beta), "En face d'un MONSTRE : la troupe")
	_verifier(en_face_du_monstre.has(allie), "…et l'allié invoqué, qui se bat pour elle")

	var siens_de_l_allie: Array[FicheEntite] = ecran._les_siens_de(allie)
	_verifier(siens_de_l_allie.has(alpha) and siens_de_l_allie.has(beta), "Les siens de l'ALLIÉ : les héros")
	_verifier(not siens_de_l_allie.has(allie), "…mais pas lui-même")
	_verifier(not siens_de_l_allie.has(griffu), "…et pas les monstres")

	# ⭐⭐⭐ ET CE QUE L'IA EN FAIT : un pouvoir « sur un ennemi » lancé par l'allié prend un MONSTRE ; le même pouvoir
	# lancé par un monstre prend un HÉROS. C'est la preuve que l'inversion traverse le ciblage.
	var vise_par_l_allie: Array[FicheEntite] = ecran._resoudre_cibles_pour_monstre(GameConstants.Target.ENEMY, allie)
	_verifier(vise_par_l_allie.has(griffu), "Un pouvoir « ennemi » de l'allié prend un MONSTRE")
	_verifier(not vise_par_l_allie.has(alpha), "…et jamais un héros")

	var zone_de_l_allie: Array[FicheEntite] = ecran._resoudre_cibles_pour_monstre(GameConstants.Target.ALL_ENEMY, allie)
	_verifier(zone_de_l_allie.has(griffu), "Un pouvoir de zone de l'allié prend les monstres")
	_verifier(not zone_de_l_allie.has(alpha), "…et pas la troupe")

	var soin_de_l_allie: Array[FicheEntite] = ecran._resoudre_cibles_pour_monstre(GameConstants.Target.ALL_ALLY, allie)
	_verifier(soin_de_l_allie.has(alpha), "Un soin de l'allié prend la troupe")
	_verifier(not soin_de_l_allie.has(griffu), "…et pas les monstres")

	# ⚠️⚠️ LA FACE QUI PROTÈGE LES MONSTRES : pour eux, RIEN N'A CHANGÉ — même liste, même ordre. Sans elle on
	# pourrait « inverser » l'IA en cassant tous les monstres du jeu sans le voir.
	var zone_du_monstre: Array[FicheEntite] = ecran._resoudre_cibles_pour_monstre(GameConstants.Target.ALL_ENEMY, griffu)
	_verifier(zone_du_monstre.has(alpha) and zone_du_monstre.has(beta), "Un pouvoir de zone d'un MONSTRE prend la troupe")
	_verifier(not zone_du_monstre.has(griffu), "…et jamais les siens")
	var soin_du_monstre: Array[FicheEntite] = ecran._resoudre_cibles_pour_monstre(GameConstants.Target.ALL_ALLY, griffu)
	_verifier(soin_du_monstre.has(griffu), "Un soin d'un MONSTRE prend les siens")

	# ⭐ ET L'ALLIÉ SE VOIT SEULEMENT LÀ OÙ IL EST : les chiffres d'un allié tombent sur sa carte de la rangée des
	# héros — sans quoi ses impacts n'auraient aucun endroit où se poser.
	_verifier(ecran._allie_montre() == allie, "C'est lui que la rangée des héros montre")

	ecran.free()
	_fin(nom)


## ==============================================================================
## 5. L'EMPLACEMENT D'ALLIÉ EST UN GROUPE : LA QUANTITÉ COMPLÈTE Y TIENT
## ==============================================================================

## ⭐⭐⭐ LA CORRECTION DE L'AUTEUR (21 déc. 2026) : « en classique tu peux invoquer la quantité complète dans un seul
## slot, c'est déjà comme ça qu'on gère les groupes de monstres ; chaque slot contient un groupe. Il suffit de rendre
## le groupe "allié" des joueurs similaire […] sinon les invocations perdent beaucoup de puissance en classique vs
## tactique ! »
##
## ⚠️⚠️ CE QUI EST UNIQUE, C'EST L'EMPLACEMENT, PAS LE NOMBRE DE CRÉATURES : un seul emplacement d'allié (l'autre
## règle de l'auteur : « un seul slot allié »), et il tient TOUTE la quantité d'une invocation — quatre kobolds, pas
## un. C'est l'ancienne version de cet essai qui affirmait le contraire (« la place est prise » dès le premier
## vivant) : elle avait raison tant que l'emplacement ne tenait qu'une créature, et c'est exactement ce qui écrasait
## une invocation de quatre au classique.
func test_l_emplacement_d_allie_tient_toute_la_quantite() -> void:
	var nom := "L'emplacement d'allié du couloir tient TOUTE une invocation : c'est un groupe"
	_debut(nom)

	var ecran: Variant = _le_couloir()
	var alpha := _un_combattant("Alpha")
	var equipe: Array[FicheEntite] = [alpha]
	ecran.equipe_joueurs = equipe

	# ⚠️ UN COMBAT NEUF N'HÉRITE D'AUCUN ALLIÉ DU PRÉCÉDENT : l'emplacement naît à la première invocation, vide.
	_verifier(ecran.groupe_des_allies == null, "Avant la première invocation, l'emplacement n'existe pas encore")
	_verifier(ecran.les_allies_invoques().is_empty(), "…et donc aucun allié")
	_verifier(ecran.les_allies_vivants().is_empty(), "…ni aucun vivant")

	# 1. ⭐⭐⭐ UNE INVOCATION DE QUATRE : les quatre entrent dans le MÊME emplacement.
	var modele := _un_combattant("Kobold")
	var nes: Array[FicheEntite] = []
	for i in range(4):
		var ne: FicheEntite = ecran._faire_naitre_un_allie_invoque(modele)
		if ne != null:
			nes.append(ne)
	_egal(nes.size(), 4, "Une invocation de quatre fait naître QUATRE créatures")
	_verifier(ecran.groupe_des_allies != null, "L'emplacement existe après la première invocation")
	_egal(ecran.groupe_des_allies.membres.size(), 4, "…et il les tient toutes les quatre")
	_egal(ecran.les_allies_invoques().size(), 4, "La porte les rend toutes")
	_egal(ecran.les_allies_vivants().size(), 4, "…toutes vivantes")

	# ⚠️⚠️ QUATRE CRÉATURES, QUATRE FICHES : chacune est son instance. Quatre fois la fiche du catalogue serait UNE
	# bête qui tombe quatre fois d'un coup — et c'est ce que la duplication de la naissance empêche.
	_verifier(nes[0] != nes[1] and nes[1] != nes[2] and nes[2] != nes[3], "Ce sont quatre créatures distinctes")
	_verifier(nes[0] != modele, "…et aucune n'est la fiche du catalogue")
	for ne in nes:
		_verifier(ecran._est_un_allie_invoque(ne), "Chacune est un allié invoqué")

	# ⭐⭐⭐ LE PREMIER VIVANT PORTE LA CARTE : la règle des emplacements de monstres
	# (`GroupeEnnemis.get_premier_vivant`), et elle suit la mort de l'un à l'autre.
	_verifier(ecran._allie_montre() == nes[0], "La rangée des héros montre le PREMIER vivant")
	nes[0].pv_actuels = 0
	_verifier(not nes[0].est_vivant(), "L'essai a tué le premier")
	_verifier(ecran._allie_montre() == nes[1], "…et c'est le suivant qui porte la carte")
	_egal(ecran.les_allies_vivants().size(), 3, "…tandis que les vivants se comptent à part")

	# 2. ⭐⭐⭐ UNE SECONDE INVOCATION EST REFUSÉE TANT QUE L'EMPLACEMENT N'EST PAS VIDE (règle de l'auteur,
	# 21 déc. 2026 : « il ne faut pas permettre de réinvoquer tant que le slot allié n'est pas vide : il peut
	# contenir plusieurs créatures certes, mais toutes du même type et de la même invocation, comme les slots de
	# monstre — on ne mélange pas »).
	# ⚠️⚠️ LA QUESTION SE POSE UNE FOIS PAR LANCEMENT, PAS PAR CRÉATURE (voir `_une_invocation_peut_commencer`) :
	# les quatre créatures d'un même appel entrent, mais DEUX appels ne se mélangent jamais.
	var cap_du_second := _une_capacite_qui_invoque(_un_combattant("Goblin"))
	_verifier(not ecran._une_invocation_peut_commencer(alpha), "Avec un allié vivant, l'emplacement est fermé")
	var refus: Array[String] = ecran._resoudre_les_invocations(alpha, cap_du_second)
	_egal(refus.size(), 1, "L'invocation refusée s'explique au journal")
	_verifier(not str(refus[0]).is_empty(), "…et pas en silence : le joueur doit savoir pourquoi")
	_egal(ecran.groupe_des_allies.membres.size(), 4, "…et RIEN n'est né : l'emplacement est intact")

	# ⚠️ UNE CRÉATURE D'EN FACE, ELLE, N'EST JAMAIS CONCERNÉE : sa règle est celle de ses deux places derrière lui,
	# que `place_libre_derriere` applique déjà.
	_verifier(
		ecran._une_invocation_peut_commencer(_un_combattant("Griffu")),
		"Un monstre suit sa propre règle : l'emplacement d'allié ne le concerne pas"
	)

	# 3. ⭐⭐⭐ ET QUAND L'EMPLACEMENT SE VIDE, UN NOUVEL APPEL Y A DROIT — DANS UN GROUPE NEUF : les carcasses de
	# l'invocation précédente ne cohabitent pas avec les nouvelles venues, et c'est ce qui garantit qu'un
	# emplacement ne mêle jamais deux espèces (voir `_faire_naitre_un_allie_invoque`).
	for ne in nes:
		ne.pv_actuels = 0
	_verifier(ecran.les_allies_vivants().is_empty(), "Toute l'invocation précédente est tombée")
	_verifier(ecran._une_invocation_peut_commencer(alpha), "…et l'emplacement est de nouveau ouvert")
	var gobelins: Array[String] = ecran._resoudre_les_invocations(alpha, cap_du_second)
	_verifier(not gobelins.is_empty(), "La nouvelle invocation part")
	# ⚠️ ON NE PRÉDIT PAS LA QUANTITÉ : `1d2+1` JETTE VRAIMENT UN DÉ (deux ou trois créatures selon le tirage), et un
	# essai qui écrit « deux » tomberait un jour sur trois sans que rien ne soit cassé. On lit ce qui est né.
	var neufs: Array[FicheEntite] = ecran.les_allies_invoques()
	_verifier(neufs.size() >= 2, "…avec toute sa quantité (au moins deux créatures)")
	_egal(neufs.size(), ecran.groupe_des_allies.membres.size(), "…et toutes dans le MÊME emplacement")
	for membre in neufs:
		_egal(membre.nom, "Goblin", "Chaque membre vient de la nouvelle invocation, et d'elle seule")

	# 3. ⚠️⚠️ ET LE CAMP NE CHANGE PAS D'UN CHEVEU : ces six créatures sont toutes du côté de la troupe. Sans cette
	# face, la correction de l'auteur aurait pu faire passer les renforts dans la bande d'en face.
	# ⚠️ La porte dit « le camp d'en face » : les MONSTRES pour un allié, la TROUPE ET SES ALLIÉS pour un monstre
	# (elle n'est jamais interrogée pour un héros, qui reçoit son ordre du joueur).
	var griffu := _un_combattant("Griffu")
	var groupes: Array[GroupeEnnemis] = [_un_groupe([griffu] as Array[FicheEntite])]
	ecran.groupes_ennemis = groupes
	# ⚠️ ON INTERROGE LES MEMBRES DE L'EMPLACEMENT TEL QU'IL EST MAINTENANT : les kobolds de la première invocation
	# ont quitté l'emplacement en tombant (voir plus haut), et un mort qui n'est plus du groupe n'est plus un allié.
	var du_slot: Array[FicheEntite] = ecran.les_allies_invoques()
	_verifier(not du_slot.is_empty(), "L'emplacement porte bien ses nouvelles créatures")
	for ne in du_slot:
		_verifier(ecran._adversaires_de(ne).has(griffu), "Un allié de l'emplacement a les monstres en face")
	if du_slot.size() >= 2:
		_verifier(not ecran._adversaires_de(du_slot[0]).has(alpha), "…et jamais un héros en face")
		_verifier(not ecran._adversaires_de(du_slot[0]).has(du_slot[1]), "…ni son propre frère d'invocation")
		_verifier(ecran._les_siens_de(du_slot[0]).has(alpha), "Les siens comprennent la troupe")
		_verifier(not ecran._les_siens_de(du_slot[0]).has(du_slot[0]), "…mais pas lui-même")
		_verifier(ecran._les_siens_de(du_slot[0]).has(du_slot[1]), "…et ses frères d'invocation")
		_verifier(
			ecran._adversaires_de(griffu).has(du_slot[0]),
			"Une créature d'en face a les alliés parmi ses adversaires"
		)
	_verifier(ecran._adversaires_de(griffu).has(alpha), "…avec la troupe, comme avant")

	# 4. ⭐ ET TOUS JOUENT : la file d'initiative les prend vivants, chacun son tour.
	var ordre: Array[FicheEntite] = ecran._generer_ordre_initiative()
	_verifier(not ordre.has(nes[0]), "Le premier allié, tombé, n'entre pas dans la file")
	_egal(
		ordre.size(), equipe.size() + ecran.les_allies_vivants().size() + groupes[0].get_vivants().size(),
		"La file compte la troupe, les alliés vivants et les monstres"
	)
	for vivant in ecran.les_allies_vivants():
		_egal(ordre.count(vivant), 1, "Chaque allié vivant y entre une fois")

	ecran.free()
	_fin(nom)


## ==============================================================================
## 5 bis. LES CRÉATURES SUIVANTES VISENT LA CASE CLIQUÉE, PAS LE LANCEUR
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT QUE L'AUTEUR A VU (21 déc. 2026) : « en tactique ça fonctionne sans problème, mais seul le premier
## apparaît au point ciblé, les suivants apparaissent à côté du lanceur ». C'est exactement ce que faisait la porte de
## naissance : dès que la case visée était prise par la première créature, elle se rabattait sur sa recherche autour
## du LANCEUR. Les suivantes se serrent maintenant AUTOUR DU CLIC — et la mesure le prouve : l'une est dessus, la
## suivante est collée à elle, et aucune n'est plus près du lanceur.
func test_les_suivants_naissent_autour_de_la_case_visee() -> void:
	var nom := "Les créatures suivantes d'une invocation naissent autour de la CASE VISÉE, pas du lanceur"
	_debut(nom)

	var ecran: Variant = _la_grille()
	var heros: FicheEntite = ecran.equipe[0]
	var plateau: Variant = ecran.plateau
	var depart: Vector2i = plateau.origine_de(heros)
	var cap := _une_capacite_qui_invoque(_un_combattant("Kobold"))

	# ⚠️ UNE CASE VISÉE À TROIS CASES DU LANCEUR : assez loin pour qu'une créature posée près de LUI ne puisse pas
	# passer pour une voisine du clic — c'est ce qui rend l'essai capable de distinguer les deux.
	var visee := Vector2i(depart.x + 3, depart.y)
	_verifier(plateau.est_dans_la_carte(visee), "La case visée est dans la carte")
	ecran.unite_active = heros
	ecran.pouvoir_choisi = { "capacite": cap }
	var pose: bool = ecran._poser_la_zone(visee)
	_verifier(pose, "Le clic sur la case vide pose l'invocation")

	# ⭐ LA FORMULE JETTE VRAIMENT UN DÉ (deux ou trois créatures selon le tirage) : on ne prédit donc pas le nombre,
	# on mesure OÙ elles naissent — c'est la question de l'essai.
	_verifier(ecran.allies.size() >= 2, "L'invocation a fait naître plusieurs créatures")
	var sur_le_clic := 0
	var trop_loin_du_clic := 0
	var pres_du_lanceur := 0
	for bete in ecran.allies:
		var sienne: Vector2i = plateau.origine_de(bete)
		var du_clic: int = plateau.distance_des_corps(visee, Vector2i.ONE, sienne, Vector2i.ONE)
		var du_lanceur: int = plateau.distance_des_corps(depart, Vector2i.ONE, sienne, Vector2i.ONE)
		if du_clic == 0:
			sur_le_clic += 1
		elif du_clic > 1:
			trop_loin_du_clic += 1
		if du_lanceur < du_clic:
			pres_du_lanceur += 1
	_egal(sur_le_clic, 1, "Une créature EXACTEMENT sur la case cliquée — une seule")
	_egal(trop_loin_du_clic, 0, "…et TOUTES les autres nées collées à elle")
	_egal(pres_du_lanceur, 0, "Aucune n'est plus près du lanceur que du clic — c'était le défaut signalé")

	ecran.queue_free()
	_fin(nom)


## UNE CAPACITÉ QUI INVOQUE, MONTÉE À LA MAIN : les essais ne recopient jamais une donnée du catalogue, ils montent
## la leur. ⚠️ UNE SEULE CLÉ, donc un nombre PRÉVISIBLE de créatures — sans quoi l'essai dépendrait d'un tirage.
func _une_capacite_qui_invoque(modele: FicheEntite) -> FicheCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.INVOCATION
	effet.invocations = { "1d2+1": modele }
	var cap := FicheCapacite.new()
	cap.nom = "Invocation de l'essai"
	cap.categorie = "Sort"
	cap.cible = GameConstants.Target.SELF
	cap.cible_plateau = GameConstants.Target.SELF
	cap.range_squares = 6
	cap.cost = GameConstants.AbilityCost.ATWILL
	var effets: Array[EffetCapacite] = [effet]
	cap.effets = effets
	return cap


## ==============================================================================
## 5 ter. LES CARTES : LE NOMBRE ÉCRIT, ET LA PLACE QUAND LA RANGÉE EST PLEINE
## ==============================================================================

## ⭐⭐⭐ LA VIGNETTE DIT COMBIEN DE CRÉATURES ELLE PORTE (21 déc. 2026 — l'auteur : « seul le nom de la créature est
## affiché, pas leur nombre entre parenthèses comme pour les autres monstres »). Une seule carte représente tout un
## groupe d'invités : elle écrit donc « Kobold (3) », les mêmes mots que l'étiquette d'un emplacement de monstres
## (voir `GroupeEnnemis.get_texte_affichage`). Un héros n'en écrit pas — il est seul par définition.
func test_la_vignette_dit_le_nombre_de_son_groupe() -> void:
	var titre := "La vignette d'un allié écrit le nombre de son groupe, comme un emplacement de monstres"
	_debut(titre)

	var carte: Control = (load("res://Scenes/Hub/herobattlecard.tscn") as PackedScene).instantiate()
	add_child(carte)
	var bete := _un_combattant("Kobold")
	var etiquette: Label = carte.find_child("LabelNom", true, false)
	_verifier(etiquette != null, "La vignette porte son étiquette de nom")

	carte.actualiser(bete, 1, true)
	_egal(etiquette.text, "Kobold", "Sans effectif, elle garde le seul nom (c'est le cas d'un héros)")

	carte.actualiser(bete, 1, true, 3)
	_egal(etiquette.text, "Kobold (3)", "Avec un effectif, elle écrit le nombre entre parenthèses")

	carte.actualiser(bete, 1, true, 0)
	_egal(etiquette.text, "Kobold", "…et un groupe entièrement tombé n'écrit pas « (0) »")

	remove_child(carte)
	carte.free()
	_fin(titre)


## ⭐⭐⭐ LA CARTE DE DÉBORDEMENT (21 déc. 2026 — l'auteur : « si on a 6 joueurs, l'invocation fonctionne, mais les
## monstres sortent de l'écran, je ne les vois pas (mais ils agissent) »). La rangée des héros porte SEPT cartes
## depuis cet essai, et la septième ne sert qu'à ça : elle se montre quand un allié a besoin d'une place et que les
## six autres sont prises.
##
## ⚠️ L'ESSAI PREND LA VRAIE SCÈNE, et c'est la seule fois de cette suite : le défaut est une question de PLACE, et
## une place ne se mesure que là où les cartes existent — les autres essais se contentent du modèle.
func test_un_allie_se_montre_meme_avec_six_heros() -> void:
	var titre := "Un allié invoqué a une carte même quand la rangée est pleine de six héros"
	_debut(titre)

	var ecran: Control = (load("res://Scenes/Battle/combat.tscn") as PackedScene).instantiate()
	add_child(ecran)
	_egal(
		ecran.portraits_joueurs.size(), 7,
		"La rangée du couloir porte SEPT cartes : six héros, et le débordement d'un allié"
	)

	var equipe: Array[FicheEntite] = []
	for i in range(6):
		equipe.append(_un_combattant("Heros%d" % (i + 1)))
	ecran.equipe_joueurs = equipe
	ecran._mettre_a_jour_affichage_equipe()

	var debordement: Control = ecran.portraits_joueurs[6]
	_verifier(not debordement.visible, "Sans allié, la carte de débordement reste cachée")
	for i in range(6):
		_verifier(ecran.portraits_joueurs[i].visible, "…et les six cartes de héros se montrent, elles")

	var allie: FicheEntite = ecran._faire_naitre_un_allie_invoque(_un_combattant("Kobold"))
	_verifier(allie != null, "L'allié est né dans l'emplacement de la troupe")
	_verifier(debordement.visible, "…et il SE MONTRE, alors que les six cartes sont prises")
	var etiquette: Label = debordement.find_child("LabelNom", true, false)
	_verifier(str(etiquette.text).contains("Kobold"), "Sa carte porte son nom (« %s »)" % etiquette.text)
	_verifier(str(etiquette.text).contains("(1)"), "…et son nombre, comme un emplacement de monstres")

	# ⚠️ ET LA MÊME CARTE SERT AUX RANGS PLUS COURTS : à quatre héros, l'allié prend la première carte libre, et il
	# reste donc visible sans que le débordement ait à servir.
	ecran.equipe_joueurs = [equipe[0], equipe[1]] as Array[FicheEntite]
	ecran._mettre_a_jour_affichage_equipe()
	_verifier(not debordement.visible, "À deux héros, c'est la carte libre n° 2 qui le montre")
	_verifier(ecran.portraits_joueurs[2].visible, "…et elle le porte bien")

	remove_child(ecran)
	ecran.free()
	_fin(titre)


## ==============================================================================
## 6. LA MANCHE DU COULOIR : QUI REÇOIT UN ORDRE, ET QUI JOUE TOUT SEUL
## ==============================================================================

func test_le_couloir_demande_son_ordre_a_qui_il_commande() -> void:
	var nom := "Le couloir ne demande un ordre qu'à ceux que le joueur commande, et suit la constante"
	_debut(nom)

	var ecran: Variant = _le_couloir()
	var alpha := _un_combattant("Alpha")
	var beta := _un_combattant("Beta")
	var equipe: Array[FicheEntite] = [alpha, beta]
	ecran.equipe_joueurs = equipe
	var allie: FicheEntite = ecran._faire_naitre_un_allie_invoque(_un_combattant("Kobold"))

	# ⭐⭐⭐ UN HÉROS EST TOUJOURS COMMANDÉ, ET UN ALLIÉ SUIT LA CONSTANTE DU PROJET (voir
	# GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA) : l'essai suit sa valeur, quelle qu'elle soit, pour rester vrai si
	# l'auteur la retourne — c'est justement ce qu'il a demandé (« juste la valeur à changer sur true/false »).
	_verifier(ecran._est_commande_par_le_joueur(alpha), "Un héros est commandé par le joueur")
	if GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA:
		_verifier(
			not ecran._est_commande_par_le_joueur(allie),
			"Méné par l'IA (le réglage par défaut), l'allié ne reçoit pas d'ordre"
		)
	else:
		_verifier(
			ecran._est_commande_par_le_joueur(allie),
			"Donné au joueur, l'allié est commandé comme un héros"
		)

	# ⭐⭐⭐ ET LA FILE DE PLANIFICATION SUIT LA MÊME RÈGLE : la troupe toujours, l'allié SEULEMENT s'il est commandé.
	# ⚠️ C'est ELLE que la manche parcourt (voir `_la_file_de_planification`) : une créature qu'on n'y met pas ne
	# reçoit aucun ordre — c'est l'IA qui joue son tour, à l'exécution.
	var file: Array[FicheEntite] = ecran._la_file_de_planification()
	_verifier(file.has(alpha) and file.has(beta), "La file contient les deux héros")
	if GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA:
		_egal(file.size(), equipe.size(), "…et rien de plus : l'allié est joué par l'IA")
	else:
		_egal(file.size(), equipe.size() + 1, "…et l'allié, qui reçoit son ordre comme un héros")
		_egal(file[file.size() - 1], allie, "…APRÈS les héros : c'est le rang de sa carte dans la rangée")

	# ⚠️⚠️ LA FACE QUI PROTÈGE LES MONSTRES : une créature d'en face n'est JAMAIS commandée par le joueur, quelle que
	# soit la constante — sans quoi la manche lui demanderait un ordre et son IA ne jouerait plus.
	var griffu := _un_combattant("Griffu")
	_verifier(not ecran._est_commande_par_le_joueur(griffu), "Une créature d'en face n'est jamais commandée")
	_verifier(not ecran._est_commande_par_le_joueur(null), "Et personne ne commande rien")

	ecran.free()
	_fin(nom)


## ==============================================================================
## 7. LA VISÉE : LA CASE OÙ L'ON INVOQUE SE CLIQUE (MODE TACTIQUE)
## ==============================================================================

## ⭐⭐⭐ LA FINITION DEMANDÉE PAR L'AUTEUR (21 déc. 2026) : « tu peux finir la visée en mode tactique ». Une
## invocation se vise sur une CASE, comme une zone — mais elle n'EN EST PAS UNE : elle ne touche personne, donc la
## règle de placement de l'IA (celle qui cherche à couvrir des ennemis, voir `_placement_de_zone`) ne doit pas la
## voir. C'est toute la raison d'être de `_le_pouvoir_se_vise_sur_une_case`.
func test_une_invocation_se_vise_sur_une_case_vide() -> void:
	var nom := "En tactique, une invocation se vise sur une case — et une case occupée est refusée"
	_debut(nom)

	var ecran: Variant = _la_grille()
	var heros: FicheEntite = ecran.equipe[0]

	var modele := _un_combattant("Kobold")
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.INVOCATION
	effet.invocations = { "1": modele }
	var cap := FicheCapacite.new()
	cap.nom = "Invocation de l'essai"
	cap.categorie = "Sort"
	cap.cible = GameConstants.Target.SELF
	cap.cible_plateau = GameConstants.Target.SELF
	cap.range_squares = 3
	cap.cost = GameConstants.AbilityCost.ATWILL
	var effets: Array[EffetCapacite] = [effet]
	cap.effets = effets

	# ⭐⭐⭐ LA QUESTION DU CLIC : une invocation se vise-t-elle sur une CASE ? Oui — comme une zone, et pour une
	# raison différente : une zone TOUCHE, une invocation FAIT NAÎTRE. ⚠️ Mais elle n'est PAS une zone, et c'est ce
	# que la seconde vérification protège : sans elle, les invocations des monstres passeraient par la règle de
	# placement des zones, qui refuse ce qui ne prend personne.
	_verifier(ecran._la_capacite_invoque(cap), "L'écran reconnaît la capacité qui invoque")
	_verifier(ecran._le_pouvoir_se_vise_sur_une_case(cap), "…et il la vise sur une CASE")
	_verifier(not ecran._le_pouvoir_vise_une_zone(cap), "⚠️ …sans en faire une zone pour autant")
	_verifier(not ecran._la_capacite_invoque(FicheCapacite.new()), "Une capacité ordinaire n'invoque pas")

	# 1. UNE CASE VIDE : la créature naît LÀ, exactement.
	ecran.unite_active = heros
	ecran.pouvoir_choisi = { "capacite": cap }
	var libre: Vector2i = ecran._la_case_d_une_invocation(heros, cap, [] as Array[Vector2i])
	_verifier(libre != ecran.AUCUNE_CASE, "Une case vide est disponible autour du héros")
	var pose: bool = ecran._poser_la_zone(libre)
	_verifier(pose, "Le clic sur une case vide pose l'invocation")
	_egal(ecran.allies.size(), 1, "…et une créature est née")
	if ecran.allies.size() == 1:
		var bete: FicheEntite = ecran.allies[0]
		_egal(ecran.plateau.origine_de(bete), libre, "…EXACTEMENT sur la case visée")
		_verifier(ecran._est_un_allie_invoque(bete), "…du côté de la troupe")
	# ⚠️ L'ACTION EST DÉPENSÉE, comme pour tout pouvoir lancé.
	_verifier(ecran.action_prise, "Le lancement a dépensé l'action")

	# 2. ⭐⭐⭐ UNE CASE OCCUPÉE : refusée — les mots de l'auteur, « on n'invoque pas sur une case occupée » — et RIEN
	# n'est dépensé, comme une zone hors de portée.
	ecran.action_prise = false
	ecran.pouvoir_choisi = { "capacite": cap }
	var avant: int = ecran.allies.size()
	var sur_le_heros: Vector2i = ecran.plateau.origine_de(heros)
	var pose_occupee: bool = ecran._poser_la_zone(sur_le_heros)
	_verifier(not pose_occupee, "Le clic sur une case OCCUPÉE est refusé")
	_egal(ecran.allies.size(), avant, "…et personne n'est né")
	_verifier(not ecran.action_prise, "…et l'action n'est pas dépensée")
	_verifier(not ecran.pouvoir_choisi.is_empty(), "…le pouvoir reste armé : on peut viser ailleurs")

	ecran.queue_free()
	_fin(nom)
