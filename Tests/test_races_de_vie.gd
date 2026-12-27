extends Node

## LES DEUX CHAMPS DE PV D'UNE RACE (demande de l'auteur, 9 déc. 2026) :
##
##   • `dv_race`  — des dés de vie que la race APPORTE, et qui comptent COMME DES NIVEAUX là où la
##                  Constitution se multiplie : « 4d8 (race) + 1d10 pvmax de base + 5x modificateur de
##                  constitution, comme si elle était niveau 5 » ;
##   • `pv_bonus` — un bonus de PV PAR NIVEAU, écrit en formule (« niveau », « 2*niveau »).
##
## …et la vérification demandée au passage : un EFFET peut-il en faire autant ? (+X PV par niveau)
##
## ⚠️ LE TEST MONTE SA PROPRE RACE : `_preter_une_race()` remplace une entrée du catalogue le temps d'un
## test, `_rendre_la_race()` la remet en place — l'état global est rendu tel qu'on l'a trouvé, et aucun
## fichier du jeu n'est touché. La race prêtée est une COPIE de la vraie, à qui l'on ne change que ses
## deux champs de PV : les deux héros comparés ne diffèrent donc que par eux.
## ⚠️ LES LECTURES SE FONT PENDANT QUE LA RACE EST PRÊTÉE : ses niveaux et son bonus de PV se lisent EN
## DIRECT sur la définition (comme ses immunités), une race rendue ne les donne donc plus.
## ⚠️ AUCUNE VALEUR DE RÉGLAGE N'EST RECOPIÉE : le dé de vie de la classe se lit sur son écriture, la
## part de Constitution se demande à la fiche, et les niveaux de la race se lisent sur son champ.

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


## Un GameState neutre : ces tests fabriquent des personnages, ils ne doivent toucher à aucune partie.
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"
	GameState.slot_actuel = 8


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.reinitialiser_partie()


## Prête une race au catalogue le temps d'un test : une COPIE de la vraie, dont seuls les deux champs de
## PV changent — tout le reste (ses modificateurs, ses talents) est identique, et les deux héros d'un
## test ne diffèrent donc que par ce qu'on étudie. L'ancienne définition est RENDUE pour être remise en
## place (voir `_rendre_la_race`). ⚠️ On force d'abord la construction du catalogue.
func _preter_une_race(id: GameConstants.Races, des_de_vie: String, bonus: String) -> DefinitionRace:
	DefinitionsPersonnage.get_toutes_races()
	var ancienne: DefinitionRace = DefinitionsPersonnage._races.get(id)
	var fabriquee: DefinitionRace = null
	if ancienne != null:
		fabriquee = ancienne.duplicate(true)
	else:
		fabriquee = DefinitionRace.new()
		fabriquee.systeme = GameConstants.SystemeRegles.D20
	fabriquee.id = id
	fabriquee.nom = "Race de test"
	fabriquee.dv_race = des_de_vie
	fabriquee.pv_bonus = bonus
	DefinitionsPersonnage._races[id] = fabriquee
	return ancienne


func _rendre_la_race(id: GameConstants.Races, ancienne: DefinitionRace) -> void:
	if ancienne == null:
		DefinitionsPersonnage._races.erase(id)
	else:
		DefinitionsPersonnage._races[id] = ancienne


## Un héros de la race demandée, monté par les MÊMES appels que la création du jeu.
func _heros(race: GameConstants.Races, constitution: int) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Sujet"
	perso.classe = GameConstants.Classes.GUERRIER
	perso.race = race
	perso.constitution = constitution
	perso.force = 10
	perso.dexterite = 10
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	return perso


## Un don PASSIF qui porte un effet (voir FicheEntite.get_capacites_passives : c'est le `type` de la
## capacité qui la rend passive, jamais le conteneur où elle est rangée).
func _don_passif(nom_du_don: String, effet: EffetCapacite) -> FicheCapacite:
	var don := FicheCapacite.new()
	don.nom = nom_du_don
	don.type = GameConstants.TypeCapacite.PASSIF
	don.effets.append(effet)
	return don


## ==============================================================================
## 1. LES DÉS DE VIE DE LA RACE
## ==============================================================================

func test_les_des_de_vie_de_la_race() -> void:
	_debut("Une race à 4d8 ajoute ses dés, et ses dés comptent comme des niveaux")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var id := GameConstants.Races.HUMAIN
	var ecriture := "4d8"
	var nombre_de_la_race := DiceUtils.get_nombre_de_des(ecriture)

	# (1) LE HÉROS TÉMOIN, sur la vraie race : ses valeurs sont lues MAINTENANT, avant de la remplacer.
	# ⚠️ LA MÊME GRAINE POUR LES DEUX : le dé de vie de la classe est LANCÉ, et c'est ce qui rend la
	# comparaison exacte — seule la race change entre les deux héros.
	seed(1)
	var sans := _heros(id, 16)
	var niveaux_sans := sans.get_niveaux_de_race()
	var total_sans := sans.get_pv_max_totale()
	var plein_sans := sans.pv_actuels == sans.get_pv_max_totale()

	# (2) LA MÊME RACE, à qui l'on ne donne que des dés de vie.
	var ancienne := _preter_une_race(id, ecriture, "")
	seed(1)
	var avec := _heros(id, 16)

	# LE NOMBRE DE DÉS FAIT LES NIVEAUX, et la Constitution se multiplie par « niveau + race ».
	_egal(avec.get_niveaux_de_race(), nombre_de_la_race, "« %s » vaut des niveaux de race" % ecriture)
	_egal(
		avec.get_pv_de_constitution(),
		(avec.level + nombre_de_la_race) * avec.get_pv_de_constitution_par_niveau(),
		"La part de Constitution compte les dés de la race (%d)" % avec.get_pv_de_constitution()
	)

	# LES DÉS SONT LANCÉS, et leur somme entre dans la BASE des PV (bornes lues sur l'écriture).
	var ecart := avec.pv_max - sans.pv_max
	var mini := nombre_de_la_race
	var maxi := DiceUtils.get_value(ecriture, true)
	_verifier(
		ecart >= mini and ecart <= maxi,
		"Le champ porte la somme des dés de la race (%d, entre %d et %d)" % [ecart, mini, maxi]
	)
	# ⚠️ ET LE HÉROS NAÎT PLEIN : un maximum donne la place, la création la remplit.
	_egal(avec.pv_actuels, avec.get_pv_max_totale(), "…et il naît PLEIN (son maximum est son total)")
	_verifier(
		avec.get_pv_max_totale() > total_sans,
		"Son maximum total dépasse celui du témoin (%d contre %d)" % [avec.get_pv_max_totale(), total_sans]
	)

	# (3) Et le témoin, lui, n'a rien de tout cela — c'est bien la race qui parle.
	_rendre_la_race(id, ancienne)
	_egal(niveaux_sans, 0, "Une race sans « dv_race » n'apporte aucun niveau")
	_verifier(plein_sans, "…et son héros naissait plein, lui aussi")

	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Une race à 4d8 ajoute ses dés, et ses dés comptent comme des niveaux")


## ==============================================================================
## 2. LE BONUS DE PV PAR NIVEAU
## ==============================================================================

func test_le_bonus_de_pv_par_niveau() -> void:
	_debut("Une race donne « +1 PV par niveau », et la formule suit le niveau")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var id := GameConstants.Races.HUMAIN

	# (1) LE TÉMOIN, sans bonus : ses valeurs sont lues avant de prêter la race.
	seed(3)
	var sans := _heros(id, 10)
	var total_sans := sans.get_pv_max_totale()

	# (2) LA MÊME RACE, avec la formule à l'étude.
	var ancienne := _preter_une_race(id, "", "niveau")
	var fabriquee: DefinitionRace = DefinitionsPersonnage._races[id]
	seed(3)
	var avec := _heros(id, 10)

	_egal(avec.get_pv_bonus_de_race(), avec.level, "« niveau » vaut un PV par niveau")
	_egal(
		avec.get_pv_max_totale(), total_sans + avec.level,
		"Le maximum suit la formule"
	)
	# ⚠️ IL NAÎT PLEIN, le bonus compris : c'est la création qui remplit jusqu'au maximum.
	_egal(avec.pv_actuels, avec.get_pv_max_totale(), "…et il naît plein, bonus compris")

	# ⚠️ MAIS ELLE DONNE DE LA PLACE, PAS DES SOINS : un bonus qui monte APRÈS coup ne remplit rien.
	var actes := avec.pv_actuels
	fabriquee.pv_bonus = "5*niveau"
	_verifier(avec.get_pv_max_totale() > actes, "Un bonus qui monte après coup relève le maximum")
	_egal(avec.pv_actuels, actes, "…sans DONNER les PV : un maximum n'est pas une réserve")

	# LE NIVEAU SE LIT À CHAQUE FOIS : c'est ce qui fait qu'un niveau gagné se voit aussitôt.
	fabriquee.pv_bonus = "niveau"
	avec.level = 6
	_egal(avec.get_pv_bonus_de_race(), 6, "Au niveau 6, la même formule en donne 6")
	_egal(avec.get_pv_max_totale(), total_sans + 6, "…et le maximum avec")

	# Les autres écritures que `Formules` sait lire, sur la même race prêtée.
	fabriquee.pv_bonus = "2*niveau"
	_egal(avec.get_pv_bonus_de_race(), 12, "« 2*niveau » en donne le double (12 au niveau 6)")
	fabriquee.pv_bonus = "min(3, niveau)"
	_egal(avec.get_pv_bonus_de_race(), 3, "« min(3, niveau) » s'arrête à trois")
	fabriquee.pv_bonus = "demi_niveau"
	_egal(avec.get_pv_bonus_de_race(), 3, "« demi_niveau » en donne la moitié (3 au niveau 6)")
	fabriquee.pv_bonus = "3"
	_egal(avec.get_pv_bonus_de_race(), 3, "Un nombre fixe vaut à tous les niveaux")
	fabriquee.pv_bonus = ""
	_egal(avec.get_pv_bonus_de_race(), 0, "Vide, la race n'ajoute rien")

	# (3) On rend la vraie race.
	_rendre_la_race(id, ancienne)
	_egal(sans.get_pv_bonus_de_race(), 0, "…et le témoin n'a jamais rien eu")

	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Une race donne « +1 PV par niveau », et la formule suit le niveau")


## ==============================================================================
## 3. ET UN EFFET ? (la vérification demandée : « +X PV par niveau »)
## ==============================================================================

func test_un_don_donne_des_pv_par_niveau() -> void:
	_debut("Un effet aussi : un don passif peut donner « +X PV par niveau »")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var heros := _heros(GameConstants.Races.HUMAIN, 10)
	heros.level = 4
	var avant := heros.get_pv_max_totale()
	var actes_avant := heros.pv_actuels

	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.PV_MAX
	effet.formule = "niveau"
	heros.talents_race.append(_don_passif("Vigueur des montagnes", effet))

	_egal(
		heros.get_pv_max_totale(), avant + heros.level,
		"Le don ajoute un PV par niveau (« niveau »)"
	)
	_egal(heros.pv_actuels, actes_avant, "…sans les DONNER : un maximum n'est pas une réserve")

	# ⚠️ UN ENTIER FIXE VAUT À TOUS LES NIVEAUX, comme avant : rien n'a changé pour lui.
	effet.formule = "3"
	_egal(heros.get_pv_max_totale(), avant + 3, "Un entier fixe vaut à tous les niveaux")

	# ⚠️⚠️ ET UNE NOTATION DE DÉS RESTE REFUSÉE : la valeur se relit à chaque total, un tirage y
	# donnerait un nombre différent d'un affichage à l'autre (elle compte pour 0, et le dit).
	effet.formule = "1d6"
	_egal(heros.get_pv_max_totale(), avant, "Des dés sont refusés : ils changeraient d'un affichage à l'autre")

	# Le remplacement des mots se fait AVANT le contrôle des dés : « demi_niveau » n'est pas un dé.
	effet.formule = "demi_niveau"
	_egal(heros.get_pv_max_totale(), avant + 2, "« demi_niveau » passe (niveau 4 : la moitié)")

	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Un effet aussi : un don passif peut donner « +X PV par niveau »")


## ==============================================================================
## 4. LES CHAMPS D'UN MONSTRE : LA CONSTITUTION SE LIT, ELLE NE S'ÉCRIT PAS
## ==============================================================================

## ⭐⭐⭐ RÉÉCRIT LE 5 JANV. 2027 (demande de l'auteur : « il ne reste plus que les pv à régler pour que les monstres
## calculent comme tout le monde… et la solution est facile : on coche la case utilise la constitution dans la
## classe monstre et on retire la part de la constitution incluse dans les hd de la fiche ») : la classe MONSTRE
## accorde désormais la Constitution et les fiches ne la portent plus. ⚠️ C'est L'ESSAI qu'on répare, jamais la
## donnée : il affirmait « sa part de Constitution reste nulle », ce qui est exactement ce que l'auteur a demandé
## de changer. Ce qu'il surveille maintenant, c'est que le monstre compte cette part PAR LA RÈGLE — celle de tout
## le monde — et que son champ `pv_max` reste une BASE, jamais un total.
func test_un_monstre_compte_sa_constitution_comme_tout_le_monde() -> void:
	_debut("Un monstre compte sa Constitution comme tout le monde — et son champ reste une base")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# ⚠️ La fiche d'un monstre ne DÉCLARE pas sa race : c'est la donnée du catalogue qui l'y met. On
	# prête donc la race MONSTRE elle-même, puisque c'est celle qu'un monstre porte.
	var id := GameConstants.Races.MONSTRE
	var ancienne := _preter_une_race(id, "4d8", "niveau")
	var bete := FicheEntite.new()
	bete.nom = "Gobelin"
	bete.classe = GameConstants.Classes.MONSTRE
	bete.race = id
	bete.constitution = 16
	bete.pv_max = 8
	bete.pv_actuels = 8

	var niveaux := bete.level + bete.get_niveaux_de_race()
	_egal(
		bete.get_pv_de_constitution(), bete.get_modificateur("constitution") * niveaux,
		"Sa part de Constitution se lit à la règle, par niveau et par dé de vie de sa race"
	)
	_egal(bete.get_pv_bonus_de_race(5), 5, "…et la formule de la race se lit (c'est la donnée qui parle)")
	_egal(
		bete.get_pv_max_totale(),
		bete.pv_max + bete.get_pv_de_constitution() + bete.get_pv_bonus_de_race(),
		"Son maximum = son champ + la Constitution + le bonus de la race"
	)

	_rendre_la_race(id, ancienne)
	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Un monstre compte sa Constitution comme tout le monde — et son champ reste une base")


## ==============================================================================
## 5. LES DÉS DE LA RACE SUIVENT LE RÉGLAGE DES PV DE NIVEAU 1
## ==============================================================================

func test_les_des_de_la_race_suivent_le_reglage_du_niveau_1() -> void:
	_debut("Les dés de la race suivent le réglage des PV de niveau 1, comme ceux de la classe")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	# ⚠️ Le réglage vit dans le fichier d'options — celui du TEST, redirigé par _isoler_sauvegardes :
	# on le relit donc à la fin pour le remettre comme on l'a trouvé.
	var reglage_avant := Options.get_pv_max_niveau_1()

	var id := GameConstants.Races.HUMAIN
	var ecriture := "4d8"
	var ancienne := _preter_une_race(id, ecriture, "")
	var def_classe := DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER)
	var nombre_de_des := DiceUtils.get_nombre_de_des(ecriture) + DiceUtils.get_nombre_de_des(def_classe.de_vie)
	var tout_au_max := DiceUtils.get_value(ecriture, true) + DiceUtils.get_value(def_classe.de_vie, true)

	# (1) LE RÉGLAGE DEMANDE LE MAXIMUM : on maximise TOUT — le dé de la classe ET ceux de la race.
	# La somme est alors exacte, et les deux écritures se lisent sur les définitions.
	Options.set_pv_max_niveau_1(true)
	var au_max := _heros(id, 10)
	_egal(
		au_max.pv_max, tout_au_max,
		"Tout est maximisé (%d = %s + %s)" % [tout_au_max, ecriture, def_classe.de_vie]
	)
	_egal(au_max.pv_actuels, au_max.get_pv_max_totale(), "…et le héros naît plein")

	# (2) LE RÉGLAGE DEMANDE DE LANCER : on lance tout, et la somme retombe dans ses bornes — un dé
	# vaut au moins 1, et jamais plus que son maximum.
	Options.set_pv_max_niveau_1(false)
	seed(2)
	var lance := _heros(id, 10)
	_verifier(
		lance.pv_max >= nombre_de_des and lance.pv_max <= tout_au_max,
		"Tout est lancé (%d, entre %d et %d)" % [lance.pv_max, nombre_de_des, tout_au_max]
	)
	_egal(lance.pv_actuels, lance.get_pv_max_totale(), "…et il naît plein, lui aussi")

	Options.set_pv_max_niveau_1(reglage_avant)
	_rendre_la_race(id, ancienne)
	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Les dés de la race suivent le réglage des PV de niveau 1, comme ceux de la classe")
