class_name FicheRencontre
extends Resource

## ⭐⭐⭐ LA FICHE DE RENCONTRE (FicheRencontre) : la seule table de rencontres du jeu. TOUT ce qui tire un combat passe par
## elle — les événements de voyage de la route (`EvenementVoyage.rencontre`), les points d'intérêt
## (`FicheSite.rencontre`), le camp troublé (`FicheRegion.get_table_de_rencontre`) et les niveaux de donjon
## (`DonjonEtage.table_rencontre` et ses zones peintes). Le monde de surface et le donjon tirent donc sur
## LES MÊMES RESSOURCES, rangées au même endroit (`res://Resources/Encounters`).
##
## Elle porte DEUX moitiés :
##
##   1. LES RENCONTRES (`rencontres_possibles` + `groupes_monstres`) : ce qui naît, tiré par
##      `tirer_rencontre(niveau)` ;
##   2. SON TRÉSOR (`goldvalue`, `fiche_tresor`, `chance_de_tresor`, `tirages_de_tresor`, `table_de_tresor`) :
##      exactement le bloc d'une `FicheEntite` ou d'un `FichePlaceable`, tiré par `tirer_butin()` selon la
##      règle unique de `Butin` — l'or tombe TOUJOURS, les entrées « toujours » aussi, `chance_de_tresor` ne
##      décide que des TIRAGES.
##
## ⚠️⚠️ LA SURPRISE ET LA FUITE NE SONT PAS ICI : un combat tiré d'une fiche reçoit ses deux drapeaux de
## l'ENDROIT qui la cite — le lieu (`FicheSite`), l'événement de route (`EvenementVoyage`), l'étage de donjon
## (`DonjonEtage`) — et non de la table. C'est ce qui permet de PARTAGER la même fiche entre plusieurs
## endroits avec des réglages de combat différents.
##
## ⚠️⚠️ LE TRÉSOR D'UNE FICHE DE RENCONTRE NE SERT QU'AUX RENCONTRES ALÉATOIRES — celles dont le combat vient
## d'un tirage dans cette fiche. À la victoire, il S'AJOUTE aux dépouilles des monstres (`FinDeCombat`). Un
## coffre ou un événement tire celui de son placeable, puis celui du NIVEAU (`DonjonEtage`), jamais celui-ci ;
## un gardien de salle tire le sien, puis celui du niveau en REPLI. Les trois chaînes sont écrites une fois
## dans `ButinDuCombat`.
##
## Forme (une entrée par rencontre possible) :
##    • « poids » — la fréquence relative de la rencontre (un int) ;
##    • « groupes » — un `Array[Dictionary]`, une entrée par groupe de créatures, de la forme
##      `{ "fiche": FicheEntite, "min": int, "max": int, "distance": GameConstants.Distance }` : `min`/`max`
##      encadrent le nombre tiré, `distance` est l'énuméré `GameConstants.Distance` (CLOSE, MOYENNE,
##      LOINTAINE…), pas un nombre de cases.
##
## Une entrée peut aussi porter sa PLAGE DE NIVEAUX — « niveau » (le niveau global de la rencontre), « minlvl »
## et « maxlvl », tous des int — remplie par l'import du classeur (voir tirer_rencontre(niveau)).

@export_group("Rencontres Aléatoires")
## Chaque entrée : { "poids": 50, "groupes": [ {"fiche": FicheEntite, "min": 1, "max": 3, "distance": 1} ] }
@export var rencontres_possibles: Array[Dictionary] = []
## Nombre de tirages dans rencontres_possibles. « 1d1 » = UNE rencontre, celle du classeur qui contient
## déjà plusieurs créatures ; au-delà, on COMPOSE une rencontre de plusieurs entrées.
@export var groupes_monstres: String = "1d3" # Nombre de tirages dans rencontres_possibles

@export_group("Trésor de la rencontre")
## L'or laissé par la rencontre : une expression de dés (« 3d6*10 ») ou un nombre. Vide = rien. Il tombe
## TOUJOURS quand la rencontre est gagnée — la chance ne concerne que les objets (voir `Butin`). C'est aussi
## lui qui dit si la fiche « a un trésor » (`a_un_tresor`) : « 0 » ne compte pas.
@export var goldvalue: String = ""
## La table de trésor PARTAGÉE que la rencontre peut donner (`res://Resources/Treasures`), à la place d'une
## table à elle. Le spécifique prime : une `table_de_tresor` propre (au moins une entrée tirable ou
## « toujours ») l'ignore, et avec elle sa chance et ses tirages (voir `Butin`).
@export var fiche_tresor: FicheTresor = null
## La CHANCE, EN POUR CENT, que les OBJETS de la table soient tirés (0 = jamais, 100 = toujours). L'or, lui,
## tombe de toute façon : c'est la règle de `Butin`, la même que pour les créatures et les placeables.
@export_range(0, 100, 1) var chance_de_tresor: int = 100
## Combien de tirages dans la table : une expression de dés (« 1d2 »).
@export var tirages_de_tresor: String = "1d1"
## Sa PROPRE table de trésor — la MÊME forme que `FicheEntite.table_de_tresor` et `FicheTresor.entrees` :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « poids » — un int : la fréquence relative ; 0 = JAMAIS ;
##    • « qte » — une expression de dés en String (« 1 », « 1d3 ») ; absente = un exemplaire ;
##    • « toujours » — un bool : `true` = donné à CHAQUE fois, sans tirage (la récompense fixe).
@export var table_de_tresor: Array[Dictionary] = []

@export_group("Audio")
## La MUSIQUE DE COMBAT de cette rencontre : celle qui joue quand un combat est tiré de cette fiche (voir
## `MusiquesDeCombat.pour`). C'est la source ordinaire de la musique d'un combat — la plupart des musiques y sont
## pointées directement. VIDE (le défaut) = la réserve du dossier des musiques de combat
## (`GameConstants.DOSSIER_MUSIQUES_DE_COMBAT`) est tirée au hasard ; sans elle, rien n'est joué.
@export var musique: AudioStream = null


## ==============================================================================
## LES RENCONTRES — le tirage
## ==============================================================================

## Tire une rencontre aléatoire pondérée (autant de tirages que `groupes_monstres`).
## `niveau` : ne tirer que les rencontres dont la plage de niveaux le couvre (0 = pas de filtre). Une table
## du classeur n'a pas besoin de filtre (elle porte déjà ses groupes faits) ; une table de donjon, si : c'est
## l'étage qui commande.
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


## ==============================================================================
## LE TRÉSOR DE LA RENCONTRE — le même bloc que `FicheEntite` et `FichePlaceable`
## ==============================================================================

## Tire le trésor de la rencontre : `{ "gold": int, "items": Array[FicheItem] }`, la même forme que
## `FicheEntite.tirer_butin()`, `FichePlaceable.tirer_butin()` et `FicheTresor.tirer_butin()`. La règle est
## celle de `Butin` : l'OR tombe toujours, les entrées « toujours » aussi, la chance ne décide que des
## TIRAGES, et un poids de 0 n'est jamais donné.
func tirer_butin() -> Dictionary:
	return Butin.tirer_butin(goldvalue, table_de_tresor, fiche_tresor, chance_de_tresor, tirages_de_tresor)


## Cette fiche porte-t-elle un trésor ? Vrai si sa table propre a une entrée, si elle cite une fiche de
## trésor qui n'est pas vide, ou si son or donne quelque chose (voir `Butin.a_un_tresor`). C'est ce que la
## règle de priorité demande avant de tirer.
func a_un_tresor() -> bool:
	return Butin.a_un_tresor(goldvalue, table_de_tresor, fiche_tresor)


## Cette fiche a-t-elle sa PROPRE table de trésor ? (Au moins une entrée tirable ou « toujours ».)
func a_une_table_propre() -> bool:
	return Butin.a_une_table_propre(table_de_tresor)


## La chance de tirer, celle du bloc qui commande. 0 = jamais.
func get_chance_effective() -> int:
	return Butin.get_chance_effective(table_de_tresor, fiche_tresor, chance_de_tresor)


## Les tirages, ceux du bloc qui commande.
func get_tirages_effectifs() -> String:
	return Butin.get_tirages_effectifs(table_de_tresor, fiche_tresor, tirages_de_tresor)


## L'or : le sien s'il est renseigné, sinon celui de la fiche de trésor qu'elle cite.
func get_or_effectif() -> String:
	return Butin.get_or_effectif(goldvalue, fiche_tresor)


## ==============================================================================
## LA RÈGLE DU HASARD PONDÉRÉ — écrite une fois pour tout le projet
## ==============================================================================

## Tirage pondéré générique — la règle du hasard du projet, à un seul endroit : les rencontres, les butins,
## les tables de trésor nommées, les affixes et les gains d'un lieu passent tous par ici.
##
## Le poids se lit sous « poids », « weight » ou « chance » (les tables du classeur emploient les trois), et
## un poids absent vaut 10. Sur une liste non vide, elle rend TOUJOURS une entrée : au pire la première.
## ⚠️ C'est pourquoi une table de BUTIN filtre AVANT (voir `get_entrees_tirables`) : ici, un poids de 0
## deviendrait 1 et l'entrée pourrait sortir.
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
## non nul. C'est le filtre des TABLES DE BUTIN (`FicheEntite`, `FicheTresor`, `FichePlaceable`,
## `FicheRencontre`, `DonjonEtage`).
##
## Le filtre se fait avant `tirer_entree_ponderee`, qui relève tout poids à 1 parce qu'une liste non vide ne
## doit jamais rendre « rien » (une table de rencontres doit rendre une rencontre). Sur une table de butin,
## au contraire, un poids de 0 veut dire « JAMAIS » — la règle des pouvoirs de l'IA (voir
## `IaDeMonstre.tirer_selon_poids`). Une table entièrement à 0 ne donne donc rien.
##
## Les entrées « TOUJOURS » (`"toujours": true`) n'en font PAS partie : elles tombent à part (voir
## `get_entrees_fixes`), sinon elles pourraient sortir deux fois.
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


## Les entrées toujours données : celles qui portent `"toujours": true` — une récompense écrite d'avance,
## qui tombe à chaque ouverture sans dépendre du hasard ni du nombre de tirages. Deux usages :
##
##   • une récompense FIXE — une table qui ne porte QUE des entrées « toujours » (avec `goldvalue` pour
##     l'or, qui se donne en clair) ;
##   • le MIX — des entrées « toujours » (les objets annoncés) PLUS des entrées pondérées ordinaires,
##     tirées en plus selon `tirages_de_tresor`.
##
## Un poids de 0 écarte aussi une entrée « toujours » : c'est le « jamais » du projet.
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
