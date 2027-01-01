extends Node

## Les objets possédés doivent être des EXEMPLAIRES UNIQUES.
##
## Un objet chargé depuis un .tres (Resources/Items/...) est un MODÈLE : tant qu'on ne
## le copie pas, tous ceux qui le reçoivent pointent vers la même Resource. Modifier
## l'objet de l'un modifie alors celui de l'autre (et un objet à charges devient
## imprévisible). FicheItem.creer_copie() et FicheEntite.rendre_objets_uniques()
## règlent ça ; ce fichier verrouille le comportement.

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


## Simule un objet tel qu'il arrive depuis un .tres : une Resource unique, partagée
func _creer_modele() -> FicheItem:
	var item := FicheItem.new()
	item.nom = "Épée courte"
	item.type = GameConstants.TypeItem.ARME
	item.emplacement = GameConstants.SlotType.MAIN_D
	item.effet_value = "1d6"
	item.effet_ability = GameConstants.Abilities.STRENGTH
	item.bonus_classe_armure = 1

	var proprietes: Array[GameConstants.ProprieteArme] = [GameConstants.ProprieteArme.VERSATILE]
	item.proprietes = proprietes
	item.bonus_resistances = { GameConstants.TypeDegats.FEU: 20 }
	return item


func _creer_entite(nom_perso: String) -> FicheEntite:
	var entite := FicheEntite.new()
	entite.nom = nom_perso
	return entite


## ==============================================================================
## 1. DEUX PERSONNAGES NE DOIVENT PAS PARTAGER LE MÊME OBJET
## ==============================================================================

func test_desolidarisation_du_materiel() -> void:
	_debut("Désolidarisation du matériel au chargement")

	var modele := _creer_modele()
	var premier := _creer_entite("Ragnar")
	var second := _creer_entite("Lyra")

	# Sans copie (ce que fait un .tres quand deux fiches le référencent)
	premier.equiper_item(modele)
	second.inventaire.append(modele)
	_verifier(premier.equipement[GameConstants.SlotType.MAIN_D] == modele, "Le premier porte bien le modèle")
	_verifier(second.inventaire[0] == modele, "Le second partage le MÊME objet (le piège)")

	# Après passage par rendre_objets_uniques() : chacun son exemplaire
	premier.rendre_objets_uniques()
	second.rendre_objets_uniques()

	var arme_premier: FicheItem = premier.equipement[GameConstants.SlotType.MAIN_D]
	var arme_second: FicheItem = second.inventaire[0]
	_verifier(arme_premier != modele, "L'objet porté n'est plus le modèle")
	_verifier(arme_second != modele, "L'objet rangé n'est plus le modèle")
	_verifier(arme_premier != arme_second, "Les deux personnages ne partagent plus d'objet")
	_verifier(premier.equipement[GameConstants.SlotType.MAIN_D] == arme_premier, "L'équipement du premier pointe sur l'exemplaire")

	# Modifier l'un ne touche pas l'autre
	arme_premier.nom = "Épée courte de Ragnar"
	arme_premier.bonus_classe_armure = 5
	_egal(arme_second.nom, "Épée courte", "Le nom de l'autre exemplaire ne bouge pas")
	_egal(arme_second.bonus_classe_armure, 1, "Le bonus de l'autre exemplaire ne bouge pas")
	_egal(second.get_stat_totale("classe_armure"), second.classe_armure, "Un objet rangé dans le sac n'apporte aucun bonus")
	_egal(premier.get_stat_totale("classe_armure"), premier.classe_armure + 5, "L'objet porté par Ragnar reste le sien")

	# L'exemplaire garde tout ce que décrivait le modèle
	_egal(arme_second.get_degats_texte(), "1d6 + FOR", "Les dégâts du modèle sont conservés")
	_egal(arme_second.proprietes.size(), 1, "Les propriétés du modèle sont conservées")
	_egal(arme_second.bonus_resistances[GameConstants.TypeDegats.FEU], 20, "Les résistances du modèle sont conservées")

	_fin("Désolidarisation du matériel au chargement")


func test_creer_copie_independante() -> void:
	_debut("Copie indépendante (dictionnaires et tableaux)")

	var modele := _creer_modele()
	var copie := modele.creer_copie()

	_verifier(copie != modele, "La copie est un objet distinct")
	_egal(copie.nom, "Épée courte", "La copie reprend le nom")
	_egal(copie.get_degats_texte(), "1d6 + FOR", "La copie reprend les dégâts")

	copie.nom = "Épée courte +1"
	copie.bonus_resistances[GameConstants.TypeDegats.FEU] = 50
	copie.proprietes.clear()

	_egal(modele.nom, "Épée courte", "Le nom du modèle est intact")
	_egal(modele.bonus_resistances[GameConstants.TypeDegats.FEU], 20, "Le dictionnaire du modèle est intact")
	_egal(modele.proprietes.size(), 1, "Le tableau de propriétés du modèle est intact")

	_fin("Copie indépendante (dictionnaires et tableaux)")


## ==============================================================================
## 2. LE BUTIN EST DÉJÀ UN EXEMPLAIRE UNIQUE (coffre de guilde)
## ==============================================================================

func test_butin_copie_propre() -> void:
	_debut("Le butin du coffre est une copie propre")

	var modele := _creer_modele()
	var nb_avant := GameState.inventaire_guilde.size()

	GameState.ajouter_item_guilde(modele)

	_egal(GameState.inventaire_guilde.size(), nb_avant + 1, "L'objet entre dans le coffre")
	var butin: FicheItem = GameState.inventaire_guilde.back()
	_verifier(butin != modele, "Le coffre garde une copie, pas le modèle")
	butin.est_identifie = false
	butin.nom = "Épée inconnue"
	_verifier(modele.est_identifie, "Identifier le butin ne touche pas le modèle")

	# Le test ne doit rien laisser traîner dans le coffre de la guilde
	GameState.inventaire_guilde.remove_at(GameState.inventaire_guilde.size() - 1)
	_egal(GameState.inventaire_guilde.size(), nb_avant, "Le coffre est remis dans son état initial")

	_fin("Le butin du coffre est une copie propre")


## ==============================================================================
## 3. UN EXEMPLAIRE NAÎT AVEC SA RÉSERVE TIRÉE
## ==============================================================================

## ⭐⭐⭐ TOUT OBJET QUI ENTRE EN JEU PASSE PAR UNE COPIE (artisanat, coffre de guilde, création de
## personnage, butin de voyage…), SAUF qu'aucun de ces chemins ne tirait la réserve : elle n'était tirée
## qu'au CHARGEMENT d'une partie (`rendre_objets_uniques`). Un bâton acheté, fabriqué ou ramassé arrivait
## donc avec « 0 / 0 charges », c'est-à-dire inutilisable — alors que le même bâton, dans un roster,
## marchait. Le tirage appartient à la NAISSANCE de l'exemplaire : c'est `creer_copie()`.
func test_l_exemplaire_nait_avec_sa_reserve() -> void:
	_debut("Un exemplaire naît avec sa réserve tirée, où qu'il vienne")

	var modele := FicheItem.new()
	modele.nom = "Bâton d'essai"
	modele.emplacement = GameConstants.SlotType.MAIN_D
	modele.charges_max = "10"
	modele.daily_recharge = "0"
	modele.detruire_si_vide = 0
	var pouvoir := FicheCapacite.new()
	pouvoir.nom = "Éclair"
	modele.capacites_octroyees.append(pouvoir)
	modele.power_use.append("0")
	modele.power_charge_cost.append("2")

	# LE MODÈLE reste une DÉCLARATION : rien de tiré tant que personne ne le possède.
	_egal(modele.charges_plafond, 0, "Un modèle n'a pas encore tiré sa réserve")
	_egal(modele.charges_actuelles, 0, "…ni rien dépensé")

	var exemplaire := modele.creer_copie()
	_egal(exemplaire.charges_plafond, 10, "L'exemplaire, lui, naît avec ses dix charges")
	_egal(exemplaire.charges_actuelles, 10, "…et sa réserve est pleine")
	_egal(modele.charges_plafond, 0, "Le modèle n'a pas été touché par la naissance de la copie")

	# Et deux exemplaires du même modèle ne partagent rien.
	var autre := modele.creer_copie()
	exemplaire.charges_actuelles = 3
	_egal(autre.charges_actuelles, 10, "Le voisin garde la sienne : deux bâtons, deux réserves")

	# ⭐ MÊME CHOSE POUR LA FICHE QUI L'ACCUEILLE (le chemin d'un objet ramassé ou fabriqué) : c'est
	# `creer_copie` qui passe, et il n'y a donc rien de plus à faire dans les écrans.
	var porteur := _creer_entite("Porteur")
	porteur.inventaire.append(modele.creer_copie())
	_egal(porteur.inventaire[0].charges_actuelles, 10, "L'objet qui arrive au sac est prêt à servir")

	_fin("Un exemplaire naît avec sa réserve tirée, où qu'il vienne")
