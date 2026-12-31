extends Node

## ⭐⭐ LES PRODUCTEURS DONNENT LEUR NIVEAU À L'ÉTAT QU'ILS POSENT (demande de l'auteur, 7 déc. 2026 :
## « vas-y pour les producteurs »).
##
## Un état porte des effets (le « 1d3 par tour » d'un poison) ; jusqu'ici, il les portait toujours à sa
## force de catalogue. Désormais, celui qui le POSE peut prêter la sienne : une arme, un piège ou un
## événement disent « je pose CET état, à CE niveau » (champ `niveau_effet`), et une capacité le dit par
## L'EFFET qui porte l'état (`EffetCapacite.niveau_effet`) — ⚠️ depuis le 5 janv. 2027 la fiche d'une
## capacité n'a plus de niveau à elle : ce qu'elle fait, c'est ce que ses effets font. Le niveau multiplie
## la formule de base des effets de l'état — c'est `EffetCapacite.formule_effective` qui le fait, et le
## pourcentage d'arme en est exclu.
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

	# ⚠️ L'ÉTAT ET SON NIVEAU VIVENT SUR L'EFFET (`statuts_infliges`, `niveau_effet`) : la fiche du piège n'a
	# plus ni `statut_inflige` ni `niveau_effet` (nettoyage de janvier 2027) — chaque EffetCapacite porte tout.
	var niveau_a_donner := 3

	# --- LE PIÈGE DONT L'EFFET ANNONCE UN NIVEAU ---
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "0"
	effet.statuts_infliges = PackedStringArray([temoin.id])
	effet.niveau_effet = niveau_a_donner
	var piege := FichePiege.new()
	piege.nom = "Dards du couloir"
	piege.effets_piege.append(effet)
	var victime := _vivant()
	var victimes: Array[FicheEntite] = [victime]
	Piege.appliquer_les_effets(piege, victimes, null)
	_verifier(not victime.etats_actifs.is_empty(), "Le piège pose l'état porté par son effet")
	if not victime.etats_actifs.is_empty():
		var entree: Dictionary = victime.etats_actifs[0]
		_egal(int(entree.get("niveau", -1)), niveau_a_donner, "…avec le niveau que l'effet annonce")
		_egal(int(entree.get("valeur", 0)), base * niveau_a_donner, "…et une valeur trois fois plus forte")

	# --- LE MÊME PIÈGE SANS NIVEAU : RIEN NE CHANGE (les fiches d'aujourd'hui ne bougent pas) ---
	# ⚠️ Un AUTRE effet, sans niveau : partager celui du dessus lui ferait lire son niveau.
	var effet_nu := EffetCapacite.new()
	effet_nu.type = GameConstants.Effect.STATUT
	effet_nu.cible_stat = GameConstants.EffectTarget.HP
	effet_nu.formule = "0"
	effet_nu.statuts_infliges = PackedStringArray([temoin.id])
	var piege_nu := FichePiege.new()
	piege_nu.nom = "Dards ordinaires"
	piege_nu.effets_piege.append(effet_nu)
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
	_debut("Une capacité pose son état au niveau que son EFFET annonce")
	var temoin := _etat_a_effet_chiffre()
	_verifier(temoin != null, "Le catalogue a un état dont un effet porte un nombre entier")
	if temoin == null:
		_fin("Une capacité pose son état au niveau que son EFFET annonce")
		return
	var base := _valeur_sans_niveau(temoin)

	var combat: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	_verifier(combat != null, "Le script du combat s'instancie hors de sa scène")
	if combat == null:
		_fin("Une capacité pose son état au niveau que son EFFET annonce")
		return

	var capacite := FicheCapacite.new()
	capacite.nom = "Morsure venimeuse"
	# ⭐⭐⭐⭐⭐ L'ÉTAT DE LA CAPACITÉ SE RANGE DANS UN EFFET, ET LE NIVEAU AVEC LUI (5 janv. 2027) : le champ
	# `statut_inflige` a été RETIRÉ — un effet de type STATUT rangé dans `effets_hit` vaut exactement ce que
	# valait l'ancien champ, un état qui ne tombe que si le coup touche (voir `FicheCapacite.get_effets_pour`)
	# — et le `niveau_effet` de la fiche a suivi le même chemin : c'est CELUI DE L'EFFET que le module lit,
	# pour multiplier sa formule et pour donner son niveau à l'état qu'il pose.
	var etat_de_la_morsure := EffetCapacite.new()
	etat_de_la_morsure.type = GameConstants.Effect.STATUT
	etat_de_la_morsure.statuts_infliges = PackedStringArray([temoin.id])
	etat_de_la_morsure.niveau_effet = 4
	capacite.effets_hit.append(etat_de_la_morsure)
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
	var etat_de_l_ordinaire := EffetCapacite.new()
	etat_de_l_ordinaire.type = GameConstants.Effect.STATUT
	etat_de_l_ordinaire.statuts_infliges = PackedStringArray([temoin.id])
	ordinaire.effets_hit.append(etat_de_l_ordinaire)
	var proie2 := _vivant()
	combat.appliquer_statut_de_capacite(proie2, ordinaire)
	_verifier(not proie2.etats_actifs.is_empty(), "La capacité sans niveau pose aussi son état")
	if not proie2.etats_actifs.is_empty():
		_egal(int(proie2.etats_actifs[0].get("niveau", -1)), 0, "…au niveau 0")

	combat.free()
	_fin("Une capacité pose son état au niveau que son EFFET annonce")


## ==============================================================================
## 3. L'ÉTAT PORTÉ PAR UN EFFET — LA FORME NEUVE (EffetCapacite.statuts_infliges)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LES DEUX TROUS DU 16 DÉC. 2026 ET DU 5 JANV. 2027, et ce test est leur garde-fou. Depuis qu'un
## EFFET peut porter son propre état — et ses chances — (voir EffetCapacite.statuts_infliges), le niveau ne
## lui parvenait plus : le chemin des capacités passait « 0 » EN DUR au module (voir
## ActionsDeCombat.lancer_une_capacite). Un état infligé par un effet arrivait donc TOUJOURS au niveau 0 —
## question de l'auteur : « dans les effets statut infligé on ne peut pas infliger un niveau de statut ? ».
## Les pièges et les placeables, eux, le passaient déjà. ⚠️ ET DEPUIS LE 5 JANV. 2027 LE NIVEAU VIT SUR
## L'EFFET, le seul endroit que le module lit encore : la fiche d'une capacité n'en a plus.
##
## ⚠️ On éprouve la RÈGLE sur un effet et un ÉTAT MONTÉS ICI : jamais sur une entrée du catalogue, dont la
## formule peut changer demain.
func test_un_effet_qui_porte_un_etat_recoit_le_niveau_de_sa_capacite() -> void:
	_debut("Un effet qui porte un état lui donne SON niveau")
	var temoin := _etat_a_effet_chiffre()
	_verifier(temoin != null, "Le catalogue a un état dont un effet porte un nombre entier")
	if temoin == null:
		_fin("Un effet qui porte un état lui donne SON niveau")
		return
	var base := _valeur_sans_niveau(temoin)
	var regles: ReglesCombat = GameState.get_regles()
	var niveau_a_donner := 3

	# L'EFFET QUI PORTE L'ÉTAT (monté ici) : la chance par défaut fait qu'AUCUN dé n'est consommé.
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "0"
	effet.statuts_infliges = PackedStringArray([temoin.id])

	var cap := FicheCapacite.new()
	cap.nom = "Regard du spectre"
	cap.cost = GameConstants.AbilityCost.ATWILL
	effet.niveau_effet = niveau_a_donner
	cap.effets = [effet] as Array[EffetCapacite]

	var proie := _vivant()
	var rapport := ActionsDeCombat.lancer_une_capacite(regles, _vivant(), cap, [proie])
	_verifier(bool(rapport["valide"]), "La capacité part (« %s »)" % str(rapport["raison"]))
	_verifier(not proie.etats_actifs.is_empty(), "L'état porté par l'effet est bien posé")
	if not proie.etats_actifs.is_empty():
		var entree: Dictionary = proie.etats_actifs[0]
		_egal(int(entree.get("niveau", -1)), niveau_a_donner, "…au niveau que la capacité annonce")
		_egal(int(entree.get("valeur", 0)), base * niveau_a_donner, "…et une valeur trois fois plus forte")

	# ⚠️ SANS NIVEAU : c'est un AUTRE effet, qui n'en annonce aucun — partager celui du dessus lui ferait
	# lire son niveau, et l'essai ne mesurerait plus ce qu'il croit.
	var effet_nu := EffetCapacite.new()
	effet_nu.type = GameConstants.Effect.STATUT
	effet_nu.cible_stat = GameConstants.EffectTarget.HP
	effet_nu.formule = "0"
	effet_nu.statuts_infliges = PackedStringArray([temoin.id])
	var cap_nue := FicheCapacite.new()
	cap_nue.nom = "Regard ordinaire"
	cap_nue.cost = GameConstants.AbilityCost.ATWILL
	cap_nue.effets = [effet_nu] as Array[EffetCapacite]
	var proie_nue := _vivant()
	ActionsDeCombat.lancer_une_capacite(regles, _vivant(), cap_nue, [proie_nue])
	_verifier(not proie_nue.etats_actifs.is_empty(), "La capacité sans niveau pose aussi son état")
	if not proie_nue.etats_actifs.is_empty():
		_egal(int(proie_nue.etats_actifs[0].get("niveau", -1)), 0, "…au niveau 0")
		_egal(int(proie_nue.etats_actifs[0].get("valeur", 0)), base, "…et à sa valeur de catalogue")

	_fin("Un effet qui porte un état lui donne SON niveau")


## ==============================================================================
## 4. LE NIVEAU ÉCRIT SUR L'EFFET — LE SPÉCIFIQUE L'EMPORTE SUR LE GÉNÉRAL
## ==============================================================================

## ⭐⭐⭐ RÈGLE DE L'AUTEUR (16 déc. 2026) : « il faut l'ajouter par effet, c'est important […] s'il y a un
## niveau sur l'effet on ignore la valeur dans capacité pour cet effet là (spécifique l'emporte sur
## général) ». ⚠️ LE « GÉNÉRAL » A CHANGÉ DE CAMP LE 5 JANV. 2027 : la fiche d'une capacité n'a plus de
## `niveau_effet`, donc c'est le niveau que le PRODUCTEUR passe au module qui fait office de défaut (les
## pièges, les placeables et les sorts l'y passent — voir `piege.gd`). L'effet qui écrit le sien doit
## toujours l'emporter, et c'est ce que l'essai éprouve ici, par la porte publique du module.
##
## ⚠️ LE DISCRIMINANT : le producteur annonce 5 et l'effet annonce 1. Les deux nombres sont VOLONTAIREMENT
## différents, et le niveau 1 est choisi pour que la valeur attendue soit la BASE elle-même — si le module
## lisait encore le 5 reçu, le niveau serait 5 et la valeur cinq fois plus forte.
func test_le_niveau_ecrit_sur_l_effet_l_emporte_sur_celui_du_producteur() -> void:
	_debut("Le niveau écrit sur l'effet l'emporte sur celui que le producteur annonce")
	var temoin := _etat_a_effet_chiffre()
	_verifier(temoin != null, "Le catalogue a un état dont un effet porte un nombre entier")
	if temoin == null:
		_fin("Le niveau écrit sur l'effet l'emporte sur celui que le producteur annonce")
		return
	var base := _valeur_sans_niveau(temoin)
	var regles: ReglesCombat = GameState.get_regles()

	# L'EFFET PORTE SON PROPRE NIVEAU : c'est LUI qui doit être lu.
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "0"
	effet.statuts_infliges = PackedStringArray([temoin.id])
	effet.niveau_effet = 1

	# ⚠️ LE PRODUCTEUR ANNONCE 5 — le dixième argument du module, celui que les pièges lui passent.
	var proie := _vivant()
	var rendu: ResultatEffets = ApplicationEffets.appliquer_et_rendre(
		[effet] as Array[EffetCapacite], [proie] as Array[FicheEntite], regles,
		false, 0, "", "Un piège", GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 5
	)
	_verifier(rendu != null, "Le module rend son rapport")
	_verifier(not proie.etats_actifs.is_empty(), "L'état est posé")
	if not proie.etats_actifs.is_empty():
		var entree: Dictionary = proie.etats_actifs[0]
		_egal(int(entree.get("niveau", -1)), 1,
			"…au niveau de l'EFFET (1), et NON à celui du producteur (5)")
		_egal(int(entree.get("valeur", 0)), base,
			"…et à la valeur de base : au niveau 1, rien ne se multiplie")

	_fin("Le niveau écrit sur l'effet l'emporte sur celui que le producteur annonce")
