@tool
class_name FichePlaceable
extends Resource


## Menu de `statut_utilisation`, calculé depuis le catalogue : la fiche est `@tool` pour que
## l'inspecteur construise son instance et appelle cette fonction (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "statut_utilisation":
		MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())

## Un placeable : tout ce qui peut se trouver sur une case du donjon — un coffre, un autel, une
## statue, un levier, une dalle, une porte (voir `CodesDonjon`).
##   • ce qu'il est et comment il se voit : `code`, `texture`, `est_face`, `bloque_le_passage`,
##     `is_hidden` / `seuil_detection` pour ce qui reste invisible avant d'être trouvé ;
##   • ce qu'il contient : le bloc de butin de `FicheEntite`, mêmes champs et mêmes règles ;
##   • ce qu'il fait : `trap`, une `FichePiege`, et les dépassements `trap_*`, qui l'emportent CHAMP
##     PAR CHAMP sur la fiche du piège.
##
## La définition est ici, l'état dans `GameState` (coffres_ouverts, pieges_declenches,
## serrures_ouvertes) : voir `FicheBoutique`, `FicheTresor`.

@export_group("Identité")
## L'identifiant du catalogue (slug). Il sert au partage et aux sauvegardes.
@export var id: String = ""
## Le nom que le joueur lit (journal, fiche de la case).
@export var nom: String = ""
## Ce que le joueur lit sur la fiche du placeable. Aucune règle ne la lit.
@export_multiline var description: String = ""
## Le code de case de ce placeable (« A », « AUTEL », « COFFRE », « C1 »…) : celui qu'on écrit dans
## la grille. Voir `CodesDonjon` — un code se lit par FAMILLE.
@export var code: String = ""
## Ce que le joueur lit en arrivant dessus (ou en l'ouvrant). Vide = celui des règles.
@export_multiline var text_message: String = ""

@export_group("Apparence")
## L'image du placeable. Elle remplace celle du code.
@export var texture: Texture2D
## L'image qui remplit la face, quand le placeable en occupe une (porte dérobée, herse, fresque) :
## le pendant de `texture`, sur toute la largeur du panneau.
##
## Elle décide aussi de la façon de se montrer : avec une `texture_face`, le placeable EST la face
## (rien ne se dresse devant, la face prend son image — voir `VueCouloir3D._ajouter_face`) ; sans, il se
## DRESSE devant son mur (un autel, une statue). La ressource prime sur l'image du code de la case, et un
## placeable caché non révélé ne montre rien.
@export var texture_face: Texture2D
## Vrai = le placeable occupe la FACE que l'on regarde (une porte, un autel massif, une statue) et
## bouche la vue, comme un mur. Faux = il est POSÉ AU SOL (un coffre, une dalle, un levier).
## Avec un `modele` 3D, il est alors posé contre la face au lieu du centre de la case. Voir
## `CodesDonjon.bouche_la_vue`.
@export var est_face: bool = false
## Vrai = on ne peut pas TRAVERSER tant qu'il n'est pas ouvert (une porte, une herse, une grille) :
## un coffre ouvert (`coffres_ouverts`) ou une serrure cédée (`serrures_ouvertes`) laisse passer.
## Faux = on marche dessus ou à côté (un coffre, une statue, un levier). Pendant de `est_face` pour
## les RÈGLES : voir, c'est `est_face` ; passer, c'est ceci.
@export var bloque_le_passage: bool = false
## La couleur du placeable sur la mini-carte, une fois révélé. Vide (alpha 0) = aucune.
@export var couleur_carte: Color = Color(0, 0, 0, 0)
## LE MODÈLE 3D du placeable (un glTF importé : glissez ici le `.gltf` du pack). Quand il est renseigné, il
## remplace les images : posé au centre de la case et tourné vers le joueur (est_face faux), ou plaqué sur la face
## à la manière d'une porte (est_face vrai). Vide = le placeable reste en image (ou le code garde son objet).
@export var modele: PackedScene
## Le modèle quand le placeable est OUVERT (un coffre fermé / ouvert) : la vue montre `modele`, puis
## `modele_ouvert` dès que la case est dans les coffres ouverts — le même état que le code « C ». Vide = un seul.
@export var modele_ouvert: PackedScene

@export_group("Chose cachée")
## Vrai = le placeable est INVISIBLE tant qu'on ne l'a pas repéré : une porte dérobée, une trappe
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
## crochetage ouvre. C'est un identifiant, pas une référence : la fiche de la clé peut changer de
## nom sans casser le donjon. C'est aussi le « key_required » booléen que rend `a_une_cle_requise()`,
## en plus précis puisqu'il nomme la clé.
@export var cle_requise: String = ""
## La solidité : la difficulté pour ENFONCER ce placeable quand personne ne sait crocheter (une
## porte qu'on épaules, une herse qu'on force). 0 = rien à enfoncer (le défaut). Difficulté de d20,
## comme `save_type_d20` : le d100 a ses propres seuils.
@export var dd_solidite_d20: int = 0

@export_group("Piège porté")
## Le piège du placeable : une `FichePiege` posée sur un coffre, un levier, une dalle qui cède.
## Un placeable sans piège ne lit rien de ce groupe.
@export var trap: FichePiege = null
## Les dépassements priment CHAMP PAR CHAMP sur la fiche du piège, jamais par bloc.
## 0 (et AUCUNE / NONE) veut dire « je ne dis rien » : c'est la fiche qui décide.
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
## Ce que le placeable fait quand on l'active — un autel qu'on prie, une statue qu'on touche : des
## `EffetCapacite`, le vocabulaire des POUVOIRS (dégâts, soins, exécution), avec la sauvegarde propre
## à chaque effet. Vide = le placeable ne fait que ce que sa serrure, son piège et son butin disent
## (voir `Usage.utiliser`).
## `Usage` ne retient rien : la fiche peut borner la répétition (`usage_unique` /
## `usage_delai_minutes`) et l'écran retient l'heure du dernier usage dans
## `GameState.usages_placeables` (voir `Usage.est_disponible`).
@export var effets_utilisation: Array[EffetCapacite] = []
## Qui l'usage prend : `ALL` (toute la troupe — le défaut, comme un piège de case), ou UN membre au
## hasard. Voir `GameConstants.Target`.
@export var cible_utilisation: GameConstants.Target = GameConstants.Target.ALL
## L'état que l'usage inflige (un identifiant du catalogue `Statuts` : « benediction », « poison »…).
## Vide = aucun. Il porte la durée et la force de son PREMIER effet, comme l'état d'un piège.
##
## Le menu se choisit dans la liste du catalogue, demandée à `Statuts.get_ids_des_fichiers()` dans
## `_validate_property` (voir `MenusDeLInspecteur`).
@export var statut_utilisation: String = ""
## Ces quatre champs sont ceux du piège : une SOURCE qui ne dit rien laisse l'effet décider, et
## `0` / `AUCUNE` / `NONE` veut dire « je ne dis rien ».
@export var autorise_sauvegarde_utilisation: bool = false
## La difficulté du jet de sauvegarde de l'USAGE (0 = « je ne dis rien », l'effet décide).
@export var dd_sauvegarde_utilisation: int = 0
## Le type de sauvegarde du d20 pour l'usage (`AUCUNE` = l'effet décide).
@export var save_type_d20_utilisation: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Le pendant d100 des deux champs ci-dessus (`NONE` = l'effet décide).
@export var save_ability_d100_utilisation: GameConstants.Abilities = GameConstants.Abilities.NONE
## Le niveau d'effet de l'usage, pendant de celui du piège (voir `FichePiege.niveau_effet`) : le même
## état du catalogue, posé avec un niveau (une bénédiction plus forte, une malédiction qui pèse
## double).
## 0 veut dire « je ne dis rien » : c'est la valeur de tout l'existant.
## C'est `FicheEntite.appliquer_statut` qui lit le niveau ; cette fiche ne fait que le transmettre.
@export var niveau_effet_utilisation: int = 0
## Combien de fois on peut l'activer — deux champs, le premier l'emporte :
##  • `usage_unique` : UNE SEULE FOIS pour toute la partie — un autel prié reste prié ;
##  • `usage_delai_minutes` : on peut y revenir, mais pas avant ce délai, en minutes de JEU (un autel
##    qui bénit une fois par heure met 60). 0 = à volonté, autant de fois qu'on veut.
## Ces champs bornent le geste sans l'empêcher : `Usage` reste sans mémoire, et l'écran inscrit
## l'heure du dernier usage dans `GameState.usages_placeables` (elle voyage avec la sauvegarde).
@export var usage_unique: bool = false
## Le délai entre deux usages, en minutes de JEU (0 = à volonté, autant de fois qu'on veut).
@export var usage_delai_minutes: float = 0.0

@export_group("Butin")
## Le même bloc que `FicheEntite` — mêmes champs, mêmes règles, une seule implémentation
## (voir `Butin`) : une table propre à ce placeable, ou une `FicheTresor` partagée par vingt
## coffres. `goldvalue` vide = celui de la table partagée.
##
## Forme de `table_de_tresor` (une entrée par objet possible) :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « item » — la ressource `FicheItem` ; « poids » — un int : 0 = JAMAIS ;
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
## Le butin supplémentaire : celui qu'une FOUILLE peut encore trouver, une fois le placeable ouvert
## ou examiné — un double fond, une bourse sous la dalle.
## Ce sont les MÊMES cinq champs que le bloc ci-dessus et les mêmes règles (voir `Butin`) : le
## spécifique prime par bloc, l'or se lit par champ, une entrée peut être « toujours » donnée.
## `dd_fouille` à 0 = il n'y a rien de caché (le défaut) : c'est lui qui décide si ce bloc existe.
## `table_de_tresor_cache` a exactement la forme de `table_de_tresor` (voir le groupe « Butin ») :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`.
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

@export_group("Gardien")
## LA RENCONTRE FIXE DE CE PLACEABLE : le gardien qu'on affronte en arrivant sur sa case. C'est la
## forme d'une valeur de `DonjonEtage.rencontres_fixes`, une liste de groupes :
##     [ { "fiche": FicheEntite, "quantite": int, "distance": GameConstants.Distance }, … ]
## — `distance` est l'énuméré `GameConstants.Distance`, pas un nombre de cases.
##
## C'est le donjon qui la joue, sur une case de la famille `CodesDonjon.BOSS` : la rencontre du
## PLACEABLE PRIME sur celle de l'étage (`DonjonEtage.rencontres_fixes`, l'ancienne forme par case),
## qui reste lue quand le placeable n'en porte pas. Une fois le combat lancé, la case entre dans
## `GameState.boss_vaincus` comme avant. Vide = ce placeable n'est pas un gardien : une case « B »
## sans rencontre reste silencieuse.
@export var rencontre_fixe: Array[Dictionary] = []

@export_group("Audio")
## Le SON de ce placeable quand on l'active (un coffre qui s'ouvre, un levier, un autel — voir
## `dungeon.gd::_on_bouton_activer_pressed`), ou quand on FRANCHIT la porte qu'il porte. VIDE (le défaut) =
## le repli générique de la configuration (`ConfigurationPartie.son_porte_generique` pour une porte, rien
## pour un autre placeable). Voir `Son.jouer_le_son_de_porte`.
@export var son_usage: AudioStream = null
## Le SON de ce placeable VERROUILLÉ : joué quand on ESSAIE de l'ouvrir ou de le franchir alors que sa
## serrure n'a pas cédé (ou que sa clé manque) — la porte reste fermée et rien ne se déclenche. VIDE (le
## défaut) = le repli générique `ConfigurationPartie.son_verrouille_generique`. Voir
## `Son.jouer_le_son_de_verrouille`.
@export var son_verrouille: AudioStream = null
## Le SON du PIÈGE porté par ce placeable (`trap`), joué au moment où il SE DÉCLENCHE à l'usage — d'abord
## ce champ, sinon celui de la fiche du piège (`FichePiege.son`), sinon le repli générique
## `ConfigurationPartie.son_piege_generique`. VIDE (le défaut) = le piège de la fiche décide. Voir
## `Son.jouer_le_son_de_piege`.
@export var son_piege: AudioStream = null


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
## CE QU'IL GARDE : SA RENCONTRE (un gardien — voir `rencontre_fixe`)
## ==============================================================================

## Ce placeable est-il un GARDIEN ? (Il porte une rencontre fixe à jouer quand on arrive sur sa case.)
func a_une_rencontre() -> bool:
	return not rencontre_fixe.is_empty()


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


## ⭐⭐⭐ CE PLACEABLE PORTE-T-IL UN TRÉSOR À LUI ? (Table propre, fiche de trésor citée non vide, ou or qui
## donne quelque chose — voir `Butin.a_un_tresor`.) C'est le PREMIER maillon des chaînes de priorité
## (`ButinDuCombat`) : coffre et événement prennent son trésor s'il en a un, sinon celui du niveau ; le
## gardien d'un boss ajoute le sien aux dépouilles des monstres.
func a_un_tresor() -> bool:
	return Butin.a_un_tresor(goldvalue, table_de_tresor, fiche_tresor)


## ==============================================================================
## CE QU'IL CACHE ENCORE : SON BUTIN DE FOUILLE (voir le groupe « Butin caché »)
## ==============================================================================

## Ce placeable cache-t-il quelque chose ? Il faut un `dd_fouille` ET un bloc qui dise quelque chose :
## une cache vide ne mérite pas une fouille.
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


## Les entrées cachées TOUJOURS données (voir `FicheRencontre.get_entrees_fixes`).
func get_entrees_fixes_cache() -> Array[Dictionary]:
	return Butin.get_entrees_fixes(table_de_tresor_cache, fiche_tresor_cache)
