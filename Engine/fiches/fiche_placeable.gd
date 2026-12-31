class_name FichePlaceable
extends Resource


## Un placeable : tout ce qui peut se trouver sur une case du donjon — un coffre, un autel, une
## statue, un levier, une dalle, une porte (voir `CodesDonjon`).
##   • ce qu'il est et comment il se voit : `code`, `texture`, `est_face`, `bloque_le_passage`,
##     `is_hidden` / `seuil_detection` pour ce qui reste invisible avant d'être trouvé ;
##   • ce qu'il contient : le bloc de butin de `FicheEntite`, mêmes champs et mêmes règles ;
##   • ce qu'il fait : `trap`, une `FichePiege` — tout le piège vit dans SA fiche (détection, désamorçage,
##     sauvegarde, indice, seuil passif), le placeable ne recopie rien ; et son `usage` (effets d20 et
##     capacité d100), qui vit lui aussi dans chaque `EffetCapacite` / `FicheCapacite`.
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
## La difficulté pour le repérer en fouille ACTIVE (l'INVESTIGATION) — 0 = en évidence, donc rien à cacher
## (la valeur ne sert qu'avec `is_hidden`).
@export var seuil_detection: int = 0
## Le SEUIL du CHECK PASSIF de la CHOSE CACHÉE (`is_hidden`) : la PERCEPTION de l'équipe (10 + modificateur +
## bonus en d20) doit l'atteindre en arrivant à proximité pour que le groupe remarque un INDICE (`indice`),
## sans rien révéler et sans bouton (`dungeon.gd::_check_passif`). 10 = le défaut, la perception passive d'un
## personnage sans bonus. Ce seuil ne sert QU'À la chose cachée : le butin caché a le sien
## (`seuil_passif_cache`, groupe « Butin caché »).
@export var seuil_passif: int = 10
## EN d100 : la chance de base (%) et la difficulté qui la réduit, pour TOUS les tests de compétence que ce
## placeable porte (détection, serrure, solidité, indice passif du butin caché).
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) (voir ReglesD100).
@export var cible_d100: int = 60
## La difficulté d100 retirée au seuil (0 = aucune). Voir `cible_d100`.
@export var difficulte_d100: int = 0
## Ce que le groupe remarque sans rien révéler, quand le check passif de la chose cachée passe : le placeable
## `is_hidden` lui-même. Vide = un texte par défaut (`FOUILLE_INDICE_TEXTE_TEXT_3`).
@export_multiline var indice: String = ""
## Ce que l'inspection réussie de la chose cachée apprend : le message affiché quand le placeable
## `is_hidden` est révélé. Vide = un texte par défaut (`FOUILLE_DESCRIPTION_TEXT_DECOUVREZ_QUELQUE`).
@export_multiline var description_cachee: String = ""
## Vrai = le jet de DÉTECTION ACTIVE de cette chose cachée découvre AUSSI le butin caché du placeable (sans
## attendre qu'il soit utilisé/ouvert, et sans jet de `dd_fouille` séparé). Pour un placeable qui n'est pas
## utilisable comme un coffre mais qui cache simplement un butin dans un endroit : on remplit cette section
## et on découvre le butin sur cette fouille. Le d100 de ce test est celui de la chose cachée
## (`cible_d100` / `difficulte_d100`). Sans effet si `is_hidden` est faux.
@export var decouvre_le_butin_cache_aussi: bool = false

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
## Un placeable sans piège ne lit rien de ce groupe. Tout le piège (détection, désamorçage, sauvegarde,
## indice, seuil passif, cible) est dans SA fiche : rien n'est recopié ici.
@export var trap: FichePiege = null

@export_group("Usage")
## Ce que le placeable FAIT quand on l'active — un autel qu'on prie, une statue qu'on touche : des
## `EffetCapacite`, le vocabulaire des POUVOIRS (dégâts, soins, exécution). Chaque effet porte TOUT ce
## qui le concerne : sa formule, SA sauvegarde (`sauvegarde` / `stat_dd`, `si_reussite`, et sa
## difficulté `dd_fixe`), LES états qu'il pose (`statuts_infliges`) et SON niveau (`niveau_effet`).
## La fiche ne recopie RIEN de tout cela (plus de statut, de sauvegarde ni de niveau au niveau du
## placeable). Vide = le placeable ne fait que ce que sa serrure, son piège et son butin disent
## (voir `Usage.utiliser`).
## `Usage` ne retient rien : la fiche peut borner la répétition (`usage_unique` /
## `usage_delai_minutes`) et l'écran retient l'heure du dernier usage dans
## `GameState.usages_placeables` (voir `Usage.est_disponible`).
@export var effets_utilisation: Array[EffetCapacite] = []
## EN d100 SEULEMENT : la CAPACITÉ DU CLASSEUR qui porte l'ATTAQUE ET L'EFFET de l'usage — un pouvoir / sort
## comme ceux des monstres (`parametres_d100` : jet de touche, seuil, dégâts, élément, état, second jet — et
## ses `effets`). Le placeable la résout COMME UN POUVOIR (`ActionsDeCombat.lancer_une_capacite`), avec une
## source neutre : aucune caractéristique ne s'y ajoute, seules les colonnes de la capacité comptent. Le d20
## l'ignore (il a ses `effets_utilisation`). Vide = en d100 aussi le placeable retombe sur ses
## `effets_utilisation`.
@export var capacite_d100: FicheCapacite = null
## Qui l'usage prend : `ALL` (toute la troupe — le défaut, comme un piège de case), ou UN membre au
## hasard. Voir `GameConstants.Target`.
@export var cible_utilisation: GameConstants.Target = GameConstants.Target.ALL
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
## Le butin supplémentaire : celui qu'une FOUILLE peut encore trouver, une fois le placeable UTILISÉ ou
## OUVERT — un double fond, une bourse sous la dalle. Il a son PROPRE couple indice passif / texte de découverte
## / seuil passif (`texte_indice` / `texte_decouvert` / `seuil_passif_cache`) : rien n'est emprunté au groupe
## « Chose cachée ». Le jet passif n'a lieu qu'après usage / ouverture, et la fouille active non plus.
## Cas particulier : un placeable `is_hidden` avec `decouvre_le_butin_cache_aussi` (groupe « Chose cachée »)
## réunit la découverte du butin sur le jet de la chose cachée, sans usage ni `dd_fouille` séparé.
## Ce sont les MÊMES cinq champs de contenu que le bloc ci-dessus et les mêmes règles (voir `Butin`) : le
## spécifique prime par bloc, l'or se lit par champ, une entrée peut être « toujours » donnée.
## `dd_fouille` à 0 = il n'y a rien de caché (le défaut), SAUF le cas `decouvre_le_butin_cache_aussi` avec
## `is_hidden` : le seuil de fouille actif est alors remplacé par le jet de détection de la chose cachée.
## `table_de_tresor_cache` a exactement la forme de `table_de_tresor` (voir le groupe « Butin ») :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`.
@export var dd_fouille: int = 0
## Le SEUIL du CHECK PASSIF du butin caché : la PERCEPTION de l'équipe doit l'atteindre pour que le groupe
## remarque un indice (`texte_indice`). Le jet n'a lieu qu'une fois le placeable utilisé ou ouvert, et tant que
## la cache n'est pas trouvée. 10 = le défaut.
@export var seuil_passif_cache: int = 10
## Ce que le groupe remarque au check passif du butin caché, sans rien révéler. Vide = un texte par défaut
## (`FOUILLE_INDICE_BUTIN_CACHE_TEXT`).
@export_multiline var texte_indice: String = ""
## Ce que raconte la découverte du butin caché, quand la fouille (ou le jet de chose cachée réuni) le trouve.
## Vide = la phrase par défaut (`FOUILLE_BUTIN_CACHE_TEXT`).
@export_multiline var texte_decouvert: String = ""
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
	return not effets_utilisation.is_empty() or capacite_d100 != null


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

## Ce placeable cache-t-il quelque chose ? Il faut un `dd_fouille` (ou le cas réuni
## `is_hidden` + `decouvre_le_butin_cache_aussi`) ET un bloc qui dise quelque chose : une cache vide ne
## mérite pas une fouille.
func a_un_butin_cache() -> bool:
	if dd_fouille <= 0 and not (is_hidden and decouvre_le_butin_cache_aussi):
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
