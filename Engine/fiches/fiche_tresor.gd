class_name FicheTresor
extends Resource

## Une table de butin nommée : des entrées pondérées, réutilisables telles quelles.
##
## Deux usages : le butin PAR DÉFAUT d'une créature (`FicheEntite.fiche_tresor`), ou le contenu d'un
## COFFRE, d'un râtelier, d'un cadavre à fouiller (`tirer_butin()`).
##
## Le spécifique prime sur le général : une créature qui porte sa PROPRE `table_de_tresor` (au moins une
## entrée tirable) ignore cette fiche (voir `FicheEntite.a_une_table_propre`). L'OR se lit par champ :
## `FicheEntite.goldvalue` s'il est renseigné, sinon `or_tresor`.
## Le tirage suit la règle commune `Butin.tirer_butin` : l'OR tombe TOUJOURS, les entrées « toujours »
## aussi, la CHANCE ne concerne que les TIRAGES. Une créature ne porte pas de butin CACHÉ
## (voir `FichePlaceable.dd_fouille`).

@export_group("Identité")
## Le NOM du catalogue : il reste à la fiche, pour qu'on la retrouve sans savoir qui la cite.
@export var id: String = ""
## Le nom de la table de trésor.
@export var nom: String = ""
## D'où vient ce trésor, ou qui le portait. Aucune règle ne la lit.
@export_multiline var description: String = ""

@export_group("Ce qu'elle donne")
## L'or, en expression de dés (« 2d6 ») ou en nombre. Vide = la table ne donne pas d'or elle-même
## (la créature qui la porte peut avoir le sien, voir `FicheEntite.goldvalue`).
@export var or_tresor: String = ""
## La chance, EN POUR CENT, qu'un tirage ait lieu. 0 = jamais, 100 = toujours.
@export_range(0, 100, 1) var chance: int = 100
## Combien de fois on tire dans les entrées ci-dessous (expression de dés).
@export var tirages: String = "1d1"
## Les entrées pondérées, une par objet possible : même forme que `FicheRencontre.table_de_tresor` et
## `FicheEntite.table_de_tresor`.
##
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « item » — la ressource `FicheItem` (obligatoire : une entrée sans objet est ignorée) ;
##    • « poids » — un int : la fréquence relative ; 0 = JAMAIS ;
##    • « qte » — une expression de dés en String (« 1 », « 1d3 ») ; absente = un exemplaire ;
##    • « toujours » — un bool : `true` = donnée à CHAQUE fois, sans tirage (la récompense fixe) ;
##    • Exemple : `{ "item": <FicheItem>, "poids": 30, "qte": "1d3", "toujours": false }`
@export var entrees: Array[Dictionary] = []


## Tire cette table : `{ "gold": int, "items": Array[FicheItem] }`, la même forme que
## `FicheEntite.tirer_butin()` et `FicheRencontre.tirer_butin()`, pour que l'appelant (un coffre, un
## écran) n'ait pas à savoir d'où vient le butin. La règle est celle de `Butin.tirer_butin` : l'OR
## tombe toujours, les entrées « toujours » aussi, la CHANCE ne décide que des TIRAGES.
func tirer_butin() -> Dictionary:
	return Butin.tirer_butin(or_tresor, entrees, null, chance, tirages)


## Les entrées réellement tirables, poids nuls écartés : même filtre que le reste du projet
## (`FicheRencontre.get_entrees_tirables`).
func get_entrees_tirables() -> Array[Dictionary]:
	return FicheRencontre.get_entrees_tirables(entrees)


## Les entrées TOUJOURS données (« toujours » : true) : la récompense écrite d'avance, qui tombe sans
## tirage. Voir `Butin.get_entrees_fixes` pour les deux usages (récompense fixe, ou mix).
func get_entrees_fixes() -> Array[Dictionary]:
	return FicheRencontre.get_entrees_fixes(entrees)


## Vrai si la table ne donnera jamais rien : ni or, ni entrée tirable, ni entrée fixe (un poids de 0
## sur sa seule entrée la rend vide).
func est_vide() -> bool:
	return or_tresor.strip_edges().is_empty() \
		and get_entrees_tirables().is_empty() \
		and get_entrees_fixes().is_empty()
