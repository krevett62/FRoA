@tool
class_name FicheItem
extends Resource


## ⭐⭐⭐⭐⭐ LES MENUS QUE CETTE FICHE PROPOSE À L'ÉDITEUR, CALCULÉS DEPUIS LEUR CATALOGUE (25 déc. 2026).
##
## ⚠️⚠️ ELLE EST `@tool` POUR CELA, ET RIEN D'AUTRE : l'inspecteur de Godot ne construit pas d'instance d'un script qui
## ne l'est pas, donc il n'appellerait jamais cette fonction — et sans elle, les trois champs ci-dessous n'auraient AUCUN
## menu, leurs listes n'étant plus recopiées. ⭐ L'auteur a mesuré que ça marche (« Le @tool fonctionne! »), après
## l'essai fait sur `EffetCapacite`, et a demandé de généraliser.
##
## ⭐ LES CHAMPS ET LEURS CATALOGUES ICI : les TYPES d'un bonus de sauvegarde ou de CA contre les effets (les mots du
## moteur PLUS les états écrits, réunis par `Statuts.get_vocabulaire_du_bonus_de_sauvegarde`), les TYPES D'ENTITÉ des
## quatre bonus « contre type » (`GameConstants.NOMS_TYPES_ENTITES`), les FAMILLES D'ARMES du d20 (`CATEGORIES_D20`) et
## la CATÉGORIE DU TRIANGLE SRPG (`CATEGORIES_SRPG`). Voir `MenusDeLInspecteur`.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		# ⚠️⚠️ LE BONUS CONDITIONNEL EST UN DICTIONNAIRE, DONC SON MENU EST CELUI DE SES CLÉS (25 déc. 2026) : c'est
		# `MenusDeLInspecteur` qui écrit le `hint_string` d'un dictionnaire (« 4/2:mots;2: »), et la clé `tout` en fait
		# partie comme les autres mots.
		"bonus_sauvegarde_contre", "bonus_classe_armure_contre":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_du_bonus_de_sauvegarde())
		# ⭐⭐⭐⭐⭐ LES QUATRE BONUS « CONTRE TYPE D'ENTITÉ » (13 janv. 2027) : leurs clés sont les valeurs de
		# `GameConstants.TypeEntite`, proposées par leur NOM français avec leur rang (`NOMS_TYPES_ENTITES`).
		"bonus_sauvegarde_contre_type", "bonus_classe_armure_contre_type", \
				"bonus_attaque_contre_type", "bonus_degats_contre_type":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.NOMS_TYPES_ENTITES.values())
		"d20_categories":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_D20)
		"srpg_categorie":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_SRPG)
		# ⚠️⚠️ LES DEUX CHAMPS D'ÉTAT PARLENT LE VOCABULAIRE DES ÉTATS, PAS CELUI DES TYPES (25 déc. 2026) : des
		# identifiants de `Statuts` (« poison », « sleep »), jamais un type de dégâts.
		"statut_inflige":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statut_porte":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# ⭐⭐⭐⭐⭐ LES TYPES DE DÉGÂTS D'UN OBJET, NOMMÉS (25 déc. 2026) : les clés d'une résistance s'écrivent en CHIFFRES
		# dans les fiches (« 3 » est Feu, « 5 » est Acide) et un chiffre faux donne un bonus au mauvais élément, en
		# silence. Le menu lit `GameConstants.get_noms_des_types_de_degats()`, donc l'énuméré lui-même.
		"bonus_resistances", "bonus_reductions":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_types_de_degats())

# --- INFORMATIONS GÉNÉRALES ---
@export_group("Identité")
## L'identifiant de l'objet (le slug) — c'est LUI qui compte ailleurs, pas le nom du fichier.
@export var id: String = ""
## L'icône de l'objet : listes, sac, fiche.
@export var icon: Texture2D
## Le nom de l'objet tel que le joueur le lit une fois l'objet reconnu — sinon, c'est `nom_non_identifie`.
@export var nom: String = "Nouvel Objet"
## Le nom qu'on lit AVANT d'avoir reconnu l'objet (voir `dd_identification` et `est_identifie`).
@export var nom_non_identifie: String = "Objet inconnu"
## L'état de CET exemplaire : faux tant qu'on ne l'a pas reconnu (le parchemin qu'on a déchiffré, la potion qu'on a goûtée). ⚠️ Le DD, lui, est une propriété du MODÈLE : deux épées identiques le portent, mais l'une peut être reconnue et l'autre pas.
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
## Ce que le joueur lit de l'objet une fois reconnu — sinon, c'est `description_non_identifiee`.
@export_multiline var description: String = ""
## ⭐⭐ CE QU'ON LIT DE L'OBJET QUAND ON NE L'A PAS ENCORE RECONNU (demande de l'auteur, 10 déc. 2026) :
## la description d'attente — celle qui décrit ce qu'on a sous les yeux sans dire ce que c'est. C'est le
## pendant de `nom_non_identifie`, qui fait déjà ce travail pour le nom.
## ⚠️ Vide, on retombe sur la description complète (voir get_description_affichee) : une donnée muette ne
## change rien, comme partout.
@export_multiline var description_non_identifiee: String = ""
## Le TYPE d'objet (`GameConstants.TypeItem` : arme, armure, potion…).
@export var type: GameConstants.TypeItem = GameConstants.TypeItem.ARME
## Le prix de base de l'objet, en pièces d'or.
@export var valeur_or: int = 10
## ⭐⭐⭐⭐⭐ LA CATÉGORIE DE CET OBJET (7 janv. 2027 — voir `GameConstants.Rarete`) : la rareté de l'arme, de
## l'armure, de la potion — ce que l'objet EST, indépendamment de qui le porte.
##
## ⚠️⚠️ ELLE SE LIT À DEUX ENDROITS, les deux où l'objet agit EN SON NOM :
##   • LE COUP D'ARME — une arme frappe SANS produire d'effet, et c'est donc elle qui répond de sa catégorie
##     (voir FicheEntite.categorie_de_l_attaque) : une épée d'artefact traverse la résistance au tranchant d'une
##     protection commune ;
##   • SES RÉSISTANCES FIXES (`bonus_resistances`) — c'est SA protection, et c'est sa catégorie qui décide de qui la
##     perce (voir FicheEntite.get_resistance_totale).
## ⚠️ Un pouvoir OCTROYÉ par l'objet (une potion, un bâton) ne la lit pas : ce pouvoir a sa propre capacité, et
## c'est elle qui se prononce (`FicheCapacite.rarete`).
## ⚠️ « AUCUN » (le défaut) veut dire « cette donnée ne se prononce pas » : la rareté n'est PAS obligatoire, et un
## objet qui se tait ne perce rien et n'est percé par rien.
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.AUCUN
## ⭐⭐⭐⭐⭐ LA MATIÈRE DE CET OBJET (10 janv. 2027 — voir `GameConstants.Matiere`) : le SECOND axe, à côté de
## `rarete`, et jamais mélangé avec elle. Une épée ARGENTÉE blesse les lycanthropes et la plupart des diables, une
## arme en ADAMANTINE les golems — même une arme ORDINAIRE, et c'est tout son intérêt : elle n'a besoin d'aucune
## magie pour percer ces protections-là.
## ⚠️ SUR UNE ARME, c'est la matière DU COUP (voir `FicheEntite.get_matiere_de_l_attaque_de_base`). Ce n'est PAS la
## matière de ses propres protections : une résistance fixe (`bonus_resistances`) se perce par la RARETÉ de l'objet,
## car c'est l'ATTAQUANT qui apporte la sienne (voir `FicheEntite.get_resistance_totale`).
## ⚠️ « AUCUNE » (le défaut) veut dire « cet objet ne se prononce pas » : il ne perce alors aucune protection qui
## nomme une matière.
@export var matiere: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## L'objet peut-il SORTIR de l'inventaire ? ⚠️ C'est CE champ qui décide (voir `peut_etre_jete`) : faux = objet de quête, ni jetable, ni vendable, ni lâché par un monstre.
@export var droppable: bool = true
## Peut-on le VENDRE ? Faux = ni vendable ni jetable (voir le commentaire de `peut_etre_jete`) — la dotation d'une classe, elle, est non-vendable mais reste JETABLE.
@export var sellable: bool = true
## Le poids unitaire, pour l'encombrement.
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
## Peut-on en porter plusieurs dans une même case du sac ?
@export var empilable: bool = false
## Combien tiennent dans une pile, quand `empilable` est coché.
@export var max_pile: int = 1
## L'emplacement où l'objet s'équipe (`GameConstants.SlotType` : main droite, torse, anneau…). AUCUN = un objet qu'on ne porte pas, comme une potion.
@export var emplacement: GameConstants.SlotType = GameConstants.SlotType.AUCUN
## Objet MAUDIT : on ne peut plus s'en défaire sans un sort qui lève la malédiction.
@export var est_maudit: bool = false # Impossible à retirer sans sort

# --- RESTRICTIONS (Style Old School) ---
@export_group("Restrictions")
## Les prérequis pour pouvoir l'utiliser, dans l'ordre : Force, Dextérité, Constitution, Intelligence, Sagesse, Chance, puis le NIVEAU. 0 = aucune exigence.
@export var stats_requirements: Array[int] = [0,0,0,0,0,0,0] # Min STR,DEX,CON,INT,WIS,LUCK,LVL to use
## Laisser vide ou mettre [ALL] si toutes les classes peuvent l'utiliser
## ⭐⭐⭐⭐⭐ ⚠️⚠️ CETTE LISTE EST FIXE, ET ELLE LE RESTERA (remarque de l'auteur, 22 déc. 2026 : « certaines classes
## peuvent "débloquer" de nouvelles armes en progressant du coup la restriction actuelle sur les objets ne fonctionnera
## pas pour ça (mais bon c'est secondaire pour le moment juste une remarque pour qu'on oublie pas) »).
##
## ⚠️⚠️ LE PROBLÈME EST QU'ICI ON DÉCRIT LA CLASSE, PAS LE NIVEAU : « un guerrier peut porter une hache » est vrai au
## niveau 1 comme au niveau 20, alors que l'auteur veut dire « un guerrier de niveau 5 DÉBLOQUE la hache ». Une
## restriction qui dépend de la progression ne peut donc pas vivre sur l'objet — le porteur seul connaît son niveau.
##
## ⭐ CE QUI RESTE VRAI, ET QUI NE CHANGERA PAS : cette liste garde les cas SIMPLES (une arme réservée aux lanceurs,
## un objet de quête qu'une seule classe peut tenir). Le jour où une classe débloquera des armes, c'est `DefinitionClasse`
## qui les portera par niveau, et les deux se liront ENSEMBLE. Rien à coder aujourd'hui : la remarque est ici pour que
## personne n'essaie de faire tenir la progression dans cette case.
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
## Le TYPE de dégâts de l'objet (`GameConstants.TypeDegats` : tranchant, feu…).
@export var effet_type: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
## Les DÉGÂTS de l'objet, en dés (« 1d8+2 »), lus par DiceUtils.
@export var effet_value: String = "1d6"
## La caractéristique dont le modificateur s'ajoute aux dégâts (Force par défaut).
@export var effet_ability: GameConstants.Abilities = GameConstants.Abilities.STRENGTH
## La DURÉE de l'effet que l'objet applique (`GameConstants.EffectDuration` : instantané, par tour…).
@export var duration_type: GameConstants.EffectDuration = GameConstants.EffectDuration.INSTANT
## Combien de temps dure cet effet (« 1 » par défaut), en unités de `duration_type`.
@export var duration_value: String = "1"
## La PORTÉE de l'objet, en cases : 1 = mêlée, plus de 1 = arme de jet ou à distance.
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

# --- CATÉGORIE D'ARME (d20) ---
@export_group("Catégorie d'arme (d20)")
## ⭐⭐⭐⭐ LA FAMILLE DE CETTE ARME POUR LE d20 (demande de l'auteur, 25 déc. 2026 : « Pour la catégorie d'arme, crée
## une liste comme pour le SRPG (en la nommant "d20" de la même façon, des string mais provenant d'un array pour éviter
## les erreurs de frappe possibles) »).
##
## C'EST ELLE QU'UNE CLASSE CITERA dans la liste des armes qu'elle MAÎTRISE, et c'est de cette comparaison que viendront
## les trois règles de maîtrise du d20 : en 5e le terme d'édition ne s'ajoute qu'aux armes connues, en 4e l'arme donne
## son bonus de maîtrise à qui la connaît, et en 3e une arme inconnue se manie à −4.
##
## ⚠️ C'EST UNE CHAÎNE, ET ELLE LE RESTE, exactement comme `srpg_categorie` : un vrai `enum` (des entiers) se heurterait
## à la RÈGLE DES ÉNUMÉRÉS de ce projet (« on ajoute à la fin ») — un `.tres` garde la VALEUR de l'énuméré, donc une
## famille insérée au MILIEU re-pointerait en silence toutes les armes déjà réglées. Une chaîne, elle, s'élargit dans
## n'importe quel ordre.
## ⭐⭐ ET L'ÉDITEUR EN FAIT UN MENU DÉROULANT, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : c'est ce qui supprime le
## seul piège de ce vocabulaire, une faute de frappe qui ne casse rien mais fait qu'une arme n'est JAMAIS maîtrisée, en
## silence. ⚠️ La liste vit dans `GameConstants.CATEGORIES_D20` et NULLE PART AILLEURS : la fiche la demande dans son
## `_validate_property` (voir `MenusDeLInspecteur`), et `Tests/test_categories_d_arme.gd` vérifie que les quatre champs
## qui la proposent s'accordent bien avec elle.
## ⚠️ La valeur enregistrée reste la CHAÎNE (rien à migrer), et une famille inattendue reste permise : l'annotation
## n'est qu'une aide à la saisie.
##
## ⚠️⚠️ ELLE N'A RIEN À VOIR AVEC `srpg_categorie` CI-DESSOUS : celle du SRPG décide du triangle des armes et de
## l'ANIMATION jouée, celle-ci de ce qu'une CLASSE SAIT MANIER. Un objet peut légitimement porter les deux, et l'une
## peut être remplie sans l'autre.
##
## ⚠️ LAISSER LA LISTE VIDE (le défaut) TIENT L'ARME HORS DE TOUTE FAMILLE : et c'est un état parfaitement légitime —
## aucune classe ne peut reprocher à un personnage de ne pas connaître une famille que l'arme ne déclare pas, donc une
## arme hors catégorie n'est JAMAIS pénalisée (voir `FicheEntite.maitrise_les_familles_d_une_arme`). C'est ce qui fait
## que le catalogue d'aujourd'hui, où les 357 armes ont la liste vide, ne bouge pas d'un pouce.
##
## ⭐⭐⭐⭐ PLUSIEURS FAMILLES POUR UNE MÊME ARME, ET LE TEST EST UN « OU » (demande de l'auteur, 25 déc. 2026 : « j'ai vu
## que la catégorie dans l'objet ne peut contenir qu'un seul "type" (pas un Array comme sur les classes/effets), mais on
## pourrait très bien en avoir plusieurs (ex "épée", "martiale") avec un test en "or" si tu maitrise l'une des catégories
## à laquelle appartient l'arme : ça permet de créer des groupements génériques »).
##
## Une arme « épée » + « martiale » est donc maniée par qui connaît l'UNE OU L'AUTRE, et c'est tout l'intérêt : un don
## « armes martiales » couvre la hache, l'épée et la masse d'un coup, chacune continuant de porter sa famille précise.
## ⚠️ Un GROUPEMENT (« martiale », « simple », « de guerre »…) s'écrit ici comme n'importe quelle famille et n'a rien de
## spécial : pour le proposer dans le menu, on élargit `GameConstants.CATEGORIES_D20`, et les TROIS autres champs qui la
## proposent (la classe, la race, les effets) suivent TOUT SEULS — leurs menus se calculent depuis elle.
##
## ⭐⭐⭐ LUE DEPUIS LE 25 DÉC. 2026 : `FicheEntite.get_ajustement_de_maitrise_de_l_arme` compare ces familles à celles
## que la CLASSE sait manier (`DefinitionClasse.armes_maitrisees`) et en tire le seul ajustement de l'attaque d'arme —
## la 5e retire son bonus de maîtrise à l'arme inconnue, la 4e ajoute celui de l'arme connue, la 3e donne −4 à
## l'inconnue. Et un BONUS d'effet (`ATTAQUE_CATEGORIE_ARME`, `DEGATS_CATEGORIE_ARME`) se pose dès qu'UNE famille de
## l'arme est dans la sienne (voir `FicheEntite.get_bonus_par_categorie_d_arme`).
@export var d20_categories: Array[String] = []
## ⭐⭐⭐⭐ LE BONUS DE MAÎTRISE DE CETTE ARME EN 4e ÉDITION (règle de l'auteur, 25 déc. 2026 : « 4e — l'arme porte son
## propre bonus de maîtrise (+2 ou +3, un champ à créer sur FicheItem) »).
##
## LA RÈGLE : en 4e, c'est l'ARME qui porte le bonus, pas la classe — certaines armes sont plus faciles à manier que
## leurs cousines, et la « qualité » d'une arme se dit ainsi (+2 pour une arme simple, +3 pour une arme de guerre). Un
## personnage dont la CLASSE connaît la famille de cette arme ajoute ce nombre à son jet d'attaque
## (`FicheEntite.get_ajustement_de_maitrise_de_l_arme`) ; celui qui ne la connaît pas n'en profite pas.
##
## ⚠️ C'EST DE LA DONNÉE, ET RIEN D'AUTRE : zéro partout aujourd'hui (le défaut), donc rien ne bouge tant que l'auteur
## n'écrit pas ses nombres. Et il prévient que les armes de 4e ne sont pas celles des autres éditions — « elles n'ont
## pas forcément les mêmes dégâts de base et existent en diverses qualités » : elles auront donc leur propre dossier de
## ressources, et ce champ est l'un des endroits où cette différence se rangera.
##
## ⚠️ IL NE VAUT QU'EN 4e (voir la lecture) : une arme qui le porte et se retrouve aux mains d'un personnage de 3e ou de
## 5e ne le touche pas — c'est le bonus de MAÎTRISE de la 4e, pas un bonus d'arme universel (celui-là serait un
## `bonus_attaque` comme les autres).
@export var bonus_maitrise_4e: int = 0

# --- TRIANGLE DES ARMES (SRPG) ---
@export_group("Triangle des armes (SRPG)")
## ⭐⭐⭐⭐ LA CATÉGORIE DE CETTE ARME (demande de l'auteur, 22 déc. 2026 : « on va avoir besoin de rajouter les fameuses
## catégories sur les items et capacités pour le "triangle" des armes. Il nous faudra une variable srpg_categorie et deux
## array srpg_effective_vs et srpg_weak_vs (des string dans lesquels je pourrais taper ce que je veux) »).
##
## ⚠️⚠️ C'EST UNE CHAÎNE, ET ELLE LE RESTE (22 déc. 2026). Un vrai `enum` (des entiers) se heurterait à la RÈGLE DES
## ÉNUMÉRÉS DE CE PROJET (« on ajoute à la fin ») : un `.tres` garde la VALEUR de l'énuméré, donc insérer une catégorie
## au MILIEU re-pointerait EN SILENCE tous les objets déjà réglés. Une chaîne, elle, s'élargit dans n'importe quel ordre —
## exactement ce qu'un triangle demande quand il s'enrichit d'armes nouvelles.
##
## ⭐⭐ ET L'ÉDITEUR EN FAIT UN MENU DÉROULANT, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : c'est ce qui supprime le
## seul piège de ce vocabulaire — une faute de frappe ne casse rien, elle fait que l'avantage ne se déclenche JAMAIS, en
## silence. ⚠️ La liste vit dans `GameConstants.CATEGORIES_SRPG` et NULLE PART AILLEURS : la fiche la demande dans son
## `_validate_property` (voir `MenusDeLInspecteur`), et `Tests/test_triangle_des_armes.gd` vérifie que les trois champs
## qui la proposent s'accordent bien avec elle.
## ⚠️ La valeur enregistrée reste la CHAÎNE (rien à migrer), et une catégorie inattendue reste permise : l'annotation
## n'est qu'une aide à la saisie.
##
## ⚠️⚠️ ELLE EST AUSSI CE QUI CHOISIT L'ANIMATION : une classe qui sait manier plusieurs armes porte plusieurs planches,
## et c'est cette valeur qui dit laquelle jouer (voir `FicheEntite.serie_pour_l_arme`, et sa table
## `animations_par_categorie`). C'est ce qui répond au Warrior et à sa hache de jet, ou à la prochaine classe qui maniera
## épée, lance et hache.
##
## ⚠️ LAISSER LA CASE VIDE (le défaut) TIENT L'OBJET EN DEHORS DU TRIANGLE : ni avantage, ni faiblesse, et aucune
## influence sur le choix de l'animation. C'est le cas de TOUT le catalogue d'aujourd'hui, qui ne change donc pas d'un
## pouce.
@export var srpg_categorie: String = ""
## ⭐⭐⭐⭐⭐ LES EFFETS CONDITIONNELS DE CETTE ARME (22 déc. 2026) : ce qu'elle gagne ou perd selon CE QU'ELLE AFFRONTE
## — une catégorie du triangle, une race, une classe. Voir `EffetConditionnel`, qui porte la donnée et son explication.
##
## ⚠️⚠️ ILS REMPLACENT `srpg_effective_vs` / `srpg_weak_vs`, ET C'EST UNE DÉCISION DE L'AUTEUR (22 déc. 2026 : « s'il
## faut les modifier (changer de type ou de façon de les écrire) c'est le moment afin que ce que je viens de lister
## puisse être atteignable »). La raison est simple et il l'a dite : ces deux tableaux disaient QUI est favori, et leur
## VALEUR restait à écrire dans le code — « ça pollue les milliers de constantes qu'on a déjà ». Ici, la condition ET
## l'effet vivent sur la fiche, et rien n'est en dur.
##
## ⚠️ UNE ARME NEUVE, ET DONC TOUT LE CATALOGUE D'AUJOURD'HUI, N'A AUCUNE ENTRÉE : elle n'entre ni dans le triangle ni
## dans quoi que ce soit d'autre, et rien ne change pour elle. C'est la garantie qui protège mille fiches.
@export var effets_conditionnels: Array[EffetConditionnel] = []


## ⭐⭐⭐ CETTE ARME EST-ELLE FAVORISÉE CONTRE CETTE CATÉGORIE ? L'ancienne porte, gardée telle quelle : même question,
## même nom, mais la réponse se lit maintenant dans les entrées conditionnelles de l'arme.
func est_efficace_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FORT, categorie)


## ⭐⭐⭐ …ET DÉFAVORISÉE CONTRE CELLE-CI ? Le pendant exact, lu par la même règle.
func est_faible_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FAIBLE, categorie)


## CETTE ARME PARLE-T-ELLE DE CETTE CATÉGORIE, DE CE CÔTÉ-LÀ ? Une seule lecture pour les deux portes ci-dessus, et
## elle interroge les entrées (`EffetConditionnel.parle_de_cette_categorie`) — donc les mêmes mots, comparés pareil.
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

# --- MODIFICATEURS DE STATISTIQUES ---
@export_group("Bonus passifs (Une fois équipé)")
## Le bonus de CLASSE D'ARMURE apporté par la pièce (positif ou négatif selon le système — au d100, c'est aussi la Défense de l'objet).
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
## ⭐⭐ LE BONUS D'ATTAQUE DE L'OBJET — deux systèmes, deux métiers, et le nom dit la même chose dans les deux :
##   • **d20** : c'est le bonus « TO HIT » de l'objet, ajouté au dé d'attaque (« +1 épée longue ») ;
##   • **d100** : c'est un bonus à l'ATTAQUE, donc au calcul des DÉGÂTS — le d100 compare une valeur d'attaque à
##     une Défense, et l'attaque y est la Force (qui frappe plus fort), pas l'adresse (qui touche).
## ⭐⭐⭐ ET LE MODE STRATÉGIQUE LE LIT COMME LE d100 (précision de l'auteur, 21 déc. 2026) : c'est un bonus aux
## DÉGÂTS, exactement comme dans le d100 — il ne touche donc PAS aux chances de toucher de ce mode, qui se calculent
## en pourcentage sur la Dextérité, la Vitesse et la Chance (voir ReglesStrategiques.chances_de_toucher).
## Les deux se cumulent, chacun son métier : `bonus_attaque` fait MAL, `bonus_toucher` TOUCHE.
@export var bonus_attaque: int = 0
## ⭐⭐⭐ LE BONUS DE TOUCHER, EN POUR CENTAGE — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## Il s'ajoute au pourcentage du toucher de ce mode (voir ReglesStrategiques.chances_de_toucher) : les autres modes
## NE LE LISENT PAS, et le laisser à 0 est donc parfaitement normal pour un objet des modes d'aujourd'hui.
## ⚠️ Ce n'est PAS `bonus_attaque` : celui-ci touche, celui-là frappe (voir la note au-dessus).
@export var bonus_toucher: int = 0
## ⭐⭐⭐ LE BONUS DE CRITIQUE, EN POUR CENTAGE — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## Il s'ajoute au pourcentage de critique de ce mode (voir ReglesStrategiques.chances_de_critique). Comme
## `bonus_toucher`, aucun autre mode ne le lit. ⚠️ Et comme lui, il n'a d'effet que sur un coup qui BLESSE : un
## pouvoir sans dégâts voit son critique sans influence.
@export var bonus_critique: int = 0
## ⭐⭐⭐ LE BONUS DE PRÉCISION MAGIQUE, EN POUR CENTAGE — **MODE STRATÉGIQUE UNIQUEMENT** (demande de l'auteur,
## 21 déc. 2026 : « il nous faudra ces variables pour bonus_power, la précision côté magie, sur les items »).
##
## C'est le pendant magique de `bonus_toucher` : il s'ajoute à la touche d'un POUVOIR (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir), et il compte donc pour un sort, jamais pour un coup d'épée.
## La fiche de personnage le montre dans sa ligne PWR (la puissance magique, dont il fait partie).
##
## ⚠️ IL APPARTIENT À L'OBJET TENU EN MAIN PRINCIPALE, comme `bonus_toucher` et `bonus_critique` : c'est le bâton,
## le grimoire ou le focaliseur qui rend un sort plus sûr. Un objet des autres modes le laisse à 0 et n'en souffre
## pas — aucun autre mode ne le lit.
@export var bonus_power: int = 0


## ⭐⭐⭐ LE NOMBRE D'ATTAQUES PAR ACTION (22 déc. 2026, demande de l'auteur : « le nombre d'attaques (je viens de voir
## qu'il n'était pas dans la liste des bonus passifs donnés par les items d'ailleurs) »).
##
## ⚠️ IL SE LIT COMME UNE CARACTÉRISTIQUE (`FicheEntite.get_nb_attaques`, sous le nom « nb_attaques ») : le champ de la
## fiche est la base, et un objet, un don ou un état s'y ajoutent — c'est la même mécanique que
## `modificateur_deplacement`. Une arme rapide, une paire de gantelets, une potion de hâte : l'objet donne son écart.
@export var bonus_nb_attaques: int = 0
## ⭐⭐⭐ LE DÉPLACEMENT QUE CETTE PIÈCE APPORTE, EN CASES — **POUR TOUS LES SYSTÈMES** (21 déc. 2026, demande de
## l'auteur : « la même variable aux ficheItem pour leur bonus (celle là pourra être utile dans tous les systèmes) »).
##
## Des bottes de sept lieues, une monture, une armure légère : c'est le pas du combattant qui change, partout où il se
## compte — le plateau tactique comme le stratégique.
##
## ⚠️⚠️ IL SE LIT COMME UNE CARACTÉRISTIQUE (`FicheEntite._bonus_d_un_objet`, sous le nom « vitesse_cases »), et c'est
## `FicheEntite.get_vitesse_cases_totale` qui en fait le déplacement total : base de la race + classe + objets + effets.
## Un objet rangé au sac ne compte donc pas — seul l'équipement parle, comme pour tous les autres bonus.
##
## ⚠️ IL PEUT ÊTRE NÉGATIF : une armure lourde ralentit, et c'est une façon de le dire.
@export var modificateur_deplacement: int = 0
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
## Le bonus de FORCE tant que la pièce est portée.
@export var bonus_force: int = 0
## Le bonus de DEXTÉRITÉ tant que la pièce est portée.
@export var bonus_dexterite: int = 0
## Le bonus de CONSTITUTION tant que la pièce est portée.
@export var bonus_constitution: int = 0
## Le bonus d'INTELLIGENCE tant que la pièce est portée.
@export var bonus_intelligence: int = 0
## Le bonus de SAGESSE tant que la pièce est portée.
@export var bonus_sagesse: int = 0
## Le bonus de CHANCE tant que la pièce est portée (une caractéristique du d20).
@export var bonus_chance: int = 0
## Le d100 lit l'Agilité (toucher, esquive) et le Mental (défense magique) ; les deux
## dernières sont des réserves, comme sur les fiches.
@export var bonus_agilite: int = 0
## Le bonus de MENTAL (d100) : la défense du porteur contre la magie.
@export var bonus_mental: int = 0
## Le bonus à la 9ᵉ caractéristique du système — un emplacement neutre, pour les systèmes qui dépassent les sept habituelles.
@export var bonus_stat_9: int = 0
## Le bonus à la 10ᵉ caractéristique du système, comme `bonus_stat_9`.
@export var bonus_stat_10: int = 0
## Le bonus au jet de SAUVEGARDE de Vigueur, comme les trois sauvegardes de la fiche.
@export var bonus_vigueur: int = 0
## Le bonus au jet de SAUVEGARDE de Réflexes.
@export var bonus_reflexe: int = 0
## Le bonus au jet de SAUVEGARDE de Volonté.
@export var bonus_volonte: int = 0
## ⭐⭐⭐⭐⭐ LE BONUS DE SAUVEGARDE CONTRE CERTAINS TYPES, EN UN SEUL DICTIONNAIRE (21 déc. 2026 pour le champ, 25 déc.
## 2026 pour sa FORME — demande de l'auteur : « on est actuellement sur 2 variables dans les races/classes et il faut
## passer ça sur une seule en dictionnaire (on peut très bien avoir un bonus sur un type et un malus sur un autre) »).
## C'est le pendant « objet » du bonus conditionnel des effets (voir `ReglesD20.bonus_de_sauvegarde_contre`) : la fiche
## n'a donc plus besoin d'un ÉTAT intermédiaire pour écrire « +2 contre le feu », et le bonus se lit au moment du jet,
## comme tous les autres bonus de l'objet.
##
## FORME : `{ String: int }` — la clé est le type VISÉ, la valeur son MONTANT, SIGNE COMPRIS. Les clés sont les mêmes
## mots que ceux de la CLASSE, de la RACE et des effets (`DefinitionClasse.bonus_sauvegarde_contre`,
## `DefinitionRace.bonus_sauvegarde_contre`, `EffetCapacite.types_vises`) : identifiants d'ÉTATS du catalogue
## (« poison », « fear »), types de dégâts (« feu », « froid ») et mots libres (« spell », « objet »…), plus la clé
## `tout` (`GameConstants.MOT_DE_TOUS_LES_TYPES`) qui veut dire « contre TOUTES les sauvegardes ».
##
## ⚠️⚠️ LE MENU DES CLÉS SE CALCULE DEPUIS LE CATALOGUE (25 déc. 2026) :
## `Statuts.get_vocabulaire_du_bonus_de_sauvegarde()` dit lesquelles, et la fiche le lui demande dans son
## `_validate_property` (voir `MenusDeLInspecteur`). Plus aucune recopie : un ÉTAT NOUVEAU apparaît tout seul, et
## l'anneau ne se saisit pas plus mal que le trait d'une classe.
##
## ⚠️ UN DICTIONNAIRE VIDE VEUT DIRE « L'OBJET NE DIT RIEN » (l'ancien montant à 0), et aucun objet du catalogue ne le
## remplit aujourd'hui : rien ne change d'un point en jeu. Lu par `FicheEntite.get_bonus_de_sauvegarde_contre`, jugé par
## `ReglesD20.le_bonus_contre_types`, et S'ADDITIONNE à ceux de la classe et de la race.
@export var bonus_sauvegarde_contre: Dictionary[String, int] = {}
## ⭐⭐⭐⭐⭐ LE BONUS DE CLASSE D'ARMURE CONTRE CERTAINS TYPES D'EFFET OU DE DÉGÂTS (13 janv. 2027 — « de la même façon
## que pour les sauvegardes "AC contre" »). C'est le pendant « CA » du dictionnaire juste au-dessus : « +2 de CA contre
## le feu, -1 contre le froid ».
##
## FORME : `{ String: int }` — la clé est le type VISÉ (mêmes mots que `bonus_sauvegarde_contre` : identifiants d'états
## du catalogue, types de dégâts, mots libres « spell »/« objet »…, plus `tout` qui vaut pour tous les types), et la
## valeur le MONTANT SIGNÉ.
##
## ⚠️ CE QUE LA CIBLE SUBIT SE DÉDUIT COMME POUR UNE SAUVEGARDE (voir `ReglesCombat.types_de_la_capacite` et
## `ReglesCombat.types_de_l_effet`) : les types de la capacité/effet qui frappe, son type de dégâts, les états qu'elle
## inflige et sa catégorie (« spell »/« objet »), ou pour un coup d'arme le type de dégâts de l'arme tenue. Le bonus
## est lu par `FicheEntite.get_bonus_de_classe_armure_contre`, jugé par `ReglesD20.le_bonus_contre_types`, et il entre
## dans la porte du coup (`BonusConditionnels.du_coup`) — donc dans la CA du d20 comme dans la Défense du d100, et dans
## l'aperçu. Comme les autres dictionnaires, vide = l'objet ne dit rien ; aucun objet du catalogue ne le remplit.
@export var bonus_classe_armure_contre: Dictionary[String, int] = {}
## ⭐⭐⭐⭐⭐ LE BONUS DE SAUVEGARDE CONTRE UN TYPE D'ENTITÉ (13 janv. 2027) : « +2 aux sauvegardes contre les
## morts-vivants ». C'est le second axe du « contre » — `bonus_sauvegarde_contre` ci-dessus parle des types d'EFFET ou
## de DÉGÂTS, celui-ci parle du TYPE DE LA CRÉATURE QUI AGIT (`FicheEntite.type_entite` : `GameConstants.TypeEntite`).
##
## FORME : `{ GameConstants.TypeEntite: int }` — la clé est le type de l'ADVERSAIRE ou de la SOURCE de l'effet, la
## valeur le montant signé. `TypeEntite.ALL` (« Tous ») est un joker des deux côtés, comme partout (`type_entite_correspond`).
##
## ⚠️ Il s'applique à TOUTES les sauvegardes du porteur quand l'attaque ou l'effet vient de ce type : `ReglesD20.
## bonus_de_sauvegarde_contre` le lit quand le lanceur est connu (`details_jet_de_sauvegarde(..., source_entite)`), et
## `BonusConditionnels.du_coup` le range sous `ALL_SAVES` pour une attaque qui vise une défense de sauvegarde.
@export var bonus_sauvegarde_contre_type: Dictionary[int, int] = {}
## ⭐⭐⭐⭐⭐ LE BONUS DE CLASSE D'ARMURE CONTRE UN TYPE D'ENTITÉ (13 janv. 2027) : « +2 de CA contre les morts-vivants ».
## Même forme et même règle d'appariement que `bonus_sauvegarde_contre_type` ; lu par `FicheEntite.
## get_bonus_de_classe_armure_contre_type` et par `BonusConditionnels.du_coup`, il vaut pour la CA du d20 ET la Défense
## du d100, et l'aperçu du coup le voit comme le dé.
@export var bonus_classe_armure_contre_type: Dictionary[int, int] = {}
## ⭐⭐⭐⭐⭐ LE BONUS D'ATTAQUE CONTRE UN TYPE D'ENTITÉ (13 janv. 2027) : « +1 pour toucher les morts-vivants ». Forme et
## appariement identiques à `bonus_sauvegarde_contre_type`. Lu par `FicheEntite.get_bonus_d_attaque_contre_type` et
## versé par `BonusConditionnels.du_coup` dans `ATTAQUE` (et `MAGIE` pour le d100), donc l'aperçu et le dé le voient.
@export var bonus_attaque_contre_type: Dictionary[int, int] = {}
## ⭐⭐⭐⭐⭐ LE BONUS DE DÉGÂTS CONTRE UN TYPE D'ENTITÉ (13 janv. 2027) : « +2 aux dégâts contre les morts-vivants ».
## Même forme et même règle que les trois précédents. Lu par `FicheEntite.get_bonus_de_degats_contre_type` ; il entre
## dans les dégâts d'arme par `BonusConditionnels.du_coup`, dans ceux des sorts/effets par
## `FicheEntite.degats_augmentes(montant, cible)`, et dans le d100 par `ReglesD100.valeurs_degats`.
@export var bonus_degats_contre_type: Dictionary[int, int] = {}
## ⭐⭐⭐ LA RÉSISTANCE AU COUP CRITIQUE, EN POUR CENT (21 déc. 2026 — demande de l'auteur : « si on subit un
## critique avec 50 % de résistance on a 1 chance sur 2 de prendre un coup normal à la place — ce n'est pas une
## réduction des dégâts mais une "annulation" du critique »).
##
## ⚠️ CE N'EST PAS UNE RÉDUCTION : le critique ANNULÉ devient un coup NORMAL — les dégâts sont recalculés comme
## tels (sans le ×1,5), et la touche ne se distingue plus d'une touche ordinaire.
## ⚠️ 0 = rien, et c'est le défaut de TOUT l'existant : dans ce cas AUCUN dé n'est tiré (voir
## `FicheEntite.get_resistance_au_critique`), donc l'ordre des dés d'un combat ne bouge pas.
@export_range(0, 100) var resistance_critique: int = 0
## La « MagicResist % » de la pièce : la résistance de la PERSONNE à la magie, en pourcentage (voir le commentaire de `bonus_statuts_resistance` juste en dessous).
@export var bonus_mr: int = 0
## ⭐⭐⭐ LA RÉSISTANCE AUX ÉTATS apportée par la pièce : le second chiffre « MagicResist% » de Wizardry,
## en pourcentage (voir FicheEntite.statuts_resistance). C'est la même famille que `bonus_mr` — la
## résistance de la personne, pas une résistance par type de dégâts — et c'est par elle qu'une amulette,
## un anneau ou le porteur d'un sort de barrière magique échappe à un sommeil, à une pétrification ou à
## une mort subite. 0 = rien, le cas de tout ce qui existe.
@export var bonus_statuts_resistance: int = 0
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
## Le bonus de MDF (d100) : l'une des quatre statistiques dérivées du système (voir le commentaire juste au-dessus).
@export var bonus_mdf: int = 0
## ⭐⭐ L'INITIATIVE (d20) : ce que la pièce ajoute à l'ordre du combat. Elle se lit par
## `FicheEntite.get_stat_totale("initiative")`, le même chemin que n'importe quelle statistique —
## donc `ReglesD20.jet_initiative` comme la fiche du personnage la voient d'un seul coup.
## Sert aux objets de 5e qui donnent « l'avantage au jet d'initiative » : faute d'un champ
## d'avantage, on écrit le +2 que l'auteur a décidé pour tout « advantage on X » (19 déc. 2026).
@export var bonus_initiative: int = 0
## ⭐⭐ LES ONZE COMPÉTENCES de GameConstants.COMPETENCES, exactement comme les caractéristiques :
## la base vit sur la fiche du personnage, la pièce ajoute ici. Un objet de 5e qui donne « l'avantage
## à un test de Perception » écrit donc `bonus_perception = 2` (voir bonus_initiative pour le +2).
## ⚠️ Tout passe par FicheEntite.get_bonus_competence — seul point de lecture, celui qui retranche
## aussi la pénalité d'armure — donc la fouille, les serrures, les pièges et l'IA les voient aussi.
@export var bonus_crochetage: int = 0
## Le bonus à la compétence DÉSAMORÇAGE tant que la pièce est portée (tout passe par `FicheEntite.get_bonus_competence`).
@export var bonus_desamorcage: int = 0
## Le bonus à la compétence PERCEPTION tant que la pièce est portée.
@export var bonus_perception: int = 0
## Le bonus à la compétence ATHLÉTISME tant que la pièce est portée.
@export var bonus_athletisme: int = 0
## Le bonus à la compétence ACROBATIES tant que la pièce est portée.
@export var bonus_acrobaties: int = 0
## Le bonus à la compétence DISCRÉTION tant que la pièce est portée.
@export var bonus_discretion: int = 0
## Le bonus à la compétence INVESTIGATION tant que la pièce est portée.
@export var bonus_investigation: int = 0
## Le bonus à la compétence CONNAISSANCES tant que la pièce est portée.
@export var bonus_connaissances: int = 0
## Le bonus à la compétence MÉDECINE tant que la pièce est portée.
@export var bonus_medecine: int = 0
## Le bonus à la compétence SURVIE tant que la pièce est portée.
@export var bonus_survie: int = 0
## Le bonus à la compétence PERSONNALITÉ tant que la pièce est portée.
@export var bonus_personnalite: int = 0
## ⭐ FORME DES DEUX (`bonus_resistances` ET `bonus_reductions`) : `{ GameConstants.TypeDegats: int }`
##    • CLÉ — un type de dégâts de l'énuméré, écrit par son NOM dans l'inspecteur (FEU, FROID,
##      PERFORANT, NECROTIQUE…). Une seule clé par type qui compte.
##    • VALEUR — un int : pour `bonus_resistances` un POUR CENTAGE, qui s'AJOUTE à la résistance de
##      la fiche (100 = immunité, au-delà = absorption) ; pour `bonus_reductions` une RÉDUCTION
##      FIXE, en points retirés à chaque coup.
##    • Exemple : `{ GameConstants.TypeDegats.FEU: 20 }`
## ⚠️ CLÉS = UN TYPE DE DÉGÂTS (`GameConstants.TypeDegats` : « 3 » est Feu), VALEUR = un pourcentage. Le menu les nomme.
@export var bonus_resistances: Dictionary[int, int] = {}
## Il n'y a pas de « bonus d'absorption » : un objet qui absorbe un élément porte une
## RÉSISTANCE supérieure à 100 % (absorber la moitié du feu, c'est 150 % de résistance).
@export var bonus_reductions: Dictionary[int, int] = {}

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

## ⭐⭐ CETTE PIÈCE SE POSE-T-ELLE PAR-DESSUS L'ARMURE QU'ON PORTE ? — le pendant, pour un OBJET, du
## réglage d'EffetCapacite du même nom (demande de l'auteur, 19 déc. 2026 : « pour le bracers of armor
## on ajoute le bool stack with armor à la ficheItem également (true par défaut pour ne rien casser) »).
##   • VRAI (le défaut) : la pièce compte comme toutes les autres, armure ou pas — rien de ce qui
##     existe ne change.
##   • FAUX : ce qu'elle donne à la DÉFENSE (`bonus_classe_armure` — la CA du d20, la Défense du d100)
##     ne compte QUE si le porteur ne porte aucune AUTRE pièce donnant une défense. C'est le
##     « bracers of defense » de 5e : +2 de CA à qui n'a pas d'armure, rien à qui en porte une.
## ⚠️ La pièce ne se compte JAMAIS elle-même comme armure (FicheEntite.porte_une_armure sait l'ignorer) :
## un objet qui refuse l'armure n'est pas son propre obstacle, il ne s'annule pas tout seul.
## ⚠️ Seules les deux valeurs qui SONT une défense sont concernées : un « +2 en Force » n'a rien à voir
## avec l'armure qu'on porte.
@export var stack_with_armor: bool = true

# --- LIEN AVEC TES CAPACITÉS ---
@export_group("Capacités liées")
## Sort lancé lors de l'utilisation (ex: Parchemin, Potion, Bâton)
##
## ⭐⭐⭐ C'EST LA MÊME CAPACITÉ QUE CELLE DU PERSONNAGE, et non une copie (demande de l'auteur,
## 10 déc. 2026 : « pour un parchemin ou une baguette contenant un sort cela oblige à dupliquer la
## ressource de capacité (une pour l'objet, une pour le sort réel), ne peut-on pas faire différemment ? »).
## Un parchemin de Boule de feu range donc LE SORT, celui du catalogue : son coût d'emplacement reste
## écrit sur sa fiche, et c'est l'OBJET qui paie à sa place (voir `peut_payer_la_capacite` et
## FicheEntite._capacite_payable_par_un_objet). Plus de doublon, plus de « une pour l'objet, une pour
## le sort ».
@export var capacite_utilisation: Array[FicheCapacite] = []

## ⭐⭐⭐ LA RÉSERVE DE L'OBJET (le « pool ») : une FORMULE, lue quand l'exemplaire entre en jeu par
## `Formules.valeur(charges_max)` — « 1 » pour une potion ou un parchemin, « 3d10 » pour une baguette
## dont les charges varient d'un exemplaire à l'autre. Vide ou « 0 » = l'objet n'a pas de réserve.
##
## ⚠️⚠️ CE QUE CE N'EST PLUS : ni « infini », ni « consommable unique ». L'INFINI se dit par le RÉGIME
## d'un pouvoir (voir `power_charges`, « -1 »), et la disparition à l'usage par le TYPE (un consommable
## s'épuise) ou par `detruire_si_vide` — chacun sa question.
@export var charges_max: String = ""

## ⭐⭐⭐ CE QUE LA RÉSERVE REGAGNE CHAQUE JOUR — la même échelle que `power_daily_recharge` :
##   • « -1 »           : on la remplit à ras bord ;
##   • « 0 » ou vide    : rien ne revient ;
##   • « 3 », « 1d3+1 » : on en regagne autant (l'aléatoire se relance chaque jour).
@export var daily_recharge: String = ""

## ⭐⭐⭐ LA CHANCE, EN POUR CENT, QUE L'OBJET SE DÉTRUISE quand sa réserve tombe à zéro : 0 = jamais
## (le défaut), 100 = à coup sûr — c'est le cas de la potion et du parchemin, qui disparaissent en
## servant.
## ⚠️ C'ÉTAIT UN BOOLÉEN : `true` voulait dire « il se détruit » et vaut maintenant « 1 % ». Les objets
## déjà écrits qui portaient `true` sont à reprendre (décision de l'auteur, 10 déc. 2026).
@export var detruire_si_vide: int = 0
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
## Les capacités qui partent quand le porteur est CIBLÉ par la capacité d'un ennemi (voir le commentaire ci-dessus : c'est le fait d'être visé qui compte, pas ce qu'on subit).
@export var capacites_quand_cible: Array[FicheCapacite] = []

# --- L'ÉTAT DE CET EXEMPLAIRE ---
## ⚠️⚠️ LA DÉCLARATION D'UN CÔTÉ, L'ÉTAT DE L'AUTRE, et c'est tout l'intérêt : `charges_max` dit ce
## qu'un MODÈLE peut porter, ces quatre champs-ci disent ce qu'il RESTE à CET exemplaire-là. Deux
## baguettes du même .tres tirent donc leurs charges chacune de son côté.
##
## ⚠️ `@export` EST OBLIGATOIRE : c'est ce qui fait voyager l'état dans la sauvegarde. Un objet possédé
## qui perdrait ses charges au chargement d'une partie serait pire que pas de charges du tout.
@export_group("L'état de cet exemplaire")
## Les charges qui RESTENT dans la réserve.
@export var charges_actuelles: int = 0
## Ce que la réserve a TIRÉ à la création de l'exemplaire (voir rouler_les_charges) : c'est le plafond
## du régime « -1 », et il ne se relance jamais — sans quoi une baguette se rechargerait à l'infini.
@export var charges_plafond: int = 0
## Le N TIRÉ de chaque pouvoir octroyé, PARALLÈLE à capacites_octroyees (0 = sans objet : le pouvoir est
## à volonté, ou il tire sur la réserve).
@export var plafond_des_pouvoirs: Array[int] = []
## Ce qu'il RESTE de chaque pouvoir octroyé, PARALLÈLE à capacites_octroyees.
@export var usages_restants: Array[int] = []

# --- LES POUVOIRS OCTROYÉS ET LEURS RÉGIMES ---
## ⭐⭐⭐ LES TROIS TABLEAUX SONT PARALLÈLES À `capacites_octroyees` : le même index parle du même
## pouvoir, et **`power_charges[index]` dit surtout SON RÉGIME** (demande de l'auteur, 10 déc. 2026) —
## c'est LA règle, celle qui décide comment l'objet paie, et c'est la même pour toutes ses capacités :
##
##   • « -1 » → À VOLONTÉ : l'objet ne paie rien (l'épée qui donne son pouvoir sans s'user) — c'est ce
##              que le classeur écrit partout, sa colonne « Charges » valant 0 ;
##   • « 0 »  → LA RÉSERVE DE L'OBJET : chaque usage prend une charge de `charges_actuelles`. C'est
##              ainsi qu'un bâton fait tirer PLUSIEURS pouvoirs sur le même pool ;
##   • « >0 » → N USAGES PAR JOUR, et chaque pouvoir a son propre compteur. Une FORMULE y est permise
##              (« 1d4 ») : le nombre est tiré UNE fois, à la création de l'exemplaire.
##
## ⚠️ UN index absent (un tableau plus court que capacites_octroyees) vaut « à volonté », la convention
## du projet — c'est pourquoi les objets d'avant n'ont rien à écrire.
##
## ⭐⭐⭐ DEUX CHAMPS POUR LA MÊME IDÉE, ET C'EST VOULU (règle du projet : « on n'élargit jamais un champ :
## on AJOUTE à côté »). `power_use` est la DÉCLARATION d'aujourd'hui — une formule par pouvoir. L'ancien
## `power_charges`, un tableau d'entiers, reste LU quand `power_use` est muet : les objets déjà écrits
## (tout le catalogue, qui porte [-1] partout) continuent donc de fonctionner sans être réimportés.
## ⚠️ Le lire ne les sauve pas d'une RÉIMPORTATION, qui réécrira les deux : c'est `power_use` qui fait foi.
@export var power_use: Array[String] = []
## ⭐⭐⭐ COMBIEN DE CHARGES CE POUVOIR PREND À LA RÉSERVE, en FORMULE (défaut : « 1 »).
##
## C'est la demande de l'auteur du 10 déc. 2026 : « une capacité consommant 2 charges (fireball) » —
## le régime « réserve » disait seulement QU'UN pouvoir prend des charges, jamais COMBIEN. Le bâton de
## feu du classeur fait exactement ça : « burning hands (1 charge), fireball (3 charges), wall of fire
## (4 charges) ».
##
## ⚠️ IL NE COMPTE QUE POUR LE RÉGIME « RÉSERVE » : un pouvoir à volonté ne paie rien, et un pouvoir
## journalier paie avec SES usages, jamais avec la réserve. Une formule permet « 1d2 » demain si
## l'envie vient ; un index absent vaut 1, donc rien ne change pour les objets qui ne l'écrivent pas.
@export var power_charge_cost: Array[String] = []
## La déclaration d'HIER : -1 à volonté, sinon un nombre de charges qui se dépensait. Lu seulement quand
## `power_use` ne dit rien pour ce pouvoir (voir get_regime_de_pouvoir).
@export var power_charges: Array[int] = []
## ⭐⭐⭐ CE QUE CE POUVOIR REGAGNE CHAQUE JOUR — les trois régimes de l'auteur (10 déc. 2026) :
##   • « -1 »           : on recharge TOUS ses usages journaliers (retour au N tiré) ;
##   • « 0 » ou vide    : rien ne revient — l'usage est limité, un point c'est tout, et c'est
##                        `power_break_chance_on_use` juste en dessous qui peut briser l'objet ;
##   • « 3 », « 1d3+1 » : on en regagne autant.
##
## ⭐ Elle n'est donc PAS redondante avec `power_charges` : l'une dit COMBIEN d'usages, l'autre COMBIEN
## en reviennent. Et c'est bien `daily_recharge` (la réserve de l'objet) qui sert le régime « 0 » de
## `power_charges` : un pouvoir qui tire sur le pool se recharge comme lui.
@export var power_daily_recharge: Array[String] = []
## Le pourcentage de chance que l'objet CASSE à cet usage précis (100 = à chaque fois).
@export var power_break_chance_on_use: Array[int] = []

## Variables implémentées pour plus tard (pas d'utilisation pour le moment)
@export var durabilite_actuelle: float = 0.0
## L'endurance maximale de la pièce — ⚠️ aucun système de durabilité ne la lit aujourd'hui (voir le commentaire juste au-dessus).
@export var durabilite_max: float = 0.0
## La pièce ne peut pas être détruite — même remarque que `durabilite_max` : rien ne la lit aujourd'hui.
@export var indestructible: bool = true

## ==============================================================================
## TEMPS RÉEL (préparation d'un mode temps réel, 12 déc. 2026)
## ==============================================================================
##
## ⚠️⚠️ RIEN NE LIT CES DEUX VALEURS AUJOURD'HUI : le crawler est au tour par tour, et aucun objet du projet
## ne les écrit. Elles sont là pour qu'un action-RPG bâti sur ce même moteur ait déjà ses unités — et elles ne
## coûtent que deux champs sur une ressource.

@export_group("Temps réel (préparation)")
## ⭐⭐⭐ UN FACTEUR SUR LA VITESSE D'ACTION DE L'OBJET, pour l'initiative pendant le round (demande de
## l'auteur, 12 déc. 2026) : 2.0 = deux fois plus vite, 0.5 = deux fois plus lent.
##
## ⚠️ « 0 » VEUT DIRE « JE NE DIS RIEN » (la convention du projet) : c'est la valeur de TOUT l'existant, et un
## appelant doit la lire comme « aucun effet » — jamais comme un objet à vitesse nulle.
@export var speed_factor: float = 0.0
## ⭐⭐⭐ LA PORTÉE DE L'OBJET, EN CASES : l'allonge d'une arme, la distance d'un objet qu'on jette. C'est la
## même unité que la vitesse d'une créature, et le même facteur la convertit en pixels pour un jeu en temps
## réel (voir GameConstants.pixels_de_cases et PIXELS_PAR_CASE).
##
## ⚠️ « 0 » veut dire « je ne dis rien » : l'objet n'impose rien, et c'est ce que font tous ceux du projet.
@export var range_squares: int = 0
## ⭐⭐⭐ LA PORTÉE MINIMALE DE L'OBJET, EN CASES — une règle du mode STRATÉGIQUE (24 déc. 2026, demande de
## l'auteur : « il faudra également qu'on puisse définir une portée "minimum" pour certaines armes où on ne peut
## pas les utiliser ; dans ce mode un arc par exemple ne tire pas au corps à corps »).
##
## ⚠️ « 0 » veut dire « je ne dis rien » (la convention du projet) : l'objet reste utilisable au contact, et c'est
## ce que font TOUS ceux du projet — aucune arme existante ne change donc de comportement.
## ⭐ Un arc écrit `range_squares_min = 2` : il tire de deux cases et plus, et refuse le corps à corps.
##
## ⚠️⚠️ C'EST UNE RÈGLE DE **MODE**, PAS DE SYSTÈME : les trois SYSTÈMES sont d20, d100 et srpg ; les trois MODES
## sont classique, tactique et stratégique. Seul le mode STRATÉGIQUE lit ce champ (voir
## `ReglesStrategiques.peut_frapper_a_distance`) — le couloir du classique ne le connaît pas, et le mode tactique
## non plus.
@export var range_squares_min: int = 0
## ⭐⭐⭐ L'OBJET OFFRE-T-IL UNE RIPOSTE ? (mode STRATÉGIQUE) : vrai veut dire qu'une attaque portée AVEC cet objet
## ouvre une CONTRE-ATTAQUE à qui la reçoit — « la plupart des attaques en stratégique offrent une riposte à
## l'adversaire », dit l'auteur.
##
## ⚠️ FAUX PAR DÉFAUT, DONC RIEN NE CHANGE : l'auteur l'allume objet par objet, et une donnée muette n'ouvre rien.
##
## ⚠️⚠️ NE PAS CONFONDRE AVEC LA RIPOSTE D'UN EFFET (`ApplicationEffets`, « Riposte de X ! ») : celle-là inflige
## ses dégâts et ses états SANS jet, automatiquement, sur une attaque au corps à corps. Ici, c'est un NOUVEAU JET
## D'ATTAQUE avec sa propre animation et sa propre ligne de journal, juste après la première — c'est la
## distinction de l'auteur, et c'est elle qui justifie deux noms : la riposte d'un côté, la contre-attaque de
## l'autre (voir `ReglesStrategiques.ouvre_une_contre_attaque`).
@export var riposte_active: bool = false


## ==============================================================================
## ANIMATION (16 déc. 2026)
## ==============================================================================
##
## ⭐⭐⭐ DEUX ANIMATIONS PAR OBJET, UNE PAR ÉCRAN (demande de l'auteur : « regarder si on a des paramètres pour
## l'animation des items/attaques et capacités »). Le combat standard aligne des portraits dans un couloir, le
## combat tactique pose des sprites sur une grille de cases : le même coup d'épée ou la même fiole jetée ne se
## posent ni au même endroit, ni à la même échelle. D'où DEUX champs, un par écran, plus le projectile.
##
## Une `PackedScene`, comme pour les capacités (voir FicheCapacite.effet_visuel, et son anim_tactical) : le moteur
## ne connaît AUCUNE animation — il instancie la scène liée, lui dit de se jouer si elle sait le faire, et la
## retire. Vide = rien ne se joue, et c'est le cas de tout ce qui existe aujourd'hui.
##
## Et parce qu'un objet PORTE l'attaque qu'on frappe avec lui, c'est bien ici que va l'animation d'un coup d'arme
## comme celle d'un objet qu'on jette.
##   • anim_standard : l'écran de combat classique (`Scenes/Battle/combat.gd` — l'objet y passe par
##     `_on_objet_selectionne`, et l'animation de la CAPACITÉ qu'il porte par `Combat.jouer_effet_visuel`) ;
##   • anim_tactical : l'écran tactique (`Scenes/Battle/combat_tactical.gd` — `_frapper` pour un coup,
##     `_lancer_sur` pour un pouvoir).

@export_group("Animation")
## ⭐ L'ANIMATION DANS LE COMBAT CLASSIQUE : ce que le joueur voit se poser au moment où l'objet sert.
##
## ⚠️⚠️ PAS ENCORE JOUÉE : l'écran classique ne lit aucune animation d'objet aujourd'hui — il joue seulement
## l'impact de la CAPACITÉ que l'objet porte (`Combat.jouer_effet_visuel`). Le champ est prêt ; le branchement
## viendra quand l'auteur voudra voir un coup d'épée ou une fiole jetée dans le couloir.
@export var anim_standard: PackedScene = null

## ⭐ L'ANIMATION DANS LE COMBAT TACTIQUE : la même intention, posée sur une case au lieu d'un portrait.
##
## ⭐⭐ ELLE EST LUE, en deux temps : l'ARME tenue d'abord (`FicheItem.anim_tactical`), la CRÉATURE qui frappe à
## défaut (`FicheEntite.anim_tactical`) — voir `_l_animation_d_un_coup`. Un objet utilisé comme POUVOIR passe par
## l'animation de la capacité qu'il porte.
@export var anim_tactical: PackedScene = null

## ⭐⭐⭐ LE PROJECTILE DE CET OBJET, DANS LE COMBAT TACTIQUE : une flèche pour un arc, une dague pour une dague
## lancée, une balle pour une arme à feu. Même règle que pour une capacité (`FicheCapacite.effet_de_projectile`) :
## il PART DE L'ATTAQUANT, tourné vers le défenseur, et l'impact (`anim_tactical`) tombe à l'arrivée — le trajet
## durant exactement la durée du clip du projectile.
##
## ⚠️⚠️ LAISSER VIDE EST NORMAL ET SANS RISQUE : sans projectile, l'impact se joue sur place, exactement comme
## avant ce champ. Les armes de mêlée n'en ont pas besoin.
## ⚠️⚠️ AUCUN PROJECTILE DANS LE COMBAT CLASSIQUE (décision de l'auteur, 16 déc. 2026) : ce champ ne concerne que
## le plateau.
@export var effet_de_projectile: PackedScene = null

## ⭐⭐⭐ COMBIEN DE PROJECTILES PAR COUP PORTÉ (16 déc. 2026). 1 par défaut ; 3 pour une arme qui tire une salve.
##
## ⚠️⚠️ CE NOMBRE EST PUREMENT VISUEL : il ne change AUCUNE règle. Le nombre de COUPS portés, les jets, les dégâts
## et les états restent l'affaire du système — ces projectiles ne sont que ce que l'œil voit.
@export_range(1, 10) var projectiles_par_cible: int = 1


## ==============================================================================
## LES RÉGIMES D'UN POUVOIR, ET LE FAIT QUE L'OBJET PAIE
## ==============================================================================
## ⭐⭐⭐ UNE SEULE RÈGLE POUR TOUT LE JEU (credo de l'auteur) : c'est l'OBJET qui paie l'usage de ce
## qu'il porte, et JAMAIS les réserves du personnage. C'est ce qui permet à un parchemin de servir le
## sort RÉEL — dont le coût d'emplacement, sur la fiche d'un mage, ne regarde pas la potion.

## ⚠️ LES TROIS RÉGIMES SONT DES CONSTANTES DU JEU, PAS D'ICI : elles vivent en haut de
## `Engine/utils/constants.gd` — GameConstants.REGIME_A_VOLONTE (-1, à volonté) et
## GameConstants.REGIME_RESERVE (0, la réserve de l'objet) — avec les autres réglages que l'auteur
## ajuste entre deux essais. On ne les recopie donc jamais dans le script qui s'en sert.


## Le régime du pouvoir d'index `index` : -1 à volonté, 0 la réserve de l'objet, >0 N usages par jour.
##
## ⭐ IL SE LIT DANS `power_use` D'ABORD, puis dans l'ancien `power_charges` — c'est ce qui fait qu'un
## objet jamais réimporté garde exactement le comportement qu'il avait ([-1] = à volonté).
func get_regime_de_pouvoir(index: int) -> int:
	if index < 0:
		return GameConstants.REGIME_A_VOLONTE
	if index < power_use.size():
		var ecrit := power_use[index].strip_edges()
		if not ecrit.is_empty():
			return Formules.valeur(ecrit, 0)
	if index < power_charges.size():
		return power_charges[index]
	return GameConstants.REGIME_A_VOLONTE


## ⭐ COMBIEN DE CHARGES CE POUVOIR PREND À LA RÉSERVE — 1 quand rien n'est déclaré, et JAMAIS moins
## (une formule qui donnerait 0 ou moins n'offrirait pas un pouvoir gratuit par accident : le régime
## « à volonté » est là pour ça, et il se déclare).
func get_cout_en_charges(index: int) -> int:
	if index < 0 or index >= power_charge_cost.size():
		return 1
	var ecrit := power_charge_cost[index].strip_edges()
	if ecrit.is_empty():
		return 1
	return maxi(1, Formules.valeur(ecrit, 1))


## ⭐ COMBIEN D'USAGES IL RESTE À CE POUVOIR : -1 quand il est à volonté (il ne s'épuise pas), sinon le
## compteur de l'exemplaire.
func get_usages_restants(index: int) -> int:
	if get_regime_de_pouvoir(index) == GameConstants.REGIME_A_VOLONTE:
		return GameConstants.REGIME_A_VOLONTE
	if index < 0 or index >= usages_restants.size():
		return 0
	return usages_restants[index]


## ⭐⭐⭐ L'OBJET PEUT-IL SERVIR CE POUVOIR MAINTENANT ? La question est posée ICI, pour tous les
## appelants — la liste du sac, le combat, l'IA : un objet n'a qu'une façon de dire oui.
##   • à volonté      → toujours ;
##   • la réserve     → s'il reste une charge (`charges_actuelles`) ;
##   • N usages/jour  → s'il reste un usage ;
##   • un CONSOMMABLE → toujours : il paiera en disparaissant.
func peut_servir_pouvoir(index: int) -> bool:
	if est_consommable():
		return true
	var regime := get_regime_de_pouvoir(index)
	if regime == GameConstants.REGIME_A_VOLONTE:
		return true
	if regime == GameConstants.REGIME_RESERVE:
		return charges_actuelles >= get_cout_en_charges(index)
	return get_usages_restants(index) > 0


## ⭐⭐⭐ L'OBJET PEUT-IL SERVIR CETTE CAPACITÉ D'USAGE (voir capacite_utilisation) ? Elle n'a pas de
## régime à elle : c'est la bourse de l'objet qui décide — sa disparition (consommable) ou sa réserve.
## ⚠️ Ce que la CAPACITÉ coûte n'entre pas ici : un pouvoir gratuit qu'aucun objet ne peut payer
## s'écarte ailleurs (voir FicheEntite._capacite_payable_par_un_objet), et c'est la même règle pour
## le sac et pour le combat.
func peut_payer_la_capacite(cap: FicheCapacite) -> bool:
	if cap == null or not capacite_utilisation.has(cap):
		return false
	return est_consommable() or charges_actuelles > 0


## ⭐⭐⭐ L'OBJET PAIE L'USAGE DE LA CAPACITÉ QU'IL VIENT DE SERVIR, et il peut CASSER ce faisant.
##
## Rend un compte rendu, parce que deux choses très différentes peuvent arriver et que l'appelant doit
## les distinguer : la phrase à annoncer (vide s'il n'y a rien à dire) et la DESTRUCTION de l'objet
## (sa réserve est tombée à zéro sur un objet qui se détruit). ⚠️ C'est l'appelant qui retire l'objet
## de l'inventaire : la fiche de l'objet ne connaît pas son porteur.
func payer_la_capacite(cap: FicheCapacite) -> Dictionary:
	if cap == null or not capacite_utilisation.has(cap):
		return { "phrase": "", "detruit": false }
	return _payer_usage(-1)


## Le même geste, pour un POUVOIR OCTROYÉ : c'est son index qui dit son régime.
func payer_le_pouvoir(index: int) -> Dictionary:
	return _payer_usage(index)


func _payer_usage(index: int) -> Dictionary:
	var compte_rendu := { "phrase": "", "detruit": false }
	# 1. La charge, selon le régime. Un consommable ne paie rien ici : il paiera en disparaissant.
	var regime := get_regime_de_pouvoir(index) if index >= 0 else GameConstants.REGIME_RESERVE
	if not est_consommable():
		if regime == GameConstants.REGIME_RESERVE:
			charges_actuelles = maxi(0, charges_actuelles - get_cout_en_charges(index))
		elif regime > 0 and index >= 0 and index < usages_restants.size():
			usages_restants[index] = maxi(0, usages_restants[index] - 1)
	# 2. La casse du POUVOIR, après la dépense : l'usage a eu lieu, et c'est lui qui a pu le briser.
	var risque := 0
	if index >= 0 and index < power_break_chance_on_use.size():
		risque = power_break_chance_on_use[index]
	if risque > 0 and DiceUtils.random_int(1, 100) <= risque:
		compte_rendu["phrase"] = briser_le_pouvoir(index)
		return compte_rendu
	# 3. La réserve VIDÉE : c'est l'OBJET qui peut se détruire, selon son pourcentage.
	if charges_plafond > 0 and charges_actuelles <= 0 and detruire_si_vide > 0:
		if DiceUtils.random_int(1, 100) <= detruire_si_vide:
			compte_rendu["detruit"] = true
			compte_rendu["phrase"] = "%s se consume en servant : il n'en reste rien." % get_nom_affiche()
	return compte_rendu


## ⭐⭐⭐ ROULER LES CHARGES D'UN EXEMPLAIRE : la déclaration devient un état, UNE SEULE FOIS, quand
## l'objet entre en jeu (voir FicheEntite.rendre_objets_uniques). C'est ce qui donne à deux baguettes
## du même modèle des réserves différentes (« 3d10 »), et c'est aussi ce qui fige le N des pouvoirs
## journaliers — sans quoi un « 1d4 » se relancerait à chaque lecture.
##
## ⚠️ À NE PAS RELANCER sur un exemplaire qui vit déjà : son état est sa vérité.
func rouler_les_charges() -> void:
	charges_plafond = maxi(0, Formules.valeur(charges_max, 0))
	charges_actuelles = charges_plafond
	plafond_des_pouvoirs.clear()
	usages_restants.clear()
	for i in range(capacites_octroyees.size()):
		var regime := get_regime_de_pouvoir(i)
		if regime == GameConstants.REGIME_A_VOLONTE:
			plafond_des_pouvoirs.append(0)
			usages_restants.append(GameConstants.REGIME_A_VOLONTE)
		elif regime == GameConstants.REGIME_RESERVE:
			plafond_des_pouvoirs.append(0)
			usages_restants.append(0)
		else:
			plafond_des_pouvoirs.append(regime)
			usages_restants.append(regime)


## ⭐ « CASSER » UN POUVOIR, PAS L'OBJET : l'exemplaire porté est une COPIE (voir creer_copie), donc
## retirer le pouvoir de sa liste suffit — l'objet garde tout le reste (ses dégâts, ses bonus, ses
## autres pouvoirs) et perd celui-là, DÉFINITIVEMENT.
##
## ⚠️ Les tableaux sont PARALLÈLES à capacites_octroyees : on retire le MÊME index dans CHACUN, sinon
## les charges des pouvoirs suivants glisseraient sur les mauvais pouvoirs.
##
## Rend la phrase à annoncer — « le joueur ne doit pas croire à un bug ».
func briser_le_pouvoir(index: int) -> String:
	if index < 0 or index >= capacites_octroyees.size():
		return ""
	var pouvoir: FicheCapacite = capacites_octroyees[index]
	var nom_pouvoir := "son pouvoir"
	if pouvoir != null and not pouvoir.nom.is_empty():
		nom_pouvoir = pouvoir.nom
	capacites_octroyees.remove_at(index)
	if index < power_use.size():
		power_use.remove_at(index)
	if index < power_charge_cost.size():
		power_charge_cost.remove_at(index)
	if index < power_charges.size():
		power_charges.remove_at(index)
	if index < power_daily_recharge.size():
		power_daily_recharge.remove_at(index)
	if index < power_break_chance_on_use.size():
		power_break_chance_on_use.remove_at(index)
	if index < plafond_des_pouvoirs.size():
		plafond_des_pouvoirs.remove_at(index)
	if index < usages_restants.size():
		usages_restants.remove_at(index)
	return "%s se brise en libérant %s : l'objet perd ce pouvoir, mais reste utilisable." % [
		get_nom_affiche(), nom_pouvoir
	]


## ⭐ CE QUE LA RÉSERVE A À DIRE, en une ligne pour la fiche ou le journal : « 3 / 5 charges ».
## Vide quand l'objet n'a pas de réserve — un objet qui n'en a pas ne dit rien, comme partout ici.
func get_charges_texte() -> String:
	if charges_plafond <= 0:
		return ""
	return "%d / %d charges" % [charges_actuelles, charges_plafond]

# --- FONCTIONS UTILITAIRES ---

## Retourne le nom affiché selon si l'objet est identifié ou non
func get_nom_affiche() -> String:
	return nom if est_identifie else nom_non_identifie


## ⭐⭐ CE QU'ON LIT DE L'OBJET : sa description d'attente tant qu'il n'est pas reconnu (voir
## `description_non_identifiee`), la vraie une fois identifié — le pendant EXACT de get_nom_affiche.
## ⚠️ Un objet identifié, ou dont l'attente n'est pas écrite, rend la description complète.
func get_description_affichee() -> String:
	if est_identifie or description_non_identifiee.strip_edges().is_empty():
		return description
	return description_non_identifiee


## Copie possédable de l'objet, avec ses propres dictionnaires et tableaux.
## Un objet chargé depuis un .tres est un MODÈLE : si deux personnages le reçoivent
## tel quel, ils pointent vers la même Resource, et modifier l'exemplaire de l'un
## modifie celui de l'autre. Tout exemplaire possédé doit donc être une copie
## (voir FicheEntite.rendre_objets_uniques, appelé au chargement d'une fiche).
## ⭐⭐⭐ C'EST ICI QUE NAÎT L'EXEMPLAIRE, DONC C'EST ICI QUE SA RÉSERVE SE TIRE (voir
## rouler_les_charges) : TOUS les chemins qui donnent un objet à quelqu'un — artisanat, coffre de
## guilde, création de personnage, butin de voyage, chargement de partie, apparition d'un monstre —
## passent par une copie, et un seul tirage les couvre donc tous. Avant, la réserve n'était tirée qu'au
## chargement d'une partie : un bâton acheté ou fabriqué arrivait avec « 0 / 0 charges », inutilisable.
##
## ⚠️ UN MODÈLE GARDE SA DÉCLARATION INTACTE (rien de tiré) : c'est la copie qui vit, et deux copies du
## même `.tres` ont des réserves différentes — c'est voulu (« 3d10 »).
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
	copie.power_use = power_use.duplicate()
	copie.power_charge_cost = power_charge_cost.duplicate()
	copie.power_charges = power_charges.duplicate()
	copie.power_daily_recharge = power_daily_recharge.duplicate()
	copie.power_break_chance_on_use = power_break_chance_on_use.duplicate()
	copie.plafond_des_pouvoirs = plafond_des_pouvoirs.duplicate()
	copie.usages_restants = usages_restants.duplicate()
	copie.rouler_les_charges()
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

## ⭐⭐ VRAI POUR UNE ARME DE MÊLÉE — tout ce qui se frappe de PRÈS, par opposition à ce qui SE TIRE.
##
## ⚠️⚠️ LA SEULE DONNÉE QUI PUISSE LE DIRE EST LA PROPRIÉTÉ `ProprieteArme.DISTANCE`, posée sur la fiche par le
## catalogue — c'est MESURÉ (10 déc. 2026), pas supposé :
##   • la `portee` ne sépare RIEN : une hallebarde, une pique et un bâton sont à 2 comme les arcs, et les
##     43 armes à distance du catalogue y sont aussi — une règle « portée > 1 = à distance » retirerait sa
##     majoration à une hallebarde (c'est le test qui l'a attrapée, voir Tests/test_attaque_arme.gd) ;
##   • la CARACTÉRISTIQUE non plus : l'arc long et les deux arbalètes du catalogue frappent à la FORCE, comme
##     une grande hache (l'import 5e ne pose pas l'`effet_ability` des arcs).
##
## ⚠️ TANT QUE LA PROPRIÉTÉ N'EST PAS POSÉE SUR LE CATALOGUE, un repli mesuré prend le relais : une arme TENUE
## À DEUX MAINS qui frappe à la DEXTÉRITÉ se tire. C'était vrai de la SEULE arme du catalogue dans ce cas
## (121 armes à deux mains, 1 seule en Dextérité) — et le repli ne regarde QUE les armes à deux mains, donc
## jamais une rapière, qui reste une arme de mêlée à une main. Il tombe de lui-même dès que la propriété est
## posée, et c'est `est_de_melange()` qui est le seul endroit à le lire.
##
## Ce que ça décide : la majoration de deux mains (`FicheEntite.get_modificateur_degats_arme`) — un arc compte
## UNE fois sa Dextérité, une hallebarde une fois et demie sa Force.
func est_de_melange() -> bool:
	if not est_une_arme():
		return false
	if possede_propriete(GameConstants.ProprieteArme.DISTANCE):
		return false
	return not (
		emplacement == GameConstants.SlotType.DEUX_MAINS
		and effet_ability == GameConstants.Abilities.DEXTERITY
	)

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
	# ⭐⭐⭐ UN BOUCLIER SE PORTE AUSSI DANS LA DROITE, EN d100 (16 déc. 2026, demande de l'auteur : « en d100 on
	# est capable normalement d'équiper deux boucliers (un dans chaque main) pour augmenter d'autant plus sa
	# défense, en contrepartie l'attaque de base devient indisponible (bouton grisé) hors pour le moment on ne
	# peut pas le faire »).
	#
	# ⚠️⚠️ LE DÉFAUT MESURÉ : cette fonction n'ouvrait la gauche qu'à une ARME, et le bouclier — déclaré MAIN_G —
	# restait enfermé dans SA main. Le second ne s'ajoutait donc pas au premier : il le REMPLAÇAIT, et la fiche ne
	# pouvait pas en porter deux.
	#
	# ⚠️ C'EST LA MÊME FRONTIÈRE DE SYSTÈME QUE LA DEUXIÈME ARME JUSTE AU-DESSUS, et pour la même raison : c'est
	# une règle du classeur (le d100), là où le d20 ne fait rien d'un second bouclier.
	if slot == GameConstants.SlotType.MAIN_D and emplacement == GameConstants.SlotType.MAIN_G:
		if type != GameConstants.TypeItem.BOUCLIER:
			return false
		return GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20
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
	_ajouter_modificateur(morceaux, "RM états", bonus_statuts_resistance)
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
			noms.append(DefinitionsPersonnage.nom_de_classe(classe))
		morceaux.append("Classes : " + ", ".join(noms))

	if not races_autorisees.is_empty() and not (GameConstants.Races.ALL in races_autorisees):
		var noms := PackedStringArray()
		for race in races_autorisees:
			noms.append(DefinitionsPersonnage.nom_de_race(race))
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

## ⚠️⚠️ `peut_etre_utilise_par` A ÉTÉ RETIRÉE (10 déc. 2026) : c'était une SECONDE règle du port d'un objet,
## plus courte que la vraie — elle ignorait le groupe de classes et les prérequis de caractéristiques — et
## c'est elle que `FicheEntite.equiper_item` appelait. Un objet réservé à un groupe, ou demandant Force 15,
## s'équipait donc quand même. La règle est `raison_de_ne_pas_porter` (voir plus haut dans ce fichier) : une
## seule fois, et elle dit pourquoi elle refuse. Rien n'a besoin d'une version sans personnage : un écran a
## toujours la fiche sous la main.
