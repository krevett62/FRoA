class_name ConfigurationPartie
extends Resource

## ⭐ UN JEU, C'EST UNE CONFIGURATION : quel moteur il utilise (d20 ou d100), COMMENT on y monte de
## niveau, QUELS DOSSIERS il lit — classes, races, personnages de départ — et un seul de chaque est
## lu à la fois.
##
## Le moteur sait faire tourner plusieurs jeux — deux systèmes de règles, trois éditions du d20 — et
## tout ce qui vit dans Resources/Classes n'a pas à être proposé partout. Cette ressource dit donc
## lequel ET ce qui est accessible ; elle ne réécrit aucune règle.
##
## ⚠️ Ce qui NE vit PAS ici : le style de magie, la mémorisation, les plafonds de niveau et les
## restrictions entre races et classes. Tout cela appartient à la CLASSE (DefinitionClasse) et à la
## RACE (DefinitionRace) : chacune décide de ce qu'elle fait, dans son fichier.
##
## ⚠️ UN DOSSIER VIDE VEUT DIRE « tout ce que le moteur propose », jamais « rien » : on n'écrit que
## ce qu'on veut RESTREINDRE, et le reste vit avec le catalogue.
##
## Deux niveaux de retrait, à ne pas confondre :
##   • `disponible = false` sur une DÉFINITION (classe ou race) : l'auteur retire la définition du
##     moteur — elle sort de TOUS les jeux (voir CLASSES_INDISPONIBLES) ;
##   • un DOSSIER DE JEU (ici) : CE JEU ne propose que ce que ce dossier contient.
##
## Où ça vit : `ConfigurationPartie.active` est la configuration de la partie en cours. Vide, elle
## est remplacée par `defaut()`, qui n'interdit rien — le jeu tel qu'il est aujourd'hui. Un jeu qui
## veut la sienne l'écrit dans un .tres et la charge (voir `charger` et `charger_du_dossier`), ou
## appelle `appliquer()` au démarrage.

## Un nom pour s'y reconnaître : c'est lui qu'afficherait un écran de choix de partie.
@export var nom_du_jeu: String = "Partie par défaut"

## ⚠️ Le système est une donnée de PARTIE (voir GameState.systeme_de_regles) : ce champ-ci n'est
## qu'un point de départ, celui que `appliquer()` recopie dans la partie au moment d'un « nouveau
## jeu ». Ensuite, c'est GameState qui fait foi.
@export var systeme_de_regles: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES

## COMMENT ON MONTE DE NIVEAU dans ce jeu — LA règle de partie, celle qui décide de tout, et la
## seule qui n'appartient pas aux classes : IMMEDIATE (dès que l'XP suffit, même en plein donjon),
## REPOS (il faut avoir campé ou dormi à l'auberge), ENTRAINEMENT (uniquement au centre
## d'entraînement — gratuit si la classe ne déclare aucun coût). Voir GameConstants.ModeMontee et
## `DefinitionsPersonnage.get_mode_montee()`, qui la lit.
##
## ⚠️ C'est un point de départ, comme le système : `appliquer()` la recopie dans la partie. Rien
## ne réécrit jamais ce fichier — c'est l'auteur qui écrit ici.
@export var mode_montee: GameConstants.ModeMontee = GameConstants.ModeMontee.REPOS

## ⭐⭐⭐ COMMENT LE REPOS REND LES PV ET LES MP dans ce jeu — LA règle de partie qui les concerne,
## comme le mode de montée l'est pour les niveaux :
##   • ROLL    : un JET (« 1d8 ») augmenté du modificateur de Constitution du personnage ;
##   • PERCENT : une PART de ce qui manque (0.5 = la moitié).
## Voir GameConstants.RestTypeValues et `Repos.get_type_de_repos()`, qui la lit — et c'est elle qui
## décide, pas le défaut de `constants.gd` : les qualités portent les deux façons de faire, la partie
## tranche. La fatigue, le SP et les emplacements de sorts ne changent pas avec ce choix.
@export var repos_type: GameConstants.RestTypeValues = (
	GameConstants.REPOS_BASE_TYPE as GameConstants.RestTypeValues
)

## COMMENT ON CRÉE UN PERSONNAGE dans ce jeu — AUCUNE (base fixe + les modificateurs : le d100),
## REPARTITION (une base, plus une réserve de points à répartir : le d20 / Wizardry) ou TIRAGE (un
## jet par caractéristique). Voir GameConstants.MethodeCaracteristiques, et
## `CreationPersonnage.get_methode()`, qui la lit.
##
## ⭐ C'est une règle de PARTIE : deux jeux du même système peuvent créer leurs héros autrement. Le
## système ne fournit qu'une valeur de départ
## (GameConstants.get_methode_caracteristiques_par_defaut).
@export var methode_caracteristiques: GameConstants.MethodeCaracteristiques = (
	GameConstants.MethodeCaracteristiques.REPARTITION
)

## ⭐ LE JET DE LA CRÉATION — UNE SEULE CHAÎNE, DEUX LECTURES, et c'est la MÉTHODE ci-dessus qui
## tranche. Les deux passent par **DiceUtils.get_value** : un entier fixe est une formule sans dé, et
## une formule est légitime dans les deux modes. Ce qui les distingue n'est donc pas la chaîne
## écrite, c'est ce qu'on en FAIT :
##   • REPARTITION — ce qui remplit la RÉSERVE DE POINTS à répartir, fixe (« 27 ») ou tirée
##     (« 1d10e+4 » : la réserve est alors relancée pour chaque personnage) ;
##   • TIRAGE — le jet lancé UNE FOIS PAR CARACTÉRISTIQUE, qui REMPLACE la valeur : « 4d6h3 » = quatre
##     dés à six faces dont on garde les trois meilleurs. La notation est celle de DiceUtils, voir
##     Engine/utils/utils_dices.gd : « 1d6+2 », « 1d10e » explosif, « 2d6e »…
##
## Vide = « je ne dis rien » : le défaut de la méthode prend le relais
## (GameConstants.get_jet_caracteristiques_par_defaut).
@export var jet_caracteristiques: String = ""

## LE DOSSIER DE CLASSES DE CE JEU — c'est LUI qui fait le catalogue. Vide, ce sont les classes du
## moteur : tout ce que le système propose. Ex. « res://Resources/Classes/mon_jeu ».
##
## Un jeu par dossier : plusieurs jeux cohabitent donc dans Resources/Classes sans se voir, et un
## seul dossier est lu à la fois. Les définitions qu'on y trouve remplacent celles du code.
@export var dossier_classes: String = ""

## LE DOSSIER DE RACES DE CE JEU, sur le même principe. Vide = les races du moteur.
@export var dossier_races: String = ""

## LE ROSTER DE DÉPART : le CHEMIN d'un dossier de personnages
## (« res://Resources/Characters/mon_roster »), ou vide pour prendre celui du système
## (« Roster_d20 » / « Roster_d100 »). Voir `lister_rosters()` pour les connaître.
@export var roster_de_depart: String = ""

## ⭐⭐⭐ LE DOSSIER DES MONSTRES — UNIQUEMENT POUR L'ARÈNE DE MISE AU POINT (demande de l'auteur,
## 15 déc. 2026 : « spécifiquement pour l'arène j'aimerais ajouter dans le fichier config le dossier
## des monstres à charger »).
##
## ⚠️⚠️ IL N'A AUCUN EFFET EN JEU, et c'est voulu : une partie ne lit jamais un dossier de monstres.
## Ses rencontres sont des RESSOURCES (`Resources/Encounters`) qui nomment elles-mêmes les `.tres`
## de leurs créatures — il n'y a donc rien à chercher, et donc rien à restreindre. Seul l'écran de
## mise au point liste un dossier pour se garnir, parce qu'il lui faut bien proposer quelque chose.
##
## Vide = l'arène garde son comportement d'avant (elle liste le dossier du système).
@export var dossier_monstres: String = ""

## ⭐⭐⭐ LE DOSSIER DES RENCONTRES — LUI AUSSI POUR L'ARÈNE (demande de l'auteur, 15 déc. 2026 : « voir
## si on ne fait pas pareil pour garnir l'arène assigner un dossier à la configuration contenant les
## rencontres (vu qu'on filtre les monstres) »).
##
## ⚠️ Comme `dossier_monstres`, il n'a AUCUN effet en jeu : une partie ne cherche pas ses rencontres
## dans un dossier, elle les lit là où son donjon les nomme. C'est l'écran de mise au point qui a
## besoin d'une liste à proposer — et il ne doit pas proposer les rencontres d'un autre jeu.
##
## Vide = repli sur `Resources/Encounters`, le comportement d'avant.
@export var dossier_rencontres: String = ""

## ⭐⭐⭐ QUEL ÉCRAN DE COMBAT CETTE CONFIGURATION OUVRE (demande de l'auteur, 16 déc. 2026 : « mettre le choix
## classique/tactique dans la configuration pour ne pas avoir à éditer constants à chaque test »).
## ⚠️ Le DÉFAUT est la constante de l'auteur (`GameConstants.COMBAT_SUR_LE_PLATEAU`) : un .tres qui ne parle
## pas de ce champ se comporte donc exactement comme avant, et AUCUN fichier de configuration n'a eu à être
## ouvert ni réenregistré. C'est un jeu qui choisit, une fois pour toutes, en cochant la case.
## ⚠️⚠️ L'ANCIEN DRAPEAU, GARDÉ POUR ÊTRE LU ET JAMAIS MONTRE (21 déc. 2026, décision de l'auteur : « on élimine la
## case à cocher ; dans le fichier de configuration on lit à la place d'un bool un enum »).
##
## ⚠️ IL N'EST PLUS EXPORTÉ, ET C'EST TOUT L'INTÉRÊT : tous les `.tres` de l'auteur portent `combat_sur_le_plateau =
## true` ou `false`, écrits par des versions qui ne connaissaient pas le mode. Une variable NON exportée se lit encore
## depuis un `.tres` (c'est une propriété du script), mais elle ne s'affiche plus dans l'inspecteur — il ne peut donc
## plus y avoir DEUX façons de dire la même chose, la faute qu'on vient justement de corriger.
##
## ⚠️ AUCUNE CONFIGURATION NE CHANGE DE SENS : tant qu'un fichier ne dit pas son `mode_de_combat`, c'est ce drapeau
## qui répond (voir `mode_effectif`), exactement comme hier. L'auteur migre ses fichiers quand il veut — et le jour
## où plus aucun n'en parle, cette déclaration disparaît sans que rien d'autre ne bouge.
var combat_sur_le_plateau: bool = GameConstants.COMBAT_SUR_LE_PLATEAU

## ⭐⭐⭐ LE MODE DE COMBAT DE CETTE CONFIGURATION (21 déc. 2026) : -1 = « je ne me prononce pas » — c'est alors le
## drapeau ci-dessus qui décide, et c'est le cas de TOUS les `.tres` de l'auteur, qui n'ont jamais entendu parler de
## ce champ (aucun n'a donc à être ouvert ni réenregistré). Sinon, une valeur de `GameConstants.ModeDeCombat` :
## CLASSIQUE, TACTIQUE, ou STRATEGIQUE (qui se joue sur l'écran du plateau, voir `GameConstants.ecran_de_combat`).
##
## ⚠️⚠️ -1 RESTE POSSIBLE, ET C'EST VOULU : c'est ce que vaut un fichier qui n'a jamais parlé de mode, et un champ
## qui n'aurait pas de « je ne me prononce pas » aurait imposé une valeur dès le premier enregistrement — un fichier
## de l'auteur se serait mis à parler d'un mode qu'il n'a jamais choisi.
##
## ⚠️ C'EST UN ENTIER, PAS UN ÉNUMÉRÉ TYPÉ : `@export_enum` ne fait qu'OFFRIR la liste à l'inspecteur, la valeur
## reste un entier — et c'est ce qui permet à -1 d'exister.
@export_enum("Classique (couloir)", "Tactique", "Stratégique") var mode_de_combat: int = -1


## ==============================================================================
## LA CONFIGURATION ACTIVE
## ==============================================================================

## La configuration de la partie en cours. Nulle, c'est `defaut()` qui répond — on ne laisse donc
## jamais un écran devant une configuration absente.
static var active: ConfigurationPartie = null


static func get_active() -> ConfigurationPartie:
	if active == null:
		active = defaut()
	return active


## LE JEU TEL QU'IL EST AUJOURD'HUI : le système et le mode de montée du code, aucun dossier nommé,
## le roster du système. C'est ce qui répond tant qu'aucune configuration n'a été chargée.
static func defaut() -> ConfigurationPartie:
	var config := ConfigurationPartie.new()
	config.nom_du_jeu = "Partie par défaut"
	config.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	config.mode_montee = GameConstants.get_mode_montee_par_defaut(config.systeme_de_regles)
	config.repos_type = GameConstants.REPOS_BASE_TYPE as GameConstants.RestTypeValues
	config.methode_caracteristiques = GameConstants.get_methode_caracteristiques_par_defaut(
		config.systeme_de_regles
	)
	config.jet_caracteristiques = GameConstants.get_jet_caracteristiques_par_defaut(
		config.methode_caracteristiques
	)
	config.roster_de_depart = ""
	return config


## Charge une configuration et la rend ACTIVE. Rend null si le fichier n'est pas une
## ConfigurationPartie — un chemin faux ne doit pas laisser la partie sans configuration.
static func charger(chemin: String) -> ConfigurationPartie:
	if not ResourceLoader.exists(chemin):
		push_warning("Configuration introuvable : %s" % chemin)
		return null
	var ressource := load(chemin)
	if ressource is ConfigurationPartie:
		active = ressource
		return active
	push_warning("%s n'est pas une ConfigurationPartie : ignorée" % chemin)
	return null


## Les configurations rangées dans un dossier (sous-dossiers compris). Aucun chemin n'est figé :
## c'est l'appelant qui sait où il a rangé les siennes — un écran de choix de partie, par exemple.
static func charger_du_dossier(dossier: String) -> Array[ConfigurationPartie]:
	var trouvees: Array[ConfigurationPartie] = []
	if not DirAccess.dir_exists_absolute(dossier):
		return trouvees
	for chemin in GameConstants.fichiers_de(dossier):
		var ressource := load(chemin)
		if ressource is ConfigurationPartie:
			trouvees.append(ressource)
	# L'ordre des fichiers n'a aucun sens pour un joueur : on trie sur le nom du jeu.
	trouvees.sort_custom(func(a, b): return a.nom_du_jeu < b.nom_du_jeu)
	return trouvees


## LES ROSTERS DISPONIBLES : tous les dossiers de `GameState.DOSSIER_CHARACTERS`, en CHEMIN complet —
## tels qu'on les écrit dans `roster_de_depart`. C'est la convention du chargeur : un dossier = un
## roster.
##
## ⚠️ Les dossiers d'essai de l'arène de debug (« d20 », « d100 ») en font partie : ce sont des
## personnages de mise au point, à ne pas mettre dans le roster de départ d'un vrai jeu.
static func lister_rosters() -> PackedStringArray:
	var racine := GameState.DOSSIER_CHARACTERS
	var rosters := PackedStringArray()
	if not DirAccess.dir_exists_absolute(racine):
		return rosters
	for dossier in DirAccess.get_directories_at(racine):
		rosters.append("%s/%s" % [racine, dossier])
	return rosters


## ==============================================================================
## LA QUESTION QU'UN ÉCRAN SE POSE
## ==============================================================================

## Le dossier de roster à charger : un CHEMIN, ou un nom relatif à `GameState.DOSSIER_CHARACTERS`.
## Jamais vide pour un système connu : c'est celui du système qui prend le relais.
##
## ⚠️ Le repli regarde le SYSTÈME DE LA PARTIE, pas celui de la configuration : c'était la règle du
## chargeur avant cette ressource, et elle reste juste — un même jeu bascule d'un système à l'autre
## pour un essai (l'arène de debug le fait), et le roster doit alors suivre la partie.
func get_roster() -> String:
	if not roster_de_depart.is_empty():
		return roster_de_depart
	return str(GameState.ROSTERS_PAR_SYSTEME.get(GameState.systeme_de_regles, ""))


func est_le_defaut() -> bool:
	return (
		dossier_classes.is_empty()
		and dossier_races.is_empty()
		and roster_de_depart.is_empty()
	)


## ==============================================================================
## APPLIQUER LA CONFIGURATION À LA PARTIE
## ==============================================================================

## Le geste d'un « nouveau jeu » : le système, le mode de montée, les dossiers de définitions et le
## roster de départ. C'est LE point d'entrée — les dossiers sont retenus par DefinitionsPersonnage,
## qui relit aussitôt, donc le catalogue et tous les écrans qui le lisent changent immédiatement.
##
## Le roster n'est chargé que si on le demande ET si la guilde est vide : on n'écrase jamais des
## personnages existants avec un roster de départ.
func appliquer(avec_le_roster: bool = true) -> Array[String]:
	var journal: Array[String] = []
	# ⭐ ELLE DEVIENT LA CONFIGURATION ACTIVE. C'est indispensable depuis que la partie lit ce
	# qu'elle annonce : le mode de montée (DefinitionsPersonnage.get_mode_montee, qui passe par
	# `get_active()`) et, plus tard, tout ce qui vivra ici plutôt que dans GameState.
	active = self
	GameState.systeme_de_regles = systeme_de_regles
	journal.append("Système : %s" % GameConstants.get_nom_systeme(systeme_de_regles))
	journal.append("Montée de niveau : %s" % GameConstants.get_nom_mode_montee(mode_montee))
	journal.append("Repos : %s" % GameConstants.get_nom_repos_type(repos_type))
	journal.append("Création : %s — jet « %s »" % [
		GameConstants.get_nom_methode_caracteristiques(methode_caracteristiques),
		jet_caracteristiques
	])

	DefinitionsPersonnage.definir_dossiers_du_jeu(dossier_classes, dossier_races)
	journal.append_array(_journal_des_dossiers())

	if avec_le_roster and GameState.guilde_personnages.is_empty():
		var roster := get_roster()
		var charges := GameState.charger_guilde_initiale(roster)
		journal.append("Roster « %s » : %d personnage(s)" % [roster, charges])
	return journal


## ⭐⭐⭐ L'ÉCRAN DE COMBAT DE CETTE CONFIGURATION : le plateau tactique (tactique ET stratégique), l'écran d'origine,
## selon son mode. C'est ICI, et nulle part ailleurs, que la question se tranche — `GameState.lancer_combat` en est le
## SEUL appelant, par où passent le donjon, la carte du monde et l'écran de mise au point.
## ⚠️ LE MODE NOMMÉ GAGNE (21 déc. 2026) ; une configuration MUETTE suit l'ancien drapeau classique/tactique, et
## c'est la constante de l'auteur qui parle alors — rien ne change pour ses fichiers.
func ecran_de_combat() -> String:
	return GameConstants.ecran_de_combat(mode_effectif())


## LE MODE DE CETTE CONFIGURATION, RÉSOLU : celui qu'elle NOMME, ou celui que son ANCIEN DRAPEAU classique/tactique
## implique quand elle ne dit rien (voir `mode_de_combat` et `combat_sur_le_plateau`).
##
## ⚠️⚠️ C'EST SA PROPRE DÉCLARATION QUI PARLE, PAS LA CONSTANTE DU PROJET : une configuration dont le champ est ABSENT
## prend le défaut de la CLASSE — qui est la constante, comme avant —, mais une configuration dont l'ancien drapeau
## est faux ouvre l'écran d'origine. Lire la constante ici aurait figé le mode sur celui de l'auteur et rendu le
## réglage inerte : c'est exactement ce que l'essai du 21 déc. a attrapé.
func mode_effectif() -> int:
	if mode_de_combat >= 0:
		return mode_de_combat
	return (
		GameConstants.ModeDeCombat.TACTIQUE if combat_sur_le_plateau
		else GameConstants.ModeDeCombat.CLASSIQUE
	)


## Ce que les dossiers ont donné, MESURÉ après relecture : c'est ainsi qu'un chemin mal orthographié
## se voit tout de suite (il ne propose rien) au lieu de passer pour une partie sans classes.
func _journal_des_dossiers() -> Array[String]:
	var lignes: Array[String] = []
	var systeme := GameState.systeme_de_regles
	if not dossier_classes.is_empty():
		var nb := DefinitionsPersonnage.get_classes_du_systeme(systeme).size()
		lignes.append("Classes : %d proposées dans %s" % [nb, dossier_classes])
		if nb == 0:
			push_warning("Aucune classe proposée dans %s : le chemin est-il juste ?" % dossier_classes)
	if not dossier_races.is_empty():
		var nb_races := DefinitionsPersonnage.get_races_du_systeme(systeme).size()
		lignes.append("Races : %d proposées dans %s" % [nb_races, dossier_races])
		if nb_races == 0:
			push_warning("Aucune race proposée dans %s : le chemin est-il juste ?" % dossier_races)
	return lignes
