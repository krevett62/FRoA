class_name ParametresD100
extends Resource

## Paramètres d'une capacité dans le système d100 (« J-RPG »), dont le moteur VBA
## d'origine est la référence (voir Docs/VBA). Le système d20 les IGNORE : une capacité
## peut donc porter les deux jeux de valeurs et servir aux deux systèmes.
## En VBA, ces valeurs vivent dans la feuille « Power data », une colonne par paramètre
## (offsets dans GameScripts.bas:487-522) ; ici la capacité les porte elle-même.
##
## FORMULES (voir ReglesD100 pour l'ensemble) :
##   facteur = (1 − résistance de la cible à l'élément) × facteur_touche   [0 = intouchable]
##   val     = Fix((stat_attaque + modificateur_touche − défense de la cible + 1d100) × facteur)
##   val ≥ seuil_critique : critique (×1,5)      val ≥ seuil_touche : touché
##   val ≤ Fix(seuil_critique / 10) ou dé = 1 : raté
##   sinon : effleuré (0,5), qui ne compte que si demi_degats_si_effleure

@export_group("Jet de touche")
## Les statistiques que ces champs peuvent nommer : les six caractéristiques et les quatre DÉRIVÉES du
## d100 (« Att », « Def », « Mag », « Mdf » — voir GameConstants.STATS_DERIVEES_D100).
## Sert de liste déroulante aux champs `@export_custom` ci-dessous : le nom qui en sort est celui que
## `FicheEntite.get_stat_totale` attend, et les .tres stockent déjà ces mots.
##
## La première entrée est « aucun », le « Nul » du classeur : une colonne sans statistique, la valeur du
## pouvoir venant de sa colonne de valeur fixe (« DamVal », « EffBon »). Une entrée vide ne se choisit pas
## dans une liste déroulante ; `""` (dans les .tres déjà écrits) et « aucun » veulent dire la même chose.
const NOMS_DES_STATISTIQUES := "aucun,force,constitution,dexterite,agilite,intelligence,mental,attaque,magie,defense,mdf"

## Statistique qui attaque, choisie dans la liste ci-dessus (« aucun » = nul apport).
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_attaque: String = "attaque"
## Expression de dés ajoutée à la statistique d'attaque (« 1d6 », « 2 », vide pour rien)
@export var modificateur_touche: String = ""
## Statistique qui défend, sur la cible. En d100 c'est la DÉFENSE (Constitution + équipement) : il n'y a
## pas de classe d'armure dans ce système. Une capacité peut en désigner une autre (« agilite », « mdf »…).
@export_custom(PROPERTY_HINT_ENUM, NOMS_DES_STATISTIQUES) var stat_defense: String = "defense"
## Seuil de réussite, expression acceptée (« 50 », « 2d6+30 »…). Plus il est bas, plus on touche.
##
## C'est le « Hit TV » (Target Value) du classeur, porté POUVOIR PAR POUVOIR ; l'attaque de base prend
## celui du pouvoir « Melee attack », soit 30. Chaque point d'attaque ou de défense pèse 1 % de chances,
## puisque le dé est un 1d100.
@export var seuil_touche: String = "30"
## Seuil de critique, expression acceptée. Le seuil d'échec critique en découle (`Fix(crit / 10)` dans
## `DoAttack`, soit 9 ici). « Melee attack » donne 95, et `CRITICAL_SUCCESS = 100` ajoute un critique sur
## un jet parfait.
@export var seuil_critique: String = "95"
## Élément qui module le JET DE TOUCHE (colonne « HitElem » du VBA), à part de `element`. Il vaut « None »
## pour la quasi-totalité des capacités du classeur, soit une résistance nulle pour tout le monde : une
## créature immunisée au feu reste touchable par un sort de feu et ne subit aucun dégât.
##
## Le facteur de touche est `Cells(j, elt) * facteur du pouvoir` (GameScripts.bas:492) : la cellule de la
## CIBLE dans la colonne de l'élément. `DoAttack` ramène un facteur négatif à 0 et refuse même le coup
## naturel quand il vaut 0 : une cible résistante à 100 % est intouchable. Le défaut ne doit donc pas être
## un élément réel — AUCUN = aucune résistance, comme le jumeau `element_effet`.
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
## Variance des dégâts en pourcentage : 12,5 = ± 12,5 % (tirage uniforme entre les deux bornes). Les
## données d'origine utilisent des décimales : ne pas arrondir.
##
## Le classeur la porte POUVOIR PAR POUVOIR (`Variance`), et « Melee attack » dit 12,5 : une case vide
## hérite de ces 12,5 %, la valeur normale du système. 0 donnerait des dégâts identiques à chaque coup.
@export var variance_degats: float = 12.5
## Élément des dégâts (le modèle de résistance : 100 % = immunité, valeur négative = faiblesse)
@export var element: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
## Prendre l'élément de l'arme équipée (le mot-clé « Weapon » du VBA)
@export var element_de_l_arme: bool = false

@export_group("Ce que la valeur FAIT (les colonnes « Type » et « Target »)")
## Le classeur donne une valeur à tout ce qu'un pouvoir fait, par la MÊME FORMULE pour tous :
## `(statistique associée + DamVal) × DamFactor − défense visée`, écartée de ± Variance %. C'est celle
## des dégâts (voir ReglesD100.bornes_degats, mode linéaire) : un soin, un renfort et un affaiblissement
## se calculent comme une attaque. Ce qui change, c'est ce qu'on en FAIT, et c'est ce que disent ces champs.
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
## VRAI si le classeur a donné une VALEUR à ce pouvoir, par ses colonnes « DamAtt » et « DamVal » et
## seulement pour les Types « Damage », « Boost » et « Drain ». Les autres travaillent autrement (état
## infligé, mort subite, délivrance, simple jet) : leur appliquer la formule des dégâts afficherait un
## « 1 dégât » que le classeur n'a jamais écrit.
@export var porte_une_valeur: bool = true

## L'ÉTAT QUE LE POUVOIR POSE PAR SON ACTION MÊME : colonne 16 du classeur (« Target ») quand son
## « Type » vaut « Effect » (un souffle empoisonné, un regard qui endort), « Dispel » ou « Death ». C'est
## le pendant principal de `type_effet_secondaire` : l'un se joue sur le jet de touche, l'autre sur le
## second jet du classeur.
##
## C'est le champ du d100, à ne pas confondre avec `FicheCapacite.statut_inflige`, celui du d20. Il se
## pose à la main, en enum, sans import.
@export var statut_principal: GameConstants.EffetDuClasseur = GameConstants.EffetDuClasseur.AUCUN

## L'ÉTAT QUE LE POUVOIR LÈVE : colonne 16 du classeur (« Target ») quand son « Type » vaut « Dispel »
## (« Antidote » lève Poison, « Curepara » lève Paralysis), et il ne lève QUE celui-là — « Canceling », un
## Dispel → All stats, passe par la liste de la fiche.
##
## C'est `GameConstants.States`, l'énuméré des états des DEUX systèmes ; ses membres portent les
## identifiants du catalogue en majuscules (`POISON` → « poison », `SEALED` → « sealed »), ce que
## `Statuts.id_du_statut` met à profit, sans table à tenir à jour.
@export var statut_leve: GameConstants.States = GameConstants.States.NONE

@export_group("Durée")
## LA DURÉE DE CE QUE LE POUVOIR FAIT. La règle est écrite une seule fois, dans
## `FicheEntite.horloges_d_une_duree` : un pouvoir du classeur n'a pas sa propre doctrine de durée.
##
## Trois champs, pas quatre : le TYPE, la VALEUR et l'option `temporaire`. Aucune croissance ici — un
## pouvoir qui doit grandir avec son lanceur fabrique un effet dans les `effets` de sa fiche, que le d100
## lit EN PLUS de ses colonnes (voir FicheCapacite.effets).
##
## Le défaut est PERMANENT, comme le classeur : ses renforts tiennent la rencontre et ne lâchent qu'à une
## délivrance. INSTANT vaut pour ce qui agit sur-le-champ (dégâts, soins, délivrance) ; la VALEUR ne sert
## qu'à ROUNDS (des tours) et HOURS (des heures).
@export var duree_type: GameConstants.EffectDuration = GameConstants.EffectDuration.PERMANENT
## La valeur qui accompagne `duree_type` : des TOURS pour ROUNDS, des HEURES pour HOURS (voir plus haut).
@export var duree_valeur: int = 0
## Repris tel quel dans l'effet posé (`EffetCapacite.temporaire`) ; c'est `FicheEntite.horloges_d_une_duree` qui
## décide seul de ce qu'une durée tient ou non.
@export var temporaire: bool = false

@export_group("Effet secondaire (les colonnes « Eff* » du classeur)")
## Un pouvoir du classeur a DEUX JETS. Le premier (colonnes « Hit* ») dit si l'action PORTE ; le second
## — `DoEffect` — dit si son EFFET s'applique : une attaque empoisonneuse peut toucher sans empoisonner.
## Il n'existe que si le masque porte le bit `P_SECONDARY` (champ `secondaire` ci-dessous), et il est
## forcé au succès par `P_ALWAYS`.
##
## Deux différences avec le jet de touche, dues au classeur : il ARRONDIT (Round) là où DoAttack tronque
## (Fix), et il n'a que deux issues — réussi ou raté, sans critique ni effleurement.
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
## Le seuil à atteindre (« Eff TV », le « Target » du classeur) : 0 veut dire « réussit toujours », et
## c'est le cas de tous les pouvoirs sauf deux (50 et 30).
@export var seuil_effet: String = "0"
## L'élément dont la résistance module ce jet (« SecElem » — l'élément du SECOND effet, à ne pas
## confondre avec `element` ni avec `element_touche`).
@export var element_effet: GameConstants.TypeDegats = GameConstants.TypeDegats.AUCUN

## LE TYPE DU SECOND EFFET — colonne 22 du classeur (« EffType »), posé À LA MAIN ; ce n'est pas
## `FicheCapacite.statut_inflige`, qui est pour le d20.
##
## Le classeur y écrit : « Cure status » — le masque d'états de la cible retombe à ZÉRO d'un coup (le
## VBA : `Cells(defpos, GetCol("Status")).Value2 = 0`) —, « Death », ou l'un de ses états (Poison,
## Disease, Paralysis, Sleep, Seals). Sa colonne « Target » ne dit PAS l'état, elle dit sur quoi le
## pouvoir agit (« HP »).
##
## C'est un enum, un ajout se fait EN FIN de `GameConstants.EffetDuClasseur`. Le moteur le lit quand le
## second jet réussit — en combat (`ActionsDeCombat`) comme au camp, par
## `FicheCapacite.get_statuts_a_lever` ; voir `Statuts`.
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

## Le masque d'options BRUT du classeur (colonne « OptBit »), recopié tel quel : les drapeaux ci-dessus
## en sont la partie décodée, ce champ garde le reste. Les 18 bits, nommés comme le VBA les nommait :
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
## L'attaque qui ne déclare aucune capacité ne passe pas par ici : elle se juge sur DEXTÉRITÉ contre
## AGILITÉ (seuil 30) et vient de `ReglesD100.parametres_de_l_attaque_de_base()`. Les défauts d'ici —
## « attaque » contre « defense » — restent ceux d'un pouvoir qui n'écrit pas ses colonnes de touche.
static func normaux() -> ParametresD100:
	return ParametresD100.new()


## Le pouvoir déclare-t-il un jet de touche ? Ses colonnes « HitAtt »/« HitDef » et son seuil (« Hit TV ») :
## c'est ainsi que le classeur protège une cible d'une MORT SUBITE (« DeathSpell » porte « Int contre Men,
## seuil 45 », « Possession » « Int contre Men, seuil 40 »).
##
## À ne pas confondre avec `porte_une_valeur` : un pouvoir de mort ou de sommeil ne porte aucune valeur,
## mais ses colonnes de touche n'ont de sens que LUES.
##
## Un seuil nul ou absent ne déclare rien : une délivrance (« Canceling »), un soin ou un pouvoir écrit à
## la main gardent leur chemin d'effet, sans dé à lancer.
func declare_une_touche() -> bool:
	if stat_attaque.strip_edges().is_empty() and stat_defense.strip_edges().is_empty():
		return false
	return float(seuil_touche) > 0.0


## Le pouvoir fait-il autre chose qu'un simple coup sur les points de vie ? Si oui, sa valeur est un SOIN,
## un RENFORT, un AFFAIBLISSEMENT ou un drainage : mêmes colonnes, mais elle ne se pose pas sur les PV de
## la cible (voir combat.gd).
func agit_autrement_que_des_degats() -> bool:
	if not porte_une_valeur:
		return false
	return type_effet != GameConstants.Effect.DAMAGE \
		or cible_effet != GameConstants.EffectTarget.HP


## L'EFFET QUE LE CLASSEUR DÉCRIT, à partir de la valeur qu'il vient de calculer : un pouvoir du d100
## n'écrit pas ses effets dans sa fiche, donc on en fait un ici — il passera par le MÊME chemin que les
## effets des autres capacités (voir combat.gd, la boucle des effets).
##
## La valeur est TOUJOURS POSITIVE, même pour un affaiblissement : c'est le TYPE de l'effet qui donne le
## signe (voir FicheEntite._modificateurs).
##
## La durée vient du pouvoir (groupe « Durée », qui porte le type, la valeur et l'option temporaire) ; son
## DÉFAUT PERMANENT reproduit le classeur, qui ne donne aucune durée à un renfort et ne l'efface qu'à un
## Dispel ou en fin de combat. Un effet qui ne tient rien (dégâts, soins, délivrance) n'ouvre aucune
## entrée : `FicheEntite.horloges_d_une_duree` tranche, pour tout le monde.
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
