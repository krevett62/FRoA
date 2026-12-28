class_name ServicesDuTemple
extends RefCounted

## Les sacrements du temple : ce qu'un prêtre rend contre de l'or.
##
## Aucune présentation ici : l'écran (`Scenes/Hub/temple_screen.gd`) lit le catalogue, affiche et débite l'or, comme
## l'auberge avec `Repos`. Les prix sont dans `GameConstants` (PRIX_TEMPLE_*) ; le catalogue dit quel prix va à
## quel sacrement, et un lieu peut majorer (`FicheSite.majoration_prix_temple`, 1.5 = 50 % plus cher).
##
## Le prix se demande TOUJOURS pour quelqu'un (`cout_pour`) : la résurrection et le miracle sont par niveau du
## personnage.
##
## Les durées sont en heures de jeu et c'est l'horloge de la partie (`GameState.temps`) qui les compte : chaque
## avancée de temps appelle `FicheEntite.avancer_le_temps`, et l'état s'efface à l'échéance. Le temps de ville
## passe donc avant le décompte en tours de combat, que ces états ne consomment pas.

## La durée, en heures de jeu, d'un sacrement qui POSE un état (voir `heures` au catalogue).
const DUREE_HEURES: float = 24.0

## Le catalogue des services : c'est lui la règle, l'écran ne fait que le lire.
##
##   `cout`        : le prix, pris dans GameConstants (PRIX_TEMPLE_*) ; multiplié par le niveau quand
##                   `par_niveau` est vrai, puis majoré par le LIEU (FicheSite.majoration_prix_temple) ;
##   `statut`      : l'état que le sacrement POSE (c'est le catalogue des états qui en porte les
##                   effets : « blessing » et « shield ») ;
##   `leve`        : l'état que le sacrement LÈVE (« poison », « dead », « ashes ») ;
##   `famille`     : la FAMILLE d'états qu'il lève (une maladie, et ses variantes : « disease »,
##                   « disease_con »…) — on ne peut pas nommer ce qu'on ne connaît pas ;
##   `soin`        : la formule rendue (le soin des blessures) ;
##   `malediction` : la levée de malédiction — les DEUX faces du sort, voir `rendre` ;
##   `refus`       : ce qu'on répond quand le sacrement n'a rien à faire (`%s` = le nom du fidèle).
const SERVICES := [
	{
		"id": "benediction",
		"nom": "Bénédiction",
		"cout": GameConstants.PRIX_TEMPLE_BENEDICTION,
		"statut": "blessing",
		"heures": 24.0,
		"description": "Un mot de faveur : on encaisse et on frappe mieux, pendant 24 h.",
		"refus": "%s porte déjà une bénédiction.",
	},
	{
		"id": "protection",
		"nom": "Protection divine",
		"cout": GameConstants.PRIX_TEMPLE_PROTECTION,
		"statut": "shield",
		"heures": 24.0,
		"description": "Une barrière invisible absorbe les coups, pendant 24 h.",
		"refus": "%s est déjà protégé.",
	},
	{
		"id": "soin",
		"nom": "Soin des blessures",
		"cout": GameConstants.PRIX_TEMPLE_SOIN,
		"soin": "10d6+10",
		"description": "Les plaies se referment : 10d6+10 points de vie rendus.",
		"refus": "%s est déjà à son plein de vie.",
	},
	{
		"id": "poison",
		"nom": "Soin du poison",
		"cout": GameConstants.PRIX_TEMPLE_POISON,
		"leve": "poison",
		"description": "Le venin est chassé du sang.",
		"refus": "%s n'est pas empoisonné.",
	},
	{
		# Le soin des maladies lève une FAMILLE d'états, pas un nom : le catalogue porte « disease » et sa
		# variante « disease_con ». C'est FicheEntite.retirer_les_statuts_de_famille qui fait le tri, et ce que la
		# maladie avait pris revient avec elle.
		"id": "maladie",
		"nom": "Soin des maladies",
		"cout": GameConstants.PRIX_TEMPLE_MALADIE,
		"famille": GameConstants.States.DISEASE,
		"description": "La fièvre est chassée : toute maladie qui ronge le fidèle s'en va, et ce "
			+ "qu'elle lui avait pris lui revient.",
		"refus": "%s ne souffre d'aucune maladie.",
	},
	{
		"id": "malediction",
		"nom": "Levée de malédiction",
		"cout": GameConstants.PRIX_TEMPLE_MALEDICTION,
		"malediction": true,
		"description": "Les sorts qui pèsent sur le fidèle sont levés, et ses objets maudits "
			+ "redeviennent retirables.",
		"refus": "%s ne porte aucune malédiction.",
	},
	{
		# L'identification d'un objet : le seul sacrement qui porte sur un OBJET du fidèle et non sur le fidèle —
		# l'écran dit lequel (`objet`), sans jet ni compétence. Elle consomme aussi la tentative du joueur : le
		# délai des 24 h et le prêtre sont deux chemins vers la même connaissance (voir Identification).
		"id": "identification",
		"nom": "Identification d'un objet",
		"cout": GameConstants.PRIX_TEMPLE_IDENTIFICATION,
		"objet": true,
		"description": "Le prêtre nomme la chose : ce que l'objet cachait est révélé, pour de bon.",
		"refus": "%s ne porte rien qui demande à être reconnu.",
	},
	{
		"id": "resurrection",
		"nom": "Résurrection",
		"cout": GameConstants.PRIX_TEMPLE_RESURRECTION,
		"par_niveau": true,
		"leve": "dead",
		"description": "Le corps est rappelé à la vie : l'état « Mort » est levé, et un quart de "
			+ "ses forces lui revient.",
		"refus": "%s n'est pas mort — le prêtre refuse de plaisanter avec ça.",
	},
	{
		"id": "miracle",
		"nom": "Miracle",
		"cout": GameConstants.PRIX_TEMPLE_MIRACLE,
		"par_niveau": true,
		"leve": "ashes",
		"description": "Il ne restait que des cendres : seule une intervention divine peut le "
			+ "ramener, et elle lui rend toutes ses forces — c'est ce prix-là.",
		"refus": "%s n'est pas réduit en cendres.",
	},
	{
		# La réparation du drain de niveau : le SEUL service qui défait une perte permanente dont l'état refuse
		# de tomber — `level_drained` porte le cran du milieu (`dispellable_seulement_si_nomme`), donc ni un
		# Dispel universel ni un remède global ne le touchent, seul le geste explicite du temple
		# (`retirer_statut`) l'emporte. Il se paie par niveau drainé, comme la résurrection.
		"id": "drain",
		"nom": "Réparation du Drain de niveau",
		"cout": GameConstants.PRIX_TEMPLE_DRAIN,
		"par_niveau": true,
		"leve": "level_drained",
		"description": "Le prêtre rend ce que la mort-vie a pris : la vigueur revient, et ce que "
			+ "les jets avaient perdu avec elle.",
		"refus": "%s n'a rien perdu de la sorte.",
	},
]


## Le catalogue, tel quel : l'écran le parcourt pour construire ses boutons. Chaque sacrement en sort avec ses
## textes traduits (voir `_traduit`) — sa fiche reste la source française.
static func get_services() -> Array:
	var traduits: Array = []
	for service in SERVICES:
		traduits.append(_traduit(service))
	return traduits


## Un service par son identifiant (un Dictionary vide s'il n'existe pas).
static func get_service(id: String) -> Dictionary:
	for service in SERVICES:
		if str(service.get("id", "")) == id:
			return _traduit(service)
	return {}


## Le sacrement tel qu'il se LIT : ses trois textes passent par la langue, le reste est une donnée (`id`,
## `statut`, `leve`, `famille`, `soin`) et ne se traduit jamais.
static func _traduit(service: Dictionary) -> Dictionary:
	var copie: Dictionary = service.duplicate()
	for champ in ["nom", "description", "refus"]:
		if copie.has(champ):
			copie[champ] = Traduction.texte(str(copie[champ]))
	return copie


## Le prix pour ce fidèle-là : par niveau pour la résurrection et le miracle, fixe pour le reste — et majoré
## par le lieu, comme à l'auberge (voir FicheSite.majoration_prix_temple).
##
## La majoration s'applique APRÈS la multiplication par le niveau : elle porte sur le prix annoncé. Le prix
## rendu est un entier, arrondi une seule fois, à la fin.
static func cout_pour(id: String, perso: FicheEntite, majoration: float = 1.0) -> int:
	var service := get_service(id)
	if service.is_empty():
		return 0
	var cout := int(service.get("cout", 0))
	if bool(service.get("par_niveau", false)):
		# Un personnage de niveau 1 paie le prix de base : `maxi` protège d'un niveau à zéro.
		cout *= maxi(1, perso.level if perso != null else 1)
	return maxi(0, roundi(cout * maxf(0.0, majoration)))


## Le prix écrit comme on l'annonce : « 50 po », ou « 1 500 po (500 × niveau 3) ».
static func get_texte_cout(id: String, perso: FicheEntite, majoration: float = 1.0) -> String:
	var service := get_service(id)
	var cout := cout_pour(id, perso, majoration)
	if service.is_empty():
		return ""
	if bool(service.get("par_niveau", false)):
		return Traduction.texte("%d po (%d × niveau %d)") % [
			cout, int(service.get("cout", 0)), maxi(1, perso.level) if perso != null else 1
		]
	return Traduction.texte("%d po") % cout


## Le sacrement a-t-il quelque chose à faire pour lui ? C'est ce qui décide si l'on encaisse.
##
## `objet` n'est là que pour l'identification, le seul sacrement qui porte sur une chose et non sur le fidèle :
## les autres appelants ne le passent pas.
static func peut_rendre(id: String, perso: FicheEntite, objet: FicheItem = null) -> bool:
	if perso == null:
		return false
	var service := get_service(id)
	if service.is_empty():
		return false

	# L'identification ne regarde ni les états du fidèle ni ses PV, mais l'OBJET présenté — un objet déjà
	# reconnu, ou qui ne cache rien, ne vaut pas 100 po.
	if bool(service.get("objet", false)):
		return objet != null and objet.doit_etre_identifie()

	if service.has("statut"):
		return not perso.a_le_statut(str(service["statut"]))
	if service.has("soin"):
		# Le soin ordinaire ne relève pas les morts : c'est ce qui justifie le prix de la résurrection (même
		# règle que les potions, voir LancementsDeCamp).
		return perso.est_vivant() and perso.pv_actuels < perso.get_pv_max_totale()
	if service.has("leve"):
		match str(service["leve"]):
			"dead":
				# La VÉRITÉ du jeu reste les PV (`est_vivant`) : l'état « Mort » la nomme. Un corps réduit en
				# cendres est au-delà du rappel ordinaire — c'est l'office du miracle, et son prix.
				return not perso.est_vivant() and not perso.a_le_statut("ashes")
			"ashes":
				return perso.a_le_statut("ashes")
			var leve:
				return perso.a_le_statut(leve)
	if bool(service.get("malediction", false)):
		return porte_une_malediction(perso)
	# Une famille d'états : le soin des maladies ne nomme pas ce qu'il soigne — il lève la maladie, quelle
	# qu'elle soit (voir FicheEntite.a_une_famille_de_statut).
	if service.has("famille"):
		return perso.a_une_famille_de_statut(service["famille"] as GameConstants.States)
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
	if service.is_empty() or perso == null:
		return rapport

	var cout := cout_pour(id, perso, majoration)
	rapport["cout"] = cout
	if or_disponible < cout:
		rapport["message"] = Traduction.texte("Il manque %d po.") % (cout - or_disponible)
		return rapport
	if not peut_rendre(id, perso, objet):
		rapport["message"] = str(service.get("refus", Traduction.texte("Rien à faire pour %s."))) % perso.nom
		return rapport

	var phrases := PackedStringArray()
	if service.has("statut"):
		# Un sacrement qui POSE : le catalogue des états porte les effets (Bénédiction, Bouclier) et ses
		# phrases ; c'est le temps de ville qui fait tenir le tout.
		phrases.append_array(perso.appliquer_statut_pour_heures(
			str(service["statut"]), float(service.get("heures", DUREE_HEURES)), "Temple"
		))
	elif service.has("leve"):
		var leve := str(service["leve"])
		if perso.retirer_statut(leve) > 0:
			phrases.append(Traduction.texte("%s n'a plus « %s »") % [perso.nom, Statuts.get_nom(leve)])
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
				phrases.append(Traduction.texte("%s revient à la vie : un quart de ses forces lui revient (%d PV).")
					% [perso.nom, rendu])
			else:
				phrases.append(Traduction.texte("%s sort des cendres : toutes ses forces lui reviennent (%d PV).")
					% [perso.nom, rendu])
	elif service.has("soin"):
		phrases.append(perso.appliquer_effet_hors_combat(_soin(str(service["soin"])), "Temple"))
	elif bool(service.get("objet", false)):
		# On paie pour savoir : aucun dé, aucune compétence (voir Identification). L'ORDRE COMPTE — on marque
		# l'objet AVANT de le nommer, parce que `get_nom_affiche` est la lecture qui change de nom à cet instant.
		objet.est_identifie = true
		phrases.append(Traduction.texte("%s nomme la chose : %s !") % [perso.nom, objet.get_nom_affiche()])
	elif service.has("famille"):
		# Le remède de famille lève TOUTES les variantes d'un coup (« disease » comme « disease_con »), et ce
		# que la maladie avait pris revient avec elle — ses effets partent avec ses états (voir
		# FicheEntite.retirer_statut).
		var levees := perso.retirer_les_statuts_de_famille(service["famille"] as GameConstants.States)
		if levees > 0:
			phrases.append(Traduction.texte("%s est guéri : la maladie s'en va, et ce qu'elle lui avait pris lui revient.")
				% perso.nom)
	elif bool(service.get("malediction", false)):
		# La malédiction se lit dans le moteur : un effet DISPEL lève les états maudits (c'est ce que fait déjà
		# toute capacité de délivrance), et l'autre face — les OBJETS maudits — est levée par la fiche, qui seule
		# connaît son équipement.
		var dispel := EffetCapacite.new()
		dispel.type = GameConstants.Effect.DISPEL
		# Ce sacrement ne lève que les malédictions, et il le DIT : le défaut d'une levée est d'être
		# UNIVERSELLE (celle du classeur), donc un « Remove Curse » doit écrire ce qu'il prend.
		dispel.categories_dispel = PackedStringArray([GameConstants.CATEGORIE_CURSE])
		var phrase_dispel := perso.appliquer_effet_hors_combat(dispel, "Temple")
		if not phrase_dispel.is_empty():
			phrases.append(phrase_dispel)
		phrases.append_array(perso.lever_les_maledictions_d_objets())

	rapport["succes"] = true
	rapport["message"] = "  ".join(phrases) if not phrases.is_empty() else Traduction.texte("Rien à signaler.")
	return rapport


## (Les lectures d'objets maudits vivent sur la fiche : FicheEntite.porte_un_objet_maudit.)


## Un effet de SOIN des PV, la formule étant celle du service.
static func _soin(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet
