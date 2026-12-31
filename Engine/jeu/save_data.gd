class_name SaveData
extends Resource

## Version du format de sauvegarde.
## À incrémenter si la structure change.
const VERSION_ACTUELLE: int = 3

# ==============================================================================
# MÉTADONNÉES (affichées dans la liste des sauvegardes, sans charger la partie)
# ==============================================================================

@export_group("Métadonnées")
## La version du FORMAT de cette sauvegarde (`VERSION_ACTUELLE`) : elle dit comment relire le fichier.
@export var version: int = VERSION_ACTUELLE
## Le nom que le joueur a donné à cette sauvegarde (modifiable depuis la liste des slots).
@export var nom_sauvegarde: String = ""
## La date de la sauvegarde, en millisecondes Unix — c'est elle qui TRIE les slots.
@export var horodatage_ms: int = 0
## La même date, déjà mise en forme pour l'affichage (date locale).
@export var date_texte: String = ""
## Le chemin de la scène qui était jouée au moment de la sauvegarde : c'est là qu'on reprend.
@export var scene_courante: String = ""

@export_group("Résumé")
## Le nom de l'équipe active, en clair, pour la ligne de la liste des sauvegardes.
@export var resume_equipe: String = ""
## Le nombre de personnages de la partie, pour la liste.
@export var resume_personnages: int = 0
## Le niveau à montrer dans la liste des sauvegardes.
@export var resume_niveau: int = 0
## L'or de la partie, montré dans la liste des sauvegardes.
@export var resume_or: int = 0

# ==============================================================================
# DONNÉES DE PARTIE
# ==============================================================================

@export_group("Données de partie")
## Les personnages de la guilde : toutes les fiches créées, engagées dans une équipe ou non.
@export var guilde_personnages: Array[FicheEntite] = []
## Les équipes de la partie, chacune avec son état (statut, position, voyage en cours).
@export var equipes: Array[PartyData] = []
## L'index, dans `equipes`, de l'équipe ACTIVE — celle que le joueur contrôle. -1 = aucune.
@export var index_equipe_active: int = -1
## L'or de la partie.
@export var gold: int = 0
## Les trois ressources de la partie (camp, bricolage, composantes de sort) : un dictionnaire clé → quantité,
## clés des fiches `FicheRessource` (une clé absente vaut zéro).
@export var ressources: Dictionary = {}
## Le système de règles de cette partie (d20 ou d100) : deux jeux partagent ce moteur, c'est donc une donnée
## de PARTIE. Une sauvegarde d'avant ce champ retombe sur la valeur par défaut (GameConstants).
@export var systeme_de_regles: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES
## Le mode de sauvegarde de cette partie (voir GameConstants.ModeSauvegarde) : il vit ici, dans la sauvegarde,
## et pas dans les options, car il ne se change pas en cours de jeu. Une sauvegarde d'avant ce champ retombe
## sur HARDCORE.
@export var mode_sauvegarde: GameConstants.ModeSauvegarde = GameConstants.ModeSauvegarde.HARDCORE
## L'inventaire de la guilde : les objets que personne ne porte.
@export var inventaire_guilde: Array[FicheItem] = []
## Les boutiques de la partie : l'ÉTAT de chacune (rayons entamés, ce qu'on lui a vendu), par identifiant de
## définition (voir Boutique et GameState.get_boutique). Une sauvegarde d'avant ce champ les recrée depuis leur
## définition à la première visite.
@export var boutiques: Array[Boutique] = []
## Les coffres DÉJÀ OUVERTS, par clé de case (« id_etage:x,y ») : un coffre vidé le reste.
@export var coffres_ouverts: Array[String] = []
## Les BOSS déjà vaincus, par identifiant : un boss ne se relève pas.
@export var boss_vaincus: Array[String] = []
## Les cases déjà explorées, par clé de case (« id_etage:x,y »).
@export var cases_explorees: Array[String] = []
## Les pièges déjà déclenchés, par clé de case (même format) : un piège ne repique pas.
@export var pieges_declenches: Array[String] = []
## Ce que la partie sait des créatures : `identifiant de la créature → rang de connaissance atteint` (1 à 4,
## voir `Identification` et `GameConstants.IDENTIFICATION_SEUILS`).
##
## Donnée de PARTIE, pas de personnage : le savoir reste acquis à l'équipe qui l'a gagné et survit à la mort
## comme au remplacement d'un membre. Une sauvegarde d'avant ce champ n'en porte aucun :
## `GameState.charger_partie` lui donne un dictionnaire vide.
@export var bestiaire: Dictionary = {}
## Les quêtes de la partie : `identifiant de la quête → { statut, progres, heure_limite }`, forme complète
## décrite dans `GameState.quetes` et tenue par `Quetes`.
##
## Donnée de PARTIE, comme le bestiaire : le progrès d'une quête ne se divise pas entre les équipes (elles
## appartiennent toutes à la même partie) et survit à la dissolution d'une équipe comme à la mort d'un
## personnage. Une sauvegarde d'avant ce champ a toutes ses quêtes à prendre.
@export var quetes: Dictionary = {}
## Ce que les quêtes ont raconté, dans l'ordre (voir `Quetes._noter` et `GameState.journal_des_quetes`) :
## une donnée de PARTIE, comme le progrès.
@export var journal_des_quetes: Array[String] = []
## Quand on a tenté d'identifier chaque objet : `clé de l'objet → minutes de jeu de la dernière tentative`
## (voir `Identification._cle_d_un_objet`). Sans ce champ, le délai s'oubliait au chargement.
@export var tentatives_identification: Dictionary = {}
## Ce qu'une FOUILLE a révélé, par clé de case : un passage secret, un placeable caché.
@export var cases_revelees: Array[String] = []
## Les PIÈGES repérés par une inspection active (même format, état distinct des autres choses cachées).
@export var pieges_reveles: Array[String] = []
## Pièges DÉSAMORCÉS (même format) : le mécanisme est mort, la case est sûre pour de bon.
@export var pieges_desamorces: Array[String] = []
## Serrures OUVERTES (même format) : une porte crochetée le reste, un coffre forcé aussi.
@export var serrures_ouvertes: Array[String] = []
## Butins CACHÉS trouvés (même format) : le double fond d'un coffre ne se trouve qu'une fois.
@export var butins_caches_trouves: Array[String] = []
## Heure du dernier usage d'un placeable : un autel à usage unique ou à délai s'en souvient d'une partie à
## l'autre. Voir `FichePlaceable.usage_unique`.
##
## FORME : `{ String: float }` — clé = clé de case du placeable (« id_etage:x,y », voir
## GameState._cle_de_case) ; valeur = heure du dernier usage, en minutes de jeu (voir
## `GameState.get_minutes_de_jeu`) ; une clé absente veut dire « jamais utilisé ».
@export var usages_placeables: Dictionary = {}
## Les usages des points d'intérêt (les lieux de type SITE), même forme que juste au-dessus — une donnée de
## PARTIE : clé = l'identifiant du site (`FicheSite.id`), valeur = heure du dernier usage en minutes de jeu.
@export var usages_sites: Dictionary = {}
## Les lieux éteints par un échec (voir FicheSite.echec_desactive_le_site et GameState.sites_desactives) : des
## identifiants — la fiche dit ce qu'elle ferme, la partie retient ce qui est fermé.
@export var sites_desactives: Dictionary = {}
## Le butin qui attend son combat : l'IDENTIFIANT du point d'intérêt dont le gain n'est pas encore ramassé, et
## le résultat du dernier combat. Les deux voyagent ensemble — le second dit si le premier se ramasse (voir
## `GameState._livrer_le_butin_attendu`). Sauvegardés, car on peut sauvegarder depuis l'écran de victoire.
@export var butin_en_attente: String = ""
## Le résultat du dernier combat : c'est lui qui dit si le butin de `butin_en_attente` se ramasse.
@export var dernier_combat_gagne: bool = false
## Les entrées de donjon déjà trouvées (« les points E ») : une donnée de PARTIE, jamais d'équipe.
##
## FORME : `{ String: Array[Dictionary] }` — clé = l'identifiant du donjon (`FicheSite.id`), et non la
## ressource, pour qu'un donjon renommé reste retrouvable ; valeur = ses entrées connues, dans l'ordre de
## découverte, chacune `{ "etage": String, "case": Vector2i }`, l'étage par le CHEMIN de sa ressource comme
## `PartyData.map` (voir EntreesDonjon, seul à écrire et lire ce dictionnaire). Une sauvegarde d'avant ce champ
## n'en a aucune.
@export var entrees_debloquees: Dictionary = {}
## Lieu où se trouvait le joueur (FicheSite.id). Vide = on reprendra au site de départ.
## On garde l'IDENTIFIANT et non la ressource : un site renommé ou déplacé reste retrouvable.
@export var site_actuel_id: String = ""
## La région (la carte) de la partie, par son identifiant (voir FicheRegion et DefinitionsRegions) : deux zones
## ont chacune leur carte, leur échelle et leurs événements — donc une donnée de PARTIE, comme le lieu.
@export var region_id: String = ""
## La ville de la guilde : là où l'on gère, recrute et dort, même quand toutes les équipes
## sont sur le terrain (voir GameState.get_ville_guilde). Vide = le site de départ.
@export var ville_guilde_id: String = ""
## L'horloge du jeu (jour et heure).
@export var temps: TempsJeu = null
