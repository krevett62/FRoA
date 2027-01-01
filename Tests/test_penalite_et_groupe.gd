extends Node

## ⭐⭐⭐ LA PÉNALITÉ D'ARMURE ET LE GROUPE DE CLASSES (demande de l'auteur, 7 déc. 2026) :
##   • « un paramètre nommé penalite_armure (défaut à 0 comme ça rien ne change aux items actuels), cette
##     valeur se retranche aux tests de compétence utilisant la dextérité (acrobaties, discrétion,
##     crochetage/désamorçage) » ;
##   • « un autre paramètre nommé restriction_groupe où tu ajouteras un enum {ALL, ARCANE, DIVINE, MARTIAL,
##     EXPERT, SIMPLE, LIGHT, MEDIUM, HEAVY}, défaut sur ALL […] on associe chaque valeur de cette enum à un
##     array de classes […] on garde évidemment en plus du système de restriction actuelle ».
##
## ⚠️⚠️ AUCUN NOM DE COMPÉTENCE N'EST RECOPIÉ ICI : le test balaie le CATALOGUE (GameConstants.COMPETENCES) et
## demande à la même fonction qui répond en jeu si la compétence se joue sur la Dextérité. Une compétence
## ajoutée demain, ou déplacée d'une caractéristique à une autre, est donc éprouvée toute seule — écrire
## « acrobaties, discrétion, crochetage » ici serait périmé au premier réglage.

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


## Un membre de test. La Dextérité et la Sagesse sont posées pour que les bonus soient lisibles.
func _membre(nom_membre: String, classe: GameConstants.Classes) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_membre
	perso.pv_max = 30
	perso.pv_actuels = 30
	perso.classe = classe
	perso.race = GameConstants.Races.HUMAIN
	perso.dexterite = 14
	perso.constitution = 12
	perso.sagesse = 14
	return perso


## Une armure de test : c'est le test qui MONTE ses objets, jamais le catalogue de l'auteur.
func _piece(nom_item: String, penalite: int,
		groupe: GameConstants.GroupeRestriction = GameConstants.GroupeRestriction.ALL) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom_item.to_lower().replace(" ", "_")
	item.nom = nom_item
	item.emplacement = GameConstants.SlotType.TORSE
	item.penalite_armure = penalite
	item.restriction_groupe = groupe
	return item


## ==============================================================================
## 1. LE DÉFAUT NE CHANGE RIEN
## ==============================================================================

func test_le_defaut_ne_change_rien() -> void:
	_debut("À zéro et all, un objet se comporte exactement comme avant")
	var item := FicheItem.new()
	item.nom = "Objet d'avant"
	_egal(item.penalite_armure, 0, "La pénalité d'armure part à zéro")
	_egal(
		item.restriction_groupe,
		GameConstants.GroupeRestriction.ALL,
		"Le groupe part sur ALL"
	)
	_egal(item.get_penalite_texte(), "", "Un objet qui ne gêne personne ne dit rien")
	_egal(item.get_restrictions_texte(), "", "…et ne restreint personne (comme avant)")

	var membre := _membre("Guerrier1", GameConstants.Classes.GUERRIER)
	_egal(membre.get_penalite_armure(), 0, "Un personnage nu n'a aucune pénalité")
	_egal(item.raison_de_ne_pas_porter(membre), "", "Et l'objet d'avant est porté par tout le monde")

	# ⭐ ALL laisse passer TOUTES les classes de l'énuméré — la question se pose pour chacune.
	for valeur in GameConstants.Classes.values():
		_verifier(
			GameConstants.groupe_autorise_classe(GameConstants.GroupeRestriction.ALL, valeur as GameConstants.Classes),
			"ALL laisse passer « %s »" % GameConstants.get_nom_classe(valeur as GameConstants.Classes)
		)

	_fin("À zéro et all, un objet se comporte exactement comme avant")


## ==============================================================================
## 2. LA PÉNALITÉ NE TOUCHE QUE LA DEXTÉRITÉ
## ==============================================================================

func test_la_penalite_ne_touche_que_la_dexterite() -> void:
	_debut("La pénalité d'armure ne retranche que les compétences de Dextérité")
	var nu := _membre("Nu", GameConstants.Classes.GUERRIER)
	var porte := _membre("Porteur", GameConstants.Classes.GUERRIER)
	var penalite := 2
	porte.equipement[GameConstants.SlotType.TORSE] = _piece("Cotte de mailles", penalite)

	_egal(porte.get_penalite_armure(), penalite, "La pénalité portée est celle de l'armure")
	var piece := porte.equipement[GameConstants.SlotType.TORSE] as FicheItem
	_egal(
		piece.get_penalite_texte() if piece != null else "?",
		"Pénalité d'armure %s" % GameConstants.formater_modificateur(-penalite),
		"…et l'objet le dit lui-même (« %s »)" % (piece.get_penalite_texte() if piece != null else "?")
	)

	# ⭐ LE CATALOGUE RÉPOND : pour CHAQUE compétence connue, la pénalité est celle qu'annonce la
	# caractéristique — jamais une liste écrite ici.
	for fiche_competence in Competences.get_toutes(int(GameState.systeme_de_regles)):
		var id := fiche_competence.id
		var de_dexterite: bool = (fiche_competence.caracteristique == GameConstants.STAT_DE_DEXTERITE)
		_egal(
			porte.get_penalite_competence(id),
			penalite if de_dexterite else 0,
			"« %s » (%s) : pénalité %s" % [
				id, fiche_competence.caracteristique, "appliquée" if de_dexterite else "nulle"
			]
		)
		# Et le bonus de compétence recule d'autant — c'est ce que lit le moteur pour juger.
		_egal(
			porte.get_bonus_competence(id),
			nu.get_bonus_competence(id) - (penalite if de_dexterite else 0),
			"« %s » : le bonus rendu tient compte de la pénalité" % id
		)

	# ⭐ LE SCORE PASSIF STABLE perd exactement la pénalité, et le jet passif du moteur aussi.
	var regles := GameState.get_regles()
	_egal(
		regles.get_score_competence(porte, "crochetage"),
		regles.get_score_competence(nu, "crochetage") - penalite,
		"Le score passif perd exactement la pénalité (%d -> %d)" % [
			regles.get_score_competence(nu, "crochetage"),
			regles.get_score_competence(porte, "crochetage")
		]
	)
	var avec := regles.resoudre_competence(porte, "crochetage", 15, true)
	print("avec l'armure : ", avec.detail)
	_egal(
		avec.bonus, porte.get_bonus_competence("crochetage"),
		"Le jet passif porte le bonus réduit par la pénalité"
	)
	_verifier(avec.detail.contains("-"), "Le détail MONTRE le malus : %s" % avec.detail)

	_fin("La pénalité d'armure ne retranche que les compétences de Dextérité")


## ==============================================================================
## 3. SEUL L'ÉQUIPÉ COMPTE
## ==============================================================================

func test_seul_l_equipe_compte() -> void:
	_debut("Ce qu'on a dans le sac ne gêne pas")
	var membre := _membre("Porteur", GameConstants.Classes.GUERRIER)
	var dans_le_sac := _piece("Cotte dans le sac", 3)
	membre.inventaire.append(dans_le_sac)
	_egal(membre.get_penalite_armure(), 0, "Un objet rangé n'impose rien")

	# Le même objet, porté : là, il gêne.
	membre.equipement[GameConstants.SlotType.TORSE] = dans_le_sac
	_egal(membre.get_penalite_armure(), 3, "Porté, il gêne")

	# Plusieurs pièces : les pénalités s'ADDITIONNENT (une cotte et un bouclier, par exemple).
	# ⚠️ L'autre emplacement se DÉDUIT de l'énuméré — le test n'a pas à connaître les noms d'emplacements.
	for valeur in GameConstants.SlotType.values():
		var autre := valeur as GameConstants.SlotType
		if autre != GameConstants.SlotType.TORSE:
			membre.equipement[autre] = _piece("Bouclier lourd", 1)
			break
	_egal(membre.get_penalite_armure(), 4, "Deux pièces gênantes gênent deux fois")

	_fin("Ce qu'on a dans le sac ne gêne pas")


## ==============================================================================
## 4. LE GROUPE DE CLASSES
## ==============================================================================

func test_le_groupe_filtre_les_classes() -> void:
	_debut("Un groupe n'ouvre l'objet qu'aux classes qu'il contient")
	var epee := _piece("Épée de guerre", 0, GameConstants.GroupeRestriction.MARTIAL)

	# ⭐ L'ATTENDU SE LIT DANS LA TABLE DE L'AUTEUR (GameConstants.GROUPES_DE_CLASSES), jamais recopié : si
	# un groupe gagne ou perd une classe, ce test suit tout seul.
	var dedans: Array = GameConstants.get_classes_du_groupe(GameConstants.GroupeRestriction.MARTIAL)
	_verifier(not dedans.is_empty(), "Le groupe MARTIAL contient des classes")
	for classe in dedans:
		var qui := _membre("Test", classe as GameConstants.Classes)
		_egal(
			epee.raison_de_ne_pas_porter(qui),
			"",
			"« %s » peut porter l'objet" % GameConstants.get_nom_classe(classe as GameConstants.Classes)
		)

	# Et une classe HORS du groupe est refusée, avec sa raison.
	var dehors: GameConstants.Classes = GameConstants.Classes.ALL
	for valeur in GameConstants.Classes.values():
		var candidate := valeur as GameConstants.Classes
		if not dedans.has(candidate) and candidate != GameConstants.Classes.ALL:
			dehors = candidate
			break
	if dehors != GameConstants.Classes.ALL:
		var refuse := _membre("Refusé", dehors)
		var raison: String = epee.raison_de_ne_pas_porter(refuse)
		_verifier(
			not raison.is_empty(),
			"« %s » ne peut pas porter l'objet, et le moteur le DIT" % GameConstants.get_nom_classe(dehors)
		)
		print("  refus : ", raison)

	# Le texte de l'objet nomme le groupe : c'est ce que l'info-bulle montrera.
	_egal(
		epee.get_restrictions_texte(),
		GameConstants.get_nom_groupe(GameConstants.GroupeRestriction.MARTIAL),
		"L'objet dit à quel groupe il est réservé"
	)

	_fin("Un groupe n'ouvre l'objet qu'aux classes qu'il contient")


## ==============================================================================
## 4 bis. LE PORT D'UN OBJET PASSE PAR LA RÈGLE, ET PAR ELLE SEULE
## ==============================================================================

## ⭐⭐⭐ ÉQUIPER DOIT APPLIQUER `raison_de_ne_pas_porter` (demande de l'auteur, 10 déc. 2026) : c'est la
## règle qui regarde le groupe, la liste de classes, la race, l'alignement ET les prérequis de
## caractéristiques, et c'est aussi celle qu'un écran interroge pour dire ce qu'un personnage peut porter.
## ⚠️ La règle était écrite DEUX FOIS : `equiper_item` appelait une version courte, qui ignorait le groupe
## et les prérequis — un objet réservé aux lanceurs, ou demandant Force 15, s'équipait donc quand même.
## ⚠️ L'attendu se LIT (le groupe se demande à `get_classes_du_groupe`) : aucune classe n'est nommée ici.
func test_le_port_d_un_objet_passe_par_la_meme_regle() -> void:
	_debut("Ce qu'un objet refuse, l'équiper refuse aussi — et le dit pareil")

	var dedans: Array = GameConstants.get_classes_du_groupe(GameConstants.GroupeRestriction.MARTIAL)
	var dehors: GameConstants.Classes = GameConstants.Classes.ALL
	for valeur in GameConstants.Classes.values():
		var candidate := valeur as GameConstants.Classes
		if candidate != GameConstants.Classes.ALL and not dedans.has(candidate):
			dehors = candidate
			break
	if dehors == GameConstants.Classes.ALL:
		_fin("Ce qu'un objet refuse, l'équiper refuse aussi — et le dit pareil")
		return

	# 1. LE GROUPE : un objet martial sur un personnage d'un autre métier.
	var epee := _piece("Épée de guerre", 0, GameConstants.GroupeRestriction.MARTIAL)
	var refuse := _membre("Refusé", dehors)
	var raison: String = epee.raison_de_ne_pas_porter(refuse)
	_verifier(not raison.is_empty(), "La règle refuse « %s »" % GameConstants.get_nom_classe(dehors))
	print("  refus : ", raison)

	var essai: Dictionary = refuse.equiper_item(epee)
	_egal(essai.get("succes"), false, "L'équiper refuse le même personnage")
	_egal(essai.get("message"), raison, "…et il dit EXACTEMENT ce que dit la règle")
	_verifier(
		refuse.equipement.get(GameConstants.SlotType.TORSE) == null,
		"Rien n'a été monté sur la fiche (le refus ne laisse pas de trace)"
	)

	# 2. LES PRÉREQUIS DE CARACTÉRISTIQUES : c'est le second morceau que la version courte ignorait — il se
	# lit sur la FICHE du porteur, pas dans une table de classes.
	var harnois := _piece("Harnois", 0)
	harnois.stats_requirements = [30, 0, 0, 0, 0, 0, 0]
	var faible := _membre("Faible", GameConstants.Classes.ALL)
	faible.force = 10
	var raison_force: String = harnois.raison_de_ne_pas_porter(faible)
	_verifier(not raison_force.is_empty(), "Un prérequis de caractéristique manquant refuse le port")
	print("  refus : ", raison_force)

	var essai_force: Dictionary = faible.equiper_item(harnois)
	_egal(essai_force.get("succes"), false, "L'équiper refuse aussi un prérequis manquant")
	_egal(essai_force.get("message"), raison_force, "…avec la phrase de la règle")
	_verifier(
		faible.equipement.get(GameConstants.SlotType.TORSE) == null,
		"…et rien n'est monté non plus"
	)

	# 3. ET LE PORT LÉGITIME PASSE TOUJOURS : la règle complète ne doit pas fermer ce qu'elle ouvrait.
	var fort := _membre("Fort", GameConstants.Classes.ALL)
	fort.force = 30
	_egal(harnois.raison_de_ne_pas_porter(fort), "", "Avec la Force demandée, la règle ne dit rien")
	var porte: Dictionary = fort.equiper_item(harnois)
	_egal(porte.get("succes"), true, "…et l'équiper passe")
	_verifier(
		fort.equipement.get(GameConstants.SlotType.TORSE) == harnois,
		"…l'objet est bien monté sur la fiche"
	)

	_fin("Ce qu'un objet refuse, l'équiper refuse aussi — et le dit pareil")


## ⭐ LE SEPTIÈME PRÉREQUIS : `stats_requirements[6]` est le NIVEAU du porteur (voir
## `FicheItem._premier_pre_requis_manquant`), et il se vérifie comme les six caractéristiques.
func test_le_niveau_est_un_pre_requis() -> void:
	_debut("Le septième prérequis est le NIVEAU du porteur")

	var piece := _piece("Relique d'essai", 0)
	var porteur := _membre("Apprenti", GameConstants.Classes.ALL)
	var niveau_demande := porteur.level + 2
	piece.stats_requirements = [0, 0, 0, 0, 0, 0, niveau_demande]
	var raison: String = piece.raison_de_ne_pas_porter(porteur)
	_verifier(not raison.is_empty(), "Trop bas en niveau, l'objet refuse le porteur")
	var essai: Dictionary = porteur.equiper_item(piece)
	_egal(essai.get("succes"), false, "…et l'équiper obéit à la même règle")

	porteur.level = niveau_demande
	_egal(piece.raison_de_ne_pas_porter(porteur), "", "Au niveau demandé, la règle se tait")
	_egal(porteur.equiper_item(piece).get("succes"), true, "…et le port passe")

	_fin("Le septième prérequis est le NIVEAU du porteur")


## ==============================================================================
## 5. GROUPE + LISTE DE CLASSES : LES DEUX S'APPLIQUENT
## ==============================================================================

func test_le_groupe_s_ajoute_a_la_liste_des_classes() -> void:
	_debut("Le groupe s'AJOUTE à la liste de classes (les deux doivent passer)")
	var relique := _piece("Relique", 0, GameConstants.GroupeRestriction.ARCANE)
	var arcane: Array = GameConstants.get_classes_du_groupe(GameConstants.GroupeRestriction.ARCANE)
	if arcane.is_empty():
		_fin("Le groupe s'AJOUTE à la liste de classes (les deux doivent passer)")
		return

	# ⭐ LA LISTE ÉCRITE NE PEUT QU'EN RETIRER, jamais en ajouter : on garde la MOITIÉ du groupe.
	var moitie := int(maxi(1, arcane.size() / 2))
	var ecrites: Array[GameConstants.Classes] = []
	for index in range(moitie):
		ecrites.append(arcane[index] as GameConstants.Classes)
	relique.classes_autorisees = ecrites
	print("groupe ARCANE : %d classe(s) ; liste écrite : %d" % [arcane.size(), ecrites.size()])

	var effectives: Array[GameConstants.Classes] = relique.get_classes_autorisees_effectives()
	_egal(effectives.size(), ecrites.size(), "L'intersection ne garde que la liste écrite")
	for classe in ecrites:
		_egal(
			relique.raison_de_ne_pas_porter(_membre("Test", classe as GameConstants.Classes)),
			"",
			"« %s » est dans les deux : autorisé" % GameConstants.get_nom_classe(classe as GameConstants.Classes)
		)

	# ⚠️ Une classe du GROUPE mais PAS de la liste écrite est refusée : c'est l'intersection, pas l'union.
	var hors_liste: GameConstants.Classes = GameConstants.Classes.ALL
	for classe in arcane:
		var candidate := classe as GameConstants.Classes
		if not ecrites.has(candidate):
			hors_liste = candidate
			break
	if hors_liste != GameConstants.Classes.ALL:
		_verifier(
			not relique.raison_de_ne_pas_porter(_membre("Test", hors_liste)).is_empty(),
			"« %s » est dans le groupe mais pas dans la liste : refusée" % GameConstants.get_nom_classe(hors_liste)
		)

	# Un groupe ALL laisse la liste écrite décider seule — le comportement d'avant, exactement.
	var normal := _piece("Objet normal", 0)
	normal.classes_autorisees = ecrites
	_egal(
		normal.get_classes_autorisees_effectives(),
		ecrites,
		"Avec ALL, la liste écrite est rendue telle quelle"
	)

	_fin("Le groupe s'AJOUTE à la liste de classes (les deux doivent passer)")


## ==============================================================================
## 6. LA TABLE DES GROUPES EST COHÉRENTE
## ==============================================================================

## ⚠️ Ce test parle de la TABLE de l'auteur, pas d'une règle de jeu : la table est un RÉGLAGE.
## Il vérifie donc ce qui doit être vrai quel que soit le réglage — ALL reste vide, chaque groupe est nommé,
## et le LECTEUR (groupe_autorise_classe) dit exactement ce que dit la table.
## ⭐ En revanche, il NE fait PAS échouer les recoupements : une classe dans deux groupes, c'est NORMAL et
## voulu (le Paladin est divin ET martial, le Clerc divin ET léger) — c'est même l'intérêt des groupes.
## Ces recoupements sont MESURÉS et affichés, pour que l'auteur les voie d'un coup d'œil.
func test_la_table_des_groupes_est_coherente() -> void:
	_debut("La table des groupes est cohérente")
	_egal(
		(GameConstants.GROUPES_DE_CLASSES.get(GameConstants.GroupeRestriction.ALL, [] as Array) as Array).size(),
		0,
		"ALL ne liste personne : c'est « tout le monde », et une liste ici le contredirait"
	)

	var groupes_de_metier: Array[GameConstants.GroupeRestriction] = [
		GameConstants.GroupeRestriction.ARCANE,
		GameConstants.GroupeRestriction.DIVINE,
		GameConstants.GroupeRestriction.MARTIAL,
		GameConstants.GroupeRestriction.EXPERT,
	]
	var appartenances := {}
	for groupe in GameConstants.GroupeRestriction.values():
		var id := groupe as GameConstants.GroupeRestriction
		var nom := GameConstants.get_nom_groupe(id)
		_verifier(not nom.is_empty(), "Le groupe %d a un nom" % int(id))
		# ⚠️ On interroge le LECTEUR, pas la table brute : les six groupes croisés (MARTIAL_ARCANE…) n'ont pas
		# d'entrée écrite, ils se déduisent de leurs deux groupes.
		var classes: Array = GameConstants.get_classes_du_groupe(id)
		print("  %-22s %2d classe(s)" % [nom, classes.size()])

		# ⭐ LE LECTEUR DOIT DIRE LA MÊME CHOSE QUE LA TABLE, pour CHAQUE classe de l'énuméré.
		for valeur in GameConstants.Classes.values():
			var classe := valeur as GameConstants.Classes
			var attendu := classes.is_empty() or classes.has(classe)
			_egal(
				GameConstants.groupe_autorise_classe(id, classe),
				attendu,
				"%s × %s : la table et le lecteur doivent s'accorder" % [
					nom, GameConstants.get_nom_classe(classe)
				]
			)
			if attendu and not classes.is_empty() and groupes_de_metier.has(id):
				appartenances[classe] = (appartenances.get(classe, [] as Array) as Array) + [nom]

	var hybrides := PackedStringArray()
	for classe in appartenances:
		var noms: Array = appartenances[classe]
		if noms.size() > 1:
			hybrides.append("%s (%s)" % [
				GameConstants.get_nom_classe(classe as GameConstants.Classes), ", ".join(noms)
			])
	print("  classes de plusieurs métiers (normal, c'est un réglage) : %s" % [
		"aucune" if hybrides.is_empty() else ", ".join(hybrides)
	])

	# ⭐⭐⭐ LES GROUPES CROISÉS SE DÉDUISENT DE LEURS MORCEAUX : « MARTIAL_EXPERT_DIVINE » dit « les trois à la
	# fois ». ⚠️ Un groupe croisé écrit à la main peut en oublier un — c'est arrivé (EXPERT écrit deux fois,
	# DIVINE absent), et un groupe entier ne servait alors à rien. L'attendu se CALCULE donc à partir des
	# trois groupes, il ne se recopie pas.
	var morceaux: Array[GameConstants.GroupeRestriction] = [
		GameConstants.GroupeRestriction.MARTIAL,
		GameConstants.GroupeRestriction.EXPERT,
		GameConstants.GroupeRestriction.DIVINE,
	]
	var attendues := {}
	for morceau in morceaux:
		for classe in GameConstants.get_classes_du_groupe(morceau):
			attendues[classe] = true

	var croise: Array = GameConstants.get_classes_du_groupe(
		GameConstants.GroupeRestriction.MARTIAL_EXPERT_DIVINE
	)
	print("  groupe croisé des trois : %d classe(s), attendu au moins %d" % [croise.size(), attendues.size()])
	for classe in attendues:
		_verifier(
			croise.has(classe),
			"Le groupe croisé des trois contient « %s »" % GameConstants.get_nom_classe(
				classe as GameConstants.Classes
			)
		)

	_fin("La table des groupes est cohérente")
