@tool
class_name DefinitionClasse
extends Resource


## Menus que cette définition propose à l'éditeur, calculés depuis leur catalogue.
##
## Le script est `@tool` pour cette seule raison : l'inspecteur ne construit pas d'instance d'un script qui ne l'est
## pas et n'appellerait donc jamais cette fonction. Quatre champs, quatre catalogues : les types du bonus de
## sauvegarde (`Statuts.get_vocabulaire_du_bonus_de_sauvegarde`), les familles d'armes
## (`GameConstants.CATEGORIES_D20`), les compétences enseignées (`GameConstants.get_ids_des_competences`) et les
## dons de `CatalogueCapacites` — celui que lit `FicheEntite.get_candidats_choix` quand `dons_disponibles` est vide,
## et qui se charge en entier une fois par processus.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		# La croissance du DD est une formule : le menu propose les règles connues et le champ reste ouvert
		# (voir MenusDeLInspecteur).
		"scaling_dd":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CROISSANCES_DE_DD)
		"terme_attaque":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.TERMES_D_ATTAQUE)
		"bonus_sauvegarde_contre":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_du_bonus_de_sauvegarde())
		"armes_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_D20)
		"competences", "competences_de_classe":
			MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids_du_systeme(int(systeme)))
		"dons_disponibles":
			MenusDeLInspecteur.completer_le_menu(propriete, _les_identifiants_des_dons())
		# Les tables d'XP que plusieurs classes PARTAGENT (`GameConstants.XP_TABLES_PREREGLEES`).
		"xp_table_prereglee":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_tables_xp())
		# Clés d'un dictionnaire nommées par leur catalogue : les caractéristiques du SYSTÈME de la classe (la
		# même liste que celle de ses points à répartir) et les trois jets de `GameConstants.SAUVEGARDES`. Une
		# clé fausse y est silencieuse.
		"points_de_depart", "exigences", "modificateurs_stats":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_stats_du_systeme(int(systeme)))
		"sauvegardes", "sauvegardes_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.SAUVEGARDES)
		# Les deux dictionnaires d'usages parlent des capacités QUE CETTE CLASSE ACCORDE (`capacites`), pas
		# de celles du catalogue (voir `FicheEntite`).
		"usages_depart", "croissance_usages":
			MenusDeLInspecteur.completer_le_menu(propriete, _mes_capacites())
		# `modificateurs_stats`, `competences` et `sauvegardes` sont DEMI-TYPÉS : `Dictionary[String, Variant]`
		# annonce ses clés (menu de clés, faute impossible) et laisse ses VALEURS libres, donc l'inspecteur
		# accepte toujours une formule ou une table.


## Identifiants des dons du système de cette classe tels que le catalogue des capacités les connaît : le pool
## où puise la montée de niveau quand `dons_disponibles` est vide. Un catalogue sans don rend une liste vide,
## sur laquelle `MenusDeLInspecteur` ne touche à RIEN.
func _les_identifiants_des_dons() -> Array[String]:
	return CatalogueCapacites.get_identifiants_par_categorie("Don", int(systeme))


## Identifiants des capacités que cette classe accorde, quel que soit le niveau : `capacites` est un
## `{ niveau: [identifiants] }` et un menu d'usages veut la liste complète. L'aplatissement précède le
## dédoublonnage : un pouvoir accordé à deux niveaux serait sinon proposé deux fois.
func _mes_capacites() -> Array[String]:
	var toutes: Array = []
	for niveau in capacites:
		var liste: Variant = capacites[niveau]
		if liste is Array:
			toutes.append_array(liste)
	return MenusDeLInspecteur.identifiants_des_capacites(toutes)

## Définition d'une classe, côté MOTEUR : dé de vie, progressions (attaque, sauvegardes,
## mana, SP, emplacements de sorts), capacités apprises et règles de montée de niveau.
##
## C'est elle qui décide de son style de magie (mana, emplacements, mixte), de sa mémorisation, de ses
## réserves et de son plafond de niveau. Les tables sont construites EN CODE
## (Engine/fiches/definitions_personnage.gd) comme DÉFAUT ; un fichier de `Resources/Classes` REMPLACE
## cette construction pour le même identifiant : le .tres fait foi dès qu'il existe.
##
## Convention des tables : index 0 = niveau 1 du personnage. Les tableaux courts sont
## tolérés (clampés).

const NIVEAUX_MAX: int = 10
const NIVEAUX_SORTS: int = 9


## --- Identité ---
@export var id: GameConstants.Classes = GameConstants.Classes.ALL
## Le nom de la classe, tel que le joueur le lit (création de personnage, fiche, écrans).
@export var nom: String = "Aventurier"
## L'abréviation du nom (trois lettres), pour les tableaux d'écran où la place est comptée :
## « Gue N1 » plutôt que « Guerrier · niveau 1 ». VIDE = le code décide (voir
## GameConstants.get_abrege_classe).
@export var abrege: String = ""
## Le dé de vie de la classe (« 1d8 ») : ce qu'un niveau lui rapporte de PV.
@export var de_vie: String = "1d8"
## Valeurs de départ des caractéristiques : `{ String: String }`, clé = caractéristique du MOTEUR
## (« force », « dexterite », « agilite », « constitution », « intelligence », « mental », et « chance »
## qui n'existe qu'en d20), valeur = FORMULE lue par DiceUtils (« 1d6+4 » ou un nombre comme « 7 »).
##
## Remplace la BASE (`GameConstants.get_base_sans_repartition`) ; la race et `modificateurs_stats`
## s'ajoutent toujours par-dessus. VIDE = la base seule. Un DÉ se relançant à chaque lecture,
## `rouler_les_points_de_depart` tire ces formules une seule fois, à la naissance du personnage.
@export var points_de_depart: Dictionary[String, String] = {}
## 0 = pas de plafond. C'est CE champ qui décide : une race peut écrire le sien
## (DefinitionRace.niveau_max), et quand les deux existent c'est le plus bas qui s'applique.
@export var niveau_max: int = 0
## Bonus de sauvegarde contre certains types : `{ String: int }`, clé = type VISÉ, valeur = MONTANT,
## SIGNE COMPRIS (« +2 contre la peur, -1 contre le feu » = `{ "fear": 2, "feu": -1 }`).
##
## Les clés parlent la langue des effets (voir `EffetCapacite.types_vises`) : identifiants d'ÉTATS
## (« poison », « fear »), types de dégâts (« feu », « froid »), mots libres (« spell », « objet »…),
## et `tout` (`GameConstants.MOT_DE_TOUS_LES_TYPES`) pour TOUTES les sauvegardes. Le menu se calcule
## depuis `Statuts.get_vocabulaire_du_bonus_de_sauvegarde` (voir `MenusDeLInspecteur`).
##
## VIDE = la classe ne dit rien. Lu par `FicheEntite.get_bonus_de_sauvegarde_contre` et jugé par
## `ReglesD20.le_bonus_contre_types`, il s'additionne à ceux de la race et des objets.
@export var bonus_sauvegarde_contre: Dictionary[String, int] = {}

## --- Déplacement ---
## Ce que cette classe ajoute au pas de ses membres.
##
## S'ajoute à `DefinitionRace.deplacement_base` (6 par défaut) et AVANT les objets et les effets ; la
## somme est faite à un seul endroit, `FicheEntite.get_vitesse_cases_totale`, seul chiffre lu par le
## plateau (`ReglesTactiques.points_de_mouvement`). Peut être NÉGATIF (une classe lourde se déplace
## moins vite).
##
## Lu en direct sur la définition, jamais recopié sur la fiche.
@export var modificateur_deplacement: int = 0

## --- Magie ---
## Comment cette classe paie ses capacités (voir GameConstants.StyleMagie).
@export var style_magie: GameConstants.StyleMagie = GameConstants.StyleMagie.MANA
## Doit-elle préparer ses sorts (voir FicheEntite.memoriser) ?
@export var memorisation_requise: bool = false
## Vraie : la classe connaît toute sa liste et la fiche se remplit seule (voir
## FicheEntite.appliquer_sorts_de_liste) ; `choix_sorts` ne lui ouvre aucun choix. Fausse (le défaut) :
## elle apprend sort par sort, comme un mage qui remplit son grimoire.
@export var connait_toute_sa_liste: bool = false
## Autorise la classe à enrichir son grimoire grâce à un OBJET — le parchemin qu'on recopie (voir
## FicheItem.sorts_recopiables). Fausse (le défaut) : un objet ne lui apprend rien.
@export var peut_enrichir_son_grimoire: bool = false

## --- L'attaque sournoise (voir Discretion) ---
## Ce qu'une classe ajoute aux dégâts d'un coup porté depuis la cachette.
##
## C'est une FORMULE où le mot `niveau` est remplacé par le niveau du personnage avant évaluation :
## « 1d6 », « 2+niveau », « niveau/2 » (voir Discretion.get_attaque_sournoise). VIDE = la classe n'en
## a pas ; la fiche du personnage peut ajouter la sienne (`FicheEntite.attaque_sournoise`).
@export var attaque_sournoise: String = ""

## --- Progressions (index 0 = niveau 1) ---
## Une progression s'écrit en TABLE ou en FORMULE citant `niveau` (« 2+niveau/4 », « 1d6+niveau »),
## toutes deux lues par `_valeur` via `Formules.valeur_de_progression`. Un DÉ dans une formule se
## relance à CHAQUE lecture : bon pour ce qui se gagne (« +1d4 par niveau », voir get_gain_mp), faux
## pour un TOTAL relu plusieurs fois. Valable pour `attaque`, `attaques`, `mana`, `sp` et chaque valeur
## de `sauvegardes` ; `emplacements` a son propre lecteur (`_motif_du_niveau`, voir `get_emplacements`).
##
## `attaque` est la progression d'attaque de la classe, VIDE par défaut : c'est elle que lit la 3e
## édition (`FicheEntite.get_terme_edition`) et elle accepte table ou formule — « niveau » pour le
## combattant, « niveau * 3 / 4 » pour le clerc, « niveau / 2 » pour le magicien (voir
## `GameConstants.PROGRESSIONS_D_ATTAQUE_3E`). Une classe qui ne déclare rien ne gagne rien.
@export var attaque: Variant = []

## Ce que l'édition ajoute à l'attaque : le TERME, en donnée, comme la croissance du DD.
##
## L'attaque se lit partout de la même façon : le TERME (ce champ, ou celui de la FICHE, qui l'emporte)
## PLUS la TABLE de la classe (`attaque` ci-dessus). Ce que chaque édition y écrit :
##
##   • 3e : RIEN — le vide vaut 0, seule la TABLE parle ;
##   • 4e : « niveau / 2 » ;
##   • 5e : le bonus de maîtrise (« 2 + (niveau - 1) / 4 », la constante du DD).
##
## VIDE par défaut. Le menu propose les formules connues (`GameConstants.TERMES_D_ATTAQUE`) sans
## enfermer le champ.
@export var terme_attaque: String = ""
## Combien de coups porte une action « attaquer avec une arme », index 0 = niveau 1.
## Voir combat.gd (executer_et_annoncer_salve) et FicheEntite.get_nb_attaques().
@export var attaques: Variant = [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1]
## Jets de sauvegarde : `{ String: Array|String }`
##
##    • CLÉ — le nom de la sauvegarde : « vigueur », « reflexe » ou « volonte » (le vocabulaire de
##      `GameConstants.TypeSauvegarde`, en minuscules), seul endroit qui les nomme.
##    • VALEUR — la SUITE des valeurs : un `Array` dont l'index 0 est le NIVEAU 1 (même convention que
##      `attaque` et `attaques` ci-dessus) — ou une FORMULE citant `niveau` (« 2+niveau/4 »).
##    • Exemple : `{ "vigueur": [2, 3, 4], "reflexe": "niveau/4", "volonte": [0, 0, 0] }`
## Les clés ont leur menu ; une faute y est silencieuse (« viguer », « volontee »).
@export var sauvegardes: Dictionary[String, Variant] = {}
## Réserves utilisées quand les capacités coûtent MP / SP : `mana` porte la MAGIE (les MP) et `sp`
## l'ENDURANCE (les SP, que les écrans appellent « stamina »).
##
## FORME : `Array|String`
##    • la SUITE des valeurs par niveau de personnage (index 0 = NIVEAU 1), comme `attaque` :
##      `[0, 4, 9, 15]`. C'est la VALEUR TOTALE de la réserve à ce niveau, pas ce qu'elle gagne : c'est
##      `get_gain_mp` / `get_gain_sp` qui font l'écart entre deux niveaux ;
##    • ou une FORMULE citant `niveau` (« 4+niveau*2 »), lue par le même lecteur que les progressions ;
##    • VIDE (le défaut) = pas de table : la réserve ne monte que par son DÉ (`de_mp` / `de_sp`) et par la
##      croissance, et elle n'existe pas au niveau 1.
@export var mana: Variant = []
## La table des SP (l'endurance) par niveau de personnage — les mêmes DEUX formes que `mana` juste au-dessus.
@export var sp: Variant = []
## Emplacements de sorts. DEUX FORMES dans ce même champ, séparées par la PREMIÈRE ENTRÉE (voir
## get_emplacements) :
##
## FORME A — une LIGNE par NIVEAU DE PERSONNAGE, chaque ligne portant les neuf nombres :
##    `[ [2,0,0], [3,0,0], [3,2,0] ]` = « niveau 1 : deux sorts de niveau 1 ; niveau 3 : trois de
##    niveau 1 et deux de niveau 2 ».
##
## FORME B — une ENTRÉE par NIVEAU DE SORT, chacune une RÈGLE lue au niveau du PERSONNAGE : un ENTIER,
## un MOTIF `{debut, depart, tous_les, max}`, ou une FORMULE citant `niveau` (voir `_motif_du_niveau`).
## Exemple : `[ "min(5, max(0, 2+niveau))", "min(5, max(0, (niveau-1)/2))" ]`. Le motif
## `{ "debut": 5, "depart": 1, "tous_les": 2, "max": 3 }` = « les emplacements de ce niveau de sort
## arrivent au niveau 5, on en a 1 tout de suite, puis un de plus tous les deux niveaux, sans jamais
## dépasser 3 » ; `"min(3, max(0, (niveau-3)/2))"` dit la même chose (la division tronque vers zéro,
## d'où le 3 et non le 5).
##
## La division TRONQUE VERS ZÉRO (comme le `Fix()` du classeur) : `(5-5)/2` vaut 0, et `(4-5)/2` aussi.
@export var emplacements: Array = []

## Emplacements bonus de la caractéristique d'incantation, sous forme de FORMULE personnalisable.
##
## Formule de référence : `max(0, (4 + mod_incantation - niveau_slot) / 4)`. Mots disponibles :
## `mod_incantation` (modificateur de la caractéristique d'incantation du lanceur), `niveau_slot` (niveau
## du sort dont on compte les emplacements, 1 à 9), `niveau` (niveau du PERSONNAGE) et les mots de
## caractéristiques, `MOD_INT` compris (voir `Formules`), plus `min`/`max`, parenthèses et `+ - * /`
## (division ENTIÈRE, tronquée vers zéro). Exemples : +1 → 1 emplacement de niveau 1 ; +5 → 2 de niveau 1
## et 1 pour les niveaux 2 à 5 ; +9 → 3 de niveau 1, 2 des niveaux 2 à 5, 1 des niveaux 6 à 9.
##
## VIDE (le défaut) = règle éteinte, allumée CLASSE PAR CLASSE (ou par voie). Trois garde-fous, tous dans
## `FicheEntite.get_bonus_d_emplacements`, seule porte : il faut déjà au moins un emplacement de ce niveau
## (une classe sans table d'emplacements n'en reçoit donc aucun) ; une CARACTÉRISTIQUE D'INCANTATION doit
## être écrite, sinon `mod_incantation` n'existe pas ; le résultat est plafonné à zéro par la fiche.
##
## Lu en direct, jamais rangé dans la table : le bonus suit le modificateur du moment.
@export var formule_des_emplacements_bonus: String = ""
## --- Compétences et système de règles ---
## Bonus de compétence que la classe apporte : `{ String: int|String }` — clé = identifiant de la
## compétence (`GameConstants.COMPETENCES` : « perception », « crochetage », « athletisme »…), valeur =
## le bonus, un int (peut être négatif) ou une FORMULE citant `niveau`.
## Exemple : `{ "perception": 1, "crochetage": "2+niveau/3" }`. Les clés ont leur menu.
##
## La fiche relit ce champ À CHAQUE MONTÉE (voir FicheEntite.appliquer_competences_de_naissance, qui
## travaille par écart et se rejoue sans rien doubler) : un bonus en nombre ne bouge jamais, un bonus en
## formule suit le niveau. Lu par `get_competence` via `valeur_de(...)`.
@export var competences: Dictionary[String, Variant] = {}
## Liste des compétences de la classe, par leur identifiant (voir GameConstants.COMPETENCES) :
## c'est dedans que le joueur CHOISIT (4e et 5e) et ce que la classe a le droit de monter (3e).
## Vide = la classe n'enseigne rien : elle ne touche alors qu'aux compétences que son archétype lui
## donne en bonus fixes.
@export var competences_de_classe: Array[String] = []
## 3e ÉDITION : les POINTS de compétence que la classe reçoit à CHAQUE niveau (le premier niveau en
## donne quatre fois plus, comme le livre — voir FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU).
## 0 = la classe ne distribue rien.
@export var points_competences_par_niveau: int = 0
## 4e ET 5e ÉDITIONS : le nombre de compétences que le joueur CHOISIT dans la liste ci-dessus, une fois
## pour toutes à la création. La 4e donne un « entraînement » (+5 fixe), la 5e un degré de maîtrise (ou
## son double en expertise). 0 = aucun choix.
@export var competences_maitrisables: int = 0
## La DEMI-MAÎTRISE : un TRAIT de classe, qui ne se choisit JAMAIS — le barde connaît la moitié de la
## maîtrise sur tout ce qu'il ne maîtrise pas (« touche-à-tout »), dans sa liste de classe comme en
## dehors. Lu par FicheEntite.get_degre_competence.
@export var demi_maitrise: bool = false
## Les EXPERTISES : combien la classe en laisse choisir, PAR NIVEAU — `{ int: int }`, clé = un NIVEAU
## de personnage, valeur = le nombre d'expertises accordées (exemple `{ 1: 1, 6: 1 }` pour le voleur).
## Une expertise se choisit PARMI les compétences DÉJÀ maîtrisées et double la maîtrise (voir
## FicheEntite.get_terme_edition). Vide = aucune case d'expertise n'est offerte.
@export var expertises: Dictionary[int, int] = {}
## Le système de règles avec lequel cette classe se joue : celui du JEU
## (GameConstants.SYSTEME_DE_REGLES) ; une définition d'un autre système ne doit pas être utilisée.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## L'ÉDITION du d20 avec laquelle cette classe se joue (voir GameConstants.EditionD20) : elle décide de
## ce que le NIVEAU ajoute aux nombres. Elle est RECOPIÉE sur la fiche à la création et c'est la fiche
## qui fait foi en jeu, pour qu'un personnage de 3e et un de 5e se battent dans le même combat.
@export var edition: GameConstants.EditionD20 = GameConstants.EditionD20.EDITION_5
## La progression d'attaque de la 3e édition se lit dans le champ `attaque` de la classe : ni champ dédié
## ni énuméré — « niveau » (le combattant), « niveau * 3 / 4 » (le clerc), « niveau / 2 » (le magicien),
## ou toute autre formule, et une formule VIDE vaut 0 (le défaut). `FicheEntite.get_terme_edition` rend
## `terme_attaque` PLUS cette table, quelle que soit l'édition : en 3e le terme est vide et la table fait
## tout, en 4e et 5e la table est vide et c'est le terme qui parle. Elle est LUE, jamais gravée dans
## `FicheEntite.bonus_attaque`.
##
## Les sauvegardes MAÎTRISÉES de la classe : deux sauvegardes en 5e édition, et c'est le seul endroit d'où
## vient ce maître-mot. Les autres éditions ont la table `sauvegardes` qui porte tout.
@export var sauvegardes_maitrisees: Array[String] = []

## Les familles d'armes que cette classe sait manier, écrites avec les MÊMES MOTS que
## `GameConstants.CATEGORIES_D20` et `FicheItem.d20_categories` ; le menu se calcule depuis cette
## constante (voir `_validate_property` en tête de fichier et `MenusDeLInspecteur`).
##
## Une arme qu'une classe doit manier SEULE — ou qui lui est interdite — se règle sur l'OBJET
## (`FicheItem.classes_autorisees`) ; c'est par une CAPACITÉ qu'un personnage apprend une famille de
## plus. Liste VIDE = la classe n'enseigne rien : ce qu'un personnage sait manier est l'UNION de sa
## race, de sa classe et de ses dons (voir `FicheEntite.maitrise_la_famille_d_arme`).
##
## Une arme SANS FAMILLE (liste vide sur l'arme) n'est JAMAIS pénalisée ; une arme qui en porte
## PLUSIEURS est maniée dès qu'UNE d'elles est ici (test en « OU », d'où les groupements génériques).
##
## Lue par les trois éditions via `FicheEntite.get_ajustement_de_maitrise_de_l_arme` : la 5e retire son
## bonus de maîtrise à l'arme inconnue, la 4e ajoute le bonus de l'arme connue, la 3e donne −4.
@export var armes_maitrisees: Array[String] = []

## --- Création ---
## Statistiques minimum pour embrasser la classe : `{ String: int }` — clé = nom d'une caractéristique
## (`GameConstants.CARACTERISTIQUES` : « force », « intelligence »…), valeur = le MINIMUM exigé.
## Exemple : `{ "force": 9, "constitution": 8 }`
@export var exigences: Dictionary[String, int] = {}


## La dotation de la classe : ce qu'elle remet à l'aventurier qui l'embrasse — l'épée du guerrier, le
## grimoire du mage — en plus de son or. Une entrée par marchandise :
##    • « item » — la ressource `FicheItem` (obligatoire : une ligne sans objet est ignorée) ;
##    • « quantite » — un int : les exemplaires remis (0 ou absent = 1).
##    • Exemple : `{ "item": <FicheItem>, "quantite": 1 }`
##
## Les pièces sont remises NON VENDABLES (`sellable = false`, posé sur la COPIE et non sur la ressource :
## voir CreationPersonnage.donner_l_equipement_de_depart), sinon les revendre donnerait de l'or infini.
## Elles restent jetables (voir FicheItem.peut_etre_jete).
@export var equipement_de_depart: Array[Dictionary] = []


## Le PROFIL DE DÉPART que la classe impose : `{ String: int|String }` — clé = nom d'une caractéristique
## (« force », « mental »…), valeur = le modificateur appliqué (peut être négatif, sur la même échelle
## que ceux d'une race) ou une FORMULE citant `niveau`. Exemple : `{ "force": 2, "mental": -1 }`.
## Avec la création « aucune répartition » du d100 (GameConstants.MethodeCaracteristiques.AUCUNE), la
## fiche part de la base (10) et cette table fait tout ; vide pour une classe d20.
##
## La fiche relit ce champ À CHAQUE MONTÉE, par ÉCART entre les deux niveaux (voir
## FicheEntite._appliquer_profil_de_classe) : un profil écrit en nombres ne bouge pas. Les VALEURS
## restent `Variant` pour accepter une formule (« 2+niveau ») ; les CLÉS ont leur menu.
@export var modificateurs_stats: Dictionary[String, Variant] = {}
## Capacités gagnées par niveau : `{ int: Array }` — clé = un NIVEAU de personnage, valeur = la LISTE
## des identifiants de capacités gagnées à ce niveau (ceux du catalogue de pouvoirs).
## Exemple : `{ 2: ["sneak_attack"], 5: ["second_wind", "action_surge"] }`
##
## CLÉS ENTIÈRES : « quatre » ou « niv. 4 » n'ont pas leur place. Les valeurs restent des tableaux :
## `Dictionary[int, Array]` est la seule forme que GDScript accepte pour un dictionnaire de listes (une
## collection typée IMBRIQUÉE est refusée par le moteur).
@export var capacites: Dictionary[int, Array] = {}
## Les sous-classes que cette classe ouvre, par leurs IDENTIFIANTS : `Array[String]` du catalogue
## `Resources/SousClasses`. Vide = la classe n'en ouvre aucune, et aucun choix ne s'ouvre jamais.
##
## C'est la classe qui dit qui elle peut devenir ; le NIVEAU du choix vit sur la SOUS-CLASSE
## (`DefinitionSousClasse.niveau`), qui est une règle de la sous-classe.
##
## La sous-classe déclare en retour sa classe parente (`classe_parente`) : garde-fou contre la double
## déclaration, `DefinitionsPersonnage.get_sous_classes_de_classe` lit les deux et signale une
## incohérence.
@export var sous_classes: Array[String] = []
## Les usages journaliers de naissance : `{ String: int }` — clé = identifiant de la capacité, valeur =
## le nombre d'utilisations par jour à la NAISSANCE (colonnes « Daily » / « DailyMax » de party_data.tsv).
## Le pouvoir-SIGNATURE d'une classe du classeur (le « Earth » de Chaz, le « Recover » des androïdes) est
## connu dès le niveau 1 avec ce nombre ; un pouvoir journalier appris EN COURS DE PARTIE démarre, lui, à
## une seule utilisation. Exemple : `{ "earth": 3, "recover": 1 }`
@export var usages_depart: Dictionary[String, int] = {}
## Croissance des usages journaliers (« DailyGrowth » de la feuille) : `{ String: int }` — clé =
## identifiant de la capacité, valeur = la CHANCE en pour cent (0 à 100) de gagner une utilisation de
## plus à chaque niveau SUIVANT celui de l'apprentissage. Exemple : `{ "crosscut": 65 }`
##
## Donnée de CLASSE, jamais de capacité : le même Spark vaut 65 % pour Wren et 60 % pour Demi. À ne pas
## confondre avec `FicheCapacite.usages_max`, valeur de repli quand la fiche ne dit rien (voir
## FicheEntite.usages_max_capacites).
@export var croissance_usages: Dictionary[String, int] = {}
## Le modificateur de Constitution s'ajoute-t-il aux PV gagnés à la montée ?
@export var pv_bonus_constitution: bool = false

## --- Les choix d'un niveau ---
## Combien de DONS le joueur choisit à ce niveau : `{ int|String: int|String }` — clé = un NIVEAU de
## personnage, ou le mot `"tous_les"` pour un RYTHME (`{ "tous_les": { "debut": 12, "tous_les": 4,
## "depart": 1 } }`, voir get_nb_choix_dons) ; valeur = le nombre de dons, int ou FORMULE citant `niveau`.
## Exemple : `{ 4: 1, 8: 1, 12: 1 }`. La fiche ouvre alors un choix « en attente », tranché par l'écran de
## la fiche, liste triée avec ce que le personnage possède déjà (voir FicheEntite.get_candidats_choix).
##
## CLÉS LIBRES, et c'est obligatoire : un `Dictionary[int, Variant]` REFUSE le mot « tous_les » et
## l'assignation est alors ignorée EN SILENCE. L'éditeur de données, lui, ne sait pas éditer un
## dictionnaire libre — il le dit au lieu d'écraser ses valeurs.
@export var choix_dons: Dictionary = {}
## Combien de sorts le personnage doit CONNAÎTRE à ce niveau — le TOTAL de son grimoire, pas ce qu'il
## apprend à ce niveau : pendant de `choix_dons` pour un lanceur qui puise dans son grimoire, et complément
## de `capacites`. Ce qui lui est PROPOSÉ est la DIFFÉRENCE avec ce qu'il connaît déjà (voir
## `get_sorts_dus` et FicheEntite.get_nb_sorts_a_choisir) :
##   • `{ "tous_les": "4+2*niveau" }` — 6 sorts à connaître au niveau 1, 8 au niveau 2 ;
##   • `{ 1: 2, 3: 4, 5: 6 }` — le palier le plus récent REMPLACE le précédent. Une table de DONS, elle,
##     s'additionne (voir `choix_dons`).
##
## FORME : `{ int|String: int|String }` — clé = un NIVEAU de personnage, ou `"tous_les"` pour un RYTHME
## (même vocabulaire que le motif `{debut, depart, tous_les, max}`) ; valeur = le TOTAL dû, int ou FORMULE
## citant `niveau`. CLÉS LIBRES, comme `choix_dons` : le type entier interdirait le mot « tous_les ».
@export var choix_sorts: Dictionary = {}
## Les dons que cette classe propose (identifiants du catalogue). Vide = tout le catalogue des
## dons du système.
@export var dons_disponibles: Array[String] = []
## Les sorts que cette classe propose (identifiants du catalogue). Vide = tout le grimoire du
## système.
@export var sorts_disponibles: Array[String] = []

## --- Réserves de départ ---
## Le classeur du d100 donne les PV et les TP du NIVEAU 1 en clair (Chaz 25 PV / 10 TP, Gryz 36 / 6,
## Rune 18 / 32) : une valeur fixe ici prend le pas sur les règles normales. 0 = pas de valeur fixe : les
## PV viennent du dé de vie maximisé (+ Constitution si `pv_bonus_constitution`) et les TP de `mana`.
@export var pv_depart: int = 0
## Les TP DE DÉPART : la valeur fixe de niveau 1 de la réserve magique, comme `pv_depart` pour les PV. 0 = pas de valeur fixe (les TP viennent alors de la table `mana`).
@export var tp_depart: int = 0
## Le DÉ d'une réserve, gagné à CHAQUE niveau et écrit comme le dé de vie : « 1d4 » fait gagner 1 à 4
## points de magie par montée. Le d100 appelle cette réserve des TP (même réserve, seul l'affichage
## change : GameConstants.get_nom_reserve_magie).
##
## Il prend le relais de la TABLE `mana` quand celle-ci n'est pas écrite. Vide (le défaut) = la réserve
## ne monte que par la table ou par la CROISSANCE, et elle n'existe pas au niveau 1.
@export var de_mp: String = ""
## Le dé des SP (la réserve d'endurance), sur le même principe que `de_mp`.
@export var de_sp: String = ""
## Les SP de DÉPART : l'équivalent de `pv_depart` et `tp_depart` pour l'endurance — une valeur
## fixe au niveau 1, qui passe avant la table `sp` et le dé `de_sp`. 0 = rien de fixe.
@export var sp_depart: int = 0

## --- La montée de niveau ---
## Ce qui se lance à chaque niveau : les dés de PV, de réserve magique et de SP, et la façon dont les
## CARACTÉRISTIQUES grandissent. Le TYPE de la ressource EST le choix :
##
##   • CroissanceD100 — les POURCENTAGES du classeur (85 % de +1, 15 % de +2, sinon rien) ;
##   • CroissanceFixe — des gains FIXES par niveau (« +1 en Force à chaque niveau ») ;
##   • CroissanceParPoints — des POINTS que le joueur RÉPARTIT tous les N niveaux : la croissance
##     n'écrit rien elle-même, elle ouvre un choix (voir get_points_de_caracteristiques) ;
##   • CroissanceParFormule — une FORMULE par caractéristique, lue au NIVEAU ATTEINT : « 1 », « niveau/4 »,
##     « min(3, max(0, (niveau-2)/3)) ».
##
## `null` = AUCUNE croissance : les réserves viennent des tables (mana / sp) et les PV du dé de vie,
## comme les classes d20 actuelles. La marche à suivre à la montée se décide sur le SYSTÈME de la
## classe, jamais sur la présence d'une croissance.
@export var croissance: Croissance = null

## La caractéristique qui NOURRIT les réserves : son modificateur s'ajoute, à chaque niveau, à la
## réserve magique et aux SP que la classe possède vraiment. `NONE` (le défaut) = aucun
## bonus, exactement l'équivalent de `pv_bonus_constitution` pour les points de vie.
@export var caracteristique_incantation: GameConstants.Abilities = GameConstants.Abilities.NONE

## La croissance du DD des sorts de cette classe, en FORMULE : la règle GÉNÉRALE de tous ses lanceurs.
## VIDE par défaut, comme la 3e édition : « niveau / 2 », « niveau », DD_BONUS_DE_MAITRISE — ou toute
## autre règle, le champ est ouvert (voir GameConstants.CROISSANCES_DE_DD).
##
## Le SPÉCIFIQUE l'emporte : une capacité ou un effet qui déclare la sienne la garde (voir
## EffetCapacite.scaling_dd). `dd_fixe` n'existe pas ici : une difficulté ÉCRITE appartient à une capacité
## de monstre ou d'objet, jamais à une classe dont les sorts suivent leur lanceur.
@export var scaling_dd: String = ""

## --- Disponibilité ---
## Pour RETIRER une classe du jeu, ne commente JAMAIS son entrée dans l'énuméré : les valeurs sont
## séquentielles et les sauvegardes stockent l'index (tout ce qui suit se rebrancherait), et le code qui
## la nomme ne compilerait plus. La mettre ici à `false` : elle garde son identifiant et ses tables mais
## disparaît des listes proposées.
@export var disponible: bool = true

## La proposition au joueur, à ne pas confondre avec `disponible` juste au-dessus :
##   • `disponible = false` → la classe QUITTE LE JEU : elle n'existe plus pour personne ;
##   • `proposable = false`  → la classe EXISTE (les monstres s'en servent, une race peut l'autoriser,
##     les sauvegardes la portent) mais ne se propose JAMAIS à la création.
##
## C'est le cas des créatures : leur dé de vie, leurs tables et leur montée de niveau sont ceux d'une
## vraie classe, dont le bestiaire a besoin. Lu par CreationPersonnage.get_classes_jouables.
@export var proposable: bool = true

## Cette définition est-elle une CLASSE DE MONSTRE (le Monstre du d20, les cinq archétypes du d100 —
## Minion, Elite, Champion, Caster, Boss) ? Une classe de monstre existe pour le bestiaire et ne se propose
## jamais comme classe de héros. La règle est une DONNÉE de la fiche, jamais une table du code.
@export var est_un_monstre: bool = false


## ==============================================================================
## LECTURE DES TABLES
## ==============================================================================

## L'abréviation à afficher : celle que la RESSOURCE écrit, sinon les trois premières lettres de SON nom.
## Sans nom, il n'y a pas d'abréviation à inventer : `DefinitionsPersonnage.abrege_de_classe` répond
## alors, et signale la ressource manquante (voir là-bas).
func get_abrege() -> String:
	if not abrege.strip_edges().is_empty():
		return abrege.strip_edges()
	if nom.strip_edges().is_empty():
		return ""
	return nom.strip_edges().substr(0, 3)


## Le lecteur des progressions, et le seul : une TABLE (index 0 = niveau 1, borné à la table), une
## FORMULE qui cite `niveau` (« 2+niveau/4 ») ou un NOMBRE fixe. Tout ce qui lit une progression de cette
## classe passe par ici : un champ peut changer d'écriture sans toucher ses appelants.
static func valeur_de(table: Variant, niveau: int) -> int:
	return Formules.valeur_de_progression(table, niveau)


func get_attaque(niveau: int) -> int:
	return valeur_de(attaque, niveau)


## Les attaques portées par une action « attaquer avec une arme » à ce niveau. Jamais moins
## d'une : on attaque toujours au moins une fois.
func get_attaques(niveau: int) -> int:
	return maxi(1, valeur_de(attaques, niveau))


## Le plus grand nombre d'attaques que cette classe atteindra (« jusqu'à 2 attaques »). Une FORMULE se
## relit niveau par niveau (jusqu'au plafond de la classe, ou 20 sans plafond) : c'est le seul endroit qui
## doit parcourir, les autres lisent un niveau précis.
func get_attaques_maximum() -> int:
	var maximum := 1
	if attaques is Array:
		for valeur in attaques:
			maximum = maxi(maximum, int(valeur))
		return maximum
	if attaques is String:
		var borne := niveau_max if niveau_max > 0 else 20
		for n in range(1, borne + 1):
			maximum = maxi(maximum, get_attaques(n))
	return maximum


## Modificateur de départ de la classe sur une caractéristique ("force", "mental"…).
## 0 quand elle n'y touche pas.
##
## Une valeur peut être une FORMULE (« 2 », « niveau/4 », formule de dés), lue par le lecteur commun
## (`valeur_de`) au niveau qu'on lui donne — la création l'appelle au niveau 1, donc en pratique
## l'écriture sert à un bonus FIXE.
func get_modificateur(nom_stat: String, niveau: int = 1) -> int:
	return valeur_de(modificateurs_stats.get(nom_stat, 0), niveau)


## Jets de sauvegarde : "vigueur", "reflexe", "volonte" — chacun une table ou une formule (voir
## `valeur_de`), les deux écritures pouvant voisiner dans le même dictionnaire.
func get_sauvegarde(nom_stat: String, niveau: int) -> int:
	return valeur_de(sauvegardes.get(nom_stat, []), niveau)


func get_mana(niveau: int) -> int:
	return valeur_de(mana, niveau)


func get_sp(niveau: int) -> int:
	return valeur_de(sp, niveau)


## Ce qu'un niveau rapporte à la réserve magique : la TABLE si elle est écrite (l'écart entre les
## deux niveaux, comme l'attaque et les sauvegardes), sinon le dé `de_mp`. 0 quand la classe n'a
## ni l'une ni l'autre.
##
## C'est le point de passage des DEUX systèmes : une classe du d100 a une réserve magique elle aussi
## (le classeur l'appelle des TP) et « +1d4 TP par niveau » est ce que la feuille décrit.
func get_gain_mp(niveau_precedent: int, niveau: int) -> int:
	if not mana.is_empty():
		return get_mana(niveau) - get_mana(niveau_precedent)
	if de_mp.is_empty():
		return 0
	return DiceUtils.get_value(de_mp)


## La même chose pour les SP : la table `sp` d'abord, le dé `de_sp` ensuite.
func get_gain_sp(niveau_precedent: int, niveau: int) -> int:
	if not sp.is_empty():
		return get_sp(niveau) - get_sp(niveau_precedent)
	if de_sp.is_empty():
		return 0
	return DiceUtils.get_value(de_sp)


## Emplacements de sorts à un niveau de personnage : [n1, n2, ... n9].
##
## LES DEUX FORMES VIVENT DANS LE MÊME CHAMP `emplacements`, décrites sur lui : une LIGNE par niveau de
## personnage, ou une RÈGLE par niveau de sort.
func get_emplacements(niveau: int) -> Array[int]:
	return emplacements_du_niveau(emplacements, niveau)


## Les emplacements d'un jeu d'emplacements, lus au niveau demandé : le corps est ici, seule copie — la
## CLASSE et la SOUS-CLASSE l'appellent (une sous-classe qui ouvre la magie à une classe qui n'en a pas,
## le chevalier occultiste d'un guerrier, écrit ses propres `emplacements`). `static` parce qu'elle ne
## lit QUE le tableau qu'on lui donne.
##
## Un jeu d'emplacements VIDE n'a rien à lire : la garde évite de lire `emplacements[0]`.
static func emplacements_du_niveau(emplacements: Array, niveau: int) -> Array[int]:
	var ligne: Array[int] = []
	for i in range(NIVEAUX_SORTS):
		ligne.append(0)
	if emplacements.is_empty():
		return ligne
	# DEUX FORMES COHABITENT, ET C'EST LA PREMIÈRE ENTRÉE QUI LES SÉPARE :
	#   • une LIGNE par NIVEAU DE PERSONNAGE, chaque ligne étant les neuf nombres :
	#       [ [0,0,0,…], [2,0,0,…], … ]   → index 0 = niveau 1 du personnage
	#   • une ENTRÉE par NIVEAU DE SORT, chacune une règle lue au niveau du PERSONNAGE :
	#       [ "min(5, max(0, 2+niveau))", …, "min(1, max(0, (niveau-15)/2))" ]
	var premiere: Variant = emplacements[0]
	if premiere is Array:
		var source: Array = emplacements[clampi(niveau - 1, 0, emplacements.size() - 1)]
		for i in range(mini(source.size(), NIVEAUX_SORTS)):
			ligne[i] = int(source[i])
		return ligne
	# La forme neuve : chaque entrée est une règle — un entier, un motif, ou une formule (voir
	# _motif_du_niveau), évaluée au niveau de PERSONNAGE.
	for i in range(mini(emplacements.size(), NIVEAUX_SORTS)):
		ligne[i] = valeur_du_motif(emplacements[i], niveau)
	return ligne


## Le motif d'un niveau — « combien à ce niveau-là ? », pour un niveau de SORT comme pour un palier de
## DON. Trois écritures, lues par la même règle :
##   { "debut": 5, "depart": 1, "tous_les": 2, "max": 3 }
##   → rien avant le niveau 5, puis 1, 1, 2, 2, 3… sans jamais dépasser 3.
## Un ENTIER : autant à tous les niveaux (un objet, un monstre qui ne progresse pas). Une FORMULE citant
## `niveau` : pour les courbes que le motif ne sait pas dire.
##
## Elle est statique, comme les autres lecteurs de tables : une SOUS-CLASSE lit ses propres paliers par
## la même règle (voir DefinitionSousClasse).
static func valeur_du_motif(reglage: Variant, niveau: int) -> int:
	if reglage is String:
		return maxi(0, Formules.valeur(str(reglage), niveau))
	if not (reglage is Dictionary):
		return maxi(0, int(reglage))
	var regle: Dictionary = reglage
	var debut := maxi(1, int(regle.get("debut", 1)))
	if niveau < debut:
		return 0
	var tous_les := maxi(1, int(regle.get("tous_les", 1)))
	var depart := maxi(0, int(regle.get("depart", 1)))
	var gagnes := depart + int(float(niveau - debut) / float(tous_les))
	var maximum := int(regle.get("max", 0))
	if maximum > 0:
		gagnes = mini(gagnes, maximum)
	return maxi(0, gagnes)


## Bonus de cette classe dans une compétence ("perception", "desamorcage", "crochetage").
## 0 quand elle n'y touche pas.
##
## Une valeur peut être une FORMULE, lue par le même lecteur que les progressions (voir `valeur_de`).
## Comme `get_modificateur`, elle est lue au niveau qu'on lui donne — et la fiche la lit À LA CRÉATION
## (niveau 1) : la formule y vaut sa valeur de niveau 1.
func get_competence(nom_competence: String, niveau: int = 1) -> int:
	return valeur_de(competences.get(nom_competence, 0), niveau)


## Identifiants des capacités gagnées à ce niveau (le catalogue les résoudra en FicheCapacite)
func get_ids_capacites(niveau: int) -> Array[String]:
	return get_ids_capacites_entre(niveau, niveau)


## Identifiants des capacités gagnées ENTRE DEUX NIVEAUX, bornes comprises (niveau 1 = naissance).
##
## Pourquoi une plage et pas seulement le niveau d'ARRIVÉE : une montée de niveau ne fait pas toujours
## +1 — le centre d'entraînement et les tables d'XP en donnent plusieurs d'un coup, et lire le seul
## niveau d'arrivée sauterait les niveaux traversés. Les niveaux se lisent en ASCENDANT, pour que les
## journaux de montée se lisent dans l'ordre où le héros les a vécus.
func get_ids_capacites_entre(debut: int, fin: int) -> Array[String]:
	return capacites_entre(capacites, debut, fin)


## Le corps est ici, seule copie : la CLASSE et la SOUS-CLASSE (qui donnent des capacités par palier)
## l'appellent. Les niveaux se lisent en ASCENDANT, et une capacité nommée à deux paliers n'est rendue
## qu'une fois.
static func capacites_entre(capacites: Dictionary, debut: int, fin: int) -> Array[String]:
	var resultat: Array[String] = []
	for niveau in range(maxi(1, mini(debut, fin)), maxi(debut, fin) + 1):
		var gagnees: Array = capacites.get(niveau, [])
		for id_cap in gagnees:
			var identifiant := str(id_cap)
			if not resultat.has(identifiant):
				resultat.append(identifiant)
	return resultat


## Combien de DONS le joueur choisit à ce niveau (« 0 = rien à choisir »).
##
## Les clés peuvent être calculées : en plus des paliers exacts, une entrée dont la CLÉ est le mot
## `tous_les` porte un RYTHME, dans le même vocabulaire que le motif `{debut, depart, tous_les, max}` :
##   { 4: 1, "tous_les": { "debut": 12, "tous_les": 4, "depart": 1 } }
##     = un don au niveau 4, puis un tous les 4 niveaux à partir du 12.
##
## La VALEUR d'un palier exact est un nombre ou une FORMULE citant `niveau` (« 2 », « niveau/4 ») ;
## celle d'une clé calculée est le motif lui-même.
func get_nb_choix_dons(niveau: int) -> int:
	return choix_du_niveau(choix_dons, niveau)


## Les sorts que cette classe exige à ce niveau : le TOTAL qu'un personnage doit connaître, pas combien il
## en apprend (voir `choix_sorts`).
##
## Deux écritures pour une seule question : un RYTHME `tous_les` dit le total de ce niveau-là
## (`{ "tous_les": "4+2*niveau" }` → 6 au niveau 1, 8 au niveau 2), une TABLE de paliers dit à partir de
## quand ce total monte (`{ 1: 2, 3: 4 }`) ; quand les deux existent, le PLUS EXIGEANT gagne. La valeur
## d'un rythme est une FORMULE lue au niveau demandé ; un motif `{debut, depart, tous_les, max}` y serait
## lu comme le compte d'UNE occurrence.
##
## `get_nb_choix_dons` n'a pas bougé : un DON est un gain qui ne se reprend pas, ses paliers s'additionnent.
func get_sorts_dus(niveau: int) -> int:
	return sorts_dus_de(choix_sorts, niveau)


## Le corps du total est ici, seule copie : la CLASSE et la SOUS-CLASSE (un chevalier occultiste exige
## les siens) l'appellent. Un RYTHME donne un total, une TABLE de paliers donne le plus récent.
static func sorts_dus_de(choix_sorts: Dictionary, niveau: int) -> int:
	var total := 0
	for cle in choix_sorts:
		if cle is String:
			total = maxi(total, valeur_du_motif(choix_sorts[cle], niveau))
		elif int(cle) <= niveau:
			total = maxi(total, valeur_de(choix_sorts[cle], niveau))
	return maxi(0, total)


## Ce qu'un niveau ouvre comme CHOIX : les paliers exacts de la table, plus ses clés calculées. Une clé
## String n'est pas un niveau mais un RYTHME — le seul moyen d'écrire « un don tous les 4 niveaux » sans
## dérouler vingt lignes de table. La forme `{ "tous_les": { "debut": 12, "tous_les": 4, "depart": 1 } }`
## est imposée par GDScript : un Dictionary n'est pas hachable, il ne peut donc pas être une CLÉ.
static func choix_du_niveau(choix: Dictionary, niveau: int) -> int:
	var total := 0
	for cle in choix:
		if cle is String:
			total += valeur_du_motif(choix[cle], niveau)
		elif int(cle) == niveau:
			total += valeur_de(choix[cle], niveau)
	return maxi(0, total)


## Combien de POINTS DE CARACTÉRISTIQUE ce niveau donne au joueur — 0 quand ce n'est pas un palier.
## C'est la CROISSANCE qui le sait : une classe sans croissance n'en donne jamais, et une classe à
## pourcentages du d100 non plus (voir CroissanceParPoints).
func get_points_de_caracteristiques(niveau: int) -> int:
	if croissance == null:
		return 0
	return maxi(0, croissance.points_du_niveau(niveau))


## --- Montée de niveau ---
## La TABLE PRÉRÉGLÉE que la classe PARTAGE avec d'autres, choisie dans `GameConstants.XP_TABLES_PREREGLEES`
## (le menu de l'inspecteur propose les noms du catalogue). Quand elle est nommée ET connue, c'est ELLE la
## table de la classe : `xp_par_niveau` est ignoré. VIDE (le défaut) ou nom inconnu = la classe lit son
## propre `xp_par_niveau`, comme avant. La lecture passe toujours par `get_table_xp()`.
@export var xp_table_prereglee: String = ""
## XP totale nécessaire pour ÊTRE à ce niveau (index 0 = niveau 1 = 0), quand la classe ne nomme pas de
## table pré-réglée (voir `xp_table_prereglee`).
@export var xp_par_niveau: Array[int] = [0,300,900,2700,6500,14000,23000,34000,48000,64000,85000,100000,120000,140000,165000,195000,225000,265000,305000,355000]
## --- La COURBE, quand la table s'arrête avant le plafond ---
##
## Le STYLE de calcul (voir GameConstants.XpCourbeStyle) dit COMMENT les trois paramètres D2/D3/D4 sont
## lus ; l'ancien (FEUILLE) est celui de la feuille de calcul :
##
##   niveau 2   : `D2`                                        (le point de départ, XP TOTALE)
##   niveau 3   : `ARRONDI(B2 × (2 × (3/2)^(3 − D3) − D4))`
##   niveau ≥ 4 : `ARRONDI(B(n−1) × (2 × (n/(n−1))^(2n/(n−1) − D3) − 1))`
##
## La courbe sert À PARTIR DE LA FIN de la table, et seule si la table est vide : le d20 continue après
## son niveau 20 sans table, le d100 a une courbe PAR PERSONNAGE. Dans tous les styles, `D2 = 0` veut dire
## « pas de courbe » : la table est la seule vérité et son dernier palier ne bouge plus — une classe SANS
## plafond (`niveau_max = 0`) dont la table s'arrête y reste bloquée.
@export var xp_courbe_style: GameConstants.XpCourbeStyle = GameConstants.XpCourbeStyle.FEUILLE
## L'ÉCHELLE de la courbe d'XP : le palier du niveau 2 quand il n'y a pas de table (avec une table, la
## courbe part de son dernier palier et D2 ne joue pas). 0 = pas de courbe. Le reste de son rôle dépend
## du style (voir xp_courbe_style).
@export var xp_courbe_d2: int = 52
## Le COEFFICIENT D3 de la courbe d'XP, lu selon le style (voir xp_courbe_style et GameConstants.XpCourbeStyle) :
## FEUILLE = la vitesse à laquelle la montée en régime s'installe ; LINEAIRE = la part de D2 ajoutée par
## niveau ; POLYNOMIALE = la puissance (1 = linéaire, 2 = quadratique) ; GEOMETRIQUE = le taux par niveau.
@export var xp_courbe_d3: float = 0.225
## Le DÉCALAGE D4 de la courbe d'XP, lu selon le style : FEUILLE = le décalage du niveau 3 seulement ;
## LINEAIRE = un montant fixe ajouté à chaque pas ; POLYNOMIALE = une pente linéaire ajoutée ;
## GEOMETRIQUE = l'accélération du taux par niveau. 0 = aucun décalage.
@export var xp_courbe_d4: float = 0.0
## Or demandé pour passer du niveau précédent à ce niveau (style entraînement)
@export var cout_entrainement: Array[int] = []


## La table d'XP de la classe : la table PRÉRÉGLÉE qu'elle nomme, ou son `xp_par_niveau` à défaut.
## VIDE quand aucun des deux n'en donne une (courbe seule).
func get_table_xp() -> Array[int]:
	if not xp_table_prereglee.is_empty():
		var prereglee := GameConstants.get_table_xp_prereglee(xp_table_prereglee)
		if not prereglee.is_empty():
			return prereglee
	return xp_par_niveau


func get_xp_requis(niveau: int) -> int:
	if niveau <= 1:
		return 0
	var table := get_table_xp()
	if niveau <= table.size():
		return valeur_de(table, niveau)
	if not a_une_courbe_xp():
		return valeur_de(table, niveau)
	return xp_de_la_courbe(niveau)


## La classe déclare-t-elle une COURBE d'XP (voir xp_courbe_d2) ? Sans elle, la table est la
## seule vérité : un niveau au-delà d'elle garde son dernier palier, et un personnage sans
## plafond ne progresse plus.
func a_une_courbe_xp() -> bool:
	return xp_courbe_d2 > 0


## Le palier d'un niveau au-delà de la table, calculé selon `xp_courbe_style`. Quel que soit le style,
## il part du dernier palier CONNU — la fin de la table, ou `D2` quand il n'y en a pas — et ne redescend
## JAMAIS : une courbe qui le ferait (coefficients mal réglés) ferait monter de niveau en boucle.
func xp_de_la_courbe(niveau: int) -> int:
	if not a_une_courbe_xp():
		return 0
	var table := get_table_xp()
	var depart := maxi(2, table.size())
	var palier := xp_courbe_d2 if depart <= 2 else valeur_de(table, depart)
	if niveau <= depart:
		return palier
	match xp_courbe_style:
		GameConstants.XpCourbeStyle.LINEAIRE:
			return palier + (niveau - depart) * _pas_lineaire()
		GameConstants.XpCourbeStyle.POLYNOMIALE, GameConstants.XpCourbeStyle.GEOMETRIQUE:
			return _palier_par_la_forme(palier, depart, niveau)
		_:
			for n in range(depart + 1, niveau + 1):
				palier = _palier_suivant(palier, n)
			return palier


## Un palier à partir du précédent pour le style FEUILLE : la formule du classeur, ligne par ligne.
##   niveau 3   : `B3 = ARRONDI(B2 × (2 × (3/2)^(3 − D3) − D4))`
##   niveau ≥ 4 : `Bn = ARRONDI(B(n−1) × (2 × (n/(n−1))^(2n/(n−1) − D3) − 1))`
##
## L'`ARRONDI` d'Excel arrondit le DEMI vers le HAUT (101,5 → 102), comme `roundi` — et non comme
## `DiceUtils.arrondi_banquier` (qui reproduit le `Round` du VBA). Le palier ne redescend JAMAIS : une
## courbe qui le ferait (coefficients mal réglés) ferait monter de niveau en boucle.
func _palier_suivant(palier: int, niveau: int) -> int:
	var rapport := float(niveau) / float(niveau - 1)
	var exposant := 2.0 * rapport - xp_courbe_d3
	var facteur := 2.0 * pow(rapport, exposant) - (xp_courbe_d4 if niveau == 3 else 1.0)
	return maxi(palier, roundi(float(palier) * facteur))


## Le pas d'une courbe LINEAIRE : ce que chaque niveau ajoute au précédent, `ARRONDI(D2 × D3 + D4)`.
## Jamais négatif : un pas négatif ferait redescendre les paliers, donc monter de niveau en boucle.
func _pas_lineaire() -> int:
	return maxi(0, roundi(float(xp_courbe_d2) * xp_courbe_d3 + xp_courbe_d4))


## Un palier calculé par la FORME de la courbe (POLYNOMIALE ou GEOMETRIQUE, voir `_forme_xp`), RAMENÉE
## au dernier palier connu : la table n'est pas remplacée, elle est prolongée. Jamais moins que l'ancre.
func _palier_par_la_forme(dernier: int, depart: int, niveau: int) -> int:
	var reference := _forme_xp(depart)
	if reference <= 0.0:
		return dernier
	return maxi(dernier, roundi(float(dernier) * _forme_xp(niveau) / reference))


## La FORME d'une courbe absolue au niveau demandé — un nombre sans unité, qui vaut 1 au niveau 2.
##   • POLYNOMIALE : `(n−1)^D3 + D4 × (n−1)` (D3 = puissance, D4 = pente linéaire ajoutée) ;
##   • GEOMETRIQUE : le produit, niveau après niveau, de `1 + D3 + D4 × j` (j = 0 au niveau 3, 1 au
##     niveau 4…) — le taux par niveau est D3, et D4 l'accélère. Un facteur négatif compte pour 0.
func _forme_xp(niveau: int) -> float:
	match xp_courbe_style:
		GameConstants.XpCourbeStyle.POLYNOMIALE:
			var pas := float(niveau - 1)
			return pow(pas, xp_courbe_d3) + xp_courbe_d4 * pas
		GameConstants.XpCourbeStyle.GEOMETRIQUE:
			var forme := 1.0
			var multiplicateur := 1.0 + xp_courbe_d3
			for j in range(0, niveau - 2):
				forme *= maxf(0.0, multiplicateur)
				multiplicateur += xp_courbe_d4
			return forme
		_:
			return 1.0


func get_cout_entrainement(niveau: int) -> int:
	return valeur_de(cout_entrainement, niveau)


## ==============================================================================
## MAGIE
## ==============================================================================

## Cette classe a-t-elle une réserve magique (sa table `mana` ou son dé `de_mp`) ?
## Les réserves vivent ICI, sur la classe, et nulle part ailleurs — voir Croissance.
func a_des_mp() -> bool:
	return not mana.is_empty() or not de_mp.is_empty()


## …et une réserve de SP (sa table `sp` ou son dé `de_sp`) ?
func a_des_sp() -> bool:
	return not sp.is_empty() or not de_sp.is_empty()


## …et des emplacements de sorts (une table ou une formule) ?
func a_des_emplacements() -> bool:
	return not emplacements.is_empty()


## Cette CLASSE a-t-elle une réserve de magie (mana ou emplacements) ?
##
## C'est la question de la CLASSE SEULE : une classe sans aucune magie devient LANCEUSE par sa VOIE, dont
## les emplacements S'AJOUTENT aux siens (voir FicheEntite.get_emplacements_du_niveau) — une définition
## ne lit que ses propres champs et ne connaît pas la voie de la fiche. La question du personnage est
## `FicheEntite.est_lanceur()`, et c'est elle que lit l'affichage.
func est_lanceur() -> bool:
	return a_des_mp() or a_des_emplacements()


## ==============================================================================
## DÉPART
## ==============================================================================

## Les valeurs de départ tirées de cette classe : { "force": 9, … }, un tirage PAR caractéristique
## annoncée dans `points_de_depart`. Rend {} quand la classe n'annonce rien : l'appelant garde alors la
## base du système.
##
## C'est le SEUL moment où ces formules se tirent : un dé se relance à chaque lecture, donc on tire UNE
## FOIS, à la naissance, et c'est le RÉSULTAT qui devient la caractéristique du personnage. Une clé mal
## écrite est ignorée, pas devinée : la caractéristique doit exister dans le système DE CETTE CLASSE (voir
## GameConstants.est_une_caracteristique_de_classe), qu'on interroge au lieu de celui de la partie.
func rouler_les_points_de_depart() -> Dictionary:
	var valeurs := {}
	for cle in points_de_depart:
		var nom := str(cle)
		if not GameConstants.est_une_caracteristique_de_classe(nom, systeme):
			continue
		var formule := str(points_de_depart[cle]).strip_edges()
		if formule.is_empty():
			continue
		valeurs[nom] = DiceUtils.get_value(formule)
	return valeurs


## Cette classe donne-t-elle ses propres valeurs de départ ? La question que pose un appelant qui peut
## choisir entre la base du système et la sienne (voir rouler_les_points_de_depart, et l'écran de création).
func a_des_points_de_depart() -> bool:
	for cle in points_de_depart:
		if str(points_de_depart[cle]).strip_edges() != "":
			return true
	return false


## ==============================================================================
## INTERFACE
## ==============================================================================

## `par_sa_voie` : la ligne de magie d'un personnage qui n'est lanceur que par sa VOIE.
##
## La définition ne lit que ses propres champs, jamais la voie de la fiche, donc c'est l'APPELANT qui le
## lui dit (voir `FicheEntite.est_lanceur_par_sa_voie`) : au lieu d'annoncer « pas de magie » à un
## chevalier occultiste qui en a, la ligne dit d'où elle lui vient. Le défaut (`false`) laisse le résumé
## tel qu'avant pour qui n'a pas de personnage en main.
func get_resume(par_sa_voie: bool = false) -> String:
	var morceaux := PackedStringArray()
	morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_DE_VIE") % [nom, de_vie])
	morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_ATTAQUE") % GameConstants.formater_modificateur(get_attaque(1)))
	if get_attaques_maximum() > 1:
		morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_ATTAQUES_MAXIMUM") % get_attaques_maximum())
	if niveau_max > 0:
		morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_NIVEAU_MAX") % niveau_max)
	# COMMENT la classe grandit (pourcentages, gains fixes, points à répartir) : la croissance seule le sait.
	if croissance != null:
		var croissance_texte := croissance.get_resume()
		if not croissance_texte.is_empty():
			morceaux.append(croissance_texte)
	match style_magie:
		GameConstants.StyleMagie.SLOTS:
			morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_MAGIE_EMPLACEMENTS") + (Traduction.texte("CLASSE_RESUME_TEXT_4") if memorisation_requise else ""))
		GameConstants.StyleMagie.MIXTE:
			morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_MAGIE_MIXTE") + (Traduction.texte("CLASSE_RESUME_TEXT_4") if memorisation_requise else ""))
		_:
			# TROIS RÉPONSES, et pas deux : la classe peut n'être lanceuse que par sa voie (voir `par_sa_voie`).
			if est_lanceur():
				morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_LANCEUR"))
			elif par_sa_voie:
				morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_PAR_SA_VOIE"))
			else:
				morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_SINON"))
	if not competences.is_empty():
		var comps := PackedStringArray()
		for nom_competence in competences:
			var bonus := int(competences[nom_competence])
			if bonus != 0:
				comps.append("%s %s" % [nom_competence, GameConstants.formater_modificateur(bonus)])
		if not comps.is_empty():
			morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_COMPETENCES") + ", ".join(comps))
	# Le TRAIT DE SAUVEGARDE CONDITIONNEL : « sauvegarde +2 contre Peur ». La phrase est écrite par le
	# CATALOGUE (`Statuts.formater_le_bonus_contre`, qui sait nommer un type) et un dictionnaire VIDE
	# n'ajoute AUCUNE ligne.
	var bonus_conditionnel := Statuts.formater_le_bonus_contre(bonus_sauvegarde_contre)
	if not bonus_conditionnel.is_empty():
		morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_SAUVEGARDE") + bonus_conditionnel)
	if systeme != GameConstants.SystemeRegles.D20:
		morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_D20") + GameConstants.get_nom_systeme(systeme))
	if not exigences.is_empty():
		var prerequis := PackedStringArray()
		for stat in exigences:
			prerequis.append("%s %d" % [stat, int(exigences[stat])])
		morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_PREREQUIS") + ", ".join(prerequis))
	return " · ".join(morceaux)
