@tool
class_name EffetCapacite
extends Resource

@export_group("Nature de l'effet")
## Ce que l'effet FAIT : des dégâts, un soin, un renfort, un affaiblissement, un drainage, un état posé, une délivrance…
@export var type: GameConstants.Effect = GameConstants.Effect.DAMAGE
## Ce que l'effet TOUCHE : les PV, une caractéristique, une défense, une sauvegarde… (`GameConstants.EffectTarget`).
## `EffectTarget.FATIGUE` vise le COMPTEUR de fatigue (`FicheEntite.fatigue`) : un effet `DAMAGE` l'AUGMENTE
## de sa formule (« 10 » = dix points de fatigue de plus), un `HEAL` la fait redescendre — voir
## `ApplicationEffets._appliquer_un_effet` et `FicheEntite.appliquer_effet_hors_combat`.
@export var cible_stat: GameConstants.EffectTarget = GameConstants.EffectTarget.HP
## Le TYPE D'ENTITÉ QUE CET EFFET VISE (`GameConstants.TypeEntite`) : `ALL` par défaut — il ne filtre rien. Le
## SENS d'un type précis dépend du TYPE D'EFFET :
##   • `DAMAGE`, `HEAL` (et tous les effets ordinaires) : la CIBLE est filtrée — l'effet ne s'applique qu'aux
##     créatures de ce type, et le journal dit pourquoi les autres sont écartées ;
##   • `BOOST`, `CURSE` : ce n'est PAS un filtre de cible, mais une CONDITION « contre ce type » — le bonus ou le
##     malus ne compte que dans les coups opposés à une créature de ce type (attaque, dégâts, CA, défenses,
##     sauvegardes), jamais dans les totaux généraux. Un `BOOST` de `targettype = MORT_VIVANT` posé sur un allié
##     humanoïde reste donc valable, mais ne protège que contre les morts-vivants.
##
## C'est aussi la porte des effets spécifiques à un type : un sort de zone qui frappe tous ses voisins peut
## n'exécuter qu'un de ses effets sur les morts-vivants, sans que le reste du sort ignore les autres.
@export var targettype: GameConstants.TypeEntite = GameConstants.TypeEntite.ALL
## L'élément des dégâts — celui dont la cible peut être résistante ou faible, celui que cet effet INFLIGE, celui
## qu'une absorption, une réduction ou une riposte se choisissent.
## Ce n'est plus lui que lisent les protections (`IMMUNITE_TYPE_DEGATS`, RÉSISTANCE, ABSORPTION) : c'est
## `types_degats_proteges`, plus bas, qui porte la LISTE des types dont on ne subit rien ou moins.
@export var type_degats: GameConstants.TypeDegats = GameConstants.TypeDegats.MAGIQUE
## La CATÉGORIE DE CET EFFET (voir `GameConstants.Rarete`) : elle dit DEUX choses selon le RÔLE de l'effet.
##
##   • QUAND IL FRAPPE — un effet de dégâts, une riposte, un état qui ronge chaque tour : sa CATÉGORIE DE
##     SOURCE. Une source de catégorie supérieure à celle d'une résistance ou d'une immunité de ce type de
##     dégâts l'IGNORE (voir `GameConstants.rarete_perce`, l'unique règle) : un sort divin traverse la
##     résistance au feu d'une potion commune.
##   • QUAND IL PROTÈGE — `IMMUNITE_TYPE_DEGATS`, `RESISTANCE`, `ABSORPTION` : la CATÉGORIE DE LA PROTECTION.
##     Seule une source STRICTEMENT supérieure la traverse.
##
## « AUCUN » (le défaut) veut dire « cette donnée ne se prononce pas », des deux côtés : ni une source ni une
## protection qui se taisent ne percent quoi que ce soit. Ce champ décrit CET effet-ci : la catégorie du SORT
## vit sur `FicheCapacite.rarete`, celle de l'ARME sur `FicheItem.rarete`.
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.AUCUN
## La MATIÈRE QUI PERCE CETTE PROTECTION (voir `GameConstants.Matiere`) : le SECOND axe, à côté de `rarete`,
## jamais mélangé avec elle. C'est le « resistance to bludgeoning, piercing, and slashing from nonmagical
## weapons that aren't SILVERED » de 5e : cette protection-ci tombe devant une arme d'ARGENT (ou d'ADAMANTINE).
##
## Il ne se lit que sur une protection (`IMMUNITE_TYPE_DEGATS`, `RESISTANCE`, `ABSORPTION`), comme `rarete`, et
## « AUCUNE » (le défaut) veut dire « aucune matière ne la perce ». Quand la protection nomme les DEUX axes (une
## `rarete` ET une matière), il FAUT LES DEUX pour la percer : la règle est écrite une seule fois, dans
## `GameConstants.protection_percee`.
## La matière de CE QUI FRAPPE ne vit pas ici : elle est sur l'arme (`FicheItem.matiere`) ou sur le trait d'une
## créature (`FicheCapacite.matiere`).
@export var matiere_qui_perce: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## La valeur de l'effet, en dés ou en nombre (« 2d6+4 », « -2 » pour un malus de statistique).
@export var formule: String = "1d6"
## Ce que lisent les IMMUNITÉS — un seul champ par immunité, et c'est celui de l'immunité qui parle :
##
##   • IMMUNITE_TYPE_DEGATS  -> `types_degats_proteges`, plus bas : les types de dégâts dont on ne subit rien
##     (LISTE, la même que lisent une RÉSISTANCE et une ABSORPTION) ;
##   • IMMUNITE_STATUTS      -> `statuts_immunises` : les identifiants du catalogue Statuts (« poison »…) ;
##   • IMMUNITE_CAPACITE     -> `types_capacites` : les capacités contre lesquelles on est protégé ;
##   • IMMUNITE_SORT_NIVEAU  -> `formule` : le NIVEAU d'emplacement, un nombre (0 = un tour de magie) ;
##   • IMMUNITE_TYPES        -> `types_immunises` : les TYPES D'ATTAQUE dont on ne subit RIEN (les mots de
##     `types` : « psychique », « spell », « objet »…) — la seule qui refuse l'effet ENTIER.
##
## C'est le TYPE de l'effet qui dit QUELLE liste est lue : il n'y a pas deux façons d'écrire la même protection.
## Le champ `type_degats` reste, lui, l'élément des dégâts qu'un effet INFLIGE.
## L'inspecteur en fait un menu des états écrits (`Statuts.get_ids_des_fichiers`, via `_validate_property` —
## voir `MenusDeLInspecteur`) : le vocabulaire des ÉTATS SEULS, pas celui des `types`.

## Les CHANCES QUE CET EFFET SE DÉCLENCHE, EN POUR CENT — c'est ce qui permet à UN coup de porter PLUSIEURS
## effets, chacun avec les siennes (paralysie 30 %, mort 5 %, level drain 15 %).
##
## 100 (le défaut) ne change rien et ne tire AUCUN dé : le dé n'est roulé que si la valeur est strictement
## entre 0 et 100, et un effet raté n'entraîne ni sa sauvegarde ni son état. C'est l'ordre des dés de tout le
## jeu qui est en jeu.
## 0 ou moins = jamais (aucun dé non plus), 100 ou plus = toujours.
## Lu à UN SEUL endroit (voir ApplicationEffets._appliquer_un_effet), donc il vaut pour un SORT, un pouvoir
## du classeur, un PIÈGE, un événement de voyage et un coup d'arme.
@export var chance: int = 100

## L'ÉTAT DU CATALOGUE QUE CET EFFET POSE (identifiant de `Statuts`), vide pour un effet qui ne fait qu'une
## valeur. C'est la brique qui donne à un état sa propre chance, sa propre sauvegarde et sa propre vie (durée,
## formule, élément) : plusieurs effets d'un même coup peuvent donc en poser plusieurs.
##
## La liste est la SEULE forme : une capacité ne pose plus d'état par un champ à elle, seulement par ses effets.
## Le même état écrit aux deux endroits n'est posé qu'UNE FOIS : dès qu'un effet du coup le porte, les autres
## effets du même coup se taisent (voir ActionsDeCombat et ApplicationEffets).
##
## La façon la plus simple d'écrire un effet qui ne fait QUE cela est son `type = Effect.STATUT` : aucune
## valeur n'est alors calculée (aucun dé tiré pour rien), et l'état suit son CATALOGUE — sa durée, sa force et
## ses dégâts par tour. Pour dire « Brûlure 2d4 », il faut en plus la formule et `declencher_chaque_tour` :
## c'est _effet_par_tour qui lit l'un et l'autre (voir FicheEntite).
##
## L'identifiant se choisit dans un menu (`Statuts.get_ids_des_fichiers()`, via `_validate_property` — voir
## `MenusDeLInspecteur`) : une faute de frappe ne casse rien, elle fait qu'aucun état n'est posé, en silence.
## La porte unique est `les_etats_infliges`, plus bas : aucun appelant n'a à savoir comment la liste est
## écrite, ni même combien d'états un effet en porte.
@export var statuts_infliges: PackedStringArray = PackedStringArray()
## L'ÉTAT QUE CET EFFET LÈVE — l'opposé du champ du dessus ; le d100 exprime sa levée par
## `ParametresD100.statut_leve`, ou par ce champ comme le d20.
##
## Sans lui, une levée du d20 ne saurait prendre que par CATÉGORIE (`categories_dispel`). Une levée qui NOMME un
## état est la visée la plus précise, et elle l'emporte sur tout le reste :
##   • elle prend cet état-LÀ, quelles que soient ses CATÉGORIES — même une levée par ailleurs restrictive ;
##   • elle satisfait `Statut.dispellable_seulement_si_nomme` ;
##   • elle ne force pas ce qui refuse par nature : un effet ou un état à `dispellable = false` (les paliers de
##     fatigue) et un état `reserve_aux_morts` échappent encore (voir FicheEntite._etat_echappe_a_la_levee).
##
## C'est une LISTE, comme `statuts_infliges` : un remède peut en soigner plusieurs. VIDE (le défaut) ne change
## rien — les effets DISPEL du catalogue gardent leur sémantique des catégories.
## Le menu vient du catalogue (`Statuts.get_ids_des_fichiers`, des cases à cocher) : une faute de frappe ferait
## qu'aucun état ne serait levé.
@export var statuts_leves: PackedStringArray = PackedStringArray()
## Les ÉTATS DU CATALOGUE AUXQUELS CET EFFET REND INSENSIBLE : la même liste que `statuts_infliges`, dans
## l'autre sens. Une immunité est un effet comme un autre : elle ne vit que sur l'effet, jamais sur la
## fiche de la capacité.
##
## C'est la seule forme : `type_statuts`, le champ singulier qui nommait l'état d'un effet `IMMUNITE_STATUTS`, a
## été retiré — cette liste porte ce qu'un effet de N'IMPORTE QUEL type protège, sans exiger qu'il soit une
## immunité (les « Immunités » d'une créature, un pouvoir qui protège celui qu'il touche).
## Une IMMUNITÉ n'est pas une LEVÉE : ici on empêche d'ATTRAPER l'état (voir FicheEntite.est_immunise_contre,
## l'unique juge, que `appliquer_statut` consulte) ; `statuts_leves`, juste au-dessus, le RETIRE.
@export var statuts_immunises: PackedStringArray = PackedStringArray()
## Les TYPES D'ATTAQUE AUXQUELS CET EFFET REND INSENSIBLE : l'autre moitié de `types_degats_proteges` — être
## insensible non pas à un ÉLÉMENT, mais à la NATURE de ce qui arrive. Le VOCABULAIRE est celui de `types`
## (`Statuts.get_vocabulaire_des_types_d_effet`) : les mots du MOTEUR (« feu », « tranchant », « psychique »,
## « spell », « objet »…) ET les identifiants d'ÉTATS du catalogue ; le MENU les propose en cases à cocher.
##
## Elle compare les mots d'un effet ARRIVANT, tels que `ReglesCombat.types_de_l_effet` les rassemble — ses
## `types` écrits, son ÉLÉMENT, les ÉTATS qu'il pose et la CATÉGORIE de la capacité qui le porte (« spell » pour
## un sort, « objet » pour un pouvoir d'objet) :
##   • `IMMUNITE_STATUTS` arrête un ÉTAT : le reste de l'effet passe (une épée qui empoisonne blesse quand même) ;
##   • `IMMUNITE_TYPE_DEGATS` arrête les DÉGÂTS d'un élément, et rien d'autre ;
##   • celle-ci arrête L'EFFET ENTIER, quelle que soit sa nature — la plus large des trois.
##
## Elle se demande EFFET PAR EFFET, pas par capacité (voir `ApplicationEffets`) : un sort qui frappe l'esprit ET
## brûle le corps est refusé sur son effet psychique et passe sur l'autre, là où `IMMUNITE_CAPACITE` écarte la
## capacité ENTIÈRE. VIDE (le défaut) ne protège de rien.
@export var types_immunises: PackedStringArray = PackedStringArray()
## Les CAPACITÉS CONTRE LESQUELLES CET EFFET PROTÈGE — le pendant du champ du dessus pour le type
## `IMMUNITE_CAPACITE`. Elle remplace le champ singulier `type_capacite`, qui ne pouvait nommer qu'UNE capacité.
##
## Ce sont des RÉFÉRENCES DE RESSOURCES : comparer deux capacités se fait par IDENTITÉ, et à défaut par
## IDENTIFIANT (`FicheCapacite.id`), parce qu'un pouvoir ou un objet COPIÉ est un AUTRE objet en mémoire — sans
## quoi une immunité posée sur une copie ne protégerait de rien (voir `FicheEntite._est_la_meme_capacite`).
##
## Elle est lue à deux endroits : `FicheEntite.ecarte_la_capacite` — la question GRATUITE posée par l'IA à chaque
## cible avant de gaspiller un tour (il suffit qu'UNE des capacités nommées soit celle qui arrive) — et
## `ApplicationEffets`, qui s'en sert pour ne rien appliquer et le dire au journal. VIDE (le défaut) ne protège
## de rien.
@export var types_capacites: Array[FicheCapacite] = []
## Les TYPES DE DÉGÂTS CONTRE LESQUELS CET EFFET PROTÈGE SON PORTEUR.
##
## C'est le TYPE DE L'EFFET — et sa `cible_stat` — qui dit ce que la liste vaut : une seule forme à remplir,
## trois protections à lire.
##   • `IMMUNITE_TYPE_DEGATS`   → ABSOLU : rien ne passe, ni réduction, ni résistance, ni absorption ;
##   • BOOST/CURSE `RESISTANCE` → des POUR CENTS (« Potion of Fire Resistance » : +50) ;
##   • BOOST/CURSE `ABSORPTION` → des pour cents AU-DELÀ de 100 (+50 = +150, la moitié des dégâts rendue en PV).
## `type_degats` n'est plus lu par ces trois-là : il garde son emploi propre — l'élément des dégâts qu'un effet
## INFLIGE, celui d'une RIPOSTE, et le mot que `ReglesCombat.types_de_l_effet` ajoute à ses types.
##
## Elle couvre les DEUX familles de `GameConstants.TypeDegats` : les ÉLÉMENTS (feu, froid, poison, sacré…) et les
## TYPES D'ATTAQUE des armes (tranchant, perforant, contondant). Le MENU vient de l'énuméré lui-même, en cases à
## cocher. VIDE (le défaut) ne protège de rien : une ABSORPTION sans type ne vaut donc plus « magie ».
## Elle ne vaut pas pour `DR` (`EffectTarget.DR`), une RÉDUCTION PLATE qui couvre déjà les trois types physiques
## sans regarder son `type_degats` (voir `get_reduction_totale`) ; `ER` et `ALL_RESISTANCES` sont des CATÉGORIES.
##
## Sa CATÉGORIE décide de qui la perce : le champ `rarete`, en haut de cette fiche, dit où se situe CETTE
## protection, et une source STRICTEMENT au-dessus la traverse (voir `GameConstants.rarete_perce`, l'unique
## règle, et `FicheEntite.get_resistance_totale`). « AUCUN » (le défaut) ne se perce jamais, et une source qui ne
## se prononce pas ne perce rien : il faut une catégorie DES DEUX CÔTÉS.
@export var types_degats_proteges: Array[GameConstants.TypeDegats] = []
## La CARACTÉRISTIQUE QUI S'AJOUTE À LA VALEUR — c'est ce qui écrit « 1d6 + Force » : l'effet porte ses dés,
## cette caractéristique porte le reste (son MODIFICATEUR, pas sa valeur entière). Le total suit donc les
## renforts, la fatigue et l'équipement du LANCEUR, au lieu d'être figé dans la formule.
##
## NONE (le défaut) ne change rien : la valeur est celle de `formule`. Quand le nombre est DÉJÀ dans les dés
## (« 2d6 + 5 » dans les compendiums de 5e), il faut laisser NONE, sinon la caractéristique serait comptée deux
## fois. Lu par FicheEntite.valeur_d_un_effet, le point de passage de la valeur d'un effet lancé.
@export var stat_effet: GameConstants.Abilities = GameConstants.Abilities.NONE
## Ajoute le modificateur de la caractéristique d'INCANTATION du lanceur sans avoir à la nommer.
##
## Les deux champs se partagent le travail : `stat_effet` NOMME la caractéristique (« 1d6 + Force », le cas
## particulier) ; celui-ci dit « celle de ma CLASSE » — un magicien ajoute son Intelligence à ses sorts sans
## qu'aucun d'eux ait à la répéter. C'est la même cascade que le DD (voir get_dd) : le spécifique l'emporte.
##
## Faux (le défaut) ne change rien. Un sort dont le nombre est DÉJÀ dans les dés (« 2d6 + 5 ») doit le laisser
## faux, sinon la caractéristique serait comptée deux fois. Lu par FicheEntite.valeur_d_un_effet.
@export var ajoute_l_incantation: bool = false
## La VALEUR VIENT D'UNE CARACTÉRISTIQUE, et non de `formule` : c'est par là que passent les EXCEPTIONS DE
## CLASSE du d20 — le moine ajoute sa Sagesse à sa CA, le paladin son Charisme (« chance ») à TOUTES ses
## sauvegardes.
##
## NONE (le défaut) : la valeur est celle de `formule`. « EN SUPPLÉMENT », jamais « à la place » : sur un don
## PASSIF, cet effet s'AJOUTE à ce que la valeur contient déjà — la Dextérité d'une CA ne disparaît pas parce
## qu'un moine y ajoute sa Sagesse. `formule` est alors IGNORÉE : laisser « 0 ».
@export var stat_source: GameConstants.Abilities = GameConstants.Abilities.NONE
## Tous les combien de NIVEAUX la valeur grandit (0 = aucune croissance de niveau).
@export var level_scaling: int = 0
## Ce qu'un palier de `level_scaling` ajoute à la valeur (une formule de dés).
@export var scaling_strength: String = "1d6"
## Le niveau du PREMIER palier, quand la croissance ne commence pas au niveau 1 (0 = aucun décalage).
@export var level_scaling_offset: int = 0
## Le nombre MAXIMUM de paliers de niveau comptés (0 = aucun plafond).
@export var level_scaling_cap: int = 0
## Tous les combien de NIVEAUX D'EMPLACEMENT au-dessus du minimum la valeur grandit (0 = aucune croissance).
@export var slot_scaling: int = 0
## Ce qu'un palier de `slot_scaling` ajoute à la valeur (une formule de dés).
@export var slot_strength: String = "1d6"
## Le NIVEAU DE CET EFFET — et le SPÉCIFIQUE l'EMPORTE SUR LE GÉNÉRAL. Il commande DEUX choses, pour cet
## effet SEUL :
##   • la multiplication de SA formule (voir `formule_effective`) ;
##   • le NIVEAU de l'état qu'il pose lui-même (voir `statuts_infliges`).
## À 0 (le défaut), l'effet SUIT CE QUE LA SOURCE QUI L'APPLIQUE ANNONCE : le niveau d'état de la capacité ou
## de l'objet (`get_niveau_de_l_etat`), le `niveau_effet` d'un événement de voyage. Un piège et un placeable
## n'ont plus de niveau à eux — chaque effet porte le sien. Si personne n'annonce rien, il part à la BASE
## (niveau 1) : 0 et 1 valent la base une fois.
@export var niveau_effet: int = 0

## La CUMULABILITÉ DE CET EFFET (voir GameConstants.Cumul) : quand deux sources touchent la MÊME valeur de
## la fiche, s'ajoutent-elles, ou une seule compte-t-elle ?
##
## `SELON_LA_SOURCE` (le défaut) ne change rien à la nature de l'effet : un DON s'ajoute (il est permanent),
## un ÉTAT concourt pour la place unique (il est temporaire — deux bénédictions ne se sont jamais
## additionnées). `CUMULABLE` = une bénédiction qui s'AJOUTE à l'objet qu'on porte ; `NON_CUMULABLE` = un
## effet qui ne s'ajoute à rien.
##
## Elle ne dit rien de l'EFFICACITÉ : un effet non cumulable n'est pas plus faible, il prend seulement la
## place d'un autre. Voir FicheEntite.get_stat_totale.
@export var cumul: GameConstants.Cumul = GameConstants.Cumul.SELON_LA_SOURCE
## « Ce bouclier se pose-t-il par-dessus l'armure que je porte ? » — le SECOND réglage, propre aux effets
## qui AUGMENTENT LA DÉFENSE (la `classe_armure` du d20, la `defense` du d100). Les deux disent des choses
## différentes, et un sort peut avoir besoin des deux :
##   • `cumul` dit s'il s'ajoute à un AUTRE EFFET posé sur la même valeur ;
##   • ce bool dit s'il s'ajoute à l'ARMURE que la cible porte déjà — le « mage armor » de 5e, qui ne se pose
##     pas sur une cotte de mailles mais se cumule très bien avec une bénédiction.
##
## Vrai (le défaut) : l'effet compte, comme tous ceux d'aujourd'hui. Faux = l'effet ne compte QUE sur une cible
## qui ne porte aucune armure (voir FicheEntite.porte_une_armure) : sur une cible déjà armée il est ignoré —
## ni cumulé, ni mis en concurrence, il ne prend même pas la place d'un autre.
@export var stack_with_armor: bool = true

## Ce que cette LEVÉE (type DISPEL) sait prendre.
##
##   • VIDE (ou pas d'effet DISPEL du tout) ⇒ la levée est UNIVERSELLE : tout tombe, sauf ce que le catalogue
##     RÉSERVE (`Statut.reserve_aux_morts` — un mort ne se dissipe pas) ;
##   • SINON ⇒ seules les entrées dont une catégorie est dans cette liste. Les catégories d'une entrée sont
##     celles de son ÉTAT au catalogue (`Statut.categorie` — « maladie », « type_a »…) ET celle de son GENRE
##     quand il en a un : un effet CURSE est `GameConstants.CATEGORIE_CURSE`.
##
## Un sort qui ne lève QUE certaines choses les écrit : `[GameConstants.CATEGORIE_CURSE]` pour une levée de
## malédictions seule, `["boost", "curse"]` pour la levée des renforts ET des malédictions, ou un mot de son
## cru posé sur un état (`Statut.categorie = "maladie"`).
## Le menu vient du vocabulaire de levée : les catégories que le code connaît déjà (« boost », « curse »…)
## PUIS celles posées sur les états (`Statut.categorie`), réunies par `Statuts.get_categories_de_levee()` via
## `_validate_property` (voir `MenusDeLInspecteur`).
@export var categories_dispel: PackedStringArray = PackedStringArray()
## Comment cette levée décide (voir `GameConstants.MethodeDispel`) — le champ qui sépare les deux éditions, et
## qui laisse chaque dispel choisir la sienne.
##
## AUCUNE (le défaut) = AUCUN JET : ce que la levée sait prendre, juste au-dessus, elle le prend.
## Les deux autres méthodes lisent les marques du lancement : un état posé par un sort porte le NIVEAU de son
## lanceur et l'EMPLACEMENT qu'il a coûté (voir `FicheEntite.ajouter_etat`). Un état que le MONDE a posé — un
## piège, une dalle, un autel — n'a pas de lanceur : niveau 0 = « personne », emplacement -1 = « aucun ».
@export var methode_dispel: GameConstants.MethodeDispel = GameConstants.MethodeDispel.AUCUNE
## Cet effet se lève-t-il ?
##
## VRAI (le défaut) = un sort de levée peut l'enlever (`categories_dispel` décidant ce que la levée sait
## prendre). FAUX = il échappe à TOUTE levée, même une universelle — c'est une contrainte qui ne se soigne pas
## à la magie, et le seul moyen de s'en défaire est celui qui l'a posée (le repos, pour la fatigue).
##
## C'est le pendant de `Statut.dispellable`, et la règle regarde LES DEUX : si l'un des deux dit non, l'état
## posé reste. Un état du CATALOGUE se marque chez lui, un état fabriqué en CODE (les paliers de fatigue) se
## marque ici. À ne pas confondre avec `categories_dispel`, qui dit ce qu'une LEVÉE sait prendre.
@export var dispellable: bool = true

## Le TYPE DE LA PROTECTION ANTI-MAGIE — le premier des trois paramètres de l'effet `PROTECTION_MAGIQUE` (voir
## `GameConstants.ProtectionMagique` : protéger, renvoyer, absorber).
##
## AUCUNE (le défaut) = l'effet n'est pas une protection : il ne fait rien de plus qu'une immunité ordinaire.
@export var protection_magique: GameConstants.ProtectionMagique = GameConstants.ProtectionMagique.AUCUNE
## Le NIVEAU MAXIMUM DES SORTS QUE CETTE PROTECTION ARRÊTE. Au-delà, les sorts TRAVERSENT sans que la
## protection leur coûte quoi que ce soit.
##
## 0 = LES TOURS DE MAGIE SEULS, et c'est le défaut : une protection qui n'annonce aucun niveau ne protège que
## du plus petit. C'est la même convention que l'immunité aux sorts d'un niveau (`formule`, où 0 existe
## vraiment — voir `GameConstants.Effect.IMMUNITE_SORT_NIVEAU`).
@export var niveau_max_du_sort: int = 0

## La FAMILLE DE LEVÉE QUE CET EFFET NOMME POUR L'ÉTAT QU'IL POSE.
##
## Les catégories d'un état posé viennent de deux sources, et aucune ne suffit pour une protection ou une
## immunité : la `Statut.categorie` de son ÉTAT AU CATALOGUE — une protection posée directement par un EFFET
## n'a aucun état du catalogue (son `statut` est vide) — et le GENRE de l'effet
## (`GameConstants.get_categorie_du_genre`), qui ne sait pas dire « c'est de la protection magique ». L'effet
## écrit donc la sienne, et la levée la lit comme celle d'un état du catalogue (voir
## `FicheEntite._categories_de_l_etat`). VIDE (le défaut) ne change rien : l'état garde les catégories qu'il
## avait (celles de son état du catalogue et de son genre), et une levée UNIVERSELLE le prend.
##
## Même vocabulaire que `Statut.categorie` et `categories_dispel` : les mots réunis par
## `Statuts.get_categories_de_levee()` (dont « protection_phy » et « protection_mag »). Un mot absent du menu se
## range quand même : le champ propose, il ne verrouille pas.
## À ne pas confondre avec `categories_dispel` : celle-là dit ce qu'une LEVÉE (un effet de type DISPEL) sait
## prendre ; celle-ci à quelle famille appartient L'ÉTAT que cet effet pose.
@export var categorie_de_levee: String = ""

@export_group("Jet de sauvegarde (Style D&D)")
## Le jet de sauvegarde qui peut éviter cet effet (`AUCUNE` = aucun jet, l'effet s'applique) — voir `si_reussite`, juste en dessous.
@export var sauvegarde: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Ce que devient l'effet quand la sauvegarde RÉUSSIT : AUCUN = aucune règle (l'effet s'applique),
## ANNULE = rien du tout, DEMI_DEGATS = la moitié. Laisser AUCUN tant que l'effet n'a pas de
## raison de s'annuler.
@export var si_reussite: GameConstants.EffetSauvegarde = GameConstants.EffetSauvegarde.AUCUN
## Les TYPES DE CET EFFET. Ils servent DEUX FOIS, et c'est voulu :
##   • ce que cet effet EST — « psychique », « feu », « spell », « objet »… : un sort peut être étiqueté
##     psychique sans infliger un seul point de dégâts psychiques ;
##   • ce contre quoi un BONUS de sauvegarde s'applique, quand son effet vise `SAUVEGARDES_CONTRE_TYPES`
##     (voir ReglesD20.bonus_de_sauvegarde_contre).
##
## Le vocabulaire est celui du CATALOGUE DU PROJET : les identifiants d'états (« poison », « fear »), les mots
## des types de dégâts (« feu », « froid ») et les mots libres qu'on veut bien écrire. La comparaison ignore la
## casse et les espaces autour — « Feu » et « feu » sont le même type.
##
## En plus de ces mots, le moteur en déduit tout seul (voir ReglesCombat.types_de_l_effet) : le type de dégâts
## de l'effet, l'état qu'il inflige et sa famille, et « spell » quand la capacité d'où il vient est de catégorie
## « Sort ». La LISTE DE L'EFFET L'EMPORTE SUR CELLE DE SA CAPACITÉ : voir FicheCapacite.types.
##
## Le MENU se calcule depuis le catalogue : les mots du CODE (`GameConstants.TYPES_D_EFFET`) d'abord, puis les
## identifiants d'ÉTATS (`Statuts.get_vocabulaire_des_types_d_effet()`, seule source, via `_validate_property` —
## voir `MenusDeLInspecteur`). C'est une aide à la saisie, PAS UN VERROU : un mot absent du menu reste permis et
## se range tel quel — le cas d'un état renommé ou retiré du catalogue, dont une fiche garde la trace.
@export var types: Array[String] = []

## Ce que cet effet VISE, et non ce qu'il EST.
##
## Deux champs, deux questions, le même vocabulaire : `types` (juste au-dessus) dit CE QUE L'EFFET EST — ce qu'il
## lance, ce qu'il pose, ce qu'un bonus peut contrer — c'est ce que lit `ReglesCombat.types_de_l_effet`, qui y
## ajoute le type de dégâts, l'état posé, sa famille et « spell ». Ce champ-ci dit CONTRE QUOI il protège ou
## sévit, et il n'est lu que par un effet qui vise `EffectTarget.SAUVEGARDES_CONTRE_TYPES` : « +2 contre le
## feu » s'écrit donc ici, et nulle part ailleurs (`ReglesD20.bonus_de_sauvegarde_contre`).
##
## C'est la même question que pour une CLASSE, une RACE ou un OBJET, avec une nuance : leur bonus est un
## DICTIONNAIRE ({ type : montant }, parce qu'ils peuvent donner +2 sur l'un et -1 sur l'autre), tandis qu'un
## EFFET n'a qu'UN montant — sa `formule`, signe compris — donc une liste de types lui suffit.
@export var types_vises: Array[String] = []

## Les FAMILLES D'ARMES QUE CET EFFET CONCERNE.
##
## Elle sert les TROIS CIBLES DE LA MAÎTRISE DES ARMES (`EffectTarget.MAITRISE_CATEGORIE_ARME`,
## `ATTAQUE_CATEGORIE_ARME`, `DEGATS_CATEGORIE_ARME`), et à elles seules :
##   • sur la première, ces familles sont ENSEIGNÉES — c'est ainsi qu'un don donne « la maîtrise des armes
##     d'hast » à qui sa classe ne l'accordait pas (`FicheEntite.get_familles_d_armes_maitrisees`) ;
##   • sur les deux autres, le bonus de l'effet ne compte QUE si l'arme tenue est d'une de ces familles.
##
## Le vocabulaire est celui du catalogue : les mots de `GameConstants.CATEGORIES_D20`, les mêmes que
## `FicheItem.d20_categories`, `DefinitionClasse.armes_maitrisees` et `DefinitionRace.armes_maitrisees`. Le menu se
## calcule depuis cette constante (voir `_validate_property` en fin de fichier et `MenusDeLInspecteur`).
## UNE LISTE VIDE VAUT « TOUTES LES FAMILLES » (la convention de `SAUVEGARDES_CONTRE_TYPES`). La comparaison
## ignore la casse et les espaces, et se fait contre CHACUNE des familles de l'arme (`FicheItem.d20_categories`,
## qui peut en porter plusieurs) : il suffit qu'une seule soit nommée ici.
@export var categories: Array[String] = []
## La RÉSISTANCE AU COUP CRITIQUE, EN POUR CENT : avec 50 %, un critique a une chance sur deux de devenir un
## coup normal.
##
## Ce n'est pas une réduction : le critique ANNULÉ devient un coup NORMAL — les dégâts sont recalculés comme
## tels (sans le ×1,5), et la touche ne se distingue plus d'une touche ordinaire. C'est le même chiffre que
## `FicheItem.resistance_critique`, et les deux s'ADDITIONNENT (voir FicheEntite.get_resistance_au_critique).
##
## 0 = rien, et c'est le défaut : dans ce cas AUCUN dé n'est tiré, donc l'ordre des dés d'un combat ne bouge pas.
@export_range(0, 100) var resistance_critique: int = 0
## Ce que cette INVOCATION fait apparaître. Le champ n'est lu que par un effet de type `INVOCATION`.
##
## LA CLÉ EST UNE FORMULE, LA VALEUR EST UNE CRÉATURE : `{ "1d3": <kobold>, "1": <chef> }` veut dire « 1d3
## kobolds, ou un chef ». À la résolution, on tire UNE clé au hasard, on lit sa formule, et autant de créatures
## naissent (voir `IaSpecifiques.resoudre_une_invocation`) — chacune DUPLIQUÉE à la naissance, avec ses PV.
##
## Un dictionnaire VIDE ne fait rien et ne tire aucun dé : on peut régler une invocation dans une fiche avant de
## savoir ce qu'elle invoque.
@export var invocations: Dictionary = {}
## L'OBJET QUE CET EFFET DONNE OU PREND — lu par les deux types `Effect.OBJET` et `Effect.OBJET_RETIRE`, et par
## eux seuls.
##
## C'est une RÉFÉRENCE À LA FICHE DU CATALOGUE, JAMAIS L'OBJET QUI ENTRERA DANS UN SAC : donner, c'est
## `creer_copie()` (deux parties qui trouvent le même trésor doivent avoir deux objets), et prendre, c'est
## retirer du sac la copie — trouvée par IDENTITÉ, ou à défaut par IDENTIFIANT (un objet copié est un AUTRE
## objet en mémoire).
## Un effet OBJET dont ce champ est nul ne fait rien et le DIT.
@export var objet: FicheItem = null
## La CARACTÉRISTIQUE QUI CALCULE LE DD DE CET EFFET. `NONE` (le défaut) = « comme ma FICHE, puis comme ma
## CLASSE » : le spécifique l'emporte sur le général, et le cas normal est de ne rien écrire ici — voir
## FicheEntite.caracteristique_incantation (un monstre) et DefinitionClasse.caracteristique_incantation. La
## CAPACITÉ ne compte pas dans cette chaîne : son `stat_attaque` dit avec quoi elle ATTAQUE, pas ce qui calcule
## un DD.
##
## Ne la remplir que pour un effet qui n'obéit PAS à la classe de celui qui le lance : le souffle d'un dragon
## qui se calcule sur sa Constitution, le pouvoir d'un objet, qui n'a pas de classe.
## EN d100 ELLE DIT AUTRE CHOSE : la caractéristique par laquelle la CIBLE se défend (un poison se défend par
## la Constitution, un sommeil par la Sagesse — voir ReglesD100.jet_de_sauvegarde_d_effet). `NONE` y vaut alors
## « aucune caractéristique n'aide la cible », et non « celle de ma classe ».
@export var stat_dd: GameConstants.Abilities = GameConstants.Abilities.NONE
## La DIFFICULTÉ, quand elle est ÉCRITE quelque part plutôt que calculée : un compendium qui donne « DC 18 »,
## un piège posé à la main, un pouvoir dont la difficulté ne suit pas le lanceur.
##
## 0 (le défaut) = elle se calcule : « 10 + le niveau d'emplacement de la capacité + le modificateur de
## `stat_dd` du lanceur » (voir combat.gd, le seul endroit qui la calcule). Une valeur écrite ici est ABSOLUE :
## elle ne suit ni le niveau de la capacité, ni la caractéristique du lanceur.
@export var dd_fixe: int = 0
## La CROISSANCE DU DD PAR LE NIVEAU DU LANCEUR — UNE FORMULE (voir GameConstants.CROISSANCES_DE_DD) : VIDE
## par défaut — la difficulté d'un sort ne monte pas toute seule, c'est la règle de la 3e édition.
## « niveau / 2 » et « niveau » donnent la difficulté qui suit celui qui la lance, ce qui donne un DD qui
## vaille quelque chose à haut niveau à un pouvoir SANS caractéristique ; DD_BONUS_DE_MAITRISE est la règle
## de la 5e.
##
## Elle s'écrit en FORMULE, plus en énuméré : le champ reste OUVERT, donc une règle neuve s'écrit sans qu'on
## touche au moteur. Le menu propose celles que le catalogue connaît, et accepte les autres (voir
## `MenusDeLInspecteur`).
##
## Sans objet quand `dd_fixe` est écrit (une difficulté écrite ne se calcule pas), et sans objet en d100 : le
## classeur a son propre seuil.
@export var scaling_dd: String = ""
## Le JET QUI SE RÉPÈTE : la sauvegarde ci-dessus n'est pas jouée qu'une fois — la cible la rejoue au début
## de chacun de ses tours, jusqu'à ce qu'elle réussisse (« the target can repeat the saving throw at the end
## of each of its turns »).
##
## Elle concerne l'ÉTAT que la capacité inflige, et lui seul : c'est lui qui dure, alors que l'effet d'un coup
## n'a pas de tour suivant. La fiche qui reçoit l'état recopie donc, sur son ENTRÉE d'état, la sauvegarde, sa
## difficulté et cette intention (voir FicheEntite.appliquer_statut) — et c'est cet instantané que relit
## `tenter_sauvegardes_d_etats`.
##
## En d100, elle n'est pas lue : le couple de libération y est écrit en dur sur l'état du catalogue
## (`Statut.jet_stat`/`jet_seuil`).
@export var sauvegarde_par_tour: bool = false


## Le DD DE CET EFFET — la difficulté qu'une cible doit ATTEINDRE pour y échapper (voir
## GameConstants.DD_BASE) :
##
##     base (10) + le modificateur de la caractéristique du lanceur + les bonus de son DD
##     + la croissance de niveau
##
##  • la caractéristique est celle que l'EFFET déclare (`stat_dd`), et son modificateur se lit sur la valeur
##    TOTALE du lanceur (objets et renforts compris) ;
##  • les bonus passent par `lanceur.get_stat_totale("dd")` : un don « +1 au DD de vos sorts », l'anneau d'un
##    archimage, le malus d'ACTION de la fatigue ;
##  • la croissance suit le niveau du lanceur, selon `scaling_dd`.
##
## Exceptions : une difficulté ÉCRITE (`dd_fixe`) ne se calcule pas, et un jeu en d100 n'a pas cette formule
## (son seuil de sauvegarde vient du classeur, ou du défaut de ses règles). `_capacite` n'est plus lue — le
## paramètre reste pour ne pas changer la signature des appelants. La chaîne du DD est donc : `stat_dd`, puis
## la FICHE du lanceur, puis sa CLASSE. Le calcul entier vit dans `FicheEntite.get_dd_de_base`, dont celle-ci
## n'est que le cas « avec niveau d'emplacement » : le `niveau_slot` de la CAPACITÉ, qui compte même quand
## elle ne consomme pas d'emplacement du tout (un sort payé en mana garde son niveau).
func get_dd(lanceur: FicheEntite, niveau_slot: int = 0, _capacite: FicheCapacite = null) -> int:
	if dd_fixe > 0:
		return dd_fixe
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		return dd_par_defaut_sans_lanceur()
	var slot := maxi(0, niveau_slot)
	if lanceur == null:
		return dd_par_defaut_sans_lanceur() + slot
	# Le SPÉCIFIQUE L'EMPORTE SUR LE GÉNÉRAL, dans cet ordre : la caractéristique de l'EFFET, puis celle de
	# la FICHE du lanceur, puis celle de sa CLASSE — le cas normal, où rien n'est écrit et où un magicien
	# lance donc à l'Intelligence sans qu'aucun de ses sorts ait à le répéter.
	# LA CAPACITÉ N'Y FIGURE PLUS : son `stat_attaque` dit avec quoi elle TOUCHE.
	var caracteristique := stat_dd
	# La croissance suit la même règle : celle de l'effet, sinon celle de sa classe. Les deux sont des
	# FORMULES, et la VIDE laisse parler l'autre (voir GameConstants.CROISSANCES_DE_DD).
	var echelle := scaling_dd
	if echelle.strip_edges().is_empty():
		echelle = lanceur.get_scaling_dd()
	return lanceur.get_dd_de_base(caracteristique, echelle) + slot


## LA DIFFICULTÉ D'UN EFFET SANS LANCEUR — ni créature qui incante, ni capacité : un piège, un autel, une
## dalle. `DD_BASE` en d20, le seuil de sauvegarde par défaut du d100 sinon. C'est ce que `get_dd` rend déjà
## quand `dd_fixe` est 0 et que personne ne lance ; exposé à part pour qu'une source sans lanceur (un piège)
## l'annonce comme défaut sans recopier de nombre, et sans jamais confondre ce DD avec sa difficulté à être
## REPÉRÉ (voir `FichePiege.seuil_detection`).
static func dd_par_defaut_sans_lanceur() -> int:
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		return ReglesD100.SEUIL_SAUVEGARDE_DEFAUT
	return GameConstants.DD_BASE


## Le pourcentage des dégâts d'ARME d'un effet `WEAPON_DAMAGE` : 300 = ×3, 50 = la moitié, 100 = les dégâts
## tels quels. C'est le champ `formule` qui le porte.
##
## `formule` est lue ailleurs par un évaluateur de DÉS, qui accepte en silence ce qu'il ne comprend pas :
## « arme*3 » rend 3, « 0.5 » rend 0. D'où ce contrôle, qui REFUSE, et le pourcentage est un ENTIER, jamais
## une décimale. En cas d'écriture invalide on rend 100 % (le neutre) après avoir signalé l'erreur.
func pourcentage_de_degats_d_arme() -> int:
	var texte := formule.strip_edges()
	if texte.ends_with("%"):
		texte = texte.substr(0, texte.length() - 1).strip_edges()
	if not texte.is_valid_int():
		push_error("Effet WEAPON_DAMAGE : « %s » n'est pas un pourcentage entier. Écrire par exemple « 300 » pour 300 %% des dégâts d'arme." % formule)
		return 100
	var valeur := texte.to_int()
	return valeur if valeur > 0 else 100

@export_group("Durée & Persistance")
## Comment la durée se lit : INSTANT (rien ne tient), ROUNDS (voir `duree_tours`), HOURS, PERMANENT (jusqu'à ce qu'une délivrance l'enlève).
@export var duree_type: GameConstants.EffectDuration = GameConstants.EffectDuration.INSTANT
## Le nombre de TOURS (ou d'heures, selon `duree_type`) que l'effet tient — 0 = instantané.
@export var duree_tours: int = 0
## La DURÉE QUI GRANDIT AVEC LE LANCEUR.
##
## Un palier tous les `duree_scaling` NIVEAUX du lanceur, chacun ajoutant `duree_scaling_strength` tours (ou
## heures — c'est l'appelant qui sait dans quelle unité il compte) PAR-DESSUS la durée de départ : « un round
## par niveau » s'écrit `duree_scaling = 1` et rien d'autre. 0 = aucune.
##
## Le DÉCALAGE et le PLAFOND sont PARTAGÉS avec l'échelle de valeur (`level_scaling_offset`,
## `level_scaling_cap`), ce sont les mêmes mots pour la même chose. Elle ignore INSTANT et PERMANENT (voir
## `duree_effective`) : le premier ne dure rien, le second tient jusqu'à ce qu'on le dissipe — ni l'un ni
## l'autre n'a de tours à faire grandir.
@export var duree_scaling: int = 0
## Ce qu'un palier de `duree_scaling` ajoute à la durée, PAR-DESSUS celle de départ (voir le commentaire du groupe).
@export var duree_scaling_strength: int = 1
## Vrai = l'effet se rejoue à CHAQUE tour (dégâts sur la durée, régénération) ; faux = il tient sans se rejouer (renfort, affaiblissement).
@export var declencher_chaque_tour: bool = false
## L'UNIQUE EXCEPTION À LA DOCTRINE DES DURÉES : un effet marqué `temporaire` est LEVÉ À LA FIN DU COMBAT,
## quelle que soit la durée qu'il annonce par ailleurs. C'est le `RemoveTemporaryStatus` du classeur, et le
## pendant exact de `Statut.temporaire` pour ce qui vit dans le catalogue.
## `dispellable` garde le dernier mot : ce qui refuse une délivrance (un don, une passive) n'est pas non plus
## emporté par la fin d'une rencontre (voir FicheEntite.retirer_etats_temporaires).
@export var temporaire: bool = false

## Le SECOND EFFET D'UN POUVOIR (le « EffType » du classeur d100) : celui qui dépend de SON propre jet, et non
## de la touche. Une attaque empoisonneuse touche avec ses colonnes « Dam* » et n'empoisonne que si `DoEffect`
## réussit (voir ReglesD100.resoudre_effet_secondaire, et la colonne « EffAtt »/« EffDef »/« Eff TV »).
##
## Un effet ordinaire (le premier du pouvoir, ou un effet du d20) ne l'est pas : le champ reste faux, et
## l'effet s'applique dès que l'action porte.
@export var secondaire: bool = false

@export_group("Réglages de l'état posé")
## Ces champs ne comptent que quand CET effet POSE un état du catalogue (`statuts_infliges` non vide) : ils
## remplacent, pour CE lancement seulement, ce que l'état déclare dans son propre fichier. Un seul
## `ongoing.tres` (ou une seule maladie) suffit donc pour plusieurs durées, formules, éléments ou
## caractéristiques — la personnalisation vit dans l'EFFET qui pose l'état.
##
## La DURÉE de l'état se règle avec les champs du groupe « Durée & Persistance » ci-dessus :
##   • `duree_type = ROUNDS` + `duree_tours = N` (ou `HOURS` + N heures) remplace celle du catalogue ;
##   • `duree_type = PERMANENT` le rend sans échéance ;
##   • `INSTANT` (le défaut) laisse la durée de l'état.
## La sauvegarde qui libère ou qui résiste au tic se règle avec `sauvegarde`, `dd_fixe` et
## `sauvegarde_par_tour` (groupe « Jet de sauvegarde »).

## Remplace la FORMULE de l'effet de l'état posé (les dégâts ou soins par tour, la valeur qui ronge une
## caractéristique…). Vide = celle du catalogue. Exemple : « 2d6 » sur un effet qui pose `ongoing`.
@export var formule_de_l_etat: String = ""
## Vrai pour utiliser `type_degats_de_l_etat` à la place de l'élément du catalogue (un `ongoing` de froid
## plutôt que son contondant par défaut).
@export var remplacer_le_type_de_degats_de_l_etat: bool = false
## L'ÉLÉMENT des dégâts de l'état posé, lu seulement si `remplacer_le_type_de_degats_de_l_etat` est vrai.
@export var type_degats_de_l_etat: GameConstants.TypeDegats = GameConstants.TypeDegats.AUCUN
## Vrai pour utiliser `cible_de_l_etat` à la place de la cible de l'effet du catalogue : c'est ainsi qu'une
## maladie ronge la Constitution au lieu de la Force sans dupliquer sa ressource.
@export var remplacer_la_cible_de_l_etat: bool = false
## La CIBLE de l'effet de l'état posé (PV, caractéristique, défense…), lue seulement si
## `remplacer_la_cible_de_l_etat` est vrai.
@export var cible_de_l_etat: GameConstants.EffectTarget = GameConstants.EffectTarget.HP
## Remplace la PÉRIODE DU TIC de l'état posé, en heures de jeu (une maladie qui ronge toutes les 2 heures au
## lieu de 6). 0 = celle du catalogue. Ne s'applique qu'à un état dont la durée est comptée en HEURES.
@export var periode_de_l_etat_heures: float = 0.0


## La formule EFFECTIVE d'un effet, une fois comptées ses DEUX croissances. C'est elle — et non `formule` —
## que doivent lire les appelants qui savent dans quelles conditions l'effet part.
##
##  • `level_scaling` : un palier tous les `level_scaling` NIVEAUX du lanceur, chacun ajoutant
##    `scaling_strength` ; 0 = aucune. `level_scaling_offset` décale le PREMIER palier (les cantrips de 5e
##    montent aux niveaux 5, 11 et 17 : pas 6, décalage 5) et `level_scaling_cap` borne les paliers — voir
##    `_paliers_de_niveau`.
##  • `slot_scaling` : un palier tous les `slot_scaling` niveaux d'emplacement AU-DESSUS du minimum requis,
##    chacun ajoutant `slot_strength` (« increases by 1d6 for each slot level above 3rd » s'écrit
##    `slot_scaling = 1`, `slot_strength = "1d6"`) ; 0 = aucune.
##
## Le résultat est une somme que l'évaluateur de dés sait lire (« 8d6 + 2d6 », voir DiceUtils.get_value) : un
## effet sans formule et sans croissance rend « 0 ».
##
## Le NIVEAU D'EFFET répète (ou multiplie) l'effet de base par la valeur qu'on lui donne — un poison de niveau
## 3 fait trois fois son « 1d3 ». Il vient de CE QUI APPLIQUE l'effet (la capacité, l'objet, le piège),
## jamais d'un champ de l'état : deux poisons du MÊME état peuvent donc avoir deux doses. 0 ou 1 = la base
## UNE fois ; le niveau peut aussi s'écrire sur l'effet lui-même (`EffetCapacite.niveau_effet`, plus haut), et
## le spécifique l'emporte. `_termes` distingue : un NOMBRE se multiplie (« 2 » × 3 = « 6 »), une notation de
## DÉS se répète (« 1d6 » × 3 = « 1d6 + 1d6 + 1d6 ») — jamais un « 3d6 ».
## Le POURCENTAGE D'ARME EST EXCLU : un `WEAPON_DAMAGE` porte dans `formule` un pourcentage (« 300 » = trois
## fois les dégâts d'arme), lu par `pourcentage_de_degats_d_arme()` — le multiplier par un niveau donnerait
## 900 %. C'est le SEUL genre d'effet qui ne se multiplie pas.
func formule_effective(niveau_lanceur: int = 0, slots_en_plus: int = 0, niveau_effet: int = 0) -> String:
	var morceaux := PackedStringArray()
	var base := formule.strip_edges()
	if type == GameConstants.Effect.WEAPON_DAMAGE:
		if not base.is_empty():
			morceaux.append(base)
	else:
		morceaux.append_array(_termes(base, maxi(1, niveau_effet)))
	morceaux.append_array(_termes(scaling_strength, _paliers_de_niveau(niveau_lanceur)))
	morceaux.append_array(_termes(slot_strength, _paliers(slots_en_plus, slot_scaling)))
	if morceaux.is_empty():
		return "0"
	return " + ".join(morceaux)


## Les paliers d'une croissance à pas régulier : `quantite` divisée par `pas`, jamais négative.
## C'est TOUTE la règle des emplacements, et celle du niveau tant qu'il n'y a pas de décalage.
static func _paliers(quantite: int, pas: int) -> int:
	if pas <= 0 or quantite <= 0:
		return 0
	return int(float(quantite) / float(pas))


## Les paliers d'une croissance de NIVEAU, DÉCALAGE et PLAFOND compris. Trois formes :
##
##  • pas seul (`level_scaling = 1`) — « 1d6 par niveau » : 10 paliers au niveau 10 ; le pas compte les
##    niveaux ATTEINTS, le premier palier tombe au niveau 1 ;
##  • pas + décalage (`level_scaling = 6`, `level_scaling_offset = 5`) — « 1d6 de plus aux niveaux 5, 11 et
##    17 » : le décalage dit le niveau du PREMIER palier, et il ne se passe rien avant ;
##  • + plafond (`level_scaling_cap = 3`) — une capacité qui monte puis s'arrête.
func _paliers_de_niveau(niveau: int) -> int:
	if level_scaling <= 0 or niveau <= 0:
		return 0
	var nombre := 0
	if level_scaling_offset > 0:
		if niveau < level_scaling_offset:
			return 0
		nombre = 1 + _paliers(niveau - level_scaling_offset, level_scaling)
	else:
		nombre = _paliers(niveau, level_scaling)
	if level_scaling_cap > 0:
		nombre = mini(nombre, level_scaling_cap)
	return nombre


## Les termes à ajouter pour `nombre` paliers, chacun valant `force` : un NOMBRE se multiplie (« 2 » avec 3
## paliers donne « 6 »), une notation de dés se RÉPÈTE (« 1d6 + 1d6 + 1d6 »), car un « 3d6 » ne veut pas dire
## trois dés à additionner.
static func _termes(force: String, nombre: int) -> PackedStringArray:
	var morceaux := PackedStringArray()
	var unite := force.strip_edges()
	if nombre <= 0 or unite.is_empty():
		return morceaux
	if unite.is_valid_int():
		morceaux.append(str(nombre * unite.to_int()))
		return morceaux
	for i in nombre:
		morceaux.append(unite)
	return morceaux


## La DURÉE QUE CET EFFET DONNE, PALIERS DE NIVEAU COMPRIS.
##
## Rend :
##   • -1 — « JE NE DIS RIEN » : la durée est INSTANT (elle ne dure rien) ou PERMANENT (elle ne se compte pas
##     en tours), ou l'effet ne déclare aucun palier, ou le lanceur n'a pas de niveau. L'appelant garde alors
##     sa règle d'avant — l'état sa durée de `.tres`, ou celle que l'effet annonce.
##   • le nombre de TOURS (ou d'heures : c'est l'APPELANT qui sait dans quelle unité il compte — les deux
##     échelles de durée du projet n'ont pas d'unité en commun).
##
## `base` est la DURÉE DE DÉPART, et l'appelant est seul à la connaître : la durée déclarée par l'effet s'il en
## a une, sinon celle de l'état qu'il pose. On ajoute les paliers PAR-DESSUS, jamais à la place.
## Le DÉCALAGE et le PLAFOND sont partagés avec l'échelle de valeur (`level_scaling_offset`,
## `level_scaling_cap`) : le niveau du premier palier, et le nombre de paliers maximum.
func duree_effective(niveau_lanceur: int = 0, base: int = 0) -> int:
	if (
		duree_type == GameConstants.EffectDuration.INSTANT
		or duree_type == GameConstants.EffectDuration.PERMANENT
	):
		return -1
	if duree_scaling <= 0 or niveau_lanceur <= 0:
		return -1
	var depart := niveau_lanceur - maxi(0, level_scaling_offset)
	if depart <= 0:
		return maxi(0, base)
	var paliers := _paliers(depart, duree_scaling)
	if level_scaling_cap > 0:
		paliers = mini(paliers, level_scaling_cap)
	return maxi(0, base + paliers * duree_scaling_strength)


## Les ÉTATS QUE CET EFFET POSE — la seule porte, et le seul endroit qui lit `statuts_infliges`.
##
## Elle rend des identifiants NETTOYÉS et SANS DOUBLON, et écarte les vides : une case cochée par erreur, un
## espace autour, ne font pas poser deux fois le même état. Un effet qui n'annonce rien rend une liste vide —
## ce que les appelants lisent comme « je ne pose aucun état ».
##
## Elle existe pour qu'aucun appelant n'ait à connaître la forme du champ : `ApplicationEffets` la lit pour
## POSER les états (un par état, chacun avec ses chances, sa sauvegarde et sa source), et l'écran de combat pour
## montrer un SIGLE PAR ÉTAT RÉELLEMENT POSÉ.
func les_etats_infliges() -> PackedStringArray:
	var poses := PackedStringArray()
	for identifiant in statuts_infliges:
		var propre := identifiant.strip_edges()
		if not propre.is_empty() and not poses.has(propre):
			poses.append(propre)
	return poses


## ==============================================================================
## LA LEVÉE PAR LISTE — LA RÈGLE, ET UN SEUL ENDROIT OÙ ELLE VIT
## ==============================================================================

## Les ÉTATS DE `portes` QUE CET EFFET LÈVE, dans leur ordre : c'est LA règle de la levée par liste, et la seule
## copie qui existe. La fiche d'une capacité la lui délègue (voir `get_statuts_a_lever`) et l'application d'un
## effet `CURE_STATUT` s'en sert telle quelle.
##
## Elle ne rend QUE ce que la cible PORTE VRAIMENT : un état nommé mais absent ne se dit pas, et un état inconnu
## du catalogue ne lève rien.
##
## Les deux SENTINELLES élargissent sa portée, et viennent du vocabulaire du classeur :
##   • `"*"` (`FicheCapacite.TOUS_LES_STATUTS`) : tout — c'est la SolDew, qui relève un mort — SAUF ce qui exige
##     d'être nommé (voir `Statuts.exige_un_ciblage`) : une potion universelle ne répare pas un Drain de niveau ;
##   • `"all-status_alive"` : tout SAUF ce que le catalogue réserve aux morts (« Mort », « Cendres ») — la
##     délivrance complète d'un vivant.
## « Ne me lève jamais » passe avant tout (voir `Statuts.est_dissipable`) : un état à `dispellable = false` — les
## paliers de fatigue — échappe même à « * ».
func etats_a_lever(portes: PackedStringArray) -> PackedStringArray:
	return etats_leves_par(statuts_leves, portes)


## La MÊME règle, sur une liste d'états nommés qu'on lui donne : elle est `static` parce que la fiche d'une
## capacité, elle, réunit les listes de TOUS ses effets (et le groupe d100) avant de poser la question une fois.
## Deux façons d'écrire la levée d'une capacité en feraient deux vérités : c'est celle-ci, et rien d'autre.
static func etats_leves_par(statuts_leves: PackedStringArray, portes: PackedStringArray) -> PackedStringArray:
	var nommes := PackedStringArray()
	for identifiant in statuts_leves:
		var propre := identifiant.strip_edges()
		if not propre.is_empty() and not nommes.has(propre):
			nommes.append(propre)
	if nommes.is_empty():
		return PackedStringArray()
	var a_lever := PackedStringArray()
	if nommes.has(FicheCapacite.TOUS_LES_STATUTS):
		for statut in portes:
			if Statuts.est_dissipable(statut) and not Statuts.exige_un_ciblage(statut):
				a_lever.append(statut)
		return a_lever
	var des_vivants := nommes.has(FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS)
	for statut in portes:
		if not Statuts.est_dissipable(statut):
			continue
		if des_vivants:
			# « TOUT SAUF LES MORTS » N'EST PAS « TOUT » : la sentinelle ne prend pas ce qui exige d'être nommé
			# — ce serait exactement le dispel universel que ces états refusent (voir Statut).
			if not Statuts.est_reserve_aux_morts(statut) and not Statuts.exige_un_ciblage(statut):
				a_lever.append(statut)
		elif nommes.has(statut):
			a_lever.append(statut)
	return a_lever


## ==============================================================================
## LA CATÉGORIE DE CE QUI FRAPPE
## ==============================================================================

## La CATÉGORIE DE CE QUI FRAPPE PAR CET EFFET : la plus haute de la sienne (`rarete`, plus haut) et de celle de
## la CAPACITÉ qui l'a lancé — un sort légendaire qui produit un effet muet frappe donc en légendaire, sans qu'on
## ait à cocher la catégorie sur chacun de ses effets.
##
## L'OBJET n'entre PAS ici : une arme n'est pas une capacité, et c'est `FicheEntite.categorie_de_l_attaque` qui la
## lit — là où le coup d'arme se résout. Un effet qui vient d'un objet (une potion) porte donc sa catégorie
## LUI-MÊME, ou celle de la capacité qui l'a décrit.
## Elle ne sert qu'à PERCER une protection (voir GameConstants.rarete_perce), et « AUCUN » veut dire « rien ne se
## prononce ».
func categorie_de_la_source(capacite: FicheCapacite = null) -> GameConstants.Rarete:
	var categorie := rarete
	if capacite != null and int(capacite.rarete) > int(categorie):
		categorie = capacite.rarete
	return categorie


## `BOOST` et `CURSE` ne filtrent pas leur cible : leur `targettype` précis est une condition « contre ce type »,
## lue au moment du coup par `BonusConditionnels`. Tous les autres effets gardent le `targettype` comme filtre de
## destinataire.
func est_un_modificateur_contre_type() -> bool:
	return (
		(type == GameConstants.Effect.BOOST or type == GameConstants.Effect.CURSE)
		and targettype != GameConstants.TypeEntite.ALL
	)

## Cet effet filtre-t-il ses destinataires par `targettype` ? Faux pour `BOOST`/`CURSE`, dont le type précis se lit
## comme une condition contre le type (voir `est_un_modificateur_contre_type`).
func targettype_filtre_la_cible() -> bool:
	return type != GameConstants.Effect.BOOST and type != GameConstants.Effect.CURSE

## Ce `targettype` correspond-il à ce type d'entité ? `ALL` des deux côtés laisse passer ; sinon il faut le même
## type. C'est la règle unique d'appariement (`GameConstants.type_entite_correspond`), utilisée aussi bien pour
## filtrer une cible que pour éprouver la condition « contre ce type » d'un renfort ou d'une malédiction.
func correspond_au_type(type_entite: GameConstants.TypeEntite) -> bool:
	return GameConstants.type_entite_correspond(targettype, type_entite)

## Cet effet s'applique-t-il à ce type d'entité ? Un `BOOST`/`CURSE` à type précis ne filtre jamais ici — il
## s'applique à son porteur et ne compte que contre le type visé (voir `est_un_modificateur_contre_type`).
func s_applique_au_type(type_entite: GameConstants.TypeEntite) -> bool:
	if not targettype_filtre_la_cible():
		return true
	return correspond_au_type(type_entite)

## Le pendant sur une entité déjà montée : `s_applique_au_type` lit son `type_entite`.
func s_applique_a_l_entite(entite: FicheEntite) -> bool:
	return entite != null and s_applique_au_type(entite.type_entite)


## ==============================================================================
## LES MENUS DE CETTE FICHE, CALCULÉS DEPUIS LE CATALOGUE (voir `MenusDeLInspecteur`)
## ==============================================================================

## Godot appelle cette fonction avant de montrer une propriété, et l'on y réécrit son `hint_string` : c'est ainsi
## qu'un menu peut lire une DONNÉE — chose que l'annotation seule ne sait pas faire.
##
## Elle n'a d'effet que parce que cette fiche est `@tool` (première ligne du fichier) : sans cela, l'éditeur ne
## construit pas d'instance, la fonction n'est jamais appelée, et l'inspecteur ne lit que l'annotation.
## `_validate_property` sert AUSSI l'éditeur de données du jeu (F10), qui lit le même `get_property_list()`.
##
## Un catalogue MUET n'efface rien : `MenusDeLInspecteur.completer_le_menu` rend la main sans rien changer quand la
## liste est vide — un dossier absent ou une erreur au chargement laisse donc le champ tel quel.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"types":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		"types_vises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		"categories":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_D20)
		# La croissance du DD est une FORMULE, donc le menu propose les règles connues : le catalogue propose, le
		# champ reste OUVERT (voir MenusDeLInspecteur) — une règle qu'il ne connaît pas s'écrit quand même.
		"scaling_dd":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CROISSANCES_DE_DD)
		# Les états que cet effet pose parlent le vocabulaire des états écrits ; c'est `les_etats_infliges` qui
		# les rend, nettoyés.
		"statuts_infliges":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# La protection anti-magie parle son propre vocabulaire : les trois mots de
		# `GameConstants.ProtectionMagique`, dans l'ordre de l'énumération — protéger, renvoyer, absorber. La
		# première entrée est « aucune » : un effet qui n'est pas une protection reste ce qu'il était.
		"protection_magique":
			MenusDeLInspecteur.completer_le_menu(
					propriete, GameConstants.LES_PROTECTIONS_MAGIQUES, false)
		# Les états que cet effet LÈVE, par leur identifiant — les mêmes cases à cocher que `statuts_infliges`,
		# puisqu'il s'agit des mêmes états.
		"statuts_leves":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# Les immunités parlent le même vocabulaire que les états : les identifiants des états ÉCRITS, en cases à
		# cocher, comme `statuts_infliges` et `statuts_leves` — une faute de frappe ici ferait qu'un pouvoir ne
		# protège de rien, en silence.
		"statuts_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# L'immunité aux types d'attaque parle le vocabulaire de `types` : les MÊMES mots que ceux qu'elle compare
		# — les types du moteur (« psychique », « spell », « objet »…), puis les états écrits. C'est la liste que
		# `types_de_l_effet` rassemble, donc les deux menus ne peuvent pas diverger.
		"types_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		# Celui des levées n'est ni l'un ni l'autre : les catégories du code PUIS celles des états écrits.
		"categories_dispel":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_categories_de_levee())
		# La famille que l'effet nomme pour l'état qu'il pose parle le même vocabulaire : c'est le MENU de
		# `Statut.categorie`, mot pour mot — une protection écrit « protection_mag », une immunité physique
		# « protection_phy ». C'est un champ de TEXTE, donc le menu PROPOSE et le champ accepte encore le mot de
		# son cru (voir `MenusDeLInspecteur`, `ouverte = vrai`).
		"categorie_de_levee":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_categories_de_levee())
