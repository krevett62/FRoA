extends Node

## L'USAGE D'UN PLACEABLE, SA SOLIDITÉ ET SA PALETTE.
##
## Ce qui est vérifié ici :
##  • ACTIVER un placeable applique ses effets comme ceux d'un pouvoir — soins, dégâts, état,
##    sauvegarde et niveau portés par CHAQUE `EffetCapacite` (`FichePlaceable.effets_utilisation`) ;
##  • EN d100, sa `capacite_d100` est résolue COMME UN POUVOIR (même mécanique que le piège) ;
##  • ENFONCER une porte est l'autre chemin d'une serrure, quand personne ne sait crocheter ;
##  • la PALETTE d'un étage l'emporte sur celle de son site — le spécifique prime, comme partout ;
##  • la RÉPÉTITION d'un usage : à volonté, une seule fois, ou pas avant X minutes.

var _systeme_du_projet: int = 0


func _init() -> void:
	print("--- Usage d'un placeable, solidité et palette ---")
	_systeme_du_projet = GameState.systeme_de_regles
	test_le_placeable_sans_usage_ne_fait_rien()
	test_un_autel_soigne_et_benit()
	test_une_statue_maudite_laisse_une_sauvegarde()
	test_la_capacite_d100_d_un_usage_porte_tout()
	test_en_d100_une_capacite_d_usage_pose_un_etat()
	test_en_d100_sans_capacite_ou_en_d20_les_effets_commandent()
	test_enfoncer_une_porte()
	test_une_porte_ecrite_a_l_ancienne_s_enfonce()
	test_la_palette_de_l_etage_prime()
	test_un_usage_borne_dans_le_temps()
	GameState.systeme_de_regles = _systeme_du_projet as GameConstants.SystemeRegles


func _verifier(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ ", message)
	else:
		push_error("  ✗ " + message)


func _egal(attendu: Variant, obtenu: Variant, message: String) -> void:
	if attendu == obtenu:
		print("  ✓ ", message)
	else:
		push_error("  ✗ %s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## ==============================================================================
## 1. ACTIVER UN PLACEABLE
## ==============================================================================

## Un placeable qui n'annonce ni effets ni capacité n'a RIEN à faire : c'est ce que lit l'écran pour ne
## pas proposer le geste — et l'activer ne doit rien raconter du tout.
func test_le_placeable_sans_usage_ne_fait_rien() -> void:
	var muette := FichePlaceable.new()
	muette.nom = "Statue muette"
	# ⚠️ Les six anciens champs de source ont disparu : chaque EffetCapacite porte SA sauvegarde, SES états
	# et SON niveau. La fiche ne garde que la cible, les effets, la capacité d100 et les deux bornes.
	for champ_retire in [
		"statut_utilisation", "autorise_sauvegarde_utilisation", "dd_sauvegarde_utilisation",
		"save_type_d20_utilisation", "save_ability_d100_utilisation", "niveau_effet_utilisation",
	]:
		_verifier(muette.get(champ_retire) == null, "La fiche de placeable n'a plus de champ « %s »" % champ_retire)
	_verifier(muette.capacite_d100 == null, "Un placeable neuf ne porte aucune capacité d100")
	_verifier(not muette.a_un_usage(), "Un placeable sans effet ni capacité n'a pas d'usage")
	_egal(Usage.utiliser(muette, _deux_aventuriers(), GameState.get_regles()).size(), 0,
		"…et l'activer ne raconte rien")
	_egal(Usage.utiliser(null, _deux_aventuriers(), null).size(), 0, "Rien ni personne ne casse non plus")
	_egal(Usage.utiliser(muette, [] as Array[FicheEntite], GameState.get_regles()).size(), 0,
		"Sans troupe, il n'y a personne à bénir")
	_egal(Usage.nom_de_la_source(muette), "Statue muette", "Le journal sait nommer la source")


## ⭐ Le cas qui a tout déclenché : un AUTEL. Ses effets sont ceux d'un pouvoir, et l'État, la sauvegarde
## et le NIVEAU vivent sur l'effet qui les porte — pas sur la fiche du placeable.
func test_un_autel_soigne_et_benit() -> void:
	var systeme_avant := GameState.systeme_de_regles
	_passer_en_d20()
	var soin := EffetCapacite.new()
	soin.type = GameConstants.Effect.HEAL
	soin.formule = "1d6"
	# ⚠️ L'identifiant du CATALOGUE des états, pas celui du service de temple : « blessing » (BEN).
	# `benediction` est le service qu'on achète à un temple, c'est un autre vocabulaire.
	var benir := EffetCapacite.new()
	benir.type = GameConstants.Effect.STATUT
	benir.cible_stat = GameConstants.EffectTarget.HP
	benir.statuts_infliges = PackedStringArray(["blessing"])
	benir.niveau_effet = 2
	# Un seuil impossible à atteindre empêche toute sauvegarde de refuser l'état, en d20 comme en d100.
	benir.dd_fixe = 1000

	var autel := FichePlaceable.new()
	autel.nom = "Autel d'albâtre"
	autel.code = "AUTEL"
	autel.effets_utilisation.append(soin)
	autel.effets_utilisation.append(benir)
	_verifier(autel.a_un_usage(), "Un autel qui soigne et bénit a un usage")
	_egal(autel.cible_utilisation, GameConstants.Target.ALL, "…et prend toute la troupe par défaut")

	var equipe := _deux_aventuriers()
	for membre in equipe:
		membre.pv_actuels = 20
	var recit := Usage.utiliser(autel, equipe, GameState.get_regles())

	_verifier(equipe[0].pv_actuels > 20, "L'autel rend des PV (%d → %d)" % [20, equipe[0].pv_actuels])
	_verifier(equipe[1].pv_actuels > 20, "…et à tout le monde, pas au premier venu")
	for membre in equipe:
		_verifier(membre.a_le_statut("blessing"), "%s est béni" % membre.nom)
		_verifier(not membre.etats_actifs.is_empty()
			and int(membre.etats_actifs[0].get("niveau", -1)) == benir.niveau_effet,
			"…au niveau que porte l'EFFET (%d)" % benir.niveau_effet)
	_verifier(recit.size() >= 4, "…et le journal le raconte (%d phrases)" % recit.size())
	for phrase in recit:
		_verifier(not phrase.contains("inconnu"), "Le catalogue connaît l'état béni : « %s »" % phrase)
	GameState.systeme_de_regles = systeme_avant


## ⚠️ L'AUTRE FACE : ce qui NUIT. La sauvegarde appartient à l'EFFET, et `si_reussite` décide de
## tout — ici, un seuil de 1 veut dire « impossible à rater » en d20 (le dé fait au moins 1), donc aucun dégât.
func test_une_statue_maudite_laisse_une_sauvegarde() -> void:
	var systeme_avant := GameState.systeme_de_regles
	_passer_en_d20()
	var malediction := EffetCapacite.new()
	malediction.type = GameConstants.Effect.DAMAGE
	malediction.formule = "10"
	malediction.type_degats = GameConstants.TypeDegats.NECROTIQUE
	# ⚠️ Sans `sauvegarde` déclarée sur l'effet, AUCUN jet n'est joué : c'est la règle du d20.
	malediction.sauvegarde = GameConstants.TypeSauvegarde.VOLONTE
	malediction.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	malediction.dd_fixe = 1

	var statue := FichePlaceable.new()
	statue.nom = "Statue de cendre"
	statue.effets_utilisation.append(malediction)

	var equipe := _deux_aventuriers()
	Usage.utiliser(statue, equipe, GameState.get_regles())
	_egal(equipe[0].pv_actuels, 30, "Sauvegarde réussie (seuil 1) : la malédiction est annulée")
	_egal(equipe[1].pv_actuels, 30, "…pour tout le monde")

	# Un effet qui ne déclare AUCUNE sauvegarde ne joue aucun jet : les 10 points passent.
	malediction.sauvegarde = GameConstants.TypeSauvegarde.AUCUNE
	var sans_defense := _deux_aventuriers()
	Usage.utiliser(statue, sans_defense, GameState.get_regles())
	_egal(sans_defense[0].pv_actuels, 20, "Sans sauvegarde sur l'effet, les 10 dégâts passent")
	_egal(sans_defense[1].pv_actuels, 20, "…pour tout le monde")
	GameState.systeme_de_regles = systeme_avant


## ==============================================================================
## 1 bis. LA CAPACITÉ d100 DE L'USAGE (même mécanique que le piège)
## ==============================================================================

## Un pouvoir du CLASSEUR monté pour l'essai : toute sa valeur vient de SES COLONNES (la source de l'usage
## est neutre, rien ne s'ajoute d'une créature). `touche` faux = facteur de touche nul, donc RATE à coup sûr ;
## `autorise_critique` faux et `variance` nulle = la valeur est EXACTEMENT `degats_fixes`.
func _une_capacite_d100(degats_fixes: int, touche: bool = true, porte_une_valeur: bool = true) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Lame de l'autel"
	cap.cible = GameConstants.Target.ENEMY
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.systeme = GameConstants.SystemeRegles.D100
	var params := ParametresD100.new()
	params.stat_attaque = "aucun"
	params.modificateur_touche = "0"
	params.stat_defense = "defense"
	params.seuil_touche = "0"
	params.seuil_critique = "999"
	params.facteur_touche = 1.0 if touche else 0.0
	params.touche_toujours = touche
	params.autorise_critique = false
	params.stat_degats = "aucun"
	params.modificateur_degats = str(degats_fixes)
	params.stat_defense_degats = "aucun"
	params.facteur_degats = 1.0
	params.variance_degats = 0.0
	params.element = GameConstants.TypeDegats.TRANCHANT
	params.element_touche = GameConstants.TypeDegats.AUCUN
	params.type_effet = GameConstants.Effect.DAMAGE
	params.cible_effet = GameConstants.EffectTarget.HP
	params.porte_une_valeur = porte_une_valeur
	cap.parametres_d100 = params
	return cap


func _passer_en_d100() -> ReglesCombat:
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	return GameState.get_regles()


func _passer_en_d20() -> ReglesCombat:
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	return GameState.get_regles()


func test_la_capacite_d100_d_un_usage_porte_tout() -> void:
	var neuve := FichePlaceable.new()
	neuve.nom = "Autel du classeur"
	_verifier(neuve.capacite_d100 == null, "Un placeable neuf ne porte aucune capacité d100")
	_verifier(not neuve.a_un_usage(), "…et il n'a pas d'usage sans effet ni capacité")
	var cap := _une_capacite_d100(7)
	neuve.capacite_d100 = cap
	_verifier(neuve.a_un_usage(), "Une capacité d100 suffit à donner un usage au placeable")
	_egal(CaseDonjon.get_capacite_d100_utilisation(neuve), cap,
		"CaseDonjon lit la capacité d100 de l'usage")

	var systeme_avant := GameState.systeme_de_regles
	var regles := _passer_en_d100()
	_verifier(regles is ReglesD100, "La partie est bien réglée en d100")
	if not (regles is ReglesD100):
		GameState.systeme_de_regles = systeme_avant
		return
	# Un effet d20 énorme : s'il partait en plus, il se verrait tout de suite.
	var effet_d20 := EffetCapacite.new()
	effet_d20.type = GameConstants.Effect.DAMAGE
	effet_d20.formule = "700"
	neuve.effets_utilisation.append(effet_d20)
	var equipe := _deux_aventuriers(200)
	var avant := equipe[0].pv_actuels
	var recit := Usage.utiliser(neuve, equipe, regles)
	for membre in equipe:
		_egal(avant - membre.pv_actuels, 7,
			"%s encaisse la VALEUR de la capacité d100 (7), pas l'effet d20" % membre.nom)
	_verifier(not recit.is_empty(), "Le récit raconte ce que la capacité fait")

	# Un pouvoir qui RATE ne fait rien, et le journal le dit en nommant la source.
	var rate := FichePlaceable.new()
	rate.nom = "Statue qui rate"
	rate.capacite_d100 = _une_capacite_d100(7, false)
	var equipage := _deux_aventuriers(200)
	var recit_rate := Usage.utiliser(rate, equipage, regles)
	for membre in equipage:
		_egal(membre.pv_actuels, 200,
			"%s reste intact : la capacité d100 de l'usage a RATÉ" % membre.nom)
	_verifier(recit_rate.size() >= equipage.size(),
		"Le journal dit le raté pour chaque cible (%d phrases)" % recit_rate.size())
	_verifier("\n".join(PackedStringArray(recit_rate)).contains(rate.nom),
		"…en nommant la source de l'usage")
	GameState.systeme_de_regles = systeme_avant


func test_en_d100_une_capacite_d_usage_pose_un_etat() -> void:
	var systeme_avant := GameState.systeme_de_regles
	var regles := _passer_en_d100()
	if not (regles is ReglesD100):
		_verifier(false, "La partie est bien réglée en d100")
		GameState.systeme_de_regles = systeme_avant
		return
	var ids := Statuts.get_ids_des_fichiers()
	if ids.is_empty():
		_verifier(false, "Aucun état du catalogue pour éprouver une capacité d'usage qui en pose")
		GameState.systeme_de_regles = systeme_avant
		return
	var statut := str(ids[0])
	var cap := _une_capacite_d100(0, true, false)
	cap.nom = "Souffle de l'autel"
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "0"
	effet.statuts_infliges = PackedStringArray([statut])
	# Un seuil impossible à atteindre garantit que l'état se pose, quel que soit le dé.
	effet.dd_fixe = 1000
	cap.effets = [effet] as Array[EffetCapacite]

	var placeable := FichePlaceable.new()
	placeable.nom = "Souffle de l'autel"
	placeable.capacite_d100 = cap
	var equipe := _deux_aventuriers(200)
	Usage.utiliser(placeable, equipe, regles)
	for membre in equipe:
		_verifier(membre.a_le_statut(statut),
			"%s reçoit l'état que la capacité d100 de l'usage pose" % membre.nom)
	GameState.systeme_de_regles = systeme_avant


func test_en_d100_sans_capacite_ou_en_d20_les_effets_commandent() -> void:
	var systeme_avant := GameState.systeme_de_regles
	var regles_d100 := _passer_en_d100()
	if not (regles_d100 is ReglesD100):
		_verifier(false, "La partie est bien réglée en d100")
		GameState.systeme_de_regles = systeme_avant
		return
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = "5"
	var placeable := FichePlaceable.new()
	placeable.nom = "Dalle d'essai"
	placeable.effets_utilisation.append(effet)
	# En d100 SANS capacité, l'usage retombe sur ses effets.
	var equipe_d100 := _deux_aventuriers(200)
	Usage.utiliser(placeable, equipe_d100, regles_d100)
	for membre in equipe_d100:
		_egal(200 - membre.pv_actuels, 5,
			"En d100 sans capacité, %s encaisse l'effet de la fiche (5)" % membre.nom)

	# En d20, la capacité d100 est IGNORÉE : l'usage garde ses effets d20.
	var regles_d20 := _passer_en_d20()
	var effet_d20 := EffetCapacite.new()
	effet_d20.type = GameConstants.Effect.DAMAGE
	effet_d20.formule = "4"
	var mixte := FichePlaceable.new()
	mixte.nom = "Autel mixte"
	mixte.capacite_d100 = _une_capacite_d100(7)
	mixte.effets_utilisation.append(effet_d20)
	var equipe_d20 := _deux_aventuriers(200)
	Usage.utiliser(mixte, equipe_d20, regles_d20)
	for membre in equipe_d20:
		_egal(200 - membre.pv_actuels, 4,
			"En d20, %s encaisse l'EFFET de la fiche (4) : la capacité d100 est ignorée" % membre.nom)
	GameState.systeme_de_regles = systeme_avant


## ==============================================================================
## 2. ENFONCER UNE PORTE (le second chemin d'une serrure)
## ==============================================================================

func test_enfoncer_une_porte() -> void:
	var systeme_avant := GameState.systeme_de_regles
	_passer_en_d20()
	var porte := FichePlaceable.new()
	porte.nom = "Porte de chêne"
	porte.code = "PV"
	porte.bloque_le_passage = true
	porte.serrure_difficulte = 18

	_verifier(not porte.a_une_cle_requise(), "Aucune clé nommée : il faut crocheter, ou forcer")
	_verifier(Serrure.est_serrure(porte), "…et les règles la voient comme une serrure (difficulté 18)")
	_equi_faux(porte.est_forcable(), "Solidité 0 : on ne l'enfonce pas")
	_equi_faux(Serrure.est_forcable(porte), "…et les règles le disent aussi")
	_egal((Serrure.forcer(porte, _deux_aventuriers(), GameState.get_regles())["phrases"] as Array).size(), 0,
		"Enfoncer ce qui ne s'enfonce pas ne raconte rien")

	# Une solidité minuscule : un groupe costaud y arrive toujours (un d20 ne fait jamais moins de 1).
	porte.dd_solidite_d20 = 1
	_verifier(porte.est_forcable(), "Avec une solidité, elle s'enfonce")
	var verdict := Serrure.forcer(porte, _deux_aventuriers(), GameState.get_regles())
	_verifier(bool(verdict["reussi"]), "Athlétisme contre 1 : le costaud de la bande y arrive")
	_egal((verdict["phrases"] as Array).size(), 1, "…et il y a une phrase à lire")
	_verifier((verdict["qui"] as FicheEntite) != null, "…en nommant celui qui a poussé")

	# Trop solide : personne ne passe, et l'échec se raconte aussi.
	porte.dd_solidite_d20 = 100
	var entete := Serrure.forcer(porte, _deux_aventuriers(), GameState.get_regles())
	_equi_faux(bool(entete["reussi"]), "Contre 100, la porte tient")
	_egal((entete["phrases"] as Array).size(), 1, "…et on le dit")

	# Une clé nommée : c'est le « key_required » booléen, et en mieux — il dit LAQUELLE.
	var coffre := FichePlaceable.new()
	coffre.nom = "Coffre de pierre"
	coffre.cle_requise = "cle_rouillee"
	_verifier(coffre.a_une_cle_requise(), "Une clé nommée = il faut une clé")
	_egal(CaseDonjon.get_cle_requise(coffre), "cle_rouillee", "…et les règles savent laquelle")
	GameState.systeme_de_regles = systeme_avant


## ==============================================================================
## 3. LA PALETTE D'UN ÉTAGE (le spécifique prime)
## ==============================================================================

## ⭐⭐ UNE PORTE ÉCRITE À L'ANCIENNE S'ENFONCE AUSSI (28 déc. 2026, défaut signalé par l'auteur :
## « au niveau de la vue donjon le bouton "enfoncer" reste grisé ») : ses mots (un dictionnaire) ne
## connaissaient pas la solidité, donc rien n'était enfonçable et le bouton ne s'allumait jamais devant
## la porte verrouillée des Cryptes. La règle est lue ici sur des cas montés par l'essai — aucune valeur
## du catalogue : la solidité par défaut est la difficulté de la serrure écrite sur la MÊME case, et une
## solidité déclarée l'emporte.
func test_une_porte_ecrite_a_l_ancienne_s_enfonce() -> void:
	var systeme_avant := GameState.systeme_de_regles
	_passer_en_d20()
	var difficulte := 12
	var porte := {"type": "PORTE_VERROUILLEE", "difficulte": difficulte}
	_egal(CaseDonjon.get_solidite_d20(porte), difficulte,
		"Une porte verrouillée écrite à l'ancienne prend la difficulté de sa serrure en solidité")
	_verifier(Serrure.est_forcable(porte), "…et les règles la voient enfonçable")
	var verdict := Serrure.forcer(porte, _deux_aventuriers(), GameState.get_regles())
	_verifier((verdict["phrases"] as Array).size() > 0, "…et l'épaule a quelque chose à raconter")

	var declaree := {"type": "PORTE_VERROUILLEE", "difficulte": difficulte, "solidite": 21}
	_egal(CaseDonjon.get_solidite_d20(declaree), 21, "Une solidité déclarée l'emporte sur la difficulté")
	var refusee := {"type": "PORTE_VERROUILLEE", "difficulte": difficulte, "solidite": 0}
	_verifier(not Serrure.est_forcable(refusee),
		"Solidité écrite à 0 : cette porte-là ne cède pas à l'épaule")

	# ⭐ LA PORTE DE VRAI, TELLE QUELLE VIT DANS LES ÉTAGES DU PROJET : c'est elle que l'écran du donjon
	# interroge quand il allume ou grise le bouton « Enfoncer ».
	var lues := 0
	var repertoire := DirAccess.open("res://Resources/Levels")
	if repertoire != null:
		for nom in repertoire.get_files():
			if not nom.ends_with(".tres"):
				continue
			var etage := load("res://Resources/Levels".path_join(nom)) as DonjonEtage
			if etage == null:
				continue
			for coord in etage.evenements_cases:
				var cas = etage.evenements_cases[coord]
				if not (cas is Dictionary):
					continue
				if not Serrure.TYPES_SERRURES.has(str((cas as Dictionary).get("type", ""))):
					continue
				lues += 1
				_verifier(Serrure.est_forcable(cas),
					"%s : la serrure écrite à l'ancienne en (%d, %d) est enfonçable" % [
						nom, coord.x, coord.y
					])
	if lues == 0:
		print("  · aucune serrure écrite à l'ancienne dans les étages du projet — rien à mesurer")
	GameState.systeme_de_regles = systeme_avant


func test_la_palette_de_l_etage_prime() -> void:
	var autel := FichePlaceable.new()
	autel.nom = "Autel"
	autel.code = "AUTEL"
	var stele := FichePlaceable.new()
	stele.nom = "Stèle gravée"
	stele.code = "STELE"

	var site := FicheSite.new()
	site.nom = "Cryptes de Cendregarde"
	site.placeables.append(autel)
	var etage := DonjonEtage.new()
	site.levels.append(etage)

	_egal(site.get_palette_placeables(etage).size(), 1, "Sans palette propre, l'étage prend celle du site")
	_egal(site.get_placeable_par_code("AUTEL", etage), autel, "…et on y trouve l'autel par son code")
	_egal(site.get_placeable_par_code("STELE", etage), null, "…mais pas ce qu'elle ne contient pas")
	_egal(etage.get_placeable_de_la_palette("AUTEL"), null,
		"L'étage seul ne voit que SA palette, pas celle de son site")
	_egal(site.get_palette_placeables().size(), 1, "Sans étage du tout, c'est la palette du site")

	etage.placeables.append(stele)
	_egal(site.get_palette_placeables(etage).size(), 1, "Une palette d'étage REMPLACE celle du site")
	_egal(site.get_placeable_par_code("STELE", etage), stele, "…par code, c'est la sienne qui répond")
	_egal(site.get_placeable_par_code("AUTEL", etage), null, "…et celle du site ne répond plus ici")
	_egal(etage.get_placeable_de_la_palette("STELE"), stele, "L'étage, lui, trouve la sienne")
	_egal(etage.get_placeable_de_la_palette("AUTEL"), null, "…et rien d'autre")


## ==============================================================================
## 4. LA RÉPÉTITION D'UN USAGE
## ==============================================================================

## ⭐ Demandé par l'auteur : « une variable sur le plaçable déterminant son type d'utilisation (unique,
## ou répétable tous les X temps) ». La FICHE borne, l'écran retient l'heure du dernier usage, et
## `Usage` juge — sans mémoire à lui (le module ne retient rien, comme `Piege` et `Fouille`).
func test_un_usage_borne_dans_le_temps() -> void:
	var soin := EffetCapacite.new()
	soin.type = GameConstants.Effect.HEAL
	soin.formule = "1d6"

	var autel := FichePlaceable.new()
	autel.nom = "Autel des serments"
	autel.effets_utilisation.append(soin)

	# 1. RIEN DE DÉCLARÉ : à volonté, autant de fois qu'on veut, et rien à attendre.
	_verifier(Usage.est_disponible(autel, Usage.JAMAIS_UTILISE, 0.0), "Jamais activé : disponible")
	_verifier(Usage.est_disponible(autel, 1000.0, 1000.0),
		"Sans limite déclarée, on peut y revenir aussitôt")
	_egal(Usage.minutes_restantes(autel, 1000.0, 1000.0), 0.0, "…et il n'y a rien à attendre")

	# 2. USAGE UNIQUE : une fois prié, c'est fini pour de bon.
	autel.usage_unique = true
	_verifier(Usage.est_disponible(autel, Usage.JAMAIS_UTILISE, 9999.0),
		"Unique, mais jamais utilisé : disponible")
	_verifier(not Usage.est_disponible(autel, 1000.0, 1000.0), "Une fois utilisé : plus jamais")
	_verifier(not Usage.est_disponible(autel, 1000.0, 9999.0), "…même une éternité plus tard")
	_egal(Usage.minutes_restantes(autel, 1000.0, 9999.0), 0.0,
		"Un usage unique n'a pas de délai à attendre : c'est terminé, c'est tout")

	# 3. UN DÉLAI : on y revient, mais pas avant. « Une fois par heure » s'écrit 60 minutes.
	autel.usage_unique = false
	autel.usage_delai_minutes = 60.0
	_verifier(not Usage.est_disponible(autel, 1000.0, 1030.0), "Trente minutes plus tard : pas encore")
	_egal(Usage.minutes_restantes(autel, 1000.0, 1030.0), 30.0, "…il en reste trente")
	_verifier(Usage.est_disponible(autel, 1000.0, 1060.0),
		"Soixante minutes plus tard : on peut y revenir")
	_egal(Usage.minutes_restantes(autel, 1000.0, 1060.0), 0.0, "…et il n'y a plus rien à attendre")
	_verifier(Usage.est_disponible(autel, 1000.0, 2000.0), "…plus tard encore, évidemment")

	# 4. L'HORLOGE DE LA PARTIE : c'est elle que l'écran inscrit et relit (des minutes de jeu).
	_verifier(GameState.get_minutes_de_jeu() > 0.0, "L'horloge de la partie donne bien des minutes")
	var avant := GameState.get_minutes_de_jeu()
	GameState.avancer_de_minutes(90.0)
	_egal(GameState.get_minutes_de_jeu() - avant, 90.0,
		"Quatre-vingt-dix minutes plus tard, l'horloge a avancé d'exactement autant")


## ==============================================================================
## LA TROUPE ET LES PETITES MAINS DU TEST
## ==============================================================================

## Deux aventuriers SOLIDES (Force 20 : +5 au test d'athlétisme), pour que « forcément réussi » et
## « forcément raté » ne dépendent pas du dé.
func _deux_aventuriers(pv: int = 30) -> Array[FicheEntite]:
	var equipe: Array[FicheEntite] = []
	for nom in ["Ragnar", "Mélisande"]:
		var membre := FicheEntite.new()
		membre.nom = nom
		membre.pv_max = pv
		membre.pv_actuels = pv
		membre.force = 20
		membre.dexterite = 12
		membre.constitution = 12
		membre.intelligence = 12
		membre.sagesse = 12
		membre.chance = 12
		membre.classe_armure = 10
		equipe.append(membre)
	return equipe


func _equi_faux(condition: bool, message: String) -> void:
	_verifier(not condition, message)
