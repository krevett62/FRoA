@tool
class_name FicheCapacite
extends Resource


## Menus que cette fiche propose à l'éditeur, calculés depuis leur catalogue.
##
## Le script est `@tool` pour cette seule raison : l'inspecteur ne construit pas d'instance d'un script qui
## ne l'est pas et n'appellerait donc jamais cette fonction. Deux champs, deux catalogues : les TYPES (les
## mots du moteur plus les états écrits, réunis par `Statuts.get_vocabulaire_des_types_d_effet`) et la
## CATÉGORIE DU TRIANGLE SRPG (`GameConstants.CATEGORIES_SRPG`). Voir `MenusDeLInspecteur` pour l'écriture
## du `hint_string`.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"types":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		"srpg_categorie":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_SRPG)
		# Cette fiche n'a aucun menu d'état : un état vit DANS L'EFFET qui le porte (voir EffetCapacite, qui
		# porte leurs trois menus). Les deux menus ci-dessus sont les seuls qui lui restent : ils parlent de
		# la CAPACITÉ, non de ses effets.
		_: pass

@export_group("Général")
## L'identifiant de la capacité (le slug) : c'est lui que les fiches, les dons, les objets, les patrons et les sauvegardes citent.
@export var id: String = ""
## Le nom que le joueur lit (menu des sorts ou des aptitudes, journal, info-bulle).
@export var nom: String = Traduction.texte("CAPACITE_VALIDATE_PROPERTY_TEXT_BOULE_FEU")
## Ce que le joueur lit sur la fiche de la capacité.
@export_multiline var description: String = Traduction.texte("CAPACITE_VALIDATE_PROPERTY_TEXT_INFLIGE_DEGATS")
## Les APTITUDES : une aptitude est une CAPACITÉ DU CATALOGUE comme les autres, donnée par la classe
## (`DefinitionClasse.capacites`) ou par un don, avec un nom et un coût — sa CATÉGORIE la range dans le menu
## « Compétences & Aptitudes » au lieu de la liste des sorts.
##
## TOUT SE JOUE SUR CE MOT : `categorie` = « Aptitude », et le reste du jeu suit — l'entrée n'apparaît plus
## dans les sorts (voir FicheEntite.get_capacites_a_proposer_en_combat) mais dans les aptitudes (voir
## ActionsDeCombat.aptitudes_possibles). La valeur s'ajoute EN FIN, pour que l'ordre du menu de l'inspecteur
## ne bouge pas.
const CATEGORIE_APTITUDE: String = "Aptitude"

## La cinquième catégorie : « Objet ». Un pouvoir qu'un OBJET porte — la dynamite, une baguette — se
## déclare ici, et le moteur en déduit le mot « objet » dans ses types (voir
## `ReglesCombat.types_de_l_effet`) : une sauvegarde forcée par cet objet est reconnue par un bonus qui écrit
## « objet », comme un sort l'est par « spell ».
##
## La valeur s'ajoute EN FIN : l'ordre du menu de l'inspecteur ne doit pas bouger.
@export_enum("Sort", "Compétence", "Don", "Aptitude", "Objet") var categorie: String = "Sort"
## Le patron d'une capacité codée en dur : le NOM du comportement que le moteur connaît, exactement comme
## `FicheEntite.script_ia` porte « SC_Zio » pour l'IA d'un monstre. Le carrefour est
## `Engine/patrons/patrons_de_capacite.gd`, qui dit ce que chaque patron produit ; les deux écrans
## l'interrogent. Contrat (voir `Engine/patrons/ia_specifiques.gd`, qui le cite) :
##     • VRAI = le patron a TOUT fait — l'exécution s'arrête là (coût, résistances et effets génériques ne
##       s'ajoutent pas) ;
##     • FAUX = le patron a fait SA part — ou rien —, et le générique continue EN PLUS.
##
## VIDE = capacité purement de données. Ce champ ne peut pas s'appeler « script » : Godot le réserve sur
## toute Resource, `@export var script: String` refuse de compiler.
@export var patron: String = ""
## L'icône de la capacité, facultative : une capacité sans image s'affiche avec son seul mot. Pendant exact
## de `FicheItem.icon`, lu au même endroit — les entrées du menu des pouvoirs.
@export var icon: Texture2D
## ACTIF (on la lance) ou PASSIVE (elle s'applique tant qu'on la porte) — voir `GameConstants.TypeCapacite`.
@export var type: GameConstants.TypeCapacite = GameConstants.TypeCapacite.ACTIF
## Système de coût de la capacité ; c'est lui qui choisit la mécanique : MP (mana), SP (stamina), SLOT
## (emplacement de sort, à la D&D/Wizardry), ATWILL (gratuit, sans limite), ENCOUNTER et DAILY (usages
## limités), RECHARGE (usages puis regagnée au fil des tours), NONE (aucun coût). Aucune de ces règles n'est
## codée ailleurs : voir FicheEntite.peut_lancer / payer_cout.
@export var cost: GameConstants.AbilityCost = GameConstants.AbilityCost.SLOT
## Type d'action que cette capacité consomme pendant un tour : AUCUNE (gratuite), MOUVEMENT (le déplacement
## du tour), MINEURE (une action mineure) ou STANDARD (une action standard, le défaut). La dépense
## elle-même est dans `ActionsDeCombat` (`peut_payer_l_action`, `payer_l_action`), que les deux écrans de
## combat appellent.
@export var type_action: GameConstants.TypeAction = GameConstants.TypeAction.STANDARD
## Le niveau minimum pour se la voir proposer (1 = accessible tout de suite).
@export var niveau_requis: int = 1
## La catégorie de cette capacité (voir `GameConstants.Rarete`) : le SORT lui-même — un sort de haut niveau
## n'est pas un tour de magie, le trait d'une créature n'est pas un artefact.
##
## C'est elle que lisent ses effets quand ils n'en annoncent pas (voir `EffetCapacite.categorie_de_la_source`).
## Elle ne perce une protection qu'à la condition d'être STRICTEMENT supérieure à la sienne, et jamais quand
## l'un des deux vaut AUCUN — le défaut (voir `GameConstants.rarete_perce`). Un coup d'ARME n'a pas de
## capacité : sa catégorie est celle de l'arme (`FicheItem.rarete`).
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.AUCUN
## La matière de cette capacité (voir `GameConstants.Matiere`), second axe à côté de `rarete` : un trait de
## créature peut ainsi dire que ses coups comptent comme une arme d'argent ou d'adamantine.
##
## « AUCUNE » (le défaut) = la capacité ne se prononce pas et ne perce aucune protection qui nomme une
## matière. Un coup d'ARME n'a pas de capacité : sa matière est celle de l'arme (`FicheItem.matiere`).
@export var matiere: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## La classe de cette capacité, en UNE seule (`ALL` = toutes) : la forme simple, à côté de la liste `classes` — les deux se lisent ensemble (voir `get_classes`).
@export var classe: GameConstants.Classes = GameConstants.Classes.ALL
## Les classes dont ce sort fait partie, en plus : `classe` reste la forme SIMPLE (une seule classe, celle
## qu'écrivent les fichiers déjà importés) et les deux se lisent ENSEMBLE (voir get_classes).
@export var classes: Array[GameConstants.Classes] = []
## Les sous-classes et domaines dont ce sort fait partie, en plus de ses classes : pendant de `classes` pour
## la VOIE (`DefinitionSousClasse`, la « semi-classe » que la classe liste et que la fiche choisit). Le
## compendium 5e nomme les sous-classes de ses sorts entre parenthèses, 28 en tout : les neuf DOMAINES du
## clerc, les huit CERCLES du druide, les cinq SERMENTS du paladin, les quatre PATRONS du sorcier et les
## deux voies du guerrier et du voleur (Eldritch Knight, Arcane Trickster).
##
## La VALEUR est l'IDENTIFIANT de la voie (`DefinitionSousClasse.id`), en clair : le libellé du compendium en
## minuscules, les espaces en tirets bas (« Light » → `light`, « Great Old One » → `great_old_one`).
## Une voie dont l'identifiant est écrit ici REPREND ces sorts sans les nommer dans
## `DefinitionSousClasse.sorts_disponibles` : c'est la troisième source de
## `FicheEntite._est_de_la_liste_de_la_voie`, lue APRÈS l'édition, l'appartenance à la classe et la liste de
## la voie. Une étiquette qui ne nomme aucune voie est simplement MUETTE.
##
## Elle vient du COMPENDIUM, jamais d'une main : ce n'est pas un champ qu'on relit dans un écran de jeu.
@export var sous_classes: Array[String] = []
## La race dont ce pouvoir est le trait, en une seule (`ALL` = aucune en particulier) : forme SIMPLE, à côté
## de la liste `races` — les deux se lisent ENSEMBLE (voir `get_races`), comme `classe` et `classes`.
@export var race: GameConstants.Races = GameConstants.Races.ALL
## Les races dont ce pouvoir est le trait, en plus : pendant de `classes` pour l'ESPÈCE. `ALL` n'y entre pas
## (« aucune race en particulier », et non « toutes »), même règle que pour les classes (voir
## `appartient_a_la_race`).
@export var races: Array[GameConstants.Races] = []
## À quel SYSTÈME DE RÈGLES ce pouvoir appartient (d20 ou d100) : les deux ne se mélangent pas dans une
## partie et un catalogue se range par système. En d100, les paramètres du groupe « Second système » sont lus
## par le moteur ; en d20, ils sont ignorés.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## L'édition du d20 à laquelle ce pouvoir appartient : pendant exact de `DefinitionClasse.edition`, même
## défaut — la 5e (voir GameConstants.EditionD20).
##
## Une classe ne propose et ne reçoit que les SORTS de SON édition (voir
## FicheEntite._est_de_l_edition_de_la_classe). Elle ne parle que du d20 : le d100 et le jeu stratégique
## l'IGNORENT (voir `systeme`, qui dit à quel jeu le pouvoir appartient).
##
## Le filtre ne vaut que pour un SORT (`categorie == "Sort"`) : un don, une aptitude, une compétence ou un
## pouvoir d'objet se proposent comme avant, sans que l'édition soit regardée.
@export var edition: GameConstants.EditionD20 = GameConstants.EditionD20.EDITION_5
## Capacité hors règles (le « placeholder ») : gardée pour mémoire, le moteur ne la touche jamais. Elle sert
## à ce qu'on ne sait pas encore reproduire — un trait de monstre de 5e (« Magic Resistance »), une action
## qui n'est pas une attaque, un sort dont aucun effet n'a pu être lu. Ces capacités sont ÉCRITES sur la fiche
## avec leur description, mais ne se lancent pas, ne se paient pas, ne partent pas en salve, et l'IA ne les
## voit pas.
##
## Le seul verrou du jeu est FicheEntite.peut_lancer(), qui rend faux : par lui passent la liste des capacités
## utilisables, le menu de magie, les attaques de base et le repli de l'IA.
## L'APPRENTISSAGE a le sien, `a_des_effets_reels()` ci-dessous, que la liste des candidats interroge (voir
## FicheEntite._ajouter_candidat).
@export var unused_placeholder: bool = false


## Ce sort porte-t-il quelque chose ?
##
## Un sort importé du compendium arrive presque toujours en COQUILLE — `unused_placeholder` et ZÉRO effet —
## en attendant que ses effets soient traduits. Ces coquilles SERVENT (un monstre les référence, une fiche
## les montre) mais ne s'apprennent pas : proposer « un sort qui ne fait rien » à un joueur qui dépense un
## choix est un piège.
##
## La règle est ici, et une seule fois : le catalogue les garde pour le référencement, le lancement les
## refuse (`FicheEntite.peut_lancer`), l'apprentissage s'en écarte par celle-ci.
func a_des_effets_reels() -> bool:
	return not unused_placeholder and not effets.is_empty()


## Ce « sort » du catalogue en est-il vraiment un ?
##
## C'EST `niveau_slot` QUI RÉPOND, ET LUI SEUL : sa SENTINELLE -1 (le défaut du champ) veut dire « ce n'est
## pas un sort » (l'effet d'une potion, une fiole d'acide, la riposte d'une arme, un trait de monstre), 0 est
## un tour de magie, 1 à 9 sont de vrais sorts. La règle vit ici, et ses appelants la demandent au lieu de
## comparer le champ eux-mêmes (voir FicheEntite._ajouter_candidat).
##
## Elle ne dit rien de la CATÉGORIE : un don, une aptitude ou une compétence a la même sentinelle et rend donc
## vrai — c'est à l'APPELANT de ne la poser que sur ce qui prétend être un sort.
func n_est_pas_un_sort() -> bool:
	return niveau_slot < 0

@export_group("Coût & Ciblage")
## Le mana dépensé au lancement, quand le coût de la capacité est MP (voir `cost`).
##
## Le défaut 0 veut dire qu'un pouvoir qui ne dit rien est GRATUIT : le prix ne s'invente pas, c'est la
## DONNÉE qui le chiffre. Conséquence : un `.tres` qui n'écrit pas `cout_mana` valait 5 par héritage du
## défaut et vaut désormais 0 (quatre sorts d100 du catalogue sont dans ce cas et doivent l'écrire).
@export var cout_mana: int = 0
## L'endurance dépensée au lancement, quand le coût de la capacité est SP (voir `cost`).
@export var cout_stamina: int = 0
## COMPOSANTES DE SORT consommées au lancement : il faut en avoir au moins autant en réserve, et le sort les
## consomme. 0 = ce sort n'en veut pas (voir GameState.get_cout_en_composantes).
@export var cout_composantes: int = 0
## Niveau de l'emplacement de sort dépensé (cost = SLOT).
##
## Trois valeurs, trois sens — et le défaut est -1 :
##   • -1 (LE DÉFAUT) — « CE N'EST PAS UN SORT » : un effet de potion, un trait de monstre, une aptitude, une
##     arme. Rien ne le propose comme un sort à apprendre, et il ne se prépare pas (voir `n_est_pas_un_sort`,
##     seule porte de cette question) ;
##   • 0 — un TOUR DE MAGIE : gratuit, il ne dépense aucun emplacement (voir FicheEntite._ne_coute_rien) ;
##   • 1 à 9 — le NIVEAU du sort, l'emplacement qu'il demande pour partir.
##
## Un VRAI sort de niveau 1 doit donc l'écrire : sans quoi il passe pour un sort mineur gratuit et disparaît de
## la préparation. La sentinelle ne se confond pas avec celle d'un ÉTAT, où c'est 0 qui veut dire « ceci n'est
## pas un sort » (voir FicheEntite._levee_par_l_emplacement, qui lit un `niveau_sort` ramené à 0).
@export var niveau_slot: int = -1
## Nombre d'usages autorisés par rencontre ou par jour (cost = ENCOUNTER / DAILY).
## Lu aussi par RECHARGE : c'est le nombre d'usages avant de devoir regagner la capacité.
@export var usages_max: int = 1
## Taux de RECHARGE, en pourcentage (cost = RECHARGE) : au début de chacun de ses tours, le porteur lance
## 1d100 et un résultat STRICTEMENT inférieur à ce taux la lui rend pour le tour suivant. 0 % = jamais
## regagnée (une seule fois par combat), 100 % = à tous les coups (sauf un 100 pile).
##
## C'est la mécanique des souffles « recharge 5-6 » : sur un d6, 5 ou 6 font 2 chances sur 6, soit 33 %.
## Ignoré pour tous les autres coûts.
@export_range(0, 100) var recharge_rate: int = 0
## QUI la capacité vise dans l'écran de choix : un ennemi, un groupe d'ennemis, un allié, soi-même, tout le camp… (`GameConstants.Target`). Voir `cible_plateau`, qui dit ce que le PLATEAU prend case par case.
@export var cible: GameConstants.Target = GameConstants.Target.ENEMY_GROUP
## Le type d'entité que cette capacité peut prendre (`GameConstants.TypeEntite`) : `ALL` par défaut. Un type
## précis (MORT_VIVANT, HUMANOIDE…) la limite aux créatures de ce type, au ciblage (écrans, IA, camp) comme à
## l'application.
##
## C'est le champ de la CAPACITÉ ; chaque EFFET porte le sien (`EffetCapacite.targettype`). Ici c'est toujours
## un FILTRE de cible : pour un EFFET `BOOST` ou `CURSE`, son propre `targettype` est une condition
## « bonus/malus CONTRE ce type » (voir `EffetCapacite.est_un_modificateur_contre_type`).
@export var targettype: GameConstants.TypeEntite = GameConstants.TypeEntite.ALL
## Portée de la capacité, en LIGNES de combat (voir GameConstants.Distance) : CLOSE n'atteint que le
## contact, MEDIUM va jusqu'à la seconde ligne, LONG porte partout — le défaut, celui de la magie.
##
## Elle appartient à la CAPACITÉ, pas à son porteur : une boule de feu garde la même portée quel que soit le
## lanceur. Ce qui change de porteur à porteur est ce qu'elle COÛTE (voir FicheEntite.cout_capacites).
@export var portee: GameConstants.Distance = GameConstants.Distance.LONG
## Poids d'utilisation par l'IA : quand une créature connaît plusieurs pouvoirs, ce nombre départage les
## tirages (la colonne « RandomVal » du classeur d'origine). 1 = neutre.
@export var poids_ia: int = 1

# --- TRIANGLE DES ARMES (SRPG) ---
@export_group("Triangle des armes (SRPG)")
## La catégorie de ce pouvoir, pour le triangle des armes (SRPG).
##
## C'est une CHAÎNE, comme sur les objets : un vrai `enum` se heurterait à la règle des énumérés du projet (on
## ajoute à la fin), puisqu'un `.tres` garde la VALEUR de l'énuméré — insérer une catégorie au milieu
## re-pointerait en silence tout ce qui est déjà réglé.
##
## La liste vit dans `GameConstants.CATEGORIES_SRPG` et nulle part ailleurs ; la fiche la demande dans son
## `_validate_property` (voir `MenusDeLInspecteur`), ce qui supprime le piège du vocabulaire libre : une faute
## de frappe ne casse rien, elle fait que l'avantage ne se déclenche jamais.
##
## Pendant exact de `FicheItem.srpg_categorie` : les deux se lisent ENSEMBLE. Case VIDE (le défaut) = pouvoir
## tenu en dehors du triangle, ni avantage ni faiblesse.
@export var srpg_categorie: String = ""
## Les EFFETS CONDITIONNELS de ce pouvoir : ce qu'il gagne ou perd selon CE QU'IL AFFRONTE — une catégorie du
## triangle, une race, une classe. Pendant exact de `FicheItem.effets_conditionnels`, même objet de données
## (`EffetConditionnel`) : le triangle se lit pareil des deux côtés. Ils remplacent l'ancien couple
## `srpg_effective_vs` / `srpg_weak_vs`, où la valeur restait dans le code.
@export var effets_conditionnels: Array[EffetConditionnel] = []


## Ce pouvoir est-il favorisé contre cette catégorie ? Même question que l'ancienne porte, mais la réponse se
## lit dans les entrées conditionnelles du pouvoir.
func est_efficace_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FORT, categorie)


## …et défavorisé contre celle-ci ? Le pendant exact, lu par la même règle.
func est_faible_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FAIBLE, categorie)


## Cette catégorie parle-t-elle de ce pouvoir, de ce côté-là ? Lecture unique pour les deux portes ci-dessus,
## qui interroge les entrées : mêmes mots, comparés pareil que sur les objets.
func l_avantage_contre(avantage_voulu: EffetConditionnel.Avantage, categorie: String) -> bool:
	for entree in effets_conditionnels:
		if entree != null and entree.parle_de_cette_categorie(avantage_voulu, categorie):
			return true
	return false


## La comparaison d'un mot à une liste — écrite une seule fois pour les deux listes (voir
## `est_efficace_contre`). Une catégorie VIDE ne se compare à rien et rend faux.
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
## OÙ VIT L'ÉTAT QU'UNE CAPACITÉ POSE : cette fiche n'a plus de champ d'état, un état vit dans l'EFFET qui le
## porte (`EffetCapacite.statuts_infliges`, qui lui donne sa chance, sa sauvegarde et sa vie propres et permet
## à un même coup d'en poser plusieurs), ou pour un pouvoir du CLASSEUR dans son groupe d100
## (`ParametresD100.statut_principal`). La seule question d'un appelant est « quel état cette capacité
## pose-t-elle ? » : la réponse est `get_etat_pose()`, plus bas. Chacun a sa porte :
##   • POSER un état       → `EffetCapacite.statuts_infliges` (porte : `les_etats_infliges`), ou
##                           `ParametresD100.statut_principal` — porte : `get_etat_pose` ;
##   • LEVER un état       → `EffetCapacite.statuts_leves`, porté par un effet `CURE_STATUT` (porte :
##                           `EffetCapacite.etats_leves_par`) ;
##   • ÊTRE INSENSIBLE à   → `EffetCapacite.statuts_immunises` (les états) et `EffetCapacite.types_capacites`
##                           (les capacités) ;
##   • LE NIVEAU d'un état → `EffetCapacite.niveau_effet`.
##
## DEUX SENTINELLES RESTENT ICI, ET CE SONT DES MOTS, PAS DES DONNÉES : `TOUS_LES_STATUTS` (« tout ») et
## `TOUS_LES_STATUTS_DES_VIVANTS` (« tout sauf ce qui appartient aux morts ») s'écrivent dans une LISTE
## d'états ; leur règle vit dans `EffetCapacite.etats_leves_par`. La fiche ne VÉRIFIE pas ces identifiants
## (un état inconnu ne lève simplement rien).
const TOUS_LES_STATUTS := "*"
const TOUS_LES_STATUTS_DES_VIVANTS := "all-status_alive"
## La capacité peut VISER UN MORT (le P_DEAD du classeur, le `target_dead` des listes d'états) : un sort qui
## relève, une parole qui interroge un cadavre. Sans ce drapeau, une cible à 0 PV est simplement refusée par
## les règles (« valide = false »), comme pour les attaques ordinaires.
@export var cible_les_morts: bool = false

@export_group("Résistance magique & méthode de touche")
## La cible peut RÉSISTER ENTIÈREMENT, avant même qu'on lance l'attaque : un tirage de pourcentage contre sa
## Résistance Magique. Une RM de 25 = 25 % de chances de résister, et une cible qui résiste n'est pas touchée
## (les autres cibles du groupe le sont). Un sort de soin laisse ceci à false.
@export var rm_enabled: bool = false
## Résistance aux sorts (d20 SEULEMENT) : la cible oppose à la capacité son niveau de RM (1d20 + niveau de
## l'attaquant + son bonus de SP contre la RM du défenseur + son bonus de RM). Une cible qui résiste n'est pas
## affectée du tout, mais les autres le sont normalement. Le d100 n'a pas cette notion : son RM ci-dessus EST
## la résistance.
@export var sr_enabled: bool = false
## Ajuste la RM de la cible POUR CE POUVOIR SEULEMENT (la fiche de la cible n'est jamais modifiée) : la
## valeur effective vaut « RM de la cible − mr_modifier ». +25 rend le pouvoir difficile à résister (RM 100
## tombe à 75), −10 plus facile (100 devient 110). Aucun bornage. 0 = aucun ajustement.
@export var mr_modifier: int = 0
## La capacité ne fait AUCUN jet d'attaque (boule de feu, souffle de dragon). Elle atteint alors
## simplement sa cible : ce sont les EFFETS qui se défendent chacun pour soi (EffetCapacite.sauvegarde),
## comme dans le VBA — une capacité peut passer ses dégâts pendant que son effet de statut est résisté.
@export var no_attack: bool = false
## La DÉFENSE que la capacité attaque, quand elle fait un jet d'attaque : la classe d'armure, ou une défense
## de sauvegarde (les règles d20 valent « 10 + la sauvegarde »). Sans objet pour une capacité en no_attack :
## là, ce sont les effets qui portent leur sauvegarde.
@export_enum("classe_armure", "vigueur", "reflexe", "volonte") var defense_ciblee: String = "classe_armure"
## Les TYPES de cette capacité, pour tous ses effets qui n'en déclarent pas : commodité d'un sort qui n'a qu'un
## effet — on écrit « psychique » une fois ici plutôt que de le répéter effet par effet. Un EFFET QUI A SA
## PROPRE LISTE L'EMPORTE ENTIÈREMENT (voir `EffetCapacite.types`) : on ne FUSIONNE pas les deux, sinon un
## effet ne pourrait plus retirer un mot donné par sa capacité.
##
## Le moteur en déduit les types de l'effet (`ReglesCombat.types_de_l_effet`) : c'est ainsi qu'un « +2 contre
## le feu » ou une immunité trouve sa cible.
##
## Le menu se calcule depuis le catalogue, les deux moitiés à la suite (voir `_validate_property` en tête de
## fichier) : les mots du CODE (`GameConstants.TYPES_D_EFFET`) d'abord, les identifiants d'ÉTATS
## (`Resources/Statuts`) ensuite, dans l'ordre de `Statuts.get_ids()`. C'est une aide à la saisie, PAS UN
## VERROU : un mot absent du menu reste permis et se range tel quel — c'est le cas d'un état renommé ou
## retiré du catalogue, dont une fiche garde la trace.
@export var types: Array[String] = []


## Cette capacité se bat-elle comme une arme ? — MODE STRATÉGIQUE UNIQUEMENT.
##
## Le mode stratégique juge un POUVOIR sur la Magie et la Résistance (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir), mais une TECHNIQUE MARTIALE doit pouvoir se juger comme un
## coup d'épée : avec ce drapeau à vrai, elle passe sur Skill contre Speed, le profil de l'ATTAQUE DE BASE
## (voir ReglesStrategiques.chances_de_toucher). Aucun autre mode ne le lit : le d20 et le d100 jugent une
## capacité par ses propres seuils (ParametresD100).
@export var attaque_physique: bool = false
## Le bonus de toucher de ce pouvoir, en POUR CENTAGE — MODE STRATÉGIQUE UNIQUEMENT.
##
## Il s'ajoute au pourcentage du toucher du pouvoir dans ce mode (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir). Pendant, pour une capacité, de `FicheItem.bonus_toucher`.
## Aucun autre mode ne le lit — le d20 lit `is_spell_attack` et `get_attaque_de_sort()`, le d100 ses seuils.
@export var bonus_toucher: int = 0
## Le bonus de critique de ce pouvoir, en POUR CENTAGE — MODE STRATÉGIQUE UNIQUEMENT.
##
## Il n'a d'effet que sur un pouvoir qui BLESSE : le pourcentage est calculé quand même (l'écran peut
## l'afficher), mais le résultat reste une simple touche (voir ReglesStrategiques._issue_de_touche).
@export var bonus_critique: int = 0
## Le sort demande un jet d'attaque (le « Firebolt », un rayon de givre) : il vise alors une DÉFENSE
## (`defense_ciblee`, la classe d'armure le plus souvent) comme n'importe quelle arme, et son bonus d'attaque
## ne vient pas de l'arme tenue mais du sort lui-même — voir get_attaque_de_sort().
##
## Laisser FAUX pour tout ce qui n'en demande pas : une boule de feu, un souffle, un soin. Pendant de
## `no_attack` : celui-là dit « aucun jet d'attaque », celui-ci « et quand il y en a un, il est magique ».
@export var is_spell_attack: bool = false
## Cette capacité frappe-t-elle avec l'ARME EN MAIN ? Le coup part-il de l'ARME équipée : une botte secrète, un
## « coup brutal » qui prend l'arme et y ajoute ses dégâts — oui ; une boule de feu, un souffle, un soin — non.
##
## C'est ce drapeau qui dira aux règles de maîtrise si l'arme compte pour cette capacité : en 5e le terme
## d'édition ne s'ajoute qu'aux armes connues, en 4e l'arme donne son bonus de maîtrise à qui la connaît, en 3e
## une arme inconnue se manie à −4 (voir `FicheItem.d20_categories` et `FicheEntite.get_bonus_attaque_arme`, le
## seul endroit où ces règles se brancheront). Un sort qui ne frappe pas avec l'épée ne paie rien de tout cela.
##
## À ne pas confondre avec `Effect.WEAPON_DAMAGE`, qui dit « tant de pour cent des dégâts d'ARME » : celui-là est
## un EFFET, celui-ci la CAPACITÉ — une capacité peut porter l'un, l'autre, ou les deux.
##
## Ce que le drapeau change, et où : la capacité DEMANDE un jet de touche (`ReglesD20.genre_de_pouvoir`,
## `ActionsDeCombat`), et ce jet suit le CHEMIN DE L'ARME (`ReglesD20._bonus_de_touche` →
## `FicheEntite.get_bonus_attaque_arme`, maîtrise d'édition et bonus de catégorie compris) même si elle porte
## `is_spell_attack` ou `stat_attaque` ; l'aperçu et la description d'adversaire lisent la même règle. Les
## dégâts d'arme, eux, passent par un effet `Effect.WEAPON_DAMAGE`.
@export var utilise_l_arme: bool = false
## La caractéristique avec laquelle cette capacité attaque : elle ne sert pas qu'à la magie — la Dextérité du
## gobelin et de sa dague, la Force du hobgoblin, l'Intelligence de la liche et de son contact paralysant.
##
## C'est elle que lit le JET D'ATTAQUE de la capacité (voir get_attaque_de_sort) : la base vient de la fiche ou
## de la classe, et son modificateur d'ici, comme la Force d'une épée pour un coup d'arme. `NONE` (le défaut) =
## la capacité ne dit rien et l'attaque suit le chemin ordinaire — l'arme équipée, ou la Force à défaut d'arme
## (voir FicheEntite.get_caracteristique_arme). La remplir est le CAS PARTICULIER, le SPÉCIFIQUE l'emportant
## sur le général : attaque naturelle hors Force, attaque de sort, pouvoir conféré par la race ou un objet.
##
## Le DD d'un EFFET ne la lit pas : sa chaîne est `EffetCapacite.stat_dd`, puis la caractéristique de la FICHE
## du lanceur, puis celle de sa CLASSE (voir EffetCapacite.get_dd).
@export var stat_attaque: GameConstants.Abilities = GameConstants.Abilities.NONE
## La capacité est une ATTAQUE DE BASE : le coup que la créature porte elle-même — ses griffes, ses crocs, la
## masse qu'elle tient — et non un pouvoir qu'elle lance. Le pit fiend du compendium en déclare trois, qui font
## sa multiattaque.
##
## Une fiche qui déclare une ou plusieurs attaques de base n'utilise plus son attaque par défaut
## (FicheEntite.attaquer_avec_arme) : à chaque coup d'une salve, le combattant prend l'une des siennes À TOUR
## DE RÔLE (voir FicheEntite.get_attaques_de_base).
@export var basic_attack: bool = false

@export_group("Hors combat")
## Lançable au camp (dans le donjon, hors des combats) : soins, bénédictions,
## restauration de mana, délivrance... C'est ce qui alimente la liste des sorts
## de camp de la fiche de personnage.
@export var sort_de_camp: bool = false
## Le RITUEL : la capacité ne se lance PAS pendant un combat. Elle est donc absente de la liste des actions
## du tour (voir Combat._remplir_liste_sorts) et l'IA ne la voit même pas (FicheEntite
## .get_capacites_utilisables). C'est l'autre face de `sort_de_camp` :
##   • `sort_de_camp` : « se lance AUSSI au camp » — le soin de 5e, qui combat ET repose ;
##   • `rituel`       : « ne se lance QU'au camp » — un rappel, une carte du donjon, un repos.
## Les deux alimentent la liste des sorts de camp de la fiche (voir est_utilisable_au_camp).
##
## Le verrou n'est PAS FicheEntite.peut_lancer() : au camp, la fiche lance ses sorts par le même
## `peut_lancer` (voir popup_fiche_perso). Ce qui l'écarte d'un combat est la LISTE, et rien d'autre.
@export var rituel: bool = false
## Téléportation offerte par la capacité : « Hinas » ressort du donjon, « Ryuka » ramène dans un
## lieu déjà connu. Le pouvoir ne fait que DÉCLARER la destination ; c'est le jeu qui l'exécute.
@export var teleportation: GameConstants.Teleportation = GameConstants.Teleportation.AUCUNE

@export_group("Second système (d100)")
## Paramètres de la capacité dans le système d100 (seuils, facteurs, variance, élément).
## Laissé vide, le système utilise ses valeurs par défaut. Le système d20 les ignore.
@export var parametres_d100: ParametresD100 = null

@export_group("Animation")
## L'IMPACT EN COMBAT CLASSIQUE (le couloir) : ce que le joueur voit se poser sur la cible — l'explosion de
## flammes d'une boule de feu, une gerbe de soin, un éclair.
##
## Une `PackedScene`, et non une simple texture : une explosion est une petite scène à elle (AnimatedSprite2D,
## CPUParticles2D, AnimationPlayer, un shader...). Vide = rien ne se joue.
##
## C'est l'écran CLASSIQUE qui la joue, et lui seul (`Combat.jouer_effet_visuel`) : posée sur la cible, jouée si
## elle sait se jouer toute seule, puis effacée — un effet visuel n'est pas un état. En TACTIQUE, elle sert de
## repli à `anim_tactical` (plus bas). Aucun projectile dans cet écran : `effet_de_projectile` ne concerne que le
## plateau. Sans objet hors des combats : le camp n'a pas d'écran de bataille.
@export var effet_visuel: PackedScene = null

## Combien d'IMPACTS pour un même sort, dans l'écran CLASSIQUE : 3 montre le MÊME effet trois fois de suite,
## espacées de `GameConstants.DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE` — une pluie de météores, une volée
## d'éclairs.
##
## PUREMENT VISUEL : ce nombre ne change AUCUNE règle (coups portés, jets, dégâts et états sont déjà réglés
## quand l'effet se pose). Pendant exact de `projectiles_par_cible` (plus bas), que seul le plateau lit. Sans
## objet hors du combat classique, seul écran qui joue `effet_visuel`.
@export_range(1, 10) var nombre_d_impacts: int = 1

## L'IMPACT EN COMBAT TACTIQUE (le plateau) : la même intention, posée sur une CASE au lieu d'un portrait. Le
## combat standard aligne des portraits dans un couloir, le tactique pose des sprites sur une grille : un même
## effet ne se pose ni au même endroit, ni à la même échelle, d'où un champ par écran.
##
## Elle est lue d'abord, `effet_visuel` prenant le relais si elle est vide (voir `_l_effet_d_un_pouvoir`).
## `effet_visuel` garde son nom : renommer un champ @export fait perdre la valeur écrite dans les `.tres`.
##
## Où elle tombe : sur CHAQUE CRÉATURE TOUCHÉE si `impact_global` est faux (le défaut), une seule fois sur la
## zone s'il est vrai. Vide = rien ne se joue.
@export var anim_tactical: PackedScene = null

## Le PROJECTILE du combat tactique : « flèche, rayon, boule » qui PART DU LANCEUR vers sa cible, l'impact
## (`anim_tactical`) tombant à l'arrivée.
##
## Le trajet dure exactement la durée du clip de ce projectile : une boule de feu (clip court) file et explose,
## un SOUFFLE (clip long, dont le visuel est le projectile) prend tout son temps — cela évite d'écrire une
## vitesse.
##
## Laisser la case vide est normal : sans projectile, l'impact se joue sur place. Aucun projectile dans le
## combat classique, qui ne joue que l'impact ; et un projectile ne part jamais sur soi-même ni quand la zone ne
## prend personne (seul l'impact se joue).
@export var effet_de_projectile: PackedScene = null

## Combien de PROJECTILES par cible visée : 1 par défaut (un par créature touchée), 3 donne une salve de trois
## vers chacune.
##
## PUREMENT VISUEL : ce nombre ne change AUCUNE règle — le nombre de COUPS, les jets, les dégâts et les états
## restent l'affaire du système (`multi_attack`, les effets).
@export_range(1, 10) var projectiles_par_cible: int = 1

## L'impact couvre-t-il la ZONE, ou tombe-t-il sur chaque cible ?
##
## FAUX (le défaut) : un impact PAR CRÉATURE TOUCHÉE, posé sur elle. VRAI : un seul impact, au centre de la zone,
## GROSSI par sa taille (`CROISSANCE_DE_L_IMPACT_PAR_CASE`, à côté de `ECHELLE_DES_EFFETS` dans l'écran
## tactique). Ne change rien aux règles ni à la liste des victimes : seulement OÙ l'impact se pose. Un impact de
## zone ne « rapetisse » jamais sous l'échelle normale du plateau.
@export var impact_global: bool = false


## ==============================================================================
## TEMPS RÉEL (préparation d'un mode temps réel)
## ==============================================================================
##
## RIEN NE LIT CES VALEURS AUJOURD'HUI : aucune capacité ne les écrit, et le tour par tour se sert de `portee`
## (l'énuméré Distance) comme il l'a toujours fait. Elles donnent au même pouvoir ses unités CHIFFRÉES, pour un
## jeu à grille.

@export_group("Temps réel (préparation)")
## Un facteur sur la vitesse de lancement, pour l'initiative pendant le round : 2.0 = deux fois plus vite,
## 0.5 = deux fois plus lent (un sort lent part après les autres).
##
## « 0 » veut dire « je ne dis rien » (la convention du projet) : un appelant doit le lire comme « aucun
## effet », jamais comme un sort à vitesse nulle.
@export var speed_factor: float = 0.0
## La portée en CASES : le pendant CHIFFRÉ de `portee`, dans la même unité que la vitesse d'une créature, que
## le même facteur convertit en pixels pour un jeu à grille (voir GameConstants.pixels_de_cases).
##
## « 0 » veut dire « je ne dis rien » : la bande de `portee` reste alors la seule à parler.
@export var range_squares: int = 0
## La portée minimale, en cases — une règle du mode STRATÉGIQUE (pendant de `FicheItem.range_squares_min`) :
## un pouvoir de tir qui ne se lance pas au contact. « 0 » = « je ne dis rien » ; seul le mode stratégique la lit
## (`ReglesStrategiques.peut_frapper_a_distance`).
@export var range_squares_min: int = 0
## Ce pouvoir offre-t-il une RIPOSTE ? (mode STRATÉGIQUE) : vrai veut dire qu'une attaque menée AVEC ce pouvoir
## ouvre une CONTRE-ATTAQUE à celui qui la reçoit — pendant exact du champ d'objet. FAUX par défaut (voir
## `FicheItem.riposte_active`, qui dit aussi en quoi la contre-attaque diffère de la riposte d'un effet).
@export var riposte_active: bool = false

## COMBAT D'ARMÉE (mode TACTIQUE) : cette capacité ANNULE la pénalité du tir au corps à corps.
## Un groupe qui manie une arme à distance au contact voit ses dégâts divisés par deux (voir
## `ReglesArmee.facteur_des_degats`), sauf s'il porte cette capacité — le trait d'un tireur de
## près, le don qui apprend à tirer à bout portant. Faux par défaut : rien ne change pour les autres.
@export var ignore_la_penalite_de_contact: bool = false

## La FORME de la zone et son CÔTÉ en cases : `forme_de_zone` dit ce que le pouvoir couvre, `taille_de_zone` son
## côté — voir GameConstants.FormeDeZone, où les quatre formes sont écrites (single, blast, burst, wall : les
## formes de D&D 4e).
##
## « 0 » pour la taille veut dire « je ne dis rien » : la forme retombe alors sur SINGLE, une seule créature.
## La PORTÉE DE LANCEMENT est `range_squares` (juste au-dessus) : en 4e on écrit « area burst 2 within 10 » —
## dix de portée, deux de forme. « 0 » de portée veut dire « la zone se pose SUR LE LANCEUR ».
@export var forme_de_zone: GameConstants.FormeDeZone = GameConstants.FormeDeZone.SINGLE
## La TAILLE de la forme ci-dessus : 0 = « je ne dis rien » et la forme retombe sur SINGLE (une créature). La portée de lancement, elle, est `range_squares`.
@export var taille_de_zone: int = 0
## La LARGEUR de la forme, en cases — le paramètre qui transforme une ligne, un mur ou un burst en RECTANGLE.
##
##   • LINE et WALL : nombre de cases de large (0 ou 1 = trait simple d'une case) ;
##   • BURST : largeur TOTALE du rectangle centré (la hauteur reste `2 × taille_de_zone + 1`) ; 0 garde le carré
##     de D&D 4e (`2 × taille_de_zone + 1` de côté) ;
##   • les autres formes (SINGLE, BLAST, CONE, EXPLOSION) l'ignorent.
##
## En mode TACTIQUE, la largeur d'une capacité de DÉGÂTS DE ZONE est réduite de moitié comme sa taille (au moins 1).
@export var largeur_de_zone: int = 0

## Qui ce pouvoir peut toucher SUR LE PLATEAU, champ à part qui ne remplace pas `cible` : `cible` dit ce que le
## classeur visait, dans l'écran où l'on choisit un GROUPE ; celui-ci dit ce que le plateau prend, CASE PAR CASE.
## La boule de feu en est l'exemple : un groupe de monstres d'un côté, tout le monde dans le cercle de l'autre.
##
## Son défaut est ENNEMI : tant qu'une capacité ne l'écrit pas, elle ne prend QUE des ennemis sur le plateau —
## un soin devra donc dire ALLY, un sort de zone bienveillant ALL_ALLY.
@export var cible_plateau: GameConstants.Target = GameConstants.Target.ENEMY

@export_group("Audio")
## Le SON de LANCEMENT de la capacité (le « cast ») : joué au moment où elle part réellement — coût payé, cibles
## retenues —, en combat comme au camp (`ActionsDeCombat.lancer_une_capacite` / `LancementsDeCamp.lancer`), donc
## pour les deux écrans de combat à la fois. VIDE = le son générique de repli de la configuration
## (`ConfigurationPartie.son_cast_generique`), et rien s'il est vide aussi.
@export var son: AudioStream = null
## Le SON DE L'EFFET de la capacité — l'impact, le soin, le renfort ou l'affaiblissement —, joué APRÈS le
## lancement, quand l'effet se pose (`Son.jouer_le_son_d_effet`). VIDE = le son GÉNÉRIQUE de la configuration qui
## correspond à la NATURE de la capacité (`get_nature_sonore` : `son_effet_degats`, `.son_effet_soin`,
## `.son_effet_boost`, `.son_effet_malediction`) ; si aucun ne convient non plus, rien.
@export var son_effet: AudioStream = null


## Le jet d'attaque de ce sort — la MÊME forme que celui d'une arme :
##
##     la base de la classe (sa table d'attaque, ou sa maîtrise) + le modificateur de la
##     caractéristique d'incantation + les bonus qui ne valent que pour les sorts
##
## C'est `FicheEntite.get_attaque_magique` qui calcule, avec la caractéristique de CETTE capacité quand elle en
## déclare une, sinon celle de la CLASSE du lanceur. Un bonus d'ARME n'entre pas ici
## (GameConstants.EffectTarget.ATTAQUE_SORT) : le « +1 » d'une épée n'aide pas un rayon ardent.
func get_attaque_de_sort(lanceur: FicheEntite) -> int:
	if lanceur == null:
		return 0
	return lanceur.get_attaque_magique(stat_attaque)


## Clé stable pour compter les usages (ENCOUNTER / DAILY) : l'id si renseigné, sinon le nom.
func get_identifiant() -> String:
	return id if not id.is_empty() else nom


## Toutes les classes dont ce sort fait partie : la forme SIMPLE (`classe`) et la LISTE (`classes`) réunies, sans
## doublon. `ALL` — le défaut — n'y entre pas : c'est « aucune classe en particulier », et non « toutes les
## classes » (voir appartient_a_la_classe).
func get_classes() -> Array[GameConstants.Classes]:
	var liste: Array[GameConstants.Classes] = []
	if classe != GameConstants.Classes.ALL:
		liste.append(classe)
	for id_classe in classes:
		if id_classe != GameConstants.Classes.ALL and not liste.has(id_classe):
			liste.append(id_classe)
	return liste


## Ce sort appartient-il à CETTE classe — au sens STRICT : elle est écrite dans le champ `classe` du sort, ou
## dans sa liste `classes`.
##
## Un sort dont AUCUNE classe n'est écrite n'appartient à personne ici : « ALL » veut dire « proposé à tout le
## monde », pas « dans la liste de tout le monde », sinon chaque sort sans étiquette tomberait dans la liste de
## toutes les classes. C'est la CLASSE qui inscrit ses sorts chez elle (voir DefinitionClasse.sorts_disponibles).
func appartient_a_la_classe(id_classe: GameConstants.Classes) -> bool:
	return get_classes().has(id_classe)


## Ce sort appartient-il à CETTE sous-classe (cette voie, ce domaine) — au sens STRICT, comme
## `appartient_a_la_classe` : l'identifiant est écrit dans la liste `sous_classes` du sort (voir ce champ).
##
## La question est celle de la VOIE, jamais d'une classe : le compendium écrit « Cleric (Light) » sans nommer le
## clerc, et les deux listes (`classes` et `sous_classes`) sont INDÉPENDANTES. Un identifiant VIDE ne répond
## jamais oui : une fiche sans voie ne doit pas reprendre les sorts de toutes les voies du catalogue.
func appartient_a_la_sous_classe(id_sous_classe: String) -> bool:
	var identifiant := id_sous_classe.strip_edges()
	return not identifiant.is_empty() and sous_classes.has(identifiant)


## Toutes les races dont ce pouvoir est le trait : la forme SIMPLE (`race`) et la LISTE (`races`) réunies, sans
## doublon — pendant exact de `get_classes()` pour l'espèce. `ALL` — le défaut — n'y entre pas : c'est « aucune
## race en particulier », et non « toutes les races » (voir `appartient_a_la_race`).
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
## Et `ALL` ne veut pas dire « tout le monde », exactement comme pour les classes : un pouvoir sans race écrite
## n'appartient à aucune. Une race désigne donc SES traits (`DefinitionRace.capacites` / `.talents`), et
## `FicheEntite.appliquer_capacites_de_race` va en plus chercher ceux qui se DÉCLARENT d'elle, par ici.
func appartient_a_la_race(id_race: GameConstants.Races) -> bool:
	return get_races().has(id_race)


## Les états que cette capacité lève, nommés : la réunion des listes `statuts_leves` de tous ses effets. Seule
## porte qui réponde à « quels états cette capacité annonce-t-elle lever ? ».
##
## Elle ne filtre RIEN : ni ce que la cible porte (c'est `get_statuts_a_lever`), ni les sentinelles — « * » et
## « all-status_alive » sont rendues TELLES QUELLES, et la règle de l'effet les interprète (voir
## `EffetCapacite.etats_leves_par`, l'unique copie). Le « TOUT » du classeur (le `SOIGNER_TOUT`, la SolDew) n'est
## pas une liste et vient du groupe d100 : c'est `get_statuts_a_lever` qui le rejoint aux autres.
func get_statuts_soignes() -> PackedStringArray:
	var liste := PackedStringArray()
	for effet in get_effets_pour(true):
		if effet == null:
			continue
		for identifiant in effet.statuts_leves:
			var propre := identifiant.strip_edges()
			if not propre.is_empty() and not liste.has(propre):
				liste.append(propre)
	return liste


## Le second effet du classeur lève-t-il tout ? La colonne 22 du classeur, gardée en enum dans
## `ParametresD100.type_effet_secondaire`, y répond par `SOIGNER_TOUT` (« Cure status »), qui met le masque
## d'états de la cible À ZÉRO.
##
## C'est la même chose que le drapeau le plus large de la fiche (`soigne_tous_les_statuts`, la SolDew), d'où
## la réunion ici : la fiche est lue par le COMBAT et par le CAMP, et aucun des deux n'a à connaître la forme
## de l'autre.
func _le_second_effet_leve_tout() -> bool:
	return parametres_d100 != null \
		and parametres_d100.type_effet_secondaire == GameConstants.EffetDuClasseur.SOIGNER_TOUT


## Ce que la capacité lève, sur les états qu'une cible PORTE (`FicheEntite.get_statuts_actifs`) : seul endroit où
## le combat et le camp l'apprennent.
##
## La règle n'est pas ici, elle est sur l'effet : cette fonction réunit la liste, puis la confie à
## `EffetCapacite.etats_leves_par`, qui rend les identifiants dans l'ORDRE où la cible les porte, et seulement
## ceux qu'elle porte vraiment (un état inconnu du catalogue ne lève rien, et « ne me lève jamais » passe avant
## tout). Trois sources, et rien d'autre :
##   • les `statuts_leves` de ses EFFETS — un effet `CURE_STATUT` nomme ce qu'il soigne ;
##   • le statut de son GROUPE d100 (`ParametresD100.statut_leve`) ;
##   • le « tout » du CLASSEUR (`SOIGNER_TOUT` du second effet), qui devient la sentinelle « * ».
func get_statuts_a_lever(portes: PackedStringArray) -> PackedStringArray:
	var nommes := get_statuts_soignes()
	if parametres_d100 != null:
		var leve := Statuts.id_du_statut(parametres_d100.statut_leve)
		if not leve.is_empty() and not nommes.has(leve):
			nommes.append(leve)
	# Le PLUS LARGE gagne : « Cure status » du classeur lève tout, écrit ici comme la sentinelle que la règle
	# de l'effet connaît déjà, plutôt que comme un cas à part.
	if _le_second_effet_leve_tout():
		nommes.append(TOUS_LES_STATUTS)
	return EffetCapacite.etats_leves_par(nommes, portes)


## La capacité atteint-elle un groupe qui se tient à cette distance ? La ligne du CONTACT est à la portée de
## tout le monde ; viser plus loin demande une portée au moins égale. Règle appliquée des deux côtés, joueur
## comme monstre.
func atteint(distance: GameConstants.Distance) -> bool:
	return int(distance) <= int(portee)


## La capacité se lance-t-elle AU CAMP (dans le donjon, hors des combats) ? C'est ce que demande la liste des
## sorts de camp de la fiche (voir FicheEntite.get_capacites_de_camp) : `sort_de_camp` l'autorise EN PLUS du
## combat, `rituel` ne l'autorise QU'ICI — le drapeau le plus strict gagne.
func est_utilisable_au_camp() -> bool:
	return sort_de_camp or rituel


## La capacité a-t-elle sa place dans les listes d'ACTION d'un combat — le menu de magie du joueur
## (Combat._remplir_liste_sorts), les pouvoirs d'un monstre et le choix de l'IA
## (FicheEntite.get_capacites_utilisables) ? Un rituel n'en est pas une : c'est ici que `rituel` se lit. La
## fiche, elle, continue de la MONTRER.
##
## Cette capacité est-elle une APTITUDE ? La question se pose ICI, et une seule fois : la fiche, les deux écrans
## et le carrefour des patrons la lisent par cette porte (voir
## FicheEntite.get_capacites_a_proposer_en_combat et ActionsDeCombat.aptitudes_possibles).
func est_une_aptitude() -> bool:
	return categorie == CATEGORIE_APTITUDE


func est_utilisable_en_combat() -> bool:
	return not rituel


## Les effets à appliquer selon l'ISSUE du jet de touche : toujours ceux de base, plus ceux de touche ou ceux
## de raté. Point de lecture UNIQUE — les règles décident si le coup a porté, la capacité déclare ce qui
## s'ensuit.
func get_effets_pour(a_touche: bool) -> Array[EffetCapacite]:
	var liste: Array[EffetCapacite] = []
	liste.append_array(effets)
	liste.append_array(effets_hit if a_touche else effets_miss)
	return liste


## LA NATURE SONORE de la capacité : laquelle des quatre familles de sons génériques d'effet lui revient (voir
## `Son.jouer_le_son_d_effet`), quand elle n'a pas son propre `son_effet`. Rend un `GameConstants.Effect` :
##   • `DAMAGE` pour ce qui blesse — `DAMAGE`, `WEAPON_DAMAGE`, `EXECUTION` ;
##   • `HEAL` pour un soin ;
##   • `BOOST` pour un renfort ;
##   • `CURSE` pour un affaiblissement ;
##   • `-1` quand la capacité ne fait rien de ces quatre choses (invocation, état seul, délivrance, riposte).
##
## Les effets de BASE (`effets`) et ceux qui ne partent que sur une TOUCHE (`effets_hit`) comptent tous les deux.
## Un pouvoir du CLASSEUR (d100) dont la fiche ne déclare aucun de ces effets lit sa colonne « Type »
## (`ParametresD100.type_effet`), quand il porte une valeur. L'ORDRE de priorité — dégâts, soin, renfort,
## affaiblissement — est celui des quatre sons de la configuration : un sort qui blesse ET maudit sonne ses dégâts.
func get_nature_sonore() -> int:
	var degats := false
	var soin := false
	var renfort := false
	var malediction := false
	var tous: Array[EffetCapacite] = []
	tous.append_array(effets)
	tous.append_array(effets_hit)
	var du_classeur: GameConstants.Effect = GameConstants.Effect.STATUT
	var a_du_classeur := false
	if parametres_d100 != null and parametres_d100.porte_une_valeur:
		du_classeur = parametres_d100.type_effet
		a_du_classeur = true
	for effet in tous:
		if effet == null:
			continue
		match effet.type:
			GameConstants.Effect.DAMAGE, GameConstants.Effect.WEAPON_DAMAGE, GameConstants.Effect.EXECUTION:
				degats = true
			GameConstants.Effect.HEAL:
				soin = true
			GameConstants.Effect.BOOST:
				renfort = true
			GameConstants.Effect.CURSE:
				malediction = true
			_:
				pass
	if a_du_classeur:
		match du_classeur:
			GameConstants.Effect.DAMAGE, GameConstants.Effect.WEAPON_DAMAGE, GameConstants.Effect.EXECUTION:
				degats = true
			GameConstants.Effect.HEAL:
				soin = true
			GameConstants.Effect.BOOST:
				renfort = true
			GameConstants.Effect.CURSE:
				malediction = true
			_:
				pass
	if degats:
		return GameConstants.Effect.DAMAGE
	if soin:
		return GameConstants.Effect.HEAL
	if renfort:
		return GameConstants.Effect.BOOST
	if malediction:
		return GameConstants.Effect.CURSE
	return -1


## Cette capacité accepte-t-elle ce type d'entité ? `ALL` des deux côtés laisse passer ; sinon il faut le même
## type. Porte unique du ciblage de capacité.
func accepte_le_type(type_entite: GameConstants.TypeEntite) -> bool:
	return GameConstants.type_entite_correspond(targettype, type_entite)

## Le pendant sur une entité déjà montée : `accepte_le_type` lit son `type_entite`.
func accepte_l_entite(entite: FicheEntite) -> bool:
	return entite != null and accepte_le_type(entite.type_entite)


## Le type de dégâts que cette capacité inflige, tel que sa fiche le déclare — LU, JAMAIS TIRÉ.
##
## `ReglesD100.element_effectif` répond la même chose pour un pouvoir du classeur, mais il passe par
## `attaquer_avec_arme()` quand le pouvoir porte l'élément de l'arme, et cette fonction-là lance les dés de
## dégâts : une décision qui n'est pas un coup (l'IA qui cherche où poser sa zone, une infobulle) ne doit pas
## décaler la suite des tirages. Ici on LIT la fiche de l'arme tenue (`FicheItem.effet_type`).
##
## D'où vient l'élément, les deux systèmes ne le rangeant pas au même endroit :
##   • d100 : dans les COLONNES du pouvoir (`ParametresD100.element`) — ou l'élément de l'ARME TENUE quand le
##     mot-clé « Weapon » le demande (`element_de_l_arme`) ;
##   • d20 : sur l'EFFET qui frappe (`EffetCapacite.type_degats`), qui décide de la résistance.
##
## `TypeDegats.AUCUN` quand rien ne frappe : un renfort, une malédiction ou un soin ne résiste à rien et
## personne n'y résiste.
func get_element_declare(porteur: FicheEntite = null) -> GameConstants.TypeDegats:
	var params := parametres_d100
	if params != null:
		if not params.element_de_l_arme:
			return params.element
		# « Weapon » : l'élément vient de ce qui frappe RÉELLEMENT — l'arme tenue, ou l'attaque NATURELLE de la
		# créature quand elle n'en tient aucune, comme le lit `attaquer_avec_arme()`, sans son jet de dés. Sans
		# porteur, la colonne du pouvoir reste la seule réponse.
		if porteur != null:
			var arme := porteur.get_arme_equipee()
			return arme.effet_type if arme != null else porteur.type_effet
		return params.element
	for effet in get_effets_pour(true):
		if effet != null and effet.type == GameConstants.Effect.DAMAGE:
			return effet.type_degats
	return GameConstants.TypeDegats.AUCUN


## L'état que cette capacité pose, quel que soit le système — sa seule question, et une seule réponse pour tous
## ses appelants : le CLASSEUR répond par son groupe (`ParametresD100.statut_principal`), le d20 par le premier
## effet qui en porte un (`EffetCapacite.statuts_infliges`).
##
## Aucun appelant n'a donc à choisir entre les deux systèmes : `ActionsDeCombat` s'en sert pour déposer l'état
## d'un pouvoir du classeur, et les deux journaux pour dire « X résiste ».
##
## Elle ne rend que le PREMIER état, parce qu'elle répond à « y a-t-il un état ? » : la POSE et les SIGLES, eux,
## passent par les effets, un état à la fois (voir `ApplicationEffets` et l'écran de combat).
func get_etat_pose() -> String:
	if parametres_d100 != null:
		var principal := Statuts.id_de_l_effet_du_classeur(parametres_d100.statut_principal)
		if not principal.is_empty():
			return principal
	for effet in get_effets_pour(true):
		if effet == null:
			continue
		for identifiant in effet.les_etats_infliges():
			return identifiant
	return ""


## L'effet qui juge l'état : celui qui porte la sauvegarde décidant du sort de l'état posé. C'est lui que le
## combat transmet à la fiche au moment où l'état tombe, pour que l'entrée d'état garde la DIFFICULTÉ ÉCRITE du
## compendium (« DC 14 »), la caractéristique, la DURÉE annoncée (« for 1 minute ») et l'intention de rejouer le
## jet à chaque tour.
##
## La sauvegarde se cherche dans les DEUX listes, et l'ordre compte : un pouvoir à sauvegarde la porte dans
## `effets`, une attaque à rider dans `effets_hit` (le coup doit porter d'abord).
##
## Rend null quand la capacité n'annonce aucune sauvegarde : l'état tombe alors tel quel, avec la durée de son
## catalogue, comme les états du classeur.
func get_effet_de_l_etat() -> EffetCapacite:
	for effet in effets:
		if effet != null and effet.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			return effet
	for effet in effets_hit:
		if effet != null and effet.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			return effet
	return null


## L'effet qui décrit la vie de l'état que la capacité inflige : sa formule (la QUANTITÉ, lue par
## `DiceUtils.get_value` à chaque tour), son ÉLÉMENT et sa DURÉE. Pendant exact de ce qu'une ARME annonce de son
## état (voir Combat.effet_de_l_etat_de_l_arme) : une capacité peut dire la force de ce qu'elle pose —
## « Régénération 1d6 », « Brûlure 2d4 ». Sans elle, l'état suit son catalogue.
##
## L'ordre de préférence est la règle : l'effet qui porte la SAUVEGARDE passe d'abord (voir
## get_effet_de_l_etat), et à défaut le premier effet qui se DÉCLENCHE CHAQUE TOUR ; puis le pouvoir du
## classeur, dont la durée gouverne ce qu'il pose.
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
	# À DÉFAUT, LE POUVOIR DU CLASSEUR DIT LA SIENNE : sa capacité d100 porte une durée — le type, la valeur,
	# l'option temporaire — qui gouverne ce qu'il pose, l'état compris. Sans valeur écrite (0), l'état reste à
	# son catalogue. Sauf l'option `temporaire`, qui n'a pas besoin de valeur : elle est lue par la fin de
	# rencontre (voir FicheEntite.retirer_etats_temporaires).
	if parametres_d100 != null and (parametres_d100.duree_valeur > 0 or parametres_d100.temporaire):
		var venant_du_pouvoir := EffetCapacite.new()
		venant_du_pouvoir.duree_type = parametres_d100.duree_type
		venant_du_pouvoir.duree_tours = parametres_d100.duree_valeur
		venant_du_pouvoir.temporaire = parametres_d100.temporaire
		return venant_du_pouvoir
	return null


## Le niveau que l'état d'une capacité reçoit : celui de l'effet qui porte cet état — le premier, dans `effets`
## puis `effets_hit`, qui le nomme dans ses `statuts_infliges` ET annonce un niveau. À défaut, c'est le juge de
## la sauvegarde (ou la source de l'état) qui dit le sien, comme le module le fait (`ApplicationEffets` :
## « if effet.niveau_effet > 0 ») : un état du classeur ne nomme pas toujours l'effet qui le pose. Et 0 quand
## personne n'annonce rien.
func get_niveau_de_l_etat() -> int:
	var pose := get_etat_pose()
	if not pose.is_empty():
		for paquet in [effets, effets_hit]:
			for element in paquet:
				var effet: EffetCapacite = element
				if effet != null and effet.niveau_effet > 0 and effet.statuts_infliges.has(pose):
					return effet.niveau_effet
	var source := get_source_de_l_etat()
	return source.niveau_effet if source != null else 0
