@tool
class_name EffetCapacite
extends Resource

@export_group("Nature de l'effet")
## Ce que l'effet FAIT : des dégâts, un soin, un renfort, un affaiblissement, un drainage, un état posé, une délivrance…
@export var type: GameConstants.Effect = GameConstants.Effect.DAMAGE
## Ce que l'effet TOUCHE : les PV, une caractéristique, une défense, une sauvegarde… (`GameConstants.EffectTarget`).
@export var cible_stat: GameConstants.EffectTarget = GameConstants.EffectTarget.HP
## ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ QUE CET EFFET VISE (`GameConstants.TypeEntite`) : `ALL` par défaut — il ne filtre rien
## et garde le comportement d'avant. Le SENS d'un type précis dépend du TYPE D'EFFET (13 janv. 2027) :
##   • `DAMAGE`, `HEAL` (et tous les effets ordinaires) : la CIBLE est filtrée — l'effet ne s'applique qu'aux
##     créatures de ce type, et le journal dit pourquoi les autres sont écartées ;
##   • `BOOST`, `CURSE` : ce n'est PAS un filtre de cible, mais une CONDITION « contre ce type » — le bonus ou le
##     malus ne compte que dans les coups opposés à une créature de ce type (attaque, dégâts, CA, défenses,
##     sauvegardes), et il n'est donc jamais compté dans les totaux généraux. Un `BOOST` de `targettype = MORT_VIVANT`
##     posé sur un allié humanoïde reste donc valable, mais ne protège que contre les morts-vivants.
##
## ⚠️ C'EST AUSSI LA PORTE DES EFFETS SPÉCIFIQUES À UN TYPE : un sort de zone qui frappe tous ses voisins peut n'exécuter
## qu'un de ses effets sur les morts-vivants, sans que le reste du sort ignore les autres.
@export var targettype: GameConstants.TypeEntite = GameConstants.TypeEntite.ALL
## L'élément des dégâts — celui dont la cible peut être résistante ou faible, celui que cet effet INFLIGE, celui qu'une
## absorption, une réduction ou une riposte se choisissent.
## ⚠️⚠️ CE N'EST PLUS LUI QUE LISENT LES PROTECTIONS (7 janv. 2027) — ni l'immunité `IMMUNITE_TYPE_DEGATS`, ni une
## RÉSISTANCE, ni une ABSORPTION : c'est `types_degats_proteges`, plus bas, qui porte la LISTE des types dont on ne
## subit rien ou moins. L'auteur, sur ce partage : « Après le type_degats en enum simple lui reste utile pour les
## résistances ou simplement les types de dégâts infligés par l'effet. » — et c'est bien ce qu'il fait ici : il reste
## l'ÉLÉMENT des dégâts, là où la protection est devenue une LISTE de types.
@export var type_degats: GameConstants.TypeDegats = GameConstants.TypeDegats.MAGIQUE
## ⭐⭐⭐⭐⭐ LA CATÉGORIE DE CET EFFET (7 janv. 2027 — voir `GameConstants.Rarete`) : elle dit DEUX choses selon le
## RÔLE de l'effet, et c'est la même échelle qui les porte.
##
##   • QUAND IL FRAPPE — un effet de dégâts, une riposte, un état qui ronge chaque tour : c'est sa CATÉGORIE DE
##     SOURCE. Une source de catégorie supérieure à celle d'une résistance ou d'une immunité à son type de dégâts
##     l'IGNORE (voir `GameConstants.rarete_perce`, l'unique règle) : un sort divin traverse donc la résistance au
##     feu d'une potion commune.
##   • QUAND IL PROTÈGE — `IMMUNITE_TYPE_DEGATS`, `RESISTANCE`, `ABSORPTION` : c'est la CATÉGORIE DE LA PROTECTION.
##     Seule une source STRICTEMENT supérieure la traverse — une protection haute n'est pas invulnérable, elle est
##     seulement au-dessus de ce qui existe en dessous d'elle.
##
## ⚠️⚠️ LE DÉFAUT « AUCUN » VEUT DIRE « CETTE DONNÉE NE SE PRONONCE PAS », ET IL VAUT DES DEUX CÔTÉS : ni une
## source ni une protection qui se taisent ne percent quoi que ce soit (décision de l'auteur : « il faut une
## catégorie des DEUX côtés »). Tout ce que le projet porte aujourd'hui ne se prononce donc pas, et rien ne change
## tant que l'auteur ne remplit pas ce champ.
## ⚠️ CE QUI FRAPPE N'EST PAS SON PORTEUR : ce champ décrit CET effet-ci. La catégorie du SORT vit sur sa fiche
## (`FicheCapacite.rarete`) et celle de l'ARME sur la sienne (`FicheItem.rarete`).
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.AUCUN
## ⭐⭐⭐⭐⭐ LA MATIÈRE QUI PERCE CETTE PROTECTION (10 janv. 2027 — voir `GameConstants.Matiere`) : le SECOND axe, à
## côté de `rarete`, et jamais mélangé avec elle. C'est la lecture du « resistance to bludgeoning, piercing, and
## slashing from nonmagical weapons that aren't SILVERED » de 5e : cette protection-ci tombe devant une arme d'ARGENT
## (ou d'ADAMANTINE, pour le « that aren't adamantine » des golems).
##
## ⚠️⚠️ IL NE SE LIT QUE SUR UNE PROTECTION (`IMMUNITE_TYPE_DEGATS`, `RESISTANCE`, `ABSORPTION`), comme `rarete`, et
## « AUCUNE » — le défaut — veut dire « aucune matière ne la perce ».
## ⭐⭐⭐ QUAND LA PROTECTION NOMME LES DEUX AXES (une `rarete` ET une matière), IL FAUT LES DEUX POUR LA PERCER —
## décision de l'auteur : « on applique un ET, il faut les 2 propriétés pour percer ». La règle est écrite une seule
## fois, dans `GameConstants.protection_percee`.
## ⚠️ La matière de CE QUI FRAPPE ne vit pas ici : elle est sur l'arme (`FicheItem.matiere`) ou sur le trait d'une
## créature (`FicheCapacite.matiere`).
@export var matiere_qui_perce: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## La valeur de l'effet, en dés ou en nombre (« 2d6+4 », « -2 » pour un malus de statistique).
@export var formule: String = "1d6" # Ex: "2d6+4" ou "-2" pour un malus de stat
## ⭐⭐⭐ CE QUE LISENT LES IMMUNITÉS (demande de l'auteur, 21 déc. 2026) — « immunité_type_dégâts (prends en
## compte type_degats juste en dessous), immunite_statuts (prends en compte type_statuts à ajouter en dessous),
## immunité_capacité (prends en compte une ficheCapacité à ajouter en dessous type_capacite), immunité_sort_niveau
## (prends en compte le champ existant formule pour la valeur) ». Un seul champ par immunité, et c'est celui de
## l'immunité qui parle :
##
##   • IMMUNITE_TYPE_DEGATS  -> `types_degats_proteges`, plus bas : les types de dégâts dont on ne subit rien (LISTE,
##     la même que lisent une RÉSISTANCE et une ABSORPTION — voir ce champ) ;
##   • IMMUNITE_STATUTS      -> `statuts_immunises`, plus bas : les identifiants du catalogue Statuts (« poison »…) ;
##   • IMMUNITE_CAPACITE     -> `types_capacites`, plus bas : les capacités contre lesquelles on est protégé ;
##   • IMMUNITE_SORT_NIVEAU  -> `formule` : le NIVEAU d'emplacement, un nombre (0 = un tour de magie) ;
##   • IMMUNITE_TYPES        -> `types_immunises`, plus bas : les TYPES D'ATTAQUE dont on ne subit RIEN (les mots de
##     `types` : « psychique », « spell », « objet »…) — la seule qui refuse l'effet ENTIER.
##
## ⭐⭐⭐⭐⭐ LES TROIS CHAMPS SINGULIERS DES IMMUNITÉS ONT ÉTÉ RETIRÉS (7 janv. 2027) : `type_statuts` (une chaîne),
## `type_capacite` (une référence de `FicheCapacite`) et le `type_degats` DE L'IMMUNITÉ avaient chacun leur LISTE en
## face, et c'est la LISTE qui reste. L'auteur, sur les trois : « si les deux servent le même but et que typeStatut ne
## sert nulle part on n'en a plus besoin », « si tu peux passer typeCapacite en array plutot qu'en simple valeur comme
## le reste des immunites » et « pour ce qui est des immunités à un type de dégâts ou d'attaque on pourrait passer par
## un array aussi comme les statuts/capacités ? Après le type_degats en enum simple lui reste utile pour les résistances
## ou simplement les types de dégâts infligés par l'effet ». ⚠️ Le champ `type_degats`, LUI, RESTE — pour autre chose :
## l'élément des dégâts qu'un effet INFLIGE, celui d'une absorption, d'une résistance ou d'une riposte.
## ⚠️ C'est le TYPE de l'effet qui dit QUELLE liste est lue : il n'y a donc plus deux façons d'écrire la même protection,
## et une donnée d'hier s'est convertie mot pour mot (voir `statuts_immunises`).
##
## ⭐⭐⭐⭐⭐ ET L'INSPECTEUR EN FAIT UN MENU DES ÉTATS ÉCRITS (25 déc. 2026) : la fiche demande le catalogue dans son
## `_validate_property` (voir `MenusDeLInspecteur`), donc « poison », « sleep », « fear »… se CHOISISSENT au lieu de
## s'écrire — c'est ce qu'un identifiant d'état demande, et c'est ce que fait `statuts_immunises` plus bas. ⚠️ C'est le
## vocabulaire des ÉTATS SEULS (`Statuts.get_ids_des_fichiers`), et non celui des `types` : ici on ne nomme pas un type
## de dégâts.

## ⭐⭐⭐ LES CHANCES QUE CET EFFET SE DÉCLENCHE, EN POUR CENT — et c'est ce qui permet à UN coup de
## porter PLUSIEURS effets, chacun avec les siennes.
##
## Demande de l'auteur (18 déc. 2026) : « on ne peut pas gérer les on hit avec plusieurs effets… on
## pourrait avoir 3 effets sur le même coup + des dégâts, les dégâts à 100 % (défaut) et chacun des
## trois effets réglé à des chances (paralysie 30 %, mort 5 %, level drain 15 %) ». Le classeur de
## Wizardry écrit exactement cela — « On hit, chance for:level drain(1), drain luck, sleep, poison,
## paralyze, instant death » — et le moteur ne savait en poser qu'UN.
##
## ⚠️⚠️ 100 (LE DÉFAUT) NE CHANGE RIEN ET NE TIRE AUCUN DÉ : le dé n'est roulé que si la valeur est
## strictement entre 0 et 100, et un effet raté n'entraîne NI sa sauvegarde NI son état. C'est l'ordre
## des dés de tout le jeu qui est en jeu (voir Tests/test_ordre_des_des.gd) : tant qu'aucune donnée
## n'annonce de chance, les combats se déroulent exactement comme avant.
##
## ⚠️ 0 ou moins = jamais (aucun dé non plus — il n'y a rien à tenter), 100 ou plus = toujours.
## ⚠️ Lu à UN SEUL endroit (voir ApplicationEffets._appliquer_un_effet), donc il vaut pour un SORT, un
## pouvoir du classeur, un PIÈGE, un événement de voyage et un coup d'arme tout ensemble.
@export var chance: int = 100

## ⭐⭐⭐ L'ÉTAT DU CATALOGUE QUE CET EFFET POSE (identifiant de `Statuts`), vide pour un effet qui ne
## fait qu'une valeur. C'est la brique qui donne à un état SA PROPRE CHANCE, sa propre sauvegarde et sa
## propre vie (durée, formule, élément) : plusieurs effets d'un même coup peuvent donc en poser
## plusieurs, alors que l'ancien champ unique d'une capacité (`FicheCapacite.statut_inflige`) n'en
## portait qu'un — c'est d'ailleurs pour cela que l'import de Wizardry devait choisir le plus grave.
##
## ⚠️⚠️ LE MÊME ÉTAT ÉCRIT AUX DEUX ENDROITS N'EST POSÉ QU'UNE FOIS : dès qu'un effet du coup le porte,
## l'ancien champ se tait (voir la garde dans ActionsDeCombat et dans ApplicationEffets). C'est la
## convention du projet pour une forme ancienne — elle reste LUE, mais la liste gagne.
##
## ⭐ La façon la plus simple d'écrire un effet qui ne fait QUE cela est son `type = Effect.STATUT` :
## aucune valeur n'est alors calculée (donc aucun dé tiré pour rien), et l'état suit son CATALOGUE —
## sa durée, sa force et ses dégâts par tour. Pour dire « Brûlure 2d4 », il faut en plus la formule et
## `declencher_chaque_tour` : c'est _effet_par_tour qui lit l'un et l'autre (voir FicheEntite).
##
## ⭐⭐⭐⭐⭐ ET LE MENU DES ÉTATS ÉCRITS EST LÀ POUR ÇA (25 déc. 2026) : cet identifiant est le SEUL endroit qui dise
## QUEL état l'effet pose — une faute de frappe ne casse rien, elle fait qu'aucun état n'est posé, en silence. Le champ
## le demande donc à `Statuts.get_ids_des_fichiers()` dans son `_validate_property` (voir `MenusDeLInspecteur`).
## ⭐⭐⭐⭐⭐ C'ÉTAIT UN COUPLE `statut_inflige` / `statuts_infliges`, ET IL N'EN RESTE QU'UN (5 janv. 2027) : le
## singulier a été RETIRÉ après les deux passes qui ont vidé les 166 effets du catalogue — plus une seule donnée du
## projet ne s'en servait. ⚠️ La convention « la liste gagne, le singulier reste lu » n'avait été écrite que pour ne
## pas PERDRE les valeurs déjà écrites quand le champ a changé de forme ; il n'y en a plus, et un lecteur de plus est
## un endroit de plus où deux règles peuvent diverger.
##
## ⭐⭐⭐⭐⭐ LA PORTE UNIQUE EST `les_etats_infliges`, juste plus bas : aucun appelant n'a à savoir comment la liste
## est écrite — ni même COMBIEN d'états un effet en porte, ce dont l'écran de combat se sert pour montrer un sigle
## PAR ÉTAT POSÉ.
@export var statuts_infliges: PackedStringArray = PackedStringArray()
## ⭐⭐⭐⭐⭐ L'ÉTAT QUE CET EFFET **LÈVE** — l'opposé du champ du dessus, et le pendant exact de ce que la fiche d100
## porte depuis toujours (`FicheCapacite.statut_leve` / `statuts_soignes`). Les mots de l'auteur, 26 déc. 2026 :
## « dans les capaciteD100, on a statut inflige et statut leve son opposé ; dans les effets du d20 on a statut inflige
## mais on n'a pas son opposé ».
##
## ⚠️ SANS LUI, UNE LEVÉE DU d20 NE SAIT PRENDRE QUE PAR CATÉGORIE (`categories_dispel`) : un « Anti-poison » qui doit
## lever EXACTEMENT le poison n'avait aucun moyen de le nommer. Une levée qui NOMME un état est la visée la plus précise
## qui soit, et c'est elle qui l'emporte sur tout le reste :
##   • elle prend cet état-LÀ, quelles que soient ses CATÉGORIES — même une levée par ailleurs restrictive ;
##   • elle satisfait `Statut.dispellable_seulement_si_nomme` (l'état demandait qu'on le nomme : il est nommé) ;
##   • ⚠️ elle NE FORCE PAS ce qui refuse par nature : un effet ou un état à `dispellable = false` (les paliers de
##     fatigue) et un état `reserve_aux_morts` échappent encore. « Nomme-moi » et « ne me lève jamais » ne sont pas
##     la même phrase (voir FicheEntite._etat_echappe_a_la_levee).
##
## ⚠️ C'est une LISTE, comme `statuts_infliges` : un remède peut en soigner plusieurs. VIDE (le défaut) ne
## change rien du tout — les 83 effets DISPEL du catalogue ne portent pas ce champ et gardent leur sémantique d'hier,
## celle des catégories.
##
## ⭐⭐⭐⭐⭐ ET LE MENU VIENT DU CATALOGUE, comme `statut_inflige` : les identifiants des états ÉCRITS
## (`Statuts.get_ids_des_fichiers`, des cases à cocher). Une faute de frappe, ici, ferait qu'aucun état ne serait levé.
@export var statuts_leves: PackedStringArray = PackedStringArray()
## ⭐⭐⭐⭐⭐ LES ÉTATS DU CATALOGUE AUXQUELS CET EFFET REND INSENSIBLE (5 janv. 2027 — l'auteur, sur les
## immunités d'une capacité : « sur la deuxième remarque d'ailleurs ça aussi on le migrera en champ ça semble
## logique »). C'est la liste que la FICHE d'une capacité portait (`FicheCapacite.statuts_immunises`), et son
## exact pendant — la même que `statuts_infliges`, dans l'autre sens.
##
## ⚠️⚠️ C'EST DÉSORMAIS LA SEULE FORME (7 janv. 2027, voir le groupe du haut) : `type_statuts`, le champ singulier
## qui nommait l'état d'un effet `IMMUNITE_STATUTS`, a été RETIRÉ — cette liste-ci le remplace mot pour mot, et elle
## porte ce qu'un effet de N'IMPORTE QUEL type protège, sans exiger qu'il soit une immunité (les « Immunités » d'une
## créature, un pouvoir qui protège celui qu'il touche).
## ⚠️ UNE IMMUNITÉ N'EST PAS UNE LEVÉE : ici on empêche d'ATTRAPER l'état (voir FicheEntite.est_immunise_contre,
## l'unique juge, que `appliquer_statut` consulte) ; `statuts_leves`, juste au-dessus, le RETIRE.
@export var statuts_immunises: PackedStringArray = PackedStringArray()
## ⭐⭐⭐⭐⭐ LES TYPES D'ATTAQUE AUXQUELS CET EFFET REND INSENSIBLE — la réponse de l'auteur (7 janv. 2027) à la
## seconde moitié de sa propre phrase : « pour ce qui est des immunités à un type de dégâts ou d'attaque on pourrait
## passer par un array aussi comme les statuts/capacités ? ». Les DÉGÂTS ont eu `types_degats_proteges` ; ceci est
## l'AUTRE moitié — être insensible non pas à un ÉLÉMENT, mais à la NATURE de ce qui arrive. L'auteur l'a validée
## telle quelle : « je ne pensais pas aux types d'attaque mais c'est une bonne idée tu peux l'ajouter ».
##
## ⭐ LE VOCABULAIRE EST CELUI DE `types` (`Statuts.get_vocabulaire_des_types_d_effet`) : les mots du MOTEUR (« feu »,
## « tranchant », « psychique », « spell », « objet »…) ET les identifiants d'ÉTATS du catalogue. On écrit donc
## « insensible aux sorts » (`spell`), « insensible aux effets psychiques » (`psychique`), « insensible aux objets »
## (`objet`) — et le MENU les propose en cases à cocher, exactement comme le champ `types`.
##
## ⭐⭐⭐ CE QU'ELLE COMPARE, ET CE QUI LA SÉPARE DES AUTRES IMMUNITÉS : les mots d'un effet ARRIVANT, tels que
## `ReglesCombat.types_de_l_effet` les rassemble — ses `types` écrits, son ÉLÉMENT, les ÉTATS qu'il pose, et la
## CATÉGORIE de la capacité qui le porte (« spell » pour un sort, « objet » pour un pouvoir d'objet).
##   • `IMMUNITE_STATUTS` arrête un ÉTAT : le reste de l'effet passe (une épée qui empoisonne blesse quand même) ;
##   • `IMMUNITE_TYPE_DEGATS` arrête les DÉGÂTS d'un élément, et rien d'autre ;
##   • CELLE-CI arrête L'EFFET ENTIER, quelle que soit sa nature — c'est la plus large des trois, et c'est ce que
##     veut dire « insensible à ce type d'attaque ».
##
## ⚠️ ELLE SE DEMANDE EFFET PAR EFFET, pas par capacité (voir `ApplicationEffets`) : un sort qui frappe l'esprit ET
## brûle le corps est refusé sur son effet psychique et passe sur l'autre. C'est la différence avec
## `IMMUNITE_CAPACITE`, qui écarte la capacité ENTIÈRE avant même ses effets.
## ⚠️ VIDE (le défaut) NE PROTÈGE DE RIEN : une immunité sans mot nommé est une donnée qu'on n'a pas fini d'écrire.
@export var types_immunises: PackedStringArray = PackedStringArray()
## ⭐⭐⭐⭐⭐ LES CAPACITÉS CONTRE LESQUELLES CET EFFET PROTÈGE — le pendant du champ du dessus pour le type
## `IMMUNITE_CAPACITE`, et la réponse de l'auteur du 7 janvier 2027 : « si tu peux passer typeCapacite en array plutot
## qu'en simple valeur comme le reste des immunites ». ⚠️ ELLE REMPLACE le champ singulier `type_capacite`, qui ne
## pouvait nommer qu'UNE capacité pour toute une protection.
##
## ⚠️⚠️ CE SONT DES RÉFÉRENCES DE RESSOURCES, et c'est ce qui compte : comparer deux capacités se fait par IDENTITÉ, et
## à défaut par IDENTIFIANT (`FicheCapacite.id`), parce qu'un pouvoir ou un objet COPIÉ est un AUTRE objet en mémoire —
## sans quoi une immunité posée sur une copie ne protégerait de rien (voir `FicheEntite._est_la_meme_capacite`).
##
## ⭐ ELLE EST LUE À DEUX ENDROITS, ET EUX SEULS : `FicheEntite.ecarte_la_capacite` — la question GRATUITE, posée par
## l'IA à chaque cible avant de gaspiller un tour (il suffit qu'UNE des capacités nommées soit celle qui arrive) —, et
## `ApplicationEffets`, qui s'en sert pour ne rien appliquer du tout et le dire au journal.
## ⚠️ VIDE (le défaut) NE PROTÈGE DE RIEN et ne change aucun combat : une immunité sans capacité nommée est une donnée
## qu'on n'a pas fini d'écrire, pas une invincibilité.
@export var types_capacites: Array[FicheCapacite] = []
## ⭐⭐⭐⭐⭐ LES TYPES DE DÉGÂTS CONTRE LESQUELS CET EFFET PROTÈGE SON PORTEUR — la réponse de l'auteur du
## 7 janvier 2027, en deux temps : « pour ce qui est des immunités à un type de dégâts ou d'attaque on pourrait
## passer par un array aussi comme les statuts/capacités ? », puis, devant l'idée d'étendre le même geste aux
## résistances : « ok ça paraît bien aussi ».
##
## ⚠️⚠️ C'EST LE TYPE DE L'EFFET — et sa `cible_stat` — QUI DIT CE QUE LA LISTE VAUT, exactement comme pour les
## autres listes d'immunité : une seule forme à remplir, trois protections à lire.
##   • `IMMUNITE_TYPE_DEGATS`            → ABSOLU : rien ne passe, ni réduction, ni résistance, ni absorption ;
##   • BOOST/CURSE `RESISTANCE`          → des POUR CENTS (« Potion of Fire Resistance » : +50) ;
##   • BOOST/CURSE `ABSORPTION`          → des pour cents AU-DELÀ de 100 (+50 = +150, la moitié des dégâts rendue
##     en PV).
## ⚠️ `type_degats` N'EST PLUS LU PAR CES TROIS-LÀ : il garde son emploi propre — l'élément des dégâts qu'un effet
## INFLIGE, celui d'une RIPOSTE, et le mot que `ReglesCombat.types_de_l_effet` ajoute à ses types. Les données qui
## nommaient leur protection dans `type_degats` se sont converties mot pour mot (voir `flameskin`, les dix potions de
## résistance et `protection_from_poison`).
##
## ⭐ ELLE COUVRE LES DEUX FAMILLES DE `GameConstants.TypeDegats` : les ÉLÉMENTS (feu, froid, poison, sacré…) et les
## TYPES D'ATTAQUE des armes (tranchant, perforant, contondant). Une créature insensible au tranchant s'écrit donc ici,
## exactement comme une créature insensible au feu — et un même effet peut protéger des deux à la fois.
##
## ⭐ LE MENU VIENT DE L'ÉNUMÉRÉ LUI-MÊME : l'annotation suffit, l'inspecteur reçoit les noms français des 28 types
## (comme `classes` sur une fiche de capacité), et l'éditeur de données du jeu en fait des cases à cocher.
## ⚠️ VIDE (le défaut) NE PROTÈGE DE RIEN : une protection sans type nommé est une donnée qu'on n'a pas fini d'écrire,
## pas une invincibilité. ⚠️ Le défaut d'une ABSORPTION change donc de sens : elle valait « magie » tant que le champ
## était un type unique resté à sa valeur par défaut — mesuré avant de changer, aucune donnée du projet ne s'y fiait.
##
## ⚠️ ELLE NE VAUT PAS POUR `DR` (`EffectTarget.DR`) : DR est une RÉDUCTION PLATE, et elle couvre déjà les TROIS types
## physiques sans regarder son `type_degats` (voir `get_reduction_totale`) — un type écrit sur un effet de DR y est
## donc inerte, et l'y convertir n'aurait rien changé. `ER` et `ALL_RESISTANCES` sont des CATÉGORIES, pour la même
## raison.
## ⭐⭐⭐⭐⭐ ET SA CATÉGORIE DÉCIDE DE QUI LA PERCE (7 janv. 2027) : le champ `rarete`, tout en haut de cette fiche,
## dit à quel niveau se situe CETTE protection, et une source STRICTEMENT au-dessus d'elle la traverse — les trois
## formes s'ouvrent alors ensemble, l'immunité comprise, elle qui est absolue à catégorie égale. Voir
## `GameConstants.rarete_perce`, l'unique règle, et `FicheEntite.get_resistance_totale`.
## ⚠️⚠️ « AUCUN » — le défaut de tout ce qui existe — ne se perce jamais, et une source qui ne se prononce pas ne perce
## rien : il faut une catégorie DES DEUX CÔTÉS (décision de l'auteur, même jour).
@export var types_degats_proteges: Array[GameConstants.TypeDegats] = []
## ⭐ LA CARACTÉRISTIQUE QUI S'AJOUTE À LA VALEUR — c'est ce qui écrit « 1d6 + Force » : l'effet porte
## ses dés, cette caractéristique porte le reste (son MODIFICATEUR, pas sa valeur entière).
##
## Le total suit donc les renforts, la fatigue et l'équipement du LANCEUR, au lieu d'être figé dans
## la formule — c'est ce qui distingue un sort de niveau 1 d'un sort de niveau 20 qui le surclasse.
## ⚠️ Lu par FicheEntite.valeur_d_un_effet, le point de passage de la valeur d'un effet lancé.
##
## ⚠️ NONE (le défaut) ne change rien : la valeur est celle de `formule`, comme avant. Et quand le
## nombre est DÉJÀ dans les dés — les compendiums de 5e écrivent « 2d6 + 5 » — il faut laisser NONE,
## sinon la caractéristique serait comptée deux fois (c'est ce que fait l'import des monstres).
@export var stat_effet: GameConstants.Abilities = GameConstants.Abilities.NONE # Stat qui ajoute à l'effet
## ⭐⭐ « ET SI CE N'EST PAS UNE CARACTÉRISTIQUE À MOI, MAIS CELLE DE MA CLASSE ? » — le bool qui
## ajoute le modificateur de la caractéristique d'INCANTATION du lanceur sans avoir à la nommer.
##
## Demande de l'auteur : « il faut un bool pour spécifier si on ajoute le modificateur de la
## statistique d'incantation aux effets — on peut spécifier une stat, mais on ne précise pas si on
## l'ajoute aux dégâts, et souvent on n'en précise aucune : on utilise celle de la définition de
## classe. Il y a des sorts où on ajoute, d'autres non. »
##
## Les deux champs se partagent donc le travail :
##   • `stat_effet` NOMME la caractéristique (« 1d6 + Force », le cas particulier) ;
##   • celui-ci dit « celle de ma CLASSE » — un magicien ajoute son Intelligence à ses sorts sans
##     qu'aucun d'eux ait à la répéter. C'est la MÊME cascade que le DD (voir get_dd) : le spécifique
##     l'emporte sur le général, donc un effet qui nomme la sienne garde la sienne.
##
## ⚠️ Faux (le défaut) ne change RIEN : la valeur est celle de `formule` et de `stat_effet`, comme
## avant. Un sort dont le nombre est DÉJÀ dans les dés (« 2d6 + 5 ») doit le laisser faux, sinon la
## caractéristique serait comptée deux fois.
##
## ⚠️ Lu par FicheEntite.valeur_d_un_effet, le point de passage de la valeur d'un effet lancé.
@export var ajoute_l_incantation: bool = false
## ⭐ LA VALEUR VIENT D'UNE CARACTÉRISTIQUE, et non de `formule` : c'est par là que passent les
## EXCEPTIONS DE CLASSE du d20, qui ajoutent le modificateur d'une caractéristique à un total — le
## moine ajoute sa Sagesse à sa CA, le paladin son Charisme (le « chance » de la fiche) à TOUTES ses
## sauvegardes.
##
## NONE (le défaut) = rien de tout cela : la valeur est celle de `formule`, comme avant.
##
## ⚠️ « EN SUPPLÉMENT », jamais « à la place » : sur un don PASSIF, cet effet s'AJOUTE à ce que la
## valeur contient déjà — la Dextérité d'une CA ne disparaît pas parce qu'un moine y ajoute sa
## Sagesse. Et comme la valeur se relit à chaque total, elle suit les renforts et les objets.
##
## ⚠️ `formule` est alors IGNORÉE : laisser « 0 ».
@export var stat_source: GameConstants.Abilities = GameConstants.Abilities.NONE
## Tous les combien de NIVEAUX la valeur grandit (0 = aucune croissance de niveau).
@export var level_scaling: int = 0 # 0 = No scaling, >0 = adds scaling_strength every level_scaling levels
## Ce qu'un palier de `level_scaling` ajoute à la valeur (une formule de dés).
@export var scaling_strength: String = "1d6"
## Le niveau du PREMIER palier, quand la croissance ne commence pas au niveau 1 (0 = aucun décalage).
@export var level_scaling_offset: int = 0 # Niveau du PREMIER palier ; 0 = aucun décalage
## Le nombre MAXIMUM de paliers de niveau comptés (0 = aucun plafond).
@export var level_scaling_cap: int = 0 # Nombre MAXIMUM de paliers de niveau ; 0 = aucun plafond
## Tous les combien de NIVEAUX D'EMPLACEMENT au-dessus du minimum la valeur grandit (0 = aucune croissance).
@export var slot_scaling: int = 0 # 0 = aucun ; >0 = ajoute slot_strength tous les slot_scaling niveaux de slot AU-DESSUS du minimum
## Ce qu'un palier de `slot_scaling` ajoute à la valeur (une formule de dés).
@export var slot_strength: String = "1d6"
## ⭐⭐⭐ LE NIVEAU DE CET EFFET — ET LE SPÉCIFIQUE L'EMPORTE SUR LE GÉNÉRAL (demande de l'auteur, 16 déc.
## 2026 : « il faut l'ajouter par effet, c'est important […] s'il y a un niveau sur l'effet on ignore la
## valeur dans capacité pour cet effet là »). Il commande DEUX choses, pour cet effet SEUL :
##   • la multiplication de SA formule (voir `formule_effective`) ;
##   • le NIVEAU de l'état qu'il pose lui-même (voir `statut_inflige`).
## ⚠️ À 0 (le défaut), l'effet SUIT SON PORTEUR : le `niveau_effet` de la capacité, de l'objet, du piège,
## du placeable ou de l'événement qui l'applique. Et si personne n'annonce rien, il part à la BASE —
## « le niveau 1 » — puisque 0 et 1 valent la base une fois.
@export var niveau_effet: int = 0

## ⭐⭐ LA CUMULABILITÉ DE CET EFFET (voir GameConstants.Cumul) : quand deux sources touchent la MÊME
## valeur de la fiche, s'ajoutent-elles, ou une seule compte-t-elle ?
##
## `SELON_LA_SOURCE` (le défaut) ne change RIEN à la nature de l'effet : un DON s'ajoute (il est
## permanent), un ÉTAT concourt pour la place unique (il est temporaire — deux bénédictions ne se
## sont jamais additionnées).
##
## Les deux autres valeurs servent aux « cas particuliers » de l'auteur : une bénédiction qui
## s'AJOUTE à l'objet qu'on porte (`CUMULABLE`), ou un effet qui ne s'ajoute à rien
## (`NON_CUMULABLE`).
##
## ⚠️ Elle ne dit rien de l'EFFICACITÉ : un effet non cumulable n'est pas plus faible, il prend
## seulement la place d'un autre. Voir FicheEntite.get_stat_totale.
@export var cumul: GameConstants.Cumul = GameConstants.Cumul.SELON_LA_SOURCE
## ⭐⭐ « CE BOUCLIER SE POSE-T-IL PAR-DESSUS L'ARMURE QUE JE PORTE ? » — le SECOND réglage, propre aux
## effets qui AUGMENTENT LA DÉFENSE (la `classe_armure` du d20, la `defense` du d100).
##
## Demande de l'auteur : « on a une sélection cumulable ou pas, mais il faut une seconde option
## spécifique aux sorts qui augmentent la CA : un bool stack_with_armor ». Les deux disent des choses
## différentes, et un sort peut avoir besoin des deux :
##   • `cumul` dit s'il s'ajoute à un AUTRE EFFET posé sur la même valeur ;
##   • ce bool dit s'il s'ajoute à l'ARMURE que la cible porte déjà — le « mage armor » de 5e, qui ne
##     se pose pas sur une cotte de mailles mais se cumule très bien avec une bénédiction.
##
## ⚠️ Vrai (le défaut) ne change RIEN : l'effet compte, comme tous ceux d'aujourd'hui.
## ⚠️ Faux = l'effet ne compte QUE sur une cible qui ne porte aucune armure (voir
## FicheEntite.porte_une_armure) : sur une cible déjà armée il est ignoré — ni cumulé, ni mis en
## concurrence, il ne prend même pas la place d'un autre. C'est voulu : un sort qui recouvre le corps
## d'une carapace ne fait rien de plus sur quelqu'un qui en porte déjà une.
@export var stack_with_armor: bool = true

## ⭐⭐⭐ CE QUE CETTE LEVÉE (type DISPEL) SAIT PRENDRE, et c'est la réponse à « l'effet dispel est
## universel et retire tout, mais un sort en faisant usage peut être restreint à certaines catégories,
## et certains statuts ne se retirent que par des moyens bien spécifiques » (demande de l'auteur,
## 7 déc. 2026).
##
##   • VIDE (ou pas d'effet DISPEL du tout) ⇒ LA LEVÉE EST UNIVERSELLE : tout tombe, sauf ce que le
##     catalogue RÉSERVE (`Statut.reserve_aux_morts` — un mort ne se dissipe pas) ;
##   • SINON ⇒ seules les entrées dont une catégorie est dans cette liste. Les catégories d'une entrée
##     sont celles de son ÉTAT au catalogue (`Statut.categorie` — « maladie », « type_a »…) ET celle
##     de son GENRE quand il en a un : un effet CURSE est `GameConstants.CATEGORIE_CURSE`.
##
## ⚠️ LE DÉFAUT EST VIDE, DONC **UNIVERSELLE** — et c'est la fidélité au classeur : son Dispel
## (`SpecificFunctions.bas:443`) appelle `ApplyDispel` sur les dix statistiques, `"All status"` vide
## toute la colonne des états, et **seuls** les états RÉSERVÉS (`Statut.reserve_aux_morts`) y échappent.
## ⭐ Un sort qui ne lève QUE certaines choses les ÉCRIT : `[GameConstants.CATEGORIE_CURSE]` pour une
## levée de malédictions seule (c'est ce que fait le temple), `["boost", "curse"]` pour la levée des
## renforts ET des malédictions d'un coup, ou un mot de son cru posé sur un état
## (`Statut.categorie = "maladie"`).
##
## ⭐⭐⭐⭐⭐ ET CE MENU-LÀ NE VIENT PAS DU CATALOGUE DES ÉTATS MAIS DE LEUR VOCABULAIRE DE LEVÉE (25 déc. 2026) : les
## catégories que le code connaît déjà (« boost », « curse »…) PUIS celles que l'auteur a posées sur ses états
## (`Statut.categorie`). C'est `Statuts.get_categories_de_levee()` qui les réunit, et la fiche le lui demande dans son
## `_validate_property` (voir `MenusDeLInspecteur`). ⚠️ Un état NEUF avec une catégorie neuve apparaît donc ici tout seul.
@export var categories_dispel: PackedStringArray = PackedStringArray()
## ⭐⭐⭐⭐⭐ COMMENT CETTE LEVÉE DÉCIDE (voir `GameConstants.MethodeDispel`) — le champ qui SÉPARE les deux
## éditions, et qui laisse chaque dispel choisir la sienne.
##
## ⚠️ AUCUNE (le défaut) = AUCUN JET : ce que la levée sait prendre, juste au-dessus, elle le prend, et c'est le
## comportement de TOUS les dispels du catalogue aujourd'hui. Un sort qui doit affronter la magie qu'il lève
## l'écrit ici — et lui seul change.
##
## ⚠️⚠️ LES DEUX AUTRES LISENT LES MARQUES DU LANCEMENT : un état posé par un sort porte le NIVEAU de son
## lanceur et l'EMPLACEMENT qu'il a coûté (voir `FicheEntite.ajouter_etat`). Un état que le MONDE a posé — un
## piège, une dalle, un autel — n'a pas de lanceur : les deux règles le lisent comme tel (niveau 0 =
## « personne », emplacement -1 = « aucun »), et aucune donnée n'a à le dire.
@export var methode_dispel: GameConstants.MethodeDispel = GameConstants.MethodeDispel.AUCUNE
## ⭐⭐⭐ CET EFFET SE LÈVE-T-IL ? (demande de l'auteur, 8 déc. 2026 : « il faudrait un bool dispellable
## car la fatigue crée un effet CURSE qui pourrait être dissipé avec un sort ».)
##
## VRAI (le défaut) = un sort de levée peut l'enlever (`categories_dispel` décidant ce que la levée
## sait prendre). FAUX = il échappe à TOUTE levée, même une universelle — c'est une contrainte qui ne
## se soigne pas à la magie, et le seul moyen de s'en défaire est celui qui l'a posée (le repos, pour
## la fatigue).
##
## ⚠️ C'est le pendant de `Statut.dispellable`, et la règle regarde LES DEUX : si l'un des deux dit
## non, l'état posé reste. Un état du CATALOGUE se marque donc chez lui, et un état fabriqué en CODE
## (les paliers de fatigue, justement) se marque ici.
## ⚠️ À ne pas confondre avec `categories_dispel` : celle-ci dit ce qu'une LEVÉE sait prendre, celle-là
## dit ce qu'un ÉTAT accepte qu'on lui fasse.
@export var dispellable: bool = true

## ⭐⭐⭐⭐⭐ LE TYPE DE LA PROTECTION ANTI-MAGIE (26 déc. 2026) — le premier des trois paramètres de l'effet
## `PROTECTION_MAGIQUE` (voir `GameConstants.ProtectionMagique` : protéger, renvoyer, absorber).
##
## ⚠️ AUCUNE (le défaut) = l'effet n'est pas une protection : il ne fera rien de plus qu'une immunité ordinaire.
## Il n'y a donc rien à écrire de spécial pour l'ignorer — c'est une donnée qu'on n'écrit QUE volontairement.
@export var protection_magique: GameConstants.ProtectionMagique = GameConstants.ProtectionMagique.AUCUNE
## ⭐⭐⭐⭐⭐ LE NIVEAU MAXIMUM DES SORTS QUE CETTE PROTECTION ARRÊTE (le troisième paramètre de la demande). Au-delà,
## les sorts TRAVERSENT sans que la protection leur coûte quoi que ce soit.
##
## ⚠️ 0 = LES TOURS DE MAGIE SEULS, et c'est le défaut : une protection qui n'annonce aucun niveau ne protège que
## du plus petit, jamais de tout. C'est la même convention que l'immunité aux sorts d'un niveau (`formule`, où 0
## existe vraiment — voir `GameConstants.Effect.IMMUNITE_SORT_NIVEAU`).
@export var niveau_max_du_sort: int = 0

## ⭐⭐⭐⭐⭐ LA FAMILLE DE LEVÉE QUE CET EFFET NOMME POUR L'ÉTAT QU'IL POSE — la réponse à la question de l'auteur
## (26 déc. 2026 : « un effet qui n'applique pas un statut mais applique juste un effet comme "protection_magique",
## "immunité", etc… Comment lui attribuer une catégorie de dispel ? »).
##
## ⚠️⚠️ LE PROBLÈME QU'ELLE RÈGLE : les catégories d'un état posé viennent de DEUX sources, et aucune ne suffit pour
## une protection ou une immunité :
##   • la `Statut.categorie` de son ÉTAT AU CATALOGUE — un sort qui pose « Bouclier » lit la fiche « shield » ; mais une
##     protection posée directement par un EFFET n'a AUCUN état du catalogue (son `statut` est vide), donc rien à lire ;
##   • le GENRE de l'effet (`GameConstants.get_categorie_du_genre`) — il dit « c'est un renfort », « c'est une
##     malédiction »… et il ne SAIT PAS dire « c'est de la protection magique » (il rend une chaîne vide).
## ⇒ L'effet écrit donc la sienne, et la levée la lit comme celle d'un état du catalogue (voir
## `FicheEntite._categories_de_l_etat`, la seule porte des catégories d'une entrée).
##
## ⚠️ VIDE (le défaut) NE CHANGE RIEN : l'état garde exactement les catégories qu'il avait (celles de son état du
## catalogue et celles de son genre), et une levée UNIVERSELLE le prend. Un effet sans genre — une immunité, une
## riposte — reste donc universellement levable tant que ce champ n'est pas rempli.
##
## ⭐⭐⭐⭐⭐ ELLE PARLE LE MÊME VOCABULAIRE QUE `Statut.categorie` ET QUE `categories_dispel` : les mots du catalogue
## réunis par `Statuts.get_categories_de_levee()` — dont « protection_phy » et « protection_mag » font partie depuis
## toujours. ⭐ C'est le MÊME MENU que `Statut.categorie`, et un mot absent du catalogue se range quand même : le
## champ propose, il ne verrouille pas.
##
## ⚠️ À NE PAS CONFONDRE avec `categories_dispel`, qui dit l'inverse : celle-là dit ce qu'une LEVÉE (un effet de type
## DISPEL) sait prendre ; celle-ci dit à quelle famille appartient L'ÉTAT que cet effet pose.
@export var categorie_de_levee: String = ""

@export_group("Jet de sauvegarde (Style D&D)")
## Le jet de sauvegarde qui peut éviter cet effet (`AUCUNE` = aucun jet, l'effet s'applique) — voir `si_reussite`, juste en dessous.
@export var sauvegarde: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Ce que devient l'effet quand la sauvegarde RÉUSSIT : AUCUN = aucune règle (l'effet s'applique),
## ANNULE = rien du tout, DEMI_DEGATS = la moitié. Laisser AUCUN tant que l'effet n'a pas de
## raison de s'annuler.
@export var si_reussite: GameConstants.EffetSauvegarde = GameConstants.EffetSauvegarde.AUCUN
## ⭐⭐⭐ LES TYPES DE CET EFFET (18 déc. 2026 — demande de l'auteur : « ajouter un array aux capacités/effets
## contenant les types en string »). Ils servent DEUX FOIS, et c'est voulu :
##   • ce que cet effet EST — « psychique », « feu », « spell », « objet »… : un sort peut être étiqueté
##     psychique sans infliger un seul point de dégâts psychiques, et c'est alors cette étiquette qui compte ;
##   • ce contre quoi un BONUS de sauvegarde s'applique, quand son effet vise `SAUVEGARDES_CONTRE_TYPES`
##     (voir ReglesD20.bonus_de_sauvegarde_contre).
##
## Le vocabulaire est celui du CATALOGUE DU PROJET : les identifiants d'états (« poison », « fear »), les mots
## des types de dégâts (« feu », « froid ») et les mots libres qu'on veut bien écrire. La comparaison ignore la
## casse et les espaces autour — « Feu » et « feu » sont le même type.
##
## ⚠️ EN PLUS DE CES MOTS, LE MOTEUR EN DÉDUIT TOUT SEUL (voir ReglesCombat.types_de_l_effet) : le type de
## dégâts de l'effet, l'état qu'il inflige et sa famille, et « spell » quand la capacité d'où il vient est de
## catégorie « Sort ». Un sort de feu est donc « feu » ET « spell » sans que rien ne soit écrit ici.
##
## ⚠️ LA LISTE DE L'EFFET L'EMPORTE SUR CELLE DE SA CAPACITÉ (décision de l'auteur) : voir FicheCapacite.types.
##
## ⭐⭐⭐⭐⭐ LE MENU EST ÉCRIT ICI EN ENTIER, LES DEUX MOITIÉS À LA SUITE (25 déc. 2026 — demande de l'auteur : « on ne
## peut pas faire ça comme les types d'armes? Certes c'est plus chiant […] mais en l'état actuel, l'édition dans
## l'inspecteur est impossible pour certains types du coup (pas de statuts). Actuellement l'éditeur est encore un
## prototype et les éditions de ressources passent par l'inspecteur… ») :
##   • les mots du CODE — `GameConstants.TYPES_D_EFFET` — d'abord ;
##   • les identifiants d'ÉTATS du catalogue (`Resources/Statuts`) ensuite, dans l'ordre de `Statuts.get_ids()`.
##
## ⭐⭐⭐⭐⭐ ET LE MENU SE CALCULE DEPUIS LE CATALOGUE (25 déc. 2026) : il a d'abord fallu recopier les 62 mots ici, faute
## de savoir que l'inspecteur appellerait `_validate_property` — c'est l'ESSAI fait sur CETTE fiche qui l'a montré, et
## l'auteur a tranché (« Le @tool fonctionne! »). ⚠️ La recopie a donc disparu, et
## `Statuts.get_vocabulaire_des_types_d_effet()` est maintenant la SEULE source : un ÉTAT NOUVEAU apparaît ici, et dans
## les quatre autres menus, sans que rien ne soit recopié nulle part.
##
## ⚠️ C'est une aide à la saisie, PAS UN VERROU : un mot absent du menu reste permis et se range tel quel — le cas d'un
## état renommé ou retiré du catalogue, dont une fiche garde la trace.
##
## ⚠️ « poison » n'est jamais écrit deux fois : c'est déjà un type de dégâts, et `MenusDeLInspecteur` ne dédoublonne rien
## — pas plus que le vocabulaire lui-même. C'est `Tests/test_types_d_effet.gd` qui veille à ce qu'un mot ne figure pas
## deux fois (deux entrées identiques dans un menu se contrediraient à l'écran).
@export var types: Array[String] = []

## ⭐⭐⭐⭐⭐ CE QUE CET EFFET **VISE**, ET NON CE QU'IL EST (25 déc. 2026 — question de l'auteur : « il est listé dans jet
## de sauvegarde, mais du coup il représente son type ou le type visé quand on utilise boost->jet de sauvegarde contre
## type??? Il faut bien séparer ce sont les mêmes listes utilisées mais pas pour la même chose! »).
##
## ⚠️⚠️ DEUX CHAMPS, DEUX QUESTIONS, LE MÊME VOCABULAIRE : `types` (juste au-dessus) dit CE QUE L'EFFET EST — ce qu'il
## lance, ce qu'il pose, ce qu'un bonus peut contrer — c'est ce que lit `ReglesCombat.types_de_l_effet`, qui y ajoute le
## type de dégâts, l'état posé, sa famille et « spell ». CE champ-ci dit CONTRE QUOI il protège ou sévit, et il n'est lu
## QUE par un effet qui vise `EffectTarget.SAUVEGARDES_CONTRE_TYPES` : « +2 contre le feu » s'écrit donc ICI, et nulle
## part ailleurs (`ReglesD20.bonus_de_sauvegarde_contre`).
##
## ⭐⭐⭐⭐⭐ ILS SE COMPLÈTENT SANS JAMAIS SE MÉLANGER, ET C'EST TOUT L'INTÉRÊT DE LA SÉPARATION : l'effet qui INFLIGE du
## feu nomme son type dans `types` ; celui qui DONNE +2 contre le feu nomme « feu » ici. Un effet qui ferait les deux
## remplit les deux champs, et chacun ne parle qu'à sa porte — sans quoi un « +2 contre le feu » se ferait passer pour un
## effet de feu dans le relevé des types de l'effet subi.
##
## ⚠️ ET C'EST LA MÊME QUESTION QUE POUR UNE CLASSE, UNE RACE OU UN OBJET, avec une nuance : leur bonus est un
## DICTIONNAIRE ({ type : montant }, parce qu'ils peuvent donner +2 sur l'un et -1 sur l'autre), tandis qu'un EFFET n'a
## qu'UN montant — sa `formule`, signe compris — donc une liste de types lui suffit. C'est la convention de l'auteur :
## un effet par catégorie visée dans une même capacité.
@export var types_vises: Array[String] = []

## ⭐⭐⭐⭐⭐ LES FAMILLES D'ARMES QUE CET EFFET CONCERNE (25 déc. 2026 — demande de l'auteur : « Tu peux du coup
## ajouter les effets spécifiques pour la maitrise des catégories d'armes et les bonus liés également stp ;) »).
##
## ELLE SERT LES TROIS CIBLES DE LA MAÎTRISE DES ARMES (`EffectTarget.MAITRISE_CATEGORIE_ARME`,
## `ATTAQUE_CATEGORIE_ARME`, `DEGATS_CATEGORIE_ARME`), et à elles seules :
##   • sur la première, ces familles sont ENSEIGNÉES — c'est ainsi qu'un don donne « la maîtrise des armes d'hast »
##     à qui sa classe ne l'accordait pas (`FicheEntite.get_familles_d_armes_maitrisees`) ;
##   • sur les deux autres, le bonus de l'effet ne compte QUE si l'arme tenue est d'une de ces familles.
##
## ⭐ LE VOCABULAIRE EST CELUI DU CATALOGUE : les mots de `GameConstants.CATEGORIES_D20`, les mêmes que
## `FicheItem.d20_categories`, `DefinitionClasse.armes_maitrisees` et `DefinitionRace.armes_maitrisees`. ⚠️ Le menu
## déroulant SE CALCULE depuis cette constante (25 déc. 2026 — voir `_validate_property` en fin de fichier, et
## `MenusDeLInspecteur`) : plus rien n'est recopié, et `Tests/test_categories_d_arme.gd` vérifie que les quatre champs
## proposent bien cette liste-là.
##
## ⚠️⚠️ UNE LISTE VIDE VAUT « TOUTES LES FAMILLES » — la convention de `SAUVEGARDES_CONTRE_TYPES`, et c'est aussi
## ce qui fait qu'un effet de ce genre écrit avant que l'auteur n'ait rempli ses familles ne pénalise personne.
## ⚠️ La comparaison ignore la casse et les espaces autour, et elle se fait contre CHACUNE des familles de l'arme
## (`FicheItem.d20_categories`, qui peut en porter plusieurs) : il suffit donc qu'une seule soit nommée ici.
@export var categories: Array[String] = []
## ⭐⭐⭐ LA RÉSISTANCE AU COUP CRITIQUE, EN POUR CENT (21 déc. 2026 — demande de l'auteur : « si on subit un
## critique avec 50 % de résistance on a 1 chance sur 2 de prendre un coup normal à la place — ce n'est pas une
## réduction des dégâts mais une "annulation" du critique »).
##
## ⚠️ CE N'EST PAS UNE RÉDUCTION : le critique ANNULÉ devient un coup NORMAL — les dégâts sont recalculés comme
## tels (sans le ×1,5), et la touche ne se distingue plus d'une touche ordinaire. C'est le même chiffre que
## `FicheItem.resistance_critique`, et les deux s'ADDITIONNENT (voir FicheEntite.get_resistance_au_critique).
##
## ⚠️ 0 = rien, et c'est le défaut de TOUT l'existant : dans ce cas AUCUN dé n'est tiré, donc l'ordre des dés
## d'un combat ne bouge pas.
@export_range(0, 100) var resistance_critique: int = 0
## ⭐⭐⭐ CE QUE CETTE INVOCATION FAIT APPARAÎTRE (21 déc. 2026 — demande de l'auteur : « Celui-ci lirait un champ
## Dictionary ["formule" -> ficheEntite] »). Le champ n'est lu que par un effet de type `INVOCATION`.
##
## LA CLÉ EST UNE FORMULE, LA VALEUR EST UNE CRÉATURE : `{ "1d3": <kobold>, "1": <chef> }` veut dire « 1d3 kobolds,
## ou un chef ». À la résolution, on tire UNE clé au hasard, on lit sa formule, et autant de créatures naissent
## (voir `IaSpecifiques.resoudre_une_invocation`) — chacune est DUPLIQUÉE à la naissance, avec ses propres PV.
##
## ⚠️ UN DICTIONNAIRE VIDE NE FAIT RIEN ET NE TIRE AUCUN DÉ : l'effet existe et le tour se joue comme avant, ce qui
## permet de régler une invocation dans une fiche avant de savoir ce qu'elle invoque.
@export var invocations: Dictionary = {}
## ⭐⭐⭐⭐⭐ L'OBJET QUE CET EFFET DONNE OU PREND (23 déc. 2026) — lu par les deux types `Effect.OBJET` et
## `Effect.OBJET_RETIRE`, et par eux seuls.
##
## ⚠️⚠️ C'EST UNE RÉFÉRENCE À LA FICHE DU CATALOGUE, JAMAIS L'OBJET QUI ENTRERA DANS UN SAC : donner, c'est
## `creer_copie()` (deux parties qui trouvent le même trésor doivent avoir deux objets), et prendre, c'est
## retirer du sac la copie — trouvée par IDENTITÉ, ou à défaut par IDENTIFIANT (la convention du projet : un
## objet copié est un AUTRE objet en mémoire).
##
## ⭐ Un effet OBJET dont ce champ est nul ne fait rien et le DIT : un effet écrit avant qu'on ait choisi son
## objet doit pouvoir être réglé plus tard sans se comporter comme un piège muet.
@export var objet: FicheItem = null
## ⭐⭐ LA CARACTÉRISTIQUE QUI CALCULE LE DD DE CET EFFET. `NONE` (le défaut) = « comme ma FICHE, puis
## comme ma CLASSE » : le SPÉCIFIQUE l'emporte sur le général, et le cas normal est de ne rien écrire
## ici — voir FicheEntite.caracteristique_incantation (un monstre) et DefinitionClasse.caracteristique_incantation.
## ⚠️ LA CAPACITÉ NE COMPTE PLUS DANS CETTE CHAÎNE (5 janv. 2027) : son `stat_attaque` dit avec quoi elle
## ATTAQUE, pas ce qui calcule un DD, et rien au catalogue ne s'en servait (mesuré).
##
## ⚠️ Ne la remplir que pour un effet qui n'obéit PAS à la classe de celui qui le lance : le souffle
## d'un dragon qui se calcule sur sa Constitution, le pouvoir d'un objet, qui n'a pas de classe.
## ⚠️ EN d100 ELLE DIT AUTRE CHOSE : la caractéristique par laquelle la CIBLE se défend (un poison se
## défend par la Constitution, un sommeil par la Sagesse — voir ReglesD100.jet_de_sauvegarde_d_effet).
## `NONE` y vaut alors « aucune caractéristique n'aide la cible », et non « celle de ma classe ».
@export var stat_dd: GameConstants.Abilities = GameConstants.Abilities.NONE
## LA DIFFICULTÉ, quand elle est ÉCRITE quelque part plutôt que calculée : un compendium qui donne
## « DC 18 », un piège posé à la main, un pouvoir dont la difficulté ne suit pas le lanceur.
##
## 0 (le défaut) = elle se calcule, comme toujours : « 10 + le niveau d'emplacement de la capacité +
## le modificateur de `stat_dd` du lanceur » (voir combat.gd, le seul endroit qui la calcule).
## ⚠️ Une valeur écrite ici est ABSOLUE : elle ne suit ni le niveau de la capacité, ni la
## caractéristique du lanceur.
@export var dd_fixe: int = 0
## ⭐⭐⭐ LA CROISSANCE DU DD PAR LE NIVEAU DU LANCEUR — UNE FORMULE (voir GameConstants.CROISSANCES_DE_DD) :
## VIDE par défaut — la difficulté d'un sort ne monte pas toute seule, c'est la règle de la 3e édition.
## « niveau / 2 » et « niveau » donnent la difficulté qui suit celui qui la lance, et c'est ce qui permet
## à un pouvoir SANS caractéristique — un souffle, un monstre du compendium — d'avoir un DD qui vaille
## quelque chose à haut niveau ; DD_BONUS_DE_MAITRISE est la règle de la 5e.
##
## ⚠️⚠️ ELLE S'ÉCRIT EN FORMULE, PLUS EN ÉNUMÉRÉ (décision de l'auteur, 5 janv. 2027 : « on a utilisé un
## enum pour le DD_scaling un peu partout alors qu'on aurait pu simplement utiliser une formule ») : le
## champ reste OUVERT, donc une règle neuve s'écrit sans qu'on touche au moteur. Le menu propose celles que
## le catalogue connaît, et accepte les autres (voir MenusDeLInspecteur).
##
## ⚠️ Sans objet quand `dd_fixe` est écrit (une difficulté écrite ne se calcule pas), et sans objet
## en d100 : le classeur a son propre seuil.
@export var scaling_dd: String = ""
## LE JET QUI SE RÉPÈTE : la sauvegarde ci-dessus n'est pas jouée qu'une fois — la cible la rejoue
## au début de chacun de ses tours, jusqu'à ce qu'elle réussisse. C'est la formulation de 5e,
## écrite en toutes lettres dans le compendium : « the target can repeat the saving throw at the
## end of each of its turns, ending the effect on itself on a success ».
##
## ⚠️ Elle concerne l'ÉTAT que la capacité inflige, et lui seul : c'est lui qui dure, alors que
## l'effet d'un coup n'a pas de tour suivant. La fiche qui reçoit l'état recopie donc, sur son
## ENTRÉE d'état, la sauvegarde, sa difficulté et cette intention (voir FicheEntite.appliquer_statut)
## — et c'est cet instantané que relit `tenter_sauvegardes_d_etats` : le catalogue n'a rien à
## savoir des intentions d'un pouvoir.
##
## ⚠️ En d100, elle n'est pas lue : le couple de libération y est écrit en dur sur l'état du
## catalogue (`Statut.jet_stat`/`jet_seuil`), comme dans le classeur.
@export var sauvegarde_par_tour: bool = false


## ⭐⭐ LE DD DE CET EFFET — la difficulté qu'une cible doit ATTEINDRE pour y échapper. C'est la SEULE
## formule du jeu, et elle tient en une ligne (voir GameConstants.DD_BASE) :
##
##     base (10) + le modificateur de la caractéristique du lanceur + les bonus de son DD
##     + la croissance de niveau
##
##  • la caractéristique est celle que l'EFFET déclare (`stat_dd`) : un poison se défend par la
##    Constitution, un sommeil par la Sagesse — c'est le lanceur qui la fournit, et son
##    modificateur se lit sur sa valeur TOTALE (objets et renforts compris, comme partout) ;
##  • les bonus passent par `lanceur.get_stat_totale("dd")` : un don « +1 au DD de vos sorts »,
##    l'anneau d'un archimage, et le malus d'ACTION de la fatigue s'y ajoutent. C'est ce qu'on
##    appelle « −2 à ses calculs de DD » ;
##  • la croissance suit le niveau du lanceur, selon `scaling_dd`.
##
## ⚠️ TROIS EXCEPTIONS, dans cet ordre : une difficulté ÉCRITE (`dd_fixe` — le « DC 18 » d'un
## compendium, une difficulté qui ne suit pas le lanceur) ne se calcule pas ; et un jeu en d100 n'a
## pas cette formule du tout — son seuil de sauvegarde vient du classeur, ou du défaut de ses règles.
##
## ⚠️ `_capacite` N'EST PLUS LUE (5 janv. 2027) : elle servait au repli « la caractéristique d'incantation de
## ma capacité », retiré parce qu'aucune donnée ne l'alimentait. Le paramètre reste pour ne pas changer la
## signature des appelants (le plateau et les essais passent trois arguments), et le préfixe dit qu'il ne sert
## plus. La chaîne du DD est donc : `stat_dd`, puis la FICHE du lanceur, puis sa CLASSE.
## Le calcul entier vit dans `FicheEntite.get_dd_de_base`, dont celle-ci n'est que le cas « avec
## niveau d'emplacement » : une seule formule, donc un seul endroit à corriger.
##
## ⭐ LE NIVEAU D'EMPLACEMENT S'AJOUTE (auteur : « si un sort/capacité a un niveau de slot > 0, il
## faut en effet l'ajouter au DD »). C'est le `niveau_slot` de la CAPACITÉ qui le lance, passé par
## l'appelant — un simple réglage de la capacité, et il compte même quand elle ne consomme pas
## d'emplacement du tout (un sort payé en mana garde son niveau). C'est ce qui fait qu'un sort de
## niveau 3 a un DD de 3 points plus haut que le même sort écrit au niveau 0.
func get_dd(lanceur: FicheEntite, niveau_slot: int = 0, _capacite: FicheCapacite = null) -> int:
	if dd_fixe > 0:
		return dd_fixe
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		return ReglesD100.SEUIL_SAUVEGARDE_DEFAUT
	var slot := maxi(0, niveau_slot)
	if lanceur == null:
		return GameConstants.DD_BASE + slot
	# ⭐⭐ LE SPÉCIFIQUE L'EMPORTE SUR LE GÉNÉRAL, dans cet ordre : la caractéristique de l'EFFET, puis
	# celle de la FICHE du lanceur, puis celle de sa CLASSE — le cas normal, où rien n'est écrit et où
	# un magicien lance donc à l'Intelligence sans qu'aucun de ses sorts ait à le répéter.
	# ⚠️ LA CAPACITÉ N'Y FIGURE PLUS (5 janv. 2027) : son `stat_attaque` dit avec quoi elle TOUCHE. Le
	# relire ici ne servait à rien — la seule capacité qui portait une caractéristique (la Fiole d'acide)
	# n'a pas d'effet à sauvegarde, donc aucun DD à calculer (mesuré le 5 janv. 2027).
	var caracteristique := stat_dd
	# La croissance suit la même règle : celle de l'effet, sinon celle de sa classe. Les deux sont des
	# FORMULES, et la VIDE laisse parler l'autre (voir GameConstants.CROISSANCES_DE_DD).
	var echelle := scaling_dd
	if echelle.strip_edges().is_empty():
		echelle = lanceur.get_scaling_dd()
	return lanceur.get_dd_de_base(caracteristique, echelle) + slot


## Le pourcentage des dégâts d'ARME d'un effet `WEAPON_DAMAGE` : 300 = ×3, 50 = la moitié,
## 100 = les dégâts tels quels. C'est le champ `formule` qui le porte, donc sans aucun paramètre
## nouveau.
##
## ⚠️ `formule` est lue ailleurs par un évaluateur de DÉS, qui accepte en silence ce qu'il ne
## comprend pas : « arme*3 » rend 3, « 0.5 » rend 0. Un multiplicateur faux passerait donc sans
## rien dire, d'où ce contrôle — il REFUSE au lieu de laisser faire, et le pourcentage est un
## ENTIER, jamais une décimale. En cas d'écriture invalide on rend 100 % (le neutre) après avoir
## signalé l'erreur : une donnée mal écrite ne doit pas tripler les dégâts en silence.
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
@export var duree_tours: int = 0 # 0 = Instantané, >0 = Reste actif sur l'entité
## ⭐⭐⭐ LA DURÉE QUI GRANDIT AVEC LE LANCEUR (17 déc. 2026 — demande de l'auteur : « pour la durée ok avec ces
## deux champs, et cela ne doit s'appliquer que si la durée s'exprime en ROUNDS ou HOURS. INSTANT prend effet
## immédiatement quels que soient ses réglages (du coup une riposte ou un effet de boost en instant ne feraient
## rien et c'est logique), et PERMANENT existe tant qu'il n'est pas dissipé par un autre moyen »).
##
## Un palier tous les `duree_scaling` NIVEAUX du lanceur, chacun ajoutant `duree_scaling_strength` tours (ou
## heures — c'est l'appelant qui sait dans quelle unité il compte) PAR-DESSUS la durée de départ. C'est ce qui
## permet d'écrire « un round par niveau ». 0 = aucune.
##
## ⚠️ LE PAS EST CELUI DE LA DURÉE (`duree_scaling`), pas celui de la valeur : « un round par niveau » s'écrit
## `duree_scaling = 1` et rien d'autre. Le DÉCALAGE et le PLAFOND, eux, sont PARTAGÉS avec l'échelle de valeur
## (`level_scaling_offset`, `level_scaling_cap`) : ce sont les mêmes mots pour la même chose.
## ⚠️ ET ELLE IGNORE INSTANT ET PERMANENT (voir `duree_effective`) : le premier ne dure rien, le second tient
## jusqu'à ce qu'on le dissipe — ni l'un ni l'autre n'a de tours à faire grandir.
@export var duree_scaling: int = 0
## Ce qu'un palier de `duree_scaling` ajoute à la durée, PAR-DESSUS celle de départ (voir le commentaire du groupe).
@export var duree_scaling_strength: int = 1
## Vrai = l'effet se rejoue à CHAQUE tour (dégâts sur la durée, régénération) ; faux = il tient sans se rejouer (renfort, affaiblissement).
@export var declencher_chaque_tour: bool = false # True = Poison/Régénération (DoT/HoT), False = Buff/Debuff passif
## ⭐⭐⭐ L'UNIQUE EXCEPTION À LA DOCTRINE DES DURÉES (règle de l'auteur, 21 déc. 2026) : un effet marqué
## `temporaire` est LEVÉ À LA FIN DU COMBAT, quelle que soit la durée qu'il annonce par ailleurs. C'est le
## `RemoveTemporaryStatus` du classeur, et le pendant exact de `Statut.temporaire` pour ce qui vit dans le
## catalogue. L'auteur, mot pour mot : « Une option "temporaire" en bool qui elle vient nettoyer à la fin du
## combat serait la seule exception (donc si on veut juste un effet qui se termine à la fin du combat, on met
## PERMANENT avec la case "temporaire", c'est un peu contradictoire mais on se comprend ;) ».
## ⚠️ `dispellable` garde le dernier mot : ce qui refuse une délivrance (un don, une passive) n'est pas non
## plus emporté par la fin d'une rencontre (voir FicheEntite.retirer_etats_temporaires).
@export var temporaire: bool = false

## ⭐ LE SECOND EFFET D'UN POUVOIR (le « EffType » du classeur d100) : celui qui dépend de SON propre
## jet, et non de la touche. Une attaque empoisonneuse touche avec ses colonnes « Dam* » et
## n'empoisonne que si `DoEffect` réussit (voir ReglesD100.resoudre_effet_secondaire, et la colonne
## « EffAtt »/« EffDef »/« Eff TV » qui le décrivent).
##
## ⚠️ Un effet ordinaire (le premier du pouvoir, ou un effet du d20) ne l'est pas : le champ reste
## faux, et l'effet s'applique dès que l'action porte. C'est ce qui rend un `.tres` d'hier inchangé.
@export var secondaire: bool = false


## La formule EFFECTIVE d'un effet, une fois comptées ses DEUX croissances. C'est elle — et non
## `formule` — que doivent lire les appelants qui savent dans quelles conditions l'effet part.
##
##  • `level_scaling` : un palier tous les `level_scaling` NIVEAUX du lanceur, chacun ajoutant
##    `scaling_strength`. C'est la croissance en niveau des sorts (un sort de 1d6 qui monte tous les
##    5 niveaux) ; 0 = aucune. `level_scaling_offset` décale le PREMIER palier (les cantrips de 5e
##    montent aux niveaux 5, 11 et 17 : pas 6, décalage 5) et `level_scaling_cap` borne le nombre de
##    paliers pour une capacité qui monte puis s'arrête — voir `_paliers_de_niveau`, qui décrit les
##    trois formes.
##  • `slot_scaling` : un palier tous les `slot_scaling` niveaux d'emplacement passés AU-DESSUS du
##    minimum requis, chacun ajoutant `slot_strength`. C'est le « At Higher Levels » de D&D 5e : un
##    sort de niveau 3 lancé dans un emplacement de 5 a DEUX niveaux de plus, donc deux paliers —
##    « increases by 1d6 for each slot level above 3rd » s'écrit `slot_scaling = 1`,
##    `slot_strength = "1d6"` ; 0 = aucune.
##
## Le résultat est une somme que l'évaluateur de dés sait lire (« 8d6 + 2d6 », voir
## DiceUtils.get_value). L'effet de base est toujours le premier terme, et il n'y a jamais de
## chaîne vide en sortie : un effet sans formule et sans croissance rend « 0 ».
## ⭐⭐⭐ LE NIVEAU D'EFFET — l'effet de base RÉPÉTÉ (ou multiplié) par la valeur qu'on lui donne.
## Demande de l'auteur (7 déc. 2026) : un poison de niveau 3 fait trois fois son « 1d3 », une
## bénédiction de niveau 4 vaut +4. Le niveau vient de CE QUI APPLIQUE l'effet — la capacité, l'objet,
## le piège, l'événement — et jamais d'un champ de l'état, qui n'en sait rien : c'est ce qui permet à
## deux poisons du MÊME état d'avoir deux doses, sans dupliquer une entrée du catalogue.
##
## ⚠️ `niveau_effet` à 0 ou 1 = la base UNE fois : c'est le cas de tous les effets d'aujourd'hui,
## donc rien ne change tant qu'on ne le demande pas. ⭐⭐ ET LE NIVEAU PEUT AUSSI S'ÉCRIRE SUR L'EFFET
## LUI-MÊME (voir le champ `EffetCapacite.niveau_effet`, plus haut) : le spécifique l'emporte alors sur
## le général, et c'est SON niveau qui est lu, à la place de celui du porteur.
## ⚠️`_termes` fait la distinction juste : un NOMBRE se multiplie (« 2 » × 3 = « 6 »), une notation
## de DÉS se répète (« 1d6 » × 3 = « 1d6 + 1d6 + 1d6 ») — jamais un « 3d6 », qui ne veut pas dire ça.
## ⚠️⚠️ LE POURCENTAGE D'ARME EST EXCLU : un `WEAPON_DAMAGE` porte dans `formule` un pourcentage
## (« 300 » = trois fois les dégâts d'arme), lu par `pourcentage_de_degats_d_arme()` — le multiplier
## par un niveau donnerait 900 % ✗. C'est le SEUL genre d'effet qui ne se multiplie pas.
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


## Les paliers d'une croissance de NIVEAU, DÉCALAGE et PLAFOND compris. Trois formes, et il faut
## choisir la bonne :
##
##  • **pas seul** (`level_scaling = 1`) — « 1d6 par niveau », la boule de feu des anciennes éditions :
##    10 paliers au niveau 10. Le pas compte les niveaux ATTEINTS, le premier palier tombe au niveau 1.
##  • **pas + décalage** (`level_scaling = 6`, `level_scaling_offset = 5`) — « 1d6 de plus aux niveaux
##    5, 11 et 17 », la forme des cantrips de 5e : le décalage dit le niveau du PREMIER palier, et il
##    ne se passe rien avant.
##  • **+ plafond** (`level_scaling_cap = 3`) — une capacité qui monte puis s'arrête, quel que soit le
##    niveau atteint ensuite.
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


## Les termes à ajouter pour `nombre` paliers, chacun valant `force`.
##
## « 2 » avec 3 paliers donne « 6 » — un bonus qui est un NOMBRE se multiplie ; « 1d6 » avec 3 paliers
## donne « 1d6 + 1d6 + 1d6 » — une notation de dés se RÉPÈTE, un « 3d6 » ne voulant pas dire trois dés
## à additionner.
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


## ⭐⭐⭐ LA DURÉE QUE CET EFFET DONNE, PALIERS DE NIVEAU COMPRIS (17 déc. 2026 — décision de l'auteur : « pour la
## durée ok avec ces deux champs, et cela ne doit s'appliquer que si la durée s'exprime en ROUNDS ou HOURS.
## INSTANT prend effet immédiatement quels que soient ses réglages (du coup une riposte ou un effet de boost en
## instant ne feraient rien et c'est logique), et PERMANENT existe tant qu'il n'est pas dissipé par un autre
## moyen »).
##
## Rend :
##   • **-1 — « JE NE DIS RIEN »** : la durée est INSTANT (elle ne dure rien) ou PERMANENT (elle ne se compte pas
##     en tours), ou l'effet ne déclare aucun palier, ou le lanceur n'a pas de niveau. C'est le cas de TOUTE la
##     donnée d'aujourd'hui, et l'appelant garde alors sa règle d'avant — l'état sa durée de `.tres`, ou celle
##     que l'effet annonce.
##   • le nombre de TOURS (ou d'heures : c'est l'APPELANT qui sait dans quelle unité il compte — les deux
##     échelles de durée du projet n'ont pas d'unité en commun, et c'est lui qui les connaît).
##
## ⚠️ `base` EST LA DURÉE DE DÉPART, et l'appelant est seul à la connaître : la durée déclarée par l'effet s'il
## en a une, sinon celle de l'état qu'il pose. On ajoute les paliers PAR-DESSUS, jamais à la place.
## ⚠️ LE PAS EST CELUI DE LA DURÉE (`duree_scaling`), PAS celui de la valeur : « un round par niveau » s'écrit
## `duree_scaling = 1` et rien d'autre. Le DÉCALAGE et le PLAFOND, eux, sont partagés avec l'échelle de valeur
## (`level_scaling_offset`, `level_scaling_cap`) : ce sont les mêmes mots pour la même chose — le niveau du
## premier palier, et le nombre de paliers maximum. Deux façons de compter les niveaux dans un même effet
## seraient deux vérités à tenir d'accord.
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


## ⭐⭐⭐⭐⭐ LES ÉTATS QUE CET EFFET POSE — LA SEULE PORTE, et le SEUL endroit qui lit `statuts_infliges` (5 janv.
## 2027 : elle lisait aussi l'ancien champ singulier, retiré depuis).
##
## ⚠️ Elle rend des identifiants NETTOYÉS et SANS DOUBLON, et écarte les vides : une case cochée par erreur, un espace
## autour, ne font pas poser deux fois le même état. Un effet qui n'annonce rien rend une liste vide — ce que les
## appelants lisent comme « je ne pose aucun état ».
##
## ⭐⭐⭐ ELLE EXISTE POUR QU'AUCUN APPELANT N'AIT À CONNAÎTRE LA FORME DU CHAMP : `ApplicationEffets` la lit pour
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

## ⭐⭐⭐⭐⭐ LES ÉTATS DE `portes` QUE CET EFFET LÈVE, dans leur ordre (5 janv. 2027) : c'est LA règle de la levée
## par liste, et la seule copie qui existe. La fiche d'une capacité la lui délègue (voir `get_statuts_a_lever`) et
## l'application d'un effet `CURE_STATUT` s'en sert telle quelle — les deux clients du jeu lisent donc la même.
##
## Elle ne rend QUE ce que la cible PORTE VRAIMENT : un état nommé mais absent ne se dit pas, et un état inconnu du
## catalogue ne lève rien.
##
## ⚠️⚠️ LES DEUX SENTINELLES ÉLARGISSENT SA PORTÉE, et elles viennent du vocabulaire du classeur :
##   • `"*"` (`FicheCapacite.TOUS_LES_STATUTS`) : tout — c'est la SolDew, qui relève un mort — SAUF ce qui exige
##     d'être nommé (voir `Statuts.exige_un_ciblage`) : une potion universelle ne répare pas un Drain de niveau ;
##   • `"all-status_alive"` : tout SAUF ce que le catalogue réserve aux morts (« Mort », « Cendres ») : la
##     délivrance complète d'un vivant, qui ne ranime ni ne ressuscite.
## ⚠️ ET « NE ME LÈVE JAMAIS » PASSE AVANT TOUT (voir `Statuts.est_dissipable`) : un état à `dispellable = false`
## — les paliers de fatigue — échappe même à « * », parce qu'un garde-fou sans exception n'en est pas un.
func etats_a_lever(portes: PackedStringArray) -> PackedStringArray:
	return etats_leves_par(statuts_leves, portes)


## La MÊME règle, sur une liste d'états nommés qu'on lui donne : elle est `static` parce que la fiche d'une
## capacité, elle, réunit les listes de TOUS ses effets (et le groupe d100) avant de poser la question une fois.
## ⚠️ Deux façons d'écrire la levée d'une capacité en feraient deux vérités : c'est celle-ci, et rien d'autre.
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
			# ⭐⭐⭐ « TOUT SAUF LES MORTS » N'EST PAS « TOUT » : la sentinelle ne prend pas ce qui exige d'être
			# nommé — ce serait exactement le Dispel universel que ces états refusent (voir Statut).
			if not Statuts.est_reserve_aux_morts(statut) and not Statuts.exige_un_ciblage(statut):
				a_lever.append(statut)
		elif nommes.has(statut):
			a_lever.append(statut)
	return a_lever


## ==============================================================================
## LA CATÉGORIE DE CE QUI FRAPPE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA CATÉGORIE DE CE QUI FRAPPE PAR CET EFFET : la plus haute de la sienne (`rarete`, plus haut) et de
## celle de la CAPACITÉ qui l'a lancé — un sort légendaire qui produit un effet muet frappe donc en légendaire, sans
## qu'on ait à cocher la catégorie sur chacun de ses effets (7 janv. 2027, demande de l'auteur : « une catégorie de
## niveau aux effets et armes »).
##
## ⚠️ L'OBJET n'entre PAS ici : une arme n'est pas une capacité, et c'est `FicheEntite.categorie_de_l_attaque` qui la
## lit — là où le coup d'arme se résout, et nulle part ailleurs. Un effet qui vient d'un objet (une potion) porte
## donc sa catégorie LUI-MÊME, ou celle de la capacité qui l'a décrit.
## ⚠️ Elle ne sert qu'à PERCER une protection (voir GameConstants.rarete_perce) : aucune autre mécanique ne la lit,
## et « AUCUN » veut dire « rien ne se prononce ».
func categorie_de_la_source(capacite: FicheCapacite = null) -> GameConstants.Rarete:
	var categorie := rarete
	if capacite != null and int(capacite.rarete) > int(categorie):
		categorie = capacite.rarete
	return categorie


## ⭐⭐⭐ `BOOST` ET `CURSE` NE FILTRENT PAS LEUR CIBLE : leur `targettype` précis est une condition « contre ce
## type », lue au moment du coup par `BonusConditionnels`. Tous les autres effets gardent le `targettype` comme
## filtre de destinataire.
func est_un_modificateur_contre_type() -> bool:
	return (
		(type == GameConstants.Effect.BOOST or type == GameConstants.Effect.CURSE)
		and targettype != GameConstants.TypeEntite.ALL
	)

## ⭐⭐⭐ CET EFFET FILTRE-T-IL SES DESTINATAIRES PAR `targettype` ? Faux pour `BOOST`/`CURSE`, dont le type précis
## se lit comme une condition contre le type (voir `est_un_modificateur_contre_type`).
func targettype_filtre_la_cible() -> bool:
	return type != GameConstants.Effect.BOOST and type != GameConstants.Effect.CURSE

## Ce `targettype` CORRESPOND-IL À CE TYPE D'ENTITÉ ? `ALL` des deux côtés laisse passer ; sinon il faut le même
## type. C'est la règle unique d'appariement (`GameConstants.type_entite_correspond`), utilisée aussi bien pour
## filtrer une cible que pour éprouver la condition « contre ce type » d'un renfort ou d'une malédiction.
func correspond_au_type(type_entite: GameConstants.TypeEntite) -> bool:
	return GameConstants.type_entite_correspond(targettype, type_entite)

## ⭐⭐⭐ CET EFFET S'APPLIQUE-T-IL À CE TYPE D'ENTITÉ ? `ALL` des deux côtés laisse passer ; sinon il faut le même
## type. Un `BOOST`/`CURSE` à type précis ne filtre jamais ici — il s'applique à son porteur et ne compte que
## contre le type visé (voir `est_un_modificateur_contre_type`).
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

## ⭐⭐⭐⭐⭐ GODOT APPELLE CETTE FONCTION AVANT DE MONTRER UNE PROPRIÉTÉ, et l'on y réécrit son `hint_string` : c'est
## ainsi qu'un menu peut lire une DONNÉE — chose que l'annotation seule ne sait pas faire.
##
## ⚠️⚠️ ELLE N'A D'EFFET QUE PARCE QUE CETTE FICHE EST `@tool` (première ligne du fichier) : sans cela, l'éditeur ne
## construit pas d'instance, la fonction n'est jamais appelée, et l'inspecteur ne lit que l'annotation. ⭐ C'EST L'ESSAI
## QUE L'AUTEUR A DEMANDÉ LE 25 DÉC. 2026 (« essaye sur les effets je te dis si ça fonctionne dans l'inspecteur »), ET IL
## EST CONCLUANT : l'auteur a répondu « Le @tool fonctionne! », et la généralisation a suivi. Cette fiche n'est donc plus
## un essai — c'est le PREMIER cas d'une mécanique que treize champs emploient maintenant.
##
## ⚠️⚠️ LE GARDE D'ÉDITEUR A DISPARU AVEC L'ESSAI (25 déc. 2026) : il servait à laisser l'ANNOTATION parler hors éditeur,
## puisqu'elle était le secours si le calcul ne marchait pas. Il n'y a plus d'annotation à protéger, et le jeu gagne à
## lire la même chose que l'éditeur — `_validate_property` sert AUSSI l'éditeur de données du jeu (F10), qui lit le même
## `get_property_list()`.
##
## ⚠️ ET UN CATALOGUE MUET N'EFFACE RIEN : `MenusDeLInspecteur.completer_le_menu` rend la main sans rien changer quand la
## liste est vide — un dossier absent ou une erreur au chargement laisse donc le champ tel quel.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"types":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		"types_vises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		"categories":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_D20)
		# ⭐⭐⭐ LA CROISSANCE DU DD EST UNE FORMULE, DONC LE MENU PROPOSE LES RÈGLES CONNUES (5 janv. 2027) : le
		# catalogue propose, le champ reste OUVERT (voir MenusDeLInspecteur) — une règle qu'il ne connaît pas
		# s'écrit quand même, ce qui est exactement ce qu'on attend d'un champ qui a quitté son énuméré.
		"scaling_dd":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CROISSANCES_DE_DD)
		# ⭐⭐⭐⭐⭐ LES ÉTATS QUE CET EFFET POSE PARLENT LE MÊME VOCABULAIRE (26 déc. 2026) : le champ singulier qui
		# les doublait a été retiré le 5 janv. 2027, et c'est `les_etats_infliges` qui les rend, nettoyés.
		"statuts_infliges":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# ⭐⭐⭐⭐⭐ ET LA PROTECTION ANTI-MAGIE PARLE SON PROPRE VOCABULAIRE (26 déc. 2026) : les trois mots de
		# `GameConstants.ProtectionMagique`, dans l'ordre de l'énumération — protéger, renvoyer, absorber. La
		# première entrée est « aucune » : un effet qui n'est pas une protection reste ce qu'il était.
		"protection_magique":
			MenusDeLInspecteur.completer_le_menu(
					propriete, GameConstants.LES_PROTECTIONS_MAGIQUES, false)
		# ⭐⭐⭐⭐⭐ ET L'OPPOSÉ PARLE LE MÊME VOCABULAIRE (26 déc. 2026) : les états que cet effet LÈVE, par leur
		# identifiant — les mêmes cases à cocher que `statut_inflige`, puisqu'il s'agit des mêmes états.
		"statuts_leves":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# ⭐⭐⭐⭐⭐ ET LES IMMUNITÉS PARLENT LE MÊME VOCABULAIRE QUE LES ÉTATS (5 janv. 2027) : les identifiants des
		# états ÉCRITS, en cases à cocher, exactement comme `statuts_infliges` et `statuts_leves` — c'est le même
		# catalogue, et une faute de frappe ici ferait qu'un pouvoir ne protège de rien, en silence.
		"statuts_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# ⭐⭐⭐⭐⭐ ET L'IMMUNITÉ AUX TYPES D'ATTAQUE PARLE LE VOCABULAIRE DE `types` (7 janv. 2027) : les MÊMES mots
		# que ceux qu'elle compare — les types du moteur (« psychique », « spell », « objet »…), puis les états
		# écrits. C'est la liste que `types_de_l_effet` rassemble, donc les deux menus ne peuvent pas diverger.
		"types_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		# ⚠️ ET CELUI DES LEVÉES N'EST NI L'UN NI L'AUTRE : les catégories du code PUIS celles des états écrits.
		"categories_dispel":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_categories_de_levee())
		# ⭐⭐⭐⭐⭐ ET LA FAMILLE QUE L'EFFET NOMME POUR L'ÉTAT QU'IL POSE PARLE LE MÊME VOCABULAIRE (26 déc. 2026) :
		# c'est le MENU de `Statut.categorie`, mot pour mot — une protection écrit « protection_mag », une immunité
		# physique « protection_phy ». ⚠️ C'est un champ de TEXTE, donc le menu PROPOSE et le champ accepte encore
		# le mot de son cru (voir `MenusDeLInspecteur`, `ouverte = vrai`).
		"categorie_de_levee":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_categories_de_levee())
