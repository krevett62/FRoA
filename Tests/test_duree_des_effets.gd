extends Node

## ⭐⭐⭐ LA DOCTRINE DES DURÉES — QUATRE TEMPS ET UNE EXCEPTION (règle de l'auteur, 21 déc. 2026).
##
## L'auteur, mot pour mot :
##   « Il faut qu'on utilise un paramètre de durée comme en d20 quelque part dans la capacité_d100, et pour les
##     durées il faut qu'on applique cette règle pour tous les effets :
##     -> INSTANT: effet instantané (dégâts, soins, dispel, etc…) aucune durée prise en compte
##     -> ROUNDS: durée en rounds de combat (hors combat, on convertit cette durée en MINUTES pour faire simple
##        -> on a les constantes MINUTES_PAR_PAS, MINUTES_FOUILLE, MINUTES_GESTE, HEURES_PAR_CRENEAU)
##     -> HOURS: durée en heures (on peut considérer 15.0 minutes de combat ; quand le combat se termine on
##        incrémente l'horloge — du coup on ne calcule pas la durée en combat, on considère l'effet comme
##        PERMANENT sur ce genre de sort, on ajoute 15' à l'horloge à la fin de chaque combat)
##     -> PERMANENT: l'effet reste jusqu'à dissipation (si dispellable) ou toujours (si non dispellable)
##     -> Une option "temporaire" en bool qui elle vient nettoyer à la fin du combat serait la seule exception. »
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE ICI : les durées se LISENT dans `GameConstants`
## (MINUTES_PAR_ROUND, MINUTES_COMBAT), et les fiches sont montées par l'essai. Rien n'est sauvé.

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


func _fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


func _un_effet(
	type: GameConstants.Effect, cible_stat: GameConstants.EffectTarget, formule: String
) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible_stat
	effet.formule = formule
	return effet


## L'entrée posée pour un nom donné — les essais en posent plusieurs, et l'ordre n'est pas la règle.
func _l_entree(fiche: FicheEntite, nom: String) -> Dictionary:
	for etat in fiche.etats_actifs:
		if str(etat.get("nom", "")) == nom:
			return etat
	return {}


## ==============================================================================
## 1. LES QUATRE TEMPS, EN UN SEUL ENDROIT
## ==============================================================================

## ⭐⭐⭐ LE CŒUR DE LA DOCTRINE : une seule fonction traduit une durée en horloges, et c'est elle que lisent le
## combat, le camp et la fin de rencontre. Ce que ce test éprouve, c'est qu'aucun des quatre temps ne dérive.
func test_les_quatre_temps_d_une_duree() -> void:
	_debut("Les quatre temps d'une durée, traduits en un seul endroit")

	var instant: int = GameConstants.EffectDuration.INSTANT
	var rounds: int = GameConstants.EffectDuration.ROUNDS
	var heures: int = GameConstants.EffectDuration.HOURS
	var permanent: int = GameConstants.EffectDuration.PERMANENT

	# INSTANT : aucune durée prise en compte — il n'y a rien à tenir.
	_egal(
		FicheEntite.horloges_d_une_duree(instant, 0),
		{ "tours": 0, "heures": 0.0 },
		"INSTANT ne tient rien du tout"
	)

	# ROUNDS : des tours de combat.
	_egal(
		int(FicheEntite.horloges_d_une_duree(rounds, 3).tours), 3,
		"En combat, une durée en rounds se compte en tours"
	)

	# ROUNDS hors combat : des minutes d'horloge, et le combat n'y touche plus.
	var hors_combat := FicheEntite.horloges_d_une_duree(rounds, 3, true)
	_egal(int(hors_combat.tours), FicheEntite.PERMANENT, "Hors combat, les tours ne se décomptent plus")
	_egal(
		float(hors_combat.heures) * 60.0, 3.0 * GameConstants.MINUTES_PAR_ROUND,
		"…et c'est l'horloge qui compte les minutes"
	)

	# HOURS : des heures d'horloge, que le combat ne consomme pas.
	var en_heures := FicheEntite.horloges_d_une_duree(heures, 8)
	_egal(int(en_heures.tours), FicheEntite.PERMANENT, "Une durée en heures ne se calcule pas en combat")
	_egal(float(en_heures.heures), 8.0, "…elle vit sur l'horloge de la partie")

	# PERMANENT : aucune échéance.
	_egal(
		int(FicheEntite.horloges_d_une_duree(permanent, 0).tours), FicheEntite.PERMANENT,
		"PERMANENT reste jusqu'à dissipation"
	)

	# ⚠️⚠️ LA TOLÉRANCE QUI PROTÈGE TOUT LE CATALOGUE : un effet qui écrit une valeur sans avoir posé son type
	# (les « dix tours » de 5e s'écrivent ainsi) compte bien ses tours. Le TYPE décide de l'UNITÉ, jamais de
	# l'EXISTENCE — sans quoi un effet sans type ne tiendrait plus rien.
	_egal(
		int(FicheEntite.horloges_d_une_duree(instant, 10).tours), 10,
		"Une valeur écrite sans type se compte en rounds"
	)

	_fin("Les quatre temps d'une durée, traduits en un seul endroit")


## ==============================================================================
## 2. ROUNDS HORS COMBAT : DES MINUTES SUR L'HORLOGE
## ==============================================================================

## Un renfort posé au camp (ou par une statue, un autel) doit s'éteindre pour de vrai : dix tours de combat ne
## veulent rien dire quand aucun tour ne tourne, et le compteur des tours serait GELÉ pour toujours.
func test_un_renfort_hors_combat_se_compte_en_minutes() -> void:
	_debut("Un renfort posé hors combat se compte en minutes")

	var fiche := _fiche("Le porteur", 40)
	var tours_voulus := 4
	var renfort := _un_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "2")
	renfort.duree_type = GameConstants.EffectDuration.ROUNDS
	renfort.duree_tours = tours_voulus
	fiche.appliquer_effet_hors_combat(renfort, "Bénédiction d'essai")

	_egal(fiche.etats_actifs.size(), 1, "Le renfort est bien posé")
	var entree := _l_entree(fiche, "Bénédiction d'essai")
	_egal(
		int(entree.get("tours_restants", 0)), FicheEntite.PERMANENT,
		"Hors combat, le compteur des tours ne court plus"
	)
	_egal(
		float(entree.get("heures_restantes", 0.0)) * 60.0,
		float(tours_voulus) * GameConstants.MINUTES_PAR_ROUND,
		"…c'est l'horloge qui compte les minutes"
	)

	# ⭐ ET IL S'ÉTEINT À L'ÉCHÉANCE : sinon « hors combat » voudrait dire « pour toujours ».
	fiche.avancer_le_temps(float(tours_voulus) * GameConstants.MINUTES_PAR_ROUND / 60.0)
	_egal(fiche.etats_actifs.size(), 0, "Passé sa durée, l'horloge l'éteint")

	_fin("Un renfort posé hors combat se compte en minutes")


## ==============================================================================
## 3. HOURS : LE COMBAT NE LA CONSOMME PAS, LA RENCONTRE LA PAIE
## ==============================================================================

## « on ne calcule pas la durée en combat, on considère l'effet comme PERMANENT sur ce genre de sort ». Une
## protection de huit heures traverse donc une rencontre entière, et c'est la FIN de la rencontre qui coûte son
## temps (MINUTES_COMBAT).
func test_une_duree_en_heures_ne_se_calcule_pas_en_combat() -> void:
	_debut("Une durée en heures ne se consomme pas au combat")

	var fiche := _fiche("Le protégé", 40)
	var heures_voulues := 4
	var protection := _un_effet(
		GameConstants.Effect.BOOST, GameConstants.EffectTarget.ALL_RESISTANCES, "10"
	)
	protection.duree_type = GameConstants.EffectDuration.HOURS
	protection.duree_tours = heures_voulues
	fiche.poser_un_effet_durable("Protection d'essai", protection, 10)

	var entree := _l_entree(fiche, "Protection d'essai")
	_egal(int(entree.get("tours_restants", 0)), FicheEntite.PERMANENT, "Le combat ne la décompte pas")
	_egal(float(entree.get("heures_restantes", 0.0)), float(heures_voulues), "Elle vaut ses heures")

	for i in 10:
		fiche.traiter_debut_tour()
	_egal(fiche.etats_actifs.size(), 1, "Dix tours de combat ne l'ont pas usée")
	_egal(
		float(_l_entree(fiche, "Protection d'essai").get("heures_restantes", 0.0)), float(heures_voulues),
		"…et ses heures sont intactes"
	)

	# ⭐⭐ LA RENCONTRE COÛTE SON TEMPS : c'est ce que l'auteur demande (« on ajoute 15' à l'horloge à la fin de
	# chaque combat »), et c'est ce qui fait qu'une protection de huit heures finit par s'user.
	# ⚠️ L'HORLOGE AVANCE POUR LA GUILDE (voir GameState.avancer_le_temps, qui appelle chaque personnage) : la
	# fiche de l'essai est donc mise dans la guilde le temps de la mesure, et remise en place ensuite.
	var guilde_avant := GameState.guilde_personnages
	GameState.guilde_personnages = [fiche] as Array[FicheEntite]
	var minutes_avant := GameState.get_minutes_de_jeu()
	var equipe: Array[FicheEntite] = [fiche]
	FinDeCombat.clore_la_rencontre(equipe)
	_egal(
		GameState.get_minutes_de_jeu() - minutes_avant, GameConstants.MINUTES_COMBAT,
		"La fin de la rencontre ajoute son temps à l'horloge"
	)
	_egal(
		_l_entree(fiche, "Protection d'essai").get("heures_restantes", 0.0),
		float(heures_voulues) - GameConstants.MINUTES_COMBAT / 60.0,
		"…et la protection en paie une part"
	)
	GameState.guilde_personnages = guilde_avant

	_fin("Une durée en heures ne se consomme pas au combat")


## ==============================================================================
## 4. L'OPTION TEMPORAIRE — LA SEULE EXCEPTION
## ==============================================================================

## « si on veut juste un effet qui se termine à la fin du combat, on met PERMANENT avec la case temporaire ».
## Et ce qui refuse une délivrance — un don, une passive — n'est pas non plus emporté par la fin d'une
## rencontre : `dispellable` garde le dernier mot.
func test_l_option_temporaire_est_la_seule_exception() -> void:
	_debut("L'option temporaire est la seule exception")

	var fiche := _fiche("Le porteur", 40)
	var pour_le_combat := _un_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "3")
	pour_le_combat.duree_type = GameConstants.EffectDuration.PERMANENT
	pour_le_combat.temporaire = true
	fiche.poser_un_effet_durable("Murmure d'essai", pour_le_combat, 3)

	var pour_toujours := _un_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "1")
	pour_toujours.duree_type = GameConstants.EffectDuration.PERMANENT
	fiche.poser_un_effet_durable("Don d'essai", pour_toujours, 1)
	_egal(fiche.etats_actifs.size(), 2, "Les deux tiennent leur promesse de durée")

	var leves := fiche.retirer_etats_temporaires()
	_egal(fiche.etats_actifs.size(), 1, "Le temporaire s'en va, l'autre reste")
	_egal(leves, PackedStringArray(["Murmure d'essai"]), "…et il dit son nom")

	# ⚠️ UN DON QUI REFUSE UNE DÉLIVRANCE N'EST PAS NON PLUS EMPORTÉ PAR LA FIN D'UNE RENCONTRE.
	var don := _un_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "1")
	don.duree_type = GameConstants.EffectDuration.PERMANENT
	don.temporaire = true
	don.dispellable = false
	fiche.poser_un_effet_durable("Don inaltérable", don, 1)
	fiche.retirer_etats_temporaires()
	_verifier(fiche.etats_actifs.size() == 2, "Un don non dissipable survit à la fin du combat")

	_fin("L'option temporaire est la seule exception")


## ==============================================================================
## 5. LA FIN D'UNE RENCONTRE RANGE LES ROUNDS RESTANTS
## ==============================================================================

## Le défaut mesuré le 21 déc. 2026 : un renfort de dix tours dont la rencontre n'en avait usé que trois
## gardait SEPT TOURS intacts — le compteur ne tourne qu'en combat — et revenait tel quel dans la rencontre
## suivante. Hors combat, ces sept tours sont sept minutes.
func test_la_fin_d_une_rencontre_range_les_rounds_restants() -> void:
	_debut("La fin d'une rencontre range les rounds restants à l'horloge")

	var fiche := _fiche("Le béni", 40)
	var duree := 10
	var usés := 3
	var benediction := _un_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "2")
	benediction.duree_type = GameConstants.EffectDuration.ROUNDS
	benediction.duree_tours = duree
	fiche.poser_un_effet_durable("Bénédiction", benediction, 2)

	for i in usés:
		fiche.traiter_debut_tour()
	_egal(
		int(_l_entree(fiche, "Bénédiction").get("tours_restants", 0)), duree - usés,
		"Ce qui reste se compte encore en tours, tant qu'on se bat"
	)

	# ⚠️ Dans une vraie fin de combat, la fiche est dans la GUILDE : c'est ce qui fait passer l'horloge
	# sur elle. Sans cela, l'essai ne voyait pas que les minutes du combat mangeaient les tours restants.
	var guilde_avant := GameState.guilde_personnages
	GameState.guilde_personnages = [fiche] as Array[FicheEntite]
	FinDeCombat.clore_la_rencontre([fiche] as Array[FicheEntite])
	GameState.guilde_personnages = guilde_avant
	var entree := _l_entree(fiche, "Bénédiction")
	_verifier(not entree.is_empty(), "⭐⭐ Les tours restants survivent au temps de la rencontre")
	_egal(int(entree.get("tours_restants", 0)), FicheEntite.PERMANENT, "Hors combat, elle passe à l'horloge")
	_egal(
		float(entree.get("heures_restantes", 0.0)) * 60.0,
		float(duree - usés) * GameConstants.MINUTES_PAR_ROUND,
		"…pour ses minutes restantes, et pas une de plus"
	)

	_fin("La fin d'une rencontre range les rounds restants à l'horloge")


## ==============================================================================
## 6. LA DURÉE D'UNE CAPACITÉ D100
## ==============================================================================

## La capacité d100 porte désormais trois champs — le type, la valeur, l'option temporaire — et AUCUN champ de
## croissance : un pouvoir qui doit grandir fabrique un effet à la main, que le d100 lit en plus de ses colonnes.
## ⚠️ Son défaut reproduit le classeur : un renfort tient la rencontre, comme le codait `effet_du_classeur`
## avant que le champ existe. Sans cela, tous les pouvoirs déjà importés cesseraient de faire quoi que ce soit.
func test_la_duree_d_une_capacite_d100_gouverne_ses_effets() -> void:
	_debut("La capacité d100 dit sa durée, et le classeur garde son défaut")

	var params := ParametresD100.new()
	_egal(
		params.duree_type, GameConstants.EffectDuration.PERMANENT,
		"Sans réglage, un pouvoir du classeur tient la rencontre"
	)
	_egal(
		params.effet_du_classeur(12, GameConstants.TypeDegats.TRANCHANT).duree_type,
		GameConstants.EffectDuration.PERMANENT,
		"…et l'effet qu'il fabrique aussi"
	)

	params.type_effet = GameConstants.Effect.BOOST
	params.cible_effet = GameConstants.EffectTarget.AC
	params.duree_type = GameConstants.EffectDuration.ROUNDS
	params.duree_valeur = 6
	params.temporaire = true
	var fabrique := params.effet_du_classeur(7, GameConstants.TypeDegats.TRANCHANT)
	_egal(fabrique.duree_type, GameConstants.EffectDuration.ROUNDS, "Le type de durée vient du pouvoir")
	_egal(fabrique.duree_tours, 6, "…et sa valeur aussi")
	_egal(fabrique.temporaire, true, "…et son option temporaire")

	# ⭐ ET ELLE GOUVERNE AUSSI L'ÉTAT QU'IL POSE : un pouvoir du classeur n'a pas d'effet dans sa fiche, c'est
	# donc le pouvoir qui doit dire la durée de son état — sinon le champ ne sert à rien pour la paralysie,
	# le sommeil et le sceau, qui sont posés par les colonnes « Target ».
	var capacite := FicheCapacite.new()
	capacite.parametres_d100 = params
	var source := capacite.get_source_de_l_etat()
	_verifier(source != null, "Le pouvoir dit la durée de ce qu'il pose")
	_egal(source.duree_type, GameConstants.EffectDuration.ROUNDS, "…avec le même type")
	_egal(source.duree_tours, 6, "…et la même valeur")

	# ⚠️ ET SANS VALEUR, IL NE DIT RIEN : l'état garde la durée de son catalogue, comme avant.
	var muet := ParametresD100.new()
	var capacite_muette := FicheCapacite.new()
	capacite_muette.parametres_d100 = muet
	_egal(capacite_muette.get_source_de_l_etat(), null, "Sans valeur écrite, le pouvoir ne dit rien de son état")

	_fin("La capacité d100 dit sa durée, et le classeur garde son défaut")
