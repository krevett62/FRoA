class_name DefinitionsPersonnage

## LES DÉFINITIONS DU MOTEUR : les classes, les races et les tables d'archétypes.
##
## ⭐ LA CLASSE DÉCIDE DE CE QU'ELLE FAIT — sa magie (mana ou emplacements de sorts), sa
## mémorisation, ses progressions, son plafond de niveau, ses prérequis. Ce qui est ÉCRIT dans
## Resources/Classes REMPLACE ce que le code construit (« LES RESSOURCES PRENNENT LA PRIORITÉ SUR LE
## CODE », plus bas). Une race, de même, n'a que ce que SON fichier déclare : rien ne lui est imposé
## de l'extérieur.
##
## Il n'y a donc AUCUN réglage global de style : un jeu qui veut du Wizardry écrit une classe à
## emplacements, un jeu qui veut du mana écrit une classe à mana — les deux cohabitent dans le même
## dossier, et c'est la classe qu'on choisit qui décide, pas un réglage de partie.
##
## ⚠️ CE QUI A ÉTÉ RETIRÉ : `enum Kit` (LIBRE / WIZARDRY / MIXTE), `MAGIE_DES_KITS`, `STYLE_DU_KIT`.
## Ces tables décidaient À LA PLACE des classes comment la magie se payait et si l'on mémorisait,
## par ARCHÉTYPE et par kit — elles écrasaient donc ce qu'un .tres déclare. Le mage de
## Resources/Classes/d20_custom, qui porte `style_magie = 1` (emplacements) et sa table de dix
## niveaux, se retrouvait en kit LIBRE à `style MANA` avec sa table VIDÉE : ni mana, ni sorts.
##
## La seule règle qui reste à la PARTIE, et non à la classe, est la montée de niveau :
## ConfigurationPartie.mode_montee (voir GameConstants.ModeMontee, lu par `get_mode_montee`).

enum Archetype { NEUTRE, MARTIAL, EXPERT, ARCANE, DIVIN, HYBRIDE, MONSTRE }

## Tables d'archétype du CODE (voir `_construire_les_tables`) : elles portent la progression par
## archétype, et une classe du disque les remplace par ses propres nombres.
## Clés : de_vie, attaque, sauvegardes, mana, vigueur, emplacements, style_magie,
## memorisation, pv_bonus_constitution.
static var _tables_archetypes: Dictionary = {}
## La définition EFFECTIVE (celle que le jeu utilise) et sa version « code seul » — le DÉFAUT
## qu'une ressource du disque vient remplacer. Les deux sont remplies à chaque construction ;
## `get_classe()` rend la première, `get_classe_du_code()` la seconde.
static var _classes: Dictionary = {}
static var _races: Dictionary = {}
static var _classes_code: Dictionary = {}
static var _races_code: Dictionary = {}
static var _construit: bool = false


## ==============================================================================
## CLASSE / RACE : ARCHÉTYPE ET DÉTAILS
## ==============================================================================

## Archétype de chaque classe : c'est lui qui décide de la forme de la progression.
const ARCHETYPE_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.GUERRIER: Archetype.MARTIAL,
	GameConstants.Classes.VOLEUR: Archetype.EXPERT,
	GameConstants.Classes.MAGE: Archetype.ARCANE,
	GameConstants.Classes.CLERC: Archetype.DIVIN,
	GameConstants.Classes.BARBARE: Archetype.MARTIAL,
	GameConstants.Classes.PALADIN: Archetype.HYBRIDE,
	GameConstants.Classes.RODEUR: Archetype.HYBRIDE,
	GameConstants.Classes.BARDE: Archetype.EXPERT,
	GameConstants.Classes.SAMURAI: Archetype.MARTIAL,
	GameConstants.Classes.NINJA: Archetype.EXPERT,
	GameConstants.Classes.BISHOP: Archetype.HYBRIDE,
	GameConstants.Classes.MOINE: Archetype.MARTIAL,
	GameConstants.Classes.DRUIDE: Archetype.DIVIN,
	GameConstants.Classes.SORCIER: Archetype.ARCANE,
	GameConstants.Classes.MONSTRE: Archetype.MONSTRE,
	GameConstants.Classes.ALL: Archetype.NEUTRE,
	## --- Les classes du d100 (feuille « XP table » de CampaignPS4) ---
	## L'archétype ne leur donne ici que les tables du d20 (attaque, sauvegardes, réserves) ;
	## leur vraie progression est la CROISSANCE, voir CROISSANCE_D100_PAR_CLASSE. Elles sont
	## nommées d'après les héros de la feuille : ce sont des placeholders, les renommer dans
	## l'énuméré ne change aucun index (donc aucune sauvegarde).
	GameConstants.Classes.CHAZ: Archetype.MARTIAL,
	GameConstants.Classes.ALYS: Archetype.EXPERT,
	GameConstants.Classes.RIKA: Archetype.HYBRIDE,
	GameConstants.Classes.GRYZ: Archetype.MARTIAL,
	GameConstants.Classes.RUNE: Archetype.ARCANE,
	GameConstants.Classes.RAJA: Archetype.DIVIN,
	GameConstants.Classes.HAHN: Archetype.ARCANE,
	GameConstants.Classes.KYRA: Archetype.ARCANE,
	GameConstants.Classes.WREN: Archetype.MARTIAL,
	GameConstants.Classes.DEMI: Archetype.HYBRIDE,
	GameConstants.Classes.MINION: Archetype.MONSTRE,
	GameConstants.Classes.ELITE: Archetype.MONSTRE,
	GameConstants.Classes.CHAMPION: Archetype.MONSTRE,
	GameConstants.Classes.CASTER: Archetype.MONSTRE,
	GameConstants.Classes.BOSS: Archetype.MONSTRE,
	## --- Les trois monstres du d20, un par ÉDITION (voir GameConstants.EditionD20) ---
	## Ils suivent l'archétype MONSTRE : aucune table d'attaque ni de sauvegardes (les nombres du
	## fichier du bestiaire sont écrits), et c'est l'ÉDITION qui dit ce que le niveau ajoute. Une
	## créature qui monte de niveau suit donc la règle de son édition, comme un personnage.
}

## Détails propres à la classe : prérequis de caractéristiques (0 = aucune exigence).
## Les noms de statistiques sont ceux de FicheEntite.get_stat_totale().
const EXIGENCES_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.GUERRIER: { "force": 13 },
	GameConstants.Classes.VOLEUR: { "dexterite": 13 },
	GameConstants.Classes.MAGE: { "intelligence": 13 },
	GameConstants.Classes.CLERC: { "sagesse": 13 },
	GameConstants.Classes.BARBARE: { "force": 12, "constitution": 12 },
	GameConstants.Classes.PALADIN: { "force": 12, "sagesse": 12, "chance": 12 },
	GameConstants.Classes.RODEUR: { "force": 12, "dexterite": 12, "sagesse": 12 },
	GameConstants.Classes.BARDE: { "dexterite": 12, "intelligence": 12 },
	GameConstants.Classes.SAMURAI: { "force": 12, "dexterite": 12, "intelligence": 12 },
	GameConstants.Classes.NINJA: { "dexterite": 12, "chance": 14 },
	GameConstants.Classes.BISHOP: { "intelligence": 13, "sagesse": 13 },
	GameConstants.Classes.MOINE: { "dexterite": 13, "sagesse": 13 },
	GameConstants.Classes.DRUIDE: { "sagesse": 12 },
	GameConstants.Classes.SORCIER: { "intelligence": 12, "constitution": 12 },
	GameConstants.Classes.MONSTRE: {},
	GameConstants.Classes.ALL: {}
}

## ⚠️ CE QUI A ÉTÉ RETIRÉ ICI : `MAGIE_DES_KITS` et `STYLE_DU_KIT`. Ces deux tables disaient, à la
## place des classes, COMMENT la magie se payait (mana / emplacements / mixte) et si l'on
## mémorisait — par archétype et par kit. Elles écrasaient donc la définition d'un .tres : le mage
## de l'auteur déclare `style_magie = 1` (emplacements) et une table de dix niveaux, et le kit LIBRE
## le repassait en « mana » en VIDANT sa table — d'où un mage sans mana ET sans sorts.
##
## Le style de magie, la mémorisation et les réserves appartiennent maintenant à `DefinitionClasse`
## (`style_magie`, `memorisation_requise`, `mana`, `emplacements`) : la classe décide de ce qu'elle
## fait, et rien ne la réécrit après coup.

## ==============================================================================
## COMPÉTENCES ET SYSTÈME DE RÈGLES : CE QUE LA CLASSE ET LA RACE DONNENT AUX PERSONNAGES
## ==============================================================================
## Les compétences sont des BONUS (voir FicheEntite.get_bonus_competence) : ils sont
## volontairement généreux, parce qu'un test se joue « d20 + modificateur + bonus » et qu'un
## personnage sans bonus n'est qu'un d20 nu. À ajuster librement : tout est ici.

## Base par ARCHÉTYPE (il ne dépend que de la classe : un voleur reste un voleur).
const COMPETENCES_PAR_ARCHETYPE: Dictionary = {
	Archetype.NEUTRE: {},
	Archetype.MARTIAL: {}, #{ "perception": 1 },
	Archetype.EXPERT: {}, #{ "crochetage": 3, "desamorcage": 3, "perception": 2 },
	Archetype.ARCANE: {}, #{ "perception": 1 },
	Archetype.DIVIN: {}, #{ "perception": 2 },
	Archetype.HYBRIDE: {}, #{ "perception": 1, "crochetage": 1 },
	Archetype.MONSTRE: {}
}

## Retouches par CLASSE, AJOUTÉES à celles de l'archétype (le voleur et le ninja sont deux
## experts, mais le ninja grimpe aux murs). Une classe absente d'ici n'est pas retouchée.
const COMPETENCES_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.VOLEUR: {}, #{ "crochetage": 2, "desamorcage": 2 },
	GameConstants.Classes.NINJA: {}, #{ "crochetage": 1, "perception": 1 },
	GameConstants.Classes.BARDE: {}, #{ "perception": 1 },
	GameConstants.Classes.RODEUR: {}, #{ "perception": 1 },
	GameConstants.Classes.MOINE: {}, #{ "perception": 1 },
	GameConstants.Classes.BARBARE: {}, #{ "perception": 1 },
	GameConstants.Classes.DRUIDE: {} #{ "perception": 1 }
}

## ⭐ LA LISTE DES COMPÉTENCES QUE CHAQUE ARCHÉTYPE ENSEIGNE, et comment il les transmet.
## Les identifiants sont ceux du catalogue commun (GameConstants.COMPETENCES) :
##   `liste`        : ce que la classe a le droit de monter ;
##   `points`       : les POINTS PAR NIVEAU de la 3e édition (le premier niveau en vaut quatre) ;
##   `maitrisables` : le nombre de compétences à CHOISIR à la création, 4e et 5e éditions.
## ⚠️ C'est de l'ÉQUILIBRAGE, pas de la mécanique : tout se règle ici (et par classe, ci-dessous).
## Un archétype sans entrée (le monstre) n'enseigne rien.
const COMPETENCES_DE_CLASSE_PAR_ARCHETYPE: Dictionary = {
	Archetype.NEUTRE: {
		"liste": ["investigation", "perception", "connaissances"], "points": 2, "maitrisables": 2
	},
	Archetype.MARTIAL: {
		"liste": ["athletisme", "acrobaties", "perception", "survie", "personnalite"],
		"points": 2, "maitrisables": 3
	},
	Archetype.EXPERT: {
		"liste": [
			"acrobaties", "crochetage", "discretion", "investigation", "perception", "personnalite"
		],
		"points": 6, "maitrisables": 5
	},
	Archetype.ARCANE: {
		"liste": ["connaissances", "investigation", "perception", "personnalite"],
		"points": 2, "maitrisables": 3
	},
	Archetype.DIVIN: {
		"liste": ["connaissances", "medecine", "perception", "personnalite", "survie"],
		"points": 2, "maitrisables": 4
	},
	Archetype.HYBRIDE: {
		"liste": [
			"acrobaties", "athletisme", "connaissances", "perception", "personnalite", "survie"
		],
		"points": 4, "maitrisables": 4
	},
	Archetype.MONSTRE: {}
}

## Retouches par CLASSE, qui REMPLACENT entièrement l'entrée de l'archétype (mêmes clés :
## "liste", "points", "maitrisables"). C'est ici que viendront les tables de l'auteur — vide
## aujourd'hui, et une classe absente garde donc ce que son archétype lui donne.
const COMPETENCES_DE_CLASSE_PAR_CLASSE: Dictionary = {}

## ⭐ LES DEUX TRAITS FINS DE LA 5e, par classe. Ils ne disent PAS la même chose que les tables
## ci-dessus (combien de compétences on CHOISIT) : une classe qui n'ajoute qu'une nuance n'a donc
## pas à recopier toute la liste de son archétype.
##   • `demi_maitrise` : la moitié de la maîtrise sur TOUT ce qui n'est pas maîtrisé (le barde) ;
##   • `expertises`    : le nombre d'expertises à choisir PAR NIVEAU, parmi ce qui est déjà
##                       maîtrisé (le voleur : une à la création, une seconde au niveau 6).
const TRAITS_COMPETENCES_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.BARDE: { "demi_maitrise": true },
	GameConstants.Classes.VOLEUR: { "expertises": { 1: 1, 6: 1 } },
}

## LE SYSTÈME DE RÈGLES DU JEU n'est ni une affaire de classe ni un réglage de style : le d20 et le
## d100 ne
## se mélangent pas dans une partie (GameConstants.SYSTEME_DE_REGLES). Chaque classe et chaque
## race a ses définitions POUR UN SYSTÈME, et c'est le jeu qui décide lequel il charge — voir
## DefinitionClasse.systeme et ReglesCombat.pour_systeme().

## ⚠️ LES DÉROGATIONS : les classes et les races qui NE se jouent PAS avec le système du jeu.
## Une définition prend par défaut le système de la partie ; on ne liste ici que les autres.
## C'est ce qui permet de préparer un catalogue d100 pendant qu'on joue en d20 (et
## inversement : le jour où le jeu passe en d100, on y inscrit les classes d20).
##
## Ce sont des `static var` et non des `const` pour qu'un test puisse en poser une et vérifier
## que le tri fonctionne vraiment — la table est relue à chaque reconstruction des définitions.
##
## ⭐ FORME DES DEUX TABLES DE SYSTÈME : `{ <identifiant>: GameConstants.SystemeRegles }`
##    • CLÉ — `GameConstants.Classes.*` pour `SYSTEMES_PAR_CLASSE`, `GameConstants.Races.*` pour
##      `SYSTEMES_PAR_RACE` (une race absente se lit comme le système du JEU) ;
##    • VALEUR — `GameConstants.SystemeRegles.D20` ou `.D100`.
static var SYSTEMES_PAR_CLASSE: Dictionary = {
	## --- Les 15 classes du d100 (feuille « XP table » de CampaignPS4) ---
	## La partie se joue en d20 et pourtant le moteur prépare déjà l'autre catalogue : elles
	## ont leur croissance, leur courbe d'XP et leur système, et l'écran de création ne les
	## propose pas (il ne montre que le système du jeu).
	GameConstants.Classes.CHAZ: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.ALYS: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.RIKA: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.GRYZ: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.RUNE: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.RAJA: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.HAHN: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.KYRA: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.WREN: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.DEMI: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.MINION: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.ELITE: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.CHAMPION: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.CASTER: GameConstants.SystemeRegles.D100,
	GameConstants.Classes.BOSS: GameConstants.SystemeRegles.D100
}
static var SYSTEMES_PAR_RACE: Dictionary = {}

## Les classes et les races retirées du jeu : { id: true }. Elles gardent leur identifiant et
## leurs tables, mais sortent des listes proposées (voir DefinitionClasse.disponible).
##
## ⭐ FORME DES DEUX : `{ <identifiant>: true }`
##    • CLÉ — `GameConstants.Classes.*` ou `GameConstants.Races.*` ;
##    • VALEUR — toujours `true`. Une entrée ABSENTE veut dire « disponible » : on n'écrit que les
##      retraits, et c'est ainsi qu'on débranche une classe sans toucher à l'énuméré (les
##      sauvegardes stockent l'INDEX des énumérés : on ne retire JAMAIS une entrée).
static var CLASSES_INDISPONIBLES: Dictionary = {
	## Les trois classes de monstres du d20 ne se CHOISISSENT pas : elles existent pour que les
	## créatures du bestiaire portent leur édition et suivent sa progression. Un monstre garde son
	## identifiant de classe (c'est lui qui décide de ses tables), il sort seulement des listes
	## proposées au joueur.
}
static var RACES_INDISPONIBLES: Dictionary = {}

## ==============================================================================
## ATTAQUES PAR ACTION : COMBIEN DE COUPS PORTE UNE ACTION « ATTAQUER AVEC UNE ARME »
## ==============================================================================
## Index 0 = niveau 1, comme toutes les tables de progression. Un combattant gagne une attaque
## supplémentaire en cours de carrière (c'est ce qui donne son goût au corps à corps), un
## lanceur en reste à une. Un tableau court est toléré (clampé sur la dernière valeur).

## Table de base par archétype. À ajuster librement : tout est ici.
const ATTAQUES_PAR_ARCHETYPE: Dictionary = {
	Archetype.NEUTRE: [1],
	Archetype.MARTIAL: [1, 1, 1, 1, 2, 2, 2, 2, 3, 3],  # 2e attaque au niveau 5, 3e au niveau 9
	Archetype.EXPERT: [1, 1, 1, 1, 1, 2, 2, 2, 2, 2],   # 2e attaque au niveau 6
	Archetype.ARCANE: [1],
	Archetype.DIVIN: [1],
	Archetype.HYBRIDE: [1, 1, 1, 1, 1, 1, 2, 2, 2, 2],  # 2e attaque au niveau 7
	Archetype.MONSTRE: [1]
}

## Une classe peut REMPLACER la table de son archétype : c'est une table complète, pas un ajout
## (ex. { GameConstants.Classes.MOINE: [1, 1, 1, 2, 2, 2, 3, 3, 3, 4] }).
## ⭐ L'ÉDITION du d20 d'une classe (voir GameConstants.EditionD20). Le défaut est la 5e — c'est
## l'édition dont la table d'attaque par défaut de DefinitionClasse porte déjà le bonus de maîtrise —
## et on n'inscrit donc ici que les AUTRES, comme pour les systèmes.
## Les trois classes de monstres sont le cas particulier : leur édition est FIXE, c'est leur raison
## d'être (un monstre de 3e qui monte de niveau suit les règles de la 3e).
const EDITION_PAR_CLASSE: Dictionary = {
}

const ATTAQUES_PAR_CLASSE: Dictionary = {}

## ==============================================================================
## LA PROGRESSION DU d100 (feuille « XP table » du classeur d'origine)
## ==============================================================================
## Le d100 ne lit pas de tables par niveau : chaque classe grandit par POURCENTAGES (chances
## de +1 / de +2 par caractéristique et par niveau) et gagne ses PV et son TP en lançant un dé,
## exactement comme la feuille. Le tirage est fait par ProgressionD100 (les formules du VBA),
## ces tables ne portent que les valeurs.

## Ce que la feuille donne à CHAQUE classe, ligne par ligne :
##
##   • les POURCENTAGES de croissance : [chances de +1, chances de +2] par caractéristique ;
##   • ses DÉS de réserves — « HP dice »/« HP bonus » et « TP dice »/« TP bonus » réunis en une
##     notation complète (« 1d8+2 »). Ils partent dans `de_vie` et `de_mp` (le « TP » du classeur
##     est le MP du moteur) : ce sont les dés de la CLASSE, pas ceux d'une croissance ;
##   • son ÉCHELLE d'XP (« XP scale ») et ses deux coefficients (« Coef A », « Coef B »).
##
## ⚠️ UNE ÉCHELLE PAR HÉROS. La colonne « Total XP » de la feuille (0, 29, 151, 412…) n'est pas
## une table commune : c'est la courbe de RUNE (échelle 29, coef A 0,50258, coef B 0,3). Chacun
## des dix héros a la sienne — 21 pour Chaz, 27 pour Alys, 16 pour Rika… — et c'est la FORMULE
## (DefinitionClasse.xp_courbe_d2/d3/d4) qui la calcule : ces classes n'ont donc aucune table de
## paliers. Les cinq archétypes de monstres ont l'échelle 0, c'est-à-dire pas de courbe du tout.
const CROISSANCE_D100_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.CHAZ: {
		"force": [85, 15], "constitution": [85, 10], "dexterite": [80, 5], "agilite": [80, 5], "intelligence": [80, 5], "mental": [80, 5],
		"de_vie": "1d8+2", "de_mp": "1d6+1", "echelle_xp": 21, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.ALYS: {
		"force": [85, 5], "constitution": [75, 5], "dexterite": [90, 10], "agilite": [90, 10], "intelligence": [70, 0], "mental": [70, 0],
		"de_vie": "1d8+2", "de_mp": "1d6+1", "echelle_xp": 27, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.RIKA: {
		"force": [80, 5], "constitution": [75, 0], "dexterite": [90, 10], "agilite": [85, 15], "intelligence": [70, 0], "mental": [60, 0],
		"de_vie": "1d8+1", "de_mp": "1d6+1", "echelle_xp": 16, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.GRYZ: {
		"force": [75, 25], "constitution": [80, 20], "dexterite": [80, 0], "agilite": [60, 0], "intelligence": [50, 0], "mental": [50, 0],
		"de_vie": "1d10+4", "de_mp": "1d4", "echelle_xp": 19, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.RUNE: {
		"force": [50, 0], "constitution": [55, 0], "dexterite": [70, 0], "agilite": [55, 0], "intelligence": [75, 25], "mental": [80, 20],
		"de_vie": "1d6+1", "de_mp": "1d10+3", "echelle_xp": 29, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.RAJA: {
		"force": [60, 0], "constitution": [50, 0], "dexterite": [70, 0], "agilite": [50, 0], "intelligence": [80, 20], "mental": [75, 25],
		"de_vie": "1d6+1", "de_mp": "1d10+2", "echelle_xp": 28, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.HAHN: {
		"force": [70, 0], "constitution": [60, 0], "dexterite": [75, 0], "agilite": [60, 0], "intelligence": [85, 15], "mental": [90, 10],
		"de_vie": "1d6+2", "de_mp": "1d8+2", "echelle_xp": 23, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.KYRA: {
		"force": [65, 0], "constitution": [65, 0], "dexterite": [80, 0], "agilite": [75, 0], "intelligence": [90, 10], "mental": [85, 15],
		"de_vie": "1d6+2", "de_mp": "1d8+1", "echelle_xp": 25, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.WREN: {
		"force": [80, 20], "constitution": [75, 25], "dexterite": [85, 0], "agilite": [70, 0], "intelligence": [0, 0], "mental": [0, 0],
		"de_vie": "1d12+4", "de_mp": "", "echelle_xp": 26, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.DEMI: {
		"force": [85, 15], "constitution": [85, 15], "dexterite": [90, 0], "agilite": [80, 0], "intelligence": [0, 0], "mental": [0, 0],
		"de_vie": "1d10+4", "de_mp": "", "echelle_xp": 24, "coef_a": 0.50258, "coef_b": 0.3
	},
	GameConstants.Classes.MINION: {
		"force": [70, 5], "constitution": [50, 0], "dexterite": [70, 0], "agilite": [60, 0], "intelligence": [20, 0], "mental": [20, 0],
		"de_vie": "1d8", "de_mp": "1d4", "echelle_xp": 0, "coef_a": 0.0, "coef_b": 0.0
	},
	GameConstants.Classes.ELITE: {
		"force": [85, 10], "constitution": [60, 0], "dexterite": [75, 0], "agilite": [70, 0], "intelligence": [35, 0], "mental": [35, 0],
		"de_vie": "1d10+2", "de_mp": "1d6+2", "echelle_xp": 0, "coef_a": 0.0, "coef_b": 0.0
	},
	GameConstants.Classes.CHAMPION: {
		"force": [85, 15], "constitution": [70, 5], "dexterite": [80, 5], "agilite": [80, 5], "intelligence": [50, 0], "mental": [50, 0],
		"de_vie": "1d12+4", "de_mp": "1d8+2", "echelle_xp": 0, "coef_a": 0.0, "coef_b": 0.0
	},
	GameConstants.Classes.CASTER: {
		"force": [60, 0], "constitution": [40, 0], "dexterite": [65, 0], "agilite": [65, 0], "intelligence": [90, 0], "mental": [90, 0],
		"de_vie": "1d6+2", "de_mp": "1d12+2", "echelle_xp": 0, "coef_a": 0.0, "coef_b": 0.0
	},
	GameConstants.Classes.BOSS: {
		"force": [80, 20], "constitution": [80, 10], "dexterite": [80, 5], "agilite": [80, 5], "intelligence": [80, 5], "mental": [80, 5],
		"de_vie": "1d20+6", "de_mp": "1d12+4", "echelle_xp": 0, "coef_a": 0.0, "coef_b": 0.0
	}
}

## LES POUVOIRS DES DIX HÉROS, ligne par ligne de la feuille « XP table ». Trois colonnes, trois clés :
##
##   "tp"    — les pouvoirs à TP : ceux de « PowerLearn » (feuille « XP table ») PLUS ceux que la
##             colonne « Powers » de `party_data.tsv` donne DÈS LE NIVEAU 1 (« Res » pour Chaz,
##             « Foi » et « Wat » pour Rune). ⚠️ Un pouvoir à TP n'a AUCUNE autre limite que les TP :
##             un pouvoir qui coûte 0 TP s'utilise à volonté (voir FicheEntite.peut_lancer) ;
##   "jour"  — « DailyLearn » : idem pour un pouvoir à usages JOURNALIERS (aucun TP). Le niveau 1 est
##             le pouvoir-SIGNATURE de la classe, connu dès la création (voir USAGES_DEPART_D100…) ;
##   "part"  — « DailyGrowth » : pour un pouvoir DÉJÀ CONNU, le POURCENTAGE de chances de gagner une
##             utilisation journalière de plus à chaque niveau suivant celui où il a été appris.
##
## ⚠️ Un pourcentage n'appartient PAS à la capacité : le même Spark vaut 65 % pour Wren et 60 % pour
## Demi. C'est une donnée de CLASSE — elle part dans DefinitionClasse.croissance_usages.
## Les identifiants sont ceux du CATALOGUE (le nom de fichier du pouvoir), pas le libellé de la
## feuille ; Tests/test_pouvoirs_d100.gd les résout tous pour s'en assurer.
const POUVOIRS_D100_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.CHAZ: {
		"tp": {
			1: ["res"], 4: ["tsu"], 7: ["anti"], 8: ["ryuka"], 12: ["zan"], 16: ["gires"], 17: ["githu"],
			18: ["brose"], 19: ["gizan"], 22: ["rever"], 28: ["nathu"], 30: ["nazan"],
			32: ["nares"], 35: ["megid"],
		},
		"jour": { 1: ["earth"], 6: ["crosscut"], 10: ["airslash"], 20: ["rayblade"], 25: ["explode"] },
		"part": { "earth": 80, "crosscut": 65, "airslash": 65, "rayblade": 50, "explode": 40 },
	},
	GameConstants.Classes.ALYS: {
		"tp": {
			1: ["foi"], 7: ["shift"], 8: ["zan"], 9: ["saner"], 15: ["gifoi"], 18: ["gizan"],
			26: ["nafoi"], 29: ["nazan"],
		},
		"jour": { 1: ["vortex"], 9: ["moonshad"], 13: ["deathslash"] },
		"part": { "vortex": 70, "moonshad": 60, "deathslash": 50 },
	},
	GameConstants.Classes.RIKA: {
		"tp": {
			1: ["res"], 6: ["saner"], 9: ["shift"], 11: ["gires"], 12: ["sar"], 13: ["deban"],
			18: ["gisar"], 24: ["nares"], 30: ["nasar"],
		},
		"jour": { 1: ["illusion"], 5: ["doubleslash"], 10: ["eliminat"], 16: ["disrupt"] },
		"part": { "illusion": 80, "doubleslash": 65, "eliminat": 55, "disrupt": 45 },
	},
	GameConstants.Classes.GRYZ: {
		"tp": { 5: ["anti"], 12: ["brose"] },
		"jour": { 1: ["crash"], 9: ["warcry"], 15: ["sweeping"] },
		"part": { "crash": 75, "warcry": 65, "sweeping": 55 },
	},
	GameConstants.Classes.RUNE: {
		"tp": {
			1: ["foi", "wat"], 6: ["gra"], 7: ["ryuka"], 8: ["anti"], 9: ["arows"], 14: ["gifoi"], 15: ["giwat"],
			20: ["seals"], 21: ["rever"], 23: ["gigra"], 25: ["nafoi"], 26: ["nawat"],
			30: ["nagra"],
		},
		"jour": {
			1: ["flaeli"], 10: ["hewn"], 24: ["diem"], 27: ["tandle"], 28: ["efess"],
			32: ["negatis"], 35: ["legeon"],
		},
		"part": {
			"flaeli": 85, "hewn": 70, "diem": 65, "tandle": 60, "efess": 55,
			"negatis": 50, "legeon": 45,
		},
	},
	GameConstants.Classes.RAJA: {
		"tp": {
			1: ["res"], 3: ["anti"], 5: ["sar"], 6: ["arows"], 7: ["rimpa"], 8: ["gires"], 11: ["rever"],
			15: ["gisar"], 21: ["nares"], 26: ["nasar"], 30: ["regen"],
		},
		"jour": {
			1: ["blessing"], 8: ["miracle"], 12: ["holyword"], 16: ["ataraxia"], 20: ["saintfire"],
		},
		"part": { "blessing": 75, "miracle": 60, "holyword": 60, "ataraxia": 40, "saintfire": 40 },
	},
	GameConstants.Classes.HAHN: {
		"tp": {
			1: ["res", "gelun"], 3: ["wat"], 7: ["rimit"], 9: ["zan"], 10: ["vol"], 11: ["gires"], 15: ["giwat"],
			19: ["savol"], 23: ["nares"], 25: ["nawat"], 27: ["nazan"],
		},
		"jour": { 1: ["vision"], 18: ["eliminat"], 28: ["astral"] },
		"part": { "vision": 75, "eliminat": 60, "astral": 55 },
	},
	GameConstants.Classes.KYRA: {
		"tp": {
			1: ["foi"], 7: ["gra"], 10: ["saner"], 12: ["rimit"], 15: ["gifoi"], 24: ["gigra"],
			26: ["nafoi"], 29: ["nares"], 32: ["nagra"],
		},
		"jour": {
			1: ["medice"], 3: ["telele"], 5: ["flaeli"], 8: ["bindwa"], 12: ["hewn"],
			14: ["warla"], 28: ["tandle"],
		},
		"part": {
			"medice": 70, "telele": 70, "flaeli": 65, "bindwa": 60, "hewn": 60,
			"warla": 50, "tandle": 50,
		},
	},
	GameConstants.Classes.WREN: {
		"tp": {},
		"jour": {
			1: ["recover"], 6: ["flare"], 8: ["spark"], 12: ["hijammer"], 15: ["barrier"],
			20: ["burstroc"], 28: ["posibolt"],
		},
		"part": {
			"recover": 80, "flare": 70, "spark": 65, "hijammer": 60, "barrier": 55,
			"burstroc": 50, "posibolt": 40,
		},
	},
	GameConstants.Classes.DEMI: {
		"tp": {},
		"jour": {
			1: ["recover"], 5: ["stasisbeam"], 9: ["spark"], 10: ["barrier"], 12: ["medicpower"],
			16: ["phonon"],
		},
		"part": {
			"recover": 80, "stasisbeam": 70, "spark": 60, "barrier": 55, "medicpower": 40,
			"phonon": 40,
		},
	},
}

## Le nombre d'utilisations JOURNALIÈRES qu'un pouvoir de NAISSANCE a d'entrée : la colonne « Daily »
## de `Docs/VBA/party_data.tsv`, où « Earth//3// » veut dire « Earth, 3 usages ». Les pouvoirs
## appris plus tard démarrent à UNE utilisation — c'est ce que l'auteur décrit du Crosscut de Chaz
## au niveau 6. Les cinq archétypes de monstres n'en ont pas besoin : un monstre tient ses comptes
## de sa propre fiche (voir le catalogue des monstres).
const USAGES_DEPART_D100_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.CHAZ: { "earth": 3 },
	GameConstants.Classes.ALYS: { "vortex": 2 },
	GameConstants.Classes.RIKA: { "illusion": 3 },
	GameConstants.Classes.GRYZ: { "crash": 2 },
	GameConstants.Classes.RUNE: { "flaeli": 3 },
	GameConstants.Classes.RAJA: { "blessing": 3 },
	GameConstants.Classes.HAHN: { "vision": 3 },
	GameConstants.Classes.KYRA: { "medice": 2 },
	GameConstants.Classes.WREN: { "recover": 3 },
	GameConstants.Classes.DEMI: { "recover": 3 },
}


## La colonne « Total XP » de la feuille : XP TOTALE (cumulée) pour ÊTRE au niveau N, niveaux 1
## à 100 (index 0 = niveau 1 = 0).
##
## ⚠️ Elle n'est PLUS donnée aux classes, et elle ne l'a jamais été qu'à une seule : c'est la
## courbe de RUNE (échelle 29, Coef A 0,50258, Coef B 0,3). Chaque héros a la sienne, calculée par
## sa propre échelle (voir CROISSANCE_D100_PAR_CLASSE) — cette table reste ici comme RÉFÉRENCE :
## `Tests/test_courbe_xp.gd` vérifie que la formule du classeur la reproduit chiffre pour chiffre.
const XP_D100: Array[int] = [
	0, 29, 151, 412, 875, 1598, 2640, 4059, 5914, 8263, 11165, 14678,
	18861, 23771, 29467, 36008, 43451, 51855, 61278, 71779, 83415, 96245, 110327, 125719,
	142479, 160665, 180336, 201549, 224363, 248836, 275026, 302990, 332787, 364475, 398112, 433756,
	471465, 511297, 553310, 597562, 644111, 693015, 744332, 798120, 854437, 913341, 974889, 1039140,
	1106152, 1175982, 1248689, 1324330, 1402963, 1484646, 1569437, 1657394, 1748575, 1843038, 1940840, 2042040,
	2146695, 2254863, 2366602, 2481970, 2601025, 2723824, 2850425, 2980887, 3115266, 3253621, 3396010, 3542490,
	3693119, 3847955, 4007056, 4170480, 4338284, 4510526, 4687264, 4868556, 5054460, 5245033, 5440333, 5640418,
	5845345, 6055172, 6269957, 6489758, 6714633, 6944639, 7179834, 7420276, 7666022, 7917131, 8173659, 8435665,
	8703206, 8976341, 9255126, 9539620
]


## Construit la croissance d'une classe d100 depuis sa table : les POURCENTAGES seulement.
##
## ⚠️ Les dés de réserves (« pv_faces » de l'ancienne version) n'existent plus ici : ils
## appartiennent à la CLASSE — voir _fabriquer_classe, qui pose `de_vie` / `de_mp`.
static func _fabriquer_croissance(id_classe: GameConstants.Classes) -> CroissanceD100:
	var donnees: Dictionary = CROISSANCE_D100_PAR_CLASSE.get(id_classe, {})
	var croissance := CroissanceD100.new()
	var chances := {}
	for cle in donnees:
		var valeur: Variant = donnees[cle]
		if valeur is Array:
			chances[cle] = _copier_ints(valeur)
	croissance.stats = chances
	return croissance


## Les caractéristiques de DÉPART des classes du d100 : ce que la classe donne au-dessus de la
## BASE du mode AUCUNE — 7 dans un jeu du d100 (voir GameConstants.BASES_SANS_REPARTITION), comme
## une race du d20 donne « +2 en Constitution ». C'est le PROFIL de la classe — sa force est
## ailleurs, sa faiblesse aussi.
##
## Provenance : le profil de niveau 1 des dix héros dans `Docs/VBA/party_data.tsv`, colonnes
## « B-For B-Con B-Dex B-Agi B-Int B-Men » — les colonnes de BASE, **reprises telles quelles**,
## delta = colonne B- − base. Chaz a 9 en Force dans la feuille : 7 + 2 = 9. Gryz a 5 en Agilité
## dans la feuille : il commence à 5, pas à 8. Les valeurs du classeur vivent de 3 à 12, donc ces
## modificateurs sont plus grands que ceux d'une race du d20 : c'est voulu, la création du d100 ne
## distribue aucun point, la classe EST la répartition.
##
## ⚠️ La base et ces écarts vont ENSEMBLE : changer la base les décale d'autant, sinon un héros
## perd la différence (les valeurs de la feuille doivent rester `base + profil`).
##
## ⚠️ POURQUOI LES COLONNES « B- » ET NON LES SIMPLES. La feuille publie DEUX séries : « Int » et
## « E-Int », où E- dit ce que les OBJETS apportent. La colonne simple est donc le TOTAL, base et
## équipement compris (Rune a 12 en Intelligence, dont 1 par sa canne en bois). Un profil bâti dessus
## ferait entrer le bonus de la canne dans la base du personnage — et la fiche, qui ajoute
## l'équipement de son côté, le compterait une seconde fois. Un héros créé sans rien doit valoir la
## BASE : c'est « B-Int » qui fait foi.
## Int 0 / Men 0 chez Wren et Demi (androïdes) donnent −10 : le classeur dit bien zéro, et ces
## deux-là n'ont de toute façon ni TP ni pouvoirs.
##
## Les cinq archétypes de monstres n'y figurent pas : les monstres tiennent leurs vraies
## valeurs de leur propre fiche, pas d'un profil de classe.
const MODIFICATEURS_D100_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.CHAZ: {
		"force": 2, "constitution": 0, "dexterite": 0, "agilite": -1, "intelligence": -1, "mental": -1
	},
	GameConstants.Classes.ALYS: {
		"force": 1, "constitution": -1, "dexterite": 2, "agilite": 1, "intelligence": -2, "mental": -1
	},
	GameConstants.Classes.RIKA: {
		"force": 0, "constitution": -2, "dexterite": 3, "agilite": 3, "intelligence": -2, "mental": -3
	},
	GameConstants.Classes.GRYZ: {
		"force": 4, "constitution": 1, "dexterite": 0, "agilite": -2, "intelligence": -3, "mental": -4
	},
	GameConstants.Classes.RUNE: {
		"force": -3, "constitution": -3, "dexterite": -1, "agilite": -2, "intelligence": 4, "mental": 3
	},
	GameConstants.Classes.RAJA: {
		"force": -2, "constitution": -3, "dexterite": -1, "agilite": -3, "intelligence": 3, "mental": 4
	},
	GameConstants.Classes.HAHN: {
		"force": -1, "constitution": -3, "dexterite": -1, "agilite": -2, "intelligence": 2, "mental": 2
	},
	GameConstants.Classes.KYRA: {
		"force": -1, "constitution": -2, "dexterite": 0, "agilite": 0, "intelligence": 1, "mental": 1
	},
	GameConstants.Classes.WREN: {
		"force": 3, "constitution": 2, "dexterite": 0, "agilite": -2, "intelligence": -7, "mental": -7
	},
	GameConstants.Classes.DEMI: {
		"force": 2, "constitution": 1, "dexterite": 1, "agilite": -1, "intelligence": -7, "mental": -7
	}
}


## Les capacités d'une classe d100 : les colonnes « PowerLearn » et « DailyLearn » de la feuille
## réunies en un seul { niveau: [identifiants] } — le format de DefinitionClasse.capacites, celui
## que lit FicheEntite.augmenter_niveau().
static func _fabriquer_capacites_d100(id_classe: GameConstants.Classes) -> Dictionary:
	var donnees: Dictionary = POUVOIRS_D100_PAR_CLASSE.get(id_classe, {})
	var par_niveau := {}
	for cle in ["tp", "jour"]:
		var table: Dictionary = donnees.get(cle, {})
		for niveau in table:
			var ids: Array = par_niveau.get(int(niveau), [])
			var ajouts: Array = table[niveau]
			for id_cap in ajouts:
				ids.append(str(id_cap))
			par_niveau[int(niveau)] = ids
	return par_niveau


## Les PV et les TP du NIVEAU 1, tels que le classeur les donne (colonnes HP / TP de
## `Docs/VBA/party_data.tsv` — les colonnes HPmax / TPmax portent les mêmes valeurs, la fiche
## d'origine démarre donc pleine). Une valeur FIXE ici prend le pas sur le dé de vie et sur la
## table de mana : le d100 ne jette pas ses PV de départ, sa feuille les donne.
## Les cinq archétypes de monstres n'y figurent pas : un monstre tient ses PV de sa fiche.
const DEPART_D100_PAR_CLASSE: Dictionary = {
	GameConstants.Classes.CHAZ: { "pv": 25, "tp": 10 },
	GameConstants.Classes.ALYS: { "pv": 24, "tp": 16 },
	GameConstants.Classes.RIKA: { "pv": 26, "tp": 15 },
	GameConstants.Classes.GRYZ: { "pv": 36, "tp": 6 },
	GameConstants.Classes.RUNE: { "pv": 18, "tp": 32 },
	GameConstants.Classes.RAJA: { "pv": 16, "tp": 30 },
	GameConstants.Classes.HAHN: { "pv": 21, "tp": 25 },
	GameConstants.Classes.KYRA: { "pv": 22, "tp": 26 },
	GameConstants.Classes.WREN: { "pv": 42, "tp": 0 },
	GameConstants.Classes.DEMI: { "pv": 34, "tp": 0 }
}

## Races : modificateurs, compétences, et — pour une race du CODE — rien d'autre. ⚠️ Ni plafond de
## niveau ni restriction de classe ne sont imposés de l'extérieur : ce sont les fichiers de
## Resources/Races qui décident, par leurs champs `niveau_max` et `classes_autorisees`.
const DETAILS_RACES: Dictionary = {
	#GameConstants.Races.HUMAIN: {
		#"modificateurs": { "chance": 1 }, "niveau_max": 0,
		#"classes": [], "competences": { "perception": 1 }
	#},
	#GameConstants.Races.NAIN: {
		#"modificateurs": { "force": 1, "dexterite": -1, "constitution": 2 }, "niveau_max": 12,
		#"classes": [GameConstants.Classes.GUERRIER, GameConstants.Classes.VOLEUR],
		#"competences": { "desamorcage": 2, "perception": 1 }
	#},
	#GameConstants.Races.ELFE: {
		#"modificateurs": { "dexterite": 2, "constitution": -1, "intelligence": 1 }, "niveau_max": 12,
		#"classes": [GameConstants.Classes.GUERRIER, GameConstants.Classes.MAGE],
		#"competences": { "perception": 2 }
	#},
	#GameConstants.Races.HALFELIN: {
		#"modificateurs": { "force": -1, "dexterite": 2, "chance": 2 }, "niveau_max": 10,
		#"classes": [GameConstants.Classes.GUERRIER, GameConstants.Classes.VOLEUR],
		#"competences": { "crochetage": 2, "perception": 1 }
	#},
	#GameConstants.Races.MONSTRE: { "modificateurs": {}, "niveau_max": 0, "classes": [], "competences": {} },
	#GameConstants.Races.ALL: { "modificateurs": {}, "niveau_max": 0, "classes": [], "competences": {} }
}


## ==============================================================================
## API
## ==============================================================================

static func get_classe(id: GameConstants.Classes) -> DefinitionClasse:
	_construire()
	return _classes.get(id)


static func get_race(id: GameConstants.Races) -> DefinitionRace:
	_construire()
	return _races.get(id)


## ==============================================================================
## LE NOM D'UNE CLASSE ET D'UNE RACE — LA RESSOURCE, ET RIEN D'AUTRE
## ==============================================================================
## ⭐⭐⭐ « J'aimerais vraiment cesser cette confusion avec les choses écrites en dur dans le code -> ça doit
## DEGAGER ! On utilise une ressource et point » (16 déc. 2026). ⚠️⚠️ LE DÉFAUT QU'ON FERME ICI : l'écran lisait
## `GameConstants.get_nom_classe`, qui répondait « Chaz (chasseur force) » pendant que la ressource de la classe
## disait « Protecteur ». DEUX vérités, et c'était celle du CODE qui s'affichait — donc l'auteur changeait sa
## ressource et ne voyait rien bouger.
##
## ⭐⭐⭐ CE QU'UNE CLASSE HORS DU DOSSIER DEVIENT — ET POURQUOI LE REPLI DU CODE EST NORMAL (16 déc. 2026,
## deuxième décision de l'auteur : « Je ne comprends pas pourquoi tu veux me générer 13 classes d20 ? Elles sont
## dans l'enum certes, mais si la config pointe un dossier avec uniquement 4 d'entre elles on n'utilise que ces
## 4 là en jeu. La seule exception que je vois sont les classes de monstre qui elles devraient avoir un repli car
## n'existent pas en ressource pour le moment dans aucun système. ») :
##
##   • une classe DU DOSSIER a sa ressource ⇒ son nom vient d'elle, et de rien d'autre ;
##   • une classe HORS du dossier n'est PAS utilisée par la partie : les catalogues sont filtrés par ce dossier
##     (voir get_classes_du_systeme), donc aucun écran ne demande son nom. Si un chemin la demande quand même,
##     elle garde les valeurs de la FABRIQUE DU CODE (`_fabriquer_*`, tables `GameConstants.NOMS_*`) : ⭐ C'EST LE
##     REPLI, et il est LÉGITIME — c'est ce qui fait vivre les classes de monstre, dont le bestiaire a besoin alors
##     qu'AUCUN système ne les fournit en ressource. Il ne se signale pas : ce n'est pas un défaut ;
##   • une classe qui n'existe NULLE PART (ni dossier, ni fabrique) reste un défaut de données, et là on SIGNALE.
##
## ⚠️⚠️ CONSÉQUENCE : il n'y a RIEN À ÉCRIRE pour les treize classes du d20 que l'énuméré porte sans qu'aucun
## dossier ne les fournisse. Les générer serait écrire des .tres que personne ne lit.
##
## ⚠️ LE CODE N'INVENTE TOUJOURS AUCUN NOM POUR UNE CLASSE QU'ON JOUE : ces trois fonctions lisent la définition
## (donc la ressource, quand elle existe), et une classe qui n'existe nulle part rend l'IDENTIFIANT de l'énuméré
## (« CHAZ ») au lieu d'une phrase inventée.
static func nom_de_classe(id_classe: GameConstants.Classes) -> String:
	var def_classe := get_classe(id_classe)
	# ⭐⭐⭐ LA RESSOURCE QUI EXISTE DÉCIDE, MÊME QUAND ELLE NE DIT RIEN (21 déc. 2026, demande de l'auteur : « si une
	# race n'a pas de nom dans son champ c'est possible de laisser l'affichage vide sur la fiche plutôt que l'ID […]
	# si je décide qu'elle a de l'importance plus tard afficher le nom ne demandera aucune modif juste renseigner le
	# champ dans le tres ! »).
	# ⚠️⚠️ DONC UNE RESSOURCE SANS NOM REND UNE CHAÎNE VIDE, jamais l'identifiant : un nom vide est un état
	# PARFAITEMENT LÉGITIME (la race « générique » du SRPG, qui n'influence rien aujourd'hui), et c'est la DONNÉE qui
	# parle. L'identifiant ne reste que le dernier recours d'une ressource qui N'EXISTE PAS — un vrai défaut de
	# données, et celui-là on le signale.
	# ⭐ Le jour où l'auteur remplit le champ dans son .tres, le nom s'affiche : il n'y a RIEN à changer ici.
	if def_classe != null:
		return def_classe.nom.strip_edges()
	_signaler_la_definition_absente("classe", identifiant_de_classe(id_classe), dossier_du_jeu_classes)
	return identifiant_de_classe(id_classe)


static func nom_de_race(id_race: GameConstants.Races) -> String:
	var def_race := get_race(id_race)
	# ⭐⭐⭐ MÊME RÈGLE QUE POUR LES CLASSES, juste au-dessus (21 déc. 2026) : la ressource qui EXISTE décide, même
	# quand elle ne dit rien — sa race « générique » du SRPG porte un identifiant et pas de nom, et la fiche n'a donc
	# rien à écrire. Un nom vide n'est pas un défaut de données, c'est une donnée.
	# ⚠️ L'identifiant ne reste que pour une ressource ABSENTE, et là seulement on signale.
	if def_race != null:
		return def_race.nom.strip_edges()
	_signaler_la_definition_absente("race", identifiant_de_race(id_race), dossier_du_jeu_races)
	return identifiant_de_race(id_race)


## ⚠️ UNE ABRÉVIATION AUSSI VIENT DE SA RESSOURCE : celle qu'elle écrit, sinon les trois premières lettres de SON
## nom. Sans définition, on rend les trois premières lettres de l'identifiant — jamais une table du code.
static func abrege_de_classe(id_classe: GameConstants.Classes) -> String:
	var def_classe := get_classe(id_classe)
	if def_classe != null and not def_classe.get_abrege().strip_edges().is_empty():
		return def_classe.get_abrege().strip_edges()
	# ⚠️ Même règle : une classe qui EXISTE mais ne dit pas son abréviation n'est pas un défaut de données — on prend
	# les trois premières lettres de son identifiant, et on ne signale que l'absence de ressource.
	if def_classe == null:
		_signaler_la_definition_absente("classe", identifiant_de_classe(id_classe), dossier_du_jeu_classes)
	return identifiant_de_classe(id_classe).substr(0, 3)


## ⭐ L'IDENTIFIANT D'UN ÉNUMÉRÉ, tel que le code l'écrit (« CHAZ », « PARMANIAN »). ⚠️ CE N'EST PAS UN NOM : c'est
## le mot technique, celui qu'on montre quand aucune donnée ne dit mieux — et celui qu'on demande à l'auteur
## d'écrire dans une ressource. Il vient de l'énuméré lui-même, donc il ne peut pas mentir sur sa propre donnée.
static func identifiant_de_classe(id_classe: GameConstants.Classes) -> String:
	var index: int = int(id_classe)
	var valeurs: Array = GameConstants.Classes.values()
	var place: int = valeurs.find(index)
	if place < 0:
		return "CLASSE %d" % index
	return str(GameConstants.Classes.keys()[place])


static func identifiant_de_race(id_race: GameConstants.Races) -> String:
	var index: int = int(id_race)
	var valeurs: Array = GameConstants.Races.values()
	var place: int = valeurs.find(index)
	if place < 0:
		return "RACE %d" % index
	return str(GameConstants.Races.keys()[place])


## ⚠️ ON SIGNALE UNE FOIS PAR IDENTIFIANT, jamais à chaque image : cet appel vient d'un écran qui se redessine, et
## vingt mille lignes identiques noieraient le vrai message. Le message NOMME le dossier à corriger, parce que
## c'est la seule chose utile à faire ensuite.
static var _deja_signalees: Dictionary = {}

static func _signaler_la_definition_absente(genre: String, identifiant: String, dossier: String) -> void:
	var cle := "%s:%s" % [genre, identifiant]
	if _deja_signalees.has(cle):
		return
	_deja_signalees[cle] = true
	push_error(
		"Aucune ressource de %s pour « %s » : %s n'en contient pas. C'est un défaut de DONNÉES — le nom affiché "
		% [genre, identifiant, dossier if not dossier.is_empty() else "(aucun dossier déclaré)"]
		+ "est l'identifiant tant qu'aucun .tres ne le porte."
	)


## ⚠️⚠️ LE REPLI DU CODE NE SE SIGNALE PLUS (16 déc. 2026). Une classe (ou une race) qui n'a pas de ressource reçoit
## son nom de la FABRIQUE DU CODE (`_fabriquer_*`, tables `GameConstants.NOMS_*`) — et c'est NORMAL : la partie ne
## lit que les classes de son dossier, et celles qui vivent hors de ce dossier ne sont demandées par aucun écran ;
## celles qui restent sont les classes de MONSTRE, qu'aucun système ne fournit en ressource et que le bestiaire
## doit pourtant nommer. Le message « le nom vient encore du CODE, écris son .tres » qui vivait ici ne pouvait donc
## se déclencher QUE sur des cas légitimes : il a été retiré (décision de l'auteur, ses mots en tête de ce bloc).


static func get_toutes_classes() -> Array[DefinitionClasse]:
	_construire()
	var liste: Array[DefinitionClasse] = []
	for def_classe in _classes.values():
		liste.append(def_classe)
	return liste


static func get_toutes_races() -> Array[DefinitionRace]:
	_construire()
	var liste: Array[DefinitionRace] = []
	for def_race in _races.values():
		liste.append(def_race)
	return liste


## ==============================================================================
## LE TRI PAR SYSTÈME : LA SEULE PORTE POUR PEUPLER UN ÉCRAN
## ==============================================================================
## Une classe (ou une race) écrite pour le d100 n'a rien à faire dans une partie en d20 : ses
## caractéristiques, ses valeurs et ses prérequis ne veulent pas dire la même chose. Ces deux
## fonctions sont donc le SEUL chemin à passer pour proposer un choix au joueur — un écran qui
## lit `GameConstants.Classes` en direct finirait par montrer les deux catalogues à la fois.
##
## Le paramètre a pour défaut le système de la partie, qui est de toute façon le seul cas réel.

static func get_classes_du_systeme(
	systeme: int = -1
) -> Array[DefinitionClasse]:
	if systeme < 0:
		systeme = GameState.systeme_de_regles
	var liste: Array[DefinitionClasse] = []
	for def_classe in get_toutes_classes():
		# ⚠️ TROIS portes, et dans cet ordre : le SYSTÈME (une classe du d100 n'a rien à faire dans
		# une partie en d20), la DÉFINITION (l'auteur l'a retirée du moteur) et le DOSSIER DU JEU
		# (un jeu qui nomme le sien ne propose que ce que ce dossier contient).
		# C'est le seul endroit à connaître : un écran qui lit GameConstants.Classes en direct
		# finirait par montrer les deux catalogues à la fois.
		if def_classe.systeme != systeme or not def_classe.disponible:
			continue
		if not dossier_du_jeu_classes.is_empty() and not _ids_du_dossier_classes.has(def_classe.id):
			continue
		liste.append(def_classe)
	return liste


static func get_races_du_systeme(
	systeme: int = -1
) -> Array[DefinitionRace]:
	if systeme < 0:
		systeme = GameState.systeme_de_regles
	var liste: Array[DefinitionRace] = []
	for def_race in get_toutes_races():
		# Mêmes trois portes que pour les classes : le système, la définition, le dossier du jeu.
		if def_race.systeme != systeme or not def_race.disponible:
			continue
		if not dossier_du_jeu_races.is_empty() and not _ids_du_dossier_races.has(def_race.id):
			continue
		liste.append(def_race)
	return liste


## ==============================================================================
## LES BACKGROUNDS (voir DOSSIER_BACKGROUNDS, à la déclaration du dossier)
## ==============================================================================
## ⭐⭐⭐⭐⭐ LA LECTURE D'UN BACKGROUND EST LA PLUS SIMPLE DU CATALOGUE, ET C'EST VOULU : il n'y a, derrière lui,
## AUCUNE définition fabriquée en code, AUCUNE dérogation de système à réappliquer, AUCUN identifiant d'énuméré à
## traduire. C'est ce que le dossier donne, et rien d'autre — d'où les trois fonctions ci-dessous et pas une de
## plus.
##
## ⚠️⚠️ IL N'Y A PAS DE `_signaler_la_definition_absente` ICI : un background inconnu n'est PAS un défaut de
## données. Une classe ou une race absente casse l'affichage d'une fiche (son nom EST son identité), un background
## absent ne casse RIEN — il n'ajoute simplement rien. Un personnage garde donc son identifiant de background même
## si l'auteur a retiré la fiche du catalogue (c'est `FicheEntite.get_definition_background()` qui rend null, et
## les trois portes de la création se contentent de ne rien ajouter).

## Tous les backgrounds du dossier, dans l'ordre du chargement. ⚠️ AUCUN n'est écarté ici : ni par système, ni par
## le drapeau `proposable` — c'est `get_backgrounds_du_systeme` puis `CreationPersonnage.get_backgrounds_jouables`
## qui trient, dans cet ordre, comme pour les races.
static func get_tous_backgrounds() -> Array[DefinitionBackground]:
	_construire()
	var liste: Array[DefinitionBackground] = []
	for def_background in _backgrounds.values():
		liste.append(def_background)
	return liste


## Les backgrounds d'un système de règles — le seul filtre que lit un écran. Comme pour les classes, le paramètre a
## pour défaut le système de la partie, qui est de toute façon le seul cas réel.
static func get_backgrounds_du_systeme(systeme: int = -1) -> Array[DefinitionBackground]:
	if systeme < 0:
		systeme = GameState.systeme_de_regles
	var liste: Array[DefinitionBackground] = []
	for def_background in get_tous_backgrounds():
		if def_background.systeme == systeme:
			liste.append(def_background)
	return liste


## ⚠️ LA SEULE PORTE DE LECTURE D'UN BACKGROUND, et elle rend null sans rien dire quand l'identifiant est vide ou
## inconnu : un background n'est jamais obligatoire (voir le bandeau de DOSSIER_BACKGROUNDS). Une fiche qui ne le
## trouve pas reste donc une fiche parfaitement jouable.
static func get_background(id_background: String) -> DefinitionBackground:
	_construire()
	if id_background.strip_edges().is_empty():
		return null
	return _backgrounds.get(id_background.strip_edges()) as DefinitionBackground


## Le nom à montrer pour un background : celui de sa définition, sinon — et seulement s'il y a bien un identifiant à
## montrer — l'identifiant lui-même. ⚠️ C'est le même contrat que `nom_de_classe`, à une réserve près : ici, un
## identifiant inconnu n'est pas signalé comme un défaut, parce que ce n'en est pas un.
static func nom_de_background(id_background: String) -> String:
	var def_background := get_background(id_background)
	if def_background != null:
		return def_background.nom.strip_edges()
	return id_background.strip_edges()


## ==============================================================================
## LES SOUS-CLASSES (voir DOSSIER_SOUS_CLASSES, à la déclaration du dossier)
## ==============================================================================
## ⭐⭐⭐⭐⭐ MÊME LECTURE QUE LES BACKGROUNDS, PLUS UNE PORTE QUI N'EXISTE QUE POUR ELLES : `get_sous_classes_de_classe`,
## qui fait parler la DOUBLE DÉCLARATION (la classe liste, la sous-classe déclare sa classe parente) et SIGNALE l'écart.

## Toutes les sous-classes du dossier, dans l'ordre du chargement.
static func get_toutes_sous_classes() -> Array[DefinitionSousClasse]:
	_construire()
	var liste: Array[DefinitionSousClasse] = []
	for def_sous_classe in _sous_classes.values():
		liste.append(def_sous_classe)
	return liste


## Les sous-classes d'un système de règles — le premier filtre, comme pour les classes et les backgrounds.
static func get_sous_classes_du_systeme(systeme: int = -1) -> Array[DefinitionSousClasse]:
	if systeme < 0:
		systeme = GameState.systeme_de_regles
	var liste: Array[DefinitionSousClasse] = []
	for def_sous_classe in get_toutes_sous_classes():
		if def_sous_classe.systeme == systeme:
			liste.append(def_sous_classe)
	return liste


## ⚠️ LA SEULE PORTE DE LECTURE D'UNE SOUS-CLASSE, et elle rend null sans rien dire quand l'identifiant est vide ou
## inconnu : une fiche garde son identifiant même si le catalogue a changé, et elle ne s'en porte pas plus mal.
static func get_sous_classe(id_sous_classe: String) -> DefinitionSousClasse:
	_construire()
	if id_sous_classe.strip_edges().is_empty():
		return null
	return _sous_classes.get(id_sous_classe.strip_edges()) as DefinitionSousClasse


## Le nom à montrer pour une sous-classe : celui de sa définition, sinon l'identifiant lui-même (et sans rien signaler,
## comme pour un background : une fiche qui garde un identifiant retiré n'est pas un défaut de données).
static func nom_de_sous_classe(id_sous_classe: String) -> String:
	var def_sous_classe := get_sous_classe(id_sous_classe)
	if def_sous_classe != null:
		return def_sous_classe.nom.strip_edges()
	return id_sous_classe.strip_edges()


## ⭐⭐⭐⭐⭐ CELLES QU'UNE CLASSE OUVRE — la liste de la CLASSE (`DefinitionClasse.sous_classes`), résolue et jugée par
## la déclaration de chaque fiche. C'est la porte que lit le choix du joueur (FicheEntite.get_candidats_sous_classes).
##
## ⚠️⚠️ DEUX GARDES, ET LES DEUX SE DISENT — c'est tout l'intérêt de la double déclaration :
##   • un identifiant qui n'existe NULLE PART est un défaut de DONNÉES, et il se signale une fois (voir
##     `_signaler_la_definition_absente`) : sans ça, le choix s'ouvrirait à vide sans rien expliquer ;
##   • une sous-classe qui déclare une AUTRE classe parente est ÉCARTÉE : elle puise dans sa propre liste de sorts et
##     ses propres capacités, donc l'appliquer de force à une classe pour laquelle elle n'est pas écrite ferait
##     exactement ce qu'elle dit ne pas être. L'écart se signale aussi (voir `_signaler_la_sous_classe_mal_accrochee`).
static func get_sous_classes_de_classe(
	id_classe: GameConstants.Classes,
	systeme: int = -1
) -> Array[DefinitionSousClasse]:
	if systeme < 0:
		systeme = GameState.systeme_de_regles
	var liste: Array[DefinitionSousClasse] = []
	var def_classe := get_classe(id_classe)
	if def_classe == null:
		return liste
	for identifiant in def_classe.sous_classes:
		var def_sous_classe := get_sous_classe(identifiant)
		if def_sous_classe == null:
			_signaler_la_definition_absente("sous-classe", identifiant, dossier_sous_classes)
			continue
		if def_sous_classe.systeme != systeme:
			continue
		if not def_sous_classe.est_ouverte_a(id_classe):
			_signaler_la_sous_classe_mal_accrochee(identifiant, id_classe, def_sous_classe.classe_parente)
			continue
		liste.append(def_sous_classe)
	return liste


## ⚠️⚠️ LE MESSAGE DE LA DOUBLE DÉCLARATION QUI SE CONTREDIT, dit UNE FOIS par couple (voir `_deja_signalees`, dont
## c'est le même remède) : ces portes se lisent à chaque création, à chaque montée de niveau et à chaque
## rafraîchissement d'écran, donc une ligne par appel noierait le journal.
##
## ⭐ ET LA RÈGLE EST DONNÉE, pas seulement le défaut : c'est la FICHE de la sous-classe qui gagne (« elle appartient à
## X »), parce que c'est elle qui porte sa liste de sorts, ses capacités et son niveau d'accès.
##
## ⚠️ C'EST UN AVERTISSEMENT, PAS UNE ERREUR (à la différence d'une définition ABSENTE, qui casse l'affichage d'une
## fiche et que `_signaler_la_definition_absente` annonce en erreur) : ici les deux fiches existent, le moteur sait
## parfaitement continuer sans celle qu'il écarte, et il ne reste qu'une liste à corriger.
static func _signaler_la_sous_classe_mal_accrochee(
	identifiant: String,
	id_classe: GameConstants.Classes,
	parente_declaree: GameConstants.Classes
) -> void:
	var cle := "sous-classe-mal-accrochee:%s:%d" % [identifiant, int(id_classe)]
	if _deja_signalees.has(cle):
		return
	_deja_signalees[cle] = true
	push_warning(
		"La classe %s liste la sous-classe « %s », qui se déclare pour %s : elle est ÉCARTÉE de la liste de la "
		% [identifiant_de_classe(id_classe), identifiant, identifiant_de_classe(parente_declaree)]
		+ "classe. C'est un défaut de DONNÉES — corriger la fiche (`classe_parente`) ou la liste de la classe."
	)


## COMMENT ON MONTE DE NIVEAU — la seule règle qui appartient à la PARTIE et non à la classe. Elle
## vit dans la configuration de partie (ConfigurationPartie.mode_montee), qu'un écran peut changer
## en cours de route ; sans configuration chargée, `ConfigurationPartie.get_active()` répond à sa
## place (le défaut du code).
static func get_mode_montee() -> GameConstants.ModeMontee:
	return ConfigurationPartie.get_active().mode_montee


## Une race peut-elle embrasser une classe ?
##
## ⭐ AUCUNE restriction n'est imposée de l'extérieur : seule la race ÉCRITE décide, par son champ
## `classes_autorisees` (une liste VIDE = toutes les classes). Une race sans fichier, ou sans liste,
## ouvre donc tout — et c'est la classe, et elle seule, qui décide de ce qu'elle fait.
static func peut_embrasser(id_race: GameConstants.Races, id_classe: GameConstants.Classes) -> bool:
	var race := get_race(id_race)
	if race == null:
		return true
	return race.autorise(id_classe)


## ==============================================================================
## CONSTRUCTION
## ==============================================================================

static func _construire(forcer: bool = false) -> void:
	if not forcer and _construit and not _classes.is_empty():
		return

	# On repart d'une ardoise propre : l'erreur de configuration d'un chargement précédent ne doit pas survivre à
	# un rechargement réussi.
	erreur_de_configuration = ""
	_tables_archetypes = _construire_les_tables()
	_classes.clear()
	_races.clear()
	_classes_code.clear()
	_races_code.clear()
	# ⚠️ Les BACKGROUNDS n'ont pas de version « code » : leur catalogue est ce que le disque donne, et rien d'autre
	# (voir le bandeau de DOSSIER_BACKGROUNDS). Vider suffit donc à les oublier proprement.
	_backgrounds.clear()
	# ⚠️ LES SOUS-CLASSES NON PLUS : même famille de données, même absence de repli en code.
	_sous_classes.clear()

	for id_classe in ARCHETYPE_PAR_CLASSE:
		var def_classe := _fabriquer_classe(id_classe)
		_classes_code[id_classe] = def_classe
		_classes[id_classe] = def_classe

	for id_race in DETAILS_RACES:
		var def_race := _fabriquer_race(id_race)
		_races_code[id_race] = def_race
		_races[id_race] = def_race

	# Et PAR-DESSUS : ce qui est écrit à la main dans les dossiers de définitions (voir
	# « LES RESSOURCES PRENNENT LA PRIORITÉ SUR LE CODE », plus bas).
	_charger_les_ressources()

	_construit = true


## ==============================================================================
## LES RESSOURCES PRENNENT LA PRIORITÉ SUR LE CODE
## ==============================================================================
## Une classe (ou une race) écrite dans Resources/Classes (Resources/Races) REMPLACE, pour le même
## identifiant, celle que le code vient de construire. C'est le contrat du reste du projet — les
## objets, les monstres, les pouvoirs — : **ce qui est ÉCRIT gagne sur ce qui est construit**.
##
## Le code reste donc le DÉFAUT : tant qu'aucune ressource n'existe, on joue la table du code. Une
## ressource peut être ajoutée AU COMPTE-GOUTTES, et une classe sans ressource ne bouge pas d'un
## iota — c'est ce qui permet d'écrire les dix héros du d100 un par un.
##
## ⚠️ La ressource REMPLACE, elle ne COMPLÈTE pas : un .tres qui ne déclare pas de croissance donne
## une classe SANS croissance. C'est volontaire (on veut éditer une définition d'un bloc), mais ça
## veut dire qu'on part des valeurs du code : le plus sûr est de les GÉNÉRER d'abord — voir
## Outils/classes_vers_tres.gd, qui écrit une ressource à partir de la définition en code.
##
## ⚠️ Une copie générée fige la définition telle que le CODE la construit aujourd'hui (tables
## d'attaque, de sauvegardes, de mana, d'emplacements) — et le code est VIDE par défaut : une classe
## n'a donc ses nombres que si son .tres les porte. ⚠️ Un outil qui RÉGÉNÈRE une classe déjà écrite
## (voir Outils/classes_vers_tres.gd) part donc du code et REMPLACE son fichier : les tables que
## l'auteur y avait mises (les emplacements de sorts du mage, par exemple) sont perdues. Écrire un
## .tres neuf est le geste normal ; en réécrire un qui vit est un geste à faire en connaissance.
## ⚠️⚠️ DEPUIS LE 20 DÉCEMBRE 2026, L'OUTIL NE PEUT PLUS LE FAIRE PAR ACCIDENT : un fichier déjà écrit
## est SAUTÉ (il rend la liste « sautees »), et son usage est de garnir ce qui MANQUE. Réécrire une
## définition qui vit demande maintenant `forcer` — un geste exprès, en connaissance de cause.

const DOSSIER_CLASSES: String = "res://Resources/Classes"
const DOSSIER_RACES: String = "res://Resources/Races"

## ⭐⭐⭐⭐⭐ LES BACKGROUNDS DU PERSONNAGE — le dossier où l'auteur les écrit (6 janv. 2027).
##
## ⚠️⚠️ UN DOSSIER ABSENT OU VIDE N'EST **PAS** UNE ERREUR, et c'est TOUTE la différence avec les deux dossiers
## ci-dessus. Une classe et une race sont des valeurs du MOTEUR : une partie sans elles n'a pas de personnage à
## créer, donc un dossier vide est un défaut de configuration qu'on signale. Un background, lui, est un EXTRA —
## le d100 n'en connaît même pas la notion, et l'auteur l'a écrit ainsi (« ça me semble pas compliqué, il apporte
## quelques extras »). Un jeu qui n'en déclare aucun se joue exactement comme avant, en silence : c'est le
## résultat voulu, pas un manque à combler.
const DOSSIER_BACKGROUNDS: String = "res://Resources/Backgrounds"

## ⭐⭐⭐⭐⭐ LES SOUS-CLASSES DU PERSONNAGE — le dossier où l'auteur les écrit (6 janv. 2027).
##
## ⚠️ MÊME RÈGLE QUE POUR LES BACKGROUNDS, et pour la même raison : une sous-classe est un EXTRA, pas une valeur du
## moteur. Un dossier vide ou absent veut donc dire « ce jeu n'en propose aucune » (le d100), jamais une erreur de
## configuration — c'est la différence avec les classes et les races, dont le dossier vide est un défaut d'auteur.
const DOSSIER_SOUS_CLASSES: String = "res://Resources/SousClasses"

## Les dossiers réellement fouillés. Ce sont des VARIABLES, pas des constantes : l'auteur range ses
## ressources comme il l'entend (il peut déplacer un dossier demain), et la suite de tests peut les
## pointer sur un dossier d'essai sans jamais toucher à ceux du projet.
static var dossier_classes: String = DOSSIER_CLASSES
static var dossier_races: String = DOSSIER_RACES


## ⭐ LE DOSSIER DU JEU EN COURS. Vide — le cas de tous les jeux d'avant cette ressource —, on LIT les
## dossiers du MOTEUR et le catalogue est tout ce que le système propose.
##
## Un jeu qui en nomme un, en revanche, LIT ET N'OFFRE QUE ses dossiers : plusieurs jeux cohabitent
## donc dans les mêmes Resources sans se voir (un dossier = un jeu), et un seul dossier est lu à la
## fois. Les définitions qu'on y trouve REMPLACENT celles du code, comme partout ailleurs.
##
## ⚠️ Une classe ou une race que le dossier ne nomme pas existe toujours : elle est simplement HORS
## DU CATALOGUE de ce jeu. `get_classe(MONSTRE_5ED)` doit continuer à répondre — les fiches, les
## sauvegardes et les monstres passent par l'IDENTIFIANT, jamais par le catalogue.
static var dossier_du_jeu_classes: String = ""
static var dossier_du_jeu_races: String = ""

## ⭐⭐⭐⭐⭐ LE DOSSIER DES BACKGROUNDS, ET IL N'A PAS DE JUMEAU DANS LA CONFIGURATION DE PARTIE.
##
## ⚠️ C'est une VARIABLE (redirigeable par une suite de tests, comme les deux au-dessus) mais elle n'est PAS pilotée
## par `ConfigurationPartie` : un background n'a aucun effet sur la partie — ni sur les caractéristiques, ni sur la
## progression, ni sur les dés —, c'est de la seule donnée de création. La DÉCOUPER par jeu se fait donc par le
## DOSSIER (« Resources/Backgrounds/d20_edited » est fouillé récursivement, comme les classes) et par le champ
## `systeme` de chaque fiche, que lit `get_backgrounds_du_systeme`. Si un jour un jeu doit en proposer d'autres que
## ceux du moteur, le champ à ajouter à ConfigurationPartie est `dossier_backgrounds` — pas avant.
static var dossier_backgrounds: String = DOSSIER_BACKGROUNDS

## Les backgrounds lus au dernier chargement, indexés par identifiant (voir DOSSIER_BACKGROUNDS pour la raison pour
## laquelle il n'y a AUCUNE définition construite en code derrière).
static var _backgrounds: Dictionary = {}

## ⭐⭐⭐⭐⭐ LE DOSSIER DES SOUS-CLASSES, ET IL SUIT LA MÊME RÈGLE QUE CELUI DES BACKGROUNDS : une VARIABLE (une suite
## d'essais la redirige), aucun jumeau dans la configuration de partie, et un dossier vide ou absent qui ne signale
## rien. Voir DOSSIER_SOUS_CLASSES juste au-dessus.
static var dossier_sous_classes: String = DOSSIER_SOUS_CLASSES

## Les sous-classes lues au dernier chargement, indexées par identifiant — comme les backgrounds, et comme eux sans
## aucune définition fabriquée en code derrière.
static var _sous_classes: Dictionary = {}

## Les identifiants que le dossier RÉELLEMENT LU a définis. C'est EUX qui font le catalogue d'un jeu
## : on retient ce que le disque a donné, jamais ce qu'on a demandé — un dossier absent ne propose
## donc rien, au lieu de proposer tout.
static var _ids_du_dossier_classes: Dictionary = {}
static var _ids_du_dossier_races: Dictionary = {}


## Nomme les dossiers du jeu en cours (vide = ceux du moteur), et relit immédiatement. C'est le SEUL
## chemin : poser les variables à la main laisserait la session en cours avec le catalogue de
## l'ancien dossier.
static func definir_dossiers_du_jeu(dossier_c: String, dossier_r: String) -> void:
	dossier_du_jeu_classes = dossier_c
	dossier_du_jeu_races = dossier_r
	recharger()


## Relit les dossiers de définitions sans rien changer d'autre : à appeler après avoir écrit ou
## modifié une ressource, pour que la session en cours la voie (sinon il faut relancer le jeu).
static func recharger() -> void:
	_construire(true)


## La définition TELLE QUE LE CODE la construit, sans les ressources du disque : c'est le DÉFAUT
## qu'une ressource remplace, et c'est ce qu'un outil doit écrire pour partir de valeurs justes.
static func get_classe_du_code(id_classe: GameConstants.Classes) -> DefinitionClasse:
	_construire()
	return _classes_code.get(id_classe)


static func get_race_du_code(id_race: GameConstants.Races) -> DefinitionRace:
	_construire()
	return _races_code.get(id_race)


## Un identifiant RÉSERVÉ : il est dans l'énuméré, mais il n'a ni nom lisible ni définition — une
## place gardée pour plus tard (les identifiants s'ajoutent EN FIN d'énumération, jamais au milieu :
## les sauvegardes stockent leur index). Partout ailleurs, une classe DOIT avoir une définition.
static func classe_est_reservee(id_classe: GameConstants.Classes) -> bool:
	return _classes.get(id_classe) == null and not GameConstants.NOMS_CLASSES.has(id_classe)


static func race_est_reservee(id_race: GameConstants.Races) -> bool:
	return _races.get(id_race) == null and not GameConstants.NOMS_RACES.has(id_race)


## ⭐⭐⭐ LES DOSSIERS DE DÉFINITIONS VIENNENT DE LA CONFIGURATION, ET DE NULLE PART AILLEURS (16 déc. 2026,
## décision de l'auteur : « La config contient les dossiers de classe et race à lire. Si ces dossiers sont vides
## c'est évidemment une erreur de l'auteur, pas de repli en code : on affiche une erreur et on quitte »).
##
## ⚠️⚠️ IL Y AVAIT UN REPLI — `dossier_du_jeu_classes` vide retombait sur `DOSSIER_CLASSES` (et idem pour les
## races). C'est LUI qui faisait qu'une configuration incomplète « marchait quand même » : on ne voyait donc jamais
## qu'elle était incomplète, et une ressource qu'on croyait lue ne l'était pas. Il est parti, et c'est une ERREUR.
static func _dossier_de_la_configuration(dossier_du_jeu: String, quoi: String) -> String:
	var dossier := dossier_du_jeu.strip_edges()
	if dossier.is_empty():
		# ⚠️ ICI ON NE QUITTE PAS, ET C'EST VOULU : un dossier non déclaré veut dire qu'on lit les définitions AVANT
		# que la partie n'ait été chargée — un défaut de CODE, pas de données. Quitter au démarrage fermerait le jeu
		# sans rien expliquer. ⚠️ Et la suite ne rattrape rien : le dossier rendu est vide, donc aucun .tres n'est lu
		# et l'erreur « aucune classe » ci-dessous tombera avec le message qui dit quoi faire.
		_erreur_de_configuration(
			"aucun dossier de %s n'est déclaré : ConfigurationPartie.dossier_%s est vide."
			% [quoi, quoi]
		)
	return dossier


## ⚠️⚠️ ON LE DIT FORT, ET CE N'EST PAS ICI QU'ON QUITTE (16 déc. 2026). Le moteur SIGNALE, et c'est le JEU qui
## décide à l'ouverture — voir `GameState.appliquer_la_configuration_par_defaut`, qui quitte avec un message clair
## quand la configuration ne donne rien, comme l'auteur l'a demandé (« on affiche une erreur et on quitte c'est
## tout »).
##
## ⚠️⚠️ POURQUOI PAS D'ICI : un essai qui fabrique EXPRÈS une configuration fausse doit pouvoir le faire sans faire
## mourir le processus qui l'exécute — il perdrait son rapport, et le rouge serait muet. Ce qui est refusé, c'est le
## repli SILENCIEUX : il ferait jouer une partie avec d'autres définitions que celles qu'on croit, et c'est
## exactement la confusion que l'auteur refuse.
##
## ⭐ La dernière erreur est GARDÉE dans `erreur_de_configuration` : le jeu la lit à l'ouverture, et un essai peut
## l'éprouver (voir `verifier_la_configuration`).
static var erreur_de_configuration: String = ""

static func _erreur_de_configuration(message: String) -> void:
	erreur_de_configuration = message
	# ⚠️⚠️ UN AVERTISSEMENT ICI, PAS UNE ERREUR : un `push_error` fait ROUGIR un essai qui éprouve volontairement une
	# configuration fausse (le harnais les compte comme des échecs, et ce rouge ne dit rien d'utile). Le cri, c'est le
	# JEU qui le pousse — voir `verifier_la_configuration`, appelé à l'ouverture.
	push_warning("DÉFINITIONS DE PERSONNAGE : %s" % message)


## ⭐ CE QUE LE JEU DEMANDE À L'OUVERTURE : construire les tables, et rendre l'erreur s'il y en a une.
## ⚠️ Une chaîne VIDE veut dire « tout va bien » : c'est la seule chose que l'appelant ait besoin de savoir.
## ⚠️⚠️ C'EST ICI QUE ÇA CRIE (`push_error`) : cette porte est appelée par le JEU au démarrage, où une
## configuration muette veut dire « on ne peut pas jouer » — alors qu'un essai, lui, la provoque exprès.
static func verifier_la_configuration() -> String:
	_construire(true)
	if not erreur_de_configuration.is_empty():
		push_error("DÉFINITIONS DE PERSONNAGE : %s" % erreur_de_configuration)
	return erreur_de_configuration


## ⭐ LES IDENTIFIANTS QUI VIENNENT RÉELLEMENT D'UN FICHIER DU DOSSIER DÉCLARÉ. C'est ce qui distingue « cette
## classe est une DONNÉE » de « c'est un défaut fabriqué par le code » — `nom_de_classe` s'en sert pour signaler un
## nom qui vient encore du code (voir `_signaler_un_nom_du_code`), et un essai peut donc l'éprouver.
## ⚠️⚠️ DEUX FONCTIONS, JAMAIS UNE SEULE LISTE : un identifiant de CLASSE et un identifiant de RACE peuvent porter
## le même nombre (`Classes.CHAZ` et `Races.NUMAN` valent 16 tous les deux), et une liste mêlée répondrait oui à une
## question qu'on ne lui a pas posée.
static func les_ids_de_classes_venus_du_dossier() -> Array:
	_construire()
	return _ids_du_dossier_classes.keys()


static func les_ids_de_races_venus_du_dossier() -> Array:
	_construire()
	return _ids_du_dossier_races.keys()


## Remplace ce que le code a construit par ce qu'on trouve sur le disque : le dossier que la PARTIE a déclaré, et
## lui seul (voir `_dossier_de_la_configuration`).
static func _charger_les_ressources() -> void:
	_ids_du_dossier_classes.clear()
	_ids_du_dossier_races.clear()

	var dossier_c := _dossier_de_la_configuration(dossier_du_jeu_classes, "classes")
	var classes := charger_classes_du_dossier(dossier_c) if not dossier_c.is_empty() else {}
	if classes.is_empty():
		# ⚠️⚠️ UN DOSSIER QUI NE CONTIENT RIEN EST UNE ERREUR D'AUTEUR (ses mots : « pas de repli en code »). Un
		# dossier NON déclaré, lui, signale seulement : il n'a rien à vider, c'est qu'on a lu les définitions trop
		# tôt — et dans les deux cas, AUCUNE définition de secours n'est fabriquée.
		_erreur_de_configuration(
			"aucune classe dans « %s »" % (dossier_c if not dossier_c.is_empty() else "(dossier non déclaré)")
			+ " : la partie doit déclarer un dossier de classes qui en contient"
			+ " (voir ConfigurationPartie.dossier_classes)."
		)
	for id_classe in classes:
		# ⚠️ On garde une COPIE : les dérogations écrivent dans la
		# définition, et Godot rend le MÊME objet depuis son cache à chaque rechargement — une
		# valeur posée puis retirée resterait collée au fichier. La copie laisse le .tres intact
		# et remet les compteurs à zéro à chaque reconstruction.
		_classes[id_classe] = (classes[id_classe] as DefinitionClasse).duplicate(true)
		_ids_du_dossier_classes[id_classe] = true

	var dossier_r := _dossier_de_la_configuration(dossier_du_jeu_races, "races")
	var races := charger_races_du_dossier(dossier_r) if not dossier_r.is_empty() else {}
	if races.is_empty():
		_erreur_de_configuration(
			"aucune race dans « %s »" % (dossier_r if not dossier_r.is_empty() else "(dossier non déclaré)")
			+ " : la partie doit déclarer un dossier de races qui en contient"
			+ " (voir ConfigurationPartie.dossier_races)."
		)
	for id_race in races:
		_races[id_race] = (races[id_race] as DefinitionRace).duplicate(true)
		_ids_du_dossier_races[id_race] = true

	# ⭐⭐⭐⭐⭐ LES BACKGROUNDS, ET EUX SEULS PEUVENT NE PAS ÊTRE LÀ. Il n'y a ici NI erreur de configuration NI
	# repli : un dossier vide, un dossier absent, ou aucun dossier déclaré donnent tous le même résultat — une
	# partie sans backgrounds, c'est-à-dire exactement ce que faisaient le d100 et le d20 avant ce chantier. C'est
	# la seule famille du catalogue dans ce cas, et c'est voulu (voir le bandeau de DOSSIER_BACKGROUNDS).
	#
	# ⚠️ On les COPIE comme les classes et les races, pour la même raison qu'elles : Godot rend le MÊME objet depuis
	# son cache de ressources à chaque rechargement, et un écran qui écrirait dans une définition la collerait au
	# .tres pour toute la session.
	var dossier_b := dossier_backgrounds
	var backgrounds := charger_backgrounds_du_dossier(dossier_b) if not dossier_b.is_empty() else {}
	for id_background in backgrounds:
		_backgrounds[id_background] = (backgrounds[id_background] as DefinitionBackground).duplicate(true)

	# ⭐⭐⭐⭐⭐ ET LES SOUS-CLASSES, AVEC LA MÊME TOLÉRANCE : un dossier vide, un dossier absent ou aucun dossier
	# déclaré donnent tous une partie sans sous-classes — ce qu'étaient le d100 et le d20 avant ce chantier.
	#
	# ⚠️ ELLES SE COPIENT AUSSI (comme les classes, les races et les backgrounds) : Godot rend le MÊME objet depuis son
	# cache de ressources à chaque rechargement, et une dérogation écrite dans une définition se collerait au .tres
	# pour toute la session.
	var dossier_s := dossier_sous_classes
	var sous_classes := charger_sous_classes_du_dossier(dossier_s) if not dossier_s.is_empty() else {}
	for id_sous_classe in sous_classes:
		_sous_classes[id_sous_classe] = (
			sous_classes[id_sous_classe] as DefinitionSousClasse
		).duplicate(true)

	# ⚠️ RIEN n'est appliqué par-dessus ce que le fichier déclare : il n'y a plus de style de magie
	# ni de restriction de race à imposer (voir le bandeau du haut du fichier). Ne restent que les
	# dérogations de système, qui sont une donnée du moteur et non du style de jeu.
	_reappliquer_les_derogations()


## ⚠️ Une définition venue du DISQUE est construite à la main : elle ne connaît ni les dérogations
## de système (SYSTEMES_PAR_CLASSE / SYSTEMES_PAR_RACE) ni un retrait décidé par le moteur — la
## fabrique du code, qui les applique, a été court-circuitée par le fichier. On les réapplique donc
## APRÈS le chargement : sans quoi déclarer « cette race se joue en d100 » cesserait d'avoir le
## moindre effet dès qu'un .tres existe pour elle.
static func _reappliquer_les_derogations() -> void:
	for id_classe in _classes:
		var def_classe: DefinitionClasse = _classes[id_classe]
		if def_classe == null:
			continue
		def_classe.systeme = (
			SYSTEMES_PAR_CLASSE.get(id_classe, def_classe.systeme) as GameConstants.SystemeRegles
		)
		def_classe.disponible = def_classe.disponible and not CLASSES_INDISPONIBLES.has(id_classe)
	for id_race in _races:
		var def_race: DefinitionRace = _races[id_race]
		if def_race == null:
			continue
		def_race.systeme = (
			SYSTEMES_PAR_RACE.get(id_race, def_race.systeme) as GameConstants.SystemeRegles
		)
		def_race.disponible = def_race.disponible and not RACES_INDISPONIBLES.has(id_race)


## Les définitions de classes d'un dossier, RÉCURSIVEMENT (l'auteur range par système : d100_ps4,
## d20_custom), indexées par identifiant. Un fichier qui n'est pas une DefinitionClasse, ou dont
## l'identifiant ne tient pas dans l'énuméré, est SIGNALÉ et ignoré — jamais en silence.
static func charger_classes_du_dossier(dossier: String) -> Dictionary:
	var trouvees := {}
	var chemins := {}
	for chemin in GameConstants.fichiers_de(dossier):
		var charge := load(chemin)
		if not (charge is DefinitionClasse):
			push_warning("%s n'est pas une définition de classe : ignoré" % chemin)
			continue
		var def_classe: DefinitionClasse = charge
		if not GameConstants.Classes.values().has(int(def_classe.id)):
			push_warning(
				"%s : identifiant %d absent de GameConstants.Classes : ignoré"
				% [chemin, int(def_classe.id)]
			)
			continue
		if trouvees.has(def_classe.id):
			push_warning(
				"Deux ressources pour la classe %s : %s remplace %s"
				% [nom_de_classe(def_classe.id), chemin, chemins[def_classe.id]]
			)
		trouvees[def_classe.id] = def_classe
		chemins[def_classe.id] = chemin
	return trouvees


static func charger_races_du_dossier(dossier: String) -> Dictionary:
	var trouvees := {}
	var chemins := {}
	for chemin in GameConstants.fichiers_de(dossier):
		var charge := load(chemin)
		if not (charge is DefinitionRace):
			push_warning("%s n'est pas une définition de race : ignoré" % chemin)
			continue
		var def_race: DefinitionRace = charge
		if not GameConstants.Races.values().has(int(def_race.id)):
			push_warning(
				"%s : identifiant %d absent de GameConstants.Races : ignoré"
				% [chemin, int(def_race.id)]
			)
			continue
		if trouvees.has(def_race.id):
			push_warning(
				"Deux ressources pour la race %s : %s remplace %s"
				% [nom_de_race(def_race.id), chemin, chemins[def_race.id]]
			)
		trouvees[def_race.id] = def_race
		chemins[def_race.id] = chemin
	return trouvees


## Les BACKGROUNDS d'un dossier, RÉCURSIVEMENT comme les classes et les races (l'auteur range par système), indexés
## par leur identifiant.
##
## ⚠️⚠️ ELLE EST LA SEULE DES TROIS À POUVOIR NE RIEN TROUVER SANS QUE CE SOIT UN DÉFAUT : un dossier vide rend un
## dictionnaire vide, et l'appelant n'a rien à signaler (voir le bandeau de DOSSIER_BACKGROUNDS). Ce qui EST
## signalé, en revanche, ce sont les vrais défauts d'écriture — un fichier qui n'est pas une DefinitionBackground,
## ou une fiche sans identifiant : dans les deux cas il est ignoré, jamais en silence.
static func charger_backgrounds_du_dossier(dossier: String) -> Dictionary:
	var trouves := {}
	var chemins := {}
	for chemin in GameConstants.fichiers_de(dossier):
		var charge := load(chemin)
		if not (charge is DefinitionBackground):
			push_warning("%s n'est pas une définition de background : ignoré" % chemin)
			continue
		var def_background: DefinitionBackground = charge
		# ⚠️ L'identifiant est la CLÉ du catalogue : une fiche sans identifiant serait introuvable par une fiche de
		# personnage. On l'écarte en le disant, plutôt que d'indexer une chaîne vide (qui écraserait la suivante).
		if def_background.id.strip_edges().is_empty():
			push_warning("%s : background sans identifiant : ignoré" % chemin)
			continue
		if trouves.has(def_background.id):
			push_warning(
				"Deux ressources pour le background %s : %s remplace %s"
				% [def_background.id, chemin, chemins[def_background.id]]
			)
		trouves[def_background.id] = def_background
		chemins[def_background.id] = chemin
	return trouves


## Les SOUS-CLASSES d'un dossier, RÉCURSIVEMENT comme tout le catalogue, indexées par leur identifiant.
##
## ⚠️ ELLE PEUT NE RIEN TROUVER SANS QUE CE SOIT UN DÉFAUT (voir DOSSIER_SOUS_CLASSES) : un dossier vide rend un
## dictionnaire vide, et l'appelant n'a rien à signaler. Ce qui EST signalé, en revanche, ce sont les vrais défauts
## d'écriture — un fichier qui n'est pas une DefinitionSousClasse, ou une fiche sans identifiant.
static func charger_sous_classes_du_dossier(dossier: String) -> Dictionary:
	var trouvees := {}
	var chemins := {}
	for chemin in GameConstants.fichiers_de(dossier):
		var charge := load(chemin)
		if not (charge is DefinitionSousClasse):
			push_warning("%s n'est pas une définition de sous-classe : ignoré" % chemin)
			continue
		var def_sous_classe: DefinitionSousClasse = charge
		if def_sous_classe.id.strip_edges().is_empty():
			push_warning("%s : sous-classe sans identifiant : ignorée" % chemin)
			continue
		if trouvees.has(def_sous_classe.id):
			push_warning(
				"Deux ressources pour la sous-classe %s : %s remplace %s"
				% [def_sous_classe.id, chemin, chemins[def_sous_classe.id]]
			)
		trouvees[def_sous_classe.id] = def_sous_classe
		chemins[def_sous_classe.id] = chemin
	return trouvees


static func _fabriquer_classe(id_classe: GameConstants.Classes) -> DefinitionClasse:
	var archetype: int = ARCHETYPE_PAR_CLASSE.get(id_classe, Archetype.NEUTRE)
	var table: Dictionary = _tables_archetypes.get(archetype, _table_vide())

	var def_classe := DefinitionClasse.new()
	def_classe.id = id_classe
	# ⚠️⚠️ LES TABLES EN DUR NE SERVENT PLUS QU'ICI, ET NULLE PART AILLEURS (16 déc. 2026, décision de l'auteur :
	# « ça doit DEGAGER ! On utilise une ressource et point »). Cette fonction fabrique le DÉFAUT d'une classe qui
	# n'a PAS de ressource ; les ÉCRANS, eux, lisent la définition par `nom_de_classe` / `abrege_de_classe` (plus
	# haut), donc ils ne peuvent plus raconter autre chose que la donnée.
	# ⭐⭐⭐ ET CE DÉFAUT EST LE REPLI NORMAL, pas un reste à supprimer (deuxième décision de l'auteur, même jour) :
	# « les classes de monstre … devraient avoir un repli car n'existent pas en ressource pour le moment dans aucun
	# système ». Le bestiaire a besoin de leur nom et de leur édition alors qu'aucun dossier ne les fournit : c'est
	# bien ici que ça se passe, et ça ne se signale pas. Les tables restent donc tant que ces classes n'existent
	# qu'ici — et si l'auteur décide un jour d'écrire leurs .tres, Outils/classes_vers_tres.gd les écrit (il ne
	# remplace jamais un fichier existant).
	def_classe.nom = str(GameConstants.NOMS_CLASSES.get(id_classe, ""))
	def_classe.abrege = str(GameConstants.ABREGES_CLASSES.get(id_classe, ""))
	def_classe.de_vie = str(table.get("de_vie", "1d8"))
	def_classe.attaque = _copier_ints(table.get("attaque", []))
	def_classe.attaques = _copier_ints(
		ATTAQUES_PAR_CLASSE.get(id_classe, ATTAQUES_PAR_ARCHETYPE.get(archetype, [1]))
	)
	# ⚠️ `assign()` ICI AUSSI : `_copier_sauvegardes` rend une `Dictionary` NUE, et le champ est typé depuis le
	# 25 déc. 2026 (`Dictionary[String, Variant]` : des clés de sauvegarde, des valeurs libres — une table par niveau ou
	# une formule). Une assignation directe n'écrirait RIEN, en silence.
	def_classe.sauvegardes.assign(_copier_sauvegardes(table.get("sauvegardes", {})))
	def_classe.mana = _copier_ints(table.get("mana", []))
	def_classe.sp = _copier_ints(table.get("sp", []))
	def_classe.emplacements = _copier_emplacements(table.get("emplacements", []))
	def_classe.style_magie = table.get("style_magie", GameConstants.StyleMagie.MANA)
	def_classe.memorisation_requise = bool(table.get("memorisation", false))
	def_classe.pv_bonus_constitution = bool(table.get("pv_bonus_constitution", false))
	# ⚠️⚠️ `assign()` ET NON `=`, PARCE QUE LES CHAMPS DE LA FICHE SONT TYPÉS DEPUIS LE 25 déc. 2026 : un dictionnaire
	# TYPÉ refuse qu'on lui assigne une `Dictionary` venue d'une VARIABLE (« Invalid assignment of property … with value of
	# type 'Dictionary' ») — et les tables du code sont justement des `Dictionary` nues. `assign()` CONVERTIT chaque
	# entrée : un entier rangé dans un champ de flottants devient un flottant, et une valeur vraiment incompatible
	# s'annonce dans le journal au lieu de se ranger en silence. ⭐ Un littéral écrit sur place (`= { "force": 2 }`), lui,
	# se convertit tout seul : seuls les passages par une variable demandent `assign()`.
	def_classe.exigences.assign(EXIGENCES_PAR_CLASSE.get(id_classe, {}).duplicate())
	# Ce que la classe et son archétype apportent comme compétences.
	def_classe.competences.assign(_fusionner_competences(
		COMPETENCES_PAR_ARCHETYPE.get(archetype, {}),
		COMPETENCES_PAR_CLASSE.get(id_classe, {})
	))
	# ⭐ La LISTE des compétences de la classe et la façon dont elle les transmet : des POINTS à
	# chaque niveau (3e) ou un nombre de compétences à CHOISIR (4e et 5e). C'est une retouche par
	# classe ou, à défaut, ce que dit son archétype — et une liste vide est un état normal.
	var transmission: Dictionary = COMPETENCES_DE_CLASSE_PAR_CLASSE.get(
		id_classe, COMPETENCES_DE_CLASSE_PAR_ARCHETYPE.get(archetype, {})
	)
	def_classe.competences_de_classe = _copier_strings(transmission.get("liste", []))
	def_classe.points_competences_par_niveau = int(transmission.get("points", 0))
	def_classe.competences_maitrisables = int(transmission.get("maitrisables", 0))
	# ⭐ Les deux traits fins (voir TRAITS_COMPETENCES_PAR_CLASSE), RECOPIÉS : la constante ne doit
	# jamais pouvoir être modifiée par la fiche qui la lit.
	var traits: Dictionary = TRAITS_COMPETENCES_PAR_CLASSE.get(id_classe, {})
	def_classe.demi_maitrise = bool(traits.get("demi_maitrise", false))
	def_classe.expertises.assign((traits.get("expertises", {}) as Dictionary).duplicate())
	# Le système avec lequel elle se joue : celui du jeu, sauf dérogation déclarée plus haut.
	var systeme: GameConstants.SystemeRegles = SYSTEMES_PAR_CLASSE.get(
		id_classe, GameState.systeme_de_regles
	)
	def_classe.systeme = systeme
	# ⭐ L'ÉDITION du d20 : celle déclarée pour cette classe, sinon la 5e (le défaut). Elle décide
	# de ce que le NIVEAU ajoute aux nombres — voir FicheEntite.get_terme_edition.
	var edition: GameConstants.EditionD20 = EDITION_PAR_CLASSE.get(
		id_classe, GameConstants.EditionD20.EDITION_5
	)
	def_classe.edition = edition
	# ⭐⭐⭐⭐⭐ LE TERME D'ATTAQUE DU DÉFAUT D'UNE CLASSE DU d20 (5 janv. 2027 — RÉPARATION D'UNE RÉGRESSION
	# MESURÉE). Le terme d'attaque est une DONNÉE (`DefinitionClasse.terme_attaque`), et les classes qui ont un
	# .tres l'écrivent. Une classe SANS ressource — celles du bestiaire, voir plus haut : « les classes de
	# monstre … devraient avoir un repli » — n'en aurait donc aucun, et PERDRAIT la maîtrise que le terme
	# d'ÉDITION lui donnait avant : mesuré, les 9 fiches de `Resources/Monsters/d20_wizardry/` qui portent la
	# classe Ninja (absente du dossier du jeu, donc lue ici) passaient de 4 à 0 à l'attaque.
	# ⚠️ RIEN POUR LE d100 NI LE SRPG : le terme ne s'applique JAMAIS hors du d20 (voir FicheEntite.get_stat_totale,
	# qui ne le lit que là) — le poser n'aurait aucun effet et mentirait sur ce que la classe vaut. Les monstres du
	# classeur (MINION, BOSS, …) sont déclarés d100 : leur terme reste vide, comme avant.
	if systeme == GameConstants.SystemeRegles.D20:
		def_classe.terme_attaque = GameConstants.DD_BONUS_DE_MAITRISE
	def_classe.disponible = not CLASSES_INDISPONIBLES.has(id_classe)
	# NOTE : la croissance du d100 et sa courbe d'XP sont posées à la FIN de cette fonction,
	# après les tables du d20 — sinon _progression_xp() écraserait la courbe.
	def_classe.capacites = {}
	def_classe.xp_par_niveau = _progression_xp()
	def_classe.cout_entrainement = _progression_entrainement()

	# ⭐ La magie d'une classe vient d'ici (la table de son archétype) ou, bien plus souvent, du
	# .tres qui remplace cette définition : c'est la CLASSE qui porte son style, sa mémorisation et
	# ses réserves, et plus personne ne les réécrit après coup.
	# Une classe qui ne lance pas de sorts n'annonce pas de magie du tout
	if def_classe.mana.is_empty() and not def_classe.a_des_emplacements():
		def_classe.memorisation_requise = false

	# Et pour finir, ce qui est PROPRE au d100 : les POURCENTAGES de croissance, les dés de
	# réserves du classeur (qui remplacent ceux du code), SA courbe d'XP et son profil de départ.
	# À poser APRÈS les tables du d20, sinon _progression_xp() écrase la courbe (elle ne fait que
	# dix niveaux, le d100 en a cent).
	if systeme == GameConstants.SystemeRegles.D100:
		var feuille: Dictionary = CROISSANCE_D100_PAR_CLASSE.get(id_classe, {})
		def_classe.croissance = _fabriquer_croissance(id_classe)

		# LES RÉSERVES DU CLASSEUR. Ses colonnes « HP dice »/« HP bonus » et « TP dice »/« TP
		# bonus » deviennent un dé complet (« 1d8+2 »), et c'est LA source des PV et du TP : le
		# bonus de Constitution part avec, parce que le « +2 » de la feuille EST déjà l'effet de
		# la Constitution (l'ajouter en plus la compterait deux fois). Aucune table de mana non
		# plus : elle prendrait le pas sur ce dé (get_gain_mp lit la table d'abord), alors que la
		# progression du d100 est justement ce dé.
		def_classe.de_vie = str(feuille.get("de_vie", def_classe.de_vie))
		def_classe.de_mp = str(feuille.get("de_mp", ""))
		def_classe.pv_bonus_constitution = false
		def_classe.mana = [] as Array[int]

		# ⚠️ UNE CLASSE DU d100 N'A PAS DE TABLE D'ATTAQUE. Son Att se DÉDUIT de la Force et de
		# l'équipement (Att = Force + objets, la feuille ne connaît rien d'autre) : la table du code,
		# elle, fait écrire un « +1 » dans FicheEntite.bonus_attaque à la CRÉATION (voir
		# appliquer_definition_classe), que le moteur AJOUTE ensuite à l'attaque calculée. C'est un
		# doublon du même genre que la canne de Rune comptée deux fois — Chaz avait Att 20 au lieu de
		# 19 (9 de Force + 5 par couteau), et Gryz comme Wren un point de trop.
		def_classe.attaque = [] as Array[int]

		# SA COURBE D'XP, sans table : l'échelle est celle du héros (« XP scale » de sa ligne),
		# les deux coefficients sont ceux de la feuille (« Coef A » / « Coef B »). Une échelle à
		# 0 veut dire « pas de courbe du tout » — c'est le cas des cinq archétypes de monstres.
		def_classe.xp_par_niveau = [] as Array[int]
		def_classe.xp_courbe_d2 = int(feuille.get("echelle_xp", 0))
		def_classe.xp_courbe_d3 = float(feuille.get("coef_a", 0.0))
		def_classe.xp_courbe_d4 = float(feuille.get("coef_b", 0.0))

		var profil: Dictionary = MODIFICATEURS_D100_PAR_CLASSE.get(id_classe, {})
		def_classe.modificateurs_stats.assign(profil.duplicate())
		var depart: Dictionary = DEPART_D100_PAR_CLASSE.get(id_classe, {})
		def_classe.pv_depart = int(depart.get("pv", 0))
		def_classe.tp_depart = int(depart.get("tp", 0))

		# LES POUVOIRS de la feuille : « PowerLearn » et « DailyLearn » réunis en un seul
		# { niveau: [identifiants] }, plus les deux colonnes qui font vivre les usages journaliers —
		# le compte de naissance du pouvoir-signature, et le pourcentage de croissance par niveau.
		var pouvoirs: Dictionary = POUVOIRS_D100_PAR_CLASSE.get(id_classe, {})
		var usages: Dictionary = USAGES_DEPART_D100_PAR_CLASSE.get(id_classe, {})
		var parts: Dictionary = pouvoirs.get("part", {})
		# ⚠️ `assign()` ICI AUSSI : `_fabriquer_capacites_d100` rend une `Dictionary` NUE, et le champ est typé depuis le
		# 25 déc. 2026 (des niveaux entiers → des tableaux d'identifiants). Une assignation directe n'écrirait RIEN.
		def_classe.capacites.assign(_fabriquer_capacites_d100(id_classe))
		def_classe.usages_depart.assign(usages.duplicate())
		def_classe.croissance_usages.assign(parts.duplicate())

	return def_classe


static func _fabriquer_race(id_race: GameConstants.Races) -> DefinitionRace:
	var details: Dictionary = DETAILS_RACES.get(id_race, {})

	var def_race := DefinitionRace.new()
	def_race.id = id_race
	# ⚠️ Même règle que pour les classes (voir _fabriquer_classe) : la table en dur ne sert qu'à ce défaut-ci, les
	# écrans lisent la définition par `nom_de_race`.
	def_race.nom = str(GameConstants.NOMS_RACES.get(id_race, ""))
	def_race.modificateurs.assign(details.get("modificateurs", {}).duplicate())
	def_race.competences.assign(details.get("competences", {}).duplicate())
	# Le système avec lequel cette race se joue : celui du jeu, sauf dérogation déclarée plus haut.
	var systeme: GameConstants.SystemeRegles = SYSTEMES_PAR_RACE.get(
		id_race, GameState.systeme_de_regles
	)
	def_race.systeme = systeme
	def_race.disponible = not RACES_INDISPONIBLES.has(id_race)

	# ⭐ AUCUNE restriction n'est posée ici : ni plafond de niveau, ni liste de classes fermée. Une
	# race du code n'a donc que ses modificateurs et ses compétences, et c'est tout — c'est ce que
	# veut dire « chaque race est libre de faire comme elle l'entend ». Ce sont les fichiers de
	# Resources/Races qui décident du reste (`niveau_max`, `classes_autorisees`), et eux seuls.
	return def_race


## ==============================================================================
## LES TABLES D'ARCHÉTYPES DU CODE
## ==============================================================================
## ⚠️ UNE SEULE FAMILLE, puisqu'il n'y a plus de kits : ces tables donnent à une classe du CODE sa
## progression (dé de vie, attaque, sauvegardes) et sa forme de magie, par ARCHÉTYPE. Les variantes
## « Wizardry » et « mixte » — qui portaient les emplacements de sorts, la mémorisation et les
## sauvegardes propres à ces styles — sont retirées avec les kits.
##
## ⚠️ Elle est VIDE aujourd'hui, et le rester est un état normal : les classes du jeu sont écrites
## dans Resources/Classes, où elles portent ELLES-MÊMES leurs nombres et leur magie. Activer ce
## bloc est le geste d'un jeu qui n'écrit pas de .tres du tout.
static func _construire_les_tables() -> Dictionary:
	return _table_vide()
	#return {
		#Archetype.NEUTRE: _table_vide(),
		#Archetype.MARTIAL: {
			#"de_vie": "1d10",
			#"attaque": _suite(1, 1),
			#"sauvegardes": { "sp": _suite(2, 1), "reflexe": _paliers(0, 2), "volonte": _paliers(0, 3) },
			#"mana": [], "emplacements": [], "sp": _suite(4, 2),
			#"style_magie": GameConstants.StyleMagie.MANA,
			#"memorisation": false, "pv_bonus_constitution": true
		#},
		#Archetype.EXPERT: {
			#"de_vie": "1d6",
			#"attaque": _paliers(0, 2),
			#"sauvegardes": { "vigueur": _paliers(0, 2), "reflexe": _suite(2, 1), "volonte": _paliers(1, 3) },
			#"mana": [], "emplacements": [], "sp": _suite(5, 2),
			#"style_magie": GameConstants.StyleMagie.MANA,
			#"memorisation": false, "pv_bonus_constitution": true
		#},
		#Archetype.ARCANE: {
			#"de_vie": "1d6",
			#"attaque": _paliers(0, 3),
			#"sauvegardes": { "vigueur": _paliers(0, 3), "reflexe": _paliers(0, 2), "volonte": _suite(2, 1) },
			#"mana": _suite(6, 6), "emplacements": [], "sp": [],
			#"style_magie": GameConstants.StyleMagie.MANA,
			#"memorisation": false, "pv_bonus_constitution": true
		#},
		#Archetype.DIVIN: {
			#"de_vie": "1d8",
			#"attaque": _paliers(0, 2),
			#"sauvegardes": { "sp": _suite(2, 1), "reflexe": _paliers(0, 3), "volonte": _suite(1, 1) },
			#"mana": _suite(5, 5), "emplacements": [], "sp": [],
			#"style_magie": GameConstants.StyleMagie.MANA,
			#"memorisation": false, "pv_bonus_constitution": true
		#},
		#Archetype.HYBRIDE: {
			#"de_vie": "1d8",
			#"attaque": _paliers(0, 2),
			#"sauvegardes": { "sp": _suite(1, 1), "reflexe": _paliers(0, 2), "volonte": _paliers(1, 3) },
			#"mana": _suite(3, 4), "emplacements": [], "sp": _suite(3, 2),
			#"style_magie": GameConstants.StyleMagie.MANA,
			#"memorisation": false, "pv_bonus_constitution": true
		#},
		#Archetype.MONSTRE: {
			#"de_vie": "1d8",
			#"attaque": [], "sauvegardes": {}, "mana": [], "emplacements": [], "sp": [],
			#"style_magie": GameConstants.StyleMagie.MANA,
			#"memorisation": false, "pv_bonus_constitution": false
		#}
	#}


## ⚠️ RETIRÉ AVEC LES KITS : `_tables_wizardry()` et `_tables_mixtes()`. La première portait la
## famille « emplacements de sorts + mémorisation » (dé de vie 1d4 pour l'arcane, sauvegardes
## propres, modificateur de Constitution qui ne donne pas de PV), la seconde mélangeait les deux
## familles dans une même partie. Ce sont désormais les classes de Resources/Classes qui portent ces
## nombres — le mage de l'auteur a ses emplacements, le clerc a les siens — et plus rien ne les
## contredit.


## ⚠️ `_tables_mixtes()` vivait ici : elle partait de la famille commune et mettait le mage (et
## l'évêque) aux emplacements de sorts préparés pendant que le clerc dépensait son mana. C'était la
## démonstration que deux façons de lancer cohabitent dans la même partie — les classes le disent
## maintenant elles-mêmes, chacune dans son fichier.
static func _table_vide() -> Dictionary:
	return {
		"de_vie": "1d8", "attaque": [], "sauvegardes": {},
		"mana": [], "emplacements": [], "sp": [],
		"style_magie": GameConstants.StyleMagie.MANA,
		"memorisation": false, "pv_bonus_constitution": false
	}


# ==============================================================================
# PETITS GÉNÉRATEURS DE TABLES (pour écrire les progressions sans les taper à la main)
# ==============================================================================

## Suite arithmétique : _suite(2, 1) = [2, 3, 4, ...]
static func _suite(depart: int, pas: int) -> Array[int]:
	var table: Array[int] = []
	var valeur := depart
	for i in range(DefinitionClasse.NIVEAUX_MAX):
		table.append(valeur)
		valeur += pas
	return table


## Palier : la valeur augmente de 1 tous les « tous_les » niveaux : _paliers(0, 3) = [0, 0, 0, 1, ...]
static func _paliers(depart: int, tous_les: int) -> Array[int]:
	var table: Array[int] = []
	var pas := maxi(1, tous_les)
	for i in range(DefinitionClasse.NIVEAUX_MAX):
		table.append(depart + int(floor(float(i) / pas)))
	return table


## Emplacements de sorts : une ligne courte par niveau de personnage ([1] = un sort de
## niveau 1, [3, 2] = trois sorts de niveau 1 et deux de niveau 2), complétée à 9 niveaux.
static func _emplacements(lignes: Array) -> Array:
	var table: Array = []
	for ligne in lignes:
		table.append(_ligne_sorts(ligne))
	return table


static func _ligne_sorts(valeurs: Array) -> Array[int]:
	var ligne: Array[int] = []
	for i in range(DefinitionClasse.NIVEAUX_SORTS):
		ligne.append(int(valeurs[i]) if i < valeurs.size() else 0)
	return ligne


## XP totale nécessaire pour atteindre chaque niveau (index 0 = niveau 1 = 0)
static func _progression_xp() -> Array[int]:
	return [0, 100, 300, 600, 1000, 1600, 2400, 3500, 5000, 7000]


## Or demandé pour ATTEINDRE chaque niveau (index 0 = niveau 1 = 0, donc index 1 =
## le prix du niveau 2)
static func _progression_entrainement() -> Array[int]:
	return [0, 50, 150, 400, 800, 1500, 3000, 6000, 12000, 20000]


# ==============================================================================
# COPIES (les tables du code ne doivent jamais être modifiées par une fiche)
# ==============================================================================

static func _copier_ints(source: Array) -> Array[int]:
	var resultat: Array[int] = []
	for valeur in source:
		resultat.append(int(valeur))
	return resultat


## Une liste d'identifiants (les compétences d'une classe) : copiée pour que la fiche ne puisse
## jamais écrire dans la table du code.
static func _copier_strings(source: Array) -> Array[String]:
	var resultat: Array[String] = []
	for valeur in source:
		resultat.append(str(valeur))
	return resultat


## Fusionne deux tables de bonus de compétence : elles S'ADDITIONNENT (l'archétype donne la
## base de la classe, COMPETENCES_PAR_CLASSE la retouche).
static func _fusionner_competences(base: Dictionary, retouche: Dictionary) -> Dictionary:
	var resultat: Dictionary = {}
	for nom_competence in base:
		resultat[nom_competence] = int(base[nom_competence])
	for nom_competence in retouche:
		resultat[nom_competence] = int(resultat.get(nom_competence, 0)) + int(retouche[nom_competence])
	return resultat


static func _copier_sauvegardes(source: Dictionary) -> Dictionary:
	var resultat := {}
	for cle in source:
		resultat[cle] = _copier_ints(source[cle])
	return resultat


static func _copier_emplacements(source: Array) -> Array:
	var resultat: Array = []
	for ligne in source:
		resultat.append(_copier_ints(ligne))
	return resultat
