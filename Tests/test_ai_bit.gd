extends Node
## LA CHANCE DE L'IA (`FicheEntite.ai_bit`, la colonne « AI-bit » du classeur) : à chaque tour, un
## d100 ; si le tirage est INFÉRIEUR OU ÉGAL à ce nombre la créature tente un de ses POUVOIRS (lequel
## se tire ensuite au POIDS de chacun, voir Tests/test_poids_ia.gd), sinon elle enchaîne ses ATTAQUES.
##
## ⚠️ Ce que ces tests protègent : ce jet était un 50 % PLAT écrit dans combat.gd, le même pour tous
## les monstres du jeu. Le « AI-bit » du classeur — 0 pour 50 monstres de la table, 50 pour 73, 100
## pour 8, et de 30 à 90 pour le reste — n'était lu par PERSONNE, et un souffle de dragon sortait donc
## au même rythme qu'une morsure de gobelin.
##
## ⭐ Le SOIN et les RENFORTS ne passent pas par ce nombre : c'est la règle du classeur
## (GameScripts.bas:689-719, les deux priorités ont leurs propres seuils : 90 % pour soi sous 45 % de
## PV, 70 % pour un allié sous 40 %, 70 % pour un renfort — seuil que l'auteur fait désormais baisser
## de 20 par effet FAVORABLE DÉJÀ PORTÉ, voir GameConstants.SEUIL_DE_RENFORT). Une créature à 0 % peut
## donc encore sauver un allié mourant — et c'est voulu.
##
## Mesures sur des tours d'IA, sans écran : `calculer_action_ia` est une fonction de calcul.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"
const TOURS := 800

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## ==============================================================================
## LE MATÉRIEL D'ESSAI
## ==============================================================================

## Un pouvoir de laboratoire : un effet, une cible, un coût libre.
func _pouvoir(nom: String, type_effet: GameConstants.Effect) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.usages_max = 1
	cap.cible = GameConstants.Target.ENEMY
	cap.poids_ia = 1
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "10"
	cap.effets.append(effet)
	return cap


func _heros() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Héros"
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	return fiche


## Un effet de laboratoire qui ne porte qu'un TYPE : la polarité d'un état se lit là-dessus (un BOOST ou un SOIN
## est favorable, une CURSE ne l'est pas), et c'est tout ce que ces tests-ci lui demandent.
func _effet(type_effet: GameConstants.Effect) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "5"
	return effet


## Le premier état FAVORABLE du catalogue, ou null — trouvé PAR SA PROPRIÉTÉ, jamais par un identifiant écrit ici :
## les données sont amenées à changer, et un état renommé ferait tomber ce test pour rien.
func _un_statut_favorable() -> Statut:
	for statut: Statut in Statuts.get_tous():
		if statut.positif:
			return statut
	return null


## Le premier état que le catalogue dit NUISIBLE, ou null — le contrôle de la règle du dessus : c'est bien la
## polarité du catalogue qui décide, et un pouvoir qui pose un état qui nuit n'est pas un renfort.
func _un_statut_nuisible() -> Statut:
	for statut: Statut in Statuts.get_tous():
		if not statut.positif:
			return statut
	return null


## Une bête à un seul pouvoir offensif, sauf indication contraire.
func _monstre(chance: int, pouvoirs: Array[FicheCapacite] = []) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Bête"
	fiche.pv_max = 50
	fiche.pv_actuels = 50
	fiche.ai_bit = chance
	if pouvoirs.is_empty():
		fiche.capacites_innées.append(_pouvoir("Griffe de feu", GameConstants.Effect.DAMAGE))
	else:
		for pouvoir in pouvoirs:
			fiche.capacites_innées.append(pouvoir)
	return fiche


## ⭐⭐⭐ L'IA NE VISE JAMAIS UNE CRÉATURE QUI NE RÉPOND PAS À SON POUVOIR (16 déc. 2026, bug de ciblage signalé par
## l'auteur : « il a tenté un deathspell sur un personnage immunisé (alors que dans mon code vba il ne tente jamais
## une capacité sur un personnage immunisé) »).
##
## ⚠️⚠️ CE QUE L'ESSAI MESURE, ET C'EST TOUT LE DÉFAUT : la résistance qui compte est celle de l'ÉLÉMENT DE TOUCHE du
## pouvoir (`ParametresD100.element_touche`, la colonne « HitElem » du classeur), PAS celle de ses DÉGÂTS. DeathSpell
## touche par le Bio alors que son effet est une mort : lire les dégâts laissait donc l'IA viser une créature
## insensible au sort. Le pouvoir d'essai porte donc un élément de touche (BIO) DIFFÉRENT de son élément de dégâts
## (MAGIQUE), et le premier héros 100 % de résistance au seul Bio — l'ancien code le visait, le nouveau jamais.
##
## ⭐ ET LA RÈGLE EST CELLE DU CLASSEUR (`GameScripts.bas`, functions de ciblage) : la cible n'est retenue que si elle
## encaisse au moins la moitié (`Cells(party, HitElem) >= 0.5`) ; s'il ne reste personne, l'IA repart à
## « PowerSelection » et essaie un AUTRE pouvoir — ici elle n'en a qu'un, elle frappera donc.
func test_l_ia_ne_vise_pas_une_creature_insensible_au_pouvoir() -> void:
	_debut("L'IA ne vise jamais une créature insensible à l'élément de TOUCHE de son pouvoir")

	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	combat.regles = ReglesD100.new()

	var insensible := _heros()
	insensible.nom = "Insensible"
	insensible.resistances = { GameConstants.TypeDegats.BIO: 100 }
	var ordinaire := _heros()
	ordinaire.nom = "Ordinaire"
	combat.equipe_joueurs = [insensible, ordinaire] as Array[FicheEntite]

	var sort := _pouvoir("Sort de l'essai", GameConstants.Effect.DAMAGE)
	# ⚠️ LES DEUX ÉLÉMENTS SONT DIFFÉRENTS, ET C'EST VOULU : les dégâts restent MAGIQUE (le héros n'y résiste pas,
	# donc l'ancienne lecture le trouvait parfaitement ciblable), et c'est le TOUCHE qui décide.
	sort.effets[0].type_degats = GameConstants.TypeDegats.MAGIQUE
	var params := ParametresD100.new()
	params.element_touche = GameConstants.TypeDegats.BIO
	sort.parametres_d100 = params

	var bete := _monstre(100, [sort])
	_verifier(
		not combat.regles.la_cible_repond_au_pouvoir(bete, sort, insensible),
		"La règle écarte la créature insensible à l'élément de TOUCHE (100 % de résistance au Bio)"
	)
	_verifier(
		combat.regles.la_cible_repond_au_pouvoir(bete, sort, ordinaire),
		"…et elle garde l'autre (sinon l'essai ne prouverait rien)"
	)

	var ciblages := 0
	var lancements := 0
	for i in range(40):
		var action: Dictionary = combat.calculer_action_ia(bete, GameConstants.Distance.CLOSE)
		if str(action.get("type", "")) != "CAPACITE":
			continue
		lancements += 1
		for cible in action.get("cibles", []):
			if cible == insensible:
				ciblages += 1
	print("  sur 40 tours : %d lancement(s), dont %d sur la créature insensible" % [lancements, ciblages])
	_egal(
		ciblages, 0,
		"…et l'IA ne la cible JAMAIS : le classeur essaie un autre pouvoir, il ne vise pas un insensible"
	)

	combat.queue_free()
	_fin("L'IA ne vise jamais une créature insensible à l'élément de TOUCHE de son pouvoir")
## ⭐⭐⭐ CE QUE L'IA DIT QUAND ELLE FRAPPE FAUTE DE POUVOIR — la question de l'auteur (16 déc. 2026) : « encore
## une fois il n'a utilisé que son pouvoir de repli », DEUX essais de suite, sans que rien nulle part ne dise
## pourquoi. L'écran l'annonce désormais une fois par créature (voir Combat._resoudre_action_monstre) : ce que
## l'IA écarte, elle le NOMME. ⚠️ Et la distinction qui compte est celle-ci : un pouvoir qui NE PEUT PAS partir
## est une anomalie qu'on signale, un pouvoir qui pouvait partir mais que le sort n'a pas choisi n'en est pas une
## — la ligne ne doit donc apparaître que dans le premier cas, sinon elle devient du bruit à chaque tour.
func test_l_ia_nomme_les_pouvoirs_qu_elle_ecarte() -> void:
	_debut("L'IA dit quels pouvoirs ne peuvent pas partir quand elle frappe faute de mieux")

	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	combat.equipe_joueurs = [_heros()] as Array[FicheEntite]
	combat.regles = ReglesD100.new()

	# Un SOIN SUR SOI : il ne s'en prend à personne, quelle que soit la fiche qui le porte. Avec une attaque
	# de base à côté (donc un repli), l'IA frappe — et elle doit NOMMER ce qu'elle a dû écarter.
	var soin := _pouvoir("Res", GameConstants.Effect.HEAL)
	soin.cible = GameConstants.Target.SELF
	var attaque := _pouvoir("Coup", GameConstants.Effect.DAMAGE)
	attaque.basic_attack = true
	var bete := _monstre(0, [soin, attaque])
	var action: Dictionary = combat.calculer_action_ia(bete, GameConstants.Distance.CLOSE)
	_egal(str(action.get("type", "")), "ATTAQUE", "Sans pouvoir hostile, la bête frappe")
	_egal(action.get("pouvoirs_ecartes", []), ["Res"], "…et elle NOMME le pouvoir qu'elle a dû écarter")

	# ⚠️ ET RIEN À DIRE QUAND LE POUVOIR ÉTAIT LANÇABLE : celui-ci vise l'ennemi et fait mal, il pouvait donc
	# partir — c'est SEULEMENT le tirage qui ne l'a pas choisi (chance 0). Rien à signaler.
	var mordeuse := _monstre(0, [_pouvoir("Morsure", GameConstants.Effect.DAMAGE)])
	mordeuse.capacites_innées[0].basic_attack = true
	var repli: Dictionary = combat.calculer_action_ia(mordeuse, GameConstants.Distance.CLOSE)
	_egal(str(repli.get("type", "")), "ATTAQUE", "Un pouvoir hostile non tiré laisse la bête frapper")
	_verifier(
		(repli.get("pouvoirs_ecartes", []) as Array).is_empty(),
		"…sans rien écarter : il ÉTAIT lançable, le sort ne l'a pas choisi"
	)

	# ⭐⭐⭐ UNE PROTECTION EST UN RENFORT (18 déc. 2026, retour de l'auteur devant un Cacodaemon dont les
	# sorts bénéfiques ne partaient pas). « Heroism » ne porte ni dégât, ni soin, ni hausse de statistique :
	# son effet est une IMMUNITÉ. Elle doit compter comme un renfort — la créature se protège — et ne donc
	# PAS être annoncée comme un pouvoir impossible.
	var garde := _pouvoir("Garde", GameConstants.Effect.IMMUNITE_STATUTS)
	garde.cible = GameConstants.Target.SELF
	# ⚠️ CE N'EST PAS LE MOT QUI COMPTE ICI, C'EST LE TYPE DE L'EFFET : `est_renfort` lit la LISTE DES PROTECTIONS
	# (`ReglesCombat.PROTECTIONS`), et l'état nommé n'entre dans aucun de ses calculs. La ligne est gardée pour que
	# l'effet soit écrit comme un vrai (une immunité nomme ses états), et c'est `statuts_immunises` qui les porte
	# depuis le 7 janv. 2027 — le champ singulier `type_statuts` a été retiré.
	garde.effets[0].statuts_immunises = PackedStringArray(["fear"])
	_verifier(combat.regles.est_renfort(garde), "une protection compte comme un renfort")
	_verifier(not combat.regles.est_hostile(garde), "…et elle n'est pas hostile")

	# ⭐⭐⭐ UN ÉTAT QUE LE CATALOGUE DIT FAVORABLE COMPTE AUSSI (18 déc. 2026, décision de l'auteur : « oui on
	# prend les états que le catalogue dit favorable »). C'est la famille de « Haste », « Shield » et
	# « Mirror Image » : ils ne touchent à aucune statistique, ils POSENT un état. L'état est trouvé PAR SA
	# PROPRIÉTÉ dans le catalogue — un identifiant écrit ici ferait tomber ce test à chaque renommage.
	var aidee: Statut = _un_statut_favorable()
	if aidee == null:
		_verifier(false, "Le catalogue ne porte aucun état favorable")
	else:
		var hatee := _pouvoir("Hâte d'essai", GameConstants.Effect.STATUT)
		hatee.cible = GameConstants.Target.SELF
		hatee.effets[0].statuts_infliges = PackedStringArray([aidee.id])
		_verifier(combat.regles.est_renfort(hatee), "un pouvoir qui pose un état favorable est un renfort")
		_verifier(not combat.regles.est_hostile(hatee), "…et il n'est pas hostile")

		# ⚠️ LE MÊME POUVOIR AVEC UN ÉTAT QUI NUIT RESTE DEHORS : c'est le CATALOGUE qui tranche, pas le fait
		# qu'un pouvoir « pose quelque chose ». Sans ce contrôle, la règle ne dirait rien.
		var nuisible: Statut = _un_statut_nuisible()
		if nuisible != null:
			var poisse := _pouvoir("Maléfice d'essai", GameConstants.Effect.STATUT)
			poisse.cible = GameConstants.Target.SELF
			poisse.effets[0].statuts_infliges = PackedStringArray([nuisible.id])
			_verifier(not combat.regles.est_renfort(poisse), "…un état qui nuit, non")
	var protegee := _monstre(0, [garde, _pouvoir("Coup de tête", GameConstants.Effect.DAMAGE)])
	protegee.capacites_innées[1].basic_attack = true
	var action_protegee: Dictionary = combat.calculer_action_ia(protegee, GameConstants.Distance.CLOSE)
	_verifier(
		not (action_protegee.get("pouvoirs_ecartes", []) as Array).has("Garde"),
		"…donc elle n'est pas annoncée comme impossible : l'IA sait s'en servir"
	)

	combat.free()
	_fin("L'IA dit quels pouvoirs ne peuvent pas partir quand elle frappe faute de mieux")


## Ce que l'IA choisit sur `tours` tours, compté par action.
func _mesurer(monstre: FicheEntite, tours: int = TOURS) -> Dictionary:
	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	combat.equipe_joueurs = [_heros()] as Array[FicheEntite]
	var compte := {}
	for i in range(tours):
		var action: Dictionary = combat.calculer_action_ia(monstre, GameConstants.Distance.CLOSE)
		var cle := str(action.get("type", "?"))
		if cle == "CAPACITE" and action.get("capacite") != null:
			cle = "capacite:" + str(action["capacite"].nom)
		compte[cle] = int(compte.get(cle, 0)) + 1
	combat.free()
	return compte


func _total(compte: Dictionary) -> int:
	var t := 0
	for cle in compte.keys():
		if str(cle).begins_with("capacite:"):
			t += int(compte[cle])
	return t


## ==============================================================================
## 1. LE DÉFAUT : 50, C'EST-À-DIRE LE COMPORTEMENT D'AVANT
## ==============================================================================

func test_le_defaut_est_cinquante() -> void:
	_debut("Une fiche neuve part à 50 %, comme le moteur d'avant ce champ")

	_egal(FicheEntite.new().ai_bit, 50, "Le défaut de la fiche est de 50 %")

	# Les fichiers de monstres déjà écrits n'ont pas ce champ : ils gardent donc exactement le
	# comportement d'avant — un pouvoir environ un tour sur deux.
	var compte := _mesurer(_monstre(50))
	var part := float(_total(compte)) / float(TOURS) * 100.0
	print("  à 50 %% sur %d tours : %.1f %% de pouvoirs (%d attaques)" % [
		TOURS, part, int(compte.get("ATTAQUE", 0))
	])
	_verifier(
		part >= 35.0 and part <= 65.0,
		"À 50 %%, la créature lance un pouvoir environ un tour sur deux (mesuré %.1f %%)" % part
	)
	_fin("Une fiche neuve part à 50 %, comme le moteur d'avant ce champ")


## ==============================================================================
## 2. LES DEUX BOUTS : 0 % ET 100 %
## ==============================================================================

func test_zero_pourcent_le_rend_muet() -> void:
	_debut("À 0 %, la créature ne lance jamais ses pouvoirs — elle attaque, toujours")

	var compte := _mesurer(_monstre(0))
	_egal(_total(compte), 0, "Aucun pouvoir lancé sur %d tours" % TOURS)
	_egal(int(compte.get("ATTAQUE", 0)), TOURS, "…et elle attaque à chaque tour")
	_fin("À 0 %, la créature ne lance jamais ses pouvoirs — elle attaque, toujours")


func test_cent_pourcent_le_rend_bavard() -> void:
	_debut("À 100 %, elle lance un pouvoir à chaque tour où c'est possible")

	var compte := _mesurer(_monstre(100))
	_egal(_total(compte), TOURS, "Un pouvoir à chacun des %d tours" % TOURS)
	_egal(int(compte.get("ATTAQUE", 0)), 0, "…sans jamais se rabattre sur ses attaques")
	_fin("À 100 %, elle lance un pouvoir à chaque tour où c'est possible")


## ==============================================================================
## 3. LA DONNÉE IMPORTÉE DU CLASSEUR
## ==============================================================================

## Le catalogue des monstres du classeur (d100), écrit par `Docs/VBA/monstres_vers_tres.gd`.
const DOSSIER_D100 := "res://Resources/Monsters/d100_ps4"

## ⭐⭐⭐ LA TABLE DE CORRECTIONS DE L'IMPORT, LUE À SA SOURCE (voir `monstres_vers_tres.gd::AI_BIT_CORRIGE`) :
## l'essai la parcourt au lieu de recopier ses valeurs. Elle est faite pour être VIDÉE le jour où la feuille
## du classeur sera corrigée — un essai qui écrit « dark force i : 50 » en dur tomberait ce jour-là pour
## rien, alors que l'import n'aurait plus rien à corriger (ce serait une bonne nouvelle).
const OUTIL_MONSTRES := preload("res://Docs/VBA/monstres_vers_tres.gd")

func test_les_monstres_du_classeur_portent_leur_chance() -> void:
	_debut("Les monstres du classeur ont tous reçu leur AI-bit, et Dark Force est corrigé")

	var d := DirAccess.open(DOSSIER_D100)
	_verifier(d != null, "Le catalogue d100 est là (%s)" % DOSSIER_D100)
	if d == null:
		_fin("Les monstres du classeur ont tous reçu leur AI-bit, et Dark Force est corrigé")
		return

	var total := 0
	var muets := 0
	var bavards := 0
	var hors_bornes := PackedStringArray()
	var par_nom := {}
	for fichier in d.get_files():
		if not fichier.ends_with(".tres"):
			continue
		var fiche: FicheEntite = load("%s/%s" % [DOSSIER_D100, fichier])
		if fiche == null:
			continue
		total += 1
		par_nom[fiche.nom.to_lower()] = fiche
		if fiche.ai_bit < 0 or fiche.ai_bit > 100:
			hors_bornes.append("%s (%d)" % [fiche.nom, fiche.ai_bit])
		if fiche.ai_bit == 0:
			muets += 1
		elif fiche.ai_bit == 100:
			bavards += 1
	print("  %d monstres : %d muets (0 %%), %d toujours bavards (100 %%)" % [
		total, muets, bavards
	])

	# ⚠️⚠️ ON NE COMPTE PLUS LES MONSTRES DU CLASSEUR (24 déc. 2026, demande de l'auteur : « les tests que tu
	# as créés tombent car ils sont pensés sur des valeurs précises, alors que la data est amenée à changer »).
	# Ce nombre est le SIEN, il bouge à chaque import — un seuil écrit ici (« au moins 150 », « au moins 40
	# muets ») tombait dès qu'il en retirait un, sans qu'aucun code soit en tort. Ce qui EST un fait du moteur,
	# et ce qu'on vérifie, c'est qu'aucun monstre ne porte une chance hors de 0…100.
	_verifier(total > 0, "Le catalogue d100 porte ses monstres (%d)" % total)
	_egal(hors_bornes.size(), 0, "Aucune chance hors de 0…100 %s" % ", ".join(hors_bornes))

	# ⭐⭐⭐ ET LA CORRECTION DÉCLARÉE PAR L'IMPORT EST VÉRIFIÉE MONSTRE PAR MONSTRE, à la valeur que la table
	# donne — c'est elle qui a le dernier mot, et elle seule sait ce qu'elle corrige.
	for nom in OUTIL_MONSTRES.AI_BIT_CORRIGE:
		var fiche: FicheEntite = par_nom.get(str(nom).to_lower())
		_verifier(
			fiche != null,
			"« %s » : la correction déclarée par l'import a sa fiche au catalogue" % nom
		)
		if fiche != null:
			_egal(
				fiche.ai_bit, int(OUTIL_MONSTRES.AI_BIT_CORRIGE[nom]),
				"« %s » porte la chance que la table d'import lui donne" % fiche.nom
			)
	_fin("Les monstres du classeur ont tous reçu leur AI-bit, et Dark Force est corrigé")


## ==============================================================================
## 4. LE SOIN NE PASSE PAS PAR LA CHANCE
## ==============================================================================

func test_le_soin_ne_passe_pas_par_la_chance() -> void:
	_debut("À 0 %, elle peut quand même se soigner — c'est la règle du classeur")

	# Un monstre à 20 % de ses PV avec un soin : la priorité « soin » du classeur (90 % sous 45 % de
	# PV) ne consulte pas le AI-bit. Un pouvoir de soin n'est pas offensif, donc le point 3 de l'IA,
	# lui, ne peut rien lui proposer : tout ce qui sort d'ici vient de la priorité de soin.
	var soin := _pouvoir("Second souffle", GameConstants.Effect.HEAL)
	var bete := _monstre(0, [soin])
	bete.pv_actuels = 10
	var compte := _mesurer(bete, 40)
	var soins := int(compte.get("capacite:Second souffle", 0))
	print("  à 0 %% et 20 %% de PV, sur 40 tours : %d soin(s)" % soins)
	_verifier(
		soins >= 20,
		"Elle se soigne malgré ses 0 %% de pouvoirs (mesuré %d soins sur 40 tours)" % soins
	)
	_fin("À 0 %, elle peut quand même se soigner — c'est la règle du classeur")


## ==============================================================================
## 5. LE SOIN PEUT VIVRE DANS LES EFFETS DE TOUCHE
## ==============================================================================

## ⭐⭐⭐ MESURÉ SUR LA « REGENERATION » DU DARK LORD DE L'AUTEUR (16 déc. 2026) : son effet — « récupère
## 10 PV par tour » — est écrit dans `effets_hit`, la liste de ce qui tombe QUAND LE COUP PORTE.
## `ReglesCombat.contient_un_effet` ne regardait que `cap.effets` : le pouvoir était donc jugé « ni
## soin, ni renfort, ni hostile », l'IA ne pouvait JAMAIS le lancer, et le journal le disait —
## « « Regeneration » ne peut pas partir d'ici — il faut viser l'ennemi et être à portée ».
##
## ⚠️ On éprouve la RÈGLE sur un pouvoir MONTÉ ICI, jamais sur une entrée de son catalogue.
func test_un_soin_ecrit_dans_les_effets_de_touche_est_un_soin() -> void:
	_debut("Le soin d'un pouvoir vit aussi dans ses effets de touche")

	var regles: ReglesCombat = GameState.get_regles()
	var cap := FicheCapacite.new()
	cap.nom = "Regeneration"
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.poids_ia = 1
	var soin := EffetCapacite.new()
	soin.type = GameConstants.Effect.HEAL
	soin.cible_stat = GameConstants.EffectTarget.HP
	soin.formule = "10"
	cap.effets_hit.append(soin)

	_verifier(regles.est_soin(cap), "Le pouvoir est reconnu comme un SOIN")
	_verifier(not regles.est_renfort(cap), "…et pas comme un renfort")
	_verifier(not regles.est_hostile(cap), "…ni comme une attaque")

	# ⭐ ET LA CONSÉQUENCE, MESURÉE : la priorité « soin » de l'IA (90 % sous 45 % de PV) peut la lancer,
	# même avec une chance de pouvoir nulle — le soin ne passe pas par l'ai_bit.
	var bete := _monstre(0, [cap])
	bete.pv_actuels = 5
	var compte := _mesurer(bete, 40)
	var lance := int(compte.get("capacite:Regeneration", 0))
	print("  blessée, sur 40 tours : %d « Regeneration »" % lance)
	_verifier(lance > 0, "Elle finit par la lancer (mesuré %d fois sur 40 tours)" % lance)

	_fin("Le soin d'un pouvoir vit aussi dans ses effets de touche")


## ==============================================================================
## 6. UNE MORSURE QUI SE SOIGNE N'EST PAS UN « SOIN »
## ==============================================================================

## ⭐⭐⭐ MÊME LECON, AUTRE FACE (16 déc. 2026) : depuis que `contient_un_effet` lit aussi les effets de
## TOUCHE, une morsure vampirique — des DÉGÂTS et un SOIN dans la même liste — est reconnue comme un soin.
## La priorité 1 de l'IA, qui ne vise qu'elle-même, lancerait donc ce pouvoir SUR ELLE-MÊME : la créature
## se blesserait pour se soigner. Un soin, pour elle, ne s'en prend à personne d'autre (`est_hostile`).
##
## ⚠️ Le DISCRIMINANT est net : la bête a 0 % de chances de pouvoir, donc RIEN ne peut la sortir par le
## tirage offensif — tout ce qui sort d'ici vient de la priorité de soin, celle qu'on ferme.
func test_l_ia_ne_se_soigne_pas_avec_un_pouvoir_hostile() -> void:
	_debut("Elle ne prend pas une morsure vampirique pour un soin")

	var morsure := FicheCapacite.new()
	morsure.nom = "Morsure vampirique"
	morsure.cost = GameConstants.AbilityCost.ATWILL
	morsure.poids_ia = 1
	var degats := EffetCapacite.new()
	degats.type = GameConstants.Effect.DAMAGE
	degats.cible_stat = GameConstants.EffectTarget.HP
	degats.formule = "10"
	var soin := EffetCapacite.new()
	soin.type = GameConstants.Effect.HEAL
	soin.cible_stat = GameConstants.EffectTarget.HP
	soin.formule = "5"
	morsure.effets_hit.append(degats)
	morsure.effets_hit.append(soin)

	var bete := _monstre(0, [morsure])
	bete.pv_actuels = 5
	var compte := _mesurer(bete, 40)
	var lance := int(compte.get("capacite:Morsure vampirique", 0))
	print("  blessée, 0 %% de pouvoir, sur 40 tours : %d morsure(s)" % lance)
	_egal(lance, 0, "Elle ne se mord jamais pour se soigner")

	_fin("Elle ne prend pas une morsure vampirique pour un soin")


## ==============================================================================
## 7. LE SEUIL D'UN RENFORT BAISSE AVEC CE QUE LA CRÉATURE PORTE DÉJÀ
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR (18 déc. 2026), ses mots : « on peut passer le seuil à 70 - 20 par effet positif
## déjà sur la créature, ce qui réduit les chances d'un deuxième puis d'un troisième, mais la priorité revient
## à 70 % si elle subit un dispel ».
##
## ⚠️ ON ÉPROUVE LE SEUIL, PAS LA CHANCE : les autres tests de ce fichier mesurent des fréquences parce que
## leurs règles SONT des fréquences ; ici la règle est un calcul, et huit cents tours n'en diraient pas plus long
## qu'une addition. La fin du test, elle, est bien mesurée — à partir de quatre effets favorables le seuil tombe
## à zéro, et un seuil nul est un résultat certain : aucun d100 ne fait 0.
func test_le_renfort_est_plus_rare_si_la_creature_est_deja_aidee() -> void:
	_debut("Le seuil d'un renfort baisse avec les effets favorables déjà portés")

	var bete := _monstre(100)
	_egal(IaDeMonstre.effets_positifs_en_cours(bete), 0, "Elle ne porte rien au départ")
	_egal(IaDeMonstre.seuil_de_renfort(bete), GameConstants.SEUIL_DE_RENFORT,
		"Sans rien porter, elle garde le seuil plein")

	# ⭐ UN ÉTAT FAVORABLE, TROUVÉ PAR SA PROPRIÉTÉ dans le catalogue — jamais par un identifiant écrit ici.
	var favorable: Statut = _un_statut_favorable()
	if favorable == null:
		_verifier(false, "Le catalogue ne porte aucun état favorable")
	else:
		bete.appliquer_statut(favorable.id, 5, "Essai")
		_egal(IaDeMonstre.effets_positifs_en_cours(bete), 1, "Un état favorable se compte")
		_egal(IaDeMonstre.seuil_de_renfort(bete),
			GameConstants.SEUIL_DE_RENFORT - GameConstants.ECART_PAR_EFFET_POSITIF,
			"…et il fait baisser le seuil d'un cran")

		# ⭐⭐⭐ LE DISPEL REND SES 70 % : c'est toute la raison d'un seuil COMPTÉ plutôt que d'un plafond écrit.
		_verifier(bete.retirer_statut(favorable.id) > 0, "Un dispel retire ses entrées")
		_egal(IaDeMonstre.effets_positifs_en_cours(bete), 0, "…le compte revient à zéro")
		_egal(IaDeMonstre.seuil_de_renfort(bete), GameConstants.SEUIL_DE_RENFORT,
			"…donc la priorité revient au seuil plein")

	# Un effet FAVORABLE monté ici, et un effet qui NUIT : le second ne se compte pas.
	bete.etats_actifs.append({
		"nom": "Renfort d'essai", "statut": "", "tours_restants": 5,
		"effet": _effet(GameConstants.Effect.BOOST),
	})
	bete.etats_actifs.append({
		"nom": "Malédiction d'essai", "statut": "", "tours_restants": 5,
		"effet": _effet(GameConstants.Effect.CURSE),
	})
	_egal(IaDeMonstre.effets_positifs_en_cours(bete), 1, "Un renfort se compte, une malédiction non")
	_egal(IaDeMonstre.seuil_de_renfort(bete),
		GameConstants.SEUIL_DE_RENFORT - GameConstants.ECART_PAR_EFFET_POSITIF,
		"…le seuil n'a donc baissé que d'un cran")

	# ⭐⭐ ET LA CONSÉQUENCE, MESURÉE : à quatre effets favorables le seuil est à zéro, et une bête qui ne peut
	# QUE renforcer n'en lance plus aucun. C'est cet « à zéro » qui rend la mesure certaine.
	var renfort := _pouvoir("Marche hâtive", GameConstants.Effect.BOOST)
	renfort.cible = GameConstants.Target.SELF
	var comblee := _monstre(100, [renfort])
	for i in range(4):
		comblee.etats_actifs.append({
			"nom": "Aide %d d'essai" % i, "statut": "", "tours_restants": 5,
			"effet": _effet(GameConstants.Effect.BOOST),
		})
	_egal(IaDeMonstre.seuil_de_renfort(comblee), 0, "Quatre effets favorables mettent le seuil à zéro")
	var compte := _mesurer(comblee, 40)
	var lance := int(compte.get("capacite:Marche hâtive", 0))
	print("  déjà quatre fois aidée, 100 %% de pouvoirs, sur 40 tours : %d renfort(s)" % lance)
	_egal(lance, 0, "…elle n'en tente donc plus un seul")

	_fin("Le seuil d'un renfort baisse avec les effets favorables déjà portés")
