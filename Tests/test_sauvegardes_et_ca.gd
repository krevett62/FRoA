extends Node

## LES SAUVEGARDES D'UN CLERC, LA CA SOUS UN EFFET, ET CE QU'UN ROSTER PORTE VRAIMENT.
##
## ⚠️⚠️ ÉCRIT APRÈS DEUX SIGNALEMENTS DE L'AUTEUR : « les jets de sauvegarde ne se calculent plus comme
## il faut (j'ai juste le proficiency bonus) et l'effet de statut shield ne booste plus la CA du prêtre
## en test ». Mesuré, les deux causes n'étaient pas dans les règles :
##
##   • `Resources/Statuts/shield.tres` : l'auteur veut un Bouclier à **+4 de CA ET +2 à toutes les
##     sauvegardes**, et il avait copié-collé le même effet pour aller plus vite. Or dans un `.tres`,
##     deux entrées qui pointent le MÊME `sub_resource` sont LE MÊME OBJET : modifier l'une modifiait
##     l'autre. Il a donc écrit le second effet à la main, et le fichier porte maintenant deux
##     sous-ressources distinctes — un effet sur la CLASSE D'ARMURE (index 5) et un sur TOUTES LES
##     SAUVEGARDES (index 18). ⚠️ C'est SON catalogue : ce test ne le corrige pas, il MESURE ce qu'il
##     donne (voir test_ce_que_le_bouclier_donne), y compris la valeur réelle de chaque effet.
##
##   • `Resources/Characters/Roster_d20/cleric1.tres` (écrit le 5 déc. à 22:09) porte
##     `sauvegardes_maitrisees = ["volonte"]` mais AUCUNE sauvegarde calculée : ses trois champs valent
##     0. Le prêtre n'affichait donc que le bonus de maîtrise de son édition (+2 en Volonté) — « juste
##     le proficiency bonus », exactement. Ça, c'était du CODE, et c'est réparé : ouvrir un roster
##     recalcule ce qui découle de la classe (voir GameState.charger_guilde_initiale), comme le fait
##     déjà la relecture d'une sauvegarde.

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


## Un clerc de niveau 1 en 5e édition, avec les caractéristiques de l'écran de l'auteur
## (FOR 12, DEX 11, CON 14, INT 12, SAG 16, CHA 12).
func _clerc() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Clerc de test"
	perso.classe = GameConstants.Classes.CLERC
	perso.race = GameConstants.Races.HUMAIN
	perso.level = 1
	perso.edition = GameConstants.EditionD20.EDITION_5
	perso.force = 12
	perso.dexterite = 11
	perso.constitution = 14
	perso.intelligence = 12
	perso.sagesse = 16
	perso.chance = 12
	return perso


## ==============================================================================
## 1. LES INDEX QUE LES .tres SAUVEGARDENT
## ==============================================================================

## Les `.tres` écrivent des INDEX d'énuméré (voir le commentaire de `GameConstants.States`) : un membre
## ajouté au milieu rebrancherait tous les effets déjà écrits. Ce test CONSTATE l'état des deux
## énumérés que `shield.tres` utilise et ANNONCE les cibles qu'il déclare.
func test_les_index_des_enumerees() -> void:
	_debut("Les index que les .tres sauvegardent")

	print("EffectTarget.AC = ", GameConstants.EffectTarget.AC,
		"   ALL_SAVES = ", GameConstants.EffectTarget.ALL_SAVES)
	print("Effect.BOOST = ", GameConstants.Effect.BOOST)
	print("States.SHIELD = ", GameConstants.States.SHIELD)

	_egal(GameConstants.States.keys()[23], "SHIELD", "etat = 23 (shield.tres) est bien l'état « Bouclier »")
	_egal(GameConstants.Effect.keys()[2], "BOOST", "type = 2 (shield.tres) est bien un renfort")

	var bouclier := Statuts.get_statut("shield")
	_verifier(bouclier != null, "Le catalogue doit porter l'état « shield »")
	if bouclier != null:
		print("shield.tres : « ", bouclier.nom, " », durée ", bouclier.duree_tours, " tours, ",
			bouclier.effets.size(), " effet(s)")
		for effet in bouclier.effets:
			print("   cible ", effet.cible_stat, " (",
				GameConstants.EffectTarget.keys()[effet.cible_stat], ") — formule « ",
				effet.formule, " »")

	_fin("Les index que les .tres sauvegardent")


## ==============================================================================
## 1 bis. LE PIÈGE DU COPIER-COLLER DANS UN .tres
## ==============================================================================

## ⚠️⚠️ LA CAUSE DU MALENTENDU, MESURÉE SUR L'AUTEUR : il voulait un « Bouclier » à +4 de CA **et** +2 à
## toutes les sauvegardes, et il avait COPIÉ-COLLÉ son effet pour aller plus vite — or dans un `.tres`,
## deux entrées qui pointent le MÊME `sub_resource` sont **LE MÊME OBJET** : modifier l'un modifiait
## l'autre. C'est ce qui lui a fait croire que « l'effet de statut shield ne booste plus la CA » : la
## dernière cible posée sur l'effet de sauvegardes avait écrasé celle de la CA.
##
## Ce test parcourt TOUT le catalogue et SIGNALE — sans le corriger — un effet porté deux fois par le
## même état : c'est le seul signe qu'un fichier a été monté par copier-coller.
func test_aucun_etat_ne_partage_un_meme_effet() -> void:
	_debut("Aucun état ne porte deux fois le MÊME effet")
	var partages := 0
	for statut: Statut in Statuts.get_tous():
		var effets: Array = statut.effets
		for i in effets.size():
			for j in range(i + 1, effets.size()):
				if is_same(effets[i], effets[j]):
					partages += 1
					push_warning(
						"« %s » (%s) porte DEUX FOIS le même effet (n°%d et n°%d) : c'est le MÊME objet, donc modifier l'un modifiera l'autre. Dupliquer l'entrée dans l'inspecteur recopie la RÉFÉRENCE ; il faut créer un second effet, ou dupliquer la sous-ressource." % [
							statut.nom, statut.id, i + 1, j + 1
						]
					)
	print("états au catalogue : ", Statuts.get_tous().size(), " — effets partagés : ", partages)
	if partages > 0:
		print("⚠️ ", partages, " état(s) à revoir (voir les avertissements ci-dessus)")

	_fin("Aucun état ne porte deux fois le MÊME effet")


## ==============================================================================
## 2. LES SAUVEGARDES D'UN CLERC, MAILLON PAR MAILLON
## ==============================================================================

func test_les_sauvegardes_d_un_clerc() -> void:
	_debut("Les sauvegardes d'un clerc (d20, 5e)")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var perso := _clerc()
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	var def_classe := perso.get_definition_classe()

	print("sauvegardes MAÎTRISÉES : ", perso.sauvegardes_maitrisees)
	print("modificateurs de sauvegarde : VIG ", perso.get_modificateur_de_sauvegarde("vigueur"),
		" | REF ", perso.get_modificateur_de_sauvegarde("reflexe"),
		" | VOL ", perso.get_modificateur_de_sauvegarde("volonte"))
	print("CHAMPS de la fiche : VIG ", perso.vigueur, " | REF ", perso.reflexe, " | VOL ", perso.volonte)
	print("terme d'édition : VIG ", perso.get_terme_edition("vigueur"),
		" | REF ", perso.get_terme_edition("reflexe"), " | VOL ", perso.get_terme_edition("volonte"))
	print("TOTAUX affichés : VIG ", perso.get_stat_totale("vigueur"),
		" | REF ", perso.get_stat_totale("reflexe"), " | VOL ", perso.get_stat_totale("volonte"))

	_verifier(def_classe != null, "Le clerc doit avoir sa définition de classe")
	if def_classe != null:
		# ⭐ LA RÈGLE (voir FicheEntite.recalculer_les_sauvegardes_d20) : le CHAMP d'une sauvegarde vaut
		# la table de la classe PLUS la meilleure de ses deux caractéristiques.
		_egal(
			perso.vigueur,
			def_classe.get_sauvegarde("vigueur", 1)
				+ maxi(perso.get_modificateur("force"), perso.get_modificateur("constitution")),
			"Le champ « vigueur » = table de la classe + la meilleure de Force/Constitution"
		)
		_egal(
			perso.volonte,
			def_classe.get_sauvegarde("volonte", 1) + perso.get_modificateur("sagesse"),
			"Le champ « volonté » = table de la classe + la Sagesse"
		)
		_verifier(
			perso.get_stat_totale("volonte") > perso.get_modificateur("sagesse"),
			"Le total affiché ajoute la MAÎTRISE au champ (%d contre %d de Sagesse)" % [
				perso.get_stat_totale("volonte"), perso.get_modificateur("sagesse")
			]
		)

	GameState.systeme_de_regles = systeme_avant
	_fin("Les sauvegardes d'un clerc (d20, 5e)")


## ==============================================================================
## 3. UN EFFET QUI VISE LA CA LA BOOSTE
## ==============================================================================

## La RÈGLE, éprouvée sur un effet monté par le test (donc indépendamment du catalogue) : un renfort
## dont la cible est la classe d'armure augmente bien la CA.
func test_un_effet_qui_vise_la_ca_la_booste() -> void:
	_debut("Un effet qui vise la classe d'armure booste la CA")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var perso := _clerc()
	perso.appliquer_race()
	perso.appliquer_definition_classe()

	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.AC
	effet.formule = "2"
	effet.duree_type = GameConstants.EffectDuration.HOURS

	var ca_avant := perso.get_stat_totale("classe_armure")
	perso.appliquer_effet_hors_combat(effet, "Bouclier de test")
	print("CA avant = ", ca_avant, "  après = ", perso.get_stat_totale("classe_armure"))
	_egal(
		perso.get_stat_totale("classe_armure"), ca_avant + 2,
		"Un effet BOOST visant la CA donne +2 (avant %d)" % ca_avant
	)

	GameState.systeme_de_regles = systeme_avant
	_fin("Un effet qui vise la classe d'armure booste la CA")


## ==============================================================================
## 4. CE QUE LE BOUCLIER DONNE VRAIMENT
## ==============================================================================

## ⭐⭐⭐ MESURÉ SUR L'ÉTAT RÉEL DU CATALOGUE, pas sur des chiffres recopiés : on additionne ce que
## `shield.tres` ANNONCE pour chaque cible (ses formules), puis on pose l'état sur un clerc et on
## regarde ce que la fiche gagne. Les deux doivent coïncider — c'est ainsi qu'on voit à l'écran, d'un
## coup d'œil, si le fichier dit bien ce que l'auteur veut (il veut « +4 de CA et +2 aux sauvegardes »).
func test_ce_que_le_bouclier_donne() -> void:
	_debut("Ce que le Bouclier donne (mesuré sur l'état réel)")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var statut := Statuts.get_statut("shield")
	if statut == null:
		_verifier(false, "Le catalogue doit porter l'état « shield »")
		GameState.systeme_de_regles = systeme_avant
		_fin("Ce que le Bouclier donne (mesuré sur l'état réel)")
		return

	var attendu_ca := 0
	var attendu_sauvegardes := 0
	for effet in statut.effets:
		if effet.cible_stat == GameConstants.EffectTarget.AC:
			attendu_ca += DiceUtils.get_value(effet.formule)
		elif effet.cible_stat == GameConstants.EffectTarget.ALL_SAVES:
			attendu_sauvegardes += DiceUtils.get_value(effet.formule)
	print("le fichier ANNONCE : CA +", attendu_ca, ", sauvegardes +", attendu_sauvegardes)

	var perso := _clerc()
	perso.appliquer_race()
	perso.appliquer_definition_classe()

	var ca_avant := perso.get_stat_totale("classe_armure")
	var vig_avant := perso.get_stat_totale("vigueur")
	var ref_avant := perso.get_stat_totale("reflexe")
	var vol_avant := perso.get_stat_totale("volonte")

	perso.appliquer_statut("shield", -1, "Mesure")

	var ca_apres := perso.get_stat_totale("classe_armure")
	var vig_apres := perso.get_stat_totale("vigueur")
	var ref_apres := perso.get_stat_totale("reflexe")
	var vol_apres := perso.get_stat_totale("volonte")
	print("la fiche DONNE : CA ", ca_avant, " → ", ca_apres, " (+", ca_apres - ca_avant, ") | VIG ",
		vig_avant, " → ", vig_apres, " | REF ", ref_avant, " → ", ref_apres, " | VOL ", vol_avant,
		" → ", vol_apres)

	_egal(ca_apres, ca_avant + attendu_ca, "La CA gagne tout ce que l'état vise sur la CA")
	_egal(vig_apres, vig_avant + attendu_sauvegardes, "La Vigueur gagne « toutes les sauvegardes »")
	_egal(ref_apres, ref_avant + attendu_sauvegardes, "Les Réflexes aussi")
	_egal(vol_apres, vol_avant + attendu_sauvegardes, "La Volonté aussi")

	GameState.systeme_de_regles = systeme_avant
	_fin("Ce que le Bouclier donne (mesuré sur l'état réel)")


## ==============================================================================
## 5. UN ROSTER EST UN MODÈLE : LA RÈGLE S'APPLIQUE EN L'OUVRANT
## ==============================================================================

## ⚠️⚠️ LE DÉFAUT CORRIGÉ : un `.tres` de roster écrit AVANT une règle garde ses valeurs. Celui-ci
## (`Roster_d20/cleric1.tres`) porte `sauvegardes_maitrisees = ["volonte"]` sans aucune sauvegarde
## calculée — le prêtre n'affichait donc que sa maîtrise. Ouvrir un roster doit donc recalculer ce qui
## DÉCOULE de la classe, comme le fait la relecture d'une sauvegarde.
## Ce test ÉCHOUE sans ce rappel (les trois champs resteraient à 0) : c'est ce qui le rend utile.
func test_un_roster_recalcule_ses_sauvegardes() -> void:
	_debut("Un roster est un modèle : ses sauvegardes suivent la règle du jour")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.charger_guilde_initiale("Roster_d20")

	var clerc: FicheEntite = null
	for perso in GameState.guilde_personnages:
		if perso != null and perso.classe == GameConstants.Classes.CLERC:
			clerc = perso
	print("personnages chargés : ", GameState.guilde_personnages.size())
	if clerc != null:
		var def_classe := clerc.get_definition_classe()
		print("clerc du roster : niveau ", clerc.level, "  maîtrises ", clerc.sauvegardes_maitrisees,
			"  champs VIG ", clerc.vigueur, " REF ", clerc.reflexe, " VOL ", clerc.volonte,
			"  totaux ", clerc.get_stat_totale("vigueur"), "/", clerc.get_stat_totale("reflexe"), "/",
			clerc.get_stat_totale("volonte"))
		_verifier(def_classe != null, "Le clerc du roster a sa définition de classe")
		if def_classe != null:
			_egal(
				clerc.volonte,
				def_classe.get_sauvegarde("volonte", clerc.level) + clerc.get_modificateur("sagesse"),
				"La Volonté du clerc est CALCULÉE (table de la classe + Sagesse), pas restée à zéro"
			)
			_verifier(clerc.vigueur > 0, "Sa Vigueur aussi (%d)" % clerc.vigueur)
			_verifier(clerc.reflexe > 0, "Ses Réflexes aussi (%d)" % clerc.reflexe)
	else:
		_verifier(false, "Le roster d20 doit contenir un clerc")

	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = systeme_avant
	_fin("Un roster est un modèle : ses sauvegardes suivent la règle du jour")
