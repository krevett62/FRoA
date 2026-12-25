@tool
class_name FicheCapacite
extends Resource


## ⭐⭐⭐⭐⭐ LES MENUS QUE CETTE FICHE PROPOSE À L'ÉDITEUR, CALCULÉS DEPUIS LEUR CATALOGUE (25 déc. 2026).
##
## ⚠️⚠️ ELLE EST `@tool` POUR CELA, ET RIEN D'AUTRE : l'inspecteur de Godot ne construit pas d'instance d'un script qui
## ne l'est pas, donc il n'appellerait jamais cette fonction — et sans elle, les deux champs ci-dessous n'auraient AUCUN
## menu, leur liste n'étant plus recopiée dans une annotation. ⭐ L'auteur a mesuré que ça marche (« Le @tool
## fonctionne! »), après l'essai fait sur `EffetCapacite`, et a demandé de généraliser.
##
## ⭐ DEUX CHAMPS ICI, DEUX CATALOGUES : les TYPES (les mots du moteur PLUS les états écrits, réunis par
## `Statuts.get_vocabulaire_des_types_d_effet`) et la CATÉGORIE DU TRIANGLE SRPG (`GameConstants.CATEGORIES_SRPG`).
## Voir `MenusDeLInspecteur` pour l'écriture du `hint_string`.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"types":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		"srpg_categorie":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_SRPG)
		# ⚠️⚠️ ET LES QUATRE CHAMPS D'ÉTAT PARLENT LE VOCABULAIRE DES ÉTATS, PAS CELUI DES TYPES (25 déc. 2026) : des
		# identifiants de `Statuts` (« poison », « sleep »), jamais un type de dégâts. ⚠️ Les deux couples se
		# ressemblent — c'est justement pourquoi l'un propose les 62 mots des `types` et l'autre les 34 ÉTATS.
		"statut_inflige":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statut_soigne":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statuts_soignes":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statuts_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())

@export_group("Général")
## L'identifiant de la capacité (le slug) : c'est lui que les fiches, les dons, les objets, les patrons et les sauvegardes citent.
@export var id: String = ""
## Le nom que le joueur lit (menu des sorts ou des aptitudes, journal, info-bulle).
@export var nom: String = "Boule de feu"
## Ce que le joueur lit sur la fiche de la capacité.
@export_multiline var description: String = "Inflige des dégâts de feu à un groupe d'ennemis."
## ⭐⭐⭐ LES APTITUDES (décision de l'auteur, 18 déc. 2026 : « oui on peut essayer comme ça, mais je pense que
## certaines capacités devront être codées en dur, peut-être en utilisant le champ de script comme pour les IA
## spécifiques »). Une aptitude est une CAPACITÉ DU CATALOGUE comme les autres : elle se donne par la classe
## (`DefinitionClasse.capacites`) ou par un don, elle a un nom, un coût — et sa CATÉGORIE la range dans le menu
## « Compétences & Aptitudes » au lieu de la liste des sorts.
##
## ⭐⭐⭐ TOUT SE JOUE SUR CE MOT : `categorie` = « Aptitude », et le reste du jeu suit — l'entrée n'apparaît plus
## dans les sorts (voir FicheEntite.get_capacites_a_proposer_en_combat), elle apparaît dans les aptitudes (voir
## ActionsDeCombat.aptitudes_possibles). ⚠️ La valeur s'ajoute EN FIN : c'est une chaîne, donc rien à convertir,
## mais on garde l'ordre pour que le menu de l'inspecteur ne bouge pas sous les doigts de l'auteur.
const CATEGORIE_APTITUDE: String = "Aptitude"

## ⭐⭐⭐ LA CINQUIÈME CATÉGORIE : « Objet » (21 déc. 2026 — demande de l'auteur : « le type objet dont je ne suis
## pas sûr comment le faire paraître comme "provenant" d'un objet »). Un pouvoir qu'un OBJET porte — la dynamite,
## une baguette — se déclare ici, et le moteur en déduit tout seul le mot « objet » dans ses types (voir
## `ReglesCombat.types_de_l_effet`) : une sauvegarde forcée par cet objet est donc reconnue par un bonus qui
## écrit « objet », exactement comme un sort l'est par « spell ».
##
## ⚠️ ELLE S'AJOUTE EN FIN, comme la constante des aptitudes le rappelle : c'est une chaîne, donc rien à
## convertir, mais l'ordre du menu de l'inspecteur ne doit pas bouger sous les doigts de l'auteur.
@export_enum("Sort", "Compétence", "Don", "Aptitude", "Objet") var categorie: String = "Sort"
## ⭐⭐⭐ LE PATRON D'UNE CAPACITÉ CODÉE EN DUR (18 déc. 2026) : le NOM du comportement que le moteur connaît,
## exactement comme `FicheEntite.script_ia` porte « SC_Zio » pour l'IA d'un monstre. Le carrefour est
## `Engine/patrons/patrons_de_capacite.gd` — c'est lui qui dit ce que chaque patron produit, et les deux écrans l'interrogent.
##
## ⭐⭐⭐ SON CONTRAT EST CELUI DU CLASSEUR, mot pour mot (voir `Engine/patrons/ia_specifiques.gd`, qui le cite) :
##     • VRAI  = le patron a TOUT fait — l'exécution s'arrête là (le coût, les résistances et les effets génériques
##       ne s'ajoutent pas) ;
##     • FAUX  = le patron a fait SA part — ou rien —, et le générique continue EN PLUS (les effets de la fiche, une
##       IA normale, ce qu'un objet porte…).
## C'est ce qui permet à un sort vraiment particulier de n'être que du code, à une capacité ordinaire de mélanger
## les deux, et à un objet d'être « scripté » en lui donnant une capacité à patron.
##
## ⚠️ VIDE = CAPACITÉ PUREMENT DE DONNÉES (le cas de tout le catalogue aujourd'hui), et ce champ NE PEUT PAS
## s'appeler « script » : Godot le réserve sur toute Resource, et `@export var script: String` REFUSE de compiler.
@export var patron: String = ""
## ⭐⭐⭐ L'ICÔNE DE LA CAPACITÉ (demande de l'auteur, 18 déc. 2026 : « si on veut attribuer une icône dans les
## sous-menus on ajoute un champ icon dans la ficheCapacite exactement comme pour la ficheItem »). ⚠️ ELLE EST
## FACULTATIVE ET VIDE PARTOUT AUJOURD'HUI : une capacité sans image s'affiche comme avant, avec son seul mot.
## Le pendant exact est `FicheItem.icon`, et les deux sont lus au même endroit — les entrées du menu des pouvoirs.
@export var icon: Texture2D
## ACTIF (on la lance) ou PASSIVE (elle s'applique tant qu'on la porte) — voir `GameConstants.TypeCapacite`.
@export var type: GameConstants.TypeCapacite = GameConstants.TypeCapacite.ACTIF
## Système de coût de la capacité. C'est LUI qui choisit la mécanique :
## MP (mana), SP (stamina), SLOT (emplacement de sort, à la D&D/Wizardry),
## ATWILL (gratuit, sans limite), ENCOUNTER et DAILY (usages limités),
## RECHARGE (usages puis regagnée au fil des tours), NONE (aucun coût).
## Aucune de ces règles n'est codée ailleurs : voir FicheEntite.peut_lancer / payer_cout.
@export var cost: GameConstants.AbilityCost = GameConstants.AbilityCost.SLOT
## Le niveau minimum pour se la voir proposer (1 = accessible tout de suite).
@export var niveau_requis: int = 1
## La classe de cette capacité, en UNE seule (`ALL` = toutes) : la forme simple, à côté de la liste `classes` — les deux se lisent ensemble (voir `get_classes`).
@export var classe: GameConstants.Classes = GameConstants.Classes.ALL
## ⭐⭐ LES CLASSES DONT CE SORT FAIT PARTIE, EN PLUS (demande de l'auteur, 9 déc. 2026 : « il faudrait
## élargir le champ "classe" des capacités à un Array car un même sort peut faire partie de plusieurs
## listes »). `classe` reste la forme SIMPLE — une seule classe, celle qu'écrivent les fichiers déjà
## importés — et les deux se lisent ENSEMBLE : voir get_classes.
@export var classes: Array[GameConstants.Classes] = []
## ⭐⭐ LA RACE DONT CE POUVOIR EST LE TRAIT, EN UNE SEULE (`ALL` = aucune en particulier, le défaut du
## catalogue) : la forme SIMPLE, à côté de la liste `races` — les deux se lisent ENSEMBLE (voir `get_races`),
## exactement comme `classe` et `classes`.
@export var race: GameConstants.Races = GameConstants.Races.ALL
## ⭐⭐ LES RACES DONT CE POUVOIR EST LE TRAIT, EN PLUS : le pendant de `classes` pour l'ESPÈCE, un même trait
## pouvant appartenir à plusieurs peuples. ⚠️ `ALL` n'y entre pas non plus — « aucune race en particulier »,
## et non « toutes » — c'est la même règle que pour les classes (voir `appartient_a_la_race`).
@export var races: Array[GameConstants.Races] = []
## À quel SYSTÈME DE RÈGLES ce pouvoir appartient (d20 ou d100). Les deux ne se mélangent pas
## dans une partie, mais un catalogue se construit pour les deux et se range par système :
## c'est ce champ qui les distingue. En d100, les paramètres du groupe « Second système »
## ci-dessous sont lus par le moteur ; en d20, ils sont ignorés.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## ⭐ CAPACITÉ HORS RÈGLES (le « placeholder ») : elle est GARDÉE POUR MÉMOIRE, et le moteur ne la
## touche jamais.
##
## Elle sert à ce qu'on ne sait pas encore reproduire : un trait de monstre de 5e (« Magic
## Resistance », « Legendary Resistance »), une action qui n'est pas une attaque, un sort dont aucun
## effet n'a pu être lu (« Prestidigitation », « Light », « Mage Armor »). Ces capacités sont
## ÉCRITES sur la fiche avec leur description — la fiche doit pouvoir les montrer — mais elles ne se
## lancent pas, ne se paient pas, ne partent jamais dans une salve, et l'IA ne les voit pas.
##
## ⚠️ LE SEUL VERROU EST FicheEntite.peut_lancer(), qui rend faux : par lui passent la liste des
## capacités utilisables, le menu de magie, les attaques de base et le repli de l'IA. Il n'y a donc
## AUCUN test à ajouter ailleurs pour qu'une capacité hors règles se tienne tranquille — et le jour
## où le moteur saura la jouer, il suffira d'effacer ce drapeau.
@export var unused_placeholder: bool = false

@export_group("Coût & Ciblage")
## Le mana dépensé au lancement, quand le coût de la capacité est MP (voir `cost`).
@export var cout_mana: int = 5
## L'endurance dépensée au lancement, quand le coût de la capacité est SP (voir `cost`).
@export var cout_stamina: int = 0
## ⭐⭐⭐ COMPOSANTES DE SORT consommées au lancement (demande de l'auteur, 6 déc. 2026) : « pour lancer un
## sort qui coûterait des composantes on doit avoir au moins X composantes en réserve (et le sort les
## consomme) ; ce sera utile pour limiter les sorts trop puissants ».
## ⚠️ 0 = ce sort n'en veut pas, et c'est le cas de TOUS les pouvoirs du catalogue : le verrou ne sert
## qu'aux sorts qu'on décide de limiter (voir GameState.get_cout_en_composantes).
@export var cout_composantes: int = 0
## Niveau de l'emplacement de sort dépensé (cost = SLOT)
@export var niveau_slot: int = 1
## Nombre d'usages autorisés par rencontre ou par jour (cost = ENCOUNTER / DAILY).
## ⚠️ Lu aussi par RECHARGE : c'est le nombre d'usages avant de devoir regagner la capacité.
@export var usages_max: int = 1
## TAUX DE RECHARGE, en pourcentage (cost = RECHARGE) : au début de chacun de ses tours, le porteur
## de la capacité lance 1d100, et un résultat STRICTEMENT inférieur à ce taux la lui rend pour le
## tour suivant. 0 % = jamais regagnée (une seule fois par combat), 100 % = à tous les coups (sauf
## un 100 pile).
##
## C'est la mécanique des souffles et des pouvoirs de monstre « recharge 5-6 » : sur un d6, 5 ou 6
## font 2 chances sur 6, soit 33 %. Ignoré pour tous les autres coûts.
@export_range(0, 100) var recharge_rate: int = 0
## QUI la capacité vise dans l'écran de choix : un ennemi, un groupe d'ennemis, un allié, soi-même, tout le camp… (`GameConstants.Target`). Voir `cible_plateau`, qui dit ce que le PLATEAU prend case par case.
@export var cible: GameConstants.Target = GameConstants.Target.ENEMY_GROUP
## PORTÉE de la capacité, en LIGNES de combat (voir GameConstants.Distance, dont les commentaires
## donnent exactement cette lecture) : CLOSE n'atteint que le contact, MEDIUM va jusqu'à la seconde
## ligne, LONG porte partout. LONG est le défaut, et c'est celui de la magie.
##
## ⚠️ La portée appartient à la CAPACITÉ, pas à son porteur : une boule de feu garde la même portée
## que ce soit un magicien ou un pit fiend qui la lance. Ce qui change de porteur à porteur, c'est ce
## qu'elle COÛTE — voir FicheEntite.cout_capacites.
@export var portee: GameConstants.Distance = GameConstants.Distance.LONG
## Poids d'utilisation par l'IA : quand une créature connaît plusieurs pouvoirs, c'est ce nombre
## qui départage les tirages (la colonne « RandomVal » du classeur d'origine). 1 = neutre.
@export var poids_ia: int = 1

# --- TRIANGLE DES ARMES (SRPG) ---
@export_group("Triangle des armes (SRPG)")
## ⭐⭐⭐⭐ LA CATÉGORIE DE CE POUVOIR, POUR LE TRIANGLE (demande de l'auteur, 22 déc. 2026 : « on va avoir besoin de
## rajouter les fameuses catégories sur les items et capacités pour le "triangle" des armes. Il nous faudra une variable
## srpg_categorie et deux array srpg_effective_vs et srpg_weak_vs (des string dans lesquels je pourrais taper ce que je
## veux) »).
##
## ⚠️⚠️ C'EST UNE CHAÎNE, COMME SUR LES OBJETS, ET ELLE LE RESTE (22 déc. 2026) : un vrai `enum` (des entiers) se
## heurterait à la RÈGLE DES ÉNUMÉRÉS DE CE PROJET (« on ajoute à la fin »), parce qu'un `.tres` garde la VALEUR de
## l'énuméré — insérer une catégorie au milieu re-pointerait en silence tout ce qui est déjà réglé. Une chaîne s'élargit
## dans n'importe quel ordre.
## ⭐⭐ ET L'ÉDITEUR EN FAIT UN MENU DÉROULANT, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : c'est ce qui supprime le
## seul piège du vocabulaire libre — une faute de frappe ne casse rien, elle fait que l'avantage ne se déclenche JAMAIS,
## en silence. ⚠️ La liste vit dans `GameConstants.CATEGORIES_SRPG` et NULLE PART AILLEURS : la fiche la demande dans son
## `_validate_property` (voir `MenusDeLInspecteur`), et `Tests/test_triangle_des_armes.gd` vérifie que les trois champs
## qui la proposent s'accordent bien avec elle.
##
## ⚠️ ELLE EST LE PENDANT EXACT DE `FicheItem.srpg_categorie` : les deux se lisent ENSEMBLE, et c'est ce qui permet à un
## même triangle de parler d'une épée comme d'une boule de feu (la règle qui les comparera — l'arme tenue en main droite
## contre ce que la cible encaisse — n'est pas encore écrite, et c'est voulu : elle attend l'équilibrage de l'auteur).
##
## ⚠️ LAISSER LA CASE VIDE (le défaut) TIENT LE POUVOIR EN DEHORS DU TRIANGLE : ni avantage, ni faiblesse. C'est le cas
## de TOUT le catalogue d'aujourd'hui, qui ne change donc pas d'un pouce.
@export var srpg_categorie: String = ""
## ⭐⭐⭐⭐⭐ LES EFFETS CONDITIONNELS DE CE POUVOIR (22 déc. 2026) : ce qu'il gagne ou perd selon CE QU'IL AFFRONTE —
## une catégorie du triangle, une race, une classe. C'est le pendant exact de `FicheItem.effets_conditionnels`, et le
## même objet de données (`EffetConditionnel`) : le triangle doit se lire pareil des deux côtés.
##
## ⚠️⚠️ ILS REMPLACENT `srpg_effective_vs` / `srpg_weak_vs` (décision de l'auteur, 22 déc. 2026) : ces tableaux
## disaient QUI est favori, la VALEUR restait dans le code, et c'est ce qu'il a refusé.
@export var effets_conditionnels: Array[EffetConditionnel] = []


## ⭐⭐⭐ CE POUVOIR EST-IL FAVORISÉ CONTRE CETTE CATÉGORIE ? L'ancienne porte, gardée telle quelle : même question,
## même nom, mais la réponse se lit maintenant dans les entrées conditionnelles du pouvoir.
func est_efficace_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FORT, categorie)


## ⭐⭐⭐ …ET DÉFAVORISÉ CONTRE CELLE-CI ? Le pendant exact, lu par la même règle.
func est_faible_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FAIBLE, categorie)


## CETTE CATÉGORIE PARLE-T-ELLE DE CE POUVOIR, DE CE CÔTÉ-LÀ ? Une seule lecture pour les deux portes ci-dessus, et
## elle interroge les entrées — donc les mêmes mots, comparés pareil que sur les objets.
func l_avantage_contre(avantage_voulu: EffetConditionnel.Avantage, categorie: String) -> bool:
	for entree in effets_conditionnels:
		if entree != null and entree.parle_de_cette_categorie(avantage_voulu, categorie):
			return true
	return false


## La comparaison d'un mot à une liste — écrite une seule fois pour les deux listes (voir `est_efficace_contre`).
## ⚠️ Une catégorie VIDE ne se compare à rien : elle rend faux au lieu de tomber sur les lignes vides d'une liste.
func _la_categorie_est_dans(liste: Array[String], categorie: String) -> bool:
	var cherche := categorie.strip_edges()
	if cherche.is_empty():
		return false
	for entree in liste:
		if entree.strip_edges().nocasecmp_to(cherche) == 0:
			return true
	return false

@export_group("Liste des Effets")
## Les effets de la capacité — la liste que lit le moteur quand elle porte (voir `get_effets_pour`, qui choisit selon l'issue du coup).
@export var effets: Array[EffetCapacite] = []
## Effets qui ne s'appliquent QUE si le coup a porté (le jet de touche a réussi). Une capacité
## qui ne fait aucun jet les applique comme les autres : voir get_effets_pour().
@export var effets_hit: Array[EffetCapacite] = []
## Effets qui ne s'appliquent QUE si le coup a raté : la traînée de feu d'un sort manqué, le
## poison qui gicle d'une lame qui mord à côté. Vide = un coup raté ne fait rien de plus.
@export var effets_miss: Array[EffetCapacite] = []
## État du catalogue infligé à la cible quand la capacité porte (Statuts.get_ids()).
## Ex. : une morsure d'araignée inflige « poison », un sort de givre « etourdissement ».
## Vide = aucun état.
##
## ⚠️⚠️ C'EST LA FORME ANCIENNE, CELLE DE L'ÉTAT UNIQUE — et elle est TOUJOURS LUE (les colonnes du
## classeur, les pouvoirs écrits à la main). Depuis le 18 déc. 2026, un état vit AUSSI dans l'effet qui
## le porte (`EffetCapacite.statut_inflige`) : c'est ce qui donne à chaque état SA chance, sa sauvegarde
## et sa vie propres, et ce qui permet à un même coup d'en poser plusieurs (« paralysie 30 %, mort
## 5 % »). ⭐ Le même état dans les deux endroits n'est posé qu'UNE fois : dès qu'un effet le porte, ce
## champ se tait (voir ApplicationEffets.etats_portes_par_les_effets).
##
## ⚠️ Un pouvoir neuf écrit son état DANS SON EFFET, pas ici.
@export var statut_inflige: String = ""
## ⭐⭐ LE NIVEAU D'EFFET QUE LA CAPACITÉ DONNE À CET ÉTAT (voir EffetCapacite.formule_effective) :
## « je pose un poison de niveau 3 » ⇒ ses effets de base comptent trois fois. 0 = aucun niveau, le cas
## de tout ce qui existe — un état qui ne s'en sert pas ne change donc pas d'un pouce.
##
## ⚠️ C'est le CATALOGUE DE L'ÉTAT qui dit ce que ce nombre multiplie : le « 1d3 par tour » d'un poison
## vit dans les effets du statut, pas ici. La capacité ne fait que prêter sa force à l'instant où elle
## le pose — c'est ce qui permet à deux doses du même état de coexister, chacune avec la sienne.
@export var niveau_effet: int = 0
## LES ÉTATS DU CATALOGUE QUE LA CAPACITÉ SOIGNE (le pendant de `statut_inflige`) : l'Antidote qui
## lève un poison, le sort de « Anti » du classeur d'origine.
##
## ⭐ C'est une LISTE, et c'est le cas GÉNÉRAL — un remède qui n'en lève qu'un est une liste d'un
## seul. Aucun remède n'a donc besoin d'un effet à lui pour dire « je lève ceci ET cela » :
## l'Elixir of Health de 5e, qui délivre du poison, de la maladie, de la paralysie et de la
## pétrification, écrit ses quatre identifiants ici. Le vocabulaire est celui du catalogue
## (`Statuts.get_ids()`), le même que `statut_inflige` et `statuts_immunises`.
##
## ⭐ DEUX VALEURS PARTICULIÈRES, à côté des identifiants, disent « tout » en deux PORTÉES :
##   • `TOUS_LES_STATUTS`             = « * » — tout, SANS exception (la SolDew, qui relève un mort) ;
##   • `TOUS_LES_STATUTS_DES_VIVANTS`  = « all-status_alive » — tout SAUF ce qui appartient aux morts,
##     c'est-à-dire « Mort » et « Cendres », que le catalogue marque `reserve_aux_morts`. C'est la
##     délivrance complète d'un vivant : un remède qui purifie sans jamais ranimer ni ressusciter.
## Le drapeau `soigne_tous_les_statuts` ci-dessous reste la forme la plus large, et vaut « * ».
const TOUS_LES_STATUTS := "*"
const TOUS_LES_STATUTS_DES_VIVANTS := "all-status_alive"
##
## ⚠️ La fiche ne VÉRIFIE pas ces identifiants (un état inconnu ne lève simplement rien) : c'est
## `Tests/test_catalogue_pouvoirs.gd` qui les confronte au catalogue, sur tout le catalogue.
@export var statuts_soignes: PackedStringArray = []
## ⚠️ LA FORME ANCIENNE, gardée pour ce qui est DÉJÀ ÉCRIT : un seul identifiant, celui que portent
## les pouvoirs du classeur importés (le « dead » du MoonDew). Elle est TOUJOURS LUE — voir
## get_statuts_soignes — mais une capacité neuve remplit la liste ci-dessus.
@export var statut_soigne: String = ""
## La capacité peut VISER UN MORT (le P_DEAD du classeur, le `target_dead` des listes d'états) :
## un sort qui relève, une parole qui interroge un cadavre, une résurrection. Sans ce drapeau, une
## cible à 0 PV est simplement refusée par les règles (« valide = false ») — c'est le cas de toutes
## les attaques ordinaires, qui n'ont rien à faire sur un corps.
@export var cible_les_morts: bool = false
## États du catalogue auxquels cette capacité rend INSENSIBLE (Statuts.get_ids()) : l'immunité au
## sommeil d'un elfe, celle au poison d'un mort-vivant. C'est le pendant de `statut_inflige` et de
## `statuts_soignes`, et le MÊME vocabulaire.
##
## ⚠️ Une immunité vient d'une capacité PASSIVE : elle est permanente, donc c'est la fiche qui la
## porte (voir FicheEntite.get_immunites et est_immunise_contre). Laisser vide pour tout le reste.
@export var statuts_immunises: PackedStringArray = []

## ⭐ LÈVE TOUS LES ÉTATS de la cible — le « tout statut » du classeur (la SolDew de PS4, qui ranime
## ET GUÉRIT tout). C'est la forme la plus LARGE, celle qui n'a pas de liste :
##   • `statuts_soignes` = l'Antidote, qui NOMME ce qu'il lève (un état, ou plusieurs) ;
##   • `soigne_tous_les_statuts` = la SolDew, qui ne laisse rien derrière elle.
## La fiche les lit dans cet ordre (voir LancementsDeCamp.lancer) : le plus large gagne.
@export var soigne_tous_les_statuts: bool = false

@export_group("Résistance magique & méthode de touche")
## La cible peut RÉSISTER ENTIÈREMENT, avant même qu'on lance l'attaque : un tirage de
## pourcentage contre sa Résistance Magique. Une RM de 25 = 25 % de chances de résister, et une
## cible qui résiste n'est tout simplement pas touchée (les autres cibles du groupe le sont).
## Un sort de soin laisse ceci à false.
@export var rm_enabled: bool = false
## Résistance aux sorts (d20 SEULEMENT) : la cible oppose à la capacité son niveau de RM
## (1d20 + niveau de l'attaquant + son bonus de SP contre la RM du défenseur + son bonus de RM).
## Une cible qui résiste n'est pas affectée du tout, mais les autres le sont normalement.
## Le d100 n'a pas cette notion : son RM ci-dessus EST la résistance.
@export var sr_enabled: bool = false
## Ajuste la RM de la cible POUR CE POUVOIR SEULEMENT (la fiche de la cible n'est jamais
## modifiée) : la valeur effective vaut « RM de la cible − mr_modifier ».
##   • +25 : le pouvoir est difficile à résister et transperce une RM de 100 % (elle tombe à 75).
##   • −10 : le pouvoir est au contraire plus facile à résister (100 devient 110).
## Une RM effective au-delà de 100 résiste toujours, en dessous de 0 jamais : aucun bornage.
## 0 = aucun ajustement, le cas courant.
@export var mr_modifier: int = 0
## La capacité ne fait AUCUN jet d'attaque (boule de feu, souffle de dragon). L'attaque ordinaire
## et cette variante coexistent, capacité par capacité — c'est un choix de conception, pas une
## exception. La capacité atteint alors simplement sa cible : ce sont les EFFETS qui se défendent
## chacun pour soi (EffetCapacite.sauvegarde), comme dans le VBA — une capacité peut passer ses
## dégâts pendant que son effet de statut est résisté.
@export var no_attack: bool = false
## La DÉFENSE que la capacité attaque, quand elle fait un jet d'attaque (méthode 1) : la classe
## d'armure, ou une défense de sauvegarde — les règles d20 valent « 10 + la sauvegarde ».
## Sans objet pour une capacité en no_attack : là, ce sont les effets qui portent leur sauvegarde.
@export_enum("classe_armure", "vigueur", "reflexe", "volonte") var defense_ciblee: String = "classe_armure"
## ⭐⭐⭐ LES TYPES DE CETTE CAPACITÉ, pour tous ses effets qui n'en déclarent pas (18 déc. 2026 — décision de
## l'auteur : « les deux, l'effet l'emporte s'il en a une »). C'est la commodité d'un sort qui n'a qu'un effet :
## on écrit « psychique » une fois ici plutôt que de le répéter effet par effet.
##
## ⚠️ UN EFFET QUI A SA PROPRE LISTE L'EMPORTE ENTIÈREMENT (voir `EffetCapacite.types`) : on ne FUSIONNE pas les
## deux, sinon un effet ne pourrait plus jamais RETIRER un mot donné par sa capacité.
##
## ⭐⭐⭐⭐⭐ CE QUE LE MOTEUR EN DÉDUIT : `ReglesCombat.types_de_l_effet` — c'est ainsi qu'un « +2 contre le feu » ou
## une immunité trouve sa cible.
##
## ⭐⭐⭐⭐⭐ ET LE MENU SE CALCULE DEPUIS LE CATALOGUE, LES DEUX MOITIÉS À LA SUITE (25 déc. 2026 — demandes de l'auteur :
## « tu pourrais passer la liste des types pour les jets de sauvegardes/effets en liste "fixée" pour éviter les erreurs
## de frappe ? », puis, l'édition dans l'inspecteur étant impossible pour les états : « on ne peut pas faire ça comme les
## types d'armes? ») :
##   • les mots du CODE — `GameConstants.TYPES_D_EFFET` — d'abord ;
##   • les identifiants d'ÉTATS du catalogue (`Resources/Statuts`) ensuite, dans l'ordre de `Statuts.get_ids()`.
##
## ⚠️⚠️ IL A D'ABORD FALLU LES RECOPIER ICI, ET C'EST CE QU'ON A CRU DÉFINITIF : sans `@tool`, l'inspecteur de Godot ne
## construit pas d'instance de cette fiche, donc n'appelle jamais `_validate_property`, et ne lit QUE l'annotation. ⭐
## L'essai du 25 déc. 2026 sur `EffetCapacite` a montré qu'AVEC `@tool` ça marche (l'auteur : « Le @tool fonctionne! ») :
## la recopie a donc disparu PARTOUT, et le catalogue est la SEULE source — `Statuts.get_vocabulaire_des_types_d_effet()`
## dit ce que le menu doit porter, et cette fiche le lui demande en tête de fichier.
##
## ⚠️ C'est une aide à la saisie, PAS UN VERROU : un mot absent du menu reste permis et se range tel quel — c'est le
## cas d'un état renommé ou retiré du catalogue, dont une fiche garde la trace.
@export var types: Array[String] = []


## ⭐⭐⭐ CETTE CAPACITÉ SE BAT-ELLE COMME UNE ARME ? — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## Le mode stratégique juge un POUVOIR sur la Magie et la Résistance (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir) — c'est la règle des sorts. Mais une TECHNIQUE MARTIALE, écrite
## comme une capacité, doit pouvoir se juger comme un coup d'épée : avec ce drapeau à vrai, elle passe sur
## Skill contre Speed, le profil de l'ATTAQUE DE BASE (voir ReglesStrategiques.chances_de_toucher).
##
## ⚠️ Aucun autre mode ne le lit : le d20 et le d100 jugent une capacité par ses propres seuils (ParametresD100).
@export var attaque_physique: bool = false
## ⭐⭐⭐ LE BONUS DE TOUCHER DE CE POUVOIR, EN POUR CENTAGE — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## Il s'ajoute au pourcentage du toucher du pouvoir dans ce mode (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir). ⚠️ C'est le pendant, pour une capacité, de
## `FicheItem.bonus_toucher` : un pouvoir ne tient pas son bonus d'une arme, et les deux champs se répondent.
## Aucun autre mode ne le lit — le d20 lit `is_spell_attack` et `get_attaque_de_sort()`, le d100 ses seuils.
@export var bonus_toucher: int = 0
## ⭐⭐⭐ LE BONUS DE CRITIQUE DE CE POUVOIR, EN POUR CENTAGE — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## ⚠️ IL N'A D'EFFET QUE SUR UN POUVOIR QUI BLESSE : l'auteur l'a dit — « pour un pouvoir portant seulement un
## effet/état sans dégât, le critique n'aura aucune influence ». Le pourcentage est calculé quand même (l'écran
## peut l'afficher), mais le résultat reste une simple touche (voir ReglesStrategiques._issue_de_touche).
@export var bonus_critique: int = 0
## ⭐ LE SORT DEMANDE UN JET D'ATTAQUE (le « Firebolt », un rayon de givre) : il vise alors une
## DÉFENSE (`defense_ciblee`, la classe d'armure le plus souvent) comme n'importe quelle arme, et
## son bonus d'attaque ne vient PAS de l'arme tenue mais du sort lui-même — voir
## get_attaque_de_sort().
##
## ⚠️ Laisser FAUX pour tout ce qui n'en demande pas : une boule de feu, un souffle, un soin. Une
## telle capacité atteint sa cible, et ce sont ses EFFETS qui se défendent chacun pour soi.
## ⚠️ C'est le pendant de `no_attack`, et les deux ne se contredisent pas : celui-là dit « aucun jet
## d'attaque », celui-ci dit « et quand il y en a un, il est magique ».
@export var is_spell_attack: bool = false
## ⭐⭐⭐⭐ CETTE CAPACITÉ FRAPPE-T-ELLE AVEC L'ARME EN MAIN ? (demande de l'auteur, 25 déc. 2026 : « tout ce qui
## utilise l'arme (les capacités incluse on devrait peut être ajouter un bool la dessus "utilise l'arme"). On a déjà
## sur les effets "dégâts de l'arme", mais la capacité en elle même je pense que rien n'indique si c'est une capacité
## utilisant l'arme en main »).
##
## LA QUESTION, ET RIEN D'AUTRE : le coup part-il de l'ARME équipée ? Une botte secrète, un « coup brutal » qui prend
## l'arme et y ajoute ses propres dégâts, un assaut monté — oui. Une boule de feu, un souffle, un soin — non.
##
## ⚠️⚠️ C'EST CE DRAPEAU QUI DIRA AUX RÈGLES DE MAÎTRISE SI L'ARME COMPTE POUR CETTE CAPACITÉ : en 5e le terme
## d'édition ne s'ajoute qu'aux armes connues, en 4e l'arme donne son bonus de maîtrise à qui la connaît, en 3e une
## arme inconnue se manie à −4 (voir `FicheItem.d20_categories` pour les familles, et `FicheEntite.get_bonus_attaque_arme`
## pour le seul endroit où ces règles se brancheront). Un sort qui ne frappe pas avec l'épée ne doit RIEN payer de tout
## cela — c'est toute la raison de ce champ.
##
## ⚠️ À NE PAS CONFONDRE AVEC `Effect.WEAPON_DAMAGE`, qui dit « tant de pour cent des dégâts d'ARME » : celui-là est
## un EFFET, celui-ci est la CAPACITÉ. Une capacité peut porter l'un, l'autre, ou les deux : elle peut manger l'arme
## sans être un coup d'arme (un sort qui prend les dégâts de l'épée pour les jeter en zone) et être un coup d'arme sans
## en tirer les dégâts (une botte qui ne fait que renverser).
##
## ⚠️ FAUX PARTOUT AUJOURD'HUI, ET RIEN NE LE LIT ENCORE : le champ est posé pour que l'auteur le règle dès maintenant
## sur ses capacités, et les trois règles ci-dessus l'allumeront le jour où elles arriveront.
@export var utilise_l_arme: bool = false
## ⭐⭐ LA CARACTÉRISTIQUE D'INCANTATION DE CETTE CAPACITÉ — l'Intelligence d'un mage, la Sagesse d'un
## prêtre, le Charisme d'un ensorceleur. Elle porte DEUX choses, et c'est la même question :
##   • le JET D'ATTAQUE du sort — son modificateur s'ajoute à la base de la classe, exactement comme
##     la Force d'une épée (voir get_attaque_de_sort) ;
##   • le DD de ses effets (voir EffetCapacite.get_dd), à défaut de celle que l'effet déclare.
##
## ⭐⭐ `NONE` (le défaut) VEUT DIRE « COMME MA CLASSE » : c'est le cas NORMAL, celui qu'il faut
## laisser. Une classe sait déjà quelle caractéristique la nourrit (`DefinitionClasse.
## caracteristique_incantation`), et l'immense majorité des sorts d'un personnage la suivent — un
## magicien lance à l'Intelligence sans avoir à l'écrire sur chacun de ses sorts.
##
## ⚠️ La remplir est le CAS PARTICULIER, et c'est le SPÉCIFIQUE qui l'emporte sur le général : un
## pouvoir conféré par la race, un objet ou une capacité hors classe, qui n'obéit donc pas à la
## classe de son porteur (« ce souffle se calcule sur la Constitution »).
## Pour le DD d'un effet l'ordre est : `EffetCapacite.stat_dd`, puis celle-ci, puis la classe.
@export var caracteristique_incantation: GameConstants.Abilities = GameConstants.Abilities.NONE
## La capacité est une ATTAQUE DE BASE : le coup que la créature porte elle-même — ses griffes, ses
## crocs, la masse qu'elle tient — et non un pouvoir qu'elle lance. Le pit fiend du compendium en
## déclare trois (« Bite », « Claw », « Mace ») : ce sont elles qui font sa multiattaque.
##
## ⚠️ Une fiche qui déclare une ou plusieurs attaques de base N'UTILISE PLUS son attaque par défaut
## (FicheEntite.attaquer_avec_arme), celle qui reste pour les monstres les plus simples : à chaque
## coup d'une salve, le combattant prend l'une des siennes À TOUR DE RÔLE (voir
## FicheEntite.get_attaques_de_base), donc il mord, griffe puis frappe à la masse au lieu de répéter
## trois fois la même attaque.
@export var basic_attack: bool = false

@export_group("Hors combat")
## Lançable au camp (dans le donjon, hors des combats) : soins, bénédictions,
## restauration de mana, délivrance... C'est ce qui alimente la liste des sorts
## de camp de la fiche de personnage.
@export var sort_de_camp: bool = false
## ⭐ LE RITUEL : la capacité ne se lance PAS pendant un combat. Elle est donc absente de la liste des
## actions du tour (voir Combat._remplir_liste_sorts) et l'IA ne la voit même pas (FicheEntite.
## get_capacites_utilisables). C'est l'autre face de `sort_de_camp` :
##   • `sort_de_camp` : « se lance AUSSI au camp » — le soin de 5e, qui combat ET repose ;
##   • `rituel`       : « ne se lance QU'au camp » — un rappel, une carte du donjon, un repos. C'est
##                      le rituel au sens propre : il se pratique hors du combat, posément.
## ⚠️ Les deux alimentent la liste des sorts de camp de la fiche (voir est_utilisable_au_camp) :
## cocher ici suffit, et c'est ce qu'on veut — une capacité qui ne servirait ni en combat ni au camp
## n'aurait aucune raison d'être dans le jeu.
##
## ⚠️ Le verrou n'est PAS FicheEntite.peut_lancer() : au camp, la fiche lance ses sorts par le même
## `peut_lancer` (voir popup_fiche_perso), et un rituel doit rester lançable là-bas. Ce qui l'écarte
## d'un combat est la LISTE, et rien d'autre.
@export var rituel: bool = false
## Téléportation offerte par la capacité : « Hinas » ressort du donjon, « Ryuka » ramène dans un
## lieu déjà connu. Le pouvoir ne fait que DÉCLARER la destination ; c'est le jeu qui l'exécute.
@export var teleportation: GameConstants.Teleportation = GameConstants.Teleportation.AUCUNE

@export_group("Second système (d100)")
## Paramètres de la capacité dans le système d100 (seuils, facteurs, variance, élément).
## Laissé vide, le système utilise ses valeurs par défaut. Le système d20 les ignore.
@export var parametres_d100: ParametresD100 = null

@export_group("Animation")
## ⭐ L'IMPACT EN COMBAT CLASSIQUE (le couloir) : ce que le joueur voit se poser sur la cible — l'explosion
## de flammes d'une boule de feu, une gerbe de soin, un éclair.
##
## Une `PackedScene`, et non une simple texture : une explosion est une petite scène à elle (AnimatedSprite2D,
## CPUParticles2D, AnimationPlayer, un shader...), et chacun monte la sienne sans que le moteur ait à la connaître.
## Vide = rien ne se joue, et c'est le cas de tout ce qui existe aujourd'hui.
##
## ⚠️ C'est l'écran CLASSIQUE qui la joue, et lui seul (`Combat.jouer_effet_visuel`) : posée sur la cible, jouée si
## elle sait se jouer toute seule, puis effacée — un effet visuel n'est pas un état, il ne laisse rien derrière lui.
## ⚠️ Sans objet hors des combats : le camp n'a pas d'écran de bataille sur lequel la poser.
## ⭐⭐ EN TACTIQUE, ELLE SERT DE REPLI à `anim_tactical` (juste plus bas) : un pouvoir qui ne déclare que celle-ci
## se voit donc dans les DEUX écrans.
## ⚠️ AUCUN PROJECTILE DANS CET ÉCRAN (décision de l'auteur, 16 déc. 2026) : il ne joue que l'impact.
## `effet_de_projectile` ne concerne que le plateau.
@export var effet_visuel: PackedScene = null

## ⭐⭐⭐ COMBIEN D'IMPACTS POUR UN MÊME SORT, DANS L'ÉCRAN CLASSIQUE (16 déc. 2026, demande de l'auteur, ses mots :
## « Ajout d'un champ int dans animation sous effet visuel (qui concerne le mode classique) -> nombre d'impacts
## (j'aimerais en mode classique on puisse afficher plusieurs impacts avec un court délai entre eux sur certains
## sorts) -> défaut à 1 purement visuel bien sûr (un peu comme le nombre de projectiles en tactique) »).
##
## 1 par défaut : un seul impact, exactement comme avant ce champ. 3 montre le MÊME effet trois fois de suite,
## espacées de `GameConstants.DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE` — une pluie de météores, une volée d'éclairs,
## un sort qui frappe plusieurs fois.
##
## ⚠️⚠️ PUREMENT VISUEL, ET ÇA DOIT LE RESTER : ce nombre ne change AUCUNE règle. Le nombre de coups portés, les
## jets, les dégâts et les états sont déjà réglés quand l'effet se pose — ne jamais s'en servir pour compter quoi
## que ce soit. C'est le pendant exact de `projectiles_par_cible` (juste en bas), que seul le plateau lit.
## ⚠️ Sans objet hors du combat classique : c'est le SEUL écran qui joue `effet_visuel`.
@export_range(1, 10) var nombre_d_impacts: int = 1

## ⭐⭐⭐ L'IMPACT EN COMBAT TACTIQUE (le plateau) : la même intention, posée sur une CASE au lieu d'un portrait.
##
## Le combat standard aligne des portraits dans un couloir, le combat tactique pose des sprites sur une grille : un
## même effet ne se pose ni au même endroit, ni à la même échelle. D'où un champ par écran, et non un seul qui
## devrait servir aux deux.
##
## ⚠️ ELLE EST LUE D'ABORD, `effet_visuel` prenant le relais SI ELLE EST VIDE (voir `_l_effet_d_un_pouvoir`) : un
## pouvoir qui ne déclare que la scène de l'autre écran se voit quand même, jamais l'inverse.
## ⚠️ `effet_visuel` GARDE SON NOM, et c'est délibéré : renommer un champ @export fait perdre la valeur écrite dans
## les `.tres` qui s'en servent. Deux noms pour deux écrans, jamais deux champs pour la même chose.
## ⭐⭐⭐ OÙ ELLE TOMBE : sur CHAQUE CRÉATURE TOUCHÉE si `impact_global` est faux (le défaut), une seule fois sur la
## zone s'il est vrai. Vide = rien ne se joue.
@export var anim_tactical: PackedScene = null

## ⭐⭐⭐ LE PROJECTILE DU COMBAT TACTIQUE : « flèche, rayon, boule » qui PART DU LANCEUR vers sa cible, l'impact
## (`anim_tactical`) tombant à l'arrivée.
##
## ⭐⭐⭐ LE TRAJET DURE EXACTEMENT LA DURÉE DU CLIP DE CE PROJECTILE, et c'est tout l'intérêt : une boule de feu
## (clip court) file et explose, tandis qu'un SOUFFLE (clip long, dont le visuel EST le projectile) prend tout son
## temps pour atteindre sa victime — c'est l'auteur qui l'a demandé ainsi, et ça évite d'écrire une vitesse.
##
## ⚠️⚠️ LAISSER CETTE CASE VIDE EST NORMAL ET SANS RISQUE : sans projectile, l'impact se joue sur place, comme
## avant ce champ. Aucun des `.tres` existants n'a à être touché.
## ⚠️⚠️ AUCUN PROJECTILE DANS LE COMBAT CLASSIQUE (décision de l'auteur, 16 déc. 2026) : cet écran ne joue que
## l'impact. Ce champ ne concerne que le plateau — et un projectile ne part JAMAIS sur soi-même, ni quand la zone
## ne prend personne : dans ces deux cas, seul l'impact se joue.
@export var effet_de_projectile: PackedScene = null

## ⭐⭐⭐ COMBIEN DE PROJECTILES PAR CIBLE VISE (16 déc. 2026, demande de l'auteur : « un ou plusieurs projectile par
## adversaire ciblé (ce serait bien d'avoir un nombre réglable ici) »). 1 par défaut : un seul projectile par
## créature touchée. 3 donne une salve de trois vers chacune.
##
## ⚠️⚠️ CE NOMBRE EST PUREMENT VISUEL : il ne change AUCUNE règle. Le nombre de COUPS portés, les jets, les dégâts
## et les états restent l'affaire du système (`multi_attack`, les effets) — ces projectiles ne sont que ce que
## l'œil voit. Ne jamais s'en servir pour compter quoi que ce soit.
@export_range(1, 10) var projectiles_par_cible: int = 1

## ⭐⭐⭐ L'IMPACT COUVRE-T-IL LA ZONE, OU TOMBE-T-IL SUR CHAQUE CIBLE ? (16 déc. 2026, demande de l'auteur :
## « avoir les deux solutions serait top … juste un bool en dessous, impact global, faux par défaut ».)
##
## FAUX (le défaut) : UN IMPACT PAR CRÉATURE TOUCHÉE, posé sur elle — un soin de groupe sur trois alliés se voit
## sur les trois, une boule de feu sur trois ennemis explose sur les trois.
## VRAI : UN SEUL IMPACT, au centre de la zone, GROSSI par sa taille (`CROISSANCE_DE_L_IMPACT_PAR_CASE`, à côté de
## `ECHELLE_DES_EFFETS` dans l'écran tactique) — la lecture « le sort couvre la zone ».
##
## ⚠️ Ne change rien aux règles ni à la liste des victimes : seulement OÙ l'impact se pose.
## ⚠️ Un impact de zone ne « rapetisse » jamais sous l'échelle normale du plateau (voir la constante).
@export var impact_global: bool = false


## ==============================================================================
## TEMPS RÉEL (préparation d'un mode temps réel, 12 déc. 2026)
## ==============================================================================
##
## ⚠️⚠️ RIEN NE LIT CES DEUX VALEURS AUJOURD'HUI : aucune capacité du projet ne les écrit, et le tour par tour
## se sert de `portee` (l'énuméré Distance) comme il l'a toujours fait. Elles donnent au même pouvoir ses
## unités CHIFFRÉES, pour un jeu à grille.

@export_group("Temps réel (préparation)")
## ⭐⭐⭐ UN FACTEUR SUR LA VITESSE DE LANCEMENT, pour l'initiative pendant le round (demande de l'auteur,
## 12 déc. 2026) : 2.0 = deux fois plus vite, 0.5 = deux fois plus lent (un sort lent part après les autres).
##
## ⚠️ « 0 » VEUT DIRE « JE NE DIS RIEN » (la convention du projet) : c'est la valeur de TOUT l'existant, et un
## appelant doit la lire comme « aucun effet », jamais comme un sort à vitesse nulle.
@export var speed_factor: float = 0.0
## ⭐⭐⭐ LA PORTÉE EN CASES : le pendant CHIFFRÉ de `portee` (à qui les bandes CLOSE / MOYENNE / LONGUE
## suffisent aujourd'hui). C'est la même unité que la vitesse d'une créature, et le même facteur la convertit
## en pixels pour un jeu à grille (voir GameConstants.pixels_de_cases).
##
## ⚠️ « 0 » veut dire « je ne dis rien » : la bande de `portee` reste alors la seule à parler.
@export var range_squares: int = 0
## ⭐⭐⭐ LA PORTÉE MINIMALE, EN CASES — une règle du mode STRATÉGIQUE (le pendant de `FicheItem.range_squares_min`,
## où le pourquoi est écrit en entier) : un pouvoir de tir qui ne se lance pas au contact.
## ⚠️ « 0 » = « je ne dis rien », et seul le mode stratégique la lit (`ReglesStrategiques.peut_frapper_a_distance`).
@export var range_squares_min: int = 0
## ⭐⭐⭐ CE POUVOIR OFFRE-T-IL UNE RIPOSTE ? (mode STRATÉGIQUE) : vrai veut dire qu'une attaque menée AVEC ce
## pouvoir ouvre une CONTRE-ATTAQUE à celui qui la reçoit — le pendant exact du champ d'objet, et l'auteur a
## demandé les deux (« tout item ou capacité qui a le bool `riposte_active` sur vrai »).
## ⚠️ FAUX PAR DÉFAUT : rien ne change tant qu'il n'est pas allumé, donnée par donnée (voir
## `FicheItem.riposte_active`, qui dit aussi en quoi la contre-attaque diffère de la riposte d'un effet).
@export var riposte_active: bool = false

## ⭐⭐⭐ LA FORME DE LA ZONE, ET SON CÔTÉ EN CASES (demande de l'auteur, 14 déc. 2026). `forme_de_zone` dit ce
## que le pouvoir couvre, et `taille_de_zone` son côté — voir GameConstants.FormeDeZone, où les quatre formes
## sont écrites noir sur blanc (single, blast, burst, wall : les formes de D&D 4e, comme il l'a demandé).
##
## ⚠️⚠️ « 0 » POUR LA TAILLE VEUT DIRE « je ne dis rien », la convention du projet : la forme retombe alors sur
## SINGLE, c'est-à-dire UNE créature — exactement ce que faisaient toutes les capacités avant que ce champ
## existe. Une capacité qui ne l'écrit pas ne change donc PAS de comportement.
##
## ⚠️ LA PORTÉE DE LANCEMENT EST `range_squares` (juste au-dessus), ET C'EST UN AUTRE NOMBRE : en 4e on écrit
## « area burst 2 within 10 » — dix de portée, deux de forme (donc un carré de 5 × 5). Et « 0 » de portée veut
## dire « la zone se pose SUR LE LANCEUR », ce que l'auteur a écrit lui-même : « pour la portée 0 = self ».
@export var forme_de_zone: GameConstants.FormeDeZone = GameConstants.FormeDeZone.SINGLE
## La TAILLE de la forme ci-dessus : 0 = « je ne dis rien » et la forme retombe sur SINGLE (une créature). ⚠️ La portée de lancement, elle, est `range_squares`.
@export var taille_de_zone: int = 0

## ⭐⭐⭐ QUI CE POUVOIR PEUT TOUCHER **SUR LE PLATEAU**, ET C'EST UN CHAMP À PART (15 déc. 2026, décision de
## l'auteur : « je préfère un champ dédié car certains pouvoirs touchant un groupe d'ennemis dans le mode actuel
## pourraient toucher tout le monde en mode plateau (boule de feu par exemple), je ne veux pas que les deux
## puissent se marcher dessus »).
##
## ⚠️⚠️ IL NE REMPLACE PAS `cible`, IL VIT À CÔTÉ (juste au-dessus) : `cible` dit ce que le classeur visait, dans
## l'écran où l'on choisit un GROUPE ; celui-ci dit ce que le plateau prend, CASE PAR CASE. La boule de feu en est
## l'exemple exact : un groupe de monstres d'un côté, tout le monde dans le cercle de l'autre.
## ⚠️⚠️⚠️ ET SON DÉFAUT EST « ENNEMI », COMME L'AUTEUR L'A DEMANDÉ. Conséquence à connaître : tant qu'une capacité
## ne l'écrit pas, elle ne prend QUE des ennemis sur le plateau — un soin devra donc dire ALLY, un sort de zone
## bienveillant ALL_ALLY. C'est le prix du défaut qu'il a choisi, et il le paie en une ligne de données.
@export var cible_plateau: GameConstants.Target = GameConstants.Target.ENEMY


## ⭐⭐ LE JET D'ATTAQUE DE CE SORT — la MÊME forme que celui d'une arme, et c'est voulu :
##
##     la base de la classe (sa table d'attaque, ou sa maîtrise) + le modificateur de la
##     caractéristique d'incantation + les bonus qui ne valent que pour les sorts
##
## ⭐ C'est `FicheEntite.get_attaque_magique` qui calcule, et elle prend la caractéristique de CETTE
## capacité quand elle en déclare une, sinon celle de la CLASSE du lanceur — le général. Un sort qui
## ne dit rien n'a donc rien à dire : un magicien lance à l'Intelligence, et c'est tout.
##
## ⚠️ Un bonus d'ARME n'entre pas ici (GameConstants.EffectTarget.ATTAQUE_SORT) : le « +1 » d'une
## épée n'aide pas un rayon ardent.
func get_attaque_de_sort(lanceur: FicheEntite) -> int:
	if lanceur == null:
		return 0
	return lanceur.get_attaque_magique(caracteristique_incantation)


## Clé stable pour compter les usages (ENCOUNTER / DAILY) : l'id si renseigné, sinon le nom.
func get_identifiant() -> String:
	return id if not id.is_empty() else nom


## ⭐⭐ TOUTES LES CLASSES DONT CE SORT FAIT PARTIE : la forme SIMPLE (`classe`) et la LISTE (`classes`)
## réunies, sans doublon. ⚠️ `ALL` — le défaut — n'y entre pas : c'est « aucune classe en particulier »,
## et non « toutes les classes » (voir appartient_a_la_classe).
func get_classes() -> Array[GameConstants.Classes]:
	var liste: Array[GameConstants.Classes] = []
	if classe != GameConstants.Classes.ALL:
		liste.append(classe)
	for id_classe in classes:
		if id_classe != GameConstants.Classes.ALL and not liste.has(id_classe):
			liste.append(id_classe)
	return liste


## Ce sort appartient-il à CETTE classe — au sens STRICT : elle est écrite dans le champ `classe` du
## sort, ou dans sa liste `classes`.
##
## ⚠️ Un sort dont AUCUNE classe n'est écrite n'appartient à personne ici : « ALL » veut dire « proposé à
## tout le monde », pas « dans la liste de tout le monde » — sinon chaque sort sans étiquette tomberait
## dans la liste de toutes les classes, et une classe qui connaît sa liste connaîtrait le catalogue.
## C'est la CLASSE qui inscrit ses sorts chez elle (voir DefinitionClasse.sorts_disponibles).
func appartient_a_la_classe(id_classe: GameConstants.Classes) -> bool:
	return get_classes().has(id_classe)


## ⭐⭐⭐ TOUTES LES RACES DONT CE POUVOIR EST LE TRAIT : la forme SIMPLE (`race`) et la LISTE (`races`) réunies,
## sans doublon — le pendant EXACT de `get_classes()` pour l'espèce. ⚠️ `ALL` — le défaut — n'y entre pas :
## c'est « aucune race en particulier », et non « toutes les races » (voir `appartient_a_la_race`).
func get_races() -> Array[GameConstants.Races]:
	var liste: Array[GameConstants.Races] = []
	if race != GameConstants.Races.ALL:
		liste.append(race)
	for id_race in races:
		if id_race != GameConstants.Races.ALL and not liste.has(id_race):
			liste.append(id_race)
	return liste


## Ce pouvoir est-il le trait de CETTE race — au sens STRICT : elle est écrite dans le champ `race` du pouvoir,
## ou dans sa liste `races`.
##
## ⚠️ ET `ALL` NE VEUT PAS DIRE « TOUT LE MONDE », exactement comme pour les classes : un pouvoir sans race
## écrite n'appartient à aucune, sinon chaque trait sans étiquette deviendrait le trait de toutes les espèces.
## Une race désigne donc SES traits (`DefinitionRace.capacites` / `.talents`) — et
## `FicheEntite.appliquer_capacites_de_race` va en plus chercher ceux qui se DÉCLARENT d'elle, par ici.
func appartient_a_la_race(id_race: GameConstants.Races) -> bool:
	return get_races().has(id_race)


## Les états que la capacité LÈVE, dans le vocabulaire du catalogue : `statuts_soignes`, augmentée de
## la forme ancienne `statut_soigne` quand elle est renseignée. C'est ce qu'il faut LIRE — jamais les
## champs — pour qu'un pouvoir importé avant la liste se conduise comme tous les autres.
##
## ⚠️ Elle ne dit rien du « les lever TOUS » (`soigne_tous_les_statuts`, la SolDew) : celui-là n'a
## aucune liste, il balaie tout ce que la cible porte. Voir LancementsDeCamp.lancer.
func get_statuts_soignes() -> PackedStringArray:
	var liste := statuts_soignes.duplicate()
	if not statut_soigne.is_empty() and not liste.has(statut_soigne):
		liste.append(statut_soigne)
	return liste


## ⭐⭐⭐ LE SECOND EFFET DU CLASSEUR LÈVE-T-IL TOUT ? — la colonne 22 du classeur, gardée en enum dans
## `ParametresD100.type_effet_secondaire`, y répond par `SOIGNER_TOUT` (« Cure status »). Le VBA met
## alors le masque d'états de la cible À ZÉRO, tout d'un coup (`Cells(defpos, GetCol("Status")).Value2 = 0`).
##
## ⚠️ C'est LA MÊME CHOSE que le drapeau le plus large de la fiche (`soigne_tous_les_statuts`, la
## SolDew) et c'est pour ça que les deux se rejoignent ici : la fiche est lue par le COMBAT et par le
## CAMP, et aucun des deux n'a à connaître la forme de l'autre. L'auteur pose ce champ à la main,
## pouvoir par pouvoir, sans passer par un import.
func _le_second_effet_leve_tout() -> bool:
	return parametres_d100 != null \
		and parametres_d100.type_effet_secondaire == GameConstants.EffetDuClasseur.SOIGNER_TOUT


## ⭐ CE QUE LA CAPACITÉ LÈVE, sur les états qu'une cible PORTE (`FicheEntite.get_statuts_actifs`) —
## la règle complète, en un seul endroit : la liste `statuts_soignes`, sa forme ancienne
## `statut_soigne`, ses deux sentinelles (« tout », « tout sauf ce qui appartient aux morts ») et le
## drapeau le plus large `soigne_tous_les_statuts`, qui gagne sur tout.
##
## Elle rend les identifiants dans l'ORDRE où la cible les porte, et **seulement ceux qu'elle porte
## vraiment** : un état nommé mais absent ne se dit pas, et un état inconnu du catalogue ne lève rien.
func get_statuts_a_lever(portes: PackedStringArray) -> PackedStringArray:
	var nommes := get_statuts_soignes()
	# ⭐⭐⭐ ET LE STATUT QUE LE POUVOIR LÈVE, DANS SON GROUPE d100 (`ParametresD100.statut_leve`) : c'est
	# la colonne « Target » d'un pouvoir de Type « Dispel » (« Antidote » : Dispel → Poison). Il rejoint
	# la même liste que celle de la fiche, ce qui fait de cette fonction le SEUL endroit où le combat et
	# le camp apprennent ce qu'une capacité lève — sans quoi un pouvoir sauvage dans un écran serait
	# muet dans l'autre (défaut mesuré le 16 déc. 2026 : le camp levait les états, le combat non).
	if parametres_d100 != null:
		var leve := Statuts.id_du_statut(parametres_d100.statut_leve)
		if not leve.is_empty() and not nommes.has(leve):
			nommes.append(leve)
	# Le plus large gagne : tout, sans exception (la SolDew, qui relève un mort, comme « Cure status »).
	if soigne_tous_les_statuts or nommes.has(TOUS_LES_STATUTS) or _le_second_effet_leve_tout():
		return _les_dissipables(portes)
	var des_vivants := nommes.has(TOUS_LES_STATUTS_DES_VIVANTS)
	var a_lever := PackedStringArray()
	for statut in portes:
		# ⭐⭐⭐ RIEN NE LÈVE UN ÉTAT QUI DIT NON (voir Statut.dispellable) : c'est la MÊME promesse que
		# celle des Dispel (`FicheEntite._etat_echappe_a_la_levee`), et elle manquait ici. Sans ce filtre,
		# « Cure status » et la SolDew vidaient la fiche de sa mémoire d'IA : le patron de Zio croyait sa
		# barrière encore debout, Xe-A-Thoul oubliait sa marque de manche, et une bête que le scénario doit
		# protéger jusqu'à sa forme suivante mourait sur un coup qu'un remède avait « soigné ».
		# ⚠️ IL S'APPLIQUE AUX TROIS BRANCHES, y compris à un état NOMMÉ par la capacité : « non dissipable »
		# n'a pas d'exception, sinon ce n'est pas un garde-fou mais une préférence.
		if not Statuts.est_dissipable(statut):
			continue
		if des_vivants:
			# ⭐⭐⭐ « TOUT SAUF LES MORTS » N'EST PAS « TOUT » : un état qui EXIGE qu'on le nomme
			# (voir Statut.dispellable_seulement_si_nomme) accepte d'être levé, mais pas par une
			# sentinelle qui balaie l'ensemble — ce serait exactement le Dispel universel qu'il refuse.
			# Seule la branche d'en dessous, celle qui NOMME, l'emporte.
			if not Statuts.est_reserve_aux_morts(statut) and not Statuts.exige_un_ciblage(statut):
				a_lever.append(statut)
		elif nommes.has(statut):
			a_lever.append(statut)
	return a_lever


## Les identifiants d'une liste qui acceptent d'être levés, dans leur ordre.
##
## ⚠️ ON NE FILTRE PAS `reserve_aux_morts` ICI, et c'est ce qui distingue un REMÈDE d'un DISPEL : « * » lève
## bien la Mort — c'est la SolDew, et c'est son métier — quand `all-status_alive` s'arrête déjà devant (voir
## plus bas), et qu'un `dissiper_les_etats` ne la touche jamais.
static func _les_dissipables(portes: PackedStringArray) -> PackedStringArray:
	var gardes := PackedStringArray()
	for statut in portes:
		# ⭐⭐⭐ LA SENTINELLE « TOUT » S'ARRÊTE DEVANT UN ÉTAT QUI EXIGE D'ÊTRE NOMMÉ, exactement
		# comme devant la Mort pour `all-status_alive` : c'est la même promesse que celle des Dispel,
		# et c'est ce qui empêche une potion universelle de réparer un Drain de niveau par accident.
		if Statuts.est_dissipable(statut) and not Statuts.exige_un_ciblage(statut):
			gardes.append(statut)
	return gardes


## La capacité atteint-elle un groupe qui se tient à cette distance ? La ligne du CONTACT est à la
## portée de tout le monde ; viser plus loin demande une portée au moins égale. C'est la règle que le
## combat applique des deux côtés — le joueur qui vise un groupe ennemi, et le monstre qui choisit un
## pouvoir offensif depuis sa propre ligne.
func atteint(distance: GameConstants.Distance) -> bool:
	return int(distance) <= int(portee)


## La capacité se lance-t-elle AU CAMP (dans le donjon, hors des combats) ? C'est ce que demande la
## liste des sorts de camp de la fiche (voir FicheEntite.get_capacites_de_camp) : `sort_de_camp`
## l'autorise EN PLUS du combat, `rituel` ne l'autorise QU'ICI. Une capacité marquée des deux côtés ne
## se lance donc qu'au camp, ce qui est cohérent — le drapeau le plus strict gagne.
func est_utilisable_au_camp() -> bool:
	return sort_de_camp or rituel


## La capacité a-t-elle sa place dans les listes d'ACTION d'un combat — le menu de magie du joueur
## (Combat._remplir_liste_sorts), les pouvoirs d'un monstre et le choix de l'IA
## (FicheEntite.get_capacites_utilisables) ? Un rituel n'en est pas une : c'est ici, et nulle part
## ailleurs, que `rituel` se lit. La fiche, elle, continue de la MONTRER.
## ⭐⭐ CETTE CAPACITÉ EST-ELLE UNE APTITUDE ? ⚠️ La question se pose ICI, et une seule fois : la fiche, les deux
## écrans et le carrefour des patrons la lisent par cette porte (voir FicheEntite.get_capacites_a_proposer_en_combat
## et ActionsDeCombat.aptitudes_possibles). Comparer la chaîne à la main dans trois fichiers ferait trois vérités,
## et la première fiche mal orthographiée passerait entre les mailles sans que rien ne le dise.
func est_une_aptitude() -> bool:
	return categorie == CATEGORIE_APTITUDE


func est_utilisable_en_combat() -> bool:
	return not rituel


## Les effets à appliquer selon l'ISSUE du jet de touche : toujours ceux de base, plus ceux de
## touche ou ceux de raté. C'est le point de lecture UNIQUE — les règles décident si le coup a
## porté, la capacité déclare ce qui s'ensuit, et l'appelant ne fait que lire le résultat.
func get_effets_pour(a_touche: bool) -> Array[EffetCapacite]:
	var liste: Array[EffetCapacite] = []
	liste.append_array(effets)
	liste.append_array(effets_hit if a_touche else effets_miss)
	return liste


## ⭐⭐⭐ LE TYPE DE DÉGÂTS QUE CETTE CAPACITÉ INFLIGE, TEL QUE SA FICHE LE DÉCLARE — LU, JAMAIS TIRÉ.
##
## ⚠️⚠️ POURQUOI ELLE EXISTE, ET CE QU'ELLE NE FAIT SURTOUT PAS : `ReglesD100.element_effectif` répond la même
## chose pour un pouvoir du classeur, mais il passe par `attaquer_avec_arme()` quand le pouvoir porte l'élément
## de l'arme — et CETTE fonction-là lance les dés de dégâts. Une décision qui n'est pas un coup (l'IA qui
## cherche où poser sa zone, une infobulle) ne doit pas décaler la suite des tirages : ici on LIT la fiche de
## l'arme tenue (`FicheItem.effet_type`), on ne la fait pas frapper. C'est le même piège que la portée de
## l'attaque, lue sur l'arme tenue et jamais par `attaquer_avec_arme()`.
##
## D'OÙ VIENT L'ÉLÉMENT, et les deux systèmes ne le rangent pas au même endroit :
##   • d100 : dans les COLONNES du pouvoir (`ParametresD100.element`) — ou l'élément de l'ARME TENUE quand le
##     mot-clé « Weapon » le demande (`element_de_l_arme`) ;
##   • d20 : sur l'EFFET qui frappe (`EffetCapacite.type_degats`), qui est ce qui décide de la résistance.
##
## ⚠️ `TypeDegats.AUCUN` QUAND RIEN NE FRAPPE : un renfort, une malédiction ou un soin ne résiste à rien, et
## personne n'y résiste — c'est la réponse honnête, et elle vaut mieux qu'un élément inventé.
func get_element_declare(porteur: FicheEntite = null) -> GameConstants.TypeDegats:
	var params := parametres_d100
	if params != null:
		if not params.element_de_l_arme:
			return params.element
		# « Weapon » : l'élément vient de ce qui frappe RÉELLEMENT — l'arme tenue, ou l'attaque NATURELLE de la
		# créature quand elle n'en tient aucune. C'est exactement la lecture d'`attaquer_avec_arme()`, sans son
		# jet de dés. Sans porteur, la colonne du pouvoir reste la seule réponse honnête.
		if porteur != null:
			var arme := porteur.get_arme_equipee()
			return arme.effet_type if arme != null else porteur.type_effet
		return params.element
	for effet in get_effets_pour(true):
		if effet != null and effet.type == GameConstants.Effect.DAMAGE:
			return effet.type_degats
	return GameConstants.TypeDegats.AUCUN


## L'EFFET QUI JUGE L'ÉTAT : celui qui porte la sauvegarde décidant du sort de `statut_inflige`.
## C'est lui que le combat transmet à la fiche au moment où l'état tombe, pour que l'entrée d'état
## garde la DIFFICULTÉ ÉCRITE du compendium (« DC 14 »), la caractéristique, la DURÉE annoncée
## (« for 1 minute ») et l'intention de rejouer le jet à chaque tour.
##
## ⚠️ La sauvegarde se cherche dans les DEUX listes, et l'ordre compte : un pouvoir à sauvegarde la
## porte dans `effets` (il n'y a aucun coup à porter), une attaque à rider dans `effets_hit` (le
## coup doit porter d'abord — c'est le coup qui décide si le venin a une raison d'exister).
##
## Rend null quand la capacité n'annonce aucune sauvegarde : l'état tombe alors tel quel, avec la
## durée de son catalogue, comme les états du classeur.
func get_effet_de_l_etat() -> EffetCapacite:
	for effet in effets:
		if effet != null and effet.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			return effet
	for effet in effets_hit:
		if effet != null and effet.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			return effet
	return null


## L'EFFET QUI DÉCRIT LA VIE DE L'ÉTAT que la capacité inflige : sa formule (la QUANTITÉ, lue par
## `DiceUtils.get_value` à chaque tour), son ÉLÉMENT et sa DURÉE. C'est le pendant exact de ce qu'une
## ARME annonce de son état (voir Combat.effet_de_l_etat_de_l_arme) : une capacité peut donc dire la
## force de ce qu'elle pose — « Régénération 1d6 », « Brûlure 2d4 » — au lieu de subir celle du
## catalogue. Sans elle, l'état suit son catalogue : c'est le cas courant, et il n'y a rien à décrire.
##
## ⭐ L'ORDRE DE PRÉFÉRENCE EST LA RÈGLE : l'effet qui porte la SAUVEGARDE passe d'abord (c'est lui qui
## juge l'état, voir get_effet_de_l_etat, et il porte souvent déjà la formule), et à défaut le premier
## effet qui se DÉCLENCHE CHAQUE TOUR — celui dont la formule EST la force de l'état, un poison qu'on
## distille ou une régénération qu'on entretient.
func get_source_de_l_etat() -> EffetCapacite:
	var juge := get_effet_de_l_etat()
	if juge != null:
		return juge
	for effet in effets:
		if effet != null and effet.declencher_chaque_tour:
			return effet
	for effet in effets_hit:
		if effet != null and effet.declencher_chaque_tour:
			return effet
	# ⭐⭐⭐ À DÉFAUT, LE POUVOIR DU CLASSEUR DIT LA SIENNE (21 déc. 2026) : sa capacité d100 porte une durée —
	# le type, la valeur, l'option temporaire — et elle gouverne ce qu'il pose, l'état compris. Sans cette
	# source, l'état d'un pouvoir d100 gardait celle de son catalogue et la durée du pouvoir ne servait à rien.
	# ⚠️ UNE VALEUR ABSENTE NE DIT RIEN : sans valeur écrite (0), l'état reste à son catalogue — c'est ce qui
	# garde les pouvoirs déjà importés inchangés, le défaut du champ étant PERMANENT.
	# ⚠️ SAUF L'OPTION `temporaire`, qui n'a pas besoin de valeur pour parler : elle est lue par la fin de
	# rencontre (voir FicheEntite.retirer_etats_temporaires), et un pouvoir qui la coche veut exactement cela.
	if parametres_d100 != null and (parametres_d100.duree_valeur > 0 or parametres_d100.temporaire):
		var venant_du_pouvoir := EffetCapacite.new()
		venant_du_pouvoir.duree_type = parametres_d100.duree_type
		venant_du_pouvoir.duree_tours = parametres_d100.duree_valeur
		venant_du_pouvoir.temporaire = parametres_d100.temporaire
		return venant_du_pouvoir
	return null
