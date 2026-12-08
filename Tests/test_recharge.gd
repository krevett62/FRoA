extends Node

## LES CAPACITÉS À RECHARGE (cost = RECHARGE) : une capacité qui S'USE, puis se regagne au fil des
## tours — le souffle du dragon, qui ne sort pas deux tours de suite.
##
## La mécanique : le porteur la lance une fois (ou `usages_max` fois), elle devient indisponible, et
## au DÉBUT DE CHACUN DE SES TOURS un 1d100 STRICTEMENT inférieur à `recharge_rate` la lui rend.
## Elle réutilise le compteur « par rencontre », qui n'est pas sauvegardé : un nouveau combat
## commence toujours avec la capacité prête.
##
## Ce que ces tests protègent : le seuil (plus petit STRICTEMENT), le fait qu'on ne relance QUE ce
## qui a été dépensé, et le but de tout ceci — un monstre ne peut pas enchaîner sa capacité.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"
const GRAINE := 20260419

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


## Une capacité de monstre : un souffle qui ne sort qu'une fois sur trois.
func _souffle(taux: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = "souffle_ardent"
	cap.nom = "Souffle ardent"
	cap.cost = GameConstants.AbilityCost.RECHARGE
	cap.recharge_rate = taux
	cap.usages_max = 1
	cap.cible = GameConstants.Target.ENEMY_GROUP
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = "10"
	cap.effets.append(effet)
	return cap


func _dragon(taux: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Dragon"
	fiche.pv_max = 40
	fiche.pv_actuels = 40
	fiche.capacites_innées.append(_souffle(taux))
	return fiche


func _heros() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Héros"
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	return fiche


## Le tirage qu'un `seed()` donné produira pour le prochain d100. Le hasard de Godot étant
## reproductible à graine fixée, c'est ce qui rend ces tests EXACTS au lieu de « très probablement ».
func _prochain_tirage() -> int:
	seed(GRAINE)
	return DiceUtils.random_int(1, 100)


## ==============================================================================
## 1. LA CAPACITÉ EST DE TYPE RECHARGE
## ==============================================================================

func test_la_capacite_de_recharge() -> void:
	_debut("Une capacité de recharge se lit comme telle et part prête")

	var fiche := _dragon(33)
	var cap := fiche.capacites_innées[0]
	_egal(cap.cost, GameConstants.AbilityCost.RECHARGE, "Son coût est RECHARGE")
	_egal(cap.usages_max, 1, "Un monstre l'utilise une fois")
	_egal(fiche.get_cout_texte(cap), "recharge 33 %", "Son coût s'écrit en pourcentage")
	_verifier(fiche.peut_lancer(cap), "Elle est disponible au départ")
	_egal(fiche.get_reserve_texte(cap), "prêt", "…et la fiche le dit")
	_verifier(
		fiche.get_capacites_utilisables().has(cap),
		"Elle fait partie de ce que la créature peut lancer"
	)

	_fin("Une capacité de recharge se lit comme telle et part prête")


## ==============================================================================
## 2. ELLE S'USE
## ==============================================================================

func test_elle_s_use() -> void:
	_debut("Une fois lancée, elle n'est plus disponible du tout")

	var fiche := _dragon(33)
	var cap := fiche.capacites_innées[0]
	_verifier(fiche.payer_cout(cap), "On la paie une fois")
	_verifier(not fiche.peut_lancer(cap), "…et elle n'est plus lançable")
	_egal(fiche.get_reserve_texte(cap), "en recharge (33 %)", "La fiche annonce la recharge")
	_verifier(
		not fiche.get_capacites_utilisables().has(cap),
		"Elle sort de la liste des capacités utilisables"
	)
	_verifier(not fiche.payer_cout(cap), "On ne peut pas la payer deux fois")

	# ⚠️ Le taux 0 n'est pas « toujours prêt » mais « jamais regagnée » : c'est une lecture honnête
	# du pourcentage, et c'est ainsi qu'un pouvoir à usage unique par combat s'écrit.
	var unique := _dragon(0)
	var cap_unique := unique.capacites_innées[0]
	unique.payer_cout(cap_unique)
	_verifier(unique.tenter_recharges().is_empty(), "À 0 %, aucune chance de la regagner")
	_verifier(not unique.peut_lancer(cap_unique), "…elle reste indisponible")

	_fin("Une fois lancée, elle n'est plus disponible du tout")


## ==============================================================================
## 3. LE TIRAGE DU DÉBUT DE TOUR
## ==============================================================================

func test_le_seuil_de_recharge() -> void:
	_debut("Le tirage rend la capacité si le d100 est STRICTEMENT sous le taux")
	var tirage := _prochain_tirage()
	print("  (le d100 de la graine %d vaut %d)" % [GRAINE, tirage])

	# Un taux ÉGAL au tirage ne suffit pas : c'est ce qui prouve le « strictement inférieur ».
	var fiche := _dragon(tirage)
	var cap := fiche.capacites_innées[0]
	fiche.payer_cout(cap)
	seed(GRAINE)
	var pretes := fiche.tenter_recharges()
	_egal(
		pretes.size(), 0,
		"Un taux égal au tirage (%d) ne recharge pas" % tirage
	)
	_verifier(not fiche.peut_lancer(cap), "…la capacité reste dépensée")

	# Un point de plus, et elle revient.
	var chanceux := _dragon(mini(100, tirage + 1))
	var cap_chanceux := chanceux.capacites_innées[0]
	chanceux.payer_cout(cap_chanceux)
	seed(GRAINE)
	var revenues := chanceux.tenter_recharges()
	var attendu := 1 if tirage + 1 <= 100 else 0
	_egal(
		revenues.size(), attendu,
		"Un taux d'un point au-dessus (%d) recharge%s" % [mini(100, tirage + 1), "" if attendu == 1 else " pas, le tirage étant déjà à 100"]
	)
	if attendu == 1:
		_egal(revenues[0].id, "souffle_ardent", "…et c'est bien la capacité rendue")
		_verifier(chanceux.peut_lancer(cap_chanceux), "…qui redevient lançable")

	_fin("Le tirage rend la capacité si le d100 est STRICTEMENT sous le taux")


## ==============================================================================
## 4. ON NE RELANCE QUE CE QUI A ÉTÉ DÉPENSÉ
## ==============================================================================

func test_on_ne_relance_que_le_depense() -> void:
	_debut("Une capacité encore prête ne change pas, et les autres coûts ne sont pas touchés")

	var fiche := _dragon(100)
	var cap := fiche.capacites_innées[0]
	_verifier(fiche.tenter_recharges().is_empty(), "Une capacité jamais lancée n'a rien à regagner")
	_verifier(fiche.peut_lancer(cap), "…et elle est toujours prête")
	_verifier(fiche.payer_cout(cap), "Le souffle se lance donc une première fois")

	# Un pouvoir « par rencontre » et un pouvoir « par jour » : la recharge ne les concerne pas.
	var par_rencontre := _souffle(100)
	par_rencontre.id = "hurlement"
	par_rencontre.cost = GameConstants.AbilityCost.ENCOUNTER
	var par_jour := _souffle(100)
	par_jour.id = "prescience"
	par_jour.cost = GameConstants.AbilityCost.DAILY
	fiche.capacites_innées.append(par_rencontre)
	fiche.capacites_innées.append(par_jour)
	fiche.payer_cout(par_rencontre)
	fiche.payer_cout(par_jour)

	# Le souffle, lui, est de type RECHARGE : il retente sa chance. ⚠️ Un taux de 100 % laisse
	# passer un tirage de 100 pile (le seuil est STRICTEMENT inférieur), donc on laisse quelques
	# tours plutôt que de parier sur un tirage précis — cinq échecs d'affilée, c'est une chance sur
	# dix milliards, alors qu'un tirage imposé serait un test qui mentirait un jour sur cent.
	var rendue := false
	for i in range(5):
		var revenues := fiche.tenter_recharges()
		for cap_rendue in revenues:
			_egal(
				cap_rendue.cost, GameConstants.AbilityCost.RECHARGE,
				"Seul ce qui est de type RECHARGE est relancé (%s)" % cap_rendue.nom
			)
			_egal(cap_rendue.id, "souffle_ardent", "…et c'est bien elle")
			rendue = true
		if rendue:
			break
	_verifier(rendue, "Le souffle finit par revenir")
	_verifier(fiche.peut_lancer(cap), "…et il est de nouveau lançable")
	_verifier(
		not fiche.peut_lancer(par_rencontre),
		"Le pouvoir par rencontre, lui, reste dépensé (c'est reinitialiser_usages_rencontre qui le rend)"
	)

	# Et le début d'un combat les retrouve toutes prêtes.
	fiche.capacites_innées.erase(par_rencontre)
	fiche.capacites_innées.erase(par_jour)
	fiche.payer_cout(cap)
	_verifier(not fiche.peut_lancer(cap), "Dépensée…")
	fiche.reinitialiser_usages_rencontre()
	_verifier(fiche.peut_lancer(cap), "…et un nouveau combat la retrouve prête")

	_fin("Une capacité encore prête ne change pas, et les autres coûts ne sont pas touchés")


## ==============================================================================
## 5. LE BUT : LE MONSTRE NE L'ENCHAÎNE PAS
## ==============================================================================

func test_le_monstre_ne_l_enchaine_pas() -> void:
	_debut("L'IA ne peut plus choisir une capacité qu'elle vient de lancer")

	var heros := _heros()
	var monstre := _dragon(25)

	# Une instance SANS l'ajouter à l'arbre : l'IA est une fonction de calcul, elle n'a besoin
	# d'aucun écran monté. (Ajouté à l'arbre, l'écran réclamerait une équipe active et signalerait
	# une erreur — ce n'est pas ce qu'on teste ici.)
	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	combat.equipe_joueurs = [heros] as Array[FicheEntite]
	var distance := GameConstants.Distance.CLOSE

	var utilisations := 0
	for i in range(40):
		var action: Dictionary = combat.calculer_action_ia(monstre, distance)
		if action.type == "CAPACITE":
			utilisations += 1
			_egal(
				action.capacite.cost, GameConstants.AbilityCost.RECHARGE,
				"La seule capacité connue du monstre est celle-ci"
			)
	_verifier(utilisations > 0, "Tant qu'elle est prête, le monstre peut la choisir (sur 40 tours)")
	print("  (l'IA l'a choisie %d fois sur 40 tant qu'elle était prête)" % utilisations)

	# Elle l'a lancée : à partir de là, plus jamais.
	_verifier(monstre.payer_cout(monstre.capacites_innées[0]), "Le monstre la lance")
	for i in range(40):
		var action: Dictionary = combat.calculer_action_ia(monstre, distance)
		_verifier(
			action.type != "CAPACITE",
			"Le monstre ne peut plus la choisir : il attaque à la place (tour %d)" % i
		)
	_egal(
		combat.calculer_action_ia(monstre, distance).type, "ATTAQUE",
		"…il se rabat sur son attaque de base"
	)

	combat.free()
	_fin("L'IA ne peut plus choisir une capacité qu'elle vient de lancer")


## ==============================================================================
## 6. UN NOUVEAU COMBAT REMET LES MONSTRES À NEUF, EUX AUSSI
## ==============================================================================
##
## ⚠️ Seule l'équipe du joueur recevait la remise à neuf du début de combat. Or l'arène de mise au
## point GARDE ses fiches préparées d'un essai à l'autre : un souffle de dragon lancé une fois y
## restait donc dépensé pour l'essai suivant, à charge pour le seul tirage de recharge de le rendre —
## et l'IA écrit son intention AVANT ce tirage. Deux camps, une règle.

func test_un_nouveau_combat_remet_les_monstres_a_neuf() -> void:
	_debut("Les monstres reçoivent eux aussi la remise à neuf du début de combat")

	# Un dragon dont le souffle ne se rechargera JAMAIS de lui-même (taux 0 %) : s'il redevient
	# lançable, c'est forcément la remise à neuf qui l'a rendu.
	var modele := _dragon(0)
	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	combat.equipe_joueurs = [_heros()] as Array[FicheEntite]
	# La rencontre telle que l'écran de combat la reçoit : le groupe DUPLIQUE son modèle, donc la
	# bête qui compte est celle du groupe.
	combat.groupes_ennemis.append(GroupeEnnemis.new(0, modele, 1, GameConstants.Distance.CLOSE))
	var bete: FicheEntite = combat.groupes_ennemis[0].membres[0]
	var souffle := bete.capacites_innées[0]
	_verifier(bete.payer_cout(souffle), "Le monstre sort son souffle")
	_verifier(not bete.peut_lancer(souffle), "…et il est dépensé")
	_verifier(
		bete.tenter_recharges().is_empty(),
		"…sans aucune chance de revenir : le taux est de 0 %"
	)

	combat.remettre_les_usages_a_neuf()
	_verifier(
		bete.peut_lancer(souffle),
		"Un nouveau combat le retrouve prêt, pour le monstre comme pour le héros"
	)
	combat.free()
	_fin("Les monstres reçoivent eux aussi la remise à neuf du début de combat")
