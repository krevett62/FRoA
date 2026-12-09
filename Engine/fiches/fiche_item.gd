class_name FicheItem
extends Resource

# --- INFORMATIONS GÉNÉRALES ---
@export_group("Identité")
@export var id: String = ""
@export var icon: Texture2D
@export var nom: String = "Nouvel Objet"
@export var nom_non_identifie: String = "Objet inconnu"
@export var est_identifie: bool = true
## ⭐⭐⭐ LE DD POUR RECONNAÎTRE L'OBJET (demande de l'auteur, 8 déc. 2026 : « pour la même raison on aura
## besoin d'une variable DD d'identification sur les items »). C'est le seuil qu'un jet de compétence —
## Connaissance — doit atteindre pour que le personnage sache ce que l'objet est vraiment.
##
## ⚠️⚠️ 0 VEUT DIRE « JE NE DIS RIEN », comme partout dans ce projet : un objet sans DD n'a rien à cacher,
## il est identifié d'emblée et le jet est inutile. Les objets communs n'ont donc rien à écrire.
##
## ⭐ `est_identifie` reste ce qu'il était : l'état de CET exemplaire (le parchemin qu'on a déchiffré, la
## potion qu'on a goûtée). Le DD, lui, est une propriété du MODÈLE : deux épées identiques portent le même
## DD, mais l'une peut avoir été reconnue et l'autre pas — et c'est bien ce qu'on veut pouvoir écrire.
##
## ⚠️ CE FICHIER NE LANCE AUCUN DÉ : le jet appartient à la règle, pas à la donnée (voir
## DescriptionAdversaire pour ce que la connaissance découvre, et nom_non_identifie pour ce qu'on lit en
## attendant).
@export var dd_identification: int = 0


## Y a-t-il quelque chose à RECONNAÎTRE ? Faux quand l'objet ne demande rien (DD 0 — la règle du « je ne
## dis rien ») et faux quand il est déjà reconnu : dans les deux cas, aucun jet n'est à faire. C'est le
## seul endroit qui décide qu'un jet a lieu, et l'appelant n'a donc pas à se souvenir de la convention.
func doit_etre_identifie() -> bool:
	return dd_identification > 0 and not est_identifie
@export_multiline var description: String = ""
@export var type: GameConstants.TypeItem = GameConstants.TypeItem.ARME
@export var valeur_or: int = 10
@export var droppable: bool = true
@export var sellable: bool = true
@export var poids: float = 1.0 # Utile pour l'encombrement


## ⭐ L'OBJET SE JETTE-T-IL ? C'est `droppable` qui le dit, et c'est voulu : un objet qui ne peut
## sortir de l'inventaire par AUCUN chemin est un objet de QUÊTE — il ne tombe pas d'un monstre, ne
## se revend pas, et le joueur ne peut pas s'en défaire. Le classeur du d100 le dit exactement
## ainsi : son bit « objet unique » (Elsydeon, l'épée de Chaz) pose `sellable = false` ET
## `droppable = false`, « ni vendable ni jetable ».
##
## ⚠️⚠️ NE PAS CONFONDRE AVEC LA DOTATION D'UNE CLASSE (voir DefinitionClasse.equipement_de_depart) :
## elle est donnée `sellable = false` mais RESTE jetable. C'est la règle de l'auteur — « on doit
## pouvoir jeter les objets non-vendables, mais uniquement les non-quête » — et sans elle le sac se
## remplirait de pièces dont on ne peut plus rien faire.
func peut_etre_jete() -> bool:
	return droppable


## Pourquoi cet objet ne se jette pas — la phrase que lit le joueur (vide s'il se jette).
func raison_de_ne_pas_etre_jete() -> String:
	if peut_etre_jete():
		return ""
	return "%s est un objet de quête : on ne s'en défait pas." % get_nom_affiche()

# --- INVENTAIRE & ÉQUIPEMENT ---
@export_group("Inventaire et Équipement")
@export var empilable: bool = false
@export var max_pile: int = 1
@export var emplacement: GameConstants.SlotType = GameConstants.SlotType.AUCUN
@export var est_maudit: bool = false # Impossible à retirer sans sort

# --- RESTRICTIONS (Style Old School) ---
@export_group("Restrictions")
@export var stats_requirements: Array[int] = [0,0,0,0,0,0,0] # Min STR,DEX,CON,INT,WIS,LUCK,LVL to use
## Laisser vide ou mettre [ALL] si toutes les classes peuvent l'utiliser
@export var classes_autorisees: Array[GameConstants.Classes] = [GameConstants.Classes.ALL]
## Laisser vide ou mettre [ALL] si tous les alignements sont autorisés
@export var alignements_autorises: Array[GameConstants.Alignements] = [GameConstants.Alignements.ALL]
## Optionnel : restriction par race (ex: Hache réservée aux Nains)
@export var races_autorisees: Array[GameConstants.Races] = [GameConstants.Races.ALL]
## ⭐⭐⭐ LE GROUPE DE CLASSES QUI PEUT PORTER L'OBJET (demande de l'auteur, 7 déc. 2026) : « une restriction
## rapide, sans avoir à taper chaque classe individuellement pour les objets les plus communs ».
## ALL (le défaut) laisse passer tout le monde — donc aucun changement sur les objets existants.
## ⚠️ Il S'AJOUTE aux restrictions ci-dessus (classes, races, alignements, prérequis) : elles doivent toutes
## passer. Les listes de classes de chaque groupe sont un réglage : GameConstants.GROUPES_DE_CLASSES — les six
## groupes croisés (MARTIAL_ARCANE, EXPERT_DIVINE…) s'en déduisent, on ne les règle pas à part.
@export var restriction_groupe: GameConstants.GroupeRestriction = GameConstants.GroupeRestriction.ALL

# --- COMBAT & EFFETS (Dés style D&D : ex 1d8 + 2) ---
@export_group("Combat et Effets")
@export var effet_type: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
@export var effet_value: String = "1d6"
@export var effet_ability: GameConstants.Abilities = GameConstants.Abilities.STRENGTH
@export var duration_type: GameConstants.EffectDuration = GameConstants.EffectDuration.INSTANT
@export var duration_value: String = "1"
@export var portee: int = 1 # 1 = Mêlée, >1 = Distance/Ligne arrière
## État infligé à la cible par une attaque RÉUSSIE avec cet objet (identifiant du catalogue
## Statuts) : épée empoisonnée, morsure venimeuse d'une araignée, coup qui fait saigner.
## Vide = aucun état. Même vocabulaire que FicheCapacite.statut_inflige.
@export var statut_inflige: String = ""
## ⭐⭐ LE NIVEAU D'EFFET DE CET ÉTAT (voir EffetCapacite.formule_effective) : une épée empoisonnée
## peut infliger un venin PLUS FORT qu'une autre, sans qu'on écrive deux états au catalogue. 0 = aucun
## niveau, comme partout.
@export var niveau_effet: int = 0
## ⭐ L'ÉTAT QUE L'OBJET DONNE À QUI LE PORTE, tant qu'il est porté : l'anneau de régénération,
## l'amulette de protection, une armure qui réchauffe. Identifiant du catalogue Statuts, "" = aucun.
##
## C'est le pendant PASSIF de `statut_inflige` : celui-là vise la CIBLE d'un coup, celui-ci le
## PORTEUR, posé à l'équipement et retiré au déséquipement (voir FicheEntite._definir_slot). L'état
## est PERMANENT tant que l'objet est porté : aucune durée à écrire.
@export var statut_porte: String = ""
## LA FORCE de cet état — une formule (« 1d6 »), lue par `DiceUtils.get_value`. Vide = la valeur du
## catalogue de l'état. Même vocabulaire que `effet_value`, qui annonce déjà la force d'un état infligé
## par une arme : une régénération de 2 par tour et une de 1d6 ne sont qu'une formule différente.
@export var statut_porte_valeur: String = ""
## Propriétés spéciales de l'arme (versatile, finesse...). Vide pour une arme normale.
## Rien à coder ici : les règles sont dans FicheEntite, ce tableau ne fait que déclarer.
@export var proprietes: Array[GameConstants.ProprieteArme] = []
## ⭐ L'ARME FRAPPE TOUT UN GROUPE (le bit `W_MULTITARGET` du classeur — SpecificFunctions.bas:52 —
## de sa colonne « BitField ») : le boomerang et les sept « slashers », les trois « pulse » à deux
## mains. Une attaque avec elle tombe sur TOUS les adversaires encore debout du groupe visé, au lieu
## du seul premier — et c'est ce qui fait qu'un boomerang peut nettoyer une bande de cinq
## créatures (voir combat.gd, « Multi attack » dans le classeur).
##
## ⚠️ Faux pour les armes ordinaires, et pour les armes à deux mains : être à deux mains ne dit rien
## de ce qu'on touche. Rien à déclarer sur la FICHE pour les dégâts naturels d'un monstre : une
## attaque de base qui doit tomber sur un groupe se déclare par la `cible` de sa CAPACITÉ.
@export var attaque_le_groupe: bool = false

# --- MODIFICATEURS DE STATISTIQUES ---
@export_group("Bonus passifs (Une fois équipé)")
@export var bonus_classe_armure: int = 0 # CA (Positif ou négatif selon ton système)
## ⭐⭐⭐ LA PÉNALITÉ D'ARMURE (demande de l'auteur, 7 déc. 2026) : « cette valeur se retranche aux tests de
## compétence utilisant la dextérité (acrobaties, discrétion, crochetage/désamorçage) ». C'est un MALUS que
## l'objet inflige à qui le PORTE — 0 (le défaut) ne change donc rien aux objets existants.
## Elle est soustraite en UN SEUL endroit (FicheEntite.get_bonus_competence), par lequel passent les tests de
## compétence des deux systèmes, la fouille, les serrures et les pièges : une armure encombrante gêne partout.
@export var penalite_armure: int = 0
## ⭐ LA DEXTÉRITÉ MAXIMALE (d20 seulement) : ce que cette pièce laisse passer du bonus de Dextérité
## dans la CA. -1 = aucune limite (le défaut), 0 = la Dextérité ne compte plus du tout pour la
## défense — c'est le cas des armures les plus lourdes. La valeur est le MODIFICATEUR autorisé, pas
## la caractéristique : « Dextérité max +2 ».
##
## ⚠️ Elle ne touche JAMAIS la caractéristique : un personnage en armure lourde garde sa Dextérité
## pour ses jets de sauvegarde, ses compétences et son initiative. C'est sa CA qui n'en profite plus,
## et c'est la pièce la PLUS restrictive qui l'emporte (voir FicheEntite.get_plafond_de_dexterite).
@export var max_dexterity_bonus: int = -1
@export var bonus_attaque: int = 0
## ⭐ LE BONUS AUX JETS D'ATTAQUE DES SORTS (d20) : la baguette, le focaliseur, la main sûre du mage.
## Il n'aide QUE les sorts qui demandent un jet de touche — voir FicheCapacite.is_spell_attack et
## get_attaque_de_sort — et JAMAIS un coup d'épée, exactement comme `bonus_attaque` n'aide pas les
## sorts : chaque bonus a son domaine, et c'est ce qui permet d'écrire « +1 aux attaques de sort »
## sans rendre l'épée meilleure.
@export var spell_attack_bonus: int = 0
## ⭐ LE BONUS AUX DÉGÂTS (d20) : l'arme magique qui frappe plus fort, l'anneau qui rend les coups
## plus lourds. Il s'ajoute à TOUT ce que le porteur inflige — ses coups comme ses sorts — parce
## qu'il n'est lu qu'au moment où les dégâts partent (voir FicheEntite.bonus_degats). « +2 » sur une
## dague vaut donc aussi pour la boule de feu du même personnage.
@export var bonus_degats: int = 0
@export var bonus_force: int = 0
@export var bonus_dexterite: int = 0
@export var bonus_constitution: int = 0
@export var bonus_intelligence: int = 0
@export var bonus_sagesse: int = 0
@export var bonus_chance: int = 0
## Le d100 lit l'Agilité (toucher, esquive) et le Mental (défense magique) ; les deux
## dernières sont des réserves, comme sur les fiches.
@export var bonus_agilite: int = 0
@export var bonus_mental: int = 0
@export var bonus_stat_9: int = 0
@export var bonus_stat_10: int = 0
@export var bonus_vigueur: int = 0
@export var bonus_reflexe: int = 0
@export var bonus_volonte: int = 0
@export var bonus_mr: int = 0
## Pénétration de sorts (le « SP » du d20) : ce que l'objet apporte pour percer la RM d'un
## défenseur. C'est la même famille que bonus_mr, en face.
@export var bonus_penetration_sorts: int = 0
## ⭐ LA DISSIMULATION apportée par la pièce : le pourcentage de chances qu'une attaque rate AVANT
## son jet de touche (voir FicheEntite.dissimulation et ReglesCombat.dissimule) — la cape qui
## déplace l'image, l'anneau qui brouille la silhouette. C'est le pendant OFFENSIF de bonus_mr, et
## un pourcentage comme lui : 20, 50…
@export var bonus_dissimulation: int = 0
## Les quatre statistiques DÉRIVÉES du d100 (voir GameConstants.STATS_DERIVEES_D100) : un objet
## peut renforcer l'Attaque sans toucher à la Force (c'est le « E-Att » du classeur, distinct de
## son « E-For »). E-Def s'écrit dans `bonus_classe_armure` — c'est le même genre de bonus, et
## son libellé le dit déjà (« CA (positif ou négatif selon ton système) »).
@export var bonus_magie: int = 0
@export var bonus_mdf: int = 0
## ⭐ FORME DES DEUX (`bonus_resistances` ET `bonus_reductions`) : `{ GameConstants.TypeDegats: int }`
##    • CLÉ — un type de dégâts de l'énuméré, écrit par son NOM dans l'inspecteur (FEU, FROID,
##      PERFORANT, NECROTIQUE…). Une seule clé par type qui compte.
##    • VALEUR — un int : pour `bonus_resistances` un POUR CENTAGE, qui s'AJOUTE à la résistance de
##      la fiche (100 = immunité, au-delà = absorption) ; pour `bonus_reductions` une RÉDUCTION
##      FIXE, en points retirés à chaque coup.
##    • Exemple : `{ GameConstants.TypeDegats.FEU: 20 }`
@export var bonus_resistances: Dictionary = {}
## Il n'y a pas de « bonus d'absorption » : un objet qui absorbe un élément porte une
## RÉSISTANCE supérieure à 100 % (absorber la moitié du feu, c'est 150 % de résistance).
@export var bonus_reductions: Dictionary = {}

## ⭐⭐ CE QUE CETTE PIÈCE FAIT QUAND UNE AUTRE SOURCE TOUCHE LA MÊME VALEUR (décision de l'auteur).
##
## Une pièce est CUMULABLE par défaut : deux anneaux de protection +1 donnent bien +2, et c'est le
## cas normal du jeu — « en général les objets s'additionnent ».
##
## La DÉCOCHER pour un cas particulier : la pièce concourt alors pour la SEULE place d'une valeur,
## exactement comme un état. C'est la règle des objets de protection qui ne se cumulent jamais entre
## eux (deux anneaux du même type, la cape et l'anneau de protection). La plus forte compte, et le
## dernier posé l'emporte quand les valeurs s'opposent — voir FicheEntite._gagnant_des_non_cumulables.
##
## ⚠️ Décochée, elle ne s'AJOUTE plus à ce que les autres donnent : elle PREND la place.
@export var cumulable: bool = true

# --- LIEN AVEC TES CAPACITÉS ---
@export_group("Capacités liées")
## Sort lancé lors de l'utilisation (ex: Parchemin, Potion, Bâton)
@export var capacite_utilisation: Array[FicheCapacite] = []
@export var charges_max: int = 0 # 0 = infini ou consommable unique
@export var detruire_si_vide: bool = false
## ⭐⭐⭐ LES SORTS QU'UN OBJET PEUT AJOUTER À UN GRIMOIRE (demande de l'auteur, 9 déc. 2026) : le parchemin
## qu'on recopie, la tablette qu'on déchiffre. C'est l'usage d'ÉTUDE de l'objet, à ne pas confondre avec
## `capacite_utilisation` (l'objet qu'on LANCE) : ce sort-ci n'entre au grimoire que par un JET, et seule une
## classe qui a le droit d'enrichir son grimoire peut y prétendre (voir
## DefinitionClasse.peut_enrichir_son_grimoire et Parchemins).
##
## ⚠️ VIDE (le défaut) = cet objet n'apprend rien à personne : les objets ordinaires n'ont rien à écrire.
@export var sorts_recopiables: Array[FicheCapacite] = []
## ⭐⭐ CET OBJET A-T-IL UNE UTILISATION ALTERNATIVE (même demande) : on peut soit s'en servir, soit en
## RECOPIER le sort dans son grimoire. Faux (le défaut) = l'objet se contente de son usage ordinaire.
@export var utilisable_en_parchemin: bool = false
## LE DD DE CETTE UTILISATION ALTERNATIVE (la recopie, et le lancer d'un sort qu'on ne maîtrise pas) : le
## seuil qu'un jet de la caractéristique d'incantation du personnage doit atteindre.
## ⚠️ 0 (le défaut) = « je ne dis rien » : aucune difficulté, donc un jet qui réussit toujours.
@export var difficulte_parchemin: int = 0


## Cet objet peut-il servir de PARCHEMIN — c'est-à-dire receler un sort à recopier ? ⚠️ LE DRAPEAU ET LA
## LISTE, tous les deux : une case cochée sur un objet qui n'emporte aucun sort ne proposerait rien.
func est_parchemin() -> bool:
	return utilisable_en_parchemin and not sorts_recopiables.is_empty()


## Le DD de l'usage alternatif, jamais négatif. ⚠️ 0 veut dire « aucune difficulté » (voir Parchemins) : il
## ne se confond donc pas avec un DD réel, comme le `dd_identification` ci-dessus.
func difficulte_de_parchemin() -> int:
	return maxi(0, difficulte_parchemin)
##Capacités statiques
@export var capacites_octroyees: Array[FicheCapacite] = []
## ⭐ LES POUVOIRS QUI SE DÉCLENCHENT QUAND CET OBJET TOUCHE (la colonne « OnHit » du classeur, et
## ses six armes : StunShotgun, GenocyClaw, DefeatAxe, DreamRod, ShadowBlade, Elsydeon). Ils ne se
## LANCENT pas, ils partent d'eux-mêmes au premier coup qui porte — c'est pourquoi ils vivent à part
## de capacites_octroyees, qui, elle, donne des sorts qu'on choisit de lancer.
@export var capacites_sur_touche: Array[FicheCapacite] = []
## ⭐⭐⭐ LES POUVOIRS QUI SE DÉCLENCHENT QUAND CET OBJET EST ATTEINT (demande de l'auteur, 7 déc. 2026) : le
## pendant de `capacites_sur_touche`, mais dans l'autre sens — « quand JE suis touché », et non plus « quand
## cet objet touche ».
##
## ⚠️ DEUX MOMENTS, DEUX LISTES, parce que ce sont deux choses différentes :
##   • capacites_quand_touche : le porteur est TOUCHÉ par une ATTAQUE. ⭐ Auteur : « touché veut dire touché
##     même avec 0 dégâts » — un coup qui PORTE déclenche, même s'il ne retire rien.
##   • capacites_quand_cible  : le porteur est CIBLÉ par une CAPACITÉ d'un ennemi. ⭐ Auteur : « pour une
##     capacité ciblé serait le bon terme ». C'est le fait d'être visé qui compte, pas ce qu'on en subit.
##
## ⭐⭐⭐ LA SOURCE DE LA RIPOSTE EST LE PERSONNAGE, PAS L'OBJET (auteur : « même si c'est depuis un objet c'est
## lui la source de la riposte ») : ce sont donc SON niveau, SA caractéristique d'incantation et SON DD qui
## s'appliquent, et la réaction se paie sur SES réserves — comme s'il lançait le pouvoir lui-même.
## ⚠️ Elles ne se LANCENT pas : elles partent d'elles-mêmes, sur un ENNEMI seulement, et JAMAIS sur une autre
## riposte (voir Scenes/Battle/combat.gd, _declencher_ripostes). Sans agresseur — un piège, un effet de
## terrain, un mort — RIEN ne part.
## ⚠️⚠️ LE RÉGIME (à volonté, une fois par combat, une fois par jour) NE SE RÈGLE PAS ICI : il vient du COÛT
## DE LA CAPACITÉ elle-même (FicheCapacite.cost : ATWILL / ENCOUNTER / DAILY), celle que tu édites déjà dans
## cet objet. Le verrou est le même que pour un sort qu'on choisit : FicheEntite.peut_lancer / payer_cout.
@export var capacites_quand_touche: Array[FicheCapacite] = []
@export var capacites_quand_cible: Array[FicheCapacite] = []

# --- LES POUVOIRS OCTROYÉS ET LEURS CHARGES ---
## ⭐ CHARGES, RECHARGE ET CASSE DES POUVOIRS OCTROYÉS. Ces trois tableaux sont PARALLÈLES à
## capacites_octroyees : le même index parle du même pouvoir, puisqu'un objet peut porter plusieurs
## pouvoirs aux régimes différents (l'un à volonté, l'autre à trois charges qui reviennent chaque
## jour, un troisième qui finit par casser son objet).
##
##   power_charges[index]             : -1 = À VOLONTÉ, sinon le nombre d'usages restants.
##   power_daily_recharge[index]      : une formule de get_value (« 1d3+1 ») ajoutée aux charges à
##                                      chaque nouveau jour.
##   power_break_chance_on_use[index] : le pourcentage de chance que l'objet CASSE à cet usage.
##
## Un tableau plus court que capacites_octroyees n'est pas une erreur : l'index manquant vaut « à
## volonté, sans recharge ni casse ».
@export var power_charges: Array[int] = []
@export var power_daily_recharge: Array[String] = []
@export var power_break_chance_on_use: Array[int] = []

# --- FONCTIONS UTILITAIRES ---

## Retourne le nom affiché selon si l'objet est identifié ou non
func get_nom_affiche() -> String:
	return nom if est_identifie else nom_non_identifie


## Copie possédable de l'objet, avec ses propres dictionnaires et tableaux.
## Un objet chargé depuis un .tres est un MODÈLE : si deux personnages le reçoivent
## tel quel, ils pointent vers la même Resource, et modifier l'exemplaire de l'un
## modifie celui de l'autre. Tout exemplaire possédé doit donc être une copie
## (voir FicheEntite.rendre_objets_uniques, appelé au chargement d'une fiche).
func creer_copie() -> FicheItem:
	var copie: FicheItem = duplicate() as FicheItem
	copie.proprietes = proprietes.duplicate()
	copie.stats_requirements = stats_requirements.duplicate()
	copie.classes_autorisees = classes_autorisees.duplicate()
	copie.alignements_autorises = alignements_autorises.duplicate()
	copie.races_autorisees = races_autorisees.duplicate()
	copie.bonus_resistances = bonus_resistances.duplicate()
	copie.bonus_reductions = bonus_reductions.duplicate()
	copie.capacite_utilisation = capacite_utilisation.duplicate()
	copie.capacites_octroyees = capacites_octroyees.duplicate()
	copie.capacites_sur_touche = capacites_sur_touche.duplicate()
	copie.capacites_quand_touche = capacites_quand_touche.duplicate()
	copie.capacites_quand_cible = capacites_quand_cible.duplicate()
	copie.power_charges = power_charges.duplicate()
	copie.power_daily_recharge = power_daily_recharge.duplicate()
	copie.power_break_chance_on_use = power_break_chance_on_use.duplicate()
	return copie

## Vrai si l'objet possède la propriété donnée
func possede_propriete(propriete: GameConstants.ProprieteArme) -> bool:
	return propriete in proprietes

## Utilisable à une ou deux mains : la prise change les dégâts (voir FicheEntite)
func est_versatile() -> bool:
	return possede_propriete(GameConstants.ProprieteArme.VERSATILE)

## Utilise le meilleur modificateur entre Force et Dextérité
func est_finesse() -> bool:
	return possede_propriete(GameConstants.ProprieteArme.FINESSE)

## Propriétés mises en forme pour l'affichage (ex: "Versatile, Finesse")
func get_nom_proprietes() -> String:
	var noms := PackedStringArray()
	for propriete in proprietes:
		noms.append(GameConstants.get_nom_propriete(propriete))
	return ", ".join(noms)

## Vrai si l'objet s'utilise comme une arme (dégâts + caractéristique associée)
func est_une_arme() -> bool:
	return type == GameConstants.TypeItem.ARME


## ⭐ VRAI SI L'OBJET DISPARAÎT EN SERVANT : c'est son TYPE qui le dit. Un consommable — la potion,
## la dynamite, l'antidote — s'épuise à l'usage, et c'est la SEULE façon de le consommer.
##
## ⚠️ Ce n'est PAS `charges_max` qui décide : la colonne « Charges » du classeur vaut 0 sur ses
## vingt-deux pouvoirs d'usage (voir Docs/VBA/items_vers_tres.gd), et `charges_max` ne parle que des
## pouvoirs OCTROYÉS par un objet porté (la baguette à trois charges).
func est_consommable() -> bool:
	return type == GameConstants.TypeItem.CONSOMMABLE


## ⭐ VRAI SI CET OBJET PEUT SE PORTER À CET EMPLACEMENT — la seule règle qui le dise, et c'est pour
## ça qu'elle vit ici plutôt que dans un écran : l'atelier de l'arène, la fiche et le sac doivent tous
## répondre la même chose.
##
## ⚠️ Le classeur ne connaît QU'UN emplacement de main : une arme à une main se déclare « MAIN_D ».
## Elle peut pourtant se porter dans la GAUCHE — c'est ainsi qu'un héros se bat avec deux armes (Chaz,
## Gryz et Rika du roster) — et c'est cette règle-ci qui l'autorise, `equiper_item` la respectant
## ensuite. « DEUX_MAINS » n'est pas une main : c'est une FAÇON de tenir une arme, et elle occupe la
## droite.
##
## ⭐ ET ÇA DÉPEND DU SYSTÈME, parce que les deux ne font pas la même chose d'une deuxième arme :
##   • d20 : la gauche frappe EN PLUS, mais seulement avec une arme LÉGÈRE (ProprieteArme.LEGERE) —
##     une rapière ou une épée longue ne se manient pas à la gauche ;
##   • d100 : une deuxième arme ajoute à l'ATTAQUE (donc aux dégâts), sans coup supplémentaire : elle
##     n'a donc pas à être légère, et toutes les armes à une main conviennent.
func peut_aller_dans(slot: GameConstants.SlotType) -> bool:
	if emplacement == slot:
		return true
	if slot == GameConstants.SlotType.MAIN_D and emplacement == GameConstants.SlotType.DEUX_MAINS:
		return true
	if slot == GameConstants.SlotType.MAIN_G and emplacement == GameConstants.SlotType.MAIN_D:
		if not est_une_arme():
			return false
		if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
			return true
		return possede_propriete(GameConstants.ProprieteArme.LEGERE)
	# ⭐⭐ UN ANNEAU SE PORTE AUX DEUX DOIGTS, pour la même raison que l'arme à une main se porte aux deux
	# mains : aucun des deux jeux n'a plus d'un emplacement d'anneau. Le classeur écrit « ITEM_RING » et le
	# mappe sur ANNEAU_G, l'import du compendium fait pareil (le code « RG »), et le catalogue du d100, lui,
	# est écrit en ANNEAU_D — si bien qu'un personnage ne pouvait porter QU'UN anneau, et que ceux du
	# catalogue refusaient même la gauche (défaut signalé par l'auteur : « les objets anneau sont de type
	# ANNEAU_D uniquement du coup on ne peut les équiper que dans un slot et pas dans le slot anneau_G »).
	# ⚠️ Les deux doigts sont INTERCHANGEABLES, et rien n'y décide comme pour les mains : un anneau ne
	# frappe pas, il n'y a pas de main « forte » ni de propriété LÉGÈRE à exiger. C'est le même objet des
	# deux côtés.
	if slot == GameConstants.SlotType.ANNEAU_D and emplacement == GameConstants.SlotType.ANNEAU_G:
		return true
	if slot == GameConstants.SlotType.ANNEAU_G and emplacement == GameConstants.SlotType.ANNEAU_D:
		return true
	return false

## Ligne de dégâts d'une arme : "1d8 + FOR (finesse)". Vide si l'objet n'est pas une arme — et
## vide AUSSI dans un jeu du d100 : son système ne lance aucun dé pour frapper, il compare
## l'Attaque à la Défense (le classeur ne donne d'ailleurs aucun dé à ses armes, d'où l'«
## effet_value = 0 » des imports). Afficher « 0 + FOR » ferait croire à une arme inerte.
func get_degats_texte() -> String:
	if not est_une_arme():
		return ""
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		return ""
	var texte := effet_value
	var abrege := GameConstants.get_abrege_caracteristique(effet_ability)
	if not abrege.is_empty():
		texte += " + " + abrege
	if est_finesse():
		texte += " (finesse)"
	return texte

## Résumé des modificateurs passifs, prêt à afficher (ex: "CA +1, FOR +2, Rés. Feu +20").
##
## ⚠️ Les deux premiers libellés dépendent du SYSTÈME : « CA » en d20, « Déf » en d100 (c'est le
## même champ, bonus_classe_armure) et « Attaque » / « Att ». Voir GameConstants.
func get_bonus_texte() -> String:
	var morceaux := PackedStringArray()
	_ajouter_modificateur(morceaux, GameConstants.get_nom_defense(), bonus_classe_armure)
	# ⭐ La DEXTÉRITÉ MAXIMALE, quand elle est déclarée : c'est la seule ligne qui ne donne rien —
	# elle LIMITE. -1 (le défaut) veut dire « aucune limite » et ne s'écrit donc pas.
	if max_dexterity_bonus >= 0:
		morceaux.append("Dextérité max : +%d" % max_dexterity_bonus)
	_ajouter_modificateur(morceaux, GameConstants.get_nom_attaque(), bonus_attaque)
	_ajouter_modificateur(morceaux, "Att. sorts", spell_attack_bonus)
	_ajouter_modificateur(morceaux, "Dégâts", bonus_degats)
	_ajouter_modificateur(morceaux, "FOR", bonus_force)
	_ajouter_modificateur(morceaux, "DEX", bonus_dexterite)
	_ajouter_modificateur(morceaux, "CON", bonus_constitution)
	_ajouter_modificateur(morceaux, "INT", bonus_intelligence)
	_ajouter_modificateur(morceaux, "SAG", bonus_sagesse)
	_ajouter_modificateur(morceaux, "CHA", bonus_chance)
	_ajouter_modificateur(morceaux, "AGI", bonus_agilite)
	_ajouter_modificateur(morceaux, "MEN", bonus_mental)
	_ajouter_modificateur(morceaux, "S9", bonus_stat_9)
	_ajouter_modificateur(morceaux, "S10", bonus_stat_10)
	_ajouter_modificateur(morceaux, "VIG", bonus_vigueur)
	_ajouter_modificateur(morceaux, "REF", bonus_reflexe)
	_ajouter_modificateur(morceaux, "VOL", bonus_volonte)
	_ajouter_modificateur(morceaux, "RM", bonus_mr)
	_ajouter_modificateur(morceaux, "DIS", bonus_dissimulation)
	_ajouter_modificateur(morceaux, "MAG", bonus_magie)
	_ajouter_modificateur(morceaux, "MDF", bonus_mdf)
	for type_degat in bonus_resistances:
		_ajouter_modificateur(morceaux, "Rés. " + GameConstants.get_nom_type_degats(type_degat), bonus_resistances[type_degat])
	for type_degat in bonus_reductions:
		_ajouter_modificateur(morceaux, "Réd. " + GameConstants.get_nom_type_degats(type_degat), bonus_reductions[type_degat])
	# ⭐ L'ÉTAT QUE L'OBJET DONNE À QUI LE PORTE (voir statut_porte) : il s'annonce comme les autres
	# lignes, mais sans signe — ce n'est pas un bonus chiffré, c'est un état qui agit tout seul.
	if not statut_porte.is_empty():
		var force := statut_porte_valeur.strip_edges()
		morceaux.append("%s%s" % [
			Statuts.get_nom(statut_porte), "" if force.is_empty() else " " + force,
		])
	return ", ".join(morceaux)


func _ajouter_modificateur(morceaux: PackedStringArray, libelle: String, valeur: int) -> void:
	if valeur != 0:
		morceaux.append("%s %s" % [libelle, GameConstants.formater_modificateur(valeur)])


## ⭐⭐⭐ LES CLASSES QUI PEUVENT PORTER CET OBJET, GROUPE COMPRIS (demande de l'auteur, 7 déc. 2026).
##   • groupe ALL (le défaut) ⇒ la liste écrite, telle quelle (ou ALL = tout le monde) ;
##   • sinon ⇒ l'INTERSECTION : la classe doit être DANS le groupe ET dans la liste écrite. Les deux
##     restrictions s'AJOUTENT, jamais l'une à la place de l'autre.
func get_classes_autorisees_effectives() -> Array[GameConstants.Classes]:
	if restriction_groupe == GameConstants.GroupeRestriction.ALL:
		return classes_autorisees.duplicate()
	var effectives: Array[GameConstants.Classes] = []
	for classe in GameConstants.get_classes_du_groupe(restriction_groupe):
		var id_classe := classe as GameConstants.Classes
		if classes_autorisees.is_empty() \
				or GameConstants.Classes.ALL in classes_autorisees \
				or classes_autorisees.has(id_classe):
			effectives.append(id_classe)
	return effectives


## ⭐⭐⭐ CE PERSONNAGE PEUT-IL PORTER CET OBJET ? La question est posée ICI, pour tous les chemins : le GROUPE
## de classes, la classe, la race, l'alignement, puis les prérequis de caractéristiques.
## ⚠️ Rend "" quand c'est PERMIS, sinon la RAISON en une phrase — la convention du projet pour un geste
## interdit (voir GameState.raison_de_ne_pas_retirer : « vide = le geste est permis ; sinon, la phrase à
## montrer au joueur »).
func raison_de_ne_pas_porter(entite: FicheEntite) -> String:
	if entite == null:
		return "Personnage inconnu."
	if not GameConstants.groupe_autorise_classe(restriction_groupe, entite.classe):
		return "%s est réservé aux %s — %s n'en fait pas partie." % [
			get_nom_affiche(), GameConstants.get_nom_groupe(restriction_groupe).to_lower(), entite.nom
		]
	if not classes_autorisees.is_empty() and not (GameConstants.Classes.ALL in classes_autorisees):
		if not classes_autorisees.has(entite.classe):
			return "%s est réservé à certaines classes — %s n'en fait pas partie." % [
				get_nom_affiche(), entite.nom
			]
	if not races_autorisees.is_empty() and not (GameConstants.Races.ALL in races_autorisees):
		if not races_autorisees.has(entite.race):
			return "%s est réservé à certaines races — %s n'en fait pas partie." % [
				get_nom_affiche(), entite.nom
			]
	if not alignements_autorises.is_empty() and not (GameConstants.Alignements.ALL in alignements_autorises):
		if not alignements_autorises.has(entite.alignement):
			return "%s est réservé à certains alignements — %s n'en fait pas partie." % [
				get_nom_affiche(), entite.nom
			]
	var manque := _premier_pre_requis_manquant(entite)
	if not manque.is_empty():
		return "%s demande %s." % [get_nom_affiche(), manque]
	return ""


## ⚠️ Les PRÉREQUIS se lisent dans l'ordre du champ `stats_requirements` : FOR, DEX, CON, INT, SAG, CHANCE,
## puis NIVEAU (voir son commentaire). Le premier qui manque est nommé — un seul, parce que c'est celui qu'il
## faut d'abord aller chercher.
## ⚠️ LE NIVEAU (7e case) N'EST PAS ENCORE VÉRIFIÉ : la fiche ne porte pas de niveau lisible à cet endroit
## (la progression est portée par la classe, voir DefinitionsPersonnage) — à brancher le jour où elle l'expose.
func _premier_pre_requis_manquant(entite: FicheEntite) -> String:
	var cles := ["force", "dexterite", "constitution", "intelligence", "sagesse", "chance"]
	for index in range(mini(cles.size(), stats_requirements.size())):
		var minimum := int(stats_requirements[index])
		if minimum <= 0:
			continue
		var valeur := entite.get_stat_totale(str(cles[index]))
		if valeur < minimum:
			return "%d en %s (il a %d)" % [
				minimum, GameConstants.get_nom_caracteristique(str(cles[index])), valeur
			]
	return ""


## ⭐ LA PÉNALITÉ D'ARMURE, mise en forme pour une info-bulle (« Pénalité d'armure −2 »). Vide à zéro — un
## objet qui ne gêne personne ne dit rien, comme partout ici.
func get_penalite_texte() -> String:
	if penalite_armure == 0:
		return ""
	return "Pénalité d'armure %s" % GameConstants.formater_modificateur(-abs(penalite_armure))


## Conditions d'utilisation mises en forme (classes, races, alignements, prérequis).
## Vide si l'objet n'a aucune restriction.
func get_restrictions_texte() -> String:
	var morceaux := PackedStringArray()

	# ⭐ LE GROUPE D'ABORD (demande de l'auteur) : c'est la restriction la plus courte à lire, et celle qu'un
	# objet du commerce écrit en un mot.
	if restriction_groupe != GameConstants.GroupeRestriction.ALL:
		morceaux.append(GameConstants.get_nom_groupe(restriction_groupe))
	if not classes_autorisees.is_empty() and not (GameConstants.Classes.ALL in classes_autorisees):
		var noms := PackedStringArray()
		for classe in classes_autorisees:
			noms.append(GameConstants.get_nom_classe(classe))
		morceaux.append("Classes : " + ", ".join(noms))

	if not races_autorisees.is_empty() and not (GameConstants.Races.ALL in races_autorisees):
		var noms := PackedStringArray()
		for race in races_autorisees:
			noms.append(GameConstants.get_nom_race(race))
		morceaux.append("Races : " + ", ".join(noms))

	if not alignements_autorises.is_empty() and not (GameConstants.Alignements.ALL in alignements_autorises):
		var noms := PackedStringArray()
		for alignement in alignements_autorises:
			noms.append(GameConstants.get_nom_alignement(alignement))
		morceaux.append("Alignements : " + ", ".join(noms))

	# stats_requirements = [STR, DEX, CON, INT, SAG, CHA, NIVEAU]
	var noms_prerequis := ["FOR", "DEX", "CON", "INT", "SAG", "CHA", "Niv."]
	for i in range(mini(stats_requirements.size(), noms_prerequis.size())):
		if stats_requirements[i] > 0:
			morceaux.append("%s %d min." % [noms_prerequis[i], stats_requirements[i]])

	return "   ".join(morceaux)

## Simule le jet de dés de l'objet (ex: dégâts d'une épée ou soin d'une potion)
func lancer_effet() -> int:
	var total = DiceUtils.get_value(effet_value)
	return total

## Vérifie si une entité a le droit d'équiper/utiliser l'objet
func peut_etre_utilise_par(
	classe_entite: GameConstants.Classes, 
	alignement_entite: GameConstants.Alignements,
	race_entite: GameConstants.Races = GameConstants.Races.ALL
) -> bool:
	
	# 1. Vérification de la Classe
	if not classes_autorisees.is_empty() and not (GameConstants.Classes.ALL in classes_autorisees):
		if not (classe_entite in classes_autorisees):
			return false
			
	# 2. Vérification de l'Alignement
	if not alignements_autorises.is_empty() and not (GameConstants.Alignements.ALL in alignements_autorises):
		if not (alignement_entite in alignements_autorises):
			return false
			
	# 3. Vérification de la Race (optionnelle grâce à la valeur par défaut)
	if not races_autorisees.is_empty() and not (GameConstants.Races.ALL in races_autorisees):
		if not (race_entite in races_autorisees):
			return false
			
	return true
