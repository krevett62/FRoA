extends Node

const MAX_MEMBRES_PAR_EQUIPE: int = 6
# L'or du départ vit avec les autres réglages de partie : GameConstants.OR_DEPART.

# --- MULTI-SLOTS DE SAUVEGARDE ---
const DOSSIER_SAUVEGARDES_DEFAUT: String = "user://sauvegardes"
const NB_SLOTS: int = 9
const SLOT_AUCUN: int = 0
# Longueur maximale d'un nom de sauvegarde (partagée avec l'interface)
const LONGUEUR_NOM_MAX: int = 24
# Tous les personnages recrutés/créés dans la guilde (disponibles ou déjà dans une équipe)
var guilde_personnages: Array[FicheEntite] = []
# Toutes les équipes existantes
var equipes: Array[PartyData] = []
# Référence directe vers l'équipe actuellement jouée
var equipe_active: PartyData = null
var gold: int = GameConstants.OR_DEPART

## ⭐⭐⭐ LES TROIS RESSOURCES DE LA PARTIE (demande de l'auteur, 6 déc. 2026) : les ressources de camp, le
## matériel de bricolage et les composantes de sort. Elles se comptent comme l'or, se sauvegardent comme
## lui, et s'affichent dans le bandeau des écrans (`get_texte_ressources`).
## ⚠️ Les CLÉS sont celles de `GameConstants.RESSOURCES` — jamais écrites à la main ailleurs que par les
## constantes `RESSOURCE_*`.
var ressources: Dictionary = {}


## Ce que la guilde possède d'une ressource. Une clé absente vaut 0 : une vieille sauvegarde, ou une
## ressource qu'on aurait oublié de remplir, ne doit pas faire échouer un écran.
func get_ressource(cle: String) -> int:
	return int(ressources.get(cle, 0))


## Ajoute des ressources (négatif pour en retirer), sans jamais descendre sous zéro.
func ajouter_ressource(cle: String, nombre: int) -> void:
	ressources[cle] = maxi(0, get_ressource(cle) + nombre)


## Y a-t-il de quoi payer ? C'est LA question à poser avant toute dépense.
func peut_payer_ressource(cle: String, nombre: int) -> bool:
	return get_ressource(cle) >= nombre


## Remet les ressources de départ (voir GameConstants.get_ressources_depart, qui lit le « depart » de
## CHAQUE ressource) : au début d'une partie, et comme filet pour une sauvegarde qui n'en porterait aucune.
func reinitialiser_les_ressources() -> void:
	ressources = GameConstants.get_ressources_depart()


## Le BANDEAU : « Camp 5 · Bricolage 2 · Composantes 7 ». Un seul texte pour tous les écrans, afin qu'ils
## disent tous la même chose.
func get_texte_ressources() -> String:
	var morceaux := PackedStringArray()
	for cle in GameConstants.RESSOURCES:
		morceaux.append("%s %d" % [GameConstants.RESSOURCES[cle]["court"], get_ressource(cle)])
	return " · ".join(morceaux)


## ⭐⭐⭐ LE BANDEAU COMPLET DES ÉCRANS (demande de l'auteur : « ajout d'un décompte de ressources en bandeau
## pour la partie, un peu comme l'or ») : l'or PUIS les ressources, sur une seule ligne. Tous les écrans
## l'appellent — hub, auberge, temple, marché, journal de la route — pour qu'il n'y ait qu'une façon de le
## dire (l'or seul reste `gold`, les ressources `get_ressource`).
## ⭐⭐⭐ « Or de l'équipe » ET NON « Or » (demande de l'auteur, 8 déc. 2026 : « sur les autres écrans peut
## être le rendre plus lisible en précisant or de l'équipe, surtout chez le marchand vu que celui-ci peut
## avoir son or également ! »).
## ⚠️⚠️ CETTE PHRASE EST PARTAGÉE — c'est tout l'intérêt de l'avoir ici : l'écran principal, l'auberge, le
## temple, le marché et le journal de la route la lisent. La préciser une fois la précise partout, et un
## écran qui voudra dire autre chose devra le faire exprès.
## ⭐ L'or est CELUI DE LA PARTIE (`gold`) : les personnages portent bien un `or` à eux (`FicheEntite.or`,
## hérité de Wizardry), mais il n'est plus affiché ni géré écran par écran — l'auteur a tranché (« c'est
## fastidieux pour pas grand chose… au final on transfert toujours tout son or sur le même personnage »).
## ⚠️ Le champ reste sur les fiches : il ne sert plus, mais il n'a pas été retiré.
func get_texte_bourse() -> String:
	return "Or de l'équipe : %d po    •    %s" % [gold, get_texte_ressources()]


## ⭐⭐⭐ LA LIGNE DE L'ÉQUIPE ACTIVE — « Équipe active : Les Routiers (4 membres) ». Une seule façon de le dire
## dans ce jeu : le hub (son panneau d'informations) et la CARTE DU MONDE la lisent (24 déc. 2026, demande de
## l'auteur : « je veux le même panneau qui est déjà affiché au townhub »). Deux formulations écrites chacune
## de son côté finissent toujours par diverger — celle-ci est la même pour les deux écrans, comme la bourse.
##
## ⚠️ VIDE QUAND IL N'Y A PAS D'ÉQUIPE — et c'est voulu : le hub, qui est le poste de commandement, écrit alors
## sa propre phrase (« Aucune équipe active sélectionnée ») ; la carte du monde, elle, cache son panneau. Un
## lecteur qui rendrait son propre cas « personne » obligerait chaque écran à en découdre avec lui.
func get_texte_equipe_active() -> String:
	if equipe_active == null or equipe_active.membres.is_empty():
		return ""
	return "Équipe active : %s (%d membres)" % [equipe_active.nom_equipe, equipe_active.membres.size()]


## ---- LES COMPOSANTES DE SORT : le verrou des sorts trop puissants (demande de l'auteur) -------------
## ⭐⭐⭐ UN SORT PEUT EXIGER DES COMPOSANTES (`FicheCapacite.cout_composantes`) : il faut en avoir autant
## en réserve pour le lancer, et elles sont consommées au lancement. La vérification ET la dépense passent
## par ici — c'est `FicheEntite.peut_lancer` qui pose la question, `payer_cout` qui paie.

## Ce qu'un sort exige en composantes (0 par défaut : la plupart des sorts n'en veulent pas).
func get_cout_en_composantes(cap: FicheCapacite) -> int:
	return 0 if cap == null else maxi(0, cap.cout_composantes)


func peut_lancer_les_composantes(cap: FicheCapacite) -> bool:
	return peut_payer_ressource(GameConstants.RESSOURCE_COMPOSANTES, get_cout_en_composantes(cap))


func payer_les_composantes(cap: FicheCapacite) -> bool:
	var cout := get_cout_en_composantes(cap)
	if not peut_payer_ressource(GameConstants.RESSOURCE_COMPOSANTES, cout):
		return false
	ajouter_ressource(GameConstants.RESSOURCE_COMPOSANTES, -cout)
	return true
# Coffre / Inventaire commun de la guilde au Hub
var inventaire_guilde: Array[FicheItem] = []
# Exploration du donjon
var coffres_ouverts: Array[String] = []
var boss_vaincus: Array[String] = []
var cases_explorees: Array[String] = []
## Pièges de case déjà déclenchés (même format) : un piège ne repique pas.
var pieges_declenches: Array[String] = []
## ⭐⭐⭐ CE QUE LA PARTIE SAIT DES CRÉATURES (demande de l'auteur, 8 déc. 2026) : `identifiant de la
## créature → rang de connaissance atteint` (1 à 4). ⚠️ C'est une donnée de PARTIE, et elle part donc dans
## la sauvegarde — voir `SaveData.bestiaire`, qui la décrit. Elle se lit et s'écrit par `Identification`
## (`get_rang_connu`, `noter_la_connaissance`) : personne d'autre ne touche à ce dictionnaire.
var bestiaire: Dictionary = {}
## ⭐⭐⭐ LES QUÊTES DE LA PARTIE (10 déc. 2026) : `identifiant de la quête → { statut, progres,
## heure_limite }`. C'est une donnée de PARTIE, comme le bestiaire juste au-dessus — le progrès ne se
## divise pas entre les équipes (décision de l'auteur : « les équipes sont indépendantes mais appartiennent
## à la même partie/guilde »).
##   • `statut`       — une valeur de `GameConstants.EtatQuete` ; l'ABSENCE de la quête veut dire « jamais
##                      prise », donc disponible au tableau ;
##   • `progres`      — un compteur par objectif, dans l'ordre de `FicheQuete.objectifs` (un objectif
##                      ajouté depuis à la fiche lit zéro au lieu de planter) ;
##   • `heure_limite` — les MINUTES de jeu (`TempsJeu.get_minutes_totales`) au-delà desquelles la quête
##                      échoue ; 0.0 = aucune limite.
## ⚠️ TOUT PASSE PAR `Quetes` (`accepter`, `signaler`, `remettre`…) : personne d'autre n'écrit ici, comme
## pour le bestiaire et `Identification`.
var quetes: Dictionary = {}
## ⭐⭐ CE QUE LES QUÊTES ONT RACONTÉ, DANS L'ORDRE (voir `Quetes._noter`) : le journal des quêtes —
## « Objectif accompli », « Quête prête à être rendue », « Quête échouée ». Il est rempli par le GUICHET
## lui-même, jamais par l'écran qui a provoqué le fait : un guichet n'a donc rien à en faire, et l'écran du
## journal n'a qu'à le lire. ⚠️ Une donnée de PARTIE, comme le progrès : il part avec la sauvegarde.
var journal_des_quetes: Array[String] = []
## ⭐⭐ QUAND ON A TENTÉ D'IDENTIFIER CHAQUE OBJET (demande de l'auteur, 8 déc. 2026 : « on ne peut tenter
## qu'une identification (sur un même objet) toutes les 24h »). Un dictionnaire
## `clé de l'objet → minutes totales de la dernière tentative`, les minutes venant de
## `TempsJeu.get_minutes_totales()` — le même repère que les autels et les réassorts de boutique.
## ⚠️ La clé est le FICHIER de l'objet (son modèle), pas l'exemplaire : deux potions identiques se
## reconnaissent ensemble, exactement comme deux gobelins du même `.tres` partagent le savoir de leur
## espèce (voir Identification).
var tentatives_identification: Dictionary = {}
## Choses cachées déjà RÉVÉLÉES par une inspection (même format) : pièges repérés, passages
## secrets trouvés. Un piège révélé ne se déclenche plus (on l'enjambe), un passage révélé se
## traverse (voir Fouille et dungeon.gd).
var cases_revelees: Array[String] = []
## Pièges DÉSAMORCÉS (même format) : le mécanisme est mort, la case est sûre pour de bon et la
## carte peut le dire. Voir Engine/combat/piege.gd (desamorcer) et dungeon.gd (l'action).
var pieges_desamorces: Array[String] = []
## Serrures OUVERTES (même format) : portes crochetées, coffres forcés. Une porte crochetée ne
## se reverrouille pas — c'est ce qui rend le crochetage utile. Voir Engine/combat/serrure.gd.
var serrures_ouvertes: Array[String] = []
## Butins CACHÉS déjà trouvés (même format) : le double fond d'un coffre, la bourse sous l'autel —
## une cache ne se trouve qu'une fois. Voir FichePlaceable.dd_fouille et Fouille.chercher_butin_cache.
var butins_caches_trouves: Array[String] = []
## L'HEURE DU DERNIER USAGE d'un placeable (même format → minutes de jeu). C'est ce qui BORNE les
## autels : ceux qu'on ne peut activer qu'une fois (`FichePlaceable.usage_unique`) et ceux qu'il faut
## laisser reposer (`usage_delai_minutes`). Une clé absente veut dire « jamais activé » — voir
## `Usage.JAMAIS_UTILISE` et `Usage.est_disponible`.
##
## ⭐ FORME : `{ String: float }`
##    • CLÉ — la clé de case du placeable (« id_etage:x,y », le format de `_cle_de_case`).
##    • VALEUR — l'heure du dernier usage, un float EN MINUTES DE JEU (`get_minutes_de_jeu`).
var usages_placeables: Dictionary = {}
## ⭐⭐ L'USAGE DES POINTS D'INTÉRÊT (les lieux de type SITE) — même forme et même intention que celui des
## placeables juste au-dessus, et c'est VOULU : un lieu qui ne sert qu'une fois est exactement un autel qui
## ne se prie qu'une fois. Voir FicheSite.usage_unique / usage_delai_minutes, la règle dans `PointInteret`,
## et `get_dernier_usage_du_site` ci-dessous.
var usages_sites: Dictionary = {}
## ⭐⭐⭐ LES LIEUX QUE LA PARTIE A ÉTEINTS — les identifiants des points d'intérêt dont l'ÉPREUVE a échoué avec
## `echec_desactive_le_site` (voir FicheSite, et PointInteret.desactiver). Le DRAPEAU est sur la fiche, l'ÉTAT
## est ici : une fiche est une donnée, et « on a raté là-bas » est une histoire de partie. Comme les usages, il
## part avec la sauvegarde (`SaveData.sites_desactives`).
var sites_desactives: Dictionary = {}
## ⭐⭐⭐ LE BUTIN QUI ATTEND SON COMBAT — décision de l'auteur, 7 déc. 2026 : « je trouve plus logique
## d'avoir le combat avant le butin ». Quand un point d'intérêt offre À LA FOIS un combat et un gain, le gain
## est mis de côté : l'identifiant du lieu est écrit ici, et ce qu'il donne sera versé au RETOUR SUR LA CARTE
## si le combat est GAGNÉ (voir worldmap._livrer_le_butin_attendu).
## ⚠️ C'EST UNE DONNÉE DE PARTIE, et il faut qu'elle le soit : le combat change de SCÈNE (la carte est
## détruite et reconstruite), et le joueur peut sauvegarder depuis l'écran de victoire. Un champ d'écran
## aurait perdu le butin dans les deux cas.
var butin_en_attente: String = ""
## ⭐⭐⭐ LE RÉSULTAT DU DERNIER COMBAT — et lui seul décide si le butin en attente se ramasse.
## `GameState.lancer_combat` le remet à FAUX à chaque départ (un combat qui commence n'est pas gagné), et la
## scène de combat le lève à VRAI sur sa branche de victoire. La fuite et la défaite le laissent donc faux :
## le lieu attend encore son épreuve, et rien n'est consommé.
var dernier_combat_gagne: bool = false
## ⭐⭐⭐ LES ENTRÉES DE DONJON DÉJÀ TROUVÉES (« les points E ») — une donnée de PARTIE, pas d'équipe : voir
## `EntreesDonjon` pour la règle et la forme, et `SaveData.entrees_debloquees` pour la sauvegarde.
var entrees_debloquees: Dictionary = {}
# LIEU où se trouve le joueur : une ville, un donjon, un point d'intérêt (voir FicheSite,
# DefinitionsSites). Les écrans s'en servent pour n'offrir que ce que le lieu propose.
var site_actuel: FicheSite = null
# RÉGION dans lequel on se déplace : sa carte, son échelle et ses événements de voyage
# (voir FicheRegion, DefinitionsRegions, Voyage).
var region: FicheRegion = null
# La VILLE DE LA GUILDE : le hub y est toujours (voir get_ville_guilde). Vide = site de départ.
var ville_guilde_id: String = ""
# L'HORLOGE : le jour et l'heure (voir TempsJeu). C'est elle qui donne leur sens aux temps
# de voyage, aux capacités journalières et au danger des routes la nuit.
var temps: TempsJeu = TempsJeu.new()
# CE QUE LE TEMPS QUI PASSE A DÉFAIT : les états posés en HEURES qui viennent de s'éteindre
# (la bénédiction d'un temple, voir FicheEntite.avancer_le_temps). Vidé à chaque avancée de
# l'horloge : les écrans qui savent raconter — le voyage, la nuit à l'auberge — peuvent le lire.
var journal_du_temps: Array[String] = []

# Slot dans lequel la partie en cours est sauvegardée automatiquement (0 = aucune)
## LE SYSTÈME DE RÈGLES DE LA PARTIE (d20 ou d100). Un jeu n'en utilise qu'un — ce sont deux jeux
## dans un moteur hybride — mais il vit ICI et non dans une constante : ainsi il se sauvegarde, et
## un jeu en d100 n'a pas à subir le réglage d'un autre. Tout ce qui juge un jet (donjon, combat,
## fiche d'entité, création de personnage) lit CE champ, jamais la constante.
##
## La valeur par défaut est celle du code (`GameConstants.SYSTEME_DE_REGLES`) : c'est la ligne
## qu'un projet en d100 change, une fois pour toutes. L'arène de debug, elle, l'écrit pour ses
## essais — d'où l'importance qu'elle soit sauvegardée : une partie existante garde la sienne.
var systeme_de_regles: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES

var slot_actuel: int = SLOT_AUCUN
# Nom de la sauvegarde en cours (recopié dans le fichier à chaque sauvegarde)
var nom_sauvegarde_actuelle: String = ""
## ⭐⭐⭐ LE MODE DE SAUVEGARDE DE LA PARTIE EN COURS (voir GameConstants.ModeSauvegarde). Il vient de la
## SAUVEGARDE, jamais des options : une partie commencée garde le sien pour toujours. C'est lui qui décide
## où écrit `sauvegarder_partie` — l'autosave en mode manuel, le slot du joueur en hardcore (voir
## `sauvegarder_manuellement` pour le geste du joueur, qui écrit dans le slot dans les deux cas).
var mode_sauvegarde: GameConstants.ModeSauvegarde = GameConstants.ModeSauvegarde.HARDCORE
# Dossier des sauvegardes : modifiable pour isoler les tests
var dossier_sauvegardes: String = DOSSIER_SAUVEGARDES_DEFAUT
# Scène dans laquelle la partie a été sauvegardée (permet de reprendre au bon endroit)
var scene_sauvegardee: String = ""

# Données temporaires transmises au lancement de la scène de combat
# ⭐ FORME (une entrée par groupe de créatures) :
#    `{ "fiche": FicheEntite, "quantite": int, "distance": GameConstants.Distance }`
#    — c'est exactement ce que rend `TableDonjon.tirer_rencontre()`, et ce que lit l'écran de combats.
var rencontre_en_cours: Array[Dictionary] = []
## ⭐⭐⭐ LA MISSION EN COURS (21 déc. 2026) : elle apporte sa carte, ses deux camps et son objectif à l'écran du
## plateau (voir `FicheMission` et `GameConstants.ModeDeCombat.STRATEGIQUE`). Nulle = aucune mission, et c'est le cas de
## tout le jeu d'aujourd'hui.
##
## ⚠️⚠️ ELLE VIT AVEC LES DONNÉES TEMPORAIRES, JAMAIS DANS LA SAUVEGARDE : une mission se lance, se joue, et ne
## laisse rien derrière elle — exactement comme la rencontre ci-dessus. Ce qui reste de la partie (les personnages,
## leur équipement, leur niveau), c'est la troupe, et elle seule.
var mission_en_cours: FicheMission = null
var attaque_surprise_enabled: bool = true
var fuite_enabled: bool = true
var scene_retour_combat: String = "" # À adapter selon ta scène de donjon
var scene_background_combat: String = "" # À adapter selon ta scène de donjon
var table_donjon_active: TableDonjon = null
var fond_combat_texture: Texture2D = null
## Fonds de secours du niveau en cours (FicheNiveau.battle_backgrounds) : le DONJON les pose
## avant de lancer le combat. Ils servent quand la capture d'écran n'a rien donné — la scène
## qui part au combat a normalement déjà photographié son décor.
var fonds_combat_niveau: Array[Texture2D] = []

## ⭐ LE DÉCOR DU DONJON, TRANSMIS AU LIEU D'ÊTRE PHOTOGRAPHIÉ. L'étage, la case et l'orientation de
## l'équipe au moment du combat : la scène de combat instancie une VueCouloir et lui donne ces trois
## valeurs, si bien qu'elle redessine le couloir ELLE-MÊME, à la taille de son écran. C'est le même
## dessin, les mêmes textures et les mêmes coordonnées, à une échelle plus large : la capture étroite
## du panneau du donjon (≈ 1240 px de large) laissait les monstres à l'étroit entre les murs.
var etage_combat: DonjonEtage = null
var pos_combat: Vector2i = Vector2i.ZERO
var dir_combat: int = 0

func _ready() -> void:
	_assurer_dossier_sauvegardes()
	appliquer_la_configuration_par_defaut()


## ⭐ LE JEU QU'ON JOUE : la configuration rangée sous ce chemin est lue au DÉMARRAGE, et rien d'autre
## ne se charge tout seul. Changer de jeu, c'est donc renommer un .tres (ou en écrire un autre et le
## nommer ici) — voir Resources/Configuration.
const CONFIGURATION_DEFAUT: String = "res://Resources/Configuration/defaut.tres"


## Applique la configuration de `CONFIGURATION_DEFAUT` : le système, le mode de montée, les dossiers de
## classes et de races. Un fichier ABSENT n'est pas une erreur — le jeu tourne alors sur les défauts
## du code (voir ConfigurationPartie.defaut()), et le journal le dit.
##
## ⚠️ Sans le ROSTER (`appliquer(false)`) : c'est « nouvelle partie » qui garnit la guilde, par
## `charger_guilde_initiale()`, et lui seul sait si l'on crée une partie ou si l'on charge la sienne.
## Le charger ici écraserait la guilde d'une partie qu'on vient de reprendre.
func appliquer_la_configuration_par_defaut() -> void:
	if not ResourceLoader.exists(CONFIGURATION_DEFAUT):
		print("Configuration : aucune (%s absent) — les défauts du code s'appliquent." % CONFIGURATION_DEFAUT)
		return
	var config := ConfigurationPartie.charger(CONFIGURATION_DEFAUT)
	if config == null:
		return
	print("Configuration « %s » chargée :" % config.nom_du_jeu)
	for ligne in config.appliquer(false):
		print("  ", ligne)

	# ⭐⭐⭐ ET SI LA CONFIGURATION NE DONNE RIEN, LE JEU LE DIT ET S'ARRÊTE (16 déc. 2026, décision de l'auteur :
	# « La config contient les dossiers de classe et race à lire. Si ces dossiers sont vides c'est évidemment une
	# erreur de l'auteur, pas de repli en code : on affiche une erreur et on quitte c'est tout »).
	# ⚠️⚠️ AVANT, UN REPLI PRENAIT LE RELAIS EN SILENCE — les dossiers du moteur, puis les définitions fabriquées par
	# le code — si bien qu'une configuration incomplète « marchait quand même » : on ne voyait donc jamais qu'elle
	# était incomplète, et une ressource qu'on croyait lue ne l'était pas.
	# ⭐ LE CONTRÔLE EST ICI, À L'OUVERTURE, ET PAS DANS LE MOTEUR : un essai qui éprouve exprès une configuration
	# fausse doit pouvoir le faire sans mourir — il perdrait son rapport (voir DefinitionsPersonnage).
	var erreur_de_configuration := DefinitionsPersonnage.verifier_la_configuration()
	if not erreur_de_configuration.is_empty():
		printerr("")
		printerr("================================================================")
		printerr("  CONFIGURATION IMPOSSIBLE À JOUER — LE JEU S'ARRÊTE")
		printerr("  %s" % erreur_de_configuration)
		printerr("  À corriger dans la configuration de la partie :")
		printerr("    dossier_classes = %s" % ConfigurationPartie.get_active().dossier_classes)
		printerr("    dossier_races   = %s" % ConfigurationPartie.get_active().dossier_races)
		printerr("================================================================")
		get_tree().quit(1)
		return

## Les rosters de départ, un par système. Les dossiers d'essai (« d20 », « d100 ») NE sont pas
## chargés au démarrage : ils ne servent qu'à l'arène de mise au point, qui passe son dossier.
const DOSSIER_CHARACTERS: String = "res://Resources/Characters"
const ROSTERS_PAR_SYSTEME := {
	GameConstants.SystemeRegles.D20: "Roster_d20",
	GameConstants.SystemeRegles.D100: "Roster_d100",
}


# Charge les personnages de base dans la guilde. `dossier` peut être :
#   • vide          : le roster de la CONFIGURATION de la partie (voir ConfigurationPartie.
#                     roster_de_depart), qui retombe sur celui du système (Roster_d20 / Roster_d100) ;
#   • un CHEMIN     : « res://Resources/Characters/mon_roster » ou « user://essai/roster », pris tel
#                     quel — un jeu range son roster où il veut, et un test se fabrique le sien ;
#   • un nom seul   : relatif à Resources/Characters (c'est la convention du moteur, et celle de
#                     l'arène de debug, qui passe « d20 » et « d100 »).
# Les fichiers sont lus dans CE dossier seulement — un sous-dossier n'est JAMAIS fouillé, sans
# quoi les dossiers d'essai se retrouveraient dans la partie. On s'arrête à MAX_CHARACTERS.
# Rend le nombre de personnages chargés.
func charger_guilde_initiale(dossier: String = "") -> int:
	if dossier.is_empty():
		dossier = ConfigurationPartie.get_active().get_roster()
	# ⚠️ UN CHEMIN COMPLET EST PRIS TEL QUEL — « res:// » comme « user:// » : c'est ainsi qu'un test
	# se fabrique son propre roster (voir Tests/test_configuration_partie.gd), et un jeu peut ranger
	# le sien là où il veut. Seul un NOM SEUL est relatif à Resources/Characters.
	var racine := dossier
	if not dossier.begins_with("res://") and not dossier.begins_with("user://"):
		racine = DOSSIER_CHARACTERS if dossier.is_empty() else "%s/%s" % [DOSSIER_CHARACTERS, dossier]
	if not DirAccess.dir_exists_absolute(racine):
		push_warning("Roster introuvable : %s (aucun personnage chargé)" % racine)
		return 0

	var charges := 0
	for chemin in FileUtils.get_files_in_dir(racine, ["tres"]):
		if guilde_personnages.size() >= GameConstants.MAX_CHARACTERS:
			break
		var fiche: FicheEntite = load(chemin)
		if fiche == null:
			continue
		# Toujours dupliquer pour que chaque personnage ait ses propres PV/stats en mémoire
		var perso: FicheEntite = fiche.duplicate(true)
		# Et ses propres exemplaires d'objets : le .tres d'un objet est un modèle partagé
		perso.rendre_objets_uniques()
		# ⭐⭐ ET LE NIVEAU DE DÉPART (debug, voir GameConstants.NIVEAU_DEPART) : à 1, le défaut,
		# l'appel ne fait STRICTEMENT rien. Au-delà, la fiche est hissée ici même — au chargement du
		# ROSTER, jamais sur une sauvegarde rouverte (voir FicheEntite.appliquer_le_niveau_de_depart).
		perso.appliquer_le_niveau_de_depart()
		# ⭐⭐⭐ CE QU'UN PERSONNAGE DE ROSTER REÇOIT EN ARRIVANT (auteur, 9 déc. 2026) : ses PV pleins —
		# « il manque toujours des pv aux personnages au début de la partie » — ET la règle de
		# préparation de sa CLASSE. Un `.tres` ne peut pas les porter lui-même : ce qui s'ajoute à la
		# LECTURE (la part de Constitution, le bonus de PV de la race) n'y est pas écrit, et ce que la
		# classe dit aujourd'hui peut avoir changé depuis l'instant de l'import (voir
		# FicheEntite.arriver_du_roster, qui est le SEUL endroit de ce rattrapage).
		# ⚠️ APRÈS la hissée, et c'est voulu : un roster qui part plus haut (NIVEAU_DEPART) doit arriver
		# plein, lui aussi.
		perso.arriver_du_roster()
		guilde_personnages.append(perso)
		charges += 1
	return charges


## --- GESTION DES ÉQUIPES ---

func creer_equipe(nom: String) -> PartyData:
	var nouvelle_equipe := PartyData.new()
	nouvelle_equipe.nom_equipe = nom
	nouvelle_equipe.statut = PartyData.Status.AUBERGE
	equipes.append(nouvelle_equipe)
	return nouvelle_equipe


# LE SYSTÈME DE RÈGLES DE LA PARTIE : c'est une donnée de partie (voir le champ ci-dessus), pas
# une affaire de classe ni de membre d'équipe. Le d20 et le d100 ne se mélangent jamais dans la
# même partie : tout ce qui juge un jet — donjon, combat — passe par ici.
func get_systeme_de_regles() -> GameConstants.SystemeRegles:
	return systeme_de_regles


## Le système de règles de la partie, prêt à l'emploi (voir get_systeme_de_regles).
##
## ⭐⭐⭐ ET LE MODE DÉCIDE AVANT LUI (21 déc. 2026) : le mode STRATÉGIQUE a le socle du d100 (mêmes dégâts, mêmes
## effets) mais ses propres règles de toucher et de critique (voir ReglesStrategiques), donc `mode_de_combat()`
## part avec le système. Un mode qui ne se prononce pas (CLASSIQUE, TACTIQUE) rend EXACTEMENT ce que cette
## fonction rendait avant.
func get_regles() -> ReglesCombat:
	return ReglesCombat.pour_systeme(systeme_de_regles, mode_de_combat())


## ⭐⭐⭐ LE MODE DE COMBAT DE LA PARTIE (21 déc. 2026) : celui de sa CONFIGURATION, résolu. C'est lui qui décide si
## les plafonds d'unités tombent (`GameConstants.les_plafonds_tombent`) et, demain, si les animations de combat se
## montrent — un écran ne réécrit donc jamais cette règle à sa façon.
##
## ⚠️⚠️ IL VIENT DE LA CONFIGURATION ACTIVE, ET C'EST VOULU : c'est elle qui porte les règles du jeu, et l'écran de
## mise au point la remplace le temps d'un essai — un essai se fait donc dans le mode qu'on met au point, et rend
## celui de la partie en partant (voir `combat_debug.gd`).
func mode_de_combat() -> int:
	var configuration := ConfigurationPartie.get_active()
	if configuration == null:
		return GameConstants.mode_de_combat_par_defaut()
	return configuration.mode_effectif()


## ⭐ L'HEURE (en minutes de jeu) du dernier usage d'un POINT D'INTÉRÊT, ou `Usage.JAMAIS_UTILISE` si l'on
## n'y a jamais touché — le pendant exact de ce que le donjon lit pour un placeable. La règle qui s'en sert
## est dans `PointInteret` ; l'état, ici, part avec la sauvegarde (`SaveData.usages_sites`).
func get_dernier_usage_du_site(site_id: String) -> float:
	return float(usages_sites.get(site_id, Usage.JAMAIS_UTILISE))


## ⭐ LE LIEU EST-IL ÉTEINT PAR UN ÉCHEC ? Voir `FicheSite.echec_desactive_le_site` — c'est la fiche qui le
## décide, et `PointInteret.desactiver` qui l'inscrit ici. Un identifiant inconnu n'est jamais éteint.
func est_site_desactive(site_id: String) -> bool:
	return bool(sites_desactives.get(site_id, false))


## ÉTEINDRE UN LIEU POUR DE BON : l'épreuve a échoué, et sa fiche a dit que cet échec-là le ferme. Le lieu RESTE
## sur la carte — « épuisé » ne veut pas dire « effacé » (voir PointInteret.get_texte_indisponible) : il
## raconte ce qui s'y est passé.
func desactiver_le_site(site_id: String) -> void:
	if site_id.strip_edges().is_empty():
		return
	sites_desactives[site_id] = true


# Sélectionner l'équipe que le joueur va contrôler (bascule l'ancienne à l'auberge)
func definir_equipe_active(equipe: PartyData) -> bool:
	if equipe.statut == PartyData.Status.EXPLORATION:
		push_warning("Impossible de sélectionner une équipe déjà en exploration !")
		return false
		
	# Si une autre équipe était active, on la remet à l'auberge
	if equipe_active != null and equipe_active != equipe:
		equipe_active.statut = PartyData.Status.AUBERGE
		
	equipe.statut = PartyData.Status.ACTIVE
	equipe_active = equipe
	return true


# Envoyer une équipe en expédition automatique / hors-champ
func envoyer_en_exploration(equipe: PartyData, destination: String) -> void:
	if equipe == equipe_active:
		equipe_active = null
	equipe.statut = PartyData.Status.EXPLORATION
	equipe.map = destination


# Faire revenir une équipe d'exploration vers l'auberge
func rappeler_a_auberge(equipe: PartyData) -> void:
	equipe.statut = PartyData.Status.AUBERGE
	equipe.map = "Taverne"


## --- LE LIEU DES ÉQUIPES ---
## Chaque équipe a SON lieu : c'est ce qui permet de gérer plusieurs équipes, l'une
## campée au donjon, l'autre en ville. `site_actuel` n'est que le lieu que l'écran
## affiche : le hub est une ville, la carte montre l'équipe que l'on joue.

# La ville de la guilde : là où l'on gère, recrute et se soigne, même quand toutes les
# équipes sont sur le terrain. À défaut, le lieu de départ de la région jouée.
func get_ville_guilde() -> FicheSite:
	var site := DefinitionsSites.get_site(ville_guilde_id)
	if site == null and region != null:
		site = region.get_site_de_depart()
	# ⚠️⚠️ ET LE CATALOGUE EN DERNIER RECOURS : la région n'est pas toujours posée (un écran qui se prépare,
	# un test qui ne s'occupe que des lieux) — et sans ce filet, le hub ne trouvait plus AUCUN lieu alors que
	# la ville de la guilde existe bel et bien. Un repli n'est pas un mensonge quand la région est muette.
	if site == null:
		site = DefinitionsSites.get_site_de_depart()
	return site


func definir_ville_guilde(site: FicheSite) -> void:
	ville_guilde_id = site.id if site != null else ""


## ⭐⭐⭐ EST-CE LA MAISON ? — le SEUL lieu où rentrer DISSOUT l'expédition (voir teleporter_equipe).
##
## ⚠️⚠️ C'EST STRICT, ET SANS AUCUN REPLI — c'est ce qui a été payé le 7 déc. 2026 : `get_ville_guilde()`
## retombe sur le LIEU DE DÉPART DE LA RÉGION quand la guilde n'est pas nommée. Entrer dans le premier lieu
## d'une région NEUVE (« Le Haut-Col », la région du nord) était donc pris pour « je rentre chez moi » :
## l'équipe était dissoute, mise à l'auberge, `equipe_active` libéré — et le joueur n'avait plus personne à
## jouer ni aucun moyen de récupérer son groupe (l'auteur : « j'ai perdu mon équipe et je ne pouvais plus
## rien faire à part quitter »).
##
## ⭐ LA RÈGLE, DITE PAR L'AUTEUR : « l'équipe active ne devrait être dissoute que quand on entre sur le
## site marqué comme "site de départ" ». Un lieu qui ne déclare pas `site_de_depart` n'est donc JAMAIS la
## maison — et quand une guilde est nommée (`ville_guilde_id`), c'est elle et personne d'autre.
##
## ⚠️ `get_ville_guilde()` garde ses replis, lui : la question « où sont les services de la guilde » n'est
## pas la même que « est-ce que je rentre chez moi ». C'est justement les confondre qui a perdu l'équipe.
func est_la_ville_guilde(site: FicheSite) -> bool:
	if site == null or not site.site_de_depart:
		return false
	return ville_guilde_id.is_empty() or site.id == ville_guilde_id


## ⭐⭐⭐ LA PORTE DU RETOUR D'UNE RÉGION : celle qui ramène dans la région que l'on vient de quitter.
##
## C'est elle que l'on cherche en arrivant, parce que c'est LÀ que l'équipe se pose : franchir une porte
## dépose l'équipe sur la porte correspondante de l'autre carte, pas dans un lieu (voir changer_de_region).
##
## ⚠️ S'il y en a plusieurs, la PREMIÈRE déclarée l'emporte : deux portes vers la même région sont deux
## chemins, et c'est la fiche qui dit lequel on prend.
func _porte_de_retour_de(region_arrivee: FicheRegion, region_quittee: FicheRegion) -> LiaisonRegion:
	if region_arrivee == null or region_quittee == null:
		return null
	for liaison in region_arrivee.liaisons:
		if liaison != null and liaison.region_cible == region_quittee.id:
			return liaison
	return null


## ⭐⭐⭐ EST-CE QUE L'ÉQUIPE SE TIENT SUR UNE PORTE ? (voir PartyData.porte_id, et changer_de_region qui l'y
## pose). Elle n'est alors à aucun lieu : aucun service ne s'ouvre, et la carte le dit.
func est_sur_une_porte(equipe: PartyData) -> bool:
	return equipe != null and not equipe.porte_id.is_empty()


## ⭐⭐⭐ LA PORTE SUR LAQUELLE SE TIENT L'ÉQUIPE, dans la région où elle est — null si elle n'y est pas (une
## porte retirée de la fiche entre deux parties, par exemple).
func get_porte_equipe(equipe: PartyData) -> LiaisonRegion:
	if equipe == null:
		return null
	return DefinitionsRegions.get_liaison(region, equipe.porte_id)


## Le lieu d'une équipe. Une équipe qui n'en a pas (sauvegarde d'avant les lieux) est
# considérée comme restée au lieu de départ de la région : rien ne casse.
# ⚠️ ON CHERCHE D'ABORD DANS LA RÉGION JOUÉE (voir FicheRegion.get_site) : c'est elle qui déclare ses lieux,
# et un lieu déclaré dans la fiche n'est pas forcément dans le catalogue global. Celui-ci reste en second,
# pour les lieux de toujours (la ville de la guilde, un donjon d'une autre région).
func get_site_equipe(equipe: PartyData) -> FicheSite:
	if equipe == null:
		return null
	var site := region.get_site(equipe.site_id) if region != null else null
	if site == null:
		site = DefinitionsSites.get_site(equipe.site_id)
	if site == null and region != null:
		site = region.get_site_de_depart()
	if site == null:
		site = DefinitionsSites.get_site_de_depart()
	return site


func definir_site_equipe(equipe: PartyData, site: FicheSite) -> void:
	if equipe == null:
		return
	equipe.site_id = site.id if site != null else ""


## ⭐⭐⭐ LE LIEU OÙ L'ON JOUE CETTE ÉQUIPE — et RIEN quand elle est sur la route (en chemin, ou arrêtée sur
## une porte qu'elle vient de franchir). C'est LA réponse à « où suis-je ? » pour tout le jeu : reprendre une
## équipe depuis le hub, charger une partie.
##
## ⚠️⚠️ ELLE EXISTE PARCE QUE L'ÉCRAN ÉCRIVAIT `site_actuel` À LA MAIN : le hub prenait
## `get_site_equipe(equipe)`, qui rend le lieu de `site_id` — c'est-à-dire le lieu QUITTÉ quand l'équipe est
## sur une porte, donc souvent une ville, parfois d'une autre région. Le joueur se retrouvait « en ville »
## avec son équipe restée sur la route, et plus rien ne la ramenait (voir scene_pour_equipe, qui dit pourtant
## la même chose : c'est bien UNE règle, et elle est ici).
func get_lieu_de_jeu(equipe: PartyData) -> FicheSite:
	if equipe == null or equipe.est_sur_la_route():
		return null
	return get_site_equipe(equipe)


# Vrai quand l'équipe est à l'intérieur d'un donjon (sinon elle campe devant l'entrée)
func est_dans_un_donjon(equipe: PartyData) -> bool:
	return equipe != null and equipe.dans_donjon


## ⭐⭐⭐ ON DÉBLOQUE UNE ENTRÉE DE DONJON EN METTANT LE PIED DESSUS — c'est tout le geste, et c'est le donjon
## qui l'appelle (voir Dungeon._noter_l_entree) : la case est de la famille « E », donc c'est une entrée.
##
## Rend VRAI si c'est une NOUVELLE : l'appelant n'annonce alors que les trouvailles, jamais la porte par
## laquelle on vient d'entrer. ⚠️ On sauvegarde dans la foulée, mais SEULEMENT quand quelque chose change :
## les entrées sont rares, et une trouvaille doit survivre à une fermeture de partie.
func debloquer_entree(etage: DonjonEtage, case: Vector2i) -> bool:
	if not EntreesDonjon.debloquer(entrees_debloquees, site_actuel, etage, case):
		return false
	sauvegarder_partie()
	return true


## Les entrées connues d'un donjon, dans l'ordre où on les a trouvées (voir EntreesDonjon). Vide pour un
## site qui n'est pas un donjon, ou pour un donjon où l'on n'a encore rien foulé.
func get_entrees_du_donjon(site: FicheSite) -> Array[Dictionary]:
	return EntreesDonjon.du_donjon(entrees_debloquees, site)


# GARE une équipe sur place : elle reste où elle est, et le joueur retrouve le hub pour
# recruter ou gérer une autre équipe. C'est le geste de « Retour au hub ».
func parker_equipe(equipe: PartyData) -> void:
	if equipe == null:
		return
	if equipe == equipe_active:
		equipe_active = null
	equipe.statut = PartyData.Status.EXPLORATION


# REPRENDRE une équipe garée : elle redevient celle que l'on joue, là où elle était.
# (definir_equipe_active refuse volontairement une équipe en exploration : ici, c'est
# justement ce qu'on veut faire, on ne passe donc pas par elle.)
func reprendre_equipe(equipe: PartyData) -> bool:
	if equipe == null or equipe.membres.is_empty():
		return false
	if equipe_active != null and equipe_active != equipe:
		equipe_active.statut = PartyData.Status.AUBERGE
	equipe.statut = PartyData.Status.ACTIVE
	equipe_active = equipe
	return true


## ⭐⭐⭐ SORTIR DU DONJON POUR PRENDRE LA ROUTE — l'autre sortie, celle qui ne gare personne.
##
## L'auteur, sur le trou laissé par « Retourner au Hub » : sortir d'un donjon pour repartir en voyage
## n'avait plus de chemin direct — le hub garait l'équipe (plus personne à jouer), et reprendre une
## équipe la ramenait dans le donjon. Sa réponse : « quand tu arrives au niveau de la case "Entrée" d'un
## donjon et que tu cliques sur "retour au hub" renvoie un choix entre [retour au hub] ou [sortir l'équipe
## du donjon] […] le choix sortir du donjon place l'équipe active sur la carte du monde au niveau du
## donjon (et envoie sur la carte du monde donc...) ».
##
## ⭐ LA DIFFÉRENCE AVEC `parker_equipe`, ET C'EST TOUTE LA QUESTION : ici l'équipe RESTE CELLE QUE L'ON
## JOUE (statut ACTIVE, `equipe_active` inchangé), simplement DEHORS — devant l'entrée, sur la carte. De
## là elle peut prendre la route, redescendre (voir Worldmap.peut_entrer_dans_le_donjon) ou rentrer au
## hub. Là-bas, elle est garée sur place et le hub redevient libre.
##
## Rend l'écran à ouvrir (la carte), ou `""` s'il n'y a personne à faire sortir : comme
## `partir_en_exploration` et `teleporter_equipe`, l'appelant ne change alors pas de scène.
func sortir_sur_la_carte() -> String:
	if equipe_active == null or equipe_active.membres.is_empty():
		return ""
	var donjon: FicheSite = site_actuel
	if donjon == null:
		donjon = get_site_equipe(equipe_active)
	# On est DEVANT le donjon, pas dedans : c'est la sortie, pas l'entrée (voir Dungeon.sortir_du_donjon,
	# dont ceci est le pendant — mêmes lignes, sauf le parking).
	equipe_active.dans_donjon = false
	equipe_active.statut = PartyData.Status.ACTIVE
	definir_site_equipe(equipe_active, donjon)
	site_actuel = donjon
	sauvegarder_partie()
	return GameConstants.WORLDMAP


## --- LES SERVICES DE LA VILLE ---
## ⭐⭐ C'est l'ÉQUIPE qui y a droit, pas l'écran où l'on se trouve. Le hub EST une ville : il affiche
## donc la ville de la guilde même quand l'équipe que l'on joue campe devant un donjon. Sans cette
## question, cette équipe aurait l'auberge, le temple et le coffre de la ville depuis la route.

## Vrai quand l'équipe que l'on joue est RENTRÉE EN VILLE : elle existe, elle n'est pas dans un donjon,
## et son lieu est une ville. C'est ce que demandent le coffre, l'auberge, le temple et l'entraînement
## (l'auteur : « les personnages d'une équipe en exploration ne peuvent pas bénéficier des options de
## la ville »). ⚠️ La TAVERNE et le MARCHAND n'en dépendent pas : on réorganise ses équipes et on vend
## depuis n'importe où — la vente passe par le coffre de l'équipe, elle n'a pas besoin de garde-fou.
func equipe_active_est_en_ville() -> bool:
	if equipe_active == null or equipe_active.membres.is_empty():
		return false
	if equipe_active.dans_donjon:
		return false
	# ⭐⭐ ET LA ROUTE N'EST PAS LA VILLE : une équipe en chemin porte encore le lieu qu'elle a quitté, si
	# bien qu'en reprenant une équipe en route — ou en rechargeant une partie où elle y était — elle avait
	# le lit, le temple et le coffre de la ville depuis le chemin. Le trajet se lit sur l'ÉQUIPE (PartyData :
	# `voyage_arrivee`), pas sur son lieu, qui n'est pas encore arrivé.
	if equipe_active.est_en_chemin():
		return false
	var site := get_site_equipe(equipe_active)
	return site != null and site.est_une_ville()


## --- QUI EST À L'AUBERGE ---
## ⭐⭐ LES SERVICES DE LA VILLE, VUS DE L'AUTRE BOUT : ce n'est pas la PORTE qui décide qui a droit à
## l'auberge, au temple et à l'entraînement, c'est L'ENDROIT OÙ SE TROUVE LE PERSONNAGE. L'auteur :
## « il faut juste limiter la liste des membres affichés à ceux qui sont à l'auberge + ceux de
## l'équipe active si elle est présente en ville ».
##
## Un personnage est donc à l'auberge quand :
##   • il n'est dans AUCUNE équipe (il attend à la guilde — c'est le cas des recrues et des revenants),
##   • ou son équipe est À L'AU BERGE (statut AUBERGE),
##   • ou il est dans l'ÉQUIPE ACTIVE et que celle-ci est bien RENTRÉE EN VILLE (voir
##     equipe_active_est_en_ville) : elle est ACTIVE, pas AUBERGE, et sans ce cas l'équipe que l'on
##     joue n'aurait jamais droit à rien, même en rentrant chez elle.
##
## ⚠️ Une équipe GARÉE (EXPLORATION) n'y est pas, MÊME si elle campe devant la porte de la ville :
## c'est tout l'intérêt — on ne dort pas, on ne se soigne pas et on ne s'entraîne pas sur la route.
## ⚠️ Et une équipe qui ferme ses listes n'empêche RIEN : on peut toujours ENGAGER une recrue au
## centre d'entraînement, même si toute la guilde est décimée au fond d'un donjon.
func equipe_est_a_l_auberge(equipe: PartyData) -> bool:
	if equipe == null:
		return false
	# ⚠️ ÊTRE SOUS TERRE, CE N'EST PAS ÊTRE À L'AU BERGE, quel que soit le statut : c'est ce qui
	# empêche une équipe posée dans un donjon (par le menu de debug, par exemple) d'avoir droit au lit,
	# au temple et au coffre de la ville.
	if equipe.dans_donjon:
		return false
	if equipe.statut == PartyData.Status.AUBERGE:
		# ⚠️ ET LE LIEU DOIT ÊTRE UNE VILLE : une équipe d'auberge garée devant un donjon (le menu de
		# debug sait en poser une) n'a pas le lit de la ville. Dans le jeu normal, une équipe AUBERGE
		# est toujours rentrée chez elle — la règle ne change donc rien pour elle.
		var site := get_site_equipe(equipe)
		return site != null and site.est_une_ville()
	return equipe == equipe_active and equipe_active_est_en_ville()


## Le même verdict, pour un personnage : on cherche à quelle équipe il appartient (s'il n'en a
## aucune, il est à la guilde — une recrue, ou quelqu'un que l'on vient de « renvoyer » d'une équipe).
func personnage_est_a_l_auberge(perso: FicheEntite) -> bool:
	if perso == null:
		return false
	for equipe in equipes:
		if perso in equipe.membres:
			return equipe_est_a_l_auberge(equipe)
	return true


## ⭐⭐⭐ ON NE RENVOIE PERSONNE À LA GUILDE DEPUIS UN DONJON — la demande de l'auteur : « En exploration on
## ne doit pas pouvoir retirer un membre de l'équipe sinon ce serait une faciliter pour le renvoyer en ville
## en étant en plein donjon... on doit pouvoir faire ça uniquement à la taverne. »
##
## ⭐ LA RÈGLE EXISTAIT, MAIS SEULEMENT DANS LE MENU : l'écran grisait l'article, et rien d'autre ne la
## portait — un geste appelé sans passer par lui ne se voyait donc rien refuser. Elle vit ici, maintenant,
## pour que TOUS les chemins la subissent, menu ou pas (c'est la même politesse que
## `raison_de_ne_pas_rejoindre`).
##
## ⚠️ C'EST L'ÉQUIPE QUI RÉPOND, pas le personnage — et ce n'est pas un détail : « Retirer » veut dire
## « quitter CETTE équipe », et un personnage est là où son équipe est. Interroger le personnage tout seul
## donnait un verdict FAUX dès qu'il n'appartenait pas à l'équipe affichée (quelqu'un sans équipe est
## réputé à la guilde : le geste aurait été permis depuis un donjon). Un test l'a montré, pas l'œil.
##
## Donc : « à la taverne » = l'équipe est RENTRÉE EN VILLE — ni sous terre, ni garée devant l'entrée, ni sur
## la route (voir equipe_est_a_l_auberge). Vide = le geste est permis ; sinon, la phrase à montrer au joueur.
func raison_de_ne_pas_retirer(perso: FicheEntite, equipe_courante: PartyData) -> String:
	if perso == null:
		return "Personnage inconnu."
	if equipe_courante == null:
		return "Équipe inconnue."
	if equipe_est_a_l_auberge(equipe_courante):
		return ""
	return "Seulement depuis la taverne : on ne renvoie pas quelqu'un à la guilde en pleine expédition."


## ⭐⭐⭐ ON NE DISSOUT PAS UNE ÉQUIPE QUI EST DEHORS — de la même famille que la règle du dessus, et
## signalée par l'auteur : « j'ai pu supprimer une équipe active qui n'était pas en ville en passant par
## la taverne ce qui a renvoyé tout le monde en ville ».
##
## Pourquoi c'est faux, en une phrase : **dissoudre une équipe renvoie ses membres à la guilde — c'est-à-dire
## EN VILLE** (un personnage sans équipe est réputé y attendre, voir personnage_est_a_l_auberge). Supprimer
## depuis un donjon ou du milieu d'une route faisait donc rentrer tout le monde d'un coup, sans voyage et
## sans que personne l'ait demandé. La taverne, elle, n'est qu'un écran : elle montrait « Supprimer » actif
## parce qu'elle ne testait que « pas en exploration » — un statut, pas un LIEU.
##
## Vide = le geste est permis ; sinon, la phrase à montrer au joueur.
## ⚠️ Les deux refus se ressemblent mais ne disent pas la même chose : une équipe GARÉE attend qu'on la
## rappelle (c'est un bouton), une équipe DEHORS est celle que l'on joue — il faut rentrer avec elle.
func raison_de_ne_pas_supprimer(equipe: PartyData) -> String:
	if equipe == null:
		return "Équipe inconnue."
	if equipe.statut == PartyData.Status.EXPLORATION:
		return "Elle campe sur le terrain : rappelez-la en ville avant de la dissoudre."
	if not equipe_est_a_l_auberge(equipe):
		return "L'équipe que vous jouez est dehors : rentrez en ville pour la dissoudre."
	return ""


## Les équipes que l'on peut héberger, soigner ou entraîner : celles qui sont là.
func get_equipes_a_l_auberge() -> Array[PartyData]:
	var liste: Array[PartyData] = []
	for equipe in equipes:
		if equipe_est_a_l_auberge(equipe):
			liste.append(equipe)
	return liste


## Les personnages que l'auberge, le temple et l'entraînement ont le droit de voir, dans l'ordre de
## la guilde. C'est LA source de ces trois listes : un écran ne décide pas qui est là.
func get_personnages_a_l_auberge() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for perso in guilde_personnages:
		if perso != null and not liste.has(perso) and personnage_est_a_l_auberge(perso):
			liste.append(perso)
	return liste


## --- METTRE UNE ÉQUIPE QUELQUE PART ---

## ⭐⭐ LE SEUL CHEMIN POUR DÉPLACER UNE ÉQUIPE, et il rend l'écran qui le montre. Il sert aux trois
## gestes qui font la même chose : ENTRER dans le lieu où l'on est, PARTIR en exploration
## (GameConstants.LIEU_DE_DEPART) et le TÉLÉPORT du menu de debug. Une seule règle, donc, sur ce que
## devient une équipe qu'on déplace :
##   • une VILLE  : elle RENTRE À L'AUBERGE — elle n'est plus en expédition (statut AUBERGE, plus
##                  « dedans »), et l'écran est le hub. C'est ainsi qu'on sort du « bloquée en
##                  exploration » que l'auteur a signalé ;
##   • un DONJON  : elle est « dedans » (elle y reprendra), et l'écran est le donjon ;
##   • autre lieu : elle campe devant, et l'écran est la carte du monde.
## ⚠️ L'équipe doit être celle que l'on joue pour les deux premiers cas : le hub et le donjon lisent
## `equipe_active`. C'est ce que font tous les appelants.
##
## ⭐⭐ RENTRER DANS LA VILLE DE LA GUILDE, C'EST RENTRER CHEZ SOI : l'expédition est FINIE et l'équipe
## est « disband » (l'auteur) — statut AUBERGE, et plus personne n'est joué (`equipe_active` est
## libéré). Ses membres redeviennent des personnages de la guilde, à l'auberge, visibles par les
## services de la ville comme les autres équipes qui y sont.
## ⚠️ Une AUTRE ville — il y en aura d'autres sur la carte — n'est PAS la maison : l'équipe qui y
## entre RESTE celle que l'on joue. L'auteur : « elles se présenteront comme le hub, mais ne seront
## pas considérées comme principale ». C'est pour cela que la ville de la guilde est nommée
## (`GameState.ville_guilde_id`), et non devinée.
func teleporter_equipe(equipe: PartyData, site: FicheSite) -> String:
	if equipe == null or site == null:
		return ""
	definir_site_equipe(equipe, site)
	# ⚠️⚠️ ET LE LIEU AFFICHÉ SUIT. Le donjon lit `GameState.site_actuel` pour savoir QUEL site ouvre
	# ses étages (voir Dungeon._charger_l_etage_du_site) : un téléport qui ne l'écrivait pas ouvrait le
	# niveau de l'ancien lieu, ou aucun — c'est le défaut que l'auteur a signalé sur le menu de debug
	# (« il place l'équipe à l'entrée du site sur la carte, il ne lance pas le niveau »).
	site_actuel = site
	if site.est_une_ville():
		equipe.dans_donjon = false
		# ⭐⭐⭐ ENTRER DANS UNE VILLE, C'EST NE PLUS ÊTRE SUR LA CARTE (voir PartyData.sur_la_carte) : c'est ce
		# geste-ci, et lui seul, qui fait basculer une équipe DEDANS. Sans lui, on ne pouvait plus savoir, au
		# chargement, si elle est dans la ville ou devant elle — et l'écran de reprise se trompait de scène.
		equipe.sur_la_carte = false
		if equipe == equipe_active and est_la_ville_guilde(site):
			equipe.statut = PartyData.Status.AUBERGE
			equipe_active = null
		sauvegarder_partie()
		return GameConstants.TOWN_HUB
	if site.est_un_donjon():
		equipe.dans_donjon = true
		equipe.sur_la_carte = false
		sauvegarder_partie()
		return GameConstants.DUNGEON_SCENE
	# ⚠️ ET TOUT AUTRE LIEU LAISSE L'ÉQUIPE SUR LA CARTE, devant lui : c'est le cas du campement, et c'est
	# l'état d'un voyage qui vient de s'achever.
	equipe.dans_donjon = false
	equipe.sur_la_carte = true
	sauvegarder_partie()
	# ⭐⭐⭐ UN POINT D'INTÉRÊT QUI DÉCLARE UN ÉCRAN (voir FicheSite, groupe « Point d'intérêt ») : on le
	# VISITE — l'auberge de relais, le marché isolé, le temple de campagne. L'équipe, elle, reste SUR LA
	# CARTE à cet endroit (c'est ce que `sur_la_carte` vient de dire), et c'est pour cela qu'elle se reprend
	# sur la carte et non dans l'écran visité : un relais n'est pas une ville.
	if site.est_un_point_d_interet() and not site.ecran.strip_edges().is_empty():
		return site.ecran
	return GameConstants.WORLDMAP


## ⭐⭐ PARTIR EN EXPLORATION — L'ÉTAT, EN UN SEUL ENDROIT. C'est ce que fait le bouton « Commencer
## l'exploration » du hub, et c'est aussi ce que doit faire la taverne : « le bouton gestion d'équipe
## sert aussi bien pour équipe en cours que le regroupement avec une autre équipe » (l'auteur). Les
## deux passent donc par ici, au lieu de se recopier l'un l'autre.
##
## Rend l'écran à ouvrir, ou `""` s'il n'y a personne à envoyer (c'est ce que l'écran traduit en un
## bouton grisé avec son info-bulle). L'équipe reste ACTIVE : c'est la carte qui décide ensuite où
## elle va, et elle ne sera « garée » qu'en la quittant.
func partir_en_exploration(lieu_vise: String = GameConstants.LIEU_DE_DEPART) -> String:
	if equipe_active == null or equipe_active.membres.is_empty():
		return ""
	# L'équipe part de là où elle est, et sa position est notée : sans cela, une carte ouverte plus
	# tard ne saurait pas d'où elle vient.
	definir_site_equipe(equipe_active, site_actuel)
	sauvegarder_partie()

	var lieu := DefinitionsSites.get_site(lieu_vise)
	if lieu != null:
		return teleporter_equipe(equipe_active, lieu)
	# ⭐⭐⭐ PARTIR EN EXPLORATION, C'EST SE REMETTRE SUR LA CARTE (voir PartyData.sur_la_carte) : c'est LE geste
	# qui fait SORTIR d'un lieu — et c'est aussi ce qui répare une équipe que le jeu croyait « dans une ville »
	# alors qu'elle campait devant (l'auteur : « l'équipe est dissoute »). Le `lieu_vise` habituel est
	# GameConstants.WORLDMAP, qui ne désigne AUCUN lieu : c'est donc toujours ici que l'on passe.
	equipe_active.sur_la_carte = true
	sauvegarder_partie()
	return lieu_vise if not lieu_vise.is_empty() else GameConstants.WORLDMAP


## ⭐⭐ POSER UNE ÉQUIPE DANS UN DONJON, À L'ÉTAGE ET À LA CASE VOULUS. C'est le geste du menu de
## debug : « le top serait même de pouvoir choisir entre "entrée" ou alors des coordonnées (x, y,
## étage) quand on sélectionne un site et envoi direct de l'équipe sur place avec changement d'écran ».
##
## ⚠️ `etage` est indispensable et ce n'est PAS un détail : `PartyData.map` porte le chemin de la
## ressource de l'étage, et le donjon s'en sert pour reprendre là où l'équipe était. Le laisser vide,
## c'est ce que faisait `teleporter_equipe` — d'où un donjon qui n'ouvrait rien de précis.
## ⚠️ La position n'est écrite que si l'on en donne une : `Vector2i.ZERO` veut dire « la case
## d'arrivée de l'étage » (le donjon le décide, voir Dungeon.charger_etage).
func placer_equipe_dans_le_donjon(
	equipe: PartyData,
	site: FicheSite,
	etage: DonjonEtage,
	position: Vector2i = Vector2i.ZERO,
	direction: int = -1
) -> String:
	if equipe == null or site == null or etage == null:
		return ""
	definir_site_equipe(equipe, site)
	site_actuel = site
	equipe.dans_donjon = true
	equipe.map = etage.resource_path
	equipe.position_donjon = position
	if direction >= 0:
		equipe.direction_donjon = direction
	sauvegarder_partie()
	return GameConstants.DUNGEON_SCENE


## --- LE MÊME ENDROIT : CE QUI AUTORISE UNE RÉORGANISATION ---
## ⭐⭐ Demande de l'auteur : « si elles se trouvent exactement au même endroit (soit sur la carte, soit
## aux mêmes coordonnées dans un donjon), on doit pouvoir les réorganiser ».
##
## ⭐⭐ ET SA PRÉCISION SUIVANTE, après avoir vu le menu ne rien proposer : « j'ai bien le bouton de
## gestion d'équipe maintenant mais il ne semble toujours pas fonctionner ». Le bouton s'ouvrait bien,
## mais l'équipe que l'on jouait était DESCENDUE dans le donjon (`dans_donjon = true`) pendant que
## l'autre campait DEVANT l'entrée (`false`) — deux états que la règle tenait pour deux endroits
## différents. C'était trop strict : ce que l'auteur veut, c'est réunir deux équipes qui sont au même
## donjon, l'une à l'entrée et l'autre une case plus loin (« regrouper avec une équipe SUR LE LIEU »).
##
## LA RÈGLE, DONC :
##   • le MÊME LIEU (`site_id`) est toujours nécessaire — deux lieux, rien à faire ;
##   • si les DEUX sont descendues, il faut en plus le même ÉTAGE (`map`) et la même CASE
##     (`position_donjon`) : ⚠️ la case seule ne suffit pas, (3, 7) du premier sous-sol et (3, 7) du
##     second sont deux endroits différents, et l'étage n'est pas dans `position_donjon` ;
##   • sinon — devant l'entrée, ou l'une dedans et l'autre dehors — le LIEU suffit : le seuil fait dix
##     mètres, et l'on se réunit à l'entrée.
##
## ⚠️ Un personnage SANS ÉQUIPE est à la guilde (voir personnage_est_a_l_auberge) : c'est le seul
## endroit d'où l'on entre dans une équipe sans y avoir été porté.

func get_equipe_de(perso: FicheEntite) -> PartyData:
	if perso == null:
		return null
	for equipe in equipes:
		if perso in equipe.membres:
			return equipe
	return null


func equipes_au_meme_endroit(a: PartyData, b: PartyData) -> bool:
	if a == null or b == null or a == b:
		return false
	if a.site_id != b.site_id:
		return false
	# ⚠️ IL FAUT QUE LES DEUX SOIENT DESCENDUES pour exiger l'étage et la case : une équipe restée à
	# l'entrée n'a pas d'étage à elle, et c'est précisément le cas qui a été signalé.
	if not (a.dans_donjon and b.dans_donjon):
		return true
	return a.map == b.map and a.position_donjon == b.position_donjon


func get_equipes_au_meme_endroit(equipe: PartyData) -> Array[PartyData]:
	var liste: Array[PartyData] = []
	for autre in equipes:
		if equipes_au_meme_endroit(equipe, autre):
			liste.append(autre)
	return liste


## Où est une équipe, en clair. Une seule façon de le dire, pour que la taverne, le hub et le menu de
## debug racontent la même chose : « Cryptes de Cendregarde (dans le donjon) », « Cendregarde ».
func get_texte_endroit(equipe: PartyData) -> String:
	var site := get_site_equipe(equipe)
	var lieu := site.nom if site != null else "quelque part"
	if est_dans_un_donjon(equipe):
		lieu += " (dans le donjon)"
	return lieu


## ⭐⭐ TRANSFÉRER UN MEMBRE D'UNE ÉQUIPE À UNE AUTRE — LE SEUL CHEMIN, et il vérifie la règle du même
## endroit (voir raison_de_ne_pas_rejoindre). Rend vrai si le geste a eu lieu.
## ⚠️ On ne passe jamais par « aucune équipe » : ce serait un aller-retour par la guilde, donc un
## voyage gratuit — exactement ce que la règle interdit.
## ⭐⭐⭐ ET SI L'ÉQUIPE DE DÉPART SE VIDE, ELLE DISPARAÎT : l'équipe d'arrivée prend alors la main si
## c'était celle que l'on jouait (voir supprimer_equipe_si_vide, et les mots de l'auteur : « s'il y a eu
## transfert de A vers B supprimer A »).
func transferer_membre(perso: FicheEntite, vers: PartyData) -> bool:
	if not peut_rejoindre(perso, vers):
		return false
	var sienne := get_equipe_de(perso)
	if sienne != null:
		retirer_membre(sienne, perso, vers)
	ajouter_membre(vers, perso)
	return true


## ⭐⭐ SÉPARER UN MEMBRE : il part avec une ÉQUIPE TOUTE NEUVE, au MÊME ENDROIT — c'est le pendant de
## « récupérer » (l'auteur : « on doit pouvoir aussi bien séparer des membres qu'en récupérer »).
##
## La nouvelle équipe prend le LIEU ET L'ÉTAT de celle qu'il quitte : créée au fond d'un donjon, elle
## y est aussi — et elle y est GARÉE (EXPLORATION), puisqu'elle n'est pas celle que l'on joue. Créée à
## l'auberge, elle y est. Sans cela, on aurait fait apparaître au chaud une équipe restée sous terre.
func separer_membre(perso: FicheEntite, nom: String = "") -> PartyData:
	var sienne := get_equipe_de(perso)
	if sienne == null:
		return null
	# ⭐⭐ UNE ÉQUIPE QUI VA SE VIDER LIBÈRE SA PLACE : séparer le dernier membre d'une équipe ne doit pas
	# buter sur le plafond, puisque cette équipe disparaîtra dans la foulée (voir
	# supprimer_equipe_si_vide). Sans cela, le geste le plus naturel — sortir quelqu'un d'une équipe d'un
	# seul membre — serait refusé pour cause de « maximum atteint ».
	var libere := 1 if sienne.membres.size() <= 1 else 0
	if equipes.size() - libere >= GameConstants.MAX_EQUIPES:
		return null
	var nouvelle := creer_equipe(nom if not nom.is_empty() else "Détachement de %s" % perso.nom)
	nouvelle.site_id = sienne.site_id
	nouvelle.dans_donjon = sienne.dans_donjon
	nouvelle.map = sienne.map
	nouvelle.position_donjon = sienne.position_donjon
	nouvelle.direction_donjon = sienne.direction_donjon
	nouvelle.statut = PartyData.Status.AUBERGE if equipe_est_a_l_auberge(sienne) \
		else PartyData.Status.EXPLORATION
	if not transferer_membre(perso, nouvelle):
		equipes.erase(nouvelle)
		return null
	sauvegarder_partie()
	return nouvelle


## ⭐⭐ PEUT-ON DÉPLACER CE PERSONNAGE DANS CETTE ÉQUIPE ? Un seul motif : être au MÊME ENDROIT.
## On ne fait pas voyager quelqu'un par la taverne — sinon un héros du fond d'un donjon se
## retrouverait à la ville en deux clics, et la règle des lieux ne voudrait plus rien dire.
## ⚠️ Un personnage sans équipe est à la guilde : il ne peut donc rejoindre qu'une équipe qui y est.
func peut_rejoindre(perso: FicheEntite, equipe: PartyData) -> bool:
	return raison_de_ne_pas_rejoindre(perso, equipe).is_empty()


## Pourquoi ce transfert ne se fait pas — c'est ce que la taverne écrit au survol d'un bouton grisé.
## Vide = on peut y aller.
func raison_de_ne_pas_rejoindre(perso: FicheEntite, equipe: PartyData) -> String:
	if perso == null or equipe == null:
		return "Personnage ou équipe inconnu."
	if perso in equipe.membres:
		return "%s est déjà dans %s." % [perso.nom, equipe.nom_equipe]
	if equipe.membres.size() >= MAX_MEMBRES_PAR_EQUIPE:
		return "%s est complète (%d)." % [equipe.nom_equipe, MAX_MEMBRES_PAR_EQUIPE]
	var sienne := get_equipe_de(perso)
	if sienne == null:
		if equipe_est_a_l_auberge(equipe):
			return ""
		return "%s attend à la guilde : il ne peut rejoindre qu'une équipe qui y est." % perso.nom
	if equipes_au_meme_endroit(sienne, equipe):
		return ""
	return "%s est à %s, %s est à %s : on ne rejoint une équipe qu'au même endroit." % [
		sienne.nom_equipe, get_texte_endroit(sienne), equipe.nom_equipe, get_texte_endroit(equipe)
	]


## --- L'HORLOGE ---
## Le temps appartient à la partie, pas à un écran : c'est GameState qui le fait avancer, et
## les écrans lui disent seulement combien d'heures viennent de passer.

# Fait avancer l'horloge et renvoie le nombre d'aubes franchies. Chaque aube rend leurs
# capacités journalières à TOUS les membres de la guilde : ceux qui se reposent en ville en
# profitent aussi, pas seulement l'équipe qui marchait.
# `fatigue_par_heure` dit à quel rythme ces heures usent l'équipe qui les a marchées
# (0 = du temps qui passe sans marcher, par exemple une nuit à l'auberge).
func avancer_le_temps(heures: float, fatigue_par_heure: float = 0.0) -> int:
	if temps == null:
		temps = TempsJeu.new()
	var aubes := temps.avancer(heures)
	journal_du_temps.clear()
	for perso in guilde_personnages:
		if perso != null:
			journal_du_temps.append_array(perso.avancer_le_temps(heures))
	# ⭐⭐⭐ LES QUÊTES SUIVENT L'HORLOGE : les jours qu'un objectif « tenir N jours » compte, et les échéances
	# qui tombent. C'est ICI et nulle part ailleurs — l'horloge est le seul objet qui sache combien d'aubes
	# viennent de passer, et tout ce qui fait avancer le temps passe par là (la route, la nuit, l'atelier).
	journal_du_temps.append_array(Quetes.le_temps_passe(aubes))
	for i in range(aubes):
		rafraichir_usages_journaliers()
	# ⭐ ON N'ARRONDIT PAS : la fatigue est une valeur FINE (voir Fatigue). Un pas de donjon vaut
	# 0,17 point et trente pas valent une heure — arrondir ici remettrait chacun d'eux à zéro.
	if fatigue_par_heure > 0.0:
		ajouter_fatigue_equipe(heures * fatigue_par_heure)
	return aubes


# Une nuit de sommeil (auberge, camp) : on rejoint l'aube suivante, jamais moins de six
# heures de repos. Renvoie le nombre d'aubes franchies.
#
# ⚠️ Un sommeil fait passer le temps comme le reste : les états posés en HEURES s'égrènent donc
# aussi pendant la nuit (l'horloge dit combien d'heures ont passé ; `avancer_jusqu_a` ne rend que
# les aubes franchies, on mesure donc l'écart d'heure nous-mêmes).
func dormir_une_nuit() -> int:
	if temps == null:
		temps = TempsJeu.new()
	var heure_avant := temps.heure
	var aubes := temps.avancer_jusqu_a(TempsJeu.AUBE, 6.0)
	var heures := fposmod(temps.heure - heure_avant, TempsJeu.HEURES_PAR_JOUR)
	journal_du_temps.clear()
	for perso in guilde_personnages:
		if perso != null:
			journal_du_temps.append_array(perso.avancer_le_temps(heures))
	journal_du_temps.append_array(Quetes.le_temps_passe(aubes))
	rafraichir_usages_journaliers()
	return aubes


## Les capacités « par jour » redeviennent disponibles (voir FicheEntite.usages_jour)
func rafraichir_usages_journaliers() -> void:
	for perso in guilde_personnages:
		if perso != null:
			perso.reinitialiser_usages_jour()


# Fait avancer l'horloge de quelques minutes : c'est ainsi qu'un pas de donjon coûte du
# temps (DonjonEtage.minutes_par_pas). Renvoie le nombre d'aubes franchies.
func avancer_de_minutes(minutes: float, fatigue_par_heure: float = 0.0) -> int:
	return avancer_le_temps(minutes / 60.0, fatigue_par_heure)


## L'HEURE COURANTE EN MINUTES (voir `TempsJeu.get_minutes_totales`) : le repère des DÉLAIS courts,
## comme le temps de repos d'un autel. L'heure « humaine » se lit dans `temps`
## (`temps.get_texte()`) ; celle-ci sert à COMPARER deux instants.
func get_minutes_de_jeu() -> float:
	if temps == null:
		return 0.0
	return temps.get_minutes_totales()


## La fatigue de l'équipe QUI MARCHE : les autres équipages se reposent en ville et ne
## s'usent donc pas. Voir Fatigue pour les rythmes et les paliers.
## ⭐ `montant` est une valeur FINE et le reste : la charge multiplie, mais personne n'arrondit —
## c'est l'accumulation qui donne son sens à une marche (voir Fatigue).
## ⭐⭐ ET CHACUN S'USE À SON RYTHME, SELON SA CONSTITUTION : le montant est multiplié par son ratio
## `15 / Constitution` (voir Fatigue.get_ratio_constitution) — un frêle fatigue plus vite qu'un
## colosse, sur la route comme sous terre.
## ⚠️ Le d100 ignore tout cela : `FicheEntite.ajouter_fatigue` ne compte rien dans ce système.
func ajouter_fatigue_equipe(montant: float) -> void:
	if equipe_active == null:
		return
	for membre in equipe_active.membres:
		if membre != null:
			# ⭐ ET LA CHARGE USE PLUS VITE : chacun paie selon ce qu'il porte (voir Charge). Un
			# personnage encombré fatigue d'un tiers de plus que ses camarades légers.
			membre.ajouter_fatigue(
				montant
				* Charge.get_multiplicateur_fatigue(membre)
				* Fatigue.get_ratio_constitution(membre)
			)


## Le palier de fatigue du groupe (celui du membre le plus atteint) : les écrans s'en
## servent pour le raconter au joueur.
## ⭐ VIDE QUAND LE SYSTÈME IGNORE LA FATIGUE (d100) : les écrans qui l'affichent n'ajoutent alors
## rien — l'horloge du donjon reste seule, sans tiret orphelin, et le journal de route n'annonce
## aucun palier.
func get_nom_fatigue_equipe() -> String:
	if equipe_active == null or not Fatigue.est_geree():
		return ""
	return Fatigue.get_nom_le_plus_haut(equipe_active.membres)


## Le palier lui-même, pour son nom ET sa description (« Épuisé : les jambes sont lourdes »)
func get_palier_fatigue_equipe() -> PalierFatigue:
	if equipe_active == null:
		return Fatigue.get_palier(0)
	return Fatigue.get_palier_le_plus_haut(equipe_active.membres)


## Ce que la NUIT change au risque d'un repos : 1.0 le jour, le multiplicateur de la région la
## nuit (FicheRegion.multiplicateur_nuit). Les camps (donjon comme route) s'en servent.
func get_facteur_risque_nuit() -> float:
	if temps == null or not temps.est_nuit():
		return 1.0
	if region == null:
		return 1.0
	return maxf(1.0, region.multiplicateur_nuit)


## --- GESTION DES MEMBRES ---

func ajouter_membre(equipe: PartyData, perso: FicheEntite) -> bool:
	if equipe.membres.size() >= MAX_MEMBRES_PAR_EQUIPE:
		return false
	if est_deja_dans_une_equipe(perso):
		return false
		
	equipe.membres.append(perso)
	return true


func retirer_membre(equipe: PartyData, perso: FicheEntite, remplacante: PartyData = null) -> void:
	if equipe == null:
		return
	equipe.membres.erase(perso)
	# ⭐⭐⭐ LE DERNIER PARTI EMPORTE L'ÉQUIPE (voir supprimer_equipe_si_vide) : c'est la règle de l'auteur,
	# « quand il n'y a plus personne », et elle vit ici parce que TOUS les gestes passent par là —
	# transférer, séparer, et « Retirer » depuis la taverne ou le donjon.
	supprimer_equipe_si_vide(equipe, remplacante)


## ⭐⭐⭐ UNE ÉQUIPE VIDE N'EXISTE PLUS. Demande de l'auteur : « si on transfère tous les membres vers une
## équipe et qu'une équipe se retrouve à (0) il faut supprimer l'équipe sinon elle reste dans la liste et
## ne peut plus être choisie (forcément il n'y a personne dedans) » — « s'il y a eu transfert de A vers B
## supprimer A. S'il y a eu transfert de B vers A juste supprimer B (quand il n'y a plus personne
## évidemment) ».
##
## ⚠️ C'est une RÈGLE DU MOTEUR, pas un filtrage d'écran : une liste qui cacherait les équipes vides
## laisserait le fantôme dans la sauvegarde, dans les comptes du hub (« Équipes sur le terrain (2) ») et
## dans le plafond de `MAX_EQUIPES`. Le chargement l'applique aussi (voir charger_partie), pour les
## parties écrites avant cette règle.
##
## `remplacante` : l'équipe qui prend la main SI celle que l'on supprime était celle que l'on jouait —
## c'est le cas du transfert, où l'on continue tout naturellement avec celle qui vient de tout recevoir.
## Rend vrai quand l'équipe a bien été retirée.
func supprimer_equipe_si_vide(equipe: PartyData, remplacante: PartyData = null) -> bool:
	if equipe == null or not equipe.membres.is_empty():
		return false
	var etait_active := equipe == equipe_active
	equipes.erase(equipe)
	if etait_active:
		# ⚠️ On ne passe PAS par definir_equipe_active : elle refuse volontairement une équipe « en
		# exploration » (voir reprendre_equipe), or c'est exactement le cas d'un transfert au fond d'un
		# donjon — et l'on ne veut pas laisser le joueur sans personne à jouer.
		equipe_active = remplacante
		if equipe_active != null:
			equipe_active.statut = PartyData.Status.ACTIVE
	return true


## ⭐ L'ORDRE DE L'ÉQUIPE : déplace un membre d'un cran (`delta` = -1 monte vers la tête, +1 descend).
##
## Ce n'est PAS cosmétique, et c'est la seule raison d'être de cette fonction : le RANG d'un
## personnage dans `membres` décide de sa place dans la disposition du combat, et les monstres
## visent d'abord les premiers — `Combat.choisir_cible_equipe_ponderee` les pèse `MAX_EQUIPES - i`,
## donc la tête de liste est celle qu'on frappe le plus. Mettre quelqu'un devant, c'est l'exposer.
##
## Rend vrai quand la place a réellement changé ; faux si l'équipe manque, si le personnage n'y est
## pas, ou si le cran demandé le ferait sortir de la liste.
func deplacer_membre(equipe: PartyData, perso: FicheEntite, delta: int) -> bool:
	if equipe == null or perso == null or delta == 0:
		return false

	var rang: int = equipe.membres.find(perso)
	if rang < 0:
		return false
	var cible: int = rang + delta
	if cible < 0 or cible >= equipe.membres.size():
		return false

	# L'échange se fait SUR PLACE : les écrans qui gardent l'équipe sous la main (le camp, la
	# disposition du combat) voient le nouvel ordre sans rien reconstruire.
	var tampon: FicheEntite = equipe.membres[rang]
	equipe.membres[rang] = equipe.membres[cible]
	equipe.membres[cible] = tampon
	return true


## ⭐⭐⭐ UN MORT PASSE EN DERNIÈRE LIGNE — TOUT DE SUITE, et c'est une règle, pas un confort.
##
## Demande de l'auteur : « quand une équipe se retrouve avec un mort, il doit se retrouver immédiatement en
## dernière position dans l'équipe pour la gestion de l'IA (vu que la position influence les chances
## d'attaque un mort en première position réduirait les chances des autres membres d'être attaqués) ».
##
## ⭐ MESURÉ — ET IL A RAISON SUR LE MÉCANISME : `Combat.choisir_cible_equipe_ponderee` écarte bien les morts
## du tirage (`est_vivant()`), mais il pèse les VIVANTS sur leur INDEX dans `membres` (`MAX_EQUIPES - i`).
## Un corps en tête, c'est donc un cran perdu pour tout le monde : le premier vivant se retrouve pesé comme
## un second. ⚠️ C'est l'ORDRE qui porte le poids, jamais un rang écrit sur la fiche : déplacer le mort
## suffit, et rien d'autre n'est à changer dans le ciblage.
##
## L'ordre des VIVANTS est conservé, et les morts se rangent derrière eux sans se mélanger (l'ordre ENTRE
## les morts n'est pas une promesse : un mort ne pèse rien dans le ciblage, donc il n'a aucun effet — c'est
## le rang des vivants qui décide de tout).
## Rend vrai si la liste a réellement bougé — l'appelant peut alors le raconter ; faux quand rien ne change,
## ce qui est le cas de tout MONSTRE, qui n'appartient à aucune équipe.
func mettre_les_morts_en_dernier(equipe: PartyData) -> bool:
	if equipe == null or equipe.membres.size() < 2:
		return false
	var vivants: Array[FicheEntite] = []
	var morts: Array[FicheEntite] = []
	for perso in equipe.membres:
		if perso != null and perso.est_vivant():
			vivants.append(perso)
		else:
			morts.append(perso)
	if morts.is_empty():
		return false
	vivants.append_array(morts)

	# ⚠️ ON ÉCRIT DANS LE MÊME TABLEAU, casier par casier — exactement comme deplacer_membre : `membres` est
	# celui que le camp affiche ET celui que le combat tient (il l'a reçu par référence, voir
	# Combat.initialiser_combat). Un tableau neuf laisserait les deux sur l'ancien ordre.
	var change := false
	for index in range(vivants.size()):
		if equipe.membres[index] != vivants[index]:
			equipe.membres[index] = vivants[index]
			change = true
	return change


# Vérifie si un personnage de la guilde est déjà affecté à une équipe (active, auberge ou exploration)
func est_deja_dans_une_equipe(perso: FicheEntite) -> bool:
	for eq in equipes:
		if perso in eq.membres:
			return true
	return false


# Retourne uniquement les personnages libres à la taverne (non affectés à une équipe)
func get_personnages_disponibles() -> Array[FicheEntite]:
	var libres: Array[FicheEntite] = []
	for perso in guilde_personnages:
		if not est_deja_dans_une_equipe(perso):
			libres.append(perso)
	return libres


## --- LES BOUTIQUES ---
## ⭐ Chaque boutique d'une partie a son ÉTAT gardé ici : ses rayons entamés et ce qu'on lui a
## vendu (voir Boutique ; FicheBoutique porte la définition). Créé au premier passage, il est
## sauvegardé avec la partie — une boutique se souvient donc de vous d'une visite à l'autre.
var boutiques: Array[Boutique] = []

## ⭐ LES PHRASES DU DERNIER RÉASSORT (voir Boutique.mettre_a_jour) : posées quand une boutique
## rouvre avec un rayon neuf, pour qu'un écran puisse l'annoncer. ⚠️ Il ne les efface pas lui-même —
## c'est à l'écran de les vider une fois qu'il les a dites, sinon un affichage qui interroge
## plusieurs fois la même boutique perdrait la nouvelle.
var reassorts_recents: Array[String] = []


## L'état de la boutique de cette définition DANS CE LIEU, CRÉÉ s'il n'existe pas encore : son rayon
## part de la définition. Renvoie null pour une définition SANS identifiant — deux boutiques anonymes
## ne sauraient pas se distinguer, et leurs rayons se mélangeraient.
##
## ⭐⭐ L'IDENTITÉ D'UNE BOUTIQUE EST LE COUPLE (LIEU, DÉFINITION), jamais la définition seule : la
## même `FicheBoutique` posée dans deux villes donne DEUX états, chacun avec son rayon, sa mémoire et
## sa bourse. Sans cela, vider le forgeron d'une bourgade viderait celui de l'autre — deux marchands
## identiques à l'ouverture ne le resteraient pas longtemps.
## `lieu` est le site où l'on se trouve ; laissé nul, c'est `site_actuel` — et hors de tout lieu,
## la définition seule fait l'affaire (c'est le cas d'un test ou d'un outil).
##
## ⭐ C'EST AUSSI ICI QUE LE TEMPS PASSE SUR ELLE : chaque ouverture regarde si `restock_time` heures
## se sont écoulées depuis le dernier réassort (voir Boutique.mettre_a_jour) — le joueur ne voit donc
## jamais un rayon périmé, et l'échéance suivante se compte depuis ce moment-là.
func get_boutique(fiche: FicheBoutique, lieu: FicheSite = null) -> Boutique:
	if fiche == null or fiche.id.is_empty():
		return null
	var ou_l_on_est: FicheSite = lieu if lieu != null else site_actuel
	var lieu_id := ou_l_on_est.id if ou_l_on_est != null else ""
	for boutique in boutiques:
		if boutique.fiche_id == fiche.id and boutique.lieu_id == lieu_id:
			# ⚠️ On n'ÉCRASE pas les phrases d'un réassort déjà annoncé : un écran appelle cette
			# fonction plusieurs fois pour un même affichage, et la seconde ne doit pas effacer la
			# nouvelle que la première vient de mettre de côté.
			var logs := boutique.mettre_a_jour(fiche, get_minutes_de_jeu())
			if not logs.is_empty():
				reassorts_recents = logs
			return boutique
	var nouvelle := Boutique.depuis(fiche, get_minutes_de_jeu(), lieu_id)
	boutiques.append(nouvelle)
	return nouvelle


## --- GESTION DE L'INVENTAIRE ---

func ajouter_item_guilde(item: FicheItem) -> void:
	if item != null:
		# Copie propre : préserve l'état d'identification / les charges de CET objet,
		# sans partager la Resource avec le modèle d'origine (ex. le .tres de l'objet).
		inventaire_guilde.append(item.creer_copie())

func retirer_item_guilde(item: FicheItem) -> void:
	inventaire_guilde.erase(item)

## --- TRANSITION VERS LE COMBAT ---

# Appelle cette fonction depuis le Donjon pour déclencher un combat et changer de scène
func lancer_combat(rencontre: Array[Dictionary], scene_retour: String, table_loot: TableDonjon = null, surprise_possible: bool = true, fuite_possible: bool = true) -> void:
	if equipe_active == null or equipe_active.membres.is_empty():
		push_error("Impossible de lancer un combat sans équipe active !")
		return
		
	rencontre_en_cours = rencontre
	# ⭐⭐⭐ UN COMBAT QUI COMMENCE N'EST PAS GAGNÉ (voir dernier_combat_gagne) : c'est la scène de combat qui
	# le lèvera, sur sa branche de victoire. Fuite et défaite le laissent donc tel quel.
	dernier_combat_gagne = false
	scene_retour_combat = scene_retour
	attaque_surprise_enabled = surprise_possible
	fuite_enabled = fuite_possible
	table_donjon_active = table_loot
	# ⭐⭐⭐ L'ÉCRAN DE COMBAT SE CHOISIT ICI, ET NULLE PART AILLEURS : le donjon, la carte du monde et l'écran de
	# mise au point passent tous par cette fonction. Laquelle des scènes s'ouvre est le MODE de la CONFIGURATION DU
	# JEU (`ConfigurationPartie.mode_effectif` : classique, tactique, ou stratégique), dont le défaut est la
	# constante de l'auteur (GameConstants.COMBAT_SUR_LE_PLATEAU) : on n'édite ni le fichier des constantes ni cette
	# fonction pour essayer l'autre écran — on dit le mode dans Resources/Configuration, et c'est tout. Le mode
	# stratégique se joue sur l'écran du plateau, comme le tactique : c'est `GameConstants.ecran_de_combat` qui le sait.
	get_tree().change_scene_to_file(ConfigurationPartie.get_active().ecran_de_combat())


## ⭐⭐⭐ OÙ SE DÉROULE LE COMBAT EN COURS : dans un DONJON, ou ailleurs (la route, un lieu, un camp, un
## événement). C'est ce que l'écran de combat demande aux RÈGLES pour choisir la bonne surprise — un 1d100 nu
## dans un donjon, `1d20 + Perception − Discrétion` dehors (voir ReglesD20 et les quatre seuils dans
## GameConstants). La question est posée ICI parce que c'est l'état de la partie qui le sait, et que les règles,
## elles, ne lisent jamais la partie.
func le_combat_se_deroule_en_donjon() -> bool:
	return scene_retour_combat == GameConstants.DUNGEON_SCENE


## ==============================================================================
## SAUVEGARDE ET CHARGEMENT (multi-slots)
## ==============================================================================

## --- OUTILS DE SLOTS ---

# Chemin du fichier de sauvegarde d'un slot (1 à NB_SLOTS)
func chemin_slot(slot: int) -> String:
	return "%s/slot_%d.tres" % [dossier_sauvegardes, slot]


## ⭐⭐⭐ LA SAUVEGARDE AUTOMATIQUE D'UN SLOT — un fichier À CÔTÉ du sien, jamais dedans.
##
## En mode manuel, toute écriture automatique du jeu vient ici : le slot du joueur reste intact jusqu'à ce
## qu'il appuie sur « Sauvegarder » (voir sauvegarder_manuellement). C'est ce qui permet de reprendre au
## dernier point de passage après une mort — et ce qu'on ne peut faire QUE depuis l'écran de chargement.
##
## ⚠️⚠️ ELLE EST PAR SLOT, ET C'EST VOULU : une autosave unique serait écrasée par la partie qu'on joue, et
## emporterait avec elle la sécurité d'une AUTRE partie. Chacune a la sienne.
func chemin_autosave(slot: int) -> String:
	return "%s/slot_%d_auto.tres" % [dossier_sauvegardes, slot]


## La partie est-elle en mode MANUEL ? C'est la seule question posée par le portier de l'écriture.
func sauvegarde_manuelle() -> bool:
	return mode_sauvegarde == GameConstants.ModeSauvegarde.MANUEL


func slot_valide(slot: int) -> bool:
	return slot >= 1 and slot <= NB_SLOTS


# Slot visé : celui demandé, sinon celui de la partie en cours, sinon le slot 1
func _resoudre_slot(slot: int) -> int:
	if slot_valide(slot):
		return slot
	if slot_valide(slot_actuel):
		return slot_actuel
	return 1


func _assurer_dossier_sauvegardes() -> bool:
	if DirAccess.dir_exists_absolute(dossier_sauvegardes):
		return true
	var erreur := DirAccess.make_dir_recursive_absolute(dossier_sauvegardes)
	if erreur != OK:
		push_error("Impossible de créer le dossier de sauvegardes : " + str(erreur))
		return false
	return true


func sauvegarde_existe(slot: int = -1) -> bool:
	return FileAccess.file_exists(chemin_slot(_resoudre_slot(slot)))


# Renvoie un dictionnaire d'infos par slot (1..NB_SLOTS), vides compris : prêt pour l'affichage
func lister_sauvegardes() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for slot in range(1, NB_SLOTS + 1):
		liste.append(_lire_infos_slot(slot))
	return liste


func _lire_infos_slot(slot: int) -> Dictionary:
	var infos := {
		"slot": slot,
		"existe": false,
		"nom": "",
		"date": 0,
		"date_texte": "",
		"resume_equipe": "",
		"personnages": 0,
		"niveau": 0,
		"or": 0,
		# ⭐⭐⭐ LE MODE DE LA PARTIE (voir GameConstants.ModeSauvegarde) : l'écran de chargement l'annonce,
		# et c'est la seule façon de savoir, avant de reprendre, si le jeu s'écrit tout seul ou non.
		"mode": GameConstants.ModeSauvegarde.HARDCORE,
		# Et la sauvegarde AUTOMATIQUE du même slot (voir chemin_autosave), s'il y en a une.
		"autosave": false,
		"autosave_date_texte": "",
	}
	
	var chemin := chemin_slot(slot)
	if not FileAccess.file_exists(chemin):
		return infos
		
	var save: SaveData = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
	if save == null:
		push_warning("Sauvegarde illisible (slot %d) : %s" % [slot, chemin])
		return infos
		
	infos.existe = true
	infos.nom = save.nom_sauvegarde if not save.nom_sauvegarde.is_empty() else "Partie %d" % slot
	infos.date = save.horodatage_ms
	infos.date_texte = save.date_texte
	infos.resume_equipe = save.resume_equipe
	infos.personnages = save.resume_personnages
	infos.niveau = save.resume_niveau
	infos.or = save.resume_or
	infos.mode = save.mode_sauvegarde
	# ⭐ La sauvegarde AUTOMATIQUE du même slot : on ne lit que son en-tête, et SEULEMENT si le fichier
	# existe — en mode hardcore il n'y en a jamais, donc aucune lecture en plus pour rien.
	var chemin_auto := chemin_autosave(slot)
	if FileAccess.file_exists(chemin_auto):
		var auto: SaveData = ResourceLoader.load(chemin_auto, "", ResourceLoader.CACHE_MODE_IGNORE)
		if auto != null:
			infos.autosave = true
			infos.autosave_date_texte = auto.date_texte
	return infos


# Renvoie le slot de la sauvegarde la plus récente, ou SLOT_AUCUN s'il n'y en a aucune
func trouver_slot_le_plus_recent() -> int:
	var meilleur := SLOT_AUCUN
	var date_max := -1
	for infos in lister_sauvegardes():
		if infos.existe and infos.date > date_max:
			date_max = infos.date
			meilleur = infos.slot
	return meilleur


## ⭐⭐⭐ OUVRIR UN ÉCRAN À FROID — le geste commun au hub et au temple (nettoyage du 10 déc. 2026) :
## REPRENDRE la sauvegarde la plus récente, et s'il n'y en a AUCUNE, partir de la guilde initiale. Les deux
## écrans l'écrivaient chacun de leur côté, aux mêmes lignes, quand on les lance sans partie chargée (depuis
## l'éditeur, par exemple).
## ⚠️ Les CONDITIONS d'appel, elles, restent chez les appelants : elles ne sont pas les mêmes (le hub écrit
## aussi une sauvegarde quand une partie existe déjà), et les confondre changerait le comportement.
func reprendre_ou_creer_la_partie() -> void:
	var slot_recent := trouver_slot_le_plus_recent()
	if slot_recent > 0:
		charger_partie(slot_recent)
	else:
		charger_guilde_initiale()


## --- SAUVEGARDER / CHARGER ---

## Écrit le miroir de sauvegarde des états sur tout le monde (guilde ET équipes : leurs
## membres peuvent être d'autres instances de la même fiche). C'est ce miroir qui part
## dans le fichier ; `etats_actifs` reste une structure de jeu.
func _synchroniser_etats_de_tous() -> void:
	for perso in guilde_personnages:
		if perso != null:
			perso.synchroniser_etats()
	for equipe in equipes:
		if equipe == null:
			continue
		for membre in equipe.membres:
			if membre != null:
				membre.synchroniser_etats()


## Repose les états en cours de tout le monde depuis leur miroir sauvegardé.
func _restaurer_etats_de_tous() -> void:
	for perso in guilde_personnages:
		if perso != null:
			perso.restaurer_etats()
	for equipe in equipes:
		if equipe == null:
			continue
		for membre in equipe.membres:
			if membre != null:
				membre.restaurer_etats()

## ⭐⭐⭐ L'ÉCRITURE DE JEU — ET C'EST ICI QUE LE MODE DÉCIDE (voir GameConstants.ModeSauvegarde).
##
## Tout le jeu appelle CETTE fonction quand il vient de faire quelque chose : changer d'écran, entrer dans
## un donjon, ouvrir ou fermer un combat, fouiller, dormir, débloquer une entrée, utiliser un objet… Ce sont
## donc des écritures AUTOMATIQUES, et voilà pourquoi le portier est ICI plutôt que dans la quarantaine de
## fichiers qui appellent : en mode MANUEL, elles ne touchent pas le slot du joueur, elles alimentent sa
## sauvegarde automatique (voir chemin_autosave).
##
## ⚠️⚠️ LE NOM EST TROMPEUR, ET C'EST ASSUMÉ : « sauvegarder_partie » veut dire « garde ce qui vient de se
## passer », pas « le joueur a demandé à sauvegarder ». Le geste du joueur, c'est sauvegarder_manuellement.
func sauvegarder_partie(slot: int = -1) -> bool:
	var cible := _resoudre_slot(slot)
	if sauvegarde_manuelle():
		return _ecrire(cible, chemin_autosave(cible), false)
	return _ecrire(cible, chemin_slot(cible), true)


## ⭐⭐⭐ LE GESTE DU JOUEUR : les boutons « Sauvegarder » (la taverne, le menu de camp) et la création d'une
## partie. ⚠️ Celui-ci écrit TOUJOURS dans le slot, dans les deux modes — c'est la seule façon d'y écrire en
## mode manuel, et sans lui ce mode n'aurait aucun moyen de garder quoi que ce soit.
func sauvegarder_manuellement(slot: int = -1) -> bool:
	var cible := _resoudre_slot(slot)
	return _ecrire(cible, chemin_slot(cible), true)


## Le corps commun aux deux, écrit une seule fois. `est_le_slot` distingue les deux destinations, parce
## qu'elles n'ont pas les mêmes conséquences : le slot devient « la partie en cours » (slot_actuel),
## l'autosave ne la déplace pas d'un pouce.
func _ecrire(cible: int, chemin: String, est_le_slot: bool) -> bool:
	if not _assurer_dossier_sauvegardes():
		return false

	var save := SaveData.new()
	save.version = SaveData.VERSION_ACTUELLE
	# ⭐⭐⭐ LE MODE PART DANS LA SAUVEGARDE : c'est lui qui fera, au chargement, qu'une partie reste ce
	# qu'elle était. Sans cette ligne, une partie manuelle redeviendrait hardcore en la rechargeant — et se
	# remettrait à écraser son propre slot.
	save.mode_sauvegarde = mode_sauvegarde
	save.nom_sauvegarde = nom_sauvegarde_actuelle if not nom_sauvegarde_actuelle.is_empty() else "Partie %d" % cible
	_horodater(save)
	save.scene_courante = _scene_courante()

	# Les états en cours (poisons, bénédictions, malédictions...) partent dans leur miroir
	# exporté (`etats_sauvegardes`). On le reconstruit ICI plutôt qu'à chaque modification :
	# un sort qui vide les états en combat ne peut donc pas le laisser mentir.
	_synchroniser_etats_de_tous()

	save.guilde_personnages = guilde_personnages
	save.equipes = equipes
	save.gold = gold
	save.ressources = ressources
	save.systeme_de_regles = systeme_de_regles
	save.inventaire_guilde = inventaire_guilde
	save.boutiques = boutiques
	save.bestiaire = bestiaire
	save.quetes = quetes
	save.journal_des_quetes = journal_des_quetes
	save.tentatives_identification = tentatives_identification
	save.coffres_ouverts = coffres_ouverts
	save.boss_vaincus = boss_vaincus
	save.cases_explorees = cases_explorees
	save.pieges_declenches = pieges_declenches
	save.cases_revelees = cases_revelees
	save.pieges_desamorces = pieges_desamorces
	save.serrures_ouvertes = serrures_ouvertes
	save.butins_caches_trouves = butins_caches_trouves
	save.usages_placeables = usages_placeables
	save.usages_sites = usages_sites
	save.sites_desactives = sites_desactives
	save.butin_en_attente = butin_en_attente
	save.dernier_combat_gagne = dernier_combat_gagne
	save.entrees_debloquees = entrees_debloquees
	# On garde l'identifiant du lieu, pas la ressource : un site renommé reste retrouvable
	save.site_actuel_id = site_actuel.id if site_actuel != null else ""
	# ⭐⭐⭐ ET LA RÉGION (sa carte) : deux zones ont chacune la leur — c'est donc une donnée de partie, au
	# même titre que le lieu.
	save.region_id = region.id if region != null else ""
	save.ville_guilde_id = ville_guilde_id
	save.temps = temps

	# On mémorise la position de l'équipe active dans le tableau des équipes
	if equipe_active != null:
		save.index_equipe_active = equipes.find(equipe_active)
	else:
		save.index_equipe_active = -1

	_remplir_resume(save)

	var erreur := ResourceSaver.save(save, chemin)
	if erreur != OK:
		push_error("Erreur lors de la sauvegarde (slot %d) : %s" % [cible, str(erreur)])
		return false

	# ⚠️ Seul le slot devient « la partie en cours » : après une écriture automatique en mode manuel, le
	# joueur joue toujours SA partie — c'est l'autosave qui a bougé, pas son slot.
	if est_le_slot:
		slot_actuel = cible
	print("%s (slot %d) : %s" % [
		"Partie sauvegardée" if est_le_slot else "Sauvegarde automatique",
		cible,
		save.nom_sauvegarde
	])
	return true


## Charge la partie d'un slot.
##
## ⚠️ `depuis_autosave` change la SOURCE, pas la destination : on reprend l'état de la sauvegarde
## automatique (voir chemin_autosave), mais on continue de jouer le slot du joueur — c'est lui qui recevra
## ses prochains « Sauvegarder ». C'est exactement ce que l'écran de chargement propose en mode manuel.
func charger_partie(slot: int = -1, depuis_autosave: bool = false) -> bool:
	var cible := _resoudre_slot(slot)
	var chemin := chemin_autosave(cible) if depuis_autosave else chemin_slot(cible)
	if not FileAccess.file_exists(chemin):
		print("Aucune sauvegarde dans le slot %d." % cible)
		return false
		
	# CACHE_MODE_IGNORE force Godot à relire le fichier frais sur le disque
	var save: SaveData = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
	if save == null:
		push_error("Fichier de sauvegarde corrompu (slot %d)." % cible)
		return false
		
	# On restaure toutes les données dans GameState
	guilde_personnages = save.guilde_personnages
	# Une sauvegarde peut référencer le même .tres d'objet pour plusieurs personnages :
	# on redonne à chacun ses propres exemplaires avant de jouer avec.
	for perso in guilde_personnages:
		if perso != null:
			perso.rendre_objets_uniques()
	equipes = save.equipes
	gold = save.gold
	# ⭐ Les trois ressources de la partie : un dictionnaire clé → quantité, recopié pour que la partie
	# ne partage pas celui de la sauvegarde qu'on vient de lire.
	ressources = save.ressources.duplicate()
	# Le système de la partie, AVANT tout ce qui en dépend (roster, classes proposées...).
	systeme_de_regles = save.systeme_de_regles
	# ⭐ Ce que la partie SAIT des créatures rencontrées : une sauvegarde d'avant ce champ n'en porte aucun,
	# et tout est alors à redécouvrir — ce que vivait justement cette partie-là (voir SaveData.bestiaire).
	bestiaire = save.bestiaire
	# ⭐⭐⭐ LES QUÊTES DE LA PARTIE reviennent telles quelles : une quête à moitié faite reprend à son
	# compte, et une échéance déjà posée reste posée. ⚠️ Une sauvegarde d'avant ce champ n'en porte aucune
	# (le Resource garde son dictionnaire vide) : la partie a tout à prendre, ce qui est son état d'origine.
	quetes = save.quetes
	journal_des_quetes = save.journal_des_quetes
	# ⭐⭐ ET LES IDENTIFICATIONS D'OBJETS DÉJÀ TENTÉES, pour la même raison : sans elles, recharger sa
	# partie redonnait un essai — le délai de 24 h ne tenait plus. Une sauvegarde d'avant ce champ n'en
	# porte aucun (le Resource garde son défaut, un dictionnaire vide) : on peut alors tout tenter, ce qui
	# est exactement la situation de cette partie-là.
	tentatives_identification = save.tentatives_identification
	# ⭐⭐⭐ LE MODE DE LA PARTIE, relu DANS SA SAUVEGARDE : une partie hardcore le reste pour toujours, et
	# une sauvegarde d'avant ce champ retombe sur HARDCORE — c'est ce qu'elle était (voir SaveData).
	mode_sauvegarde = save.mode_sauvegarde
	inventaire_guilde = save.inventaire_guilde
	# Les rayons des boutiques : une sauvegarde d'avant les boutiques n'en a aucun, et le premier
	# passage dans une ville en fabriquera l'état depuis sa définition (voir get_boutique).
	boutiques = save.boutiques
	coffres_ouverts = save.coffres_ouverts
	boss_vaincus = save.boss_vaincus
	cases_explorees = save.cases_explorees
	pieges_declenches = save.pieges_declenches
	cases_revelees = save.cases_revelees
	pieges_desamorces = save.pieges_desamorces
	serrures_ouvertes = save.serrures_ouvertes
	butins_caches_trouves = save.butins_caches_trouves
	usages_placeables = save.usages_placeables
	usages_sites = save.usages_sites
	sites_desactives = save.sites_desactives
	butin_en_attente = save.butin_en_attente
	dernier_combat_gagne = save.dernier_combat_gagne
	entrees_debloquees = save.entrees_debloquees
	# Le lieu où l'on se trouvait. null si le site n'existe plus (site supprimé depuis) :
	# l'appelant reprend alors au site de départ.
	site_actuel = DefinitionsSites.get_site(save.site_actuel_id)
	# ⭐⭐⭐ LA RÉGION DE LA PARTIE (sa carte), relue comme le lieu : par identifiant.
	region = DefinitionsRegions.get_region(save.region_id)
	ville_guilde_id = save.ville_guilde_id
	# L'horloge de la partie (jour et heure).
	temps = save.temps
	
	# Les états en cours reviennent de leur miroir sauvegardé (`etats_sauvegardes`) : un
	# poison interrompu par une sauvegarde reprend avec les tours qui lui restaient.
	_restaurer_etats_de_tous()

	# Les malus de FATIGUE, eux, découlent du compteur `fatigue` (exporté) : ils sont reposés
	# APRÈS la restauration des états. Une donnée dérivée ne se stocke pas, elle se
	# recalcule — et le miroir ne contient jamais la fatigue, donc rien n'est compté deux fois.
	for perso in guilde_personnages:
		if perso != null:
			Fatigue.rafraichir(perso)
			# ⭐ ET SA CHARGE : ses objets sont gardés, mais son palier d'encombrement, lui, se
			# recalcule — une donnée dérivée ne se stocke pas (voir Charge).
			Charge.rafraichir(perso)
	for equipe in equipes:
		if equipe == null:
			continue
		for membre in equipe.membres:
			if membre != null:
				Fatigue.rafraichir(membre)
				Charge.rafraichir(membre)

	# On reconnecte l'équipe active si elle existait
	if save.index_equipe_active >= 0 and save.index_equipe_active < equipes.size():
		equipe_active = equipes[save.index_equipe_active]
	else:
		equipe_active = null

	# ⭐⭐⭐ LA SCÈNE D'OÙ LA SAUVEGARDE A ÉTÉ PRISE DIT OÙ EST L'ÉQUIPE : une partie sauvée depuis LA CARTE
	# porte une équipe qui est sur la carte — c'est une preuve, pas une supposition.
	# ⚠️ UNIQUEMENT la carte : le hub, lui, ne dit pas si l'équipe est dedans ou devant — c'est justement
	# la question que ce relevé ne peut pas trancher.
	if equipe_active != null and save.scene_courante.ends_with("worldmap.tscn"):
		equipe_active.sur_la_carte = true

	slot_actuel = cible
	nom_sauvegarde_actuelle = save.nom_sauvegarde if not save.nom_sauvegarde.is_empty() else "Partie %d" % cible
	scene_sauvegardee = save.scene_courante
	
	print("Partie chargée (slot %d) : %s" % [cible, nom_sauvegarde_actuelle])
	return true


## --- NOUVELLE PARTIE ---

# Remet GameState à zéro (aucun fichier n'est touché)
func reinitialiser_partie() -> void:
	guilde_personnages.clear()
	equipes.clear()
	equipe_active = null
	gold = GameConstants.OR_DEPART
	reinitialiser_les_ressources()
	inventaire_guilde.clear()
	boutiques.clear()
	coffres_ouverts.clear()
	boss_vaincus.clear()
	cases_explorees.clear()
	pieges_declenches.clear()
	cases_revelees.clear()
	pieges_desamorces.clear()
	serrures_ouvertes.clear()
	butins_caches_trouves.clear()
	usages_placeables.clear()
	usages_sites.clear()
	sites_desactives.clear()
	butin_en_attente = ""
	dernier_combat_gagne = false
	# ⭐⭐⭐ LES ENTRÉES DE DONJON AUSSI : elles appartiennent à la PARTIE, donc une partie neuve n'en
	# connaît aucune. ⚠️ Oubliée ici, une nouvelle partie héritait des entrées de la précédente et le bouton
	# « Entrer » proposait des raccourcis jamais trouvés — trouvé par un test, pas à l'œil.
	entrees_debloquees.clear()
	# ⭐⭐⭐ LA MÉMOIRE DES CRÉATURES ET LES TENTATIVES D'IDENTIFICATION AUSSI (demande de l'auteur, 10 déc.
	# 2026) : elles appartiennent à la PARTIE, pas au moteur — une partie neuve ne sait donc rien des
	# créatures que la précédente avait identifiées, et rien de ce qu'on avait déjà tenté d'identifier.
	# ⚠️ Oubliées ici, une nouvelle partie héritait des deux : les monstres arrivaient déjà connus, et un
	# objet déjà tenté dans les 24 h ne se laissait pas réexaminer. Trouvé par un test, pas à l'œil.
	bestiaire.clear()
	tentatives_identification.clear()
	# ⭐⭐⭐ LES QUÊTES AUSSI, et pour la même raison qu'au-dessus : elles appartiennent à la PARTIE. ⚠️
	# Oubliées ici, une partie neuve héritait des quêtes de la précédente — déjà accomplies, ou à moitié
	# faites.
	quetes.clear()
	# ⭐ ET CE QU'ELLES ONT RACONTÉ : une partie neuve n'a rien vécu, donc son journal est vide.
	journal_des_quetes.clear()
	# ⭐⭐⭐ ET LES QUÊTES MONTÉES À LA VOLÉE AUSSI (voir Quetes.reinitialiser_la_session) : elles ne sont pas au
	# dossier, c'est donc la SESSION qui les porte — sans quoi une partie neuve se les verrait offrir PARTOUT
	# (une quête sans donneur s'offre à tous les lieux, voir Quetes.get_propositions).
	Quetes.reinitialiser_la_session()
	site_actuel = null
	# ⭐⭐⭐ LA RÉGION DE DÉPART : une partie neuve commence sur la carte par défaut du projet. ⚠️ Elle se
	# POSE ici : plus rien ne la devine au chargement d'une partie.
	region = DefinitionsRegions.get_region_par_defaut()
	ville_guilde_id = ""
	temps = TempsJeu.new()
	rencontre_en_cours.clear()
	table_donjon_active = null
	fond_combat_texture = null
	fonds_combat_niveau.clear()
	etage_combat = null
	pos_combat = Vector2i.ZERO
	dir_combat = 0
	# ⭐⭐⭐ UNE PARTIE REMISE À ZÉRO EST HARDCORE : c'est le mode de départ du code, et ce que tout ce qui
	# n'est pas une création de partie (les tests, un harnais) doit retrouver. Seule `nouvelle_partie` le
	# change, en lisant le choix du joueur (voir Options.get_mode_par_defaut).
	mode_sauvegarde = GameConstants.ModeSauvegarde.HARDCORE

	# ⭐⭐⭐ LES QUÊTES OBLIGATOIRES SONT ACCEPTÉES D'OFFICE (voir FicheQuete.obligatoire) : une partie
	# neuve les porte déjà, sans tableau ni donneur — c'est ainsi qu'une histoire principale commence sans
	# que le joueur ait à la prendre.
	# ⚠️⚠️ C'EST ICI, TOUT AU BOUT, ET PAS AILLEURS : l'acceptation pose une échéance sur l'horloge, et
	# acceptée AVANT la ligne `temps = TempsJeu.new()`, une quête obligatoire à délai partirait avec les
	# minutes de la partie précédente.
	for quete in Quetes.get_obligatoires():
		Quetes.accepter(quete)


# Démarre une partie neuve dans un slot (écrase la sauvegarde qui s'y trouvait)
func nouvelle_partie(slot: int, nom: String = "") -> bool:
	if not slot_valide(slot):
		push_error("Slot invalide : %d" % slot)
		return false
		
	reinitialiser_partie()
	# ⭐⭐⭐ LE MODE DE LA NOUVELLE PARTIE VIENT DES OPTIONS, et il se fige ICI pour toujours : c'est le seul
	# instant où il se choisit (voir Options.get_mode_par_defaut et GameConstants.ModeSauvegarde). Passé ce
	# point, c'est la sauvegarde qui le porte — et rien ne le change plus en cours de jeu.
	mode_sauvegarde = Options.get_mode_par_defaut()
	slot_actuel = slot
	var nom_propre := nom.strip_edges()
	nom_sauvegarde_actuelle = nom_propre if not nom_propre.is_empty() else "Partie %d" % slot
	charger_guilde_initiale()
	# ⚠️⚠️ `sauvegarder_manuellement` ET NON `sauvegarder_partie` : créer une partie est un geste du joueur.
	# En mode manuel, l'écriture automatique irait dans l'autosave — la partie neuve n'aurait alors AUCUN
	# slot, et l'écran de chargement ne la verrait jamais (trouvé à la mesure, pas à l'œil).
	return sauvegarder_manuellement(slot)


## --- RENOMMER / COPIER / SUPPRIMER ---

func renommer_sauvegarde(slot: int, nouveau_nom: String) -> bool:
	if not slot_valide(slot):
		return false
		
	var chemin := chemin_slot(slot)
	if not FileAccess.file_exists(chemin):
		return false
		
	var save: SaveData = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
	if save == null:
		push_error("Sauvegarde illisible (slot %d)." % slot)
		return false
		
	var nom_propre := nouveau_nom.strip_edges().substr(0, LONGUEUR_NOM_MAX)
	save.nom_sauvegarde = nom_propre if not nom_propre.is_empty() else "Partie %d" % slot
	
	var erreur := ResourceSaver.save(save, chemin)
	if erreur != OK:
		push_error("Impossible de renommer la sauvegarde (slot %d) : %s" % [slot, str(erreur)])
		return false
		
	if slot == slot_actuel:
		nom_sauvegarde_actuelle = save.nom_sauvegarde
		
	print("Sauvegarde renommée (slot %d) : %s" % [slot, save.nom_sauvegarde])
	return true


# Copie le contenu d'un slot vers un autre (le slot de destination est écrasé)
func copier_sauvegarde(source: int, destination: int) -> bool:
	if not slot_valide(source) or not slot_valide(destination):
		push_error("Slots invalides pour la copie : %d -> %d" % [source, destination])
		return false
	if source == destination:
		push_error("La copie doit viser un autre slot que la source (%d)." % source)
		return false
		
	var chemin_source := chemin_slot(source)
	if not FileAccess.file_exists(chemin_source):
		return false
		
	var copie: SaveData = ResourceLoader.load(chemin_source, "", ResourceLoader.CACHE_MODE_IGNORE)
	if copie == null:
		push_error("Sauvegarde illisible (slot %d)." % source)
		return false
	if not _assurer_dossier_sauvegardes():
		return false
		
	var nom_source := copie.nom_sauvegarde if not copie.nom_sauvegarde.is_empty() else "Partie %d" % source
	copie.nom_sauvegarde = _nom_de_copie(nom_source)
	_horodater(copie) # la copie est un nouveau fichier : elle est datée de maintenant
	
	var erreur := ResourceSaver.save(copie, chemin_slot(destination))
	if erreur != OK:
		push_error("Impossible de copier la sauvegarde (slot %d -> %d) : %s" % [source, destination, str(erreur)])
		return false
		
	print("Sauvegarde copiée : slot %d -> slot %d (%s)" % [source, destination, copie.nom_sauvegarde])
	return true


func supprimer_sauvegarde(slot: int) -> bool:
	if not slot_valide(slot):
		return false
		
	var chemin := chemin_slot(slot)
	if not FileAccess.file_exists(chemin):
		return false
		
	var erreur := DirAccess.remove_absolute(chemin)
	if erreur != OK:
		push_error("Impossible de supprimer la sauvegarde (slot %d) : %s" % [slot, str(erreur)])
		return false
		
	# Godot peut générer un fichier .uid à côté : on le retire aussi
	var chemin_uid := chemin + ".uid"
	if FileAccess.file_exists(chemin_uid):
		DirAccess.remove_absolute(chemin_uid)
		
	# Si on vient de supprimer la partie en cours, il n'y a plus de slot actif
	if slot == slot_actuel:
		slot_actuel = SLOT_AUCUN
		nom_sauvegarde_actuelle = ""
		
	print("Sauvegarde supprimée (slot %d)." % slot)
	return true


## --- OUTILS INTERNES ---

# Remplit les champs de résumé à partir des données de la sauvegarde
func _remplir_resume(save: SaveData) -> void:
	save.resume_personnages = save.guilde_personnages.size()
	save.resume_or = save.gold
	save.resume_niveau = 0
	for perso in save.guilde_personnages:
		save.resume_niveau = maxi(save.resume_niveau, perso.level)
		
	save.resume_equipe = "Aucune équipe"
	if save.index_equipe_active >= 0 and save.index_equipe_active < save.equipes.size():
		save.resume_equipe = save.equipes[save.index_equipe_active].nom_equipe


# Ajoute le suffixe "(copie)" sans dépasser la longueur maximale
func _nom_de_copie(nom: String) -> String:
	var suffixe := " (copie)"
	var base := nom
	if base.length() + suffixe.length() > LONGUEUR_NOM_MAX:
		base = base.substr(0, LONGUEUR_NOM_MAX - suffixe.length())
	return base + suffixe


# Horodate une sauvegarde : millisecondes Unix (tri) + date locale lisible
func _horodater(save: SaveData) -> void:
	save.horodatage_ms = int(Time.get_unix_time_from_system() * 1000.0)
	var maintenant := Time.get_datetime_dict_from_system(false) # heure locale
	save.date_texte = "%02d/%02d/%04d à %02d:%02d" % [maintenant.day, maintenant.month, maintenant.year, maintenant.hour, maintenant.minute]


## ⭐⭐ UN OBJET TROUVÉ SE RANGE ICI, EN UN SEUL ENDROIT — que ce soit sur une route, pendant la traversée
## d'une porte (voir changer_de_region) ou sur la table de route calme. Demande de l'auteur : « on la range
## dans l'inventaire d'un des personnages de l'équipe active au hasard (et on change le texte par
## Guerrier1 trouve : nom de l'objet) ».
##
## ⭐ Un membre VIVANT au hasard le reçoit (`Voyage.get_trouveur`) ; si personne ne peut le prendre, il part à
## la bourse de la guilde — qui reste le filet. Rend la ligne du journal, ou "" s'il n'y a rien à ranger.
##
## ⚠️⚠️ LA RÈGLE ÉTAIT DANS L'ÉCRAN (worldmap._ranger_un_objet_trouve) : elle est remontée ici quand la
## traversée d'une porte s'est mise à faire trouver des objets, elle aussi. Deux copies auraient divergé —
## c'est exactement ce qui a produit le défaut de reprise de partie.
func distribuer_objet_trouve(objet: FicheItem, membres: Array[FicheEntite]) -> String:
	if objet == null:
		return ""
	var trouveur := Voyage.get_trouveur(membres)
	if trouveur != null and trouveur.recevoir_item(objet):
		return "  %s trouve : %s." % [trouveur.nom, objet.get_nom_affiche()]
	inventaire_guilde.append(objet)
	return "  %s rangé dans la bourse de la guilde." % objet.get_nom_affiche()


## ⭐⭐⭐ FRANCHIR UNE PORTE VERS UNE AUTRE RÉGION (voir LiaisonRegion, et DefinitionsRegions qui dit
## lesquelles mènent quelque part). La carte change, l'équipe active arrive au lieu d'arrivée, la traversée
## prend son temps et fatigue, ce qui s'y trouve s'y trouve — puis la partie s'écrit.
##
## Rend `{ "logs": Array[String], "combat": TableDonjon|null, "statut_du_combat": String }` — le même genre de
## compte rendu que `Voyage.appliquer_evenement`, et pour la même raison : c'est l'ÉCRAN qui journalise et qui
## propose le combat (voir worldmap._on_liaison_pressee). ⚠️ Un dictionnaire VIDE veut dire « on n'est pas
## passé » : c'est ce que teste l'appelant.
##
## ⚠️⚠️ L'ARRIVÉE EST UN LIEU (`site_arrivee`) ET NON UN POINT LIBRE : tout le jeu sait situer une équipe À
## UN SITE (le voyage, le hub, « reprendre une exploration », le donjon) et rien d'autre. Un point dans le
## vide demanderait une seconde façon de situer les équipes dans tout le moteur.
func changer_de_region(liaison: LiaisonRegion) -> Dictionary:
	if liaison == null:
		return {}
	var arrivee := DefinitionsRegions.get_region(liaison.region_cible)
	if arrivee == null:
		# ⚠️⚠️ UNE PORTE QUI NE MÈNE NULLE PART EST UNE DONNÉE À CORRIGER, PAS UNE ERREUR D'EXÉCUTION : elle
		# ne se dessine même pas (voir DefinitionsRegions.get_liaisons_utilisables, qui l'écarte), et un
		# `push_error` ici ferait échouer le prochain test qui l'essaie exprès — la règle du projet est qu'un
		# push_error est un échec. On le DIT, sans casser.
		push_warning("Liaison « %s » : la région « %s » n'existe pas." % [liaison.nom, liaison.region_cible])
		return {}
	var site := arrivee.get_site(liaison.site_arrivee)
	if site == null:
		site = arrivee.get_site_de_depart()
	if site == null:
		push_warning("Liaison « %s » : aucun lieu d'arrivée dans la région « %s »." % [liaison.nom, arrivee.id])
		return {}

	var logs: Array[String] = []
	var combat: TableDonjon = null
	var statut: String = ""
	var or_gagne: int = 0
	# ⚠️ LA RÉGION QUE L'ON QUITTE, notée AVANT que `region` ne devienne celle d'arrivée : c'est elle qui
	# permet de retrouver, à l'arrivée, la porte qui ramène ici (voir _porte_de_retour_de).
	var region_quittee := region

	# ⭐⭐ LA TRAVERSÉE PREND SON TEMPS (LiaisonRegion.heures) : l'horloge avance et l'équipe fatigue comme sur
	# une route ordinaire. ⚠️ On ne tire RIEN de la table d'événements de la région d'arrivée : sa campagne ne
	# commence qu'une fois arrivé, et la traversée n'a que ce que la porte déclare (voir `evenements`).
	if liaison.heures > 0.0:
		var fatigue_avant := get_nom_fatigue_equipe()
		var aubes := avancer_le_temps(liaison.heures, Fatigue.PAR_HEURE_ROUTE)
		logs.append("— %s de route par « %s »." % [Voyage.get_texte_duree(liaison.heures), liaison.nom])
		if aubes > 0:
			logs.append("L'aube se lève en chemin : les capacités du jour reviennent.")
		if get_nom_fatigue_equipe() != fatigue_avant:
			var palier := get_palier_fatigue_equipe()
			logs.append("Fatigue — %s : %s" % [palier.nom, palier.description])

	region = arrivee
	site_actuel = site
	if equipe_active != null:
		# ⚠️⚠️ ON EFFACE LE TRAJET EN COURS PAR LA RÈGLE DU MOTEUR (Voyage.terminer), ET NON À LA MAIN : c'est
		# elle qui connaît TOUT ce qu'un trajet porte — dont `voyage_porte_id`, que la version à la main
		# oubliait, et qui laissait une équipe « en chemin » vers une porte qu'elle avait déjà franchie.
		Voyage.terminer(equipe_active)
		definir_site_equipe(equipe_active, site)
		# ⭐⭐⭐ ON SE POSE SUR LA PORTE DU RETOUR DE LA RÉGION D'ARRIVÉE — demande de l'auteur : « on arrive donc
		# sur le bouton de transition correspondant de l'autre région, seulement après on peut utiliser voyager
		# de nouveau pour se rendre au nouveau site de la nouvelle région ». L'équipe n'est donc à AUCUN lieu
		# (`site_actuel` reste vide : aucun service ne s'ouvre, et « Entrer » n'a rien à proposer) — elle se
		# tient sur la route, et c'est de là qu'elle repart vers un lieu.
		#
		# ⚠️ ET S'IL N'Y A PAS DE PORTE DE RETOUR, ON ARRIVE AU LIEU DÉCLARÉ (`site_arrivee`) : c'est le
		# comportement d'avant, et il reste le bon pour une région dont le retour n'est pas encore écrit — sans
		# lui, le voyage vers une région neuve n'aurait aucun point d'arrivée du tout.
		var porte_du_retour := _porte_de_retour_de(arrivee, region_quittee)
		# ⚠️⚠️ UNE PORTE SANS IDENTIFIANT NE PEUT PAS RETENIR UNE ÉQUIPE (voir LiaisonRegion.id) : on se pose
		# alors au lieu d'arrivée déclaré, comme avant. C'est ce qui arrive à une porte ancienne, écrite avant
		# que les portes n'aient un identifiant — et il vaut mieux arriver à un lieu que nulle part.
		if porte_du_retour != null and porte_du_retour.id.is_empty():
			porte_du_retour = null
		if porte_du_retour != null:
			equipe_active.porte_id = porte_du_retour.id
			site_actuel = null
			logs.append("Vous vous tenez à la porte « %s » : de là, vous pouvez rejoindre les lieux de la région." % porte_du_retour.nom)
		else:
			equipe_active.porte_id = ""
	else:
		site_actuel = site

	# ⭐⭐ CE QUI ARRIVE EN TRAVERSANT (LiaisonRegion.evenements) : les mêmes événements que sur une route, par
	# le même chemin (Voyage.appliquer_evenement). ⚠️ Le premier qui amène un combat l'emporte — comme sur une
	# étape de route, la bagarre interrompt le reste, et c'est l'écran qui la proposera.
	if not liaison.evenements.is_empty() and equipe_active != null:
		var membres: Array[FicheEntite] = equipe_active.membres
		for evenement in liaison.evenements:
			if evenement == null:
				continue
			var compte_rendu := Voyage.appliquer_evenement(evenement, membres)
			for ligne in compte_rendu["logs"]:
				logs.append(ligne)
			# ⚠️⚠️ L'OR ET LES OBJETS SONT RANGÉS ICI, PAR LE MOTEUR : c'était l'écran qui le faisait (voir
			# worldmap._faire_une_etape), et une traversée de porte les perdait silencieusement.
			or_gagne += int(compte_rendu["or"])
			for objet in compte_rendu["objets"]:
				var ligne_objet := distribuer_objet_trouve(objet, membres)
				if not ligne_objet.is_empty():
					logs.append(ligne_objet)
			if compte_rendu["rencontre"] != null and combat == null and not membres.is_empty():
				combat = compte_rendu["rencontre"]
				statut = str(compte_rendu.get("statut_du_combat", ""))

	if or_gagne != 0:
		gold = maxi(0, gold + or_gagne)
		logs.append("Bourse : %d po." % gold)

	logs.append("Vous arrivez dans %s — %s." % [arrivee.nom, temps.get_texte()])
	# ⭐ L'écriture : franchir une porte est un geste, et il vaut la peine d'être gardé tout de suite.
	sauvegarder_partie()
	return {"logs": logs, "combat": combat, "statut_du_combat": statut}


## Que montrerait-on pour cette équipe : la ville, le donjon, ou LA CARTE quand elle est en route.
##
## Elle vivait dans le hub (voir TownHub.scene_pour_equipe, qui délègue maintenant) — et c'est justement sa
## DIVERGENCE avec la règle de l'écran de chargement qui a créé le défaut signalé par l'auteur le 7 déc. 2026 :
## « si mon équipe est en chemin, en chargeant depuis le slot je me retrouve en ville, alors que par l'autosave
## je suis bien sur la carte, et il faut que je repasse par "partir en exploration" pour la retrouver ».
## ⚠️⚠️ Le hub avait été corrigé (voir le commentaire de sa méthode), l'écran de chargement ne l'avait pas
## été : une règle, deux copies, deux comportements. Il n'y en a plus qu'une, ici.
##
## ⭐⭐ L'ORDRE DES QUESTIONS EST LA RÈGLE : « est-elle en chemin ? » AVANT « où est-elle ? ». Une équipe en
## route garde le `site_id` du lieu qu'elle a QUITTÉ (c'est l'arrivée qui l'écrira) et ce lieu est presque
## toujours une ville — poser la question dans l'autre ordre la renvoie donc en ville, et il faut re-cliquer
## « Partir en exploration » pour la retrouver sur le chemin où elle était restée.
##
## ⚠️⚠️ ET « EN CHEMIN » NE SUFFIT PAS : une équipe ARRÊTÉE SUR UNE PORTE ne marche plus (voir
## PartyData.est_sur_la_route, qui est la vraie question) et son `site_id` est encore celui d'où elle vient —
## le plus souvent une ville, parfois dans une AUTRE région. Tant que ce test-ci ne lisait que
## `est_en_chemin`, la reprendre depuis le hub ramenait le joueur au hub, à des lieues de son équipe :
## « 1 équipe en exploration, je clique le bouton, l'équipe disparaît » (auteur, 7 déc. 2026).
func scene_pour_equipe(equipe: PartyData) -> String:
	if equipe != null and equipe.est_sur_la_route():
		return GameConstants.WORLDMAP
	var site := get_site_equipe(equipe)
	# ⭐⭐⭐ SUR LA CARTE, ON REVIENT SUR LA CARTE (voir PartyData.sur_la_carte) — MÊME SI le lieu devant lequel
	# l'équipe se tient est une VILLE : elle n'y est pas ENTRÉE, et l'envoyer au hub la faisait disparaître pour
	# le joueur (défaut signalé par l'auteur, 7 déc. 2026 : « quand je clique dessus, l'équipe est dissoute »).
	# ⚠️⚠️ LE DONJON GARDE SA RÈGLE, ET C'EST VOULU : l'auteur veut le donjon « qu'elle soit descendue ou restée
	# à l'entrée » — c'est le même endroit, et le donjon l'inscrit dedans en s'ouvrant. Le test ci-dessous écarte
	# donc le donjon, et lui seul.
	if equipe != null and equipe.sur_la_carte and (site == null or not site.est_un_donjon()):
		return GameConstants.WORLDMAP
	if site != null and site.est_une_ville():
		return GameConstants.TOWN_HUB
	if site != null and site.est_un_donjon():
		return GameConstants.DUNGEON_SCENE
	return GameConstants.WORLDMAP


func _scene_courante() -> String:
	var arbre := get_tree()
	if arbre == null:
		return ""
	var scene := arbre.current_scene
	if scene == null:
		return ""
	return scene.scene_file_path
