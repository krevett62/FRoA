class_name TableDonjon
extends Resource

@export_group("Rencontres Aléatoires")
## Chaque entrée : { "poids": 50, "groupes": [ {"fiche": FicheEntite, "min": 1, "max": 3, "distance": 1} ] }
##
## ⭐ FORME (une entrée par rencontre possible) :
##    `{ "poids": int, "groupes": Array[Dictionary] }`
##    • « poids » — la fréquence relative de la rencontre (un int) ;
##    • « groupes » — un `Array[Dictionary]`, une entrée par groupe de créatures, chacune de la
##      forme `{ "fiche": FicheEntite, "min": int, "max": int, "distance": GameConstants.Distance }`
##      — `min`/`max` encadrent le nombre tiré, `distance` est l'énuméré `GameConstants.Distance`
##      (CLOSE, MOYENNE, LOINTAINE…), pas un nombre de cases.
##    • Exemple : `{ "poids": 50, "groupes": [ { "fiche": <FicheEntite>, "min": 1, "max": 3, "distance": GameConstants.Distance.CLOSE } ] }`
##
## Une entrée peut aussi porter sa PLAGE DE NIVEAUX — « niveau » (le niveau global de la
## rencontre), « minlvl » et « maxlvl », tous des int — remplie par l'import du classeur : c'est ce
## qui permet de ne tirer que des rencontres d'un étage (voir tirer_rencontre(niveau)).
@export var rencontres_possibles: Array[Dictionary] = []
## Nombre de tirages dans rencontres_possibles. « 1d1 » = UNE rencontre, celle du classeur
## contenant déjà plusieurs créatures ; au-delà, on COMPOSE une rencontre de plusieurs entrées.
@export var groupes_monstres: String = "1d3" # Nombre de tirages dans rencontres_possibles

@export_group("Tables de Trésors")
## Le minimum de la fourchette d'or, lue SEULEMENT quand `or_des` est vide (voir ci-dessous).
@export var or_min: int = 10
## Le maximum de cette fourchette, même règle.
@export var or_max: int = 50
## ⭐ L'OR EN DÉS (18 déc. 2026, demande de l'auteur : « essaye de mettre des tirages variables pour
## l'or en dés ») : une FORMULE (« 3d6*10 »), et elle a la PRIORITÉ sur la fourchette `or_min`/`or_max`.
## ⚠️ La fourchette reste lue quand la formule est vide : les tables qui n'en portent pas — et le
## classeur, qui écrit deux nombres — ne changent pas de comportement.
@export var or_des: String = ""
# Chaque entrée : { "item": FicheItem, "poids": 30, "qte": "1" } (compatible aussi avec les anciennes clés "chance" et "qté")
# ⭐ FORME (une entrée par objet possible) :
#    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
#    • « item » : la ressource `FicheItem` ; « poids » : un int (0 = JAMAIS) ;
#    • « qte » : une expression de dés en String (« 1 », « 1d3 ») ; absente = un exemplaire ;
#    • « toujours » : un bool, `true` = donnée à CHAQUE fois, sans tirage (la récompense fixe).
#    (les anciennes clés « chance » et « qté » sont encore lues : elles viennent du classeur)
## ⭐ Une entrée peut porter `"toujours": true` : elle est alors donnée À CHAQUE FOIS, sans tirage —
## c'est la façon d'écrire une récompense fixe, ou de mêler deux objets annoncés à un tirage pour le
## reste (voir Butin et TableDonjon.get_entrees_fixes).
@export var objets_possibles: Array[Dictionary] = []
## Combien d'objets sont tirés dans `objets_possibles` : une FORMULE de dés (« 1d2 »).
@export var nombre_items: String = "1d2" # Nombre d'objets à tirer dans la table


## Tire une rencontre aléatoire pondérée (avec autant de tirages que groupes_monstres).
## `niveau` : ne tirer que les rencontres dont la plage de niveaux le couvre (0 = pas de filtre).
## Une table du classeur n'a pas besoin de filtre (elle porte déjà ses groupes faits) ; une
## table de donjon, si : c'est l'étage qui commande.
func tirer_rencontre(niveau: int = 0) -> Array[Dictionary]:
	var entrees := get_entrees_pour_niveau(niveau)
	if entrees.is_empty():
		return []

	var nb_tirages := maxi(1, DiceUtils.get_value(groupes_monstres))
	var resultat: Array[Dictionary] = []
	for _t in range(nb_tirages):
		# On s'arrête à 5 groupes max (capacité visuelle de ZoneMonstres)
		if resultat.size() >= 5:
			break

		var rencontre_choisie := tirer_entree_ponderee(entrees)
		for g in rencontre_choisie.get("groupes", []):
			if resultat.size() >= 5:
				break
			var qte := maxi(1, DiceUtils.random_int(g.get("min", 1), g.get("max", 1)))
			resultat.append({
				"fiche": g.fiche,
				"quantite": qte,
				"distance": g.get("distance", GameConstants.Distance.CLOSE)
			})

	return resultat


## Les rencontres tirables à ce niveau : celles dont « minlvl »/« maxlvl » l'encadrent. Un
## niveau de 0 (ou une entrée sans plage) veut dire « pas de filtre ».
func get_entrees_pour_niveau(niveau: int) -> Array[Dictionary]:
	if niveau <= 0:
		return rencontres_possibles

	var filtrees: Array[Dictionary] = []
	for entree in rencontres_possibles:
		var minimum := int(entree.get("minlvl", 0))
		var maximum := int(entree.get("maxlvl", 0))
		if minimum <= 0 and maximum <= 0:
			filtrees.append(entree)          # une entrée sans plage est toujours tirable
		elif niveau >= minimum and niveau <= maximum:
			filtrees.append(entree)
	return filtrees


## Tire un butin aléatoire pondéré (Or + nombre_items tirages dans objets_possibles)
func tirer_butin() -> Dictionary:
	# ⭐ L'or en DÉS quand la table donne une formule, la fourchette sinon (voir `or_des`).
	var or_tire: int = DiceUtils.get_value(or_des) if not or_des.strip_edges().is_empty() \
		else DiceUtils.random_int(or_min, or_max)
	var loot := {
		"gold": maxi(0, or_tire),
		"items": [] as Array[FicheItem]
	}
	
	if objets_possibles.is_empty():
		return loot
		
	var nb_tirages := maxi(0, DiceUtils.get_value(nombre_items))
	for _t in range(nb_tirages):
		var entree := tirer_entree_ponderee(objets_possibles)
		var item: FicheItem = entree.get("item", null)
		if item == null:
			continue
		var formule_qte: String = str(entree.get("qte", entree.get("qté", "1")))
		var qte := maxi(1, DiceUtils.get_value(formule_qte))
		for _i in range(qte):
			loot.items.append(item)
			
	return loot


## ⭐ TIRAGE PONDÉRÉ GÉNÉRIQUE — la règle du hasard du projet, à un seul endroit : les rencontres,
## les butins de donjon et les tables de trésor nommées (TableTresor) passent tous par ici.
##
## Le poids se lit sous « poids », « weight » ou « chance » (les tables du classeur emploient les
## trois), et un poids absent vaut 10. ⚠️ Sur une liste non vide, elle rend TOUJOURS une entrée :
## au pire la première — un tirage ne doit pas rendre « rien ».
static func tirer_entree_ponderee(liste: Array[Dictionary]) -> Dictionary:
	var total_poids := 0
	for entree in liste:
		total_poids += maxi(1, int(entree.get("poids", entree.get("weight", entree.get("chance", 10)))))
		
	var jet := DiceUtils.random_int(1, total_poids)
	var cumul := 0
	for entree in liste:
		cumul += maxi(1, int(entree.get("poids", entree.get("weight", entree.get("chance", 10)))))
		if jet <= cumul:
			return entree
			
	return liste[0]


## Les entrées d'une table que l'on peut RÉELLEMENT tirer : celles qui portent un objet et un POIDS
## non nul. C'est le filtre des TABLES DE BUTIN (`FicheEntite`, `FicheTresor`).
##
## ⚠️ POURQUOI CE FILTRE, alors que `tirer_entree_ponderee` juste au-dessus suffit à tirer : celui-ci
## relève tout poids à 1 au minimum, parce qu'une liste non vide ne doit jamais rendre « rien » (une
## table de rencontres doit rendre une rencontre). Sur une table de butin, au contraire, un poids de
## 0 veut dire « JAMAIS » — c'est la règle des pouvoirs de l'IA (voir `IaDeMonstre.tirer_selon_poids`).
## Le filtre se fait donc AVANT l'appel, et une table entièrement à 0 ne donne rien.
##
## ⚠️ Les entrées « TOUJOURS » (`"toujours": true`) n'en font PAS partie : elles ne se tirent pas au
## hasard, elles tombent à part (voir `get_entrees_fixes`), sinon elles pourraient sortir deux fois.
static func get_entrees_tirables(liste: Array[Dictionary]) -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	for entree in liste:
		if entree.get("item", null) == null:
			continue
		if int(entree.get("poids", entree.get("weight", entree.get("chance", 10)))) <= 0:
			continue
		if bool(entree.get("toujours", false)):
			continue
		sortie.append(entree)
	return sortie


## ⭐ LES ENTRÉES TOUJOURS DONNÉES : celles qui portent `"toujours": true` — une RÉCOMPENSE écrite
## d'avance, qui tombe à chaque ouverture sans dépendre du hasard, du nombre de tirages ou de la
## chance. C'est ainsi qu'on écrit deux choses d'un coup :
##
##   • une récompense FIXE à un endroit — une table qui ne porte QUE des entrées « toujours »
##     (avec `goldvalue` pour l'or, qui lui se donne en clair) ;
##   • LE MIX — deux entrées « toujours » (les objets annoncés) PLUS des entrées pondérées
##     ordinaires, tirées en plus selon `tirages_de_tresor`.
##
## ⚠️ Un poids de 0 écarte aussi une entrée « toujours » : c'est le « jamais » du projet, et il vaut
## pour tout le monde.
static func get_entrees_fixes(liste: Array[Dictionary]) -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	for entree in liste:
		if entree.get("item", null) == null:
			continue
		if int(entree.get("poids", entree.get("weight", entree.get("chance", 10)))) <= 0:
			continue
		if bool(entree.get("toujours", false)):
			sortie.append(entree)
	return sortie
