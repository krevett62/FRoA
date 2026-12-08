extends Node

## LES ATTAQUES PAR ACTION : combien de coups porte une action « attaquer avec une arme ».
##
## La table vient de la CLASSE (un combattant gagne une attaque supplémentaire en cours de
## carrière, un lanceur en reste à une) et monte avec le niveau, PAR ÉCART — comme les autres
## progressions, pour ne jamais écraser ce qu'un objet ou une fiche de monstre a apporté.
##
## Le nombre de coups est lu par FicheEntite.get_nb_attaques() (jamais moins de 1) et c'est
## combat.gd qui les résout, un par un (executer_salve_arme) : le noyau de ce test est donc le
## COUPLE table + application, la salve elle-même se vérifie sur la scène.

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


## Un personnage créé comme le fait CreationPersonnage : la race d'abord, puis la classe.
func _perso(id_classe: GameConstants.Classes, id_race: GameConstants.Races, nom_perso: String = "Témoin") -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.classe = id_classe
	perso.race = id_race
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	return perso


## ==============================================================================
## 1. LES TABLES D'ATTAQUES
## ==============================================================================

func test_tables_des_attaques() -> void:
	_debut("Les tables d'attaques sont lisibles et ne redescendent jamais")

	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		var precedent := def_classe.get_attaques(1)
		_verifier(precedent >= 1, "%s : aucune attaque au niveau 1" % def_classe.nom)
		for niveau in range(1, DefinitionClasse.NIVEAUX_MAX + 1):
			var valeur := def_classe.get_attaques(niveau)
			_verifier(
				valeur >= precedent,
				"%s : les attaques redescendent au niveau %d (%d après %d)" % [
					def_classe.nom, niveau, valeur, precedent
				]
			)
			_verifier(
				valeur <= 4,
				"%s : %d attaques au niveau %d, c'est beaucoup" % [def_classe.nom, valeur, niveau]
			)
			precedent = valeur

	_fin("Les tables d'attaques sont lisibles et ne redescendent jamais")


## ==============================================================================
## 2. CE QU'UN PERSONNAGE EN A
## ==============================================================================

func test_attaques_du_personnage() -> void:
	_debut("Un combattant gagne une attaque en montant, un lanceur jamais")

	# Niveau 1 : tout le monde frappe une fois.
	var guerrier := _perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, "Brutus")
	_egal(guerrier.get_nb_attaques(), 1, "Un guerrier de niveau 1 frappe une fois")

	# Le guerrier (MARTIAL) gagne sa deuxième attaque en cours de carrière.
	var table := guerrier.get_definition_classe()
	var niveau_deuxieme := 0
	for niveau in range(1, DefinitionClasse.NIVEAUX_MAX + 1):
		if table.get_attaques(niveau) > 1:
			niveau_deuxieme = niveau
			break
	_verifier(niveau_deuxieme > 0, "La table du guerrier finit par donner une deuxième attaque")

	# On monte jusqu'à ce niveau, une montée à la fois.
	while guerrier.level < niveau_deuxieme:
		guerrier.augmenter_niveau()
	_egal(guerrier.level, niveau_deuxieme, "Le guerrier a atteint le niveau %d" % niveau_deuxieme)
	_egal(
		guerrier.get_nb_attaques(), table.get_attaques(niveau_deuxieme),
		"Il frappe désormais %d fois par action" % table.get_attaques(niveau_deuxieme)
	)

	# Un lanceur, lui, en reste là : sa table ne bouge pas.
	var mage := _perso(GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN, "Sylvain")
	var attaques_mage := mage.get_nb_attaques()
	while mage.level < DefinitionClasse.NIVEAUX_MAX:
		mage.augmenter_niveau()
	_egal(mage.get_nb_attaques(), attaques_mage, "Un mage frappe autant au niveau 10 qu'au niveau 1")

	_fin("Un combattant gagne une attaque en montant, un lanceur jamais")


## ==============================================================================
## 3. L'ÉCART : UN BONUS N'EST JAMAIS ÉCRASÉ
## ==============================================================================

func test_attaques_par_ecart() -> void:
	_debut("Une attaque venue d'ailleurs survit à la création et aux montées de niveau")

	# Un monstre à trois griffes : sa fiche le dit, la table de son archétype ne l'efface pas.
	var griffu := FicheEntite.new()
	griffu.nom = "Griffu"
	griffu.classe = GameConstants.Classes.MONSTRE
	griffu.race = GameConstants.Races.MONSTRE
	griffu.nb_attaques = 3
	griffu.appliquer_definition_classe()
	_egal(griffu.get_nb_attaques(), 3, "Un monstre à trois griffes garde ses trois attaques")

	# Un objet qui donne une attaque : la montée de niveau s'ajoute, sans l'écraser.
	var bricoleur := _perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, "Gaston")
	bricoleur.nb_attaques += 1 # l'objet
	var avant := bricoleur.get_nb_attaques()
	while bricoleur.level < DefinitionClasse.NIVEAUX_MAX:
		bricoleur.augmenter_niveau()
	_egal(
		bricoleur.get_nb_attaques(), bricoleur.get_definition_classe().get_attaques(DefinitionClasse.NIVEAUX_MAX) + 1,
		"Au niveau maximum, il porte les attaques de sa classe PLUS celle de son objet"
	)
	_verifier(bricoleur.get_nb_attaques() > avant, "…et il en a gagné en route")

	_fin("Une attaque venue d'ailleurs survit à la création et aux montées de niveau")


## ==============================================================================
## 4. LE PLANCHER
## ==============================================================================

func test_plancher() -> void:
	_debut("On attaque toujours au moins une fois, quoi qu'en dise la fiche")

	var perso := _perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN)
	perso.nb_attaques = 0
	_egal(perso.get_nb_attaques(), 1, "Une fiche à zéro attaque en porte quand même une")
	perso.nb_attaques = -5
	_egal(perso.get_nb_attaques(), 1, "…et une valeur absurde ne fait pas moins")

	_fin("On attaque toujours au moins une fois, quoi qu'en dise la fiche")


## ==============================================================================
## 5. LES ATTAQUES DE BASE D'UNE CRÉATURE
## ==============================================================================

## Une capacité ACTIF minimale au nom donné, marquée ou non comme attaque de base.
func _capacite(nom: String, attaque_de_base: bool = false) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.basic_attack = attaque_de_base
	return cap


## Une créature du compendium telle que l'import 5e la fabrique : une morsure, une griffe et une
## masse marquées comme attaques de base, un sort offensif qui ne l'est pas, et trois coups par tour
## (sa « Multiattack »).
func _pit_fiend() -> FicheEntite:
	var monstre := FicheEntite.new()
	monstre.nom = "Pit fiend"
	monstre.classe = GameConstants.Classes.MONSTRE
	monstre.race = GameConstants.Races.MONSTRE
	monstre.nb_attaques = 3
	monstre.capacites_innées.append(_capacite("Bite", true))
	monstre.capacites_innées.append(_capacite("Claw", true))
	monstre.capacites_innées.append(_capacite("Mace", true))
	monstre.capacites_innées.append(_capacite("Fireball"))
	monstre.appliquer_definition_classe()
	return monstre


## ⭐ LES ATTAQUES DE BASE : les capacités marquées `basic_attack` sont ce dont une créature frappe à
## la place de l'attaque par défaut de sa fiche, et une salve les prend À TOUR DE RÔLE — le pit fiend
## mord, griffe puis frappe à la masse au lieu de répéter trois fois la même attaque.
func test_les_attaques_de_base_d_une_creature() -> void:
	_debut("Une créature qui déclare des attaques de base frappe avec elles, à tour de rôle")

	var pit_fiend := _pit_fiend()
	var attaques := pit_fiend.get_attaques_de_base()

	# Elles sont toutes là, et le sort offensif de la fiche n'en fait pas partie.
	_egal(attaques.size(), 3, "Le pit fiend a ses trois attaques de base")
	var noms: Array[String] = []
	for cap in attaques:
		noms.append(cap.nom)
	noms.sort()
	_egal(noms, ["Bite", "Claw", "Mace"], "Ce sont bien ses trois attaques naturelles")

	# À TOUR DE RÔLE : la salve ne répète pas la même attaque, elle les fait toutes passer.
	_egal(pit_fiend.get_attaque_de_base(0).nom, attaques[0].nom, "Le premier coup est la première annoncée")
	_egal(pit_fiend.get_attaque_de_base(1).nom, attaques[1].nom, "Le deuxième la suivante")
	_egal(pit_fiend.get_attaque_de_base(2).nom, attaques[2].nom, "Le troisième la dernière")
	_egal(pit_fiend.get_attaque_de_base(3).nom, attaques[0].nom, "Le quatrième reprend la première")
	_verifier(
		attaques.size() == pit_fiend.get_nb_attaques(),
		"Sa multiattaque de trois coups tombe sur ses trois attaques"
	)

	# Une capacité PASSIVE marquée n'est pas une attaque : elle ne se lance pas.
	var passive := _capacite("Carapace", true)
	passive.type = GameConstants.TypeCapacite.PASSIF
	pit_fiend.capacites_innées.append(passive)
	_egal(pit_fiend.get_attaques_de_base().size(), 3, "Une attaque passive n'est pas une attaque de base")

	# Sans aucune attaque marquée, il n'y a rien à prendre : l'appelant frappe de l'attaque de sa
	# fiche — c'est le cas des monstres les plus simples.
	var simple := FicheEntite.new()
	simple.nom = "Gobelin"
	simple.capacites_innées.append(_capacite("Coup de poing"))
	_egal(simple.get_attaque_de_base(0), null, "Une créature sans attaque marquée n'en a aucune")
	_egal(simple.get_attaques_de_base().size(), 0, "…et sa liste est vide")

	_fin("Une créature qui déclare des attaques de base frappe avec elles, à tour de rôle")


## ⭐ LA FICHE PEUT EN DÉCIDER : le drapeau d'une capacité est partagé par tout son catalogue — le
## « Attack » du classeur sert soixante-neuf monstres — donc une entrée de la fiche dit le dernier
## mot : vrai pour l'ajouter, FAUX pour la retirer. Même motif que cout_capacites.
func test_l_attaque_de_base_se_surcharge_par_la_fiche() -> void:
	_debut("La fiche peut ajouter ou retirer une attaque de base à une capacité partagée")

	# Le « Attack » du classeur : partagé, non marqué, et pourtant l'attaque de ce monstre-ci.
	var partage := _capacite("Attack")
	var monstre := FicheEntite.new()
	monstre.nom = "Crawler"
	monstre.capacites_innées.append(partage)
	_egal(
		monstre.get_attaques_de_base().size(), 0,
		"Sans rien, une capacité partagée n'est pas une attaque de base"
	)
	monstre.attaque_de_base_capacites[partage.get_identifiant()] = true
	_egal(monstre.get_attaques_de_base().size(), 1, "La fiche qui le dit l'ajoute")
	_egal(monstre.get_attaque_de_base(0), partage, "…et c'est bien ce pouvoir-là qu'elle frappe")

	# Le miroir : une capacité marquée à la source, que CETTE fiche ne compte pas comme telle.
	var marquee := _capacite("Riposte", true)
	var autre := FicheEntite.new()
	autre.nom = "Duelliste"
	autre.capacites_innées.append(marquee)
	_egal(autre.get_attaques_de_base().size(), 1, "Marquée sur la capacité, elle est attaque de base")
	autre.attaque_de_base_capacites[marquee.get_identifiant()] = false
	_egal(autre.get_attaques_de_base().size(), 0, "La fiche qui dit non la retire")
	_egal(autre.get_attaque_de_base(0), null, "…et il ne lui reste rien à frapper")

	# Le témoin : une AUTRE fiche portant la même capacité n'est pas touchée.
	var temoin := FicheEntite.new()
	temoin.nom = "Témoin"
	temoin.capacites_innées.append(marquee)
	_egal(
		temoin.get_attaques_de_base().size(), 1,
		"La surcharge d'une fiche ne touche pas les autres porteurs de la capacité"
	)

	_fin("La fiche peut ajouter ou retirer une attaque de base à une capacité partagée")
