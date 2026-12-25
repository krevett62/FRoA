@tool
class_name FichePlaceable
extends Resource


## ⭐⭐⭐⭐⭐ LE MENU DE SON ÉTAT, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : cette fiche est `@tool` pour que
## l'inspecteur construise son instance et appelle cette fonction — sans quoi `statut_utilisation` resterait une case de
## texte où une faute de frappe ne se verrait qu'en jeu (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "statut_utilisation":
		MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())

## UN PLACEABLE : tout ce qui peut SE TROUVER sur une case du donjon — un coffre, un autel, une
## statue, un levier, une dalle, une porte. C'est la version RESSOURCE des « objets divers » que les
## codes de carte à deux ou trois lettres annonçaient déjà (voir `CodesDonjon`).
##
## ⭐ UN PLACEABLE SAIT TROIS CHOSES, et c'est tout :
##   • CE QU'IL EST, et comment il SE VOIT — `code`, `texture`, `est_face`, `bloque_le_passage`,
##     et `is_hidden` / `seuil_detection` pour ce qui ne se voit pas tant qu'on ne l'a pas trouvé ;
##   • CE QU'IL CONTIENT — le bloc de butin, exactement les mêmes champs que `FicheEntite`
##     (`goldvalue`, `fiche_tresor`, `chance_de_tresor`, `tirages_de_tresor`, `table_de_tresor`) ;
##   • CE QU'IL FAIT — `trap`, une `FichePiege`, et les dépassements `trap_*` qui l'emportent CHAMP
##     PAR CHAMP sur la fiche du piège (« le spécifique prime sur le général », comme le trésor).
##
## ⚠️ LA DÉFINITION EST ICI, L'ÉTAT EST AILLEURS : un coffre ouvert, un piège déclenché, une porte
## crochetée vivent dans `GameState` (coffres_ouverts, pieges_declenches, serrures_ouvertes). Un
## `.tres` est une donnée, et une partie entamée n'a rien à y écrire — c'est la règle de toutes les
## fiches du projet (voir `FicheBoutique`, `FicheTresor`).

@export_group("Identité")
## L'identifiant du catalogue (slug). Il sert au partage et aux sauvegardes.
@export var id: String = ""
## Le nom que le joueur lit (journal, fiche de la case).
@export var nom: String = ""
## Ce que le joueur lit sur la fiche du placeable. Aucune règle ne la lit.
@export_multiline var description: String = ""
## ⭐ LE CODE DE CASE de ce placeable (« A », « AUTEL », « COFFRE », « C », « C1 »…) : c'est lui que
## l'auteur écrit dans la grille, et c'est par lui qu'un niveau et son éditeur de cartes se
## comprennent. Voir `CodesDonjon` — et se souvenir qu'un code se lit par FAMILLE.
@export var code: String = ""
## Ce que le joueur lit en arrivant dessus (ou en l'ouvrant). Vide = celui des règles.
@export_multiline var text_message: String = ""

@export_group("Apparence")
## L'image du placeable. Elle remplace celle du code : un autel peut avoir la sienne sans qu'une
## ligne de code s'en mêle — c'est ainsi qu'un set de textures s'étend.
@export var texture: Texture2D
## ⭐ L'IMAGE QUI REMPLIT LA FACE, quand le placeable en occupe une : une porte dérobée, une herse,
## une fresque. C'est le pendant exact de `texture` — la face est le MUR que l'on regarde, donc son
## image doit remplir tout le panneau, comme celle d'une porte.
## ⚠️ Elle DÉCIDE AUSSI de la façon de se montrer : avec une `texture_face`, le placeable EST la face
## (rien ne se dresse devant) ; sans, il se DRESSE devant son mur (un autel, une statue — voir
## `VueCouloir._objet_qui_se_dresse`).
## ⚠️ L'ORDRE est celui de tout le projet, LA RESSOURCE PRIME : `texture_face` l'emporte sur l'image
## du code de la case. Et un placeable CACHÉ non révélé ne montre RIEN : on ne voit que la pierre,
## c'est le principe d'une porte dérobée.
@export var texture_face: Texture2D
## Vrai = le placeable occupe la FACE que l'on regarde (une porte, un autel massif, une statue) et
## bouche la vue, comme un mur. Faux = il est POSÉ AU SOL (un coffre, une dalle, un levier).
## Voir `CodesDonjon.bouche_la_vue` — c'est la même distinction, appliquée à la donnée.
@export var est_face: bool = false
## Vrai = on ne peut pas TRAVERSER tant qu'il n'est pas ouvert (une porte, une herse, une grille).
## Faux = on marche dessus ou à côté (un coffre, une statue, un levier).
## ⚠️ C'est le pendant de `est_face` pour les RÈGLES : voir, c'est `est_face` ; passer, c'est ceci.
@export var bloque_le_passage: bool = false
## La couleur du placeable sur la mini-carte, une fois révélé. Vide (alpha 0) = aucune.
@export var couleur_carte: Color = Color(0, 0, 0, 0)

@export_group("Chose cachée")
## ⭐ Vrai = le placeable est INVISIBLE tant qu'on ne l'a pas repéré : une porte dérobée, une trappe
## sous la poussière, un coffre derrière une tenture. Le check passif en donne un INDICE ; c'est
## l'inspection (bouton Fouiller) qui le RÉVÈLE — puis il reste révélé dans la partie.
@export var is_hidden: bool = false
## La difficulté pour le repérer (0 = en évidence, donc rien à cacher — la valeur ne sert qu'avec
## `is_hidden`).
@export var seuil_detection: int = 0
## Ce que le groupe remarque sans rien révéler.
@export_multiline var indice: String = ""
## Ce que l'inspection réussie apprend, et ce qui s'affiche quand le placeable est révélé.
@export_multiline var description_cachee: String = ""

@export_group("Serrure")
## Difficulté pour crocheter ce placeable (une porte fermée, un coffre à clé). 0 = pas de serrure.
@export var serrure_difficulte: int = 0
## La compétence qui l'ouvre. Vide = « crochetage » (voir Serrure.COMPETENCE_DEFAUT).
@export var serrure_competence: String = ""
## L'identifiant de l'objet qui l'ouvre (un `FicheItem.id`, « cle_rouillee »). Vide = seul le
## crochetage ouvre. ⚠️ C'est un identifiant, pas une référence : une clé se trouve, se perd et se
## donne, et sa fiche peut changer de nom sans casser le donjon.
## C'est aussi, du même coup, le « key_required » booléen : `a_une_cle_requise()` le dit — mais en
## NOMMANT la clé, il apprend au jeu laquelle, ce qu'un simple vrai/faux ne saurait pas dire.
@export var cle_requise: String = ""
## ⭐ LA SOLIDITÉ : la difficulté pour ENFONCER ce placeable quand personne ne sait crocheter — une
## porte qu'on épaules, une herse qu'on force. 0 = « il n'y a rien à enfoncer » (le défaut).
## ⚠️ C'est une difficulté de d20, comme `save_type_d20` : le d100 a ses propres seuils, et il aura
## le sien le jour où il portera un nom.
@export var dd_solidite_d20: int = 0

@export_group("Piège porté")
## ⭐ LE PIÈGE DU PLACEABLE : une `FichePiege` posée sur un coffre, un levier, une dalle qui cède.
## Un placeable sans piège ne lit rien de ce groupe.
@export var trap: FichePiege = null
## ⭐ LES DÉPASSEMENTS — et ils priment CHAMP PAR CHAMP sur la fiche du piège, jamais par bloc :
## on peut vouloir un piège à dards plus dur ICI précisément, sans en faire une fiche de plus.
## ⚠️ 0 (et AUCUNE / NONE) veut dire « JE NE DIS RIEN » : c'est la fiche qui décide.
@export var trap_detection: int = 0
## La difficulté de DÉSAMORÇAGE propre à CE placeable (0 = celle de la fiche du piège).
@export var trap_desamorcage: int = 0
## Le placeable peut AUSSI accorder une sauvegarde que sa fiche de piège n'accordait pas.
@export var trap_sauvegarde: bool = false
## La difficulté du jet de sauvegarde du piège, ici (0 = celle de la fiche).
@export var trap_dd_sauvegarde: int = 0
## Le type de sauvegarde du d20 pour le piège, ici (`AUCUNE` = celui de la fiche).
@export var trap_save_type_d20: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Le pendant d100 du champ ci-dessus (`NONE` = celui de la fiche).
@export var trap_save_ability_d100: GameConstants.Abilities = GameConstants.Abilities.NONE

@export_group("Usage")
## ⭐ CE QUE LE PLACEABLE FAIT QUAND ON L'ACTIVE — un autel qu'on prie, une statue qu'on touche, une
## tombe qu'on honore. Des `EffetCapacite`, le vocabulaire des POUVOIRS : dégâts, soins, exécution,
## avec la sauvegarde propre à chaque effet. Vide = le placeable ne fait que ce que sa serrure, son
## piège et son butin disent (voir `Usage.utiliser`).
## ⚠️ LE MODULE NE RETIENT RIEN (`Usage` ne consomme pas ce qu'il active) — mais la FICHE peut
## BORNER la répétition, et c'est alors l'écran qui retient l'heure du dernier usage dans la partie :
## voir `usage_unique` / `usage_delai_minutes` ci-dessous, `Usage.est_disponible` et
## `GameState.usages_placeables`. Même répartition que partout : la fiche est la DÉFINITION, l'état
## vit dans `GameState` (coffres ouverts, pièges déclenchés, serrures crochetées).
@export var effets_utilisation: Array[EffetCapacite] = []
## Qui l'usage prend : `ALL` (toute la troupe — le défaut, comme un piège de case), ou UN membre au
## hasard. Voir `GameConstants.Target`.
@export var cible_utilisation: GameConstants.Target = GameConstants.Target.ALL
## L'état que l'usage inflige (un identifiant du catalogue `Statuts` : « benediction », « poison »…).
## Vide = aucun. Il porte la durée et la force de son PREMIER effet, comme l'état d'un piège.
##
## ⭐⭐⭐⭐⭐ ET LE MENU DES ÉTATS ÉCRITS EST LÀ (25 déc. 2026) : l'état se CHOISIT dans la liste du catalogue, que cette
## fiche demande à `Statuts.get_ids_des_fichiers()` dans son `_validate_property` (voir `MenusDeLInspecteur`).
@export var statut_utilisation: String = ""
## ⭐ CES QUATRE CHAMPS SONT CEUX DU PIÈGE, pour la même raison : une SOURCE qui ne dit rien laisse
## l'effet décider, et `0` / `AUCUNE` / `NONE` veut dire « je ne dis rien ». Un autel qui bénit
## n'autorise aucun jet ; une statue maudite, si.
@export var autorise_sauvegarde_utilisation: bool = false
## La difficulté du jet de sauvegarde de l'USAGE (0 = « je ne dis rien », l'effet décide).
@export var dd_sauvegarde_utilisation: int = 0
## Le type de sauvegarde du d20 pour l'usage (`AUCUNE` = l'effet décide).
@export var save_type_d20_utilisation: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Le pendant d100 des deux champs ci-dessus (`NONE` = l'effet décide).
@export var save_ability_d100_utilisation: GameConstants.Abilities = GameConstants.Abilities.NONE
## ⭐⭐⭐ LE NIVEAU D'EFFET DE L'USAGE (14 déc. 2026) : le pendant de celui du piège (voir FichePiege.niveau_effet).
## Un autel dont la bénédiction est plus forte, une statue dont la malédiction pèse double — le même état du
## catalogue, posé avec un niveau.
## ⚠️ « 0 » VEUT DIRE « JE NE DIS RIEN », la convention du projet : c'est la valeur de TOUT l'existant, et aucun
## placeable ne change donc de comportement en attendant que l'auteur en écrive un.
## ⚠️ CE QUE LE NIVEAU CHANGE EST L'AFFAIRE DE L'ÉTAT, PAS D'ICI : c'est `FicheEntite.appliquer_statut` qui le
## lit, et sa suite le prouve déjà (test_valeur_des_effets, « un état posé avec un niveau garde sa valeur »).
## Cette fiche ne fait que le TRANSMETTRE, comme elle transmet sa difficulté de sauvegarde.
@export var niveau_effet_utilisation: int = 0
## ⭐ COMBIEN DE FOIS ON PEUT L'ACTIVER (demandé par l'auteur : « unique, ou répétable tous les X
## temps »). Deux champs, et le premier l'emporte :
##  • `usage_unique` : UNE SEULE FOIS pour toute la partie — un autel prié reste prié ;
##  • `usage_delai_minutes` : on peut y revenir, mais pas avant ce délai, en minutes de JEU (un autel
##    qui bénit une fois par heure met 60). 0 = à volonté, autant de fois qu'on veut.
## ⚠️ Ces deux champs BORNENT le geste, ils ne l'empêchent pas : `Usage` reste sans mémoire, et c'est
## l'écran qui inscrit l'heure du dernier usage dans `GameState.usages_placeables`. C'est cette heure
## qui rend un délai ou un usage unique effectif — et qui voyage avec la sauvegarde.
@export var usage_unique: bool = false
## Le délai entre deux usages, en minutes de JEU (0 = à volonté, autant de fois qu'on veut).
@export var usage_delai_minutes: float = 0.0

@export_group("Butin")
## ⭐ LE MÊME BLOC QUE `FicheEntite` — mêmes champs, mêmes règles, une seule implémentation
## (voir `Butin`) : une table propre à ce placeable, ou une `FicheTresor` partagée par vingt
## coffres. `goldvalue` vide = celui de la table partagée.
##
## ⭐ FORME DE `table_de_tresor` (une entrée par objet possible) :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « item » — la ressource `FicheItem` ; « poids » — un int : **0 = JAMAIS** ;
##    • « qte » — une expression de dés en String (« 1 », « 1d3 ») ; absente = un exemplaire ;
##    • « toujours » — un bool : `true` = donnée à CHAQUE fois, sans tirage (la récompense fixe).
@export var goldvalue: String = ""
## La table de trésor PARTAGÉE que ce placeable peut citer, à la place d'une table à lui.
@export var fiche_tresor: FicheTresor = null
## La chance, sur 100, que le butin soit tiré — voir `Butin`, qui décide du bloc qui commande.
@export_range(0, 100, 1) var chance_de_tresor: int = 100
## Combien de tirages dans la table : une FORMULE de dés (« 1d1 » = un seul).
@export var tirages_de_tresor: String = "1d1"
## Sa PROPRE table de butin, dont la forme exacte est donnée dans le commentaire du groupe « Butin ».
@export var table_de_tresor: Array[Dictionary] = []

@export_group("Butin caché")
## ⭐ LE BUTIN SUPPLÉMENTAIRE : celui qu'une FOUILLE peut encore trouver, une fois le placeable
## ouvert ou examiné — un double fond, une bourse sous la dalle, des pièces cousues dans la doublure.
## Ce sont les MÊMES cinq champs que le bloc ci-dessus (voir `Butin`), et les mêmes règles : le
## spécifique prime par bloc, l'or se lit par champ, une entrée peut être « toujours » donnée.
##
## ⚠️ `dd_fouille` à 0 = IL N'Y A RIEN DE CACHÉ (le défaut) : c'est lui qui décide si ce bloc existe,
## au même titre qu'un seuil de détection décide qu'une chose est cachée.
##
## ⭐ `table_de_tresor_cache` a EXACTEMENT la forme de `table_de_tresor` (voir le groupe « Butin »
## ci-dessus) : `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`.
@export var dd_fouille: int = 0
## L'or du butin CACHÉ, celui qu'une fouille peut encore trouver (voir le groupe ci-dessus).
@export var goldvalue_cache: String = ""
## La table de trésor partagée du butin caché.
@export var fiche_tresor_cache: FicheTresor = null
## La chance du butin caché, sur 100.
@export_range(0, 100, 1) var chance_de_tresor_cache: int = 100
## Les tirages du butin caché (une formule de dés).
@export var tirages_de_tresor_cache: String = "1d1"
## La table du butin caché — EXACTEMENT la forme de `table_de_tresor` (voir le groupe « Butin »).
@export var table_de_tresor_cache: Array[Dictionary] = []


## ==============================================================================
## CE QU'IL DEMANDE POUR S'OUVRIR : SA SERRURE
## ==============================================================================

## Faut-il une CLE pour l'ouvrir ? (Le pendant booléen de `cle_requise`, pour qui n'a pas besoin de
## savoir laquelle.)
func a_une_cle_requise() -> bool:
	return not cle_requise.strip_edges().is_empty()


## Peut-on l'ENFONCER ? (Un placeable sans solidité ne se force pas : il faut crocheter, ou rien.)
func est_forcable() -> bool:
	return dd_solidite_d20 > 0


## ==============================================================================
## CE QU'IL FAIT QUAND ON L'ACTIVE : SON USAGE
## ==============================================================================

## A-t-il quelque chose à faire quand on l'active ? (Sinon l'écran n'a rien à proposer, et l'activer
## ne raconte rien.)
func a_un_usage() -> bool:
	return not effets_utilisation.is_empty() or not statut_utilisation.strip_edges().is_empty()


## ==============================================================================
## CE QU'IL FAIT : SON PIÈGE
## ==============================================================================

func a_un_piege() -> bool:
	return trap != null


## Le seuil de DÉTECTION du piège : celui du placeable s'il est renseigné, sinon celui de la fiche.
func get_trap_detection() -> int:
	if trap_detection > 0:
		return trap_detection
	return trap.get_difficulte_detection() if trap != null else 0


## Le seuil de DÉSAMORÇAGE : celui du placeable s'il est renseigné ; sinon celui que la fiche écrit ;
## sinon la DÉTECTION EFFECTIVE augmentée du malus des règles — la détection effective, et non celle
## de la fiche, parce que ce placeable vient peut-être de la durcir : les deux doivent rester
## cohérents (un piège qu'on repère à 25 ne se désamorce pas au seuil calculé pour 20).
func get_trap_desamorcage() -> int:
	if trap_desamorcage > 0:
		return trap_desamorcage
	if trap == null:
		return 0
	if trap.seuil_desamorcage > 0:
		return trap.seuil_desamorcage
	return get_trap_detection() + Piege.MALUS_DESAMORCAGE


## Le piège autorise-t-il une sauvegarde ? Un placeable qui dit OUI l'emporte ; sinon c'est la fiche.
func autorise_sauvegarde_du_piege() -> bool:
	if trap_sauvegarde:
		return true
	return trap.autorise_sauvegarde if trap != null else false


## La difficulté du jet de sauvegarde du piège.
func get_trap_dd_sauvegarde() -> int:
	if trap_dd_sauvegarde > 0:
		return trap_dd_sauvegarde
	return trap.get_dd_sauvegarde() if trap != null else 0


## Le type de sauvegarde du d20 : celui du placeable s'il en nomme un, sinon celui de la fiche.
func get_trap_save_type_d20() -> GameConstants.TypeSauvegarde:
	if trap_save_type_d20 != GameConstants.TypeSauvegarde.AUCUNE:
		return trap_save_type_d20
	return trap.save_type_d20 if trap != null else GameConstants.TypeSauvegarde.AUCUNE


## La caractéristique de sauvegarde du d100, même règle.
func get_trap_save_ability_d100() -> GameConstants.Abilities:
	if trap_save_ability_d100 != GameConstants.Abilities.NONE:
		return trap_save_ability_d100
	return trap.save_ability_d100 if trap != null else GameConstants.Abilities.NONE


## ==============================================================================
## CE QU'IL CONTIENT : SON BUTIN (la règle est dans `Butin`, une seule fois pour tout le projet)
## ==============================================================================

## Ce placeable a-t-il sa PROPRE table de butin ? (Au moins une entrée tirable.)
func a_une_table_propre() -> bool:
	return Butin.a_une_table_propre(table_de_tresor)


## La chance de tirer, celle du bloc qui commande. 0 = jamais.
func get_chance_effective() -> int:
	return Butin.get_chance_effective(table_de_tresor, fiche_tresor, chance_de_tresor)


## Les tirages, ceux du bloc qui commande.
func get_tirages_effectifs() -> String:
	return Butin.get_tirages_effectifs(table_de_tresor, fiche_tresor, tirages_de_tresor)


## L'OR : le sien s'il est renseigné, sinon celui de sa table partagée.
func get_or_effectif() -> String:
	return Butin.get_or_effectif(goldvalue, fiche_tresor)


## Les entrées réellement tirables.
func get_entrees_tirables() -> Array[Dictionary]:
	return Butin.get_entrees_tirables(table_de_tresor, fiche_tresor)


## Ouvre ce placeable : `{ "gold": int, "items": Array[FicheItem] }`.
func tirer_butin() -> Dictionary:
	return Butin.tirer_butin(goldvalue, table_de_tresor, fiche_tresor, chance_de_tresor, tirages_de_tresor)


## ==============================================================================
## CE QU'IL CACHE ENCORE : SON BUTIN DE FOUILLE (voir le groupe « Butin caché »)
## ==============================================================================

## Ce placeable cache-t-il quelque chose ? Il faut un `dd_fouille` ET un bloc qui dise quelque chose :
## une cache vide ne mérite pas une fouille, et `dd_fouille` à 0 veut dire « rien de caché ».
func a_un_butin_cache() -> bool:
	if dd_fouille <= 0:
		return false
	if not get_or_effectif_cache().strip_edges().is_empty():
		return true
	return not get_entrees_tirables_cache().is_empty() or not get_entrees_fixes_cache().is_empty()


## Le tirage du butin CACHÉ, même forme que `tirer_butin()`.
func tirer_butin_cache() -> Dictionary:
	return Butin.tirer_butin(goldvalue_cache, table_de_tresor_cache, fiche_tresor_cache, chance_de_tresor_cache, tirages_de_tresor_cache)


## L'OR caché : le sien s'il est renseigné, sinon celui de sa table partagée (même règle que l'autre).
func get_or_effectif_cache() -> String:
	return Butin.get_or_effectif(goldvalue_cache, fiche_tresor_cache)


## Les entrées cachées réellement tirables (voir la règle du butin, dans `Butin`).
func get_entrees_tirables_cache() -> Array[Dictionary]:
	return Butin.get_entrees_tirables(table_de_tresor_cache, fiche_tresor_cache)


## Les entrées cachées TOUJOURS données (voir `TableDonjon.get_entrees_fixes`).
func get_entrees_fixes_cache() -> Array[Dictionary]:
	return Butin.get_entrees_fixes(table_de_tresor_cache, fiche_tresor_cache)
