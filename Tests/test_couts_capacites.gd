extends Node

## Mécanique des coûts de capacités. C'est FicheCapacite.cost qui choisit le système
## (mana, vigueur, emplacement de sort, usages limités, à volonté) et FicheEntite qui
## l'applique, en un seul endroit : peut_lancer(), payer_cout(), se_reposer().
##
## C'est ce découplage qui permet au moteur de faire tourner plusieurs styles de jeu
## (à mana, à emplacements à la D&D/Wizardry, à vigueur...) sans code spécifique.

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


func _creer_entite() -> FicheEntite:
	var entite := FicheEntite.new()
	entite.nom = "Testeur"
	return entite


func _creer_cap(nom_cap: String, cout: GameConstants.AbilityCost) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom_cap
	cap.cost = cout
	return cap


func _slots(valeurs: Array) -> Array[int]:
	var resultat: Array[int] = []
	resultat.assign(valeurs)
	return resultat


## ==============================================================================
## 1. LES RÉSERVES CONTINUES : MANA ET VIGUEUR
## ==============================================================================

func test_cout_mana() -> void:
	_debut("Coût en mana (MP)")

	var perso := _creer_entite()
	perso.mp_max = 10
	perso.mp_actuels = 5

	var cap := _creer_cap("Boule de feu", GameConstants.AbilityCost.MP)
	cap.cout_mana = 4

	_verifier(perso.peut_lancer(cap), "5 MP suffisent pour un sort à 4")
	_egal(perso.get_cout_texte(cap), "4 MP", "Coût affiché")
	_egal(perso.get_reserve_texte(cap), "5/10 MP", "Réserve affichée")
	_verifier(perso.payer_cout(cap), "Le paiement doit réussir")
	_egal(perso.mp_actuels, 1, "Le mana est déduit")

	cap.cout_mana = 3
	_verifier(not perso.peut_lancer(cap), "1 MP ne suffit pas pour 3")
	_verifier(not perso.payer_cout(cap), "Le paiement est refusé")
	_egal(perso.mp_actuels, 1, "Rien n'est déduit quand la réserve manque")

	_fin("Coût en mana (MP)")


func test_cout_vigueur() -> void:
	_debut("Coût en vigueur (SP)")

	var perso := _creer_entite()
	perso.sp_max = 6
	perso.sp_actuels = 6

	var cap := _creer_cap("Coup puissant", GameConstants.AbilityCost.SP)
	cap.cout_stamina = 3

	_egal(perso.get_cout_texte(cap), "3 SP", "Coût affiché")
	_verifier(perso.payer_cout(cap), "Le paiement doit réussir")
	_egal(perso.sp_actuels, 3, "La vigueur est déduite")
	_verifier(perso.payer_cout(cap), "Un second coup passe encore avec 3 SP")
	_egal(perso.sp_actuels, 0, "Vigueur épuisée")
	_verifier(not perso.payer_cout(cap), "Plus assez de vigueur pour un troisième coup")

	_fin("Coût en vigueur (SP)")


## ==============================================================================
## 2. LES EMPLACEMENTS DE SORTS (SLOT, le coût par défaut)
## ==============================================================================

func test_cout_slot() -> void:
	_debut("Coût en emplacement de sort (SLOT)")

	var perso := _creer_entite()
	perso.spell_slots_max = _slots([2, 1, 0, 0, 0, 0, 0, 0, 0, 0])
	perso.spell_slots_actuels = _slots([2, 1, 0, 0, 0, 0, 0, 0, 0, 0])

	var cap := _creer_cap("Soins légers", GameConstants.AbilityCost.SLOT)
	cap.niveau_slot = 1

	_egal(FicheCapacite.new().cost, GameConstants.AbilityCost.SLOT, "SLOT est le coût par défaut d'une capacité")
	_egal(perso.get_cout_texte(cap), "slot n1", "Coût affiché")
	_egal(perso.get_slots_libres(1), 2, "Deux emplacements de niveau 1")

	_verifier(perso.payer_cout(cap), "Premier lancement")
	_verifier(perso.payer_cout(cap), "Deuxième lancement")
	_egal(perso.get_slots_libres(1), 0, "Les deux emplacements sont dépensés")

	# ⚠️ RÈGLE DE L'AUTEUR : un sort reste lançable tant qu'il reste un emplacement de SON niveau OU
	# D'UN NIVEAU SUPÉRIEUR. Un lanceur à court de sorts de niveau 1 jette donc les mêmes sorts
	# depuis ses emplacements de niveau 2 — il n'en profite pas (slot_scaling = 0), mais il part.
	_verifier(perso.peut_lancer(cap), "Le niveau 1 est vide, mais un emplacement de niveau 2 est là")
	_egal(perso.niveau_d_emplacement_pour(cap), 2, "…et c'est le niveau 2 qui partira")
	_egal(perso.niveau_d_emplacement_pour(cap, 1), -1, "Un niveau 1 forcé est refusé : il est vide")
	_egal(perso.niveau_d_emplacement_pour(cap, 2), 2, "Le niveau 2 demandé est accepté")
	_egal(perso.niveau_d_emplacement_pour(cap, 3), -1, "Un niveau 3 vide est refusé")
	_egal(perso.get_niveaux_de_slot_possibles(cap), [2] as Array[int], "Un seul emplacement possible")

	_verifier(perso.payer_cout(cap), "…et le sort part dans l'emplacement supérieur")
	_egal(perso.get_slots_libres(2), 0, "C'est bien le niveau 2 qui a été dépensé")
	_egal(perso.get_slots_libres(1), 0, "Le niveau 1 n'a rien rendu")
	_verifier(not perso.peut_lancer(cap), "Plus rien du tout : le sort est indisponible")

	var cap2 := _creer_cap("Éclair", GameConstants.AbilityCost.SLOT)
	cap2.niveau_slot = 2
	_verifier(not perso.peut_lancer(cap2), "Le niveau 2 est épuisé aussi")

	perso.se_reposer()
	_egal(perso.get_slots_libres(1), 2, "Le repos rend les emplacements de niveau 1")
	_egal(perso.get_slots_libres(2), 1, "Le repos rend aussi ceux de niveau 2")
	_verifier(perso.peut_lancer(cap), "Le sort est de nouveau lançable")
	_egal(perso.niveau_d_emplacement_pour(cap), 1, "…et il repart de son propre niveau, le plus bas")
	_egal(perso.get_niveaux_de_slot_possibles(cap), [1, 2] as Array[int], "Les deux niveaux sont proposés")

	# ⚠️ On ne DESCEND jamais : un sort de niveau 2 ne se lance pas dans un emplacement de niveau 1.
	_egal(perso.niveau_d_emplacement_pour(cap2, 1), -1, "Le niveau 2 ne part pas d'un niveau 1")

	_fin("Coût en emplacement de sort (SLOT)")


## ==============================================================================
## 2bis. LE NIVEAU 0 : LES TOURS DE MAGIE NE CONSOMMENT RIEN
## ==============================================================================

func test_sort_de_niveau_zero() -> void:
	_debut("Un sort de niveau 0 ne consomme aucun emplacement")

	var perso := _creer_entite()
	perso.spell_slots_max = _slots([2, 1, 0, 0, 0, 0, 0, 0, 0, 0])
	perso.spell_slots_actuels = _slots([2, 1, 0, 0, 0, 0, 0, 0, 0, 0])

	# ⚠️ LE PIÈGE : la table des emplacements n'a PAS de niveau 0 (l'index 0 EST le niveau 1), donc
	# un tour de magie qui déclarerait `cost = SLOT` avec `niveau_slot = 0` ne doit rien prendre.
	# (⚠️ la variable ne peut pas s'appeler « trait » : c'est un mot réservé de GDScript 4.7)
	var trait_de_feu := _creer_cap("Trait de feu", GameConstants.AbilityCost.SLOT)
	trait_de_feu.niveau_slot = 0

	_egal(perso.get_cout_texte(trait_de_feu), "à volonté", "Un niveau 0 s'annonce « à volonté »")
	_egal(perso.get_reserve_texte(trait_de_feu), "à volonté", "…et sa réserve aussi")
	_egal(perso.niveau_d_emplacement_pour(trait_de_feu), 0, "Rien à dépenser")
	_egal(perso.get_niveaux_de_slot_possibles(trait_de_feu).size(), 0, "Aucun emplacement à choisir")
	_egal(perso.get_slots_libres(0), 0, "Le niveau 0 n'a pas d'emplacement")

	for _i in 5:
		_verifier(perso.payer_cout(trait_de_feu), "On le lance à volonté, sans jamais manquer")
	_egal(perso.get_slots_libres(1), 2, "Les emplacements de niveau 1 sont intacts")
	_egal(perso.get_slots_libres(2), 1, "Ceux de niveau 2 aussi")

	# Écrit comme l'import le fait (ATWILL + niveau 0), il se comporte évidemment pareil.
	var eclair := _creer_cap("Éclair", GameConstants.AbilityCost.ATWILL)
	eclair.niveau_slot = 0
	_verifier(perso.payer_cout(eclair), "Un ATWILL de niveau 0")
	_egal(perso.get_slots_libres(1), 2, "…ne consomme rien non plus")
	_fin("Un sort de niveau 0 ne consomme aucun emplacement")


func test_memorisation() -> void:
	_debut("Mémorisation (magicien contre sorcier)")
	var magicien := _creer_entite()
	magicien.memorisation_requise = true
	magicien.spell_slots_max = _slots([1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	magicien.spell_slots_actuels = _slots([1, 0, 0, 0, 0, 0, 0, 0, 0, 0])

	var projectile := _creer_cap("Projectile magique", GameConstants.AbilityCost.SLOT)
	var bouclier := _creer_cap("Bouclier", GameConstants.AbilityCost.SLOT)
	# ⚠️ LE NIVEAU D'EMPLACEMENT S'ÉCRIT (6 janv. 2027) : le défaut est -1, « ceci n'est pas un sort » (voir
	# FicheCapacite.niveau_slot). Sans lui, ces deux sorts ne coûteraient RIEN et seraient lançables sans
	# préparation — l'essai ne mesurerait plus la mémorisation.
	projectile.niveau_slot = 1
	bouclier.niveau_slot = 1
	var grimoire: Array[FicheCapacite] = [projectile, bouclier]
	magicien.grimoire_sorts = grimoire

	_verifier(not magicien.peut_lancer(projectile), "Sort non préparé : impossible à lancer")
	_verifier(magicien.memoriser(projectile), "La préparation doit réussir")
	# ⭐⭐⭐ MAIS ELLE N'AGIT QU'AU REPOS (demande de l'auteur, 10 déc. 2026 : « ils ne devraient l'être qu'à
	# mon prochain repos ») : préparer écrit la liste À VENIR, et c'est le repos qui l'applique — voir
	# Tests/test_preparation_des_sorts.gd::test_la_preparation_attend_le_repos.
	_verifier(not magicien.est_memorise(projectile), "…et le sort n'est pas préparé pour autant")
	_verifier(magicien.est_prevu(projectile), "…il est prévu, pour le prochain repos")
	_verifier(
		not magicien.peut_lancer(projectile),
		"Tant qu'il n'est pas préparé, il reste impossible à lancer"
	)
	_verifier(not magicien.memoriser(bouclier), "Un seul sort préparable : pas de deuxième préparation")

	magicien.se_reposer()
	_verifier(magicien.est_memorise(projectile), "Le repos applique la liste : le sort est préparé")
	_verifier(magicien.peut_lancer(projectile), "Préparé + un emplacement : lançable")

	magicien.payer_cout(projectile)
	_verifier(not magicien.peut_lancer(projectile), "L'emplacement est dépensé")
	_verifier(magicien.est_memorise(projectile), "Le sort reste préparé : c'est l'emplacement qui part")
	magicien.se_reposer()
	_verifier(magicien.peut_lancer(projectile), "Après le repos, il est de nouveau lançable")

	# Un sorcier : pas de préparation, tous les sorts connus sont lançables
	var sorcier := _creer_entite()
	sorcier.spell_slots_max = _slots([1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	sorcier.spell_slots_actuels = _slots([1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	sorcier.grimoire_sorts = grimoire.duplicate()
	_verifier(sorcier.peut_lancer(bouclier), "Sans mémorisation, un sort connu est lançable directement")

	_fin("Mémorisation (magicien contre sorcier)")


## ==============================================================================
## 3. LES USAGES LIMITÉS : PAR RENCONTRE ET PAR JOUR
## ==============================================================================

func test_usages_limites() -> void:
	_debut("Usages limités (rencontre / jour)")

	var perso := _creer_entite()

	var souffle := _creer_cap("Souffle", GameConstants.AbilityCost.ENCOUNTER)
	souffle.usages_max = 1
	_egal(perso.get_cout_texte(souffle), "1/rencontre", "Coût affiché")
	_verifier(perso.peut_lancer(souffle), "Disponible au début du combat")
	perso.payer_cout(souffle)
	_verifier(not perso.peut_lancer(souffle), "Consommé pour ce combat")
	perso.reinitialiser_usages_rencontre()
	_verifier(perso.peut_lancer(souffle), "De nouveau disponible au combat suivant")

	var priere := _creer_cap("Prière", GameConstants.AbilityCost.DAILY)
	priere.usages_max = 2
	perso.payer_cout(priere)
	perso.payer_cout(priere)
	_verifier(not perso.peut_lancer(priere), "Deux usages par jour au maximum")
	_egal(perso.get_reserve_texte(priere), "2/2 aujourd'hui", "Usages affichés")
	perso.se_reposer()
	_verifier(perso.peut_lancer(priere), "Le repos rend les usages quotidiens")

	# Deux capacités différentes ne partagent pas le même compteur
	var seconde_priere := _creer_cap("Litanie", GameConstants.AbilityCost.DAILY)
	seconde_priere.usages_max = 1
	_verifier(perso.peut_lancer(seconde_priere), "Chaque capacité a son propre compteur")

	_fin("Usages limités (rencontre / jour)")


## ==============================================================================
## 4. GRATUIT ET À VOLONTÉ
## ==============================================================================

func test_gratuit_et_a_volonte() -> void:
	_debut("Gratuit et à volonté")

	var perso := _creer_entite()
	var gratuit := _creer_cap("Coup de poing", GameConstants.AbilityCost.NONE)
	var volonte := _creer_cap("Détection du mal", GameConstants.AbilityCost.ATWILL)

	_egal(perso.get_cout_texte(gratuit), "gratuit", "Coût affiché pour un sort gratuit")
	_egal(perso.get_cout_texte(volonte), "à volonté", "Coût affiché pour un sort à volonté")

	for i in range(5):
		_verifier(perso.payer_cout(volonte), "Une capacité à volonté est lançable sans limite")
		_verifier(perso.payer_cout(gratuit), "Une capacité gratuite aussi")

	_fin("Gratuit et à volonté")


## ==============================================================================
## 5. LE REPOS
## ==============================================================================

func test_repos() -> void:
	_debut("Repos (camp et auberge)")

	# ⭐⭐⭐ LE MODE DE REPOS EST UN RÉGLAGE DE LA PARTIE (ConfigurationPartie.repos_type, comme le mode
	# de montée) : les PV et les MP reviennent au JET (+ le modificateur de Constitution) ou au
	# POURCENTAGE de ce qui manque. On le pose ici, et on le REND en partant.
	var mode_avant := ConfigurationPartie.get_active().repos_type
	ConfigurationPartie.get_active().repos_type = GameConstants.RestTypeValues.PERCENT

	var perso := _creer_entite()
	perso.pv_max = 20
	perso.pv_actuels = 10
	perso.mp_max = 8
	perso.mp_actuels = 2
	perso.sp_max = 4
	perso.sp_actuels = 1
	perso.spell_slots_max = _slots([1, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	perso.spell_slots_actuels = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

	# Un effet de longue durée tenait toute la sortie
	var benediction := EffetCapacite.new()
	benediction.type = GameConstants.Effect.BOOST
	benediction.cible_stat = GameConstants.EffectTarget.AC
	benediction.formule = "2"
	benediction.duree_type = GameConstants.EffectDuration.HOURS
	perso.appliquer_effet_hors_combat(benediction, "Bénédiction")
	_egal(perso.etats_actifs.size(), 1, "Un effet de longue durée est actif")

	var logs := perso.se_reposer()
	# ⚠️ LE CAMP REND CE QUE `constants.gd` LUI DONNE (REPOS_CAMP_*), ni plus ni moins — et la MÊME
	# paire de constantes sert les PV et les MP. Le test les lit là-bas au lieu de recopier un chiffre.
	_egal(
		perso.mp_actuels, 2 + roundi(6.0 * GameConstants.REPOS_CAMP_PV_PERCENT),
		"Les MP reviennent de la part que le camp annonce"
	)
	# ⚠️ LA VIGUEUR N'EST PAS RENDUE EN ENTIER AU CAMP : elle suit son RATIO (voir QualiteRepos.camp, qui
	# lit GameConstants.REPOS_RATIO_CAMP), exactement comme les PV et les MP suivent le leur plus haut.
	# Seul le repos COMPLET la remplit — c'est la face de l'auberge, plus bas. On lit la constante du camp,
	# jamais un chiffre : l'auteur la règle entre deux essais.
	_egal(
		perso.sp_actuels, 1 + roundi(3.0 * GameConstants.REPOS_RATIO_CAMP),
		"La Vigueur remonte du ratio du camp"
	)
	_egal(
		perso.pv_actuels, 10 + roundi(10.0 * GameConstants.REPOS_CAMP_PV_PERCENT),
		"Les PV aussi : le camp suit ses constantes, dans le mode de la partie"
	)
	# ⭐⭐⭐ LA RÈGLE, DITE PAR L'AUTEUR : le repos ne soigne NI LES ÉTATS NI LA MORT. Ce qui dissipe un
	# effet de la sortie, lève une maladie ou relève un tombé, c'est le TEMPLE (voir test_temple).
	_egal(perso.etats_actifs.size(), 1, "Un repos ne dissipe AUCUN état : c'est le temple qui guérit")
	_egal(
		perso.get_slots_libres(1), 1,
		"Les emplacements de niveau 1 reviennent (camp : jusqu'au niveau %d)" % GameConstants.REPOS_CAMP_SLOTS_MAX
	)
	_verifier(logs.size() > 0, "Le journal reçoit au moins une phrase")

	perso.se_reposer(true)
	_egal(perso.pv_actuels, 20, "À l'auberge (soigner = true), les PV reviennent en entier")
	# ⭐ ET LA VIGUEUR AUSSI : le repos complet rend TOUT ce qui manque (`rend_tout`, voir QualiteRepos.complete)
	# — l'autre moitié de la règle du camp, qui n'en rend qu'un ratio. On lit le maximum de la fiche.
	_egal(
		perso.sp_actuels, perso.get_sp_max_totale(),
		"Le repos complet, lui, remplit la Vigueur"
	)
	_egal(perso.etats_actifs.size(), 1, "…et l'effet de longue durée est TOUJOURS là")

	ConfigurationPartie.get_active().repos_type = mode_avant
	_fin("Repos (camp et auberge)")


## ==============================================================================
## 6. CE QUE L'ENTITÉ PEUT PROPOSER (utilisé par l'IA et l'interface de combat)
## ==============================================================================

func test_listes_de_capacites() -> void:
	_debut("Listes de capacités (connues / utilisables)")

	var perso := _creer_entite()
	perso.mp_max = 10
	perso.mp_actuels = 10
	perso.spell_slots_max = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	perso.spell_slots_actuels = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

	var sort := _creer_cap("Boule de feu", GameConstants.AbilityCost.MP)
	sort.cout_mana = 4
	var sort_slot := _creer_cap("Soins légers", GameConstants.AbilityCost.SLOT)
	# ⚠️ UN SORT DIT SON NIVEAU D'EMPLACEMENT (6 janv. 2027) : le défaut du champ est -1, qui veut dire « ceci
	# n'est pas un sort » (voir FicheCapacite.niveau_slot) — une capacité fabriquée par un essai qui prétend
	# coûter un emplacement doit donc l'écrire, sinon elle est GRATUITE et l'essai ne mesure plus rien.
	sort_slot.niveau_slot = 1
	var talent := _creer_cap("Charge", GameConstants.AbilityCost.SP)
	talent.cout_stamina = 3

	var grimoire: Array[FicheCapacite] = [sort, sort_slot]
	perso.grimoire_sorts = grimoire
	var talents: Array[FicheCapacite] = [talent]
	perso.talents_classe = talents

	_egal(perso.get_capacites_connues().size(), 3, "Grimoire + talents de classe sont connus")
	_egal(perso.get_capacites_utilisables().size(), 1, "Seul le sort à mana est lançable (ni SP ni emplacement)")

	# Une capacité octroyée par un objet porté s'ajoute aux capacités connues
	var baguette := FicheItem.new()
	baguette.nom = "Baguette d'éclairs"
	baguette.emplacement = GameConstants.SlotType.MAIN_G
	var octroyees: Array[FicheCapacite] = [_creer_cap("Éclair", GameConstants.AbilityCost.ATWILL)]
	baguette.capacites_octroyees = octroyees
	perso.inventaire.append(baguette)
	perso.equiper_item(baguette)

	_egal(perso.get_capacites_connues().size(), 4, "La capacité de l'objet porté s'ajoute")
	_egal(perso.get_capacites_utilisables().size(), 2, "Une capacité à volonté est toujours lançable")

	# Réserve épuisée : le sort à mana sort de la liste utilisable, pas de la liste connue
	perso.mp_actuels = 0
	_egal(perso.get_capacites_connues().size(), 4, "Les capacités restent connues")
	_egal(perso.get_capacites_utilisables().size(), 1, "Le sort à mana n'est plus proposé")

	_fin("Listes de capacités (connues / utilisables)")


## ==============================================================================
## 8. LE MÊME POUVOIR, UNE AUTRE MÉCANIQUE SELON QUI LE LANCE
## ==============================================================================

## L'auteur : « on a "boule de feu" qui demande un slot de niveau 3 dans D&D → il est défini en slot
## et un magicien l'utilisera ainsi sauf que pour un monstre (par exemple le pit fiend) il possède le
## sort et est capable de le lancer à volonté. D'autres monstres l'auront mais en "daily" avec 3
## utilisations/jour. […] sinon il faudrait créer une ressource de boule de feu pour chaque usage. »
##
## Deux surcharges par PORTEUR donc, et une seule ressource de sort :
##   • `FicheEntite.cout_capacites`       → la MÉCANIQUE (emplacement, à volonté, par jour…) ;
##   • `FicheEntite.usages_max_capacites` → le NOMBRE d'usages d'une capacité limitée.
func test_la_meme_capacite_sert_autrement_selon_le_porteur() -> void:
	var nom := "La même capacité se paie autrement selon qui la lance"
	_debut(nom)

	# LA ressource partagée : la boule de feu du catalogue, écrite pour un lanceur à emplacement.
	var boule_de_feu := _creer_cap("Boule de feu", GameConstants.AbilityCost.SLOT)
	boule_de_feu.niveau_slot = 3

	# 1. LE MAGICIEN : rien à surcharger, c'est la capacité qui décide — un emplacement de niveau 3.
	var magicien := _creer_entite()
	magicien.spell_slots_max = _slots([2, 2, 1])
	magicien.spell_slots_actuels = _slots([2, 2, 1])
	_egal(magicien.get_cout_effectif(boule_de_feu), GameConstants.AbilityCost.SLOT,
		"Sans surcharge, c'est la capacité qui décide")
	_egal(magicien.get_cout_texte(boule_de_feu), "slot n3", "Le prix affiché est celui du sort")
	_verifier(magicien.payer_cout(boule_de_feu), "Le magicien dépense son emplacement de niveau 3")
	_egal(magicien.get_slots_libres(3), 0, "…et il est bien parti")

	# 2. LE PIT FIEND : le MÊME pouvoir, à volonté, sans aucune réserve de magie.
	var pit_fiend := _creer_entite()
	pit_fiend.nom = "Pit fiend"
	pit_fiend.cout_capacites[boule_de_feu.get_identifiant()] = GameConstants.AbilityCost.ATWILL
	_egal(pit_fiend.get_cout_effectif(boule_de_feu), GameConstants.AbilityCost.ATWILL,
		"La fiche impose « à volonté »")
	_egal(pit_fiend.get_cout_texte(boule_de_feu), "à volonté", "…et l'affichage suit la fiche")
	_verifier(pit_fiend.payer_cout(boule_de_feu), "Il la lance sans emplacement ni mana")
	_verifier(pit_fiend.payer_cout(boule_de_feu), "…et autant de fois qu'il veut")

	# 3. UN AUTRE MONSTRE : la même boule de feu, mais trois fois par jour.
	var trois_par_jour := _creer_entite()
	trois_par_jour.nom = "Trois par jour"
	trois_par_jour.cout_capacites[boule_de_feu.get_identifiant()] = GameConstants.AbilityCost.DAILY
	trois_par_jour.usages_max_capacites[boule_de_feu.get_identifiant()] = 3
	_egal(trois_par_jour.get_cout_effectif(boule_de_feu), GameConstants.AbilityCost.DAILY,
		"La fiche impose « par jour »")
	_egal(trois_par_jour.get_cout_texte(boule_de_feu), "3/3", "…avec le nombre de SA fiche")
	for i in range(3):
		_verifier(trois_par_jour.payer_cout(boule_de_feu), "Usage %d sur 3" % (i + 1))
	# ⚠️ Le compteur compte les usages DÉPENSÉS : « 3/3 aujourd'hui » veut dire « les trois sont
	# partis », comme « 1/2 ce combat » pour une capacité de rencontre.
	_egal(trois_par_jour.get_reserve_texte(boule_de_feu), "3/3 aujourd'hui", "Les trois sont partis")
	_verifier(not trois_par_jour.peut_lancer(boule_de_feu), "Le quatrième est refusé")

	# ⭐ Et surtout : LA RESSOURCE PARTAGÉE N'A PAS BOUGÉ. C'est tout l'intérêt de la surcharge —
	# sans elle, il faudrait une « boule de feu » par usage, et le catalogue se remplirait de
	# doublons d'un même sort.
	_egal(boule_de_feu.cost, GameConstants.AbilityCost.SLOT,
		"La ressource partagée garde sa mécanique d'origine")

	_fin("La même capacité se paye autrement selon qui la lance")


## ==============================================================================
## LA LISTE D'ACTIONS DU COMBAT, ET LE RÉGLAGE QUI LA RÈGLE
## ==============================================================================

## ⭐⭐ CE QUE LA LISTE MONTRE (demande de l'auteur, 10 déc. 2026 : « s'il est possible de masquer les
## capacités non utilisables (actuellement elles sont grisées) -> mettre un switch dans les constantes »).
##
## ⚠️ LE TEST NE RECOPIE PAS LE RÉGLAGE : il LIT `GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES` et en
## déduit ce qu'il doit compter. L'auteur peut donc basculer le switch entre deux essais sans casser une
## ligne de ce fichier — c'est le mécanisme qui est éprouvé, pas la position du switch.
func test_ce_que_la_liste_de_combat_montre() -> void:
	_debut("La liste d'actions du combat suit le réglage de debug")

	var perso := _creer_entite()
	perso.mp_max = 10
	perso.mp_actuels = 10

	var payable := _creer_cap("Trait de feu", GameConstants.AbilityCost.MP)
	payable.cout_mana = 4
	var impayable := _creer_cap("Boule de feu", GameConstants.AbilityCost.MP)
	impayable.cout_mana = 40
	# ⚠️ LES DEUX AUTRES NE DÉPENDENT PAS DU RÉGLAGE : un rituel et une capacité passive ne sont pas des
	# actions de combat, et le switch ne les fait pas revenir (voir FicheCapacite.est_utilisable_en_combat).
	var rituel := _creer_cap("Bénédiction", GameConstants.AbilityCost.ATWILL)
	rituel.rituel = true
	var passif := _creer_cap("Peau de pierre", GameConstants.AbilityCost.NONE)
	passif.type = GameConstants.TypeCapacite.PASSIF
	var grimoire: Array[FicheCapacite] = [payable, impayable, rituel, passif]
	perso.grimoire_sorts = grimoire

	var proposees := perso.get_capacites_a_proposer_en_combat()
	var attendu := 2 if GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES else 1
	_egal(proposees.size(), attendu,
		"Ce qu'on ne peut pas payer suit le réglage (affiché : %s)" % GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES)
	_verifier(proposees.has(payable), "Ce qu'on peut payer est toujours proposé")
	_verifier(not proposees.has(rituel), "Un rituel n'est jamais proposé")
	_verifier(not proposees.has(passif), "Une capacité passive non plus")

	# ⭐⭐ ET L'IA N'EST PAS CONCERNÉE : `get_capacites_utilisables()` est son verrou, et il ne rend JAMAIS
	# l'impayable, quel que soit le réglage d'affichage.
	_verifier(not perso.get_capacites_utilisables().has(impayable),
		"Le verrou de l'IA reste fermé sur ce qu'on ne peut pas payer")

	_fin("La liste d'actions du combat suit le réglage de debug")
