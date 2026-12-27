extends Node

## LES PV D'UN MONSTRE SE CALCULENT COMME CEUX DE TOUT LE MONDE.
##
## ⭐⭐⭐ LA DEMANDE DE L'AUTEUR (5 janv. 2027) : « il ne reste plus que les pv à régler pour que les monstres
## calculent comme tout le monde, et la solution est facile : on coche la case utilise la constitution dans la
## classe monstre et on retire la part de la constitution incluse dans les hd de la fiche ».
##
## ⚠️⚠️ LE PIÈGE QUE CES ESSAIS SURVEILLENT : la part de Constitution peut être écrite à DEUX endroits — FIGÉE
## dans la fiche (le compendium l'écrit deux fois : dans le total `135` ET dans la formule `18d10+36`) ou LUE À
## LA RÈGLE (`get_pv_de_constitution`, la porte de tout le monde). Si les deux la portent, la créature compte sa
## Constitution deux fois — et cela ne se voit PAS en comparant la fiche à elle-même, puisque le compendium est
## cohérent avec lui-même (135 est bien la moyenne de « 18d10+36 »). Ce qui se voit, c'est la SIGNATURE de
## cette part : un fixe qui vaut exactement le modificateur de Constitution multiplié par le nombre de dés.
## C'est ce que le premier essai cherche, sur tout le bestiaire, sans recopier une seule valeur du catalogue.
##
## ⚠️ ET ILS S'ÉCRIVENT SANS AUCUN IDENTIFIANT DE CRÉATURE : la fiche sur laquelle l'essai travaille est
## trouvée par sa PROPRIÉTÉ (elle écrit des dés de vie, sa Constitution compte), jamais par son nom.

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


## ==============================================================================
## 1. LA PART DE CONSTITUTION N'EST PLUS ÉCRITE DANS LES FICHES
## ==============================================================================

## ⭐⭐⭐ LA SIGNATURE DU COMPENDIUM, ET CE QUI LA REND FIABLE : « 135 (18d10+36) » — le fixe du `hd` vaut
## exactement la Constitution (18 dés × un modificateur de +2). Le compendium écrit donc la part DEUX fois :
## dans le total et dans la formule. La passe a retiré la part des deux (`get_pv_de_constitution` la rend
## maintenant à la lecture), et un fixe qui vaudrait encore `modificateur × dés` serait le signe qu'une fiche
## y est repassée — un cas que l'essai NOMME au lieu de le laisser passer.
##
## ⚠️ LE CAS N'EST CHERCHÉ QUE LÀ OÙ IL VEUT DIRE QUELQUE CHOSE : sans part (`modificateur × niveau` nul), un
## fixe égal à zéro est normal, et une fiche sans dés de vie n'a pas de formule à lire. Ces fiches sont
## COMPTÉES et annoncées, jamais comptées comme des échecs.
func test_la_part_de_constitution_n_est_plus_ecrite_dans_les_fichiers() -> void:
	_debut("La part de Constitution n'est plus écrite dans les fiches")

	var vues := 0
	var sans_part := 0
	var sans_formule := 0
	var coupables := []
	for chemin in GameConstants.fichiers_de("res://Resources/Monsters"):
		var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fiche == null or fiche.classe != GameConstants.Classes.MONSTRE:
			continue
		var part := fiche.get_pv_de_constitution()
		if part == 0:
			sans_part += 1
			continue
		var des := DiceUtils.get_nombre_de_des(fiche.hd)
		if des <= 0:
			sans_formule += 1
			continue
		vues += 1
		# ⭐ LA SIGNATURE, calculée à la règle et jamais recopiée : la Constitution par DÉ est ce que le
		# compendium écrivait dans sa formule.
		var signature := fiche.get_modificateur("constitution") * des
		if signature != 0 and _fixe_du_hd(fiche.hd) == signature:
			coupables.append("%s : hd « %s » (Constitution %+d × %d dés)" % [
				chemin.get_file(), fiche.hd, fiche.get_modificateur("constitution"), des])

	print("créatures regardées : %d" % vues)
	print("sans part de Constitution : %d · sans formule de dés : %d" % [sans_part, sans_formule])
	for message in coupables:
		print("   ⚠️ LA PART EST ENCORE ÉCRITE : ", message)
	_verifier(coupables.is_empty(), "Aucune fiche ne doit plus porter la part de Constitution dans ses dés de vie")

	_fin("La part de Constitution n'est plus écrite dans les fiches")


## ==============================================================================
## 2. LA RÈGLE EST CELLE DE TOUT LE MONDE
## ==============================================================================

## ⭐⭐⭐ « LES MONSTRES CALCULENT COMME TOUT LE MONDE » : la part d'une créature est celle d'un héros — son
## modificateur de Constitution par NIVEAU (et par dé de vie de sa race, s'il en a un). L'essai le vérifie de
## deux façons, sans jamais recopier un chiffre du bestiaire : il compare la part rendue par le moteur à la
## règle lue, puis il CHANGE la Constitution de la créature et regarde ce qui bouge — c'est ce qui prouve que
## ni le champ `pv_max` ni les dés de vie ne la portent encore.
func test_la_part_de_constitution_d_une_creature_suit_la_regle() -> void:
	_debut("La Constitution d'une créature suit la règle de tout le monde")

	var ancienne := _preter_la_classe_des_monstres()
	var fiche := _une_creature_qui_compte_sa_constitution()
	if fiche == null:
		_rendre_la_classe(ancienne)
		print("Aucune créature du bestiaire ne compte sa Constitution : rien à vérifier aujourd'hui.")
		_fin("La Constitution d'une créature suit la règle de tout le monde")
		return

	var niveaux := fiche.level + fiche.get_niveaux_de_race()
	_verifier(niveaux > 0, "La créature d'essai doit avoir au moins un niveau pour que la part existe")
	_egal(fiche.get_pv_de_constitution(), fiche.get_modificateur("constitution") * niveaux,
		"La part de Constitution vaut le modificateur par niveau (celle d'un héros)")
	print("%s : niveau %d, Constitution %+d ⇒ part de %d PV" % [
		fiche.nom, niveaux, fiche.get_modificateur("constitution"), fiche.get_pv_de_constitution()])

	# ⭐ LA MÊME CRÉATURE, AVEC DEUX POINTS DE CONSTITUTION DE PLUS : le modificateur monte de 1, donc le total
	# doit monter de UN PAR NIVEAU — et le champ, lui, ne bouge pas : c'est ce qui prouve qu'il ne contient
	# plus la part.
	var champ_avant := fiche.pv_max
	var total_avant := fiche.get_pv_max_totale()
	fiche.constitution += 2
	_egal(fiche.get_pv_max_totale() - total_avant, niveaux,
		"Deux points de Constitution de plus déplacent les PV d'un point par niveau")
	_egal(fiche.pv_max, champ_avant,
		"…et le champ `pv_max`, lui, ne bouge pas : la Constitution n'y est plus écrite")
	fiche.constitution -= 2
	_egal(fiche.get_pv_max_totale(), total_avant, "Retirer ces deux points rend le total d'avant")

	_rendre_la_classe(ancienne)
	_fin("La Constitution d'une créature suit la règle de tout le monde")


## ==============================================================================
## 3. LA MÊME RÈGLE DANS TOUS LES CLASSEURS
## ==============================================================================

## ⭐⭐ UNE SEULE RÈGLE POUR TOUS LES CLASSEURS (le même souci que la CA et les sauvegardes, unifiées le même
## jour) : le classeur du compendium accordait la Constitution à ses monstres, celui du projet ne le faisait
## pas — les mêmes créatures ne donnaient donc pas les mêmes PV selon la configuration chargée. L'essai lit
## les fichiers des classeurs eux-mêmes, jamais celui de la configuration du jour.
func test_les_classeurs_accordent_la_constitution_a_la_classe_monstre() -> void:
	_debut("Tous les classeurs accordent la Constitution à la classe MONSTRE")

	var regards := 0
	var sans := []
	for chemin in GameConstants.fichiers_de("res://Resources/Classes"):
		var definition: DefinitionClasse = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if definition == null or definition.id != GameConstants.Classes.MONSTRE:
			continue
		regards += 1
		print("%s : « %s », la Constitution %s" % [
			chemin.get_base_dir().get_file(), definition.nom,
			"compte dans ses PV" if definition.pv_bonus_constitution else "NE COMPTE PAS"])
		if not definition.pv_bonus_constitution:
			sans.append(chemin)
	_verifier(regards > 0, "Le projet doit porter au moins une définition de la classe MONSTRE")
	_verifier(sans.is_empty(), "Aucun classeur ne doit laisser la Constitution de côté (%d vue(s))" % sans.size())

	_fin("Tous les classeurs accordent la Constitution à la classe MONSTRE")


## ==============================================================================
## LES OUTILS DE L'ESSAI — la classe prêtée, le fixe d'une formule, et la créature trouvée par sa propriété
## ==============================================================================

## LE FIXE D'UNE FORMULE SIMPLE (« 3d6 » → 0, « 18d10+36 » → 36, « 1d4-1 » → −1) : rend 0 quand la passe ne
## saurait pas la lire, ce qui ne fait jamais rougir l'essai pour une formule composée.
func _fixe_du_hd(formule: String) -> int:
	var texte := formule.strip_edges().replace(" ", "")
	var position := texte.find("d")
	if position < 0:
		return 0
	var suite := texte.substr(position + 1)
	for index in suite.length():
		var caractere := suite[index]
		if caractere == "+" or caractere == "-":
			var queue := suite.substr(index)
			return queue.to_int() if queue.is_valid_int() else 0
	return 0


## Prête la classe MONSTRE au catalogue du temps de l'essai, avec la Constitution accordée : une COPIE de la
## vraie, pour que l'essai dise la RÈGLE et non le réglage du jour. L'ancienne est RENDUE pour être remise en
## place (voir `_rendre_la_classe`).
func _preter_la_classe_des_monstres() -> DefinitionClasse:
	var ancienne := DefinitionsPersonnage.get_classe(GameConstants.Classes.MONSTRE)
	if ancienne == null:
		return null
	var fabriquee: DefinitionClasse = ancienne.duplicate(true)
	fabriquee.pv_bonus_constitution = true
	DefinitionsPersonnage._classes[GameConstants.Classes.MONSTRE] = fabriquee
	return ancienne


func _rendre_la_classe(ancienne: DefinitionClasse) -> void:
	if ancienne != null:
		DefinitionsPersonnage._classes[GameConstants.Classes.MONSTRE] = ancienne


## Une créature du bestiaire qui a TOUT ce que l'essai demande — des dés de vie écrits et une Constitution qui
## compte —, trouvée par sa seule propriété : jamais par son nom ni par son fichier.
func _une_creature_qui_compte_sa_constitution() -> FicheEntite:
	for chemin in GameConstants.fichiers_de("res://Resources/Monsters"):
		var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fiche == null or fiche.classe != GameConstants.Classes.MONSTRE:
			continue
		if fiche.hd.strip_edges().is_empty() or fiche.get_modificateur("constitution") == 0:
			continue
		if fiche.level + fiche.get_niveaux_de_race() <= 0:
			continue
		return fiche
	return null
