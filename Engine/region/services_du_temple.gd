class_name ServicesDuTemple
extends RefCounted

## ⭐ LES SACREMENTS DU TEMPLE — ce qu'un prêtre rend contre de l'or.
##
## ⚠️ Ici, AUCUNE présentation : ni libellé de bouton, ni couleur, ni mise en page. L'écran
## (`Scenes/Hub/temple_screen.gd`) lit le catalogue, affiche et débite l'or — exactement comme l'auberge
## avec `Repos`. Une règle qui vive change donc ici, et nulle part ailleurs.
##
## ⭐⭐ LES PRIX SONT DANS `GameConstants` (PRIX_TEMPLE_*), avec ceux de l'auberge : c'est le fichier où
## l'auteur règle son jeu, et c'est déjà là que vivent les ratios de repos. Le catalogue ci-dessous dit
## QUEL prix va à quel sacrement ; il n'en invente aucun.
##
## ⭐⭐ ET UN LIEU PEUT MAJORER — comme l'auberge : `FicheSite.majoration_prix_temple` (1.5 = 50 % plus
## cher, pour un temple de village ou de bout de la région). TOUS les prix se demandent donc avec cette
## majoration : c'est `FicheSite.get_prix_temple` qui la fournit à l'écran.
##
## ⭐ LE PRIX SE DEMANDE TOUJOURS POUR QUELQU'UN (`cout_pour`) : deux sacrements sont PAR NIVEAU
## du personnage qui revient — la résurrection (500 po) et le miracle (1500 po). Un prix annoncé
## dans le vide serait faux une fois sur deux.
##
## ⭐ LES DURÉES SONT EN HEURES DE JEU. Une bénédiction tient 24 h, et c'est l'HORLOGE DE LA PARTIE
## (`GameState.temps`) qui les compte : chaque avancée de temps — une route, une nuit, un pas de
## donjon — appelle `FicheEntite.avancer_le_temps`, et l'état s'efface à l'échéance. Le temps de
## ville passe donc AVANT le décompte en tours de combat, que ces états ne consomment pas.

## La durée, en heures de jeu, d'un sacrement qui POSE un état (voir `heures` au catalogue).
const DUREE_HEURES: float = 24.0

## LE CATALOGUE DES SERVICES — c'est LUI la règle, l'écran ne fait que le lire.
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
		# ⭐⭐ LE SOIN DES MALADIES — demandé par l'auteur. Il lève une FAMILLE d'états, pas un nom : le
		# catalogue porte « disease » ET sa variante « disease_con », et un prêtre ne demande pas au
		# fidèle laquelle il a. C'est FicheEntite.retirer_les_statuts_de_famille qui fait le tri, et ce
		# que la maladie avait pris revient avec elle (ses effets partent avec ses états).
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
		# ⭐⭐⭐ L'IDENTIFICATION D'UN OBJET — demandée par l'auteur le 8 déc. 2026 : « on peut également
		# ajouter au temple un bouton pour identifier les objets (100po / objet) », puis, à ma question :
		# « Oui 100po pour un seul objet en effet ! ».
		# ⚠️ C'EST LE SEUL SACREMENT QUI NE PORTE PAS SUR LE FIDÈLE MAIS SUR UN DE SES OBJETS : l'écran
		# dit lequel (`objet`), et c'est tout — pas de jet, pas de compétence. Le prix achète le savoir.
		# ⭐ Et il consomme AUSSI la tentative du joueur s'il tente lui-même : le délai des 24 h et le
		# prêtre sont deux chemins vers la même connaissance (voir Identification).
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
		# ⭐⭐⭐ LA RÉPARATION DU DRAIN DE NIVEAU (demande de l'auteur, 16 déc. 2026 : « c'est ça uniquement
		# retiré par le temple ou un nombre de sorts très restreint »). C'est le SEUL service qui défait
		# une perte PERMANENTE dont l'état refuse de tomber : `level_drained` porte le cran du milieu
		# (`dispellable_seulement_si_nomme`), donc ni un Dispel universel ni un remède qui guérit
		# l'ensemble ne le touchent — et c'est le geste explicite du temple, `retirer_statut`, qui
		# l'emporte.
		# ⭐ Il se paie PAR NIVEAU DRAINÉ, comme la résurrection : une perte subie trois fois coûte trois
		# fois. C'est le prix du catalogue multiplié par ce que la fiche a encaissé.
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


## Le catalogue, tel quel : l'écran le parcourt pour construire ses boutons.
static func get_services() -> Array:
	return SERVICES


## Un service par son identifiant (un Dictionary vide s'il n'existe pas).
static func get_service(id: String) -> Dictionary:
	for service in SERVICES:
		if str(service.get("id", "")) == id:
			return service
	return {}


## LE PRIX, pour ce fidèle-là : par niveau pour la résurrection et le miracle, fixe pour le reste — et
## MAJORÉ par le LIEU, comme à l'auberge (voir FicheSite.majoration_prix_temple : 1.5 = 50 % plus cher).
##
## ⚠️ La majoration s'applique APRÈS la multiplication par le niveau : elle porte sur le prix annoncé,
## pas sur celui du catalogue. Le prix rendu est un entier, arrondi une seule fois, à la fin.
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
		return "%d po (%d × niveau %d)" % [
			cout, int(service.get("cout", 0)), maxi(1, perso.level) if perso != null else 1
		]
	return "%d po" % cout


## Le sacrement a-t-il quelque chose à FAIRE pour lui ? C'est ce qui décide si l'on encaisse :
## payer un soin sur un héros intact, ou une résurrection pour un vivant, n'aurait aucun sens.
##
## ⭐⭐ `objet` N'EST LÀ QUE POUR L'IDENTIFICATION (voir le service « identification ») : c'est le SEUL
## sacrement qui porte sur une chose et non sur le fidèle. Les autres appelants ne le passent pas et ne
## voient aucune différence — le paramètre est optionnel à dessein.
static func peut_rendre(id: String, perso: FicheEntite, objet: FicheItem = null) -> bool:
	if perso == null:
		return false
	var service := get_service(id)
	if service.is_empty():
		return false

	# ⭐ L'IDENTIFICATION : elle ne regarde ni les états du fidèle ni ses PV, mais l'OBJET qu'on lui
	# présente — et un objet déjà reconnu, ou qui ne cache rien, ne vaut pas 100 po.
	if bool(service.get("objet", false)):
		return objet != null and objet.doit_etre_identifie()

	if service.has("statut"):
		return not perso.a_le_statut(str(service["statut"]))
	if service.has("soin"):
		# ⚠️ LE SOIN ORDINAIRE NE RELÈVE PAS LES MORTS : ce n'est pas son office, et c'est ce qui
		# justifie le prix de la résurrection (même règle que les potions, voir LancementsDeCamp).
		return perso.est_vivant() and perso.pv_actuels < perso.get_pv_max_totale()
	if service.has("leve"):
		match str(service["leve"]):
			"dead":
				# La VÉRITÉ du jeu reste les PV (`est_vivant`) : l'état « Mort » la nomme.
				# ⚠️ DES CENDRES NE SE RÉSUSCITENT PAS : un corps réduit en cendres est au-delà du
				# rappel ordinaire — c'est tout l'office du miracle, et son prix. Sans cette garde,
				# la résurrection ferait le travail du miracle pour un tiers du prix.
				return not perso.est_vivant() and not perso.a_le_statut("ashes")
			"ashes":
				return perso.a_le_statut("ashes")
			var leve:
				return perso.a_le_statut(leve)
	if bool(service.get("malediction", false)):
		return porte_une_malediction(perso)
	# ⭐ UNE FAMILLE D'ÉTATS : le soin des maladies ne nomme pas ce qu'il soigne — il lève la maladie,
	# quelle qu'elle soit (voir FicheEntite.a_une_famille_de_statut).
	if service.has("famille"):
		return perso.a_une_famille_de_statut(service["famille"] as GameConstants.States)
	return false


## Y a-t-il une malédiction à lever ? Les DEUX faces comptent : un état maudit (un effet de type
## CURSE, la notion du moteur — c'est elle que lève un « Dispel ») ou un objet maudit, qui colle
## aux mains de son porteur.
static func porte_une_malediction(perso: FicheEntite) -> bool:
	if perso == null:
		return false
	# ⭐ Les deux faces se lisent SUR LA FICHE, qui seule connaît ses états bruts et son
	# équipement (voir FicheEntite.porte_un_etat_maudit / porte_un_objet_maudit).
	return perso.porte_un_etat_maudit() or perso.porte_un_objet_maudit()


## ⭐ RENDRE LE SACREMENT — et RENDRE le rapport attendu par l'écran, comme `Repos.reposer` :
##   • `succes`  : faux quand l'or manque ou que le service n'a rien à faire — RIEN n'est alors
##                 appliqué (c'est la vérification qui a lieu AVANT le moindre effet) ;
##   • `cout`    : ce qu'il fallait payer (l'écran le débite lui-même : les règles n'ont pas la
##                 bourse) ;
##   • `message` : une phrase d'échec, ou le journal du sacrement, prêt à afficher.
## ⭐⭐ `objet` est ici pour la MÊME raison que dans `peut_rendre` : l'identification porte sur une chose,
## pas sur le fidèle. Les autres sacrements l'ignorent.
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
		rapport["message"] = "Il manque %d po." % (cout - or_disponible)
		return rapport
	if not peut_rendre(id, perso, objet):
		rapport["message"] = str(service.get("refus", "Rien à faire pour %s.")) % perso.nom
		return rapport

	var phrases := PackedStringArray()
	if service.has("statut"):
		# Un sacrement qui POSE : c'est le CATALOGUE des états qui porte les effets (Bénédiction,
		# Bouclier) et ses phrases ; c'est le TEMPS DE VILLE qui fait tenir le tout.
		phrases.append_array(perso.appliquer_statut_pour_heures(
			str(service["statut"]), float(service.get("heures", DUREE_HEURES)), "Temple"
		))
	elif service.has("leve"):
		var leve := str(service["leve"])
		if perso.retirer_statut(leve) > 0:
			phrases.append("%s n'a plus « %s »" % [perso.nom, Statuts.get_nom(leve)])
		if leve == "dead" or leve == "ashes":
			# ⭐ RELEVER, C'EST RENDRE DES PV : l'état « Mort » s'efface de lui-même dès que la
			# réserve repasse au-dessus de zéro (voir FicheEntite.revenir_si_releve).
			# COMBIEN DE PV ? C'est CE QUI SÉPARE les deux sacrements :
			#   • la RÉSURRECTION rend UN QUART des PV maximaux — de quoi se relever et marcher,
			#     pas de quoi repartir au combat sans passer par l'auberge ;
			#   • le MIRACLE rend TOUT : c'est son prix qui le dit (1 500 po par niveau).
			var montant := perso.get_pv_max_totale()
			if leve == "dead":
				montant = maxi(1, int(montant / 4.0))
			var rendu := perso.rendre_pv(montant)
			if leve == "dead":
				phrases.append("%s revient à la vie : un quart de ses forces lui revient (%d PV)."
					% [perso.nom, rendu])
			else:
				phrases.append("%s sort des cendres : toutes ses forces lui reviennent (%d PV)."
					% [perso.nom, rendu])
	elif service.has("soin"):
		phrases.append(perso.appliquer_effet_hors_combat(_soin(str(service["soin"])), "Temple"))
	elif bool(service.get("objet", false)):
		# ⭐⭐⭐ ON PAIE POUR SAVOIR : aucun dé, aucune compétence — c'est ce que les 100 po achètent, et
		# c'est ce qui distingue le prêtre du joueur qui tente sa chance (voir Identification).
		# ⚠️ L'ORDRE COMPTE : on marque l'objet AVANT de le nommer, parce que `get_nom_affiche` est
		# justement la lecture qui change de nom à cet instant-là.
		objet.est_identifie = true
		phrases.append("%s nomme la chose : %s !" % [perso.nom, objet.get_nom_affiche()])
	elif service.has("famille"):
		# ⭐⭐ LE REMÈDE DE FAMILLE : il lève TOUTES les variantes d'un coup (« disease » comme
		# « disease_con »), et ce que la maladie avait pris revient avec elle — ses effets partent avec
		# ses états, c'est la fiche qui le garantit (voir FicheEntite.retirer_statut).
		var levees := perso.retirer_les_statuts_de_famille(service["famille"] as GameConstants.States)
		if levees > 0:
			phrases.append("%s est guéri : la maladie s'en va, et ce qu'elle lui avait pris lui revient."
				% perso.nom)
	elif bool(service.get("malediction", false)):
		# ⭐ LA MALÉDICTION SE LIT DANS LE MOTEUR, pas ici : un effet DISPEL lève les états maudits
		# (c'est ce que fait déjà toute capacité de délivrance), et l'autre face du sort — les
		# OBJETS maudits — est levée par la fiche, qui seule connaît son équipement.
		var dispel := EffetCapacite.new()
		dispel.type = GameConstants.Effect.DISPEL
		# ⭐⭐ CE SACREMENT-LÀ NE LÈVE QUE LES MALÉDICTIONS, et il le DIT : le défaut d'une levée est
		# d'être UNIVERSELLE (celle du classeur), donc un « Remove Curse » doit écrire ce qu'il prend.
		dispel.categories_dispel = PackedStringArray([GameConstants.CATEGORIE_CURSE])
		var phrase_dispel := perso.appliquer_effet_hors_combat(dispel, "Temple")
		if not phrase_dispel.is_empty():
			phrases.append(phrase_dispel)
		phrases.append_array(perso.lever_les_maledictions_d_objets())

	rapport["succes"] = true
	rapport["message"] = "  ".join(phrases) if not phrases.is_empty() else "Rien à signaler."
	return rapport


## (Les lectures d'objets maudits vivent sur la fiche : FicheEntite.porte_un_objet_maudit.)


## Un effet de SOIN des PV, la formule étant celle du service.
static func _soin(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet
