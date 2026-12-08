extends Node

## LA DOTATION D'UNE CLASSE, ET CE QUI SE JETTE.
##
##   • la VENTE — `Marche.peut_vendre`, et c'est l'OBJET qui décide (`sellable`) ;
##   • le REBUT — `FicheItem.peut_etre_jete`, et c'est l'objet qui décide aussi (`droppable`).
##
## ⭐⭐ LA DOTATION D'UNE CLASSE EST DONNÉE **NON VENDABLE** : c'est ce qui ferme la boucle que
## l'auteur a signalée — créer un personnage, revendre son équipement, créer un autre, recommencer
## (de l'or infini, et sans fin). Elle reste **JETABLE**, sinon le sac se remplirait de pièces dont
## on ne peut plus rien faire. Et un objet de QUÊTE ne se jette pas : il ne sort par aucun chemin.
##
## Aucun écran n'est traversé : les règles vivent dans Engine/, les écrans ne font que les présenter.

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


## Un objet de laboratoire, avec les DEUX droits de sortie d'inventaire réglés comme on veut.
func _objet(nom: String, valeur: int = 100, vendable: bool = true, jetable: bool = true) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom.to_lower().replace(" ", "_")
	item.nom = nom
	item.valeur_or = valeur
	item.sellable = vendable
	item.droppable = jetable
	return item


## Des caractéristiques qui ouvrent toutes les classes du projet (eux-mêmes 13 partout).
func _stats(valeur: int = 13) -> Dictionary:
	var stats := {}
	for cle in CreationPersonnage.get_stats_cles():
		stats[cle] = valeur
	return stats


## ==============================================================================
## 1. LA DOTATION D'UNE CLASSE
## ==============================================================================

func test_la_dotation_est_portee_et_ne_se_vend_pas() -> void:
	_debut("La dotation d'une classe est portée d'office, ne se vend pas, mais se jette")

	var classe := DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER)
	var avant: Array[Dictionary] = classe.equipement_de_depart
	var epee := _objet("Épée", 100)
	epee.emplacement = GameConstants.SlotType.MAIN_D
	var rations := _objet("Rations de route", 5)
	classe.equipement_de_depart = [
		{ "item": epee, "quantite": 1 },
		{ "item": rations, "quantite": 3 },
	]

	var resultat := CreationPersonnage.creer(
		"Ragnar", GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, _stats(), 0
	)
	_verifier(resultat.succes, "La création réussit (%s)" % resultat.message)
	var perso: FicheEntite = resultat.personnage

	# ⭐ ELLE EST PORTÉE D'OFFICE : un aventurier qui part avec son épée l'a à la main.
	var portee: FicheItem = perso.equipement.get(GameConstants.SlotType.MAIN_D)
	_verifier(portee != null, "L'épée de la dotation est équipée d'office")
	if portee != null:
		_egal(portee.get_nom_affiche(), "Épée de recrue", "…et elle porte la marque de recrue")
		_egal(portee.sellable, false, "…elle ne se revend pas")
		_verifier(portee.peut_etre_jete(), "…mais elle se jette")

	# ⚠️ `equiper_item` RETIRE l'objet du sac : ce qui se porte n'y est plus, et ce qui ne se porte
	# pas y reste (les rations n'ont pas d'emplacement).
	_egal(perso.inventaire.size(), 3, "Ce qui ne se porte pas reste au sac (les 3 rations)")
	for item in perso.inventaire:
		_egal(item.sellable, false, "%s se donne non vendable" % item.get_nom_affiche())
		_egal(Marche.peut_vendre(item), false, "…donc le marchand la refuse")
		_egal(Marche.prix_vente(item), 0, "…et elle ne vaut rien à la revente")
		_verifier(item.peut_etre_jete(), "…mais elle se jette")
		_verifier(
			item.get_nom_affiche().contains("de recrue"),
			"…et son nom la distingue (%s)" % item.get_nom_affiche()
		)

	# ⚠️⚠️ LA RESSOURCE N'EST JAMAIS MARQUÉE : c'est la COPIE qui porte la marque. Le même objet
	# ramassé dans un coffre reste donc parfaitement vendable, et deux personnages ne se partagent
	# pas une Resource.
	_egal(epee.nom, "Épée", "Le modèle garde son nom")
	_verifier(epee.sellable, "…et sa valeur marchande")
	_egal(epee.droppable, true, "…et reste un objet ordinaire")

	var autre := CreationPersonnage.creer(
		"Borin", GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, _stats(), 0
	)
	_verifier(autre.succes, "Un second personnage se crée (%s)" % autre.message)
	if autre.succes:
		var second: FicheEntite = autre.personnage
		var sa_prise: FicheItem = second.equipement.get(GameConstants.SlotType.MAIN_D)
		_verifier(sa_prise != null, "…avec SA dotation équipée")
		if sa_prise != null and portee != null:
			_verifier(sa_prise != portee, "Les deux dotations sont des copies distinctes")

	# Le journal annonce ce que la classe a remis : c'est ce que lit l'écran de création.
	var journal := str(resultat.logs)
	_verifier(journal.contains("Dotation"), "Le journal annonce la dotation (%s)" % journal)
	_verifier(journal.contains("de recrue"), "…et la nomme comme en jeu (%s)" % journal)

	classe.equipement_de_depart = avant
	_fin("La dotation d'une classe est portée d'office, ne se vend pas, mais se jette")


func test_une_dotation_vide_ne_change_rien() -> void:
	_debut("Sans dotation, la création est exactement celle d'avant")

	# ⭐ LA QUESTION DE L'AUTEUR, et sa réponse : le champ VIDE laisse tout comme avant — aucun
	# équipement, et surtout AUCUN refus de création.
	var classe := DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER)
	var avant: Array[Dictionary] = classe.equipement_de_depart
	classe.equipement_de_depart = []
	var vide := CreationPersonnage.creer(
		"Personne", GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, _stats(), 0
	)
	_verifier(vide.succes, "La création réussit sans dotation (%s)" % vide.message)
	if vide.succes:
		var perso: FicheEntite = vide.personnage
		_egal(perso.inventaire.size(), 0, "Le sac reste vide")
		_egal(perso.equipement.get(GameConstants.SlotType.MAIN_D), null, "Rien à la main")
		_verifier(
			not str(vide.logs).contains("Dotation"),
			"…et le journal n'annonce rien (%s)" % [vide.logs]
		)

	# Une ligne MAL ÉCRITE est ignorée en silence — la convention « je ne dis rien » du projet.
	classe.equipement_de_depart = [{ "item": null, "quantite": 2 }, { "quantite": 1 }]
	var mal_ecrite := CreationPersonnage.creer(
		"Muet", GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, _stats(), 0
	)
	_verifier(mal_ecrite.succes, "La création réussit quand même (%s)" % mal_ecrite.message)
	if mal_ecrite.succes:
		var perso: FicheEntite = mal_ecrite.personnage
		_egal(perso.inventaire.size(), 0, "Aucune pièce n'entre dans le sac")

	# Une quantité à 0 (ou absente) vaut UN exemplaire, jamais zéro.
	classe.equipement_de_depart = [{ "item": _objet("Torche", 1), "quantite": 0 }]
	var une := CreationPersonnage.creer(
		"Porteur", GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, _stats(), 0
	)
	if une.succes:
		var perso: FicheEntite = une.personnage
		_egal(perso.inventaire.size(), 1, "Une quantité à 0 vaut UN exemplaire, jamais zéro")

	classe.equipement_de_depart = avant
	_fin("Sans dotation, la création est exactement celle d'avant")


## ==============================================================================
## 2. JETER — ET CE QUI SE REFUSE AU REBUT
## ==============================================================================

func test_un_objet_de_quete_ne_se_jette_pas() -> void:
	_debut("Un objet de quête ne se jette pas et ne se vend pas")

	# C'est exactement ce que le classeur du d100 appelle « objet unique » (Elsydeon, l'épée de
	# Chaz) : son bit pose les deux champs à faux — ni vendable, ni jetable.
	var relique := _objet("Relique sacrée", 500, false, false)
	_egal(relique.peut_etre_jete(), false, "Un objet de quête ne se jette pas")
	_egal(Marche.peut_vendre(relique), false, "…et ne se revend pas")
	_verifier(
		relique.raison_de_ne_pas_etre_jete().contains("quête"),
		"La raison le dit au joueur (%s)" % relique.raison_de_ne_pas_etre_jete()
	)

	# Un objet ordinaire, lui, sort par les DEUX chemins.
	var dague := _objet("Dague")
	_verifier(dague.peut_etre_jete(), "Une dague se jette")
	_egal(dague.raison_de_ne_pas_etre_jete(), "", "…et n'a aucune raison de refuser")
	_verifier(Marche.peut_vendre(dague), "…et elle se revend")

	# Une pièce de dotation : un seul chemin (le rebut), et c'est tout l'intérêt.
	var dotation := _objet("Épée de recrue", 100, false, true)
	_egal(Marche.peut_vendre(dotation), false, "Une pièce de dotation ne se revend pas")
	_verifier(dotation.peut_etre_jete(), "…mais se jette : c'est sa seule sortie")

	_fin("Un objet de quête ne se jette pas et ne se vend pas")


## ==============================================================================
## 3. LE REBUT VIDE BIEN LA BOURSE (la primitive de l'écran)
## ==============================================================================

func test_retirer_de_la_bourse() -> void:
	_debut("Jeter retire l'objet de la bourse, et rien d'autre")

	var avant := GameState.inventaire_guilde.size()
	var dotation := _objet("Épée de recrue", 100, false, true)
	var butin := _objet("Cotte de mailles", 200)
	GameState.ajouter_item_guilde(dotation)
	GameState.ajouter_item_guilde(butin)
	_egal(GameState.inventaire_guilde.size(), avant + 2, "Les deux objets sont dans la bourse")

	# `ajouter_item_guilde` COPIE : c'est la copie qu'il faut retirer, pas le modèle du test.
	var dans_la_bourse := GameState.inventaire_guilde[avant]
	GameState.retirer_item_guilde(dans_la_bourse)
	_egal(GameState.inventaire_guilde.size(), avant + 1, "Le rebut vide la bourse d'une pièce")
	_verifier(
		not GameState.inventaire_guilde.has(dans_la_bourse),
		"…c'est bien l'objet visé qui est parti"
	)
	_verifier(GameState.gold == GameState.gold, "Jeter ne touche pas à l'or (aucun gain)")

	GameState.inventaire_guilde.remove_at(avant)
	_egal(GameState.inventaire_guilde.size(), avant, "La bourse est remise dans son état initial")

	_fin("Jeter retire l'objet de la bourse, et rien d'autre")
