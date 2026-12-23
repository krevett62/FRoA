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
@export var nom_sauvegarde: String = "" # Nom donné par le joueur (modifiable)
## La date de la sauvegarde, en millisecondes Unix — c'est elle qui TRIE les slots.
@export var horodatage_ms: int = 0 # Millisecondes Unix : sert à trier les slots
## La même date, déjà mise en forme pour l'affichage (date locale).
@export var date_texte: String = "" # Date locale déjà formatée pour l'affichage
## Le chemin de la scène qui était jouée au moment de la sauvegarde : c'est là qu'on reprend.
@export var scene_courante: String = "" # Scène jouée lors de la sauvegarde (reprise)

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
## LES PERSONNAGES DE LA GUILDE : toutes les fiches créées, engagées dans une équipe ou non.
@export var guilde_personnages: Array[FicheEntite] = []
## LES ÉQUIPES de la partie, chacune avec son état (statut, position, voyage en cours).
@export var equipes: Array[PartyData] = []
## L'index, dans `equipes`, de l'équipe ACTIVE — celle que le joueur contrôle. -1 = aucune.
@export var index_equipe_active: int = -1 # -1 signifie qu'aucune équipe n'est active
## L'or de la partie.
@export var gold: int = 0
## ⭐⭐⭐ LES TROIS RESSOURCES DE LA PARTIE (camp, bricolage, composantes de sort) — demande de l'auteur :
## elles se comptent comme l'or et se sauvegardent comme lui. Un dictionnaire clé → quantité, dont les
## clés sont celles de `GameConstants.RESSOURCES` (une clé absente vaut zéro).
@export var ressources: Dictionary = {}
## LE SYSTÈME DE RÈGLES DE CETTE PARTIE (d20 ou d100). Un jeu n'en utilise qu'un, mais deux jeux
## différents partagent ce moteur : c'est donc une donnée de PARTIE, et elle se sauvegarde. Une
## sauvegarde d'avant ce champ retombe sur la valeur par défaut du code (GameConstants).
@export var systeme_de_regles: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES
## ⭐⭐⭐ LE MODE DE SAUVEGARDE DE CETTE PARTIE (voir GameConstants.ModeSauvegarde). Il vit ICI, dans la
## sauvegarde, et pas dans les options : le mode ne se change pas en cours de jeu, et deux parties du même
## joueur peuvent avoir le leur. ⚠️ Une sauvegarde d'avant ce champ n'en porte aucun et retombe donc sur
## HARDCORE — le comportement qu'elle avait.
@export var mode_sauvegarde: GameConstants.ModeSauvegarde = GameConstants.ModeSauvegarde.HARDCORE
## L'INVENTAIRE DE LA GUILDE : les objets que personne ne porte.
@export var inventaire_guilde: Array[FicheItem] = []
## ⭐ LES BOUTIQUES DE LA PARTIE : l'ÉTAT de chacune (rayons entamés, ce qu'on lui a vendu), par
## identifiant de définition (voir Boutique et GameState.get_boutique). Une sauvegarde d'avant ce
## champ n'en a aucun : la première visite les recrée depuis leur définition.
@export var boutiques: Array[Boutique] = []
## Les coffres DÉJÀ OUVERTS, par clé de case (« id_etage:x,y ») : un coffre vidé le reste.
@export var coffres_ouverts: Array[String] = []
## Les BOSS déjà vaincus, par identifiant : un boss ne se relève pas.
@export var boss_vaincus: Array[String] = []
## Les cases déjà EXPLORÉES, par clé de case (« id_etage:x,y »).
@export var cases_explorees: Array[String] = [] # Format "id_etage:x,y"
## Les PIÈGES déjà déclenchés, par clé de case (même format) : un piège ne repique pas.
@export var pieges_declenches: Array[String] = [] # Même format : un piège ne repique pas
## ⭐⭐⭐ CE QUE LA PARTIE SAIT DES CRÉATURES (demande de l'auteur, 8 déc. 2026 : « il faudra mémoriser au
## niveau de la partie »). Un dictionnaire `identifiant de la créature → rang de connaissance atteint`
## (1 à 4, voir `Identification` et `GameConstants.IDENTIFICATION_SEUILS`).
##
## ⚠️ C'EST UNE DONNÉE DE PARTIE, pas de personnage : le savoir reste acquis à l'équipe qui l'a gagné, et
## il survit à la mort comme au remplacement d'un membre — c'est une connaissance du JOUEUR.
## Une sauvegarde d'avant ce champ n'en porte aucun : `GameState.charger_partie` lui donne un
## dictionnaire vide, et tout est à redécouvrir — ce qui est exactement ce que vivait cette partie-là.
@export var bestiaire: Dictionary = {}
## ⭐⭐⭐ LES QUÊTES DE LA PARTIE (10 déc. 2026) : `identifiant de la quête → { statut, progres,
## heure_limite }`, la forme complète étant décrite dans `GameState.quetes` et tenue par `Quetes`.
##
## ⚠️ C'EST UNE DONNÉE DE PARTIE, comme le bestiaire : le progrès d'une quête ne se divise pas entre les
## équipes (décision de l'auteur : « les équipes sont indépendantes mais appartiennent à la même
## partie/guilde »), et il survit donc à la dissolution d'une équipe comme à la mort d'un personnage.
## Une sauvegarde d'avant ce champ n'en porte aucun : la partie a toutes ses quêtes à prendre, ce qui est
## exactement l'état où elle était.
@export var quetes: Dictionary = {}
## ⭐⭐ CE QUE LES QUÊTES ONT RACONTÉ, DANS L'ORDRE (voir `Quetes._noter` et `GameState.journal_des_quetes`) :
## le journal des quêtes, rempli par le guichet lui-même. Une donnée de PARTIE, comme le progrès.
@export var journal_des_quetes: Array[String] = []
## ⭐⭐ QUAND ON A TENTÉ D'IDENTIFIER CHAQUE OBJET (demande de l'auteur, 8 déc. 2026 : « on ne peut tenter
## qu'une identification (sur un même objet) toutes les 24h ») — `clé de l'objet → minutes de jeu de la
## dernière tentative` (voir `Identification._cle_d_un_objet`).
## ⚠️ SANS CE CHAMP, LE DÉLAI S'OUBLIAIT AU CHARGEMENT : on rechargeait sa partie et l'on retentait
## aussitôt — le délai ne valait que pour la session en cours. C'est ce que l'auteur a tranché (« 4 ok »).
@export var tentatives_identification: Dictionary = {}
## Ce qu'une FOUILLE a révélé, par clé de case : un piège, un passage secret.
@export var cases_revelees: Array[String] = [] # Choses révélées par une fouille (piège, passage)
## Pièges DÉSAMORCÉS (même format) : le mécanisme est mort, la case est sûre pour de bon.
@export var pieges_desamorces: Array[String] = []
## Serrures OUVERTES (même format) : une porte crochetée le reste, un coffre forcé aussi.
@export var serrures_ouvertes: Array[String] = []
## Butins CACHÉS trouvés (même format) : le double fond d'un coffre ne se trouve qu'une fois.
@export var butins_caches_trouves: Array[String] = []
## Heure du DERNIER USAGE d'un placeable (même format → minutes de jeu) : un autel à usage unique ou
## à délai s'en souvient d'une partie à l'autre. Voir `FichePlaceable.usage_unique`.
##
## ⭐ FORME : `{ String: float }`
##    • CLÉ — la clé de case du placeable, en String, du même format que les autres listes
##      (« id_etage:x,y », voir GameState._cle_de_case).
##    • VALEUR — l'heure du dernier usage, un float EN MINUTES DE JEU (voir
##      `GameState.get_minutes_de_jeu`) ; une clé ABSENTE veut dire « jamais utilisé ».
@export var usages_placeables: Dictionary = {}
## ⭐ LES USAGES DES POINTS D'INTÉRÊT (les lieux de type SITE) : même forme et même intention que juste
## au-dessus — une donnée de PARTIE, jamais d'équipe.
##    • CLÉ — l'identifiant du site (`FicheSite.id`).
##    • VALEUR — l'heure du dernier usage, un float EN MINUTES DE JEU ; une clé ABSENTE = jamais utilisé.
@export var usages_sites: Dictionary = {}
## ⭐ LES LIEUX ÉTEINTS PAR UN ÉCHEC (voir FicheSite.echec_desactive_le_site et
## GameState.sites_desactives) : des identifiants, rien de plus — la fiche dit ce qu'elle ferme, la partie
## retient ce qui est fermé.
@export var sites_desactives: Dictionary = {}
## ⭐⭐⭐ LE BUTIN QUI ATTEND SON COMBAT (décision de l'auteur : « je trouve plus logique d'avoir le combat
## avant le butin ») : l'IDENTIFIANT du point d'intérêt dont le gain n'est pas encore ramassé, et le résultat
## du dernier combat. Les deux voyagent ensemble — le second dit si le premier se ramasse (voir
## `GameState._livrer_le_butin_attendu`).
## ⚠️ Sauvegardés, parce que le joueur peut sauvegarder depuis l'écran de victoire, avant même d'être revenu
## sur la carte : sans eux, le butin serait perdu.
@export var butin_en_attente: String = ""
## Le résultat du dernier combat : c'est lui qui dit si le butin de `butin_en_attente` se ramasse.
@export var dernier_combat_gagne: bool = false
## ⭐⭐⭐ LES ENTRÉES DE DONJON DÉJÀ TROUVÉES (« les points E ») : une donnée de PARTIE, jamais d'équipe —
## les découvrir avec une équipe les rend connues pour toutes les suivantes, et elles survivent au disband.
##
## ⭐ FORME : `{ String: Array[Dictionary] }`
##    • CLÉ — l'identifiant du donjon (`FicheSite.id`), et non la ressource : un donjon renommé reste
##      retrouvable, comme `site_actuel_id` juste en dessous ;
##    • VALEUR — ses entrées connues, dans l'ordre où on les a trouvées, chacune
##      `{ "etage": String, "case": Vector2i }` — l'étage par le CHEMIN de sa ressource, comme
##      `PartyData.map` (voir EntreesDonjon, qui est le seul à écrire et à lire ce dictionnaire).
##
## Une sauvegarde d'avant ce champ n'en a aucune : le premier point se débloquera en descendant, et le
## bouton « Entrer » se comporte comme avant.
@export var entrees_debloquees: Dictionary = {}
## Lieu où se trouvait le joueur (FicheSite.id). Vide = on reprendra au site de départ.
## On garde l'IDENTIFIANT et non la ressource : un site renommé ou déplacé reste retrouvable.
@export var site_actuel_id: String = ""
## ⭐⭐⭐ LA RÉGION (la carte) DE LA PARTIE, par son identifiant (voir FicheRegion et DefinitionsRegions). Deux
## zones ont chacune leur carte, leur échelle et leurs événements : c'est donc une donnée de PARTIE, comme
## le lieu.
@export var region_id: String = ""
## La ville de la guilde : là où l'on gère, recrute et dort, même quand toutes les équipes
## sont sur le terrain (voir GameState.get_ville_guilde). Vide = le site de départ.
@export var ville_guilde_id: String = ""
## L'horloge du jeu (jour et heure).
@export var temps: TempsJeu = null
