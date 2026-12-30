class_name DefinitionsPersonnage

## Les définitions du moteur : les classes et les races, lues dans les dossiers nommés par la configuration.
##
## La CLASSE décide de ce qu'elle fait — sa magie (mana ou emplacements de sorts), sa mémorisation, ses
## progressions, son plafond de niveau, ses prérequis — et une race n'a que ce que SON fichier déclare. Les
## ressources de Resources/Classes et Resources/Races sont la SEULE source : il n'y a aucun repli fabriqué par
## le code. Un dossier vide ou absent est une erreur de configuration, signalée ; une classe ou une race sans
## ressource dans les dossiers lus n'a aucune définition.
##
## Il n'y a donc aucun réglage global de style : un jeu à emplacements et un jeu à mana cohabitent dans le même
## dossier, et c'est la classe choisie qui décide.
##
## La seule règle qui reste à la PARTIE est la montée de niveau : ConfigurationPartie.mode_montee (voir
## GameConstants.ModeMontee, lu par `get_mode_montee`).


## La définition EFFECTIVE (celle que le jeu utilise) et sa version « code seul » n'existe plus :
## les ressources des dossiers de la configuration sont la SEULE source des classes et des races.
## Un identifiant absent du dossier n'a donc aucune définition — jamais un repli fabriqué par le code.
static var _classes: Dictionary = {}
static var _races: Dictionary = {}
static var _construit: bool = false


## Le système de règles du jeu n'est ni une affaire de classe ni un réglage de style : le d20 et le d100 ne se
## mélangent pas dans une partie (GameConstants.SYSTEME_DE_REGLES). Chaque classe et chaque race porte son
## système dans SA ressource (`DefinitionClasse.systeme`, `DefinitionRace.systeme`), et c'est le jeu qui décide
## lequel il charge — voir ReglesCombat.pour_systeme().

## Les dérogations : les classes et les races qui NE se jouent PAS avec le système écrit dans leur ressource.
## Ce sont des `static var` et non des `const` pour qu'un test puisse en poser une. FORME DES DEUX TABLES :
## `{ <identifiant>: GameConstants.SystemeRegles }`, clé = `GameConstants.Classes.*` pour
## `SYSTEMES_PAR_CLASSE` ou `GameConstants.Races.*` pour `SYSTEMES_PAR_RACE` (une entrée absente garde le
## système de la ressource), valeur = `GameConstants.SystemeRegles.D20`, `.D100` ou `.SRPG`.
static var SYSTEMES_PAR_CLASSE: Dictionary = {}
static var SYSTEMES_PAR_RACE: Dictionary = {}


## Les classes et les races retirées du jeu : `{ <identifiant>: true }`, clé = `GameConstants.Classes.*` ou
## `GameConstants.Races.*`, valeur toujours `true`. Une entrée ABSENTE veut dire « disponible » : on n'écrit
## que les retraits, et c'est ainsi qu'on débranche une classe sans toucher à l'énuméré (les sauvegardes
## stockent l'INDEX des énumérés : on ne retire JAMAIS une entrée). Voir DefinitionClasse.disponible.
static var CLASSES_INDISPONIBLES: Dictionary = {
	## Les trois classes de monstres du d20 ne se CHOISISSENT pas : elles existent pour que les créatures du
	## bestiaire portent leur édition et suivent sa progression. Un monstre garde son identifiant de classe
	## (c'est lui qui décide de ses tables) et sort seulement des listes proposées au joueur.
}
static var RACES_INDISPONIBLES: Dictionary = {}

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
## Le nom vient de la ressource : lire une table du code donnerait deux vérités, et c'est celle de la donnée
## qui doit s'afficher.
##
##   • une classe DU DOSSIER a sa ressource ⇒ son nom vient d'elle, et de rien d'autre ;
##   • une classe HORS du dossier n'a pas de définition (les catalogues sont filtrés par ce dossier, voir
##     get_classes_du_systeme), et un chemin qui demande son nom reçoit l'identifiant en SIGNALANT le défaut ;
##   • une classe qui n'existe NULLE PART reste un défaut de données, et là on SIGNALE.
##
## Le code n'invente donc aucun nom : une classe sans ressource rend l'IDENTIFIANT de l'énuméré (« CHAZ ») au
## lieu d'une phrase inventée.
static func nom_de_classe(id_classe: GameConstants.Classes) -> String:
	var def_classe := get_classe(id_classe)
	# La ressource qui EXISTE décide, même quand elle ne dit rien : une ressource sans nom rend une chaîne vide,
	# jamais l'identifiant — un nom vide est un état légitime (la race « générique » du SRPG), et c'est la DONNÉE
	# qui parle. L'identifiant ne reste que pour une ressource qui N'EXISTE PAS, et là on signale.
	if def_classe != null:
		return def_classe.nom.strip_edges()
	_signaler_la_definition_absente("classe", identifiant_de_classe(id_classe), dossier_du_jeu_classes)
	return identifiant_de_classe(id_classe)


static func nom_de_race(id_race: GameConstants.Races) -> String:
	var def_race := get_race(id_race)
	# Même règle que pour les classes : la ressource qui EXISTE décide, même sans nom. L'identifiant ne reste
	# que pour une ressource ABSENTE, et là seulement on signale.
	if def_race != null:
		return def_race.nom.strip_edges()
	_signaler_la_definition_absente("race", identifiant_de_race(id_race), dossier_du_jeu_races)
	return identifiant_de_race(id_race)


## Une abréviation aussi vient de sa ressource : celle qu'elle écrit, sinon les trois premières lettres de SON
## nom. Sans définition, on rend les trois premières lettres de l'identifiant — jamais une table du code.
static func abrege_de_classe(id_classe: GameConstants.Classes) -> String:
	var def_classe := get_classe(id_classe)
	if def_classe != null and not def_classe.get_abrege().strip_edges().is_empty():
		return def_classe.get_abrege().strip_edges()
	# Une classe qui EXISTE mais ne dit pas son abréviation n'est pas un défaut de données : on prend les trois
	# premières lettres de son identifiant, et on ne signale que l'absence de ressource.
	if def_classe == null:
		_signaler_la_definition_absente("classe", identifiant_de_classe(id_classe), dossier_du_jeu_classes)
	return identifiant_de_classe(id_classe).substr(0, 3)


## L'IDENTIFIANT D'UN ÉNUMÉRÉ, tel que le code l'écrit (« CHAZ », « PARMANIAN »). Ce n'est pas un NOM : c'est le
## mot technique, celui qu'on montre quand aucune donnée ne dit mieux. Il vient de l'énuméré lui-même, donc il
## ne peut pas mentir sur sa propre donnée.
static func identifiant_de_classe(id_classe: GameConstants.Classes) -> String:
	var index: int = int(id_classe)
	var valeurs: Array = GameConstants.Classes.values()
	var place: int = valeurs.find(index)
	if place < 0:
		return Traduction.texte("DEFINITIONS_IDENTIFIANT_DE_CLASSE_TEXT") % index
	return str(GameConstants.Classes.keys()[place])


static func identifiant_de_race(id_race: GameConstants.Races) -> String:
	var index: int = int(id_race)
	var valeurs: Array = GameConstants.Races.values()
	var place: int = valeurs.find(index)
	if place < 0:
		return Traduction.texte("DEFINITIONS_IDENTIFIANT_DE_RACE_TEXT") % index
	return str(GameConstants.Races.keys()[place])


## On signale UNE FOIS PAR IDENTIFIANT, jamais à chaque image : cet appel vient d'un écran qui se redessine. Le
## message NOMME le dossier à corriger, seule chose utile à faire ensuite.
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
## Une classe (ou une race) écrite pour le d100 n'a rien à faire dans une partie en d20 : ses caractéristiques,
## ses valeurs et ses prérequis ne veulent pas dire la même chose. Ces deux fonctions sont donc le SEUL chemin à
## passer pour proposer un choix au joueur. Le paramètre a pour défaut le système de la partie.

static func get_classes_du_systeme(
	systeme: int = -1
) -> Array[DefinitionClasse]:
	if systeme < 0:
		systeme = GameState.systeme_de_regles
	var liste: Array[DefinitionClasse] = []
	for def_classe in get_toutes_classes():
		# Trois portes, et dans cet ordre : le SYSTÈME (une classe du d100 n'a rien à faire dans une partie en
		# d20), la DÉFINITION (retirée du moteur) et le DOSSIER DU JEU (un jeu qui nomme le sien ne propose que
		# ce que ce dossier contient).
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
## La lecture d'un background est la plus simple du catalogue : ni définition fabriquée en code, ni dérogation de
## système à réappliquer, ni identifiant d'énuméré à traduire — c'est ce que le dossier donne, et rien d'autre.
##
## Il n'y a pas de `_signaler_la_definition_absente` ici : un background inconnu n'est PAS un défaut de données,
## il n'ajoute simplement rien (c'est `FicheEntite.get_definition_background()` qui rend null). Un personnage
## garde donc son identifiant de background même si la fiche a été retirée du catalogue.

## Tous les backgrounds du dossier, dans l'ordre du chargement. AUCUN n'est écarté ici : ni par système, ni par le
## drapeau `proposable` — c'est `get_backgrounds_du_systeme` puis
## `CreationPersonnage.get_backgrounds_jouables` qui trient, dans cet ordre, comme pour les races.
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


## La seule porte de lecture d'un background : elle rend null sans rien dire quand l'identifiant est vide ou
## inconnu — un background n'est jamais obligatoire (voir le bandeau de DOSSIER_BACKGROUNDS).
static func get_background(id_background: String) -> DefinitionBackground:
	_construire()
	if id_background.strip_edges().is_empty():
		return null
	return _backgrounds.get(id_background.strip_edges()) as DefinitionBackground


## Le nom à montrer pour un background : celui de sa définition, sinon l'identifiant lui-même. Même contrat que
## `nom_de_classe`, à une réserve près : un identifiant inconnu n'est pas signalé, ce n'en est pas un.
static func nom_de_background(id_background: String) -> String:
	var def_background := get_background(id_background)
	if def_background != null:
		return def_background.nom.strip_edges()
	return id_background.strip_edges()


## ==============================================================================
## LES SOUS-CLASSES (voir DOSSIER_SOUS_CLASSES, à la déclaration du dossier)
## ==============================================================================
## Même lecture que les backgrounds, plus une porte qui n'existe que pour elles : `get_sous_classes_de_classe`, qui
## fait parler la DOUBLE DÉCLARATION (la classe liste, la sous-classe déclare sa classe parente) et signale l'écart.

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


## La seule porte de lecture d'une sous-classe : elle rend null sans rien dire quand l'identifiant est vide ou
## inconnu — une fiche garde son identifiant même si le catalogue a changé.
static func get_sous_classe(id_sous_classe: String) -> DefinitionSousClasse:
	_construire()
	if id_sous_classe.strip_edges().is_empty():
		return null
	return _sous_classes.get(id_sous_classe.strip_edges()) as DefinitionSousClasse


## Le nom à montrer pour une sous-classe : celui de sa définition, sinon l'identifiant lui-même, sans rien signaler
## (comme pour un background).
static func nom_de_sous_classe(id_sous_classe: String) -> String:
	var def_sous_classe := get_sous_classe(id_sous_classe)
	if def_sous_classe != null:
		return def_sous_classe.nom.strip_edges()
	return id_sous_classe.strip_edges()


## Celles qu'une classe ouvre : sa liste `DefinitionClasse.sous_classes`, résolue et jugée par la déclaration de
## chaque fiche. C'est la porte que lit le choix du joueur (FicheEntite.get_candidats_sous_classes).
##
## Deux gardes, et les deux se disent : un identifiant qui n'existe NULLE PART est un défaut de DONNÉES, signalé
## une fois (voir `_signaler_la_definition_absente`) ; une sous-classe qui déclare une AUTRE classe parente est
## ÉCARTÉE, car elle puise dans sa propre liste de sorts et ses propres capacités (voir
## `_signaler_la_sous_classe_mal_accrochee`).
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


## Le message de la double déclaration qui se contredit, dit UNE FOIS par couple (même remède que
## `_deja_signalees`) : ces portes se lisent à chaque création, chaque montée de niveau et chaque rafraîchissement
## d'écran.
##
## La règle est donnée avec le défaut : c'est la FICHE de la sous-classe qui gagne (« elle appartient à X »),
## parce que c'est elle qui porte sa liste de sorts, ses capacités et son niveau d'accès.
##
## C'est un AVERTISSEMENT, pas une erreur (à la différence d'une définition ABSENTE) : les deux fiches existent, le
## moteur sait parfaitement continuer sans celle qu'il écarte.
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


## Comment on monte de niveau — la seule règle qui appartient à la PARTIE et non à la classe. Elle vit dans la
## configuration de partie (ConfigurationPartie.mode_montee), qu'un écran peut changer en cours de route ; sans
## configuration chargée, `ConfigurationPartie.get_active()` répond à sa place (le défaut du code).
static func get_mode_montee() -> GameConstants.ModeMontee:
	return ConfigurationPartie.get_active().mode_montee


## Une race peut-elle embrasser une classe ?
##
## Aucune restriction n'est imposée de l'extérieur : seule la race ÉCRITE décide, par son champ
## `classes_autorisees` (une liste VIDE = toutes les classes). Une race sans fichier ou sans liste ouvre donc
## tout.
static func peut_embrasser(id_race: GameConstants.Races, id_classe: GameConstants.Classes) -> bool:
	var race := get_race(id_race)
	if race == null:
		return true
	return race.autorise(id_classe)


## ==============================================================================
## CONSTRUCTION
## ==============================================================================

static func _construire(forcer: bool = false) -> void:
	if not forcer and _construit:
		return

	# On repart d'une ardoise propre : l'erreur de configuration d'un chargement précédent ne doit pas survivre à
	# un rechargement réussi.
	erreur_de_configuration = ""
	_classes.clear()
	_races.clear()
	# Les BACKGROUNDS n'ont pas de version « code » : leur catalogue est ce que le disque donne, et rien d'autre.
	# Vider suffit donc à les oublier proprement ; les SOUS-CLASSES suivent la même règle.
	_backgrounds.clear()
	_sous_classes.clear()

	# AUCUN REPLI FABRIQUÉ PAR LE CODE : les dossiers nommés par la configuration sont la seule source.
	_charger_les_ressources()

	_construit = true


## ==============================================================================
## LES RESSOURCES SONT LA SEULE SOURCE
## ==============================================================================
## Une classe (ou une race) n'existe que par sa ressource, lue dans le dossier nommé par la configuration. La
## ressource REMPLACE, elle ne COMPLÈTE pas : un .tres qui ne déclare pas de croissance donne une classe SANS
## croissance. Un dossier vide, absent ou non déclaré est une ERREUR de configuration signalée — jamais un retour
## à des valeurs écrites dans le code.

const DOSSIER_CLASSES: String = "res://Resources/Classes"
const DOSSIER_RACES: String = "res://Resources/Races"

## Les BACKGROUNDS du personnage — le dossier où ils sont écrits.
##
## Un dossier absent ou vide n'est PAS une erreur, contrairement aux deux dossiers ci-dessus : une classe et une
## race sont des valeurs du MOTEUR, dont l'absence est un défaut de configuration signalé, alors qu'un background
## est un EXTRA (le d100 n'en connaît pas la notion). Un jeu qui n'en déclare aucun se joue comme avant.
const DOSSIER_BACKGROUNDS: String = "res://Resources/Backgrounds"

## Les SOUS-CLASSES du personnage — le dossier où elles sont écrites.
##
## Même règle que pour les backgrounds : une sous-classe est un EXTRA, donc un dossier vide ou absent veut dire
## « ce jeu n'en propose aucune » (le d100), jamais une erreur de configuration.
const DOSSIER_SOUS_CLASSES: String = "res://Resources/SousClasses"

## Les dossiers réellement fouillés. Ce sont des VARIABLES : un dossier de ressources peut bouger, et une suite
## de tests peut les pointer sur un dossier d'essai sans toucher à ceux du projet.
static var dossier_classes: String = DOSSIER_CLASSES
static var dossier_races: String = DOSSIER_RACES


## Le dossier du JEU EN COURS, nommé par la configuration. Un dossier nommé ne lit et n'offre QUE ses
## ressources — plusieurs jeux cohabitent alors dans les mêmes Resources sans se voir.
##
## Une classe ou une race que le dossier ne fournit pas n'a AUCUNE définition : elle est HORS DU CATALOGUE de ce
## jeu et `get_classe()` répond null. Un dossier vide ou non déclaré est une erreur de configuration signalée.
static var dossier_du_jeu_classes: String = ""
static var dossier_du_jeu_races: String = ""

## Le dossier des BACKGROUNDS : une VARIABLE (redirigeable par une suite de tests) sans jumeau dans
## `ConfigurationPartie` — un background n'a aucun effet sur la partie, c'est de la seule donnée de création. Le
## découpage par jeu se fait par le DOSSIER (« Resources/Backgrounds/d20_edited » est fouillé récursivement, comme
## les classes) et par le champ `systeme` de chaque fiche, que lit `get_backgrounds_du_systeme`.
static var dossier_backgrounds: String = DOSSIER_BACKGROUNDS

## Les backgrounds lus au dernier chargement, indexés par identifiant (aucune définition construite en code
## derrière).
static var _backgrounds: Dictionary = {}

## Le dossier des SOUS-CLASSES : même règle que celui des backgrounds (une VARIABLE redirigeable, aucun jumeau
## dans la configuration de partie, un dossier vide qui ne signale rien).
static var dossier_sous_classes: String = DOSSIER_SOUS_CLASSES

## Les sous-classes lues au dernier chargement, indexées par identifiant, sans définition fabriquée en code.
static var _sous_classes: Dictionary = {}

## Les identifiants que le dossier RÉELLEMENT LU a définis : on retient ce que le disque a donné, jamais ce
## qu'on a demandé — un dossier absent ne propose donc rien, au lieu de proposer tout.
static var _ids_du_dossier_classes: Dictionary = {}
static var _ids_du_dossier_races: Dictionary = {}


## Nomme les dossiers du jeu en cours (vide = ceux du moteur) et relit immédiatement. C'est le SEUL chemin :
## poser les variables à la main laisserait la session avec le catalogue de l'ancien dossier.
static func definir_dossiers_du_jeu(dossier_c: String, dossier_r: String) -> void:
	dossier_du_jeu_classes = dossier_c
	dossier_du_jeu_races = dossier_r
	recharger()


## Relit les dossiers de définitions sans rien changer d'autre : à appeler après avoir écrit ou
## modifié une ressource, pour que la session en cours la voie (sinon il faut relancer le jeu).
static func recharger() -> void:
	_construire(true)


## Un identifiant RÉSERVÉ : il est dans l'énuméré, mais n'a ni nom lisible ni définition — une place gardée pour
## plus tard (les identifiants s'ajoutent EN FIN d'énumération : les sauvegardes stockent leur index). Partout
## ailleurs, une classe DOIT avoir une définition.
static func classe_est_reservee(id_classe: GameConstants.Classes) -> bool:
	return _classes.get(id_classe) == null and not GameConstants.NOMS_CLASSES.has(id_classe)


static func race_est_reservee(id_race: GameConstants.Races) -> bool:
	return _races.get(id_race) == null and not GameConstants.NOMS_RACES.has(id_race)


## Les dossiers de définitions viennent de la configuration, et de nulle part ailleurs : pas de repli en code — un
## dossier vide est une ERREUR, signalée et non contournée.
static func _dossier_de_la_configuration(dossier_du_jeu: String, quoi: String) -> String:
	var dossier := dossier_du_jeu.strip_edges()
	if dossier.is_empty():
		# ICI ON NE QUITTE PAS, ET C'EST VOULU : un dossier non déclaré veut dire qu'on lit les définitions AVANT
		# que la partie n'ait été chargée — un défaut de CODE, pas de données. Le dossier rendu est vide, donc aucun
		# .tres n'est lu et l'erreur « aucune classe » tombera avec le message qui dit quoi faire.
		_erreur_de_configuration(
			Traduction.texte("DEFINITIONS_DOSSIER_DE_LA_CONFIGURATION_TEXT")
			% [quoi, quoi]
		)
	return dossier


## On le dit fort, et ce n'est pas ici qu'on quitte : le moteur SIGNALE, et c'est le JEU qui décide à l'ouverture —
## voir `GameState.appliquer_la_configuration_par_defaut`. Un essai qui fabrique exprès une configuration fausse
## doit pouvoir le faire sans faire mourir le processus ; ce qui est refusé, c'est le repli SILENCIEUX.
##
## La dernière erreur est GARDÉE dans `erreur_de_configuration` : le jeu la lit à l'ouverture, et un essai peut
## l'éprouver (voir `verifier_la_configuration`).
static var erreur_de_configuration: String = ""

static func _erreur_de_configuration(message: String) -> void:
	erreur_de_configuration = message
	# UN AVERTISSEMENT ICI, PAS UNE ERREUR : un `push_error` fait ROUGIR un essai qui éprouve volontairement une
	# configuration fausse. Le cri, c'est le JEU qui le pousse — voir `verifier_la_configuration`.
	push_warning("DÉFINITIONS DE PERSONNAGE : %s" % message)


## Ce que le jeu demande à l'ouverture : construire les tables, et rendre l'erreur s'il y en a une. Une chaîne VIDE
## veut dire « tout va bien ». C'est ici que ça CRIE (`push_error`), parce que la porte est appelée par le JEU au
## démarrage, où une configuration muette veut dire « on ne peut pas jouer ».
static func verifier_la_configuration() -> String:
	_construire(true)
	if not erreur_de_configuration.is_empty():
		push_error("DÉFINITIONS DE PERSONNAGE : %s" % erreur_de_configuration)
	return erreur_de_configuration


## Les identifiants qui viennent RÉELLEMENT d'un fichier du dossier déclaré : ce qui distingue « cette classe est
## une DONNÉE » de « c'est un défaut fabriqué par le code ».
##
## Deux fonctions, jamais une seule liste : un identifiant de CLASSE et un identifiant de RACE peuvent porter le
## même nombre (`Classes.CHAZ` et `Races.NUMAN` valent 16 tous les deux).
static func les_ids_de_classes_venus_du_dossier() -> Array:
	_construire()
	return _ids_du_dossier_classes.keys()


static func les_ids_de_races_venus_du_dossier() -> Array:
	_construire()
	return _ids_du_dossier_races.keys()


## Charge les définitions trouvées sur le disque : le dossier que la PARTIE a déclaré, et lui seul (voir
## `_dossier_de_la_configuration`). Rien n'est complété par le code.
static func _charger_les_ressources() -> void:
	_ids_du_dossier_classes.clear()
	_ids_du_dossier_races.clear()

	var dossier_c := _dossier_de_la_configuration(dossier_du_jeu_classes, "classes")
	var classes := charger_classes_du_dossier(dossier_c) if not dossier_c.is_empty() else {}
	if classes.is_empty():
		# UN DOSSIER QUI NE CONTIENT RIEN EST UNE ERREUR. Un dossier NON déclaré, lui, signale seulement : c'est
		# qu'on a lu les définitions trop tôt — et dans les deux cas, AUCUNE définition de secours n'est fabriquée.
		_erreur_de_configuration(
			Traduction.texte("DEFINITIONS_CHARGER_LES_RESSOURCES_TEXT_AUCUNE_CLASSE") % (dossier_c if not dossier_c.is_empty() else Traduction.texte("DEFINITIONS_CHARGER_LES_RESSOURCES_TEXT_2"))
			+ Traduction.texte("DEFINITIONS_CHARGER_LES_RESSOURCES_TEXT_4")
		)
	for id_classe in classes:
		# On garde une COPIE : les dérogations écrivent dans la définition, et Godot rend le MÊME objet depuis son
		# cache à chaque rechargement — une valeur posée puis retirée resterait collée au fichier. La copie laisse
		# le .tres intact et remet les compteurs à zéro à chaque reconstruction.
		_classes[id_classe] = (classes[id_classe] as DefinitionClasse).duplicate(true)
		_ids_du_dossier_classes[id_classe] = true

	var dossier_r := _dossier_de_la_configuration(dossier_du_jeu_races, "races")
	var races := charger_races_du_dossier(dossier_r) if not dossier_r.is_empty() else {}
	if races.is_empty():
		_erreur_de_configuration(
			Traduction.texte("DEFINITIONS_CHARGER_LES_RESSOURCES_TEXT_AUCUNE_RACE") % (dossier_r if not dossier_r.is_empty() else Traduction.texte("DEFINITIONS_CHARGER_LES_RESSOURCES_TEXT_2"))
			+ Traduction.texte("DEFINITIONS_CHARGER_LES_RESSOURCES_TEXT_6")
		)
	for id_race in races:
		_races[id_race] = (races[id_race] as DefinitionRace).duplicate(true)
		_ids_du_dossier_races[id_race] = true

	# LES BACKGROUNDS, ET EUX SEULS PEUVENT NE PAS ÊTRE LÀ : ni erreur de configuration ni repli — un dossier vide,
	# absent ou non déclaré donnent une partie sans backgrounds (voir le bandeau de DOSSIER_BACKGROUNDS).
	#
	# On les COPIE comme les classes et les races, pour la même raison : Godot rend le MÊME objet depuis son cache
	# de ressources à chaque rechargement, et un écran qui écrirait dans une définition la collerait au .tres.
	var dossier_b := dossier_backgrounds
	var backgrounds := charger_backgrounds_du_dossier(dossier_b) if not dossier_b.is_empty() else {}
	for id_background in backgrounds:
		_backgrounds[id_background] = (backgrounds[id_background] as DefinitionBackground).duplicate(true)

	# ET LES SOUS-CLASSES, AVEC LA MÊME TOLÉRANCE : un dossier vide, absent ou non déclaré donnent une partie sans
	# sous-classes. Elles se copient aussi (comme classes, races et backgrounds), pour la même raison.
	var dossier_s := dossier_sous_classes
	var sous_classes := charger_sous_classes_du_dossier(dossier_s) if not dossier_s.is_empty() else {}
	for id_sous_classe in sous_classes:
		_sous_classes[id_sous_classe] = (
			sous_classes[id_sous_classe] as DefinitionSousClasse
		).duplicate(true)

	# RIEN n'est appliqué par-dessus ce que le fichier déclare : ne restent que les dérogations de système, qui sont
	# une donnée du moteur et non du style de jeu.
	_reappliquer_les_derogations()


## Une définition venue du DISQUE porte son propre système (`DefinitionClasse.systeme` / `DefinitionRace.systeme`)
## et sa disponibilité. Les dérogations de système (SYSTEMES_PAR_CLASSE / SYSTEMES_PAR_RACE) et les retraits du
## moteur (CLASSES_INDISPONIBLES / RACES_INDISPONIBLES) s'appliquent PAR-DESSUS, APRÈS le chargement.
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


## Les définitions de classes d'un dossier, RÉCURSIVEMENT (les dossiers rangent par système : d100_ps4,
## d20_custom), indexées par identifiant. Un fichier qui n'est pas une DefinitionClasse, ou dont l'identifiant ne
## tient pas dans l'énuméré, est SIGNALÉ et ignoré — jamais en silence.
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
				% [identifiant_de_classe(def_classe.id), chemin, chemins[def_classe.id]]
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
				% [identifiant_de_race(def_race.id), chemin, chemins[def_race.id]]
			)
		trouvees[def_race.id] = def_race
		chemins[def_race.id] = chemin
	return trouvees


## Les BACKGROUNDS d'un dossier, RÉCURSIVEMENT comme les classes et les races, indexés par leur identifiant.
##
## C'est la seule des trois à pouvoir ne rien trouver sans que ce soit un défaut : un dossier vide rend un
## dictionnaire vide, et l'appelant n'a rien à signaler (voir DOSSIER_BACKGROUNDS). Les vrais défauts d'écriture,
## eux, sont signalés : un fichier qui n'est pas une DefinitionBackground, ou une fiche sans identifiant — dans les
## deux cas ignoré, jamais en silence.
static func charger_backgrounds_du_dossier(dossier: String) -> Dictionary:
	var trouves := {}
	var chemins := {}
	for chemin in GameConstants.fichiers_de(dossier):
		var charge := load(chemin)
		if not (charge is DefinitionBackground):
			push_warning("%s n'est pas une définition de background : ignoré" % chemin)
			continue
		var def_background: DefinitionBackground = charge
		# L'identifiant est la CLÉ du catalogue : une fiche sans identifiant serait introuvable par une fiche de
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
## Elle peut ne rien trouver sans que ce soit un défaut (voir DOSSIER_SOUS_CLASSES) : un dossier vide rend un
## dictionnaire vide, et l'appelant n'a rien à signaler. Les vrais défauts d'écriture sont signalés : un fichier
## qui n'est pas une DefinitionSousClasse, ou une fiche sans identifiant.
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
