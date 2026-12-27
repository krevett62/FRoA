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
##
## ⭐⭐⭐ ET LE 16 DÉCEMBRE 2026, DEUXIÈME SIGNALEMENT DU MÊME GENRE (« j'ai de nouveau des problèmes sur
## le calcul des jets de sauvegardes en d20… Pourtant il me semble que tu avais déjà corrigé ça ») : la
## fiche montrait « VIG +0 (10), REF +0 (10), VOL +0 (10) » sur un mage elfe de niveau 100. Le calcul
## n'était PAS faux — la fiche du roster ne portait rien à calculer — mais la correction de décembre
## avait GRAVÉ la caractéristique dans les trois champs, et c'était un défaut bien réel : « une
## ceinture de Constitution, un buff ou une montée de niveau ne bougeaient plus jamais une sauvegarde ».
## C'est le même bug que celui de la CA, résolu de la même façon : le champ garde la TABLE, la
## caractéristique se lit en direct (voir get_part_de_caracteristique_de_sauvegarde).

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
		# ⭐⭐⭐ LA RÈGLE (décision de l'auteur, 16 déc. 2026) : le CHAMP d'une sauvegarde ne porte QUE
		# la table de sa classe, et le TOTAL y ajoute la meilleure de ses deux caractéristiques —
		# LUE EN DIRECT, exactement comme la CA lit sa Dextérité (voir get_stat_totale). Autrefois la
		# caractéristique était GRAVÉE dans le champ à la création : une ceinture de Constitution, un
		# buff, une montée de niveau ou un réglage d'atelier ne bougeaient donc plus jamais une
		# sauvegarde, et l'auteur voyait « +0 (10) » sur un mage de niveau 100.
		_egal(
			perso.vigueur, def_classe.get_sauvegarde("vigueur", 1),
			"Le champ « vigueur » ne porte que la TABLE de la classe"
		)
		_egal(
			perso.volonte, def_classe.get_sauvegarde("volonte", 1),
			"Le champ « volonté » ne porte que la TABLE de la classe"
		)
		_egal(
			perso.get_stat_totale("vigueur"),
			perso.vigueur
				+ maxi(perso.get_modificateur("force"), perso.get_modificateur("constitution"))
				+ perso.get_terme_edition("vigueur"),
			"Le total = table + la meilleure de Force/Constitution + le terme de l'édition"
		)
		_verifier(
			perso.get_stat_totale("volonte") > perso.get_modificateur("sagesse"),
			"Le total affiché ajoute la MAÎTRISE au champ (%d contre %d de Sagesse)" % [
				perso.get_stat_totale("volonte"), perso.get_modificateur("sagesse")
			]
		)
		# ⭐⭐ ET LE MÉCANISME, qui est tout ce que cette correction promet : une caractéristique qui
		# MONTE fait monter la sauvegarde, sans création ni rechargement. On monte les DEUX
		# caractéristiques de la Vigueur du même écart, donc le maximum monte de cet écart — le test
		# n'a besoin d'aucun nombre écrit d'avance.
		var avant := perso.get_stat_totale("vigueur")
		var mod_avant := maxi(perso.get_modificateur("force"), perso.get_modificateur("constitution"))
		perso.force += 8
		perso.constitution += 8
		var mod_apres := maxi(perso.get_modificateur("force"), perso.get_modificateur("constitution"))
		_egal(
			perso.get_stat_totale("vigueur"), avant + (mod_apres - mod_avant),
			"Une Force/Constitution qui montent font monter la Vigueur EN DIRECT (l'écart %d)" % (mod_apres - mod_avant)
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
## 5. LE SOCLE DE LA CA, ET L'ARMURE NATURELLE DE LA RACE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA RÈGLE DU 5 JANV. 2027 (décision de l'auteur : « oui tu peux faire valeur = socle et donner une valeur
## sur la race, en effet c'est un oubli de notre part »).
##
## ⚠️⚠️ CE QUE CE TEST ÉPROUVE, ET POURQUOI IL N'ÉCRIT AUCUN CHIFFRE EN DUR : la formule partait de la CONSTANTE
## `BASE_DE_LA_CA` et ignorait donc le champ `classe_armure` — une armure naturelle écrite sur une fiche ne comptait
## pas (10, 12, 15 et 18 donnaient tous la même CA). On prend donc la valeur par défaut du champ comme référence et
## on vérifie que **tout ce qu'on y écrit de plus** se retrouve dans la CA : le test ne peut pas mentir le jour où
## la base change.
func test_le_champ_de_la_ca_est_le_socle() -> void:
	_debut("Le champ de la CA est le SOCLE de la formule, et non une constante ignorée")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var perso := _clerc()
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	var socle: int = FicheEntite.BASE_DE_LA_CA
	perso.classe_armure = socle
	var ca_au_defaut := perso.get_stat_totale("classe_armure")

	# ⚠️ LE CHAMP EST LU : deux points écrits dessus se retrouvent dans la CA, sans aucun objet.
	perso.classe_armure = socle + 2
	_egal(perso.get_stat_totale("classe_armure"), ca_au_defaut + 2,
		"Deux points de socle donnent deux points de CA")

	# ⚠️ ET IL SE LIT À CHAQUE FOIS : c'est la Dextérité du moment qui bouge la CA, pas le champ.
	var dexterite_avant := perso.dexterite
	perso.dexterite = dexterite_avant + 4
	_egal(perso.get_stat_totale("classe_armure"), ca_au_defaut + 2 + 2,
		"Une Dextérité qui monte de 4 (Dex 15 : +2) donne deux points de CA de plus")
	perso.dexterite = dexterite_avant

	# ⭐⭐ ET UNE CRÉATURE SE CALCULE COMME TOUT LE MONDE (unification du 5 janv. 2027) : sa fiche porte la valeur
	# NETTE de son compendium — c'est la passe des 563 fiches qui l'a écrite — et le moteur y ajoute sa Dextérité.
	var bete := FicheEntite.new()
	bete.nom = "Une bête"
	bete.classe = GameConstants.Classes.MONSTRE
	bete.dexterite = 18
	var part_de_la_bete := bete.get_modificateur_dexterite_pour_la_ca()
	bete.classe_armure = socle + 5 - part_de_la_bete
	_egal(bete.get_stat_totale("classe_armure"), socle + 5,
		"Une créature joue son socle net plus sa Dextérité, comme un héros")

	GameState.systeme_de_regles = systeme_avant
	_fin("Le champ de la CA est le SOCLE de la formule, et non une constante ignorée")


## ⭐⭐⭐⭐⭐ L'ARMURE NATURELLE D'UNE RACE, LUE EN DIRECT — les écailles d'un dragon, la peau de pierre d'un golem.
##
## ⚠️ RIEN N'EST ÉCRIT SUR LE DISQUE : c'est la définition CHARGÉE qu'on retouche, puis on la REMET exactement dans
## l'état où on l'a trouvée (le catalogue est partagé par toute la suite — un test qui le laisserait modifié
## changerait le sens des suivants). C'est ce va-et-vient qui éprouve le « lu en direct » : une valeur qui ne
## reviendrait pas dirait que la CA a gravé la part de race au lieu de la relire.
func test_l_armure_naturelle_de_la_race() -> void:
	_debut("Une race donne une armure naturelle, et la CA la suit dans les deux sens")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var def_race: DefinitionRace = DefinitionsPersonnage.get_race(GameConstants.Races.HUMAIN)
	if def_race == null:
		_verifier(false, "Le catalogue doit porter une définition pour HUMAIN")
		GameState.systeme_de_regles = systeme_avant
		_fin("Une race donne une armure naturelle, et la CA la suit dans les deux sens")
		return
	var valeur_du_catalogue: int = def_race.classe_armure_naturelle

	var perso := _clerc()
	perso.classe_armure = FicheEntite.BASE_DE_LA_CA
	def_race.classe_armure_naturelle = 0
	var ca_sans_race := perso.get_stat_totale("classe_armure")
	_egal(perso.get_classe_armure_de_la_race(), 0, "Une race qui ne dit rien ne donne rien")

	def_race.classe_armure_naturelle = 3
	_egal(perso.get_classe_armure_de_la_race(), 3, "La race dit maintenant 3")
	_egal(perso.get_stat_totale("classe_armure"), ca_sans_race + 3, "…et la CA gagne ses trois points")

	# ⚠️ LE SOCLE DE LA FICHE ET L'ARMURE DE LA RACE SE CUMULENT : une carapace et une armure naturelle sont deux
	# choses, et la fiche parle avant sa race sans l'effacer.
	perso.classe_armure = FicheEntite.BASE_DE_LA_CA + 2
	_egal(perso.get_stat_totale("classe_armure"), ca_sans_race + 5, "Le socle de la fiche s'y ajoute")

	# ⭐⭐ UNE CRÉATURE AUSSI REÇOIT L'ARMURE NATURELLE DE SA RACE (unification du 5 janv. 2027 : plus personne
	# n'est hors jeu). C'est un trait d'ESPÈCE — les écailles d'un dragon valent pour un dragon, héros ou non.
	var bete := FicheEntite.new()
	bete.nom = "Une bête"
	bete.classe = GameConstants.Classes.MONSTRE
	bete.race = GameConstants.Races.HUMAIN
	bete.classe_armure = 18
	_egal(bete.get_stat_totale("classe_armure"), 18 + 3,
		"Une créature reçoit l'armure naturelle de sa race")

	def_race.classe_armure_naturelle = valeur_du_catalogue
	_egal(perso.get_classe_armure_de_la_race(), valeur_du_catalogue,
		"La définition est remise dans l'état où on l'a trouvée")
	_egal(perso.get_stat_totale("classe_armure"), ca_sans_race + 2 + valeur_du_catalogue,
		"…et la CA suit son retour")

	GameState.systeme_de_regles = systeme_avant
	_fin("Une race donne une armure naturelle, et la CA la suit dans les deux sens")


## ⭐⭐⭐⭐⭐ PLUS AUCUNE CLASSE N'ÉCHAPPE AU CALCUL DE LA CA — unification du 5 janv. 2027 (décision de l'auteur :
## « ok on va unifier tout le monde dans la façon d'écrire la CA… l'erreur au départ c'est d'être parti lors de
## l'import sur valeur = CA totale alors qu'elle aurait dû déduire le modificateur de dextérité »).
##
## ⚠️ CE TEST REMPLACE CELUI QUI FIGEAIT LA RÈGLE PRÉCÉDENTE (une créature d'une autre classe se calculait comme un
## héros, mais la classe MONSTRE gardait sa CA finale). Il n'y a plus qu'un calcul : le socle de la fiche + la
## Dextérité du moment + l'armure naturelle de la race, puis le terme de l'édition.
##
## ⭐ CE QUI COMPTE ICI : la MÊME valeur écrite donne la MÊME CA quelle que soit la classe — et une créature du
## bestiaire joue la CA de son compendium parce que sa fiche porte la valeur NETTE (la passe des 563 fiches, voir
## `Outils/ca_nette_des_monstres.gd`).
func test_toutes_les_classes_calculent_la_ca_de_la_meme_facon() -> void:
	_debut("La CA se calcule de la même façon pour toutes les classes")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var socle := 12
	var resultats := {}
	# ⚠️ LES ÉTIQUETTES SONT ÉCRITES ICI, VOLONTAIREMENT : on ne passe PAS par `DefinitionsPersonnage.nom_de_classe()`,
	# qui exige qu'une FICHE existe pour la classe et pousserait une erreur de DONNÉES pour les classes de créature
	# que le dossier de classes ne contient pas (BRUTE_4ED, FE_KNIGHT). Ce test porte sur le calcul, pas sur les noms.
	var classes := {
		"un héros (Guerrier)": GameConstants.Classes.GUERRIER,
		"une créature (Monstre)": GameConstants.Classes.MONSTRE,
		"une brute 4e (une classe de créature, autre que Monstre)": GameConstants.Classes.BRUTE_4ED,
		"un chevalier du SRPG": GameConstants.Classes.FE_KNIGHT,
	}
	for etiquette in classes:
		var perso := FicheEntite.new()
		perso.nom = "Une créature"
		perso.classe = classes[etiquette]
		perso.race = GameConstants.Races.MONSTRE   # aucune armure naturelle : on isole le socle et la Dextérité
		perso.edition = GameConstants.EditionD20.EDITION_3
		perso.level = 10
		perso.dexterite = 14
		perso.classe_armure = socle
		var ca := perso.get_stat_totale("classe_armure")
		resultats[etiquette] = ca
		_egal(ca, socle + perso.get_modificateur_dexterite_pour_la_ca(),
			"%s : le socle de la fiche plus sa Dextérité" % etiquette)
	_egal(resultats.values().count(resultats.values()[0]), resultats.size(),
		"…et TOUTES les classes donnent la même CA : aucune n'est hors jeu")

	# ⚠️ LE TERME DE L'ÉDITION CONTINUE DE S'APPLIQUER, à tout le monde également — c'est le « 0.5 x niveau » de
	# l'auteur. On lit le terme au lieu de l'écrire, pour que le test suive la règle le jour où elle change.
	var temoin := FicheEntite.new()
	temoin.nom = "Un témoin"
	temoin.classe = GameConstants.Classes.BRUTE_4ED
	temoin.race = GameConstants.Races.MONSTRE
	temoin.level = 10
	temoin.dexterite = 14
	temoin.classe_armure = socle
	temoin.edition = GameConstants.EditionD20.EDITION_3
	var en_3e := temoin.get_stat_totale("classe_armure")
	temoin.edition = GameConstants.EditionD20.EDITION_4
	var terme_4e := temoin.get_terme_edition("classe_armure")
	_verifier(terme_4e > 0, "En 4e, la CA reçoit un terme de niveau (%d)" % terme_4e)
	_egal(temoin.get_stat_totale("classe_armure"), en_3e + terme_4e,
		"En 4e : la même CA, plus le terme de l'édition")

	GameState.systeme_de_regles = systeme_avant
	_fin("La CA se calcule de la même façon pour toutes les classes")


## ==============================================================================
## 6. LA CARACTÉRISTIQUE MAÎTRISÉE D'UNE CRÉATURE IMPORTÉE (5 janv. 2027)
## ==============================================================================
## ⭐⭐⭐⭐⭐ DÉCISION DE L'AUTEUR : « si tu passes 0 dans les 3 champs avec la maîtrise + la meilleure des 2 stats…
## tout ce qu'on peut déduire du compendium c'est les jets maîtrisés… et comme notre système n'utilise pas les 6
## statistiques mais le meilleur de deux réparties sur 3 sauvegardes forcément là-dessus on a un écart ».
##
## Un compendium de 5e écrit un jet par CARACTÉRISTIQUE et ne connaît ni Vigueur, ni Réflexes, ni Volonté. Nos trois
## sauvegardes prennent la meilleure de deux, si bien qu'une sauvegarde maîtrisée monterait avec la caractéristique
## la plus FORTE — qui n'est pas forcément celle que le compendium maîtrise (mesuré sur Tiamat : +17 au lieu des +9
## de son compendium, parce que son Intelligence dépasse sa Dextérité).
##
## `caracteristiques_maitrisees` dit donc LAQUELLE il maîtrise, et c'est elle qui parle. Les trois champs
## `vigueur` / `reflexe` / `volonte` ne portent plus que l'ÉCART — 0 quand le compendium suit sa propre formule.
func test_la_caracteristique_maitrisee_d_une_creature_importee() -> void:
	_debut("Une créature importée dit quelle caractéristique porte sa sauvegarde")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# Une créature dont l'INTELLIGENCE dépasse la DEXTÉRITÉ, alors que son compendium maîtrise la Dextérité.
	var bete := FicheEntite.new()
	bete.nom = "Une bête"
	bete.classe = GameConstants.Classes.MONSTRE
	bete.edition = GameConstants.EditionD20.EDITION_5
	bete.level = 10
	bete.dexterite = 10
	bete.intelligence = 26
	bete.sauvegardes_maitrisees = ["reflexe"] as Array[String]
	bete.caracteristiques_maitrisees = ["dexterite"] as Array[String]
	var maitrise := bete.get_bonus_edition()
	_egal(bete.get_part_de_caracteristique_de_sauvegarde("reflexe"), 0,
		"La part est celle de la DEXTÉRITÉ (+0), pas la meilleure des deux (+8)")
	_egal(bete.get_stat_totale("reflexe"), maitrise,
		"…et le jet vaut la Dextérité plus la maîtrise, comme le compendium")

	# ⚠️ ELLE N'EST LUE QUE POUR UNE SAUVEGARDE MAÎTRISÉE : sans la maîtrise, la meilleure des deux reprend la main.
	bete.sauvegardes_maitrisees = [] as Array[String]
	_egal(bete.get_part_de_caracteristique_de_sauvegarde("reflexe"), 8,
		"Sans maîtrise, la meilleure des deux revient : +8")

	# ⚠️ ET UNE FICHE QUI N'EN DÉCLARE AUCUNE — un héros — GARDE la règle de toujours.
	var heros := FicheEntite.new()
	heros.nom = "Un héros"
	heros.classe = GameConstants.Classes.GUERRIER
	heros.dexterite = 10
	heros.intelligence = 26
	_verifier(heros.caracteristiques_maitrisees.is_empty(), "Un héros n'en déclare aucune")
	_egal(heros.get_part_de_caracteristique_de_sauvegarde("reflexe"), 8,
		"…et sa part reste la meilleure de ses deux caractéristiques")

	GameState.systeme_de_regles = systeme_avant
	_fin("Une créature importée dit quelle caractéristique porte sa sauvegarde")



