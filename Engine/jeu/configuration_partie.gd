class_name ConfigurationPartie
extends Resource

## Un jeu, c'est une configuration : le moteur (d20 ou d100), le mode de montée de niveau, et les
## dossiers lus — classes, races, roster de départ, un seul de chaque à la fois. Elle dit lequel ET ce
## qui est accessible, sans réécrire aucune règle : style de magie, mémorisation, plafonds de niveau
## et restrictions races/classes appartiennent à la CLASSE (DefinitionClasse) et à la RACE
## (DefinitionRace). Un dossier VIDE veut dire « tout ce que le moteur propose », jamais « rien ».
##
## Retrait : `disponible = false` sur une DÉFINITION la sort de TOUS les jeux (voir
## CLASSES_INDISPONIBLES) ; un dossier de jeu ici restreint CE JEU. `active` est la configuration de la
## partie en cours, remplacée par `defaut()` tant que rien n'est chargé.

## Un nom pour s'y reconnaître : c'est lui qu'afficherait un écran de choix de partie.
@export var nom_du_jeu: String = Traduction.texte("CONFIGURATION_STRING_TEXT")

## Le système est une donnée de PARTIE (voir GameState.systeme_de_regles) : ce champ n'est qu'un point
## de départ, recopié dans la partie par `appliquer()`. Ensuite, c'est GameState qui fait foi.
@export var systeme_de_regles: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES

## Comment on monte de niveau dans ce jeu — la règle de partie, la seule qui n'appartient pas aux
## classes : IMMEDIATE (dès que l'XP suffit, même en plein donjon), REPOS (il faut avoir campé ou
## dormi à l'auberge), ENTRAINEMENT (au centre d'entraînement — gratuit si la classe ne déclare aucun
## coût). Voir GameConstants.ModeMontee et `DefinitionsPersonnage.get_mode_montee()`, qui la lit.
## Point de départ, comme le système : `appliquer()` la recopie dans la partie.
@export var mode_montee: GameConstants.ModeMontee = GameConstants.ModeMontee.REPOS

## Comment le repos rend les PV et les MP dans ce jeu :
##   • ROLL    : un JET (« 1d8 ») augmenté du modificateur de Constitution du personnage ;
##   • PERCENT : une PART de ce qui manque (0.5 = la moitié).
## Voir GameConstants.RestTypeValues et `Repos.get_type_de_repos()`, qui la lit. La fatigue, le SP et
## les emplacements de sorts ne changent pas avec ce choix.
@export var repos_type: GameConstants.RestTypeValues = (
	GameConstants.REPOS_BASE_TYPE as GameConstants.RestTypeValues
)

## Comment on crée un personnage dans ce jeu — AUCUNE (base fixe + les modificateurs : le d100),
## REPARTITION (une base, plus une réserve de points à répartir : le d20 / Wizardry) ou TIRAGE (un
## jet par caractéristique). Voir GameConstants.MethodeCaracteristiques et
## `CreationPersonnage.get_methode()`, qui la lit.
## Règle de PARTIE : le système ne fournit qu'une valeur de départ
## (GameConstants.get_methode_caracteristiques_par_defaut).
@export var methode_caracteristiques: GameConstants.MethodeCaracteristiques = (
	GameConstants.MethodeCaracteristiques.REPARTITION
)

## Le jet de la création — une seule chaîne, deux lectures, et c'est la MÉTHODE ci-dessus qui
## tranche. Les deux passent par `DiceUtils.get_value` : un entier fixe est une formule sans dé. Ce qui
## les distingue est ce qu'on en FAIT :
##   • REPARTITION — ce qui remplit la RÉSERVE DE POINTS à répartir, fixe (« 27 ») ou tirée
##     (« 1d10e+4 » : la réserve est alors relancée pour chaque personnage) ;
##   • TIRAGE — le jet lancé UNE FOIS PAR CARACTÉRISTIQUE, qui REMPLACE la valeur : « 4d6h3 » = quatre
##     dés à six faces dont on garde les trois meilleurs. Notation de DiceUtils (voir
##     Engine/utils/utils_dices.gd) : « 1d6+2 », « 1d10e » explosif, « 2d6e »…
## Vide = « je ne dis rien » : le défaut de la méthode prend le relais
## (GameConstants.get_jet_caracteristiques_par_defaut).
@export var jet_caracteristiques: String = ""

## Le dossier de classes de ce jeu — c'est LUI qui fait le catalogue. Un jeu par dossier, un seul lu à la
## fois : il n'y a plus de repli fabriqué par le code. Ex. « res://Resources/Classes/mon_jeu ».
## Vide = erreur de configuration signalée (`ConfigurationPartie.defaut()` nomme les dossiers du projet).
@export var dossier_classes: String = ""

## LE DOSSIER DE RACES DE CE JEU, sur le même principe. Vide = erreur de configuration signalée.
@export var dossier_races: String = ""

## Le roster de départ : le CHEMIN d'un dossier de personnages
## (« res://Resources/Characters/mon_roster »), ou vide pour prendre celui du système
## (« Roster_d20 » / « Roster_d100 »). Voir `lister_rosters()`.
@export var roster_de_depart: String = ""

## Le dossier des monstres — uniquement pour l'arène de mise au point : une partie ne lit jamais un
## dossier de monstres, ses rencontres sont des RESSOURCES (`Resources/Encounters`) qui nomment
## elles-mêmes les `.tres` de leurs créatures. Vide = l'arène liste le dossier du système.
@export var dossier_monstres: String = ""

## Le dossier des rencontres — comme `dossier_monstres`, sans effet en jeu : une partie lit ses
## rencontres là où son donjon les nomme. Vide = repli sur `Resources/Encounters`.
@export var dossier_rencontres: String = ""

## Le dossier des RECETTES D'ARTISANAT de ce jeu (`FicheArtisanat`, sous-dossiers compris). C'est LUI qui
## fait le catalogue d'atelier — nul autre. VIDE = ARTISANAT DÉSACTIVÉ : aucune recette, aucun fabricant,
## la section n'apparaît pas au camp. C'est la seule exception à la règle « vide = tout ce que le moteur
## propose » : l'atelier ne retombe sur aucun dossier du projet, il faut le nommer pour qu'il existe.
## Ex. « res://Resources/Artisanat/d20 » : un dossier par jeu, un seul lu à la fois.
@export var dossier_artisanat: String = ""

## Le dossier racine des ÉVÉNEMENTS DE VOYAGE de ce jeu. Il porte deux sous-dossiers :
##   • `Major/` — les événements automatiques (effets, or, objets, combat…) que les régions déclarent ;
##   • `Minor/` — les événements de « route calme » (une épreuve de compétence et un gain), tirés par
##     `Voyage.tirer_evenement_de_route_calme`.
## Un autre jeu dépose son propre dossier et choisit ainsi SES événements. VIDE = le dossier d20 du projet
## (`EvenementsVoyage.DOSSIER_DEFAUT`).
@export var dossier_evenements_voyage: String = ""

## Le dossier des SACREMENTS du temple de ce jeu (`FicheSacrement`, sous-dossiers compris). C'est lui qui
## fait le catalogue du temple — un dossier nommé mais vide ferme le temple, comme pour l'artisanat.
## VIDE = le dossier du projet (`ServicesDuTemple.DOSSIER`, `Resources/Sacrements`).
@export var dossier_sacrements: String = ""

## Le dossier des RESSOURCES DE CAMP de ce jeu (`FicheRessource`, sous-dossiers compris) : c'est lui qui
## fait le catalogue du bandeau, des marchands, des gains et de l'artisanat. VIDE = le dossier du projet
## (`Ressources.DOSSIER`, `Resources/Ressources`).
@export var dossier_ressources: String = ""

## Le dossier des COMPÉTENCES de ce jeu (`FicheCompetence`, sous-dossiers compris). Chaque fiche porte son
## `systeme` : les menus d'une classe ou d'une race proposent celles de LEUR système. VIDE = le dossier du
## système de cette configuration (`Competences.get_dossier_par_defaut`).
@export var dossier_competences: String = ""

## L'ancien drapeau classique/tactique, gardé pour être LU : les `.tres` portent
## `combat_sur_le_plateau = true` ou `false`, écrits avant que le mode n'existe. Il n'est plus exporté
## — une variable NON exportée se lit encore depuis un `.tres`, mais ne s'affiche plus dans
## l'inspecteur, ce qui évite deux façons de dire la même chose. Tant qu'un fichier ne dit pas son
## `mode_de_combat`, c'est lui qui répond (voir `mode_effectif`).
var combat_sur_le_plateau: bool = GameConstants.COMBAT_SUR_LE_PLATEAU

## Le mode de combat de cette configuration : -1 = « je ne me prononce pas », et le drapeau ci-dessus
## décide (c'est le cas de tous les `.tres` qui n'ont jamais parlé de ce champ). Sinon une valeur de
## `GameConstants.ModeDeCombat` : CLASSIQUE, TACTIQUE ou STRATEGIQUE (voir `GameConstants.ecran_de_combat`).
## Le champ est un ENTIER, pas un énuméré typé : `@export_enum` n'offre que la liste à l'inspecteur, ce
## qui permet à -1 d'exister.
@export_enum("Classique (couloir)", "Tactique (mass combat)", "Stratégique") var mode_de_combat: int = -1

## LES SONS GÉNÉRIQUES DU JEU — les seuls qui ne se rattachent à aucune fiche : ils valent pour tout le jeu,
## comme le mode de combat. VIDE (le défaut de tous les `.tres`) = rien n'est joué : c'est le principe du son
## dans ce projet (voir l'autoload `Son`).
@export_group("Audio")
## La musique du menu principal (et de ses écrans : options, emplacements de sauvegarde). Redemandée par
## chaque écran, elle ne redémarre pas quand on passe de l'un à l'autre.
@export var musique_menu: AudioStream = null
## Le clic de tous les boutons du jeu : l'autoload `Son` l'écoute globalement (voir `Son._brancher_le_bouton`).
@export var son_clic: AudioStream = null
## La rupture jouée au moment où un combat s'ouvre, par-dessus le changement de scène (voir
## `GameState.lancer_combat`). Point unique pour les trois appelants : donjon, carte, arène de mise au point.
@export var son_rupture_combat: AudioStream = null
## Le son d'une MONTÉE DE NIVEAU : joué quand un personnage a assez d'XP pour monter (montée effective, ou
## simplement possible en mode repos / entraînement — voir `RapportDeFin.montees` et `.montees_possibles`) et
## quand le centre d'entraînement le fait monter. VIDE = rien.
@export var son_montee_niveau: AudioStream = null
## Les sons de FIN DE COMBAT : joués avec le panneau de résultat, par `Son.terminer_le_combat` (le même passage
## pour l'écran classique et le plateau tactique). C'est aussi là que la MUSIQUE DE COMBAT s'éteint. `son_fuite`
## n'a lieu qu'en classique : le plateau tactique ne connaît pas la fuite. VIDE = rien.
@export var son_victoire: AudioStream = null
@export var son_defaite: AudioStream = null
@export var son_fuite: AudioStream = null
## Les sons génériques des gestes du jeu, chacun joué par l'écran qui les accomplit (voir `Son.jouer_son`) :
## un achat ou une vente au marché, un sacrement au temple, une fabrication au camp, les deux repos (le
## campement et l'auberge), et la mort d'un personnage ou d'un monstre. VIDE (le défaut de tous les `.tres`) =
## rien n'est joué. Les morts se lisent à part : c'est `FicheEntite.tomber_si_mort`, le seul endroit où une mort
## s'inscrit, qui choisit entre les deux selon que la créature est un monstre ou non (et un `FicheEntite.son_mort`
## écrit sur la fiche passe avant les deux).
@export var son_achat: AudioStream = null
@export var son_vente: AudioStream = null
@export var son_sacrement: AudioStream = null
@export var son_fabrication: AudioStream = null
@export var son_mort_personnage: AudioStream = null
@export var son_mort_monstre: AudioStream = null
@export var son_repos_campement: AudioStream = null
@export var son_repos_auberge: AudioStream = null
## LES SONS GÉNÉRIQUES DE REPLI DU COMBAT : ils prennent le relais quand la fiche ne porte pas son propre son, pour
## avoir une base de son sans écrire un fichier dans chaque fiche. VIDE = rien n'est joué, comme toujours. Chacun
## cède devant le son écrit sur la fiche correspondante :
##   • `son_impact_generique`  : l'impact d'un coup qui touche, quand ni l'arme (`FicheItem.son_impact`) ni
##                               l'attaquant (`FicheEntite.son_impact`) n'en déclarent ;
##   • `son_esquive_generique` : le son d'un coup qui RATE (aucun impact ne joue pour un coup raté) ;
##   • `son_critique_generique` : le son d'un coup CRITIQUE, joué EN PLUS de l'impact ;
##   • `son_cast_generique`    : le lancement (« cast ») d'une capacité (`FicheCapacite.son`), au combat comme au camp ;
##   • `son_effet_degats`      : l'effet d'une capacité de DÉGÂTS (`FicheCapacite.son_effet` d'abord) ;
##   • `son_effet_soin`        : l'effet d'une capacité de SOIN ;
##   • `son_effet_boost`       : l'effet d'une capacité de RENFORT ;
##   • `son_effet_malediction` : l'effet d'une capacité d'AFFAIBLISSEMENT.
@export var son_impact_generique: AudioStream = null
@export var son_esquive_generique: AudioStream = null
@export var son_critique_generique: AudioStream = null
@export var son_cast_generique: AudioStream = null
@export var son_effet_degats: AudioStream = null
@export var son_effet_soin: AudioStream = null
@export var son_effet_boost: AudioStream = null
@export var son_effet_malediction: AudioStream = null
## LES SONS GÉNÉRIQUES DE REPLI DE LA CARTE (les événements d'exploration) : comme ceux du combat, ils prennent
## le relais quand la fiche ne porte pas son propre son (`FicheSite.musique`, `EvenementVoyage.musique`), et se
## jouent en musique d'événement — la musique de zone baisse en fondu, le son joue une fois, puis elle revient
## (voir `Son.musique_d_evenement`). VIDE = rien n'est joué, comme toujours. Chacun cède devant le flux écrit sur
## la fiche correspondante :
##   • `son_site_generique`               : l'événement d'un SITE EN EXPLORATION sur la carte (un point d'intérêt,
##                                          `TYPE_SITE.SITE`) — JAMAIS pour une ville (`TYPE_SITE.TOWN`), dont la
##                                          musique est celle de son écran (`FicheSite.musique` d'une ville) ;
##   • `son_evenement_majeur_generique`   : un événement MAJEUR de voyage (`EvenementsVoyage.get_majeurs`, le
##                                          `Major/` que les régions déclarent et que `Voyage.tirer_evenements` tire) ;
##   • `son_evenement_mineur_generique`   : un événement MINEUR, la « route calme » (`Minor/`,
##                                          `EvenementsVoyage.get_mineurs`) — un petit son, puis la zone revient.
@export var son_site_generique: AudioStream = null
@export var son_evenement_majeur_generique: AudioStream = null
@export var son_evenement_mineur_generique: AudioStream = null
## LES SONS GÉNÉRIQUES DE REPLI DU DONJON (portes, verrous, pièges) : comme ceux du combat et de la carte,
## ils prennent le relais quand la fiche (ou l'étage) ne porte pas son propre son. VIDE = rien n'est joué,
## comme toujours. Le choix du repli est fait par `Son` :
##   • `son_porte_generique`    : le FRANCHISSEMENT d'une porte (voir `Son.jouer_le_son_de_porte`) — d'abord
##                                `FichePlaceable.son_usage` de la porte, sinon `DonjonEtage.son_porte` de
##                                l'étage, sinon ce générique ;
##   • `son_verrouille_generique` : une porte ou un placeable VERROUILLÉ qu'on essaie d'ouvrir — d'abord
##                                `FichePlaceable.son_verrouille`, sinon ce générique (`Son.jouer_le_son_de_verrouille`) ;
##   • `son_piege_generique`    : un piège qui SE DÉCLENCHE (une case piégée, le piège d'un placeable) —
##                                d'abord `FichePlaceable.son_piege`, sinon `FichePiege.son`, sinon ce générique
##                                (`Son.jouer_le_son_de_piege`) ;
##   • `son_indice_generique`   : un INDICE de check passif RÉUSSI dans le donjon (`Son.jouer_le_son_d_indice`).
@export var son_porte_generique: AudioStream = null
@export var son_verrouille_generique: AudioStream = null
@export var son_piege_generique: AudioStream = null
@export var son_indice_generique: AudioStream = null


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


## LE JEU TEL QU'IL EST AUJOURD'HUI : le système et le mode de montée du code, les dossiers de définitions
## du projet, le roster du système. C'est ce qui répond tant qu'aucune configuration n'a été chargée.
static func defaut() -> ConfigurationPartie:
	var config := ConfigurationPartie.new()
	config.nom_du_jeu = Traduction.texte("CONFIGURATION_STRING_TEXT")
	config.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	config.dossier_classes = DefinitionsPersonnage.DOSSIER_CLASSES
	config.dossier_races = DefinitionsPersonnage.DOSSIER_RACES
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


## Les rosters disponibles : tous les dossiers de `GameState.DOSSIER_CHARACTERS`, en CHEMIN complet —
## tels qu'on les écrit dans `roster_de_depart`. Un dossier = un roster.
## Les dossiers d'essai de l'arène de debug (« d20 », « d100 ») en font partie : à ne pas mettre dans
## le roster de départ d'un vrai jeu.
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
## Jamais vide pour un système connu : celui du système prend le relais.
## Le repli regarde le SYSTÈME DE LA PARTIE, pas celui de la configuration — un même jeu bascule d'un
## système à l'autre pour un essai, et le roster doit alors suivre la partie.
func get_roster() -> String:
	if not roster_de_depart.is_empty():
		return roster_de_depart
	return str(GameState.ROSTERS_PAR_SYSTEME.get(GameState.systeme_de_regles, ""))


func est_le_defaut() -> bool:
	return (
		dossier_classes == DefinitionsPersonnage.DOSSIER_CLASSES
		and dossier_races == DefinitionsPersonnage.DOSSIER_RACES
		and roster_de_depart.is_empty()
	)


## ==============================================================================
## APPLIQUER LA CONFIGURATION À LA PARTIE
## ==============================================================================

## Le geste d'un « nouveau jeu » : le système, le mode de montée, les dossiers de définitions et le
## roster de départ. Les dossiers sont retenus par DefinitionsPersonnage, qui relit aussitôt, donc le
## catalogue et les écrans qui le lisent changent immédiatement.
## Le roster n'est chargé que si on le demande ET si la guilde est vide : on n'écrase jamais des
## personnages existants.
func appliquer(avec_le_roster: bool = true) -> Array[String]:
	var journal: Array[String] = []
	# Elle devient la configuration ACTIVE : la partie lit ce qu'elle annonce (le mode de montée via
	# DefinitionsPersonnage.get_mode_montee, qui passe par `get_active()`).
	active = self
	GameState.systeme_de_regles = systeme_de_regles
	journal.append(Traduction.texte("CONFIGURATION_APPLIQUER_TEXT_SYSTEME") % GameConstants.get_nom_systeme(systeme_de_regles))
	journal.append(Traduction.texte("CONFIGURATION_APPLIQUER_TEXT_MONTEE_NIVEAU") % GameConstants.get_nom_mode_montee(mode_montee))
	journal.append(Traduction.texte("CONFIGURATION_APPLIQUER_TEXT_REPOS") % GameConstants.get_nom_repos_type(repos_type))
	journal.append(Traduction.texte("CONFIGURATION_APPLIQUER_TEXT_CREATION_JET") % [
		GameConstants.get_nom_methode_caracteristiques(methode_caracteristiques),
		jet_caracteristiques
	])

	DefinitionsPersonnage.definir_dossiers_du_jeu(dossier_classes, dossier_races)
	journal.append_array(_journal_des_dossiers())

	if avec_le_roster and GameState.guilde_personnages.is_empty():
		var roster := get_roster()
		var charges := GameState.charger_guilde_initiale(roster)
		journal.append(Traduction.texte("CONFIGURATION_APPLIQUER_TEXT_EMPTY") % [roster, charges])
	return journal


## L'écran de combat de cette configuration, selon son mode. C'est ICI que la question se tranche :
## `GameState.lancer_combat` en est le SEUL appelant (donjon, carte du monde, mise au point).
func ecran_de_combat() -> String:
	return GameConstants.ecran_de_combat(mode_effectif())


## Le mode de cette configuration, résolu : celui qu'elle NOMME, ou celui que son ancien drapeau
## classique/tactique implique quand elle ne dit rien (voir `mode_de_combat` et `combat_sur_le_plateau`).
## C'est sa propre déclaration qui parle, pas la constante du projet : une configuration dont le champ
## est absent prend le défaut de la CLASSE — la constante —, mais une dont l'ancien drapeau est faux
## ouvre l'écran d'origine.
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
		lignes.append(Traduction.texte("CONFIGURATION_JOURNAL_DES_DOSSIERS_TEXT_CLASSES_PROPOSEES") % [nb, dossier_classes])
		if nb == 0:
			push_warning("Aucune classe proposée dans %s : le chemin est-il juste ?" % dossier_classes)
	if not dossier_races.is_empty():
		var nb_races := DefinitionsPersonnage.get_races_du_systeme(systeme).size()
		lignes.append(Traduction.texte("CONFIGURATION_JOURNAL_DES_DOSSIERS_TEXT_RACES_PROPOSEES") % [nb_races, dossier_races])
		if nb_races == 0:
			push_warning("Aucune race proposée dans %s : le chemin est-il juste ?" % dossier_races)
	return lignes
