class_name ServicesDuTemple
extends RefCounted

## Les sacrements du temple : ce qu'un prêtre rend contre de l'or.
##
## Aucune présentation ici : l'écran (`Scenes/Hub/temple_screen.gd`) lit le catalogue, affiche et débite l'or, comme
## l'auberge avec `Repos`. Les sacrements sont des FICHIERS `FicheSacrement` du dossier déclaré par la partie
## (`ConfigurationPartie.dossier_sacrements`, vide = `Resources/Sacrements`) : un lieu peut restreindre la liste et
## majorer les prix (`FicheSite.majoration_prix_temple`, 1.5 = 50 % plus cher).
##
## Le prix se demande TOUJOURS pour quelqu'un (`cout_pour`) : la résurrection, le miracle et la réparation du drain
## sont par niveau du personnage.
##
## Les durées sont en heures de jeu et c'est l'horloge de la partie (`GameState.temps`) qui les compte : chaque
## avancée de temps appelle `FicheEntite.avancer_le_temps`, et l'état s'efface à l'échéance. Le temps de ville
## passe donc avant le décompte en tours de combat, que ces états ne consomment pas.

## Le dossier par défaut du projet, quand la configuration de partie n'en déclare pas.
const DOSSIER: String = "res://Resources/Sacrements"

## Les catalogues déjà lus, par dossier : relire le disque à chaque bouton serait inutile.
static var _cache_par_dossier: Dictionary = {}


## Le dossier des sacrements lu par cette partie.
static func get_dossier() -> String:
	var dossier := ConfigurationPartie.get_active().dossier_sacrements.strip_edges()
	return dossier if not dossier.is_empty() else DOSSIER


## À appeler après avoir écrit ou modifié un sacrement (l'éditeur) : le prochain accès relira le disque.
static func vider_le_cache() -> void:
	_cache_par_dossier.clear()


static func _charger() -> Array[FicheSacrement]:
	var dossier := get_dossier()
	if _cache_par_dossier.has(dossier):
		return _cache_par_dossier[dossier]
	var liste: Array[FicheSacrement] = []
	for chemin in GameConstants.fichiers_de(dossier):
		var service := load(chemin) as FicheSacrement
		if service == null:
			push_warning("Sacrement illisible : %s" % chemin)
			continue
		liste.append(service)
	liste.sort_custom(func(a: FicheSacrement, b: FicheSacrement) -> bool:
		if a.ordre != b.ordre:
			return a.ordre < b.ordre
		return a.id < b.id
	)
	_cache_par_dossier[dossier] = liste
	return liste


## Le catalogue, dans l'ordre déclaré (ou alphabétique à ordre égal). L'écran le parcourt pour construire ses
## boutons ; les textes se demandent à la fiche (`get_nom_affiche`, etc.).
static func get_services() -> Array[FicheSacrement]:
	var copie: Array[FicheSacrement] = []
	copie.assign(_charger())
	return copie


## Un service par son identifiant (null s'il n'existe pas).
static func get_service(id: String) -> FicheSacrement:
	if id.is_empty():
		return null
	for service in _charger():
		if service.id == id:
			return service
	return null


## Le prix pour ce fidèle-là : par niveau pour la résurrection, le miracle et le drain, fixe pour le reste — et
## majoré par le lieu, comme à l'auberge (voir FicheSite.majoration_prix_temple).
##
## La majoration s'applique APRÈS la multiplication par le niveau : elle porte sur le prix annoncé. Le prix
## rendu est un entier, arrondi une seule fois, à la fin.
static func cout_pour(id: String, perso: FicheEntite, majoration: float = 1.0) -> int:
	var service := get_service(id)
	if service == null:
		return 0
	var cout := service.cout
	if service.par_niveau:
		# Un personnage de niveau 1 paie le prix de base : `maxi` protège d'un niveau à zéro.
		cout *= maxi(1, perso.level if perso != null else 1)
	return maxi(0, roundi(cout * maxf(0.0, majoration)))


## Le prix écrit comme on l'annonce : « 50 po », ou « 1 500 po (500 × niveau 3) ».
static func get_texte_cout(id: String, perso: FicheEntite, majoration: float = 1.0) -> String:
	var service := get_service(id)
	if service == null:
		return ""
	var cout := cout_pour(id, perso, majoration)
	if service.par_niveau:
		return Traduction.texte("TEMPLE_TEXTE_COUT_TEXT_PO_NIVEAU") % [
			cout, service.cout, maxi(1, perso.level) if perso != null else 1
		]
	return Traduction.texte("REPOS_TEXTE_COUT_TEXT_NB_PERSONNAGES") % cout


## Le sacrement a-t-il quelque chose à faire pour lui ? C'est ce qui décide si l'on encaisse.
##
## `objet` n'est là que pour l'identification, le seul sacrement qui porte sur une chose et non sur le fidèle :
## les autres appelants ne le passent pas.
static func peut_rendre(id: String, perso: FicheEntite, objet: FicheItem = null) -> bool:
	if perso == null:
		return false
	var service := get_service(id)
	if service == null:
		return false

	# L'identification ne regarde ni les états du fidèle ni ses PV, mais l'OBJET présenté — un objet déjà
	# reconnu, ou qui ne cache rien, ne vaut pas son prix.
	if service.objet:
		return objet != null and objet.doit_etre_identifie()

	if not service.statut.is_empty():
		return not perso.a_le_statut(service.statut)
	if not service.soin.is_empty():
		# Le soin ordinaire ne relève pas les morts : c'est ce qui justifie le prix de la résurrection (même
		# règle que les potions, voir LancementsDeCamp).
		return perso.est_vivant() and perso.pv_actuels < perso.get_pv_max_totale()
	if not service.leve.is_empty():
		match service.leve:
			"dead":
				# La VÉRITÉ du jeu reste les PV (`est_vivant`) : l'état « Mort » la nomme. Un corps réduit en
				# cendres est au-delà du rappel ordinaire — c'est l'office du miracle, et son prix.
				return not perso.est_vivant() and not perso.a_le_statut("ashes")
			"ashes":
				return perso.a_le_statut("ashes")
			var leve:
				return perso.a_le_statut(leve)
	if service.malediction:
		return porte_une_malediction(perso)
	# Une famille d'états : le soin des maladies ne nomme pas ce qu'il soigne — il lève la maladie, quelle
	# qu'elle soit (voir FicheEntite.a_une_famille_de_statut).
	if service.famille != GameConstants.States.NONE:
		return perso.a_une_famille_de_statut(service.famille)
	return false


## Y a-t-il une malédiction à lever ? Les DEUX faces comptent : un état maudit (un effet de type
## CURSE, la notion du moteur — c'est elle que lève un « Dispel ») ou un objet maudit, qui colle
## aux mains de son porteur.
static func porte_une_malediction(perso: FicheEntite) -> bool:
	if perso == null:
		return false
	# Les deux faces se lisent sur la fiche, qui seule connaît ses états bruts et son équipement (voir
	# FicheEntite.porte_un_etat_maudit / porte_un_objet_maudit).
	return perso.porte_un_etat_maudit() or perso.porte_un_objet_maudit()


## Rend le sacrement, et le rapport attendu par l'écran, comme `Repos.reposer` :
##   • `succes`  : faux quand l'or manque ou que le service n'a rien à faire — rien n'est alors appliqué ;
##   • `cout`    : ce qu'il fallait payer (l'écran le débite lui-même : les règles n'ont pas la bourse) ;
##   • `message` : une phrase d'échec, ou le journal du sacrement, prêt à afficher.
## `objet` est là pour la même raison que dans `peut_rendre` : l'identification porte sur une chose.
static func rendre(
	id: String, perso: FicheEntite, or_disponible: int, majoration: float = 1.0,
	objet: FicheItem = null
) -> Dictionary:
	var rapport := { "succes": false, "cout": 0, "message": "" }
	var service := get_service(id)
	if service == null or perso == null:
		return rapport

	var cout := cout_pour(id, perso, majoration)
	rapport["cout"] = cout
	if or_disponible < cout:
		rapport["message"] = Traduction.texte("TEMPLE_RENDRE_TEXT_OR_DISPONIBLE") % (cout - or_disponible)
		return rapport
	if not peut_rendre(id, perso, objet):
		var refus := service.get_refus_affiche()
		if refus.is_empty():
			refus = Traduction.texte("TEMPLE_RENDRE_TEXT_RIEN_FAIRE")
		rapport["message"] = refus % perso.nom
		return rapport

	var phrases := PackedStringArray()
	if not service.statut.is_empty():
		# Un sacrement qui POSE : le catalogue des états porte les effets (Bénédiction, Bouclier) et ses
		# phrases ; c'est le temps de ville qui fait tenir le tout.
		phrases.append_array(perso.appliquer_statut_pour_heures(
			service.statut, service.heures, "Temple"
		))
	elif not service.leve.is_empty():
		var leve := service.leve
		if perso.retirer_statut(leve) > 0:
			phrases.append(Traduction.texte("TEMPLE_RENDRE_TEXT") % [perso.nom, Statuts.get_nom(leve)])
		if leve == "dead" or leve == "ashes":
			# Relever, c'est rendre des PV : l'état « Mort » s'efface dès que la réserve repasse au-dessus de
			# zéro (voir FicheEntite.revenir_si_releve). Ce qui sépare les deux sacrements :
			#   • la RÉSURRECTION rend UN QUART des PV maximaux ;
			#   • le MIRACLE rend TOUT : c'est son prix qui le dit (1 500 po par niveau).
			var montant := perso.get_pv_max_totale()
			if leve == "dead":
				montant = maxi(1, int(montant / 4.0))
			var rendu := perso.rendre_pv(montant)
			if leve == "dead":
				phrases.append(Traduction.texte("TEMPLE_RENDRE_TEXT_REVIENT_VIE")
					% [perso.nom, rendu])
			else:
				phrases.append(Traduction.texte("TEMPLE_RENDRE_TEXT_SINON")
					% [perso.nom, rendu])
	elif not service.soin.is_empty():
		phrases.append(perso.appliquer_effet_hors_combat(_soin(service.soin), Traduction.texte("COMMON_TEMPLE_TEXT")))
	elif service.objet:
		# On paie pour savoir : aucun dé, aucune compétence (voir Identification). L'ORDRE COMPTE — on marque
		# l'objet AVANT de le nommer, parce que `get_nom_affiche` est la lecture qui change de nom à cet instant.
		objet.est_identifie = true
		phrases.append(Traduction.texte("TEMPLE_RENDRE_TEXT_NOMME_CHOSE") % [perso.nom, objet.get_nom_affiche()])
	elif service.famille != GameConstants.States.NONE:
		# Le remède de famille lève TOUTES les variantes d'un coup (la maladie canonique comme ses
		# variantes éventuelles), et ce
		# que la maladie avait pris revient avec elle — ses effets partent avec ses états (voir
		# FicheEntite.retirer_statut).
		var levees := perso.retirer_les_statuts_de_famille(service.famille)
		if levees > 0:
			phrases.append(Traduction.texte("TEMPLE_RENDRE_TEXT_LEVEES")
				% perso.nom)
	elif service.malediction:
		# La malédiction se lit dans le moteur : un effet DISPEL lève les états maudits (c'est ce que fait déjà
		# toute capacité de délivrance), et l'autre face — les OBJETS maudits — est levée par la fiche, qui seule
		# connaît son équipement.
		var dispel := EffetCapacite.new()
		dispel.type = GameConstants.Effect.DISPEL
		# Ce sacrement ne lève que les malédictions, et il le DIT : le défaut d'une levée est d'être
		# UNIVERSELLE (celle du classeur), donc un « Remove Curse » doit écrire ce qu'il prend.
		dispel.categories_dispel = PackedStringArray([GameConstants.CATEGORIE_CURSE])
		var phrase_dispel := perso.appliquer_effet_hors_combat(dispel, Traduction.texte("COMMON_TEMPLE_TEXT"))
		if not phrase_dispel.is_empty():
			phrases.append(phrase_dispel)
		phrases.append_array(perso.lever_les_maledictions_d_objets())

	rapport["succes"] = true
	rapport["message"] = "  ".join(phrases) if not phrases.is_empty() else Traduction.texte("COMMON_RIEN_A_SIGNALER_TEXT")
	return rapport


## (Les lectures d'objets maudits vivent sur la fiche : FicheEntite.porte_un_objet_maudit.)


## Un effet de SOIN des PV, la formule étant celle du service.
static func _soin(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet
