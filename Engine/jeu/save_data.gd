class_name SaveData
extends Resource

## Version du format de sauvegarde.
## À incrémenter si la structure change, pour pouvoir migrer les vieilles sauvegardes.
##
## ⭐ 3 : le MODE DE SAUVEGARDE de la partie (voir mode_sauvegarde). Les sauvegardes en version 2 sont
## HARDCORE — c'est ce qu'elles étaient — et se rechargent sans rien changer.
## ⭐ 4 : LES PV MAXIMUM. Le champ `pv_max` porte désormais la BASE (la somme des dés de vie), et la
## Constitution s'ajoute à la lecture (« niveau × modificateur », voir FicheEntite.get_pv_de_constitution).
## ⚠️ Les parties écrites AVANT portent encore la Constitution cuite dedans, une fois par niveau : elles
## la retirent UNE fois au chargement (voir FicheEntite.recalculer_les_pv_d20).
const VERSION_ACTUELLE: int = 4

## ⭐⭐⭐ LA VERSION OÙ LES PV ONT CHANGÉ DE SENS (9 déc. 2026). Le chargement compare avec `<` : une partie
## de cette version-là, ou d'une plus récente, a déjà la bonne base et ne doit surtout pas être retouchée
## — recommencer la soustraction à chaque chargement finirait par vider les points de vie.
const VERSION_SANS_CONSTITUTION_DANS_LES_PV: int = 4

# ==============================================================================
# MÉTADONNÉES (affichées dans la liste des sauvegardes, sans charger la partie)
# ==============================================================================

@export_group("Métadonnées")
@export var version: int = VERSION_ACTUELLE
@export var nom_sauvegarde: String = "" # Nom donné par le joueur (modifiable)
@export var horodatage_ms: int = 0 # Millisecondes Unix : sert à trier les slots
@export var date_texte: String = "" # Date locale déjà formatée pour l'affichage
@export var scene_courante: String = "" # Scène jouée lors de la sauvegarde (reprise)

@export_group("Résumé")
@export var resume_equipe: String = ""
@export var resume_personnages: int = 0
@export var resume_niveau: int = 0
@export var resume_or: int = 0

# ==============================================================================
# DONNÉES DE PARTIE
# ==============================================================================

@export_group("Données de partie")
@export var guilde_personnages: Array[FicheEntite] = []
@export var equipes: Array[PartyData] = []
@export var index_equipe_active: int = -1 # -1 signifie qu'aucune équipe n'est active
@export var gold: int = 0
## ⭐⭐⭐ LES TROIS RESSOURCES DE LA PARTIE (camp, bricolage, composantes de sort) — demande de l'auteur :
## elles se comptent comme l'or et se sauvegardent comme lui. Un dictionnaire clé → quantité, dont les
## clés sont celles de `GameConstants.RESSOURCES`. Une sauvegarde d'avant ce champ n'en porte aucune :
## `GameState.charger_partie` lui donne alors celles de départ.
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
@export var inventaire_guilde: Array[FicheItem] = []
## ⭐ LES BOUTIQUES DE LA PARTIE : l'ÉTAT de chacune (rayons entamés, ce qu'on lui a vendu), par
## identifiant de définition (voir Boutique et GameState.get_boutique). Une sauvegarde d'avant ce
## champ n'en a aucun : la première visite les recrée depuis leur définition.
@export var boutiques: Array[Boutique] = []
@export var coffres_ouverts: Array[String] = []
@export var boss_vaincus: Array[String] = []
@export var cases_explorees: Array[String] = [] # Format "id_etage:x,y"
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
## ⭐⭐ QUAND ON A TENTÉ D'IDENTIFIER CHAQUE OBJET (demande de l'auteur, 8 déc. 2026 : « on ne peut tenter
## qu'une identification (sur un même objet) toutes les 24h ») — `clé de l'objet → minutes de jeu de la
## dernière tentative` (voir `Identification._cle_d_un_objet`).
## ⚠️ SANS CE CHAMP, LE DÉLAI S'OUBLIAIT AU CHARGEMENT : on rechargeait sa partie et l'on retentait
## aussitôt — le délai ne valait que pour la session en cours. C'est ce que l'auteur a tranché (« 4 ok »).
@export var tentatives_identification: Dictionary = {}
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
## ⭐⭐⭐ LE BUTIN QUI ATTEND SON COMBAT (décision de l'auteur : « je trouve plus logique d'avoir le combat
## avant le butin ») : l'IDENTIFIANT du point d'intérêt dont le gain n'est pas encore ramassé, et le résultat
## du dernier combat. Les deux voyagent ensemble — le second dit si le premier se ramasse (voir
## `GameState._livrer_le_butin_attendu`).
## ⚠️ Sauvegardés, parce que le joueur peut sauvegarder depuis l'écran de victoire, avant même d'être revenu
## sur la carte : sans eux, le butin serait perdu.
@export var butin_en_attente: String = ""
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
## le lieu. ⚠️ Une sauvegarde d'avant ce champ n'en porte aucun : elle retombe sur le région par défaut du
## projet, celui qu'elle utilisait déjà.
@export var region_id: String = ""
## La ville de la guilde : là où l'on gère, recrute et dort, même quand toutes les équipes
## sont sur le terrain (voir GameState.get_ville_guilde). Vide = le site de départ.
@export var ville_guilde_id: String = ""
## L'horloge du jeu (jour et heure). Nulle dans une sauvegarde d'avant l'horloge : le jeu
## repart alors au premier jour (voir GameState.charger_partie).
@export var temps: TempsJeu = null
