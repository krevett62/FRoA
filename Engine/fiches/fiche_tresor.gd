class_name FicheTresor
extends Resource

## UNE TABLE DE BUTIN NOMMÉE — des entrées PONDÉRÉES, réutilisables telles quelles.
##
## ⭐ DEUX USAGES, UNE SEULE DÉFINITION :
##   • le butin **PAR DÉFAUT** d'une créature — `FicheEntite.fiche_tresor` : vingt gobelins partagent
##     la même table, et l'on ne corrige son contenu qu'une fois ;
##   • le contenu d'un **COFFRE** (ou d'un râtelier, d'un cadavre à fouiller) : celui qui l'ouvre
##     appelle `tirer_butin()` et distribue ce qu'il reçoit — rien ici n'est propre à une créature.
##
## ⚠️ LE SPÉCIFIQUE PRIME SUR LE GÉNÉRAL : une créature qui porte sa PROPRE `table_de_tresor` (au
## moins une entrée tirable) ignore cette fiche — c'est SA table qui commande, avec SA chance et SES
## tirages (voir `FicheEntite.a_une_table_propre`). Une fiche de butin n'est donc qu'une valeur par
## défaut, et l'OR se lit par champ : `FicheEntite.goldvalue` s'il est renseigné, sinon `or_tresor`.
##
## ⭐ ELLE SE TIRE PAR LA RÈGLE COMMUNE (`Butin.tirer_butin`), exactement comme le butin d'un MONSTRE
## ou d'un PLACEABLE : l'or tombe TOUJOURS, les entrées « toujours » aussi, et la CHANCE ne concerne
## que les TIRAGES. Une seule écriture du butin pour tout le projet — la seule différence d'une
## créature est qu'elle ne peut pas porter de butin CACHÉ (voir `FichePlaceable.dd_fouille`).

@export_group("Identité")
## Le NOM du catalogue : il reste à la fiche, pour qu'on la retrouve sans savoir qui la cite.
@export var id: String = ""
## Le nom de la table de trésor.
@export var nom: String = ""
## Une phrase pour l'auteur : d'où vient ce trésor, ou qui le portait. Aucune règle ne la lit.
@export_multiline var description: String = ""

@export_group("Ce qu'elle donne")
## L'or, en expression de dés (« 2d6 ») ou en nombre. Vide = la table ne donne pas d'or elle-même
## (la créature qui la porte peut avoir le sien — voir `FicheEntite.goldvalue`).
@export var or_tresor: String = ""
## La chance, EN POUR CENT, qu'un tirage ait lieu. 0 = jamais, 100 = toujours.
@export_range(0, 100, 1) var chance: int = 100
## Combien de fois on tire dans les entrées ci-dessous (expression de dés).
@export var tirages: String = "1d1"
## ⭐ LES ENTRÉES PONDÉRÉES — `{ "item": FicheItem, "poids": int, "qte": String }`, la même forme que
## `TableDonjon.objets_possibles` et `FicheEntite.table_de_tresor`.
##
## ⭐ FORME (une entrée par objet possible) :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « item » — la ressource `FicheItem` (obligatoire : une entrée sans objet est ignorée) ;
##    • « poids » — un int : la fréquence relative (30 sort trois fois plus souvent qu'un 10) ;
##      **0 = JAMAIS** ;
##    • « qte » — une expression de dés en String (« 1 », « 1d3 ») ; absente = un exemplaire ;
##    • « toujours » — un bool : `true` = donnée à CHAQUE fois, sans tirage (la récompense fixe).
##    • Exemple : `{ "item": <FicheItem>, "poids": 30, "qte": "1d3", "toujours": false }`
##
## Le POIDS décide la fréquence : un 30 sort trois fois plus souvent qu'un 10, et **un poids de 0
## écarte l'entrée pour de bon**. `qte` est une expression de dés (« 1d3 ») ; sans elle, un
## exemplaire.
@export var entrees: Array[Dictionary] = []


## Tire cette table : `{ "gold": int, "items": Array[FicheItem] }` — la même forme que
## `FicheEntite.tirer_butin()` et `TableDonjon.tirer_butin()`, pour que l'appelant (un coffre, un
## écran) n'ait pas à savoir d'où vient le butin.
##
## ⭐ LA MÊME RÈGLE QUE PARTOUT (`Butin.tirer_butin`, une seule implémentation) : 1. l'OR tombe
## toujours, 2. les entrées « toujours » aussi, 3. la CHANCE ne décide que des TIRAGES. Un coffre
## écrit ici se comporte donc exactement comme un coffre écrit sur un placeable, ou comme le butin
## d'un monstre — c'est ce qu'a demandé l'auteur : « le même type d'écriture pour tous les butins ».
func tirer_butin() -> Dictionary:
	return Butin.tirer_butin(or_tresor, entrees, null, chance, tirages)


## Les entrées que l'on peut réellement tirer, poids nuls écartés : le filtre est celui du projet
## (`TableDonjon.get_entrees_tirables`), pour qu'une table écrite ici et une table écrite en ligne
## sur une créature se comportent exactement pareil.
func get_entrees_tirables() -> Array[Dictionary]:
	return TableDonjon.get_entrees_tirables(entrees)


## ⭐ Les entrées TOUJOURS données (« toujours » : true) : la récompense écrite d'avance, qui tombe
## sans tirage. Voir `Butin.get_entrees_fixes` pour les deux usages (récompense fixe, ou mix).
func get_entrees_fixes() -> Array[Dictionary]:
	return TableDonjon.get_entrees_fixes(entrees)


## Vrai si la table ne donnera jamais rien : ni or, ni entrée tirable, ni entrée fixe. C'est ainsi
## qu'on repère une table écrite pour rien — un poids de 0 sur sa seule entrée la rend vide.
func est_vide() -> bool:
	return or_tresor.strip_edges().is_empty() \
		and get_entrees_tirables().is_empty() \
		and get_entrees_fixes().is_empty()
