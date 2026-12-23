class_name ParametresD100
extends Resource

## Paramètres d'une capacité dans le système d100 (« J-RPG »), dont le moteur VBA
## d'origine est la référence (voir Docs/VBA). Le système d20 les IGNORE : une capacité
## peut donc porter les deux jeux de valeurs et servir aux deux systèmes.
##
## En VBA, ces valeurs vivent dans la feuille « Power data », une colonne par paramètre
## (les offsets sont décrits dans GameScripts.bas:487-522). Ici, la capacité les porte
## elle-même. Aucun fichier de donnée n'en a encore : ce sont les valeurs par défaut.
##
## RAPPEL DES FORMULES (voir ReglesD100 pour l'ensemble) :
##   facteur = (1 − résistance de la cible à l'élément) × facteur_touche   [0 = intouchable]
##   val     = Fix((stat_attaque + modificateur_touche − défense de la cible + 1d100) × facteur)
##   val ≥ seuil_critique : critique (×1,5)      val ≥ seuil_touche : touché
##   val ≤ Fix(seuil_critique / 10) ou dé = 1 : raté
##   sinon : effleuré (0,5), qui ne compte que si demi_degats_si_effleure

@export_group("Jet de touche")
## Statistique qui attaque (« attaque », « force », « dexterite »…)
## ⭐⭐⭐ LES NOMS QUE CES CHAMPS PEUVENT PRENDRE — les dix statistiques que le classeur lui-même peut
## nommer dans ses colonnes de statistiques : les six caractéristiques, et les quatre DÉRIVÉES du d100
## (« Att », « Def », « Mag », « Mdf » — voir GameConstants.STATS_DERIVEES_D100).
##
## ⚠️⚠️ LA PREMIÈRE ENTRÉE EST « aucun », ET C'EST LE « Nul » DU CLASSEUR : une colonne qui n'apporte
## aucune statistique, la valeur du pouvoir ne venant alors que de sa colonne de valeur fixe (« DamVal »,
## « EffBon »). C'est l'état de la grande majorité des colonnes du classeur.
## ⭐⭐ ELLE PORTE UN MOT ET NON DU VIDE, ET C'EST UNE MESURE DE L'AUTEUR (16 déc. 2026) : « si on en a
## une en place on ne peut pas l'enlever pour mettre une chaîne vide » — une entrée vide dans une liste
## déroulante ne se choisit pas. Les deux orthographes restent acceptées (`""` dans les .tres déjà
## écrits, « aucun » dans ceux qu'on vide à la main) et veulent exactement la même chose.
##
## ⭐ ELLE SERT DE LISTE DÉROULANTE aux six champs ci-dessous (`@export_custom`) : l'auteur ne tape plus
## jamais un nom — « auraient dû proposer un enum, ça aurait fait plus propre, là c'est vraiment propice
## aux erreurs d'entrées ». Un mot comme « magi » ne peut plus exister.
##
## ⚠️ POURQUOI UNE LISTE DE MOTS ET NON UN MEMBRE D'ÉNUMÉRATION SEUL : le nom qui en sort est celui que
## `FicheEntite.get_stat_totale` attend, et les .tres de l'auteur stockent déjà ces mots — passer à des
## numéros aurait obligé à en réécrire 597, dans 179 fichiers. La liste donne le même confort sans
## toucher à une seule donnée. ⚠️ Ajouter une statistique ici ne demande qu'un mot de plus.
const NOMS_DES_STATISTIQUES := "aucun,force,constitution,dexterite,agilite,intelligence,mental,attaque,magie,defense,mdf"

## Statistique qui ATTAQUE, choisie dans la liste ci-dessus (« aucun » = nul apport, le « Nul » du classeur).
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_attaque: String = "attaque"
## Expression de dés ajoutée à la statistique d'attaque (« 1d6 », « 2 », vide pour rien)
@export var modificateur_touche: String = ""
## Statistique qui défend, sur la cible. En d100 c'est la DÉFENSE (Constitution + équipement) :
## il n'y a pas de classe d'armure dans ce système. Une capacité peut en désigner une autre
## (« agilite », « mdf »…) : c'est le choix que le classeur fait colonne par colonne.
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_defense: String = "defense"
## Seuil de réussite, expression acceptée (« 50 », « 2d6+30 »…). Plus il est bas, plus on touche.
##
## ⚠️ Le classeur appelle cette valeur « Hit TV » (Target Value) et la porte POUVOIR PAR POUVOIR.
## Pour l'attaque de base — celle qui n'est justement aucun pouvoir — le VBA n'a rien d'autre que
## le pouvoir « Melee attack » : c'est lui qui donne 30 (et la ligne « Attack », marquée « Game
## only », donne 20). Chaque point d'attaque ou de défense pèse donc 1 % de chances, puisque le dé
## est un 1d100.
@export var seuil_touche: String = "30"
## Seuil de critique, expression acceptée. C'est de lui que découle le seuil d'échec critique
## (`Fix(crit / 10)` dans `DoAttack`, soit 9 ici). « Melee attack » donne 95 : un critique reste
## rare, et `CRITICAL_SUCCESS = 100` en ajoute un sur un jet parfait.
@export var seuil_critique: String = "95"
## Élément qui module le JET DE TOUCHE (la colonne « HitElem » du VBA). C'est un élément à
## part : dans le classeur d'origine il vaut « None » pour la quasi-totalité des capacités,
## c'est-à-dire une résistance nulle pour tout le monde — une créature immunisée au feu reste
## donc touchable par un sort de feu, et ne subit simplement aucun dégât. Mettre ici
## l'élément des dégâts pour qu'une résistance rende vraiment la cible difficile à toucher.
## ⭐⭐⭐ L'ÉLÉMENT DU JET DE TOUCHE, ET LA RÈGLE DU CLASSEUR (GameScripts.bas:492, vérifiée le 16 déc. 2026).
## Le facteur de touche est `Cells(j, elt) * facteur du pouvoir` : la cellule de la CIBLE dans la colonne de
## l'élément du pouvoir (« HitElem »). `DoAttack` ramène un facteur négatif à 0 et refuse JUSQU'AU COUP NATUREL
## quand il vaut 0 — une cible résistante à 100 % à cet élément est donc intouchable, sans qu'il soit question
## de dégâts (mesuré : deathspell.tres, élément Bio, contre 100 % de résistance au Bio = 0 touche sur 300).
## ⚠️⚠️ ET QUAND LE CLASSEUR N'ÉCRIT AUCUN ÉLÉMENT, il lit la colonne « None » — c'est-à-dire AUCUNE RÉSISTANCE.
## Le défaut ne doit donc pas être un élément réel : un pouvoir qui ne choisit pas son élément de touche serait
## arrêté par la résistance au tranchant de sa cible, ce que le classeur ne fait jamais. (Même règle que le
## jumeau `element_effet`, qui vaut AUCUN depuis toujours.)
@export var element_touche: GameConstants.TypeDegats = GameConstants.TypeDegats.AUCUN
## Facteur du jet de touche, en plus de la résistance de la cible
@export var facteur_touche: float = 1.0

@export_group("Dégâts")
## Statistique de dégâts (le plus souvent la même que l'attaque)
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_degats: String = "attaque"
## Dés de dégâts : ceux de l'arme s'écrivent ici (« 1d8+2 »)
@export var modificateur_degats: String = ""
## Statistique qui défend contre les dégâts. Vide = la même que stat_defense.
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_defense_degats: String = ""
## Facteur des dégâts, en plus de la résistance de la cible
@export var facteur_degats: float = 1.0
## Variance des dégâts en pourcentage : 12,5 = ± 12,5 % (tirage uniforme entre les deux
## bornes). Les données d'origine utilisent des décimales : ne pas arrondir.
##
## ⚠️ Le classeur la porte POUVOIR PAR POUVOIR (`Variance`), et « Melee attack » dit 12,5. Un
## pouvoir dont la case est vide hérite donc de ces 12,5 % — c'est la valeur normale du système,
## et c'est ce que le VBA appliquait à toute attaque. 0 en ferait des dégâts sans aucun grain,
## identiques à chaque coup.
@export var variance_degats: float = 12.5
## Élément des dégâts (le modèle de résistance : 100 % = immunité, valeur négative = faiblesse)
@export var element: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
## Prendre l'élément de l'arme équipée (le mot-clé « Weapon » du VBA)
@export var element_de_l_arme: bool = false

@export_group("Ce que la valeur FAIT (les colonnes « Type » et « Target »)")
## ⭐ LE CLASSEUR DONNE UNE VALEUR À TOUT CE QU'UN POUVOIR FAIT, et c'est la MÊME FORMULE pour
## tous : `(statistique associée + DamVal) × DamFactor − défense visée`, écartée de ± Variance %.
## C'est celle des dégâts (voir ReglesD100.bornes_degats, mode linéaire) : un soin, un renfort et
## un affaiblissement se calculent donc exactement comme une attaque. Ce qui change, c'est ce qu'on
## en FAIT — et c'est ce que disent ces trois champs.
##
## `type_effet` est la colonne « Type » du classeur, traduite dans le vocabulaire du moteur :
##   « Damage » + une réserve       → des dégâts
##   « Damage » + une statistique   → un affaiblissement
##   « Boost »  + une réserve       → un soin
##   « Boost »  + une statistique   → un renfort  (« All stats » comprise : les six d'un coup)
##   « Drain »                      → des dégâts, sur la réserve que « Target » nomme
##   « Dispel »                     → une délivrance, qui ne se calcule pas
@export var type_effet: GameConstants.Effect = GameConstants.Effect.DAMAGE
## Ce que la colonne « Type » vise : la colonne « Target » du classeur.
@export var cible_effet: GameConstants.EffectTarget = GameConstants.EffectTarget.HP
## VRAI si le classeur a donné une VALEUR à ce pouvoir. Il ne l'écrit que par ses colonnes « DamAtt »
## et « DamVal », et seulement pour les Types « Damage », « Boost » et « Drain ». Les autres
## travaillent autrement — un état infligé (« Effect » + Paralysis), la mort subite (« Death »), une
## délivrance (« Dispel »), un simple jet (« Check ») — et leur appliquer la formule des dégâts
## afficherait un « 1 dégât » que le classeur n'a jamais écrit.
@export var porte_une_valeur: bool = true

## ⭐⭐⭐ L'ÉTAT QUE LE POUVOIR POSE PAR SON ACTION MÊME — la colonne 16 du classeur (« Target ») quand
## son « Type » vaut « Effect » (un souffle empoisonné, un regard qui endort), « Dispel » (il défait) ou
## « Death ». C'est le pendant PRINCIPAL de `type_effet_secondaire` : l'un se joue sur le jet de touche,
## l'autre sur le second jet du classeur, et le VBA les applique l'un après l'autre.
##
## ⚠️⚠️ C'EST LE CHAMP DU d100, ET NON `FicheCapacite.statut_inflige` — celui-là est celui du d20 :
## « tout ce qui est d100 pour les capacités on le retrouve dans la capacité d100, bien séparée du d20
## comme ça aucune confusion » (l'auteur, 16 déc. 2026). Il se pose à la main, en enum, sans import.
@export var statut_principal: GameConstants.EffetDuClasseur = GameConstants.EffetDuClasseur.AUCUN

## ⭐⭐⭐ L'ÉTAT QUE LE POUVOIR LÈVE — la colonne 16 du classeur (« Target ») quand son « Type » vaut
## « Dispel » : « Antidote » est un Dispel → Poison, « Curepara » un Dispel → Paralysis, et ils ne
## lèvent QUE celui-là (à la différence de « Canceling », un Dispel → All stats, qui passe par la liste
## de la fiche). L'auteur (16 déc. 2026) : « comment on leur assigne le statut qu'ils soignent (ils
## n'infligent pas et ils ne dispel pas tout, seulement ces statuts spécifiques) ».
##
## ⚠️⚠️ C'EST LE VRAI ENUM DES ÉTATS — `GameConstants.States`, celui qui porte les états des DEUX
## systèmes (« il inclut ceux du d20 donc il est plus conséquent mais néanmoins l'ensemble des statuts
## du classeur sont dedans aussi »). Les membres y sont nommés exactement comme les identifiants du
## catalogue en minuscules (`POISON` → « poison », `SEALED` → « sealed »), ce que `Statuts.id_du_statut`
## met à profit — sans aucune table à tenir à jour.
@export var statut_leve: GameConstants.States = GameConstants.States.NONE

@export_group("Durée")
## ⭐⭐⭐ LA DURÉE DE CE QUE LE POUVOIR FAIT. Demande de l'auteur (21 déc. 2026) : « Il faut qu'on utilise un
## paramètre de durée comme en d20 quelque part dans la capacité_d100, et pour les durées il faut qu'on
## applique cette règle pour tous les effets ». La règle elle-même est écrite une seule fois, dans
## `FicheEntite.horloges_d_une_duree` — un pouvoir du classeur n'a pas sa propre doctrine de durée.
##
## ⚠️ TROIS CHAMPS, PAS QUATRE : le TYPE, la VALEUR, et l'option `temporaire`. Aucune croissance ici — un
## pouvoir qui doit grandir avec son lanceur fabrique un effet à la main (dans les `effets` de sa fiche), que
## le d100 lit EN PLUS de ses colonnes (voir FicheCapacite.effets).
##
## ⚠️ LE DÉFAUT EST PERMANENT, ET C'EST LE CLASSEUR : ses renforts tiennent la rencontre et ne lâchent qu'à
## une délivrance — c'était écrit en dur dans `effet_du_classeur` avant que ce champ existe, et le défaut le
## reproduit donc exactement. INSTANT vaut pour ce qui agit sur-le-champ (dégâts, soins, délivrance) ; la
## VALEUR ne sert qu'à ROUNDS (des tours) et HOURS (des heures).
@export var duree_type: GameConstants.EffectDuration = GameConstants.EffectDuration.PERMANENT
## La valeur qui accompagne `duree_type` : des TOURS pour ROUNDS, des HEURES pour HOURS (voir le groupe ci-dessus).
@export var duree_valeur: int = 0
## Repris tel quel dans l'effet posé (`EffetCapacite.temporaire`) ; c'est `FicheEntite.horloges_d_une_duree` qui
## décide seul de ce qu'une durée tient ou non.
@export var temporaire: bool = false

@export_group("Effet secondaire (les colonnes « Eff* » du classeur)")
## ⭐ UN POUVOIR DU CLASSEUR A DEUX JETS, PAS UN SEUL. Le premier (les colonnes « Hit* ») dit si
## l'action PORTE ; le second — `DoEffect` du classeur — dit si son EFFET s'applique. Une attaque
## empoisonneuse peut donc toucher sans empoisonner, et c'est ce second jet que ces colonnes
## décrivent. Il n'existe que si le masque porte le bit `P_SECONDARY` (champ `secondaire` ci-dessus),
## et il est forcé au succès par `P_ALWAYS` — « if action always success, secondary effect too ».
##
## ⚠️ Deux différences avec le jet de touche, et elles sont du classeur : il ARRONDIT (Round) là où
## DoAttack tronque (Fix), et il n'a que deux issues — réussi ou raté, sans critique ni effleurement.
##
## L'effet secondaire lui-même est la colonne `EffType` (Poison, Sleep, Death, Cure status…) : c'est
## `FicheCapacite.statut_inflige` / `statut_soigne`, ou un effet marqué `EffetCapacite.secondaire`.
## Statistique qui attaque pour l'effet (« EffAtt » ; « Nul » ⇒ la chaîne vide, aucun apport)
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_attaque_effet: String = ""
## Expression de dés ajoutée à cette statistique (« EffBon »)
@export var modificateur_effet: String = ""
## Statistique qui défend contre l'effet (« EffDef »)
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_defense_effet: String = ""
## Facteur de ce jet (« EffFactor »), en plus de la résistance à `element_effet`
@export var facteur_effet: float = 1.0
## Le seuil à atteindre (« Eff TV », la valeur que le classeur appelle Target) : 0 veut dire
## « réussit toujours », et c'est le cas de tous les pouvoirs sauf deux (50 et 30).
@export var seuil_effet: String = "0"
## L'élément dont la résistance module ce jet (« SecElem » — l'élément du SECOND effet, à ne pas
## confondre avec `element` ni avec `element_touche`).
@export var element_effet: GameConstants.TypeDegats = GameConstants.TypeDegats.AUCUN

## ⭐⭐⭐ LE TYPE DU SECOND EFFET — la colonne 22 du classeur (« EffType »), et il se pose À LA MAIN.
##
## ⚠️⚠️ CE N'EST PAS `FicheCapacite.statut_inflige` QUI DIT CELA : « statut_inflige est pour le d20 »
## (l'auteur, 16 déc. 2026 — l'importeur y écrivait l'EffType, et l'auteur l'a vu tout de suite).
## C'est bien ce champ-ci le groupe du d100, comme ses six voisins ci-dessus.
##
## Le classeur y écrit : « Cure status » — le masque d'états de la cible RETOMBE À ZÉRO, tout d'un coup
## (le VBA : `Cells(defpos, GetCol("Status")).Value2 = 0`) —, « Death », ou l'un de ses états (Poison,
## Disease, Paralysis, Sleep, Seals). ⚠️ Sa colonne « Target », elle, ne dit PAS l'état : elle dit sur
## quoi le pouvoir agit (« HP »), ce pourquoi la lire pour connaître l'état à lever donnait une liste VIDE.
##
## ⭐⭐ UN ENUM, ET NON LE MOT DU CLASSEUR : l'auteur le pose à la main, un ajout se fait EN FIN de
## `GameConstants.EffetDuClasseur`, et une faute de frappe devient impossible. C'est le MOTEUR qui le
## lit, au moment où le second jet du pouvoir réussit — en combat (`ActionsDeCombat`) comme au camp,
## où les états levés passent par `FicheCapacite.get_statuts_a_lever` — voir `Statuts`.
@export var type_effet_secondaire: GameConstants.EffetDuClasseur = GameConstants.EffetDuClasseur.AUCUN

@export_group("Options (les bits P_* du VBA)")
## Sans cette option, la capacité ne fait jamais de critique et ne rate jamais tout à fait :
## le VBA ramène alors 1,5 à 1 et 0 à 0,5 (c'est le cas des sorts de soin).
@export var autorise_critique: bool = true
## Un effleurement inflige la moitié des dégâts au lieu de rien
@export var demi_degats_si_effleure: bool = false
## Réussit quelle que soit la défense (au moins « touché »)
@export var touche_toujours: bool = false
## Peut viser une cible déjà morte (soins, résurrections…)
@export var affecte_les_morts: bool = false
## Le stock est LIMITÉ : c'est le pouvoir d'un OBJET (une potion de soin du classeur,
## « Monomate »), consommé par l'inventaire plutôt que compté par le moteur.
@export var usages_limites: bool = false
## Le classeur marque ce pouvoir comme SECONDAIRE (le bit P_SECONDARY) : on garde l'information
## telle quelle, le moteur ne sait pas encore ce qu'elle change.
@export var secondaire: bool = false
## Le pouvoir S'APPLIQUE EN TOUCHANT (le bit P_ONHIT) : c'est ainsi que le classeur décrit une
## attaque d'arme et les effets qu'une arme ajoute à son coup.
@export var sur_touche: bool = false

## Le masque d'options BRUT du classeur (sa colonne « OptBit »), recopié tel quel : les drapeaux
## ci-dessus en sont la partie décodée, et ce champ garde le reste. Les 18 bits, nommés comme le
## VBA les nommait (l'auteur du moteur d'origine les a donnés) :
##
##   CIBLAGE     1 P_SINGLE (une cible)      2 P_SELF (soi-même)      4 P_PARTY (le groupe)
##               8 P_ENEMY (le camp d'en face)   16 P_FRIENDLY (un allié)
##   ORIGINE    32 P_KNOWN (pouvoir appris)   32768 P_INNATE (aptitude innée)
##   USAGE      64 P_ENCOUNTER   128 P_DAILY   256 P_LIMITED (stock limité)
##            4096 P_ALWAYS (touche toujours)   65536 P_BATTLE   131072 P_CAMP
##   EFFET     512 P_CRITICAL   1024 P_HALVED (demi-dégâts si effleuré)
##            2048 P_DEAD (peut viser un mort)   8192 P_SECONDARY   16384 P_ONHIT
@export var bits_options: int = 0


## Un jeu de paramètres « normaux » : les valeurs par défaut de cette classe, telles quelles.
##
## ⚠️⚠️ CE N'EST PLUS CE QUE COMPARE UNE ATTAQUE DE BASE (24 déc. 2026) : l'attaque qui ne déclare aucune
## capacité se juge sur DEXTÉRITÉ contre AGILITÉ (seuil 30), et ses paramètres viennent de
## `ReglesD100.parametres_de_l_attaque_de_base()`. Les défauts d'ici — « attaque » contre « defense » — restent
## ceux d'un pouvoir qui n'écrit pas ses colonnes de touche.
static func normaux() -> ParametresD100:
	return ParametresD100.new()


## ⭐⭐⭐ LE POUVOIR DÉCLARE-T-IL UN JET DE TOUCHE ? Ses colonnes « HitAtt »/« HitDef » et son seuil (« Hit TV ») :
## c'est ainsi que le classeur protège une cible d'une MORT SUBITE — « DeathSpell » porte « Int contre Men, seuil
## 45 », « Possession » « Int contre Men, seuil 40 ».
##
## ⚠️⚠️ POURQUOI CE N'EST PAS « porte_une_valeur » : un pouvoir de mort ou de sommeil ne porte AUCUNE valeur (on
## ne lui retire pas des PV, on le tue ou on l'endort), et le moteur en concluait qu'il n'avait rien à lancer —
## donc AUCUN jet. Mesuré le 16 déc. 2026 par l'auteur : « avec Rune niveau 100 et 138 en mental c'est littéralement
## impossible... et je n'ai aucun jet de dés sur le deathspell ». Ces colonnes n'ont de sens que LUES : un pouvoir
## sans valeur n'est pas un pouvoir sans défense.
##
## ⚠️ Un seuil nul ou absent ne déclare rien : une délivrance (« Canceling »), un soin, un pouvoir écrit à la main
## gardent donc leur chemin d'effet, sans dé à lancer.
func declare_une_touche() -> bool:
	if stat_attaque.strip_edges().is_empty() and stat_defense.strip_edges().is_empty():
		return false
	return float(seuil_touche) > 0.0


## Le pouvoir fait-il autre chose qu'un simple coup sur les points de vie ? Si oui, sa valeur est
## un SOIN, un RENFORT, un AFFAIBLISSEMENT ou un drainage : elle vient toujours des mêmes colonnes,
## mais elle ne se pose pas sur les PV de la cible (voir combat.gd).
func agit_autrement_que_des_degats() -> bool:
	if not porte_une_valeur:
		return false
	return type_effet != GameConstants.Effect.DAMAGE \
		or cible_effet != GameConstants.EffectTarget.HP


## L'EFFET QUE LE CLASSEUR DÉCRIT, à partir de la valeur qu'il vient de calculer : un pouvoir du
## d100 n'écrit pas ses effets dans sa fiche, donc on en fait un ici — et il passera par le MÊME
## chemin que les effets de toutes les autres capacités (voir combat.gd, la boucle des effets).
##
## ⚠️ LA VALEUR EST TOUJOURS POSITIVE, même pour un affaiblissement : c'est le TYPE de l'effet qui
## donne le signe (voir FicheEntite._modificateurs), et le classeur ne donne jamais que la grandeur
## — c'est le « Damage » sur une statistique qui dit qu'elle descend.
##
## ⭐⭐⭐ LA DURÉE VIENT DU POUVOIR, PLUS DU CODE (21 déc. 2026) : elle s'écrit dans le groupe « Durée » de
## ce même fichier, à trois champs (le type, la valeur, l'option temporaire). Avant, c'était ce bout de code
## qui décidait à la place de l'auteur : un renfort ou un affaiblissement étaient PERMANENT d'office, tout le
## reste instantané. Le DÉFAUT du champ reproduit exactement cette règle — le classeur ne donne aucune durée à
## un renfort, il l'écrit sur la « Battle sheet » et ne l'efface qu'à un Dispel ou à la fin du combat, et
## PERMANENT est la seule durée que `traiter_debut_tour()` ne décompte jamais.
##
## ⚠️ LE RESTE NE CHANGE PAS : un effet qui ne tient rien (dégâts, soins, délivrance) n'ouvre aucune entrée,
## quelle que soit sa durée — c'est `FicheEntite.horloges_d_une_duree` qui tranche, pour tout le monde.
func effet_du_classeur(valeur: int, type_d_element: GameConstants.TypeDegats) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = cible_effet
	effet.type_degats = type_d_element
	effet.formule = str(valeur)
	effet.duree_type = duree_type
	effet.duree_tours = duree_valeur if duree_valeur > 0 else 0
	effet.temporaire = temporaire
	return effet
