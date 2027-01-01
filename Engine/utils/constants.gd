class_name GameConstants
extends RefCounted

# Scenes
const MENU_PRINCIPAL: String = "res://Scenes/Menu/menu_principal.tscn"
const SAVE_SLOTS: String = "res://Scenes/Menu/save_slots.tscn"
const OPTIONS: String = "res://Scenes/Menu/options_screen.tscn"
const TOWN_HUB: String = "res://Scenes/Hub/town_hub.tscn"
const TAVERN_HUB: String = "res://Scenes/Hub/tavern_screen.tscn"
const INN_HUB: String = "res://Scenes/Hub/inn_screen.tscn"
const MARKET_HUB: String = "res://Scenes/Hub/market_screen.tscn"
const TEMPLE_HUB: String = "res://Scenes/Hub/temple_screen.tscn"
const TRAINING_GROUNDS: String = "res://Scenes/Hub/training_grounds.tscn"
const WORLDMAP: String = "res://Scenes/World/worldmap.tscn"
const BATTLE_SCREEN: String = "res://Scenes/Battle/combat.tscn"
## Seconde scène de combat, montée à côté de l'écran classique. C'est `COMBAT_SUR_LE_PLATEAU`, plus bas, qui
## décide laquelle des deux une partie ouvre.
const BATTLE_SCREEN_TACTIQUE: String = "res://Scenes/Battle/combat_tactical.tscn"
const DEBUG_COMBAT: String = "res://Scenes/Debug/combat_debug.tscn"
const DUNGEON_SCENE: String = "res://Scenes/Dungeon/dungeon.tscn"
# Constants
const MAX_EQUIPES: int = 4
const MAX_CHARACTERS: int = 20
const MAX_LEVEL: int = 500
const MAX_UNIT_SIZE: int = 9999
const MAX_ATTRIBUTES: int = 100
const BASE_CRIT_MULTIPLIER: float = 1.5
## Majoration du modificateur de dégâts d'une arme tenue à DEUX MAINS : le personnage y ajoute
## 1,5 × le modificateur de la caractéristique de l'arme.
const BONUS_DEGATS_DEUX_MAINS: float = 0.5
## Ce que la MAIN SECONDAIRE apporte à ses dégâts (d20 seulement, voir FicheEntite) : la moitié du
## modificateur de la caractéristique de l'arme légère.
const BONUS_DEGATS_MAIN_SECONDAIRE: float = 0.5

## Où l'équipe est envoyée quand on part en exploration :
##   • une SCENE (le défaut) : on ouvre cet écran, l'équipe part de la ville — WORLDMAP pour jouer normalement ;
##   • l'IDENTIFIANT D'UN LIEU (« cryptes_cendregarde », celui d'une FicheSite) : l'équipe y est TÉLÉPORTÉE d'un
##     coup et l'écran du lieu s'ouvre — outil pour éprouver une zone précise sans y marcher.
const LIEU_DE_DEPART: String = WORLDMAP

## Le menu de debug, caché derrière cette constante. À `true`, la touche F10 ouvre une petite fenêtre par-dessus
## n'importe quel écran — combat compris : la fiche de chaque membre de l'équipe active (on y écrit tout ce qu'une
## fiche accepte) et le téléport de l'équipe vers n'importe quel lieu, ou sur la carte du monde.
## C'est un outil de DÉVELOPPEMENT : à `false`, plus rien n'existe dans le jeu — ni touche, ni fenêtre.
const DEBUG_ENABLED: bool = true

## Les avantages contre les peuples vivent sur les fiches : `EffetConditionnel`, une entrée par (condition + effets),
## portée par `FicheItem.effets_conditionnels` et `FicheCapacite.effets_conditionnels`, lue une seule fois par coup
## par `BonusConditionnels`. Le vocabulaire est race, classe, catégorie SRPG ; « fort / faible » est un champ de l'entrée.

## Le vocabulaire du triangle des armes (SRPG) : des CHAÎNES, pas un `enum`, pour qu'une catégorie ajoutée au
## milieu ne re-pointe pas en silence un `.tres` (un énuméré garde l'index de ses valeurs, voir `ModeDeCombat`
## plus bas). L'ordre n'importe donc pas.
##
## Les trois champs qui lisent cette liste (`FicheItem`, `FicheCapacite`, `EffetConditionnel`) la proposent dans
## leur menu par `_validate_property` (voir `MenusDeLInspecteur`) : pour élargir, ajouter le mot ici et rien
## d'autre. La comparaison ne devine rien et les accents comptent : une faute fait juste que l'avantage ne se
## déclenche jamais.
##
## L'annotation n'est qu'une aide à la SAISIE : la valeur rangée reste une chaîne, le jeu ne refuse rien.
## Les éléments (feu, eau, vent, terre, sacré, sombre) sont des catégories de triangle, pas d'animation : une
## incantation se dessine en « magie », pour le prêtre comme pour le mage.
const CATEGORIES_SRPG: Array[String] = ["épée", "lance", "hache", "arc", "feu", "eau", "vent", "terre", "sacré", "sombre", "hachette", "magie", "couteau", "bâton"]

## Les familles d'armes du d20, pendant de `CATEGORIES_SRPG` : les deux listes ne se mélangent pas, celle du
## SRPG décide du triangle et de l'animation, celle-ci de ce qu'une classe SAIT manier.
##
## `FicheItem.d20_categories` en porte une ou plusieurs (un « OU ») et une CLASSE y puise les armes qu'elle
## maîtrise. Les quatre champs qui lisent cette liste (`FicheItem.d20_categories`,
## `DefinitionClasse.armes_maitrisees`, `DefinitionRace.armes_maitrisees`, `EffetCapacite.categories`) la
## proposent par `_validate_property` (voir `MenusDeLInspecteur`) : il n'y a qu'ici à élargir.
##
## Aide à la SAISIE seulement : une chaîne inattendue reste permise. Une case VIDE n'appartient à aucune famille.
const CATEGORIES_D20: Array[String] = ["épée", "hache", "masse", "marteau", "dague", "lance", "arme d'hast", "bâton", "arc", "arbalète", "fronde", "sarbacane", "fléau", "fouet", "faucille", "pic", "dard", "filet", "exotique"]

## Le vocabulaire des types d'un effet : ce contre quoi un bonus de sauvegarde compte (« +2 contre le feu ») et
## l'étiquette qu'un effet se donne (`EffetCapacite.types` / `FicheCapacite.types`, lus par
## `ReglesCombat.types_de_l_effet`). Le moteur en déduit déjà la moitié (type de dégâts, état posé et sa famille,
## « spell » ou « objet » selon la catégorie) : la liste ne porte que les mots ÉCRITS À LA MAIN.
##
##   • LES TYPES DE DÉGÂTS, en minuscules — les mêmes mots que `TypeDegats` (« FEU » → « feu »), sans `AUCUN` que le
##     moteur n'ajoute jamais à un effet ;
##   • LES DEUX MOTS DE CATÉGORIE posés par le moteur : « spell » (« Sort ») et « objet » (« Objet »).
##
## Les identifiants d'ÉTATS (« poison », « fear »…) n'y sont pas : ils viennent du catalogue `Resources/Statuts`.
## SIX champs les proposent à la saisie, sans recopie : `Statuts.get_vocabulaire_des_types_d_effet()` pour
## `FicheCapacite.types`, `EffetCapacite.types` (ce que l'effet EST) et `EffetCapacite.types_vises` (ce qu'il VISE),
## `Statuts.get_vocabulaire_du_bonus_de_sauvegarde()` — la même liste plus le mot « tout » — pour les clés de
## `bonus_sauvegarde_contre` d'une CLASSE, d'une RACE et d'un OBJET, dans leur `_validate_property` (voir
## `MenusDeLInspecteur`). Un `_validate_property` reste sans effet sur un script sans `@tool`.
##
## Aide à la SAISIE, pas un verrou : une chaîne inattendue reste permise, comme pour les catégories d'armes.
const TYPES_D_EFFET: Array[String] = [
	"tranchant", "perforant", "contondant", "feu", "froid", "acide", "electricite", "force", "magique",
	"sacre", "necrotique", "soin", "poison", "physique", "energie", "eau", "terre", "air", "gravite",
	"lumiere", "psychique", "bio", "mechanique", "mort_vivant", "destruction", "arme", "sonique",
	"spell", "objet",
]

## Les palettes de tissu : la variété de couleur d'une unité.
##
## Le shader `Assets/Shaders/teinte_du_tissu.gdshader` ne touche QUE la famille de teinte du tissu (le bleu de
## l'armure) et garde la saturation et la luminosité de chaque pixel : les ombres et les reflets survivent.
##
## On n'écrit ici que la COULEUR voulue, une par variante : `FicheEntite.palette` en choisit une par son NUMÉRO
## (la première = « aucune », qui ne change rien) et `AnimationsDeCreature.appliquer_la_palette` la pose. Les
## palettes d'origine diffèrent d'une classe à l'autre (le bleu du Warrior est `#3030C0`, celui du chevalier
## `#4058A0`) : on vise une TEINTE, voir `TEINTE_DU_TISSU_D_ORIGINE`. Le shader ne lit de la couleur voulue que
## son canal de teinte (`vec3(vise.x, tsv.y, tsv.z)`), donc deux couleurs de même teinte rendent le même tissu :
## ce sont des TEINTES NOUVELLES, jamais des nuances d'une teinte déjà prise. Seules des couleurs SATURÉES
## conviennent : un gris, un blanc ou un noir n'ont pas de teinte.
##
## On ajoute toujours À LA FIN, jamais au milieu : le NUMÉRO d'une variante est écrit dans les `.tres` (fiches du
## catalogue et placements de monstre), donc insérer une couleur au milieu recolorerait en silence.
const PALETTES_DE_TISSU: Array[Color] = [
	Color(0.0, 0.0, 0.0),      # 0  — AUCUNE : le sprite garde ses couleurs (le défaut, et tout le catalogue)
	Color(0.75, 0.19, 0.16),   # 1  — Rouge       (teinte 0,008)
	Color(0.48, 0.13, 0.19),   # 2  — Bordeaux    (teinte 0,971)
	Color(0.82, 0.44, 0.13),   # 3  — Orange      (teinte 0,075)
	Color(0.78, 0.63, 0.19),   # 4  — Or          (teinte 0,124)
	Color(0.54, 0.54, 0.13),   # 5  — Olive       (teinte 0,167)
	Color(0.18, 0.55, 0.24),   # 6  — Vert        (teinte 0,360)
	Color(0.12, 0.62, 0.48),   # 7  — Émeraude    (teinte 0,453)
	Color(0.13, 0.63, 0.69),   # 8  — Turquoise   (teinte 0,518)
	Color(0.25, 0.41, 0.88),   # 9  — Bleu        (teinte 0,624)
	Color(0.42, 0.25, 0.69),   # 10 — Violet      (teinte 0,731)
	Color(0.69, 0.19, 0.56),   # 11 — Magenta     (teinte 0,877)
	Color(0.54, 0.35, 0.19),   # 12 — Brun        (teinte 0,076 — la même que l'orange)
	Color(0.55, 0.85, 0.20),   # 13 — Vert pomme  (teinte 0,244)
	Color(0.30, 0.85, 0.19),   # 14 — Vert tendre (teinte 0,306)
	Color(0.18, 0.85, 0.49),   # 15 — Menthe      (teinte 0,410)
	Color(0.25, 0.65, 0.92),   # 16 — Bleu ciel   (teinte 0,567)
	Color(0.33, 0.28, 0.88),   # 17 — Indigo      (teinte 0,681)
	Color(0.65, 0.18, 0.72),   # 18 — Pourpre     (teinte 0,812)
	Color(0.90, 0.35, 0.55),   # 19 — Rose        (teinte 0,939)
]

## Les noms des variantes, dans le même ordre que les couleurs : c'est ce que l'inspecteur propose dans le menu
## « palette », lu par `FicheEntite.palette` et `UniteStrategique.palette` (voir `MenusDeLInspecteur`).
##
## Autant de noms que de couleurs, dans le même ordre : c'est ce qui empêche le menu de proposer « Violet » pour un
## rose. On ajoute à la fin, jamais au milieu (même règle que les couleurs ci-dessus).
const NOMS_DES_PALETTES: Array[String] = [
	"Aucune", "Rouge", "Bordeaux", "Orange", "Or", "Olive", "Vert", "Émeraude", "Turquoise", "Bleu",
	"Violet", "Magenta", "Brun", "Vert pomme", "Vert tendre", "Menthe", "Bleu ciel", "Indigo", "Pourpre", "Rose",
]

## La teinte du tissu d'origine, celle que le shader CHERCHE dans l'image — le bleu des armures du camp du joueur.
## Seule sa TEINTE compte, pas sa nuance : elle reconnaît le bleu de n'importe quelle classe sans décrire chaque
## palette du dépôt. Une classe à tissu d'une autre famille demandera un choix par CLASSE et non par unité
## (voir `AnimationsDeCreature`).
const TEINTE_DU_TISSU_D_ORIGINE := Color(0.28, 0.4, 0.72)

## Largeur de la famille de teinte sur le cercle des couleurs (0,12 ≈ 43°) : les nuances de tissu du chevalier
## tiennent dans cette bande, la peau orangée et l'acier gris restent dehors. L'élargir ferait rougir la peau, la
## rétrécir laisserait les nuances pâles en bleu.
const LARGEUR_DE_LA_TEINTE_DU_TISSU: float = 0.12

## La fenêtre de référence des combattants : toutes les classes sont dessinées à la MÊME échelle de dessin.
##
## Ce n'est pas la fenêtre de la classe qu'on fait tenir, mais toujours celle-ci : une planche de combat porte tout
## son CHAMP D'ACTION (le javelot du chevalier fait 267 px pour un corps d'environ 70) et la mettre à l'échelle
## rapetissait les classes à grande arme. Une monture reste donc plus grande à l'écran : c'est le RATIO de chaque
## unité qui devient cohérent, au prix d'un débordement des armes longues hors de leur vignette (comme pour
## `ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`). Ne la changer que pour grossir ou rapetisser TOUTES les classes d'un coup.
const FENETRE_DE_REFERENCE_DES_COMBATTANTS := Vector2(126.0, 101.0)

## La saturation qui sépare la silhouette de ce qu'il y a sous ses pieds : les pieds sont en COULEUR (tissu, cuir,
## bottes), l'acier de l'arme, le trait de contour et l'ombre au sol ont une saturation nulle — la même distinction
## que celle de la palette (`Assets/Shaders/teinte_du_tissu.gdshader`). Une ligne n'appartient au personnage que si
## elle porte des pixels colorés ; les compter posait le sol 4 à 5 px trop bas.
##
## 0,15 laisse dehors les gris, l'acier et l'ombre, et garde les teintes même pâles du tissu. Une classe
## entièrement en acier demanderait un réglage : la règle retombe alors sur la dernière ligne opaque.
const SATURATION_MINIMALE_DU_CORPS: float = 0.15

## La clé de la ligne de sol qu'une série peut porter, dans les métadonnées du `.tres` de la série :
## `metadata/ligne_des_pieds = 6.0`, nombre de pixels entre les semelles et LE BAS DU DESSIN (pas le bas de la
## fenêtre). La ligne ne se devine pas : sous les semelles il reste des pixels gris et sombres (la hache du Warrior,
## les bottes de fer d'un chevalier) que ni largeur, ni clarté, ni couleur ne distinguent des pieds.
##
## Seule l'ABSENCE de la clé laisse la règle automatique décider (la dernière ligne colorée de la silhouette) ; un 0
## est une valeur et dit que les semelles touchent le bas du dessin — cas des chevaliers, dont les bottes sont ce
## qu'il y a de plus bas (voir `AnimationsDeCreature._ligne_donnee`, qui ne rend −1 que si la série ne la porte pas).
const LIGNE_DES_PIEDS: StringName = &"ligne_des_pieds"

## L'ancre de la classe de référence, dans sa propre fenêtre : LE CENTRE DU CORPS en largeur (X) et LA LIGNE DES
## PIEDS en hauteur (Y), que toutes les classes doivent rejoindre (voir `FENETRE_DE_REFERENCE_DES_COMBATTANTS`).
##
## Mesurée sur la série du Warrior par `AnimationsDeCreature.decalage_du_corps` et `decalage_vertical_des_pieds`, sur
## son image de repos (fenêtre 126×101) : −33,5 est la dernière ligne EN COULEUR (ses bottes), pas l'acier de sa hache
## qui pend devant ses pieds. Positif = le corps est à gauche du centre (X) ou les pieds au-dessus (Y) ; une valeur
## négative dit « à droite et en dessous ».
##
## La place du Warrior vient de SA propre ligne (`metadata/ligne_des_pieds` de sa série), pas de cette constante :
## déplacer celle-ci déplace TOUTES LES AUTRES CLASSES avec lui, déplacer sa ligne ne bouge que lui.
const ANCRAGE_DE_LA_CLASSE_DE_REFERENCE := Vector2(-7.0, -33.5)

## Échelle des animations de l'écran de combat classique. Le plateau a la sienne (`ECHELLE_DES_EFFETS`, dans
## combat_tactical.gd : un effet y prend la taille d'une case) ; le corridor n'a pas de cases, ses effets sortaient
## donc à leur taille native. C'est ici qu'on le règle, et c'est la seule chose qui décide de la taille d'un effet
## dans cet écran.
const ECHELLE_DES_ANIMATIONS_EN_CLASSIQUE: float = 3.0

## Le format des décors de combat (`Assets/Backgrounds/Battle/FE/`), celui aussi de la fenêtre d'un duel : 840×560,
## soit 3,5 fois ces deux nombres (240 × 3,5 = 840, 160 × 3,5 = 560). C'est la taille que `FondsDeCombat` fait
## couvrir à la fenêtre d'un coup ; un décor ne remplit pas une fenêtre d'un autre rapport sans qu'on en coupe une
## bande. La ligne de sol descend d'autant, ce que `DESCENTE_DES_SPRITES_DANS_LE_DUEL` compense.
##
## La taille de la fenêtre vit dans la scène (`popup_du_coup.tscn`, nœud `Cadre`, quatre offsets) et ne lit pas
## cette constante : les deux doivent rester accordées (cadrage automatique de `PopupDuCoup.calage_du_fond`).
const FORMAT_DES_DECORS_DE_COMBAT := Vector2(240.0, 160.0)

## Échelle des animations de la fenêtre d'un coup. Cette fenêtre n'a pas de cases : les vignettes du duel ramènent
## l'image à la place dont elles disposent, et une planche de combat du dépôt FE emplit tout son canevas (126×101
## chez le Warrior) — le combattant n'y fait plus que 64 px de haut.
##
## C'est un MULTIPLICATEUR, pas un recadrage : l'image est d'abord ajustée à sa place, puis multipliée ; ce qui
## dépasse sort de la vignette et se dessine par-dessus le cadre. Seul réglage de leur taille dans cette fenêtre
## (voir `PopupDuCoup.ouvrir`, qui le passe aux deux vignettes).
const ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL: float = 2.5

## De combien on descend le sprite dans la vignette d'un duel. C'est le SPRITE qui descend dans sa vignette, pas la
## vignette dans sa colonne : sa place dans la colonne ne bouge pas et les nombres de la bande du bas restent où ils
## sont.
##
## Valeur en PIXELS D'ÉCRAN, comme `PopupDuCoup.RESSERREMENT_DU_CORPS_A_CORPS` et non comme les mesures du cadrage
## (pixels d'image) : elle se pose APRÈS le grossissement. Positif descend. Elle est reposée à chaque ouverture (voir
## `PopupDuCoup.ouvrir`), la vignette étant réutilisée d'un duel à l'autre.
##
## 0 est la valeur de tous les autres écrans (bandeau du donjon, taverne, écran de combat). Elle repose aussi les
## combattants sur la ligne de sol depuis que la fenêtre a le format du décor : les deux descendent ensemble, de la
## même valeur, donc leur alignement entre eux ne bouge pas. Seul réglage de leur hauteur dans cette fenêtre.
const DESCENTE_DES_SPRITES_DANS_LE_DUEL: float = 115.0

## Vitesse des animations de la fenêtre d'un coup : une échelle, 1 vaut la cadence de la planche et moins vaut plus
## lent. Les durées des planches FE viennent du `.txt` de la source (un tick = 1/60 s) et donnent la cadence d'origine
## d'une console portable : un coup d'arme 0,95 s, une esquive 0,13 s. Elle vaut celle des effets des deux autres
## écrans (0,65, voir plus bas).
##
## Le ralenti d'un mort s'y ajoute (voir `PopupDuCoup.RALENTI_DE_LA_MORT`). Elle ne touche que cette fenêtre : le
## plateau et le couloir gardent `VITESSE_DES_ANIMATIONS_EN_TACTIQUE` / `EN_CLASSIQUE`, pour effets et projectiles.
## Seul réglage de leur cadence ici (voir `PopupDuCoup.ouvrir`, qui la passe aux deux vignettes).
const VITESSE_DES_ANIMATIONS_DANS_LE_DUEL: float = 0.4

## L'instant où un coup porte dans le geste de l'attaquant, en PART du clip et non en durée : le geste d'une classe a
## sa propre longueur, mais le coup tombe toujours au même ENDROIT du geste, et un ralentissement déplace l'impact avec
## le reste de l'animation. Il cale aussi les actions du défenseur (die, dodge, hurt), le journal et la barre de vie.
##
## La valeur vient du `.txt` de la planche FE, qui porte l'ordre : la ligne `C1A` (« Normal hit »), encadrée par `C15`
## et `C1F`, tombe juste après l'image du coup de hache. Sur le Warrior, mode 1 : 21 ticks sur 57, soit 0,368.
##
## L'outil d'extraction (`Outils/animations_fe_vers_series.gd`) écrit désormais la part de chaque geste dans la série de
## la classe, lue en premier par `AnimationsDeCreature.part_du_coup_mesuree` ; cette constante n'est que le REPLI d'une
## série qui ne dit rien (planche faite à la main). Voir `PopupDuCoup.instant_de_l_impact`.
const INSTANT_DU_COUP_DANS_L_ATTAQUE: float = 0.368

## Le même instant, pour un coup critique : même lecture sur le mode 3 de la planche (« Melee Critical Animation »),
## dont la ligne `C0A` (« Critical hit ») tombe bien plus tard, après la prise d'élan. Sur le Warrior : 58 ticks sur
## les 132 du geste, soit 0,4394.
##
## Une critique est longue (mode 3 : 75 images, 2,200 s) : c'est `VITESSE_DES_ANIMATIONS_DANS_LE_DUEL` qu'on relève
## pour la raccourcir (voir `PART_DE_L_IMPACT`, dans `PopupDuCoup`, qui choisit entre les deux parts). Les gestes
## lancés reçoivent la même mesure dans la série, sans constante ici : mode 5 (`attack_ranged`, incantation) 0,529,
## mode 6 (`attack_critical_ranged`) 0,758.
const INSTANT_DU_COUP_DANS_L_ATTAQUE_CRITIQUE: float = 0.439

## La distance au contact, en cases : à cette distance ou moins l'arme frappe (mode 1 de la planche FE), au-delà elle
## est LANCÉE (mode 5, mode 6 pour la critique). Le choix du dessin suit donc la portée de l'attaque, et non l'arme.
##
## À ne pas confondre avec la portée d'une arme (`FicheItem.portee`, `PORTEE_DU_CORPS_A_CORPS` dans `PopupDuCoup`),
## qui dit jusqu'où une arme atteint : ici c'est à partir de quand le DESSIN change.
const CASES_DU_CONTACT: int = 1

## Délai entre deux impacts d'un même sort en classique : un pouvoir dont `FicheCapacite.nombre_d_impacts` > 1 pose le
## MÊME effet plusieurs fois de suite à cette cadence (pluie de météores, volée d'éclairs).
##
## Purement VISUEL, comme `projectiles_par_cible` sur le plateau : ni les coups portés, ni les jets, ni les dégâts ne
## changent. Seul réglage de leur cadence.
const DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE: float = 0.15

## Écart entre deux impacts d'un même sort en classique : le PREMIER tombe au centre exact (rien ne change pour un
## pouvoir à un seul impact), chacun des suivants est décalé dans les DEUX axes entre ces deux bornes, avec un signe
## tiré au sort — sans quoi les impacts tomberaient l'un sur l'autre. Purement visuel.
const OFFSET_MIN_ENTRE_LES_IMPACTS_EN_CLASSIQUE: float = 15.0
const OFFSET_MAX_ENTRE_LES_IMPACTS_EN_CLASSIQUE: float = 25.0

# La surprise d'un combat : les quatre seuils, et deux façons de la jeter.
#
# HORS D'UN DONJON (la route, un lieu, un événement) : 1d20 + perception (meilleur membre du groupe) - discretion
# (moins bon membre des adversaires). Sous le seuil bas LE GROUPE est pris de court, au-dessus du seuil haut LES
# ENNEMIS le sont, entre les deux personne. La Discrétion des adversaires est celle du PLUS MALADROIT, qui trahit
# la troupe (voir ReglesCombat.get_plus_mauvais_score_competence).
# DANS UN DONJON : un 1d100 nu (10 % / 10 %).
const SURPRISE_EXTERIEUR_SEUIL_GROUPE: int = 3
const SURPRISE_EXTERIEUR_SEUIL_ENNEMIS: int = 17
const SURPRISE_DONJON_SEUIL_GROUPE: int = 10
const SURPRISE_DONJON_SEUIL_ENNEMIS: int = 90

# La connaissance d'un adversaire : les quatre seuils d'identification, en formules. `niveau` est le niveau du
# MONSTRE et c'est `Formules.valeur` qui le remplace, comme pour les progressions de classe :
#   Seuil 1 — `10 + niveau` : nom et stats affichés ;
#   Seuil 2 — `14 + niveau` : pv_max uniquement ;
#   Seuil 3 — `18 + niveau` : pv_actuels, pouvoirs et capacités ;
#   Seuil 4 — `22 + niveau` : résistances et réductions, RM/DIS.
#
# L'ORDRE est celui des sections de `DescriptionAdversaire` : le premier seuil ouvre la première section, et ainsi
# de suite. Ajouter une section demande donc un seuil ici, et réciproquement.
const IDENTIFICATION_SEUILS: Array[String] = ["10 + niveau", "14 + niveau", "18 + niveau", "22 + niveau"]
const IDENTIFICATION_SEUILS_D100: Array[String] = ["45", "30", "15", "0"]
const IDENTIFICATION_DIFFICULTE_D100: Array[String] = ["3 * niveau", "5 * niveau", "8 * niveau", "10 * niveau"]

## L'équilibrage de l'identification, en quatre réglages :
##   • `IDENTIFICATION_SEUILS` (juste au-dessus) : les quatre DD, en formules citant `niveau` ;
##   • `DELAI_IDENTIFICATION_HEURES` (ci-dessous) : le délai avant de pouvoir retenter sur le même objet ;
##   • la fiche `FicheSacrement` « identification » (`Resources/Sacrements`) : ce que le prêtre prend par objet ;
##   • `COULEUR_OBJET_IDENTIFIE` (`Scenes/Hub/popup_fiche_perso.gd`) : la teinte du nom reconnu.
## Le délai se compte sur l'horloge du jeu (`TempsJeu.get_minutes_totales()`), comme les autels et les réassorts
## de boutique.
const DELAI_IDENTIFICATION_HEURES: float = 24.0
const INVENTORY_SLOTS: int = 30

## Teinte des cases qui coûtent plus cher qu'un sol ordinaire : elle sert de défaut à un type de terrain NEUF
## (`FicheTypeDeTerrain.couleur`) et de couleur à une case chère SANS type (prix écrit dans
## `FicheTerrainCombat.couts`). Un type de terrain qui annonce sa propre couleur n'y touche pas.
const COULEUR_DU_TERRAIN_DIFFICILE := Color(0.45, 0.3, 0.15, 0.45)

## Limite d'objets du sac en SRPG : c'est la seule règle de sac de ce jeu — le d20 PÈSE, le d100 s'ENCOMBRE au-delà
## de huit objets (voir CHARGE_D100_ENCOMBRE), le SRPG COMPTE, et ne compte que le sac (un objet équipé en sort,
## comme en d100 ; voir Charge.get_charge). La fiche la lit sous la ligne qui remplace la charge, « Inventaire : 3 / 6 ».
const INVENTAIRE_MAX_SRPG: int = 6

## Les étiquettes des combattants sur un décor de combat : un nom a besoin de SA couleur ET d'un contour sombre
## pour se lire sur de la pierre, une forêt ou un portrait. Les étiquettes du plateau tactique et la vignette d'un
## personnage lisent ces constantes.
##
## À ne pas confondre avec les couleurs du JOURNAL, plus bas (`COULEUR_NOM_JOUEUR`, `COULEUR_NOM_ENNEMI`,
## `COULEUR_NOM_CAPACITE`) : celles-ci colorent un nom dans un texte, celles-là une étiquette posée sur le décor.
const COULEUR_ETIQUETTE_HEROS: Color = Color(0.55, 1.0, 0.6)
const COULEUR_ETIQUETTE_ENNEMI: Color = Color(1.0, 0.62, 0.55)
## L'ÉPAISSEUR DU CONTOUR NOIR d'un nom posé sur un décor (voir les deux couleurs ci-dessus).
const CONTOUR_DES_ETIQUETTES: int = 4

## Le rythme du tour d'un monstre sur le plateau tactique : le SEUL temps qui reste écrit, le battement avant qu'un
## monstre se mette à jouer, pour qu'on ait le temps de lire « Au tour de X ».
##
## Le clic qui sépare ses actions est un réglage (voir `CLIC_A_CHAQUE_ACTION` plus bas) : allumé (le défaut), le tour
## s'arrête après son ACTION et attend le clic du joueur, même indicateur que l'écran classique (voir
## combat_tactical.gd::_attendre_le_repos). Son déplacement n'en demande plus, il laisse passer
## `PAUSE_ENTRE_LES_ACTIONS`.
const PAUSE_DE_L_IA: float = 0.45

## Le clic entre les actions : à `true` (le défaut), chaque action attend le clic du joueur, dans le couloir comme
## sur la grille ; à `false`, les actions s'enchaînent seules, séparées par `PAUSE_ENTRE_LES_ACTIONS` secondes.
##
## Sur la grille, le tour d'un HÉROS n'est jamais automatisé : le joueur y mène son personnage (déplacement, action,
## « Fin du tour »), seuls les ADVERSAIRES jouent seuls et seulement quand cette constante est éteinte. Dans le
## COULOIR il n'y a pas cette distinction : un seul flux, joueurs et créatures mêlés, l'option vaut pour tout le monde.
const CLIC_A_CHAQUE_ACTION: bool = true

## Ce qui sépare deux actions quand le clic est éteint (voir ci-dessus), en SECONDES.
##
## Elle sert aussi sur la grille quand le clic est allumé : c'est le battement qui sépare le DÉPLACEMENT d'un
## adversaire de son action — le tour d'un adversaire ne demande qu'UN clic, à la fin.
const PAUSE_ENTRE_LES_ACTIONS: float = 1.5

## Les deux vitesses des animations de combat, réglées séparément parce que ce sont deux ÉCRANS (chacune ralentit
## tout le monde chez elle, créatures comme héros) :
##   • `VITESSE_DES_ANIMATIONS_EN_TACTIQUE` — sur la grille : effets de pouvoir, projectiles et coups portés ;
##   • `VITESSE_DES_ANIMATIONS_EN_CLASSIQUE` — dans le couloir : les mêmes effets.
## 1 est la vitesse d'origine, plus petit est plus lent.
##
## Elles ne touchent que les effets et projectiles (les VFX), jamais le déplacement : la marche d'un sprite se paie
## en `DUREE_PAR_CASE` (combat_tactical.gd) et la vitesse en cases (`FicheEntite.get_pixels_par_seconde`) est une
## statistique de fiche. Elles rallongent aussi la vie de leur effet (`EffetsVisuels.duree_a_vitesse`).
const VITESSE_DES_ANIMATIONS_EN_TACTIQUE: float = 0.65
const VITESSE_DES_ANIMATIONS_EN_CLASSIQUE: float = 0.65

## Ce qui rend une cible indigne d'un pouvoir, pour l'IA : sa résistance à l'ÉLÉMENT DE TOUCHE du pouvoir, en POUR
## CENT. Le classeur écrit la même règle dans ses fonctions de ciblage (`GameScripts.bas` : GetDamageTarget,
## GetStatusTarget…) : la cible n'est RETENUE que si elle encaisse AU MOINS LA MOITIÉ de ce que le pouvoir lui
## envoie. Au-delà, l'IA ne la vise jamais, et s'il ne reste personne elle essaie un AUTRE pouvoir (voir
## IaDeMonstre.pouvoir_du_tour). 50 est la règle du classeur (« 0.5 »).
const RESISTANCE_QUI_ECARTE_UNE_CIBLE: int = 50

## Le seuil d'un renfort pour l'IA, et ce qui le fait baisser : il vaut SEUIL_DE_RENFORT moins
## ECART_PAR_EFFET_POSITIF par effet FAVORABLE DÉJÀ PORTÉ — 70, 50, 30, 10, puis 0 (plus aucun renfort). Le compte
## se refait à chaque tour et rien n'en est gardé en mémoire (IaDeMonstre.effets_positifs_en_cours) : une créature
## dépouillée par un dispel retrouve ses 70 % au tour suivant.
##
## L'IA continue de tirer AU POIDS lequel de ses renforts elle tente (IaDeMonstre.tirer_selon_poids) : ces deux
## nombres décident SI elle tente, pas lequel. Ce qui compte comme « effet favorable » se lit sur la fiche
## (`FicheEntite.get_effets_actifs` : un BOOST ou un SOIN ; pour un état, `Statut.positif`). Le SOIN garde ses
## seuils à lui (45 % pour soi, 40 % pour un allié).
const SEUIL_DE_RENFORT: int = 70
const ECART_PAR_EFFET_POSITIF: int = 20

# ==============================================================================
# LA CRÉATURE INVOQUÉE — QUI LA MÈNE
# ==============================================================================
## Qui pilote une créature qu'on vient d'invoquer : la constante ne remplace pas les deux comportements, elle les
## CHOISIT. La créature entre dans l'ordre du tour dans les deux cas ; ce qui change est qui décide de son tour.
##
## `true` (le défaut) — elle se joue seule par son IA, en ciblant les adversaires et en considérant les joueurs
## comme des alliés : l'écran ne connaît que des CAMPS (voir PlateauTactique et GameConstants.CampTactique), et un
## allié posé au camp des héros se bat donc pour eux.
## `false` — le joueur la commande : elle ouvre SA main, comme un héros de la troupe (voir
## `CombatTactical._ouvrir_la_main`, seul endroit qui tranche entre la main du joueur et l'IA).
##
## La voie manuelle ne vaut que pour LA GRILLE : le COULOIR n'a pas d'écran de planification pour une créature
## invoquée, un allié du couloir y joue toujours par l'IA. Seule valeur à tourner, ni les données ni les fiches.
const L_INVOQUE_EST_MENE_PAR_L_IA: bool = true

# ==============================================================================
# LES FORMES DE ZONE — DE COMBIEN L'EXPLOSION SE RESSERRE
# ==============================================================================
## Le bouton à tourner pour l'explosion : elle garde les cases dont le centre tombe dans un cercle
## (dx² + dy² <= taille²), et cette marge se retire du rayon AU CARRÉ, donc elle abat les coins et resserre la forme.
## Plus elle est grande, plus l'explosion se rapproche du losange ; à 0, elle redevient le cercle le plus large.
##
## La marge est plafonnée pour que l'explosion ne disparaisse jamais : la case visée y reste toujours, même sur une
## explosion de taille 1 avec une marge énorme.
const EXPLOSION_MARGE_DE_RAYON: int = 2

# ==============================================================================
# LES COULEURS DU JOURNAL — UNE palette, pour tout le monde
# ==============================================================================
## C'est le MODULE PARTAGÉ qui rédige les phrases du journal et leur mise en forme : un piège, un autel, un sort et
## un coup d'épée se lisent donc de la même façon.
##
## La palette vit ici, une fois, et nulle part ailleurs : qui veut une teinte du journal la change ici.
const COULEUR_DEGATS := Color.CRIMSON                    # Rouge       : ce qui blesse
const COULEUR_SOIN := Color.LIME_GREEN                   # Vert        : ce qui rend des points de vie
const COULEUR_DEBUFF := Color.ORANGE                     # Orange      : ce qui affaiblit
const COULEUR_BUFF := Color.DODGER_BLUE                  # Bleu        : ce qui renforce
const COULEUR_MISS := Color(0.52, 0.60, 0.72)            # Gris-bleu   : ce qui rate — franchement plus sourd que le texte des jets, pour qu'un raté se repère d'un coup d'œil
const COULEUR_NOM_JOUEUR := Color(0.42, 0.90, 0.45)      # Vert        : les héros du groupe
const COULEUR_NOM_ENNEMI := Color(0.36, 0.78, 1.00)      # Bleu/cyan   : les monstres
const COULEUR_NOM_CAPACITE := Color(0.72, 0.68, 1.00)    # Violet clair : sorts et capacités
const COULEUR_SEPARATEUR_LOG := Color(0.62, 0.62, 0.70)  # Gris clair  : les séparateurs de round

## L'écran de combat qu'ouvre une configuration qui ne dit RIEN de son mode. Les deux scènes existent côte à côte ;
## c'est le mode de la configuration (classique / tactique / stratégique, voir `ModeDeCombat`) qui décide : cette
## constante ne sert plus qu'aux fichiers qui n'en parlent pas encore.
##
## Le plateau ne sait pas encore finir un combat : il annonce la victoire et s'arrête là (ni butin, ni fuite, ni
## retour au donjon, ni écran de fin).
const COMBAT_SUR_LE_PLATEAU: bool = false

## Les trois façons de jouer un combat : l'écran d'origine, le plateau tactique et le STRATÉGIQUE — le style
## « Fire Emblem / Shining Force » : des unités par camp, sans les emplacements d'une rencontre, sur une carte.
##
## C'est une échelle : le stratégique est la tactique PLUS DEUX DÉBLOCAGES (le nombre d'unités par camp, voir
## PLAFOND_DE_MONSTRES et PLAFOND_DE_LA_TROUPE, et les animations de combat). Les deux premiers sont deux ÉCRANS
## différents, pas deux degrés du même.
##
## Le stratégique se joue sur le même écran que la tactique : ce qui le distingue, ce sont ses déblocages et ses
## DONNÉES (une `FicheMission` : carte, deux camps, positions, objectif), jamais une copie des règles.
enum ModeDeCombat {
	CLASSIQUE,     ## L'écran d'origine : la troupe d'un côté, cinq emplacements de monstres de l'autre
	TACTIQUE,      ## Le plateau en COMBAT D'ARMÉE : les troupes sont groupées sous un même pion, avec leur nombre
	STRATEGIQUE,   ## Le plateau PLUS les deux déblocages : le nombre d'unités, et les animations de combat
}

## Les deux plafonds que le mode stratégique lève. Ils vivent ici, avec les autres réglages du jeu : une rencontre de
## donjon, un écran de mise au point et une mission doivent parler du MÊME cinq et du MÊME six.
const PLAFOND_DE_MONSTRES: int = 5
const PLAFOND_DE_LA_TROUPE: int = 6

## LE MODE QUE LA CONSTANTE CI-DESSUS IMPLIQUE : c'est la réponse d'une configuration qui ne dit RIEN de son mode.
static func mode_de_combat_par_defaut() -> int:
	return ModeDeCombat.TACTIQUE if COMBAT_SUR_LE_PLATEAU else ModeDeCombat.CLASSIQUE


## Les deux questions qu'un écran se pose sur un mode : ce mode joue-t-il sur le plateau, et les plafonds d'unités
## tombent-ils ? Elles vivent ici pour qu'aucun écran ne réécrive la règle à sa façon.
static func joue_sur_le_plateau(mode: int) -> bool:
	return mode == ModeDeCombat.TACTIQUE or mode == ModeDeCombat.STRATEGIQUE


static func les_plafonds_tombent(mode: int) -> bool:
	# Les deux modes à plateau lèvent les plafonds : c'est ici que l'écran du plateau décide combien de groupes d'une
	# rencontre il LIT (`combat_tactical._la_rencontre`) — au-delà de `PLAFOND_DE_MONSTRES`, il n'en prenait que cinq.
	# Le classique, lui, garde les plafonds du jeu : une rencontre de donjon tient dans son écran.
	return mode == ModeDeCombat.TACTIQUE or mode == ModeDeCombat.STRATEGIQUE


## Les noms des modes, pour ce qui se montre à l'écran. Ce sont les mêmes mots que la liste de
## `ConfigurationPartie.mode_de_combat` : deux libellés qui divergeraient seraient pires que pas de libellé.
static func nom_du_mode(mode: int) -> String:
	match mode:
		ModeDeCombat.CLASSIQUE:
			return Traduction.texte("COMBAT_MODE_CLASSIQUE_TEXT")
		ModeDeCombat.TACTIQUE:
			return Traduction.texte("COMBAT_MODE_TACTIQUE_TEXT")
		ModeDeCombat.STRATEGIQUE:
			return Traduction.texte("COMBAT_MODE_STRATEGIQUE_TEXT")
	return Traduction.texte("COMBAT_MODE_INCONNU_TEXT") % mode


## Ce qu'il faut faire pour gagner une mission. Un seul est jugé aujourd'hui : METTRE L'ADVERSAIRE À TERRE (voir
## `CombatTactical._annoncer_la_fin`). Les autres — survivre, tenir un point, protéger quelqu'un — s'ajouteront À
## LA FIN de cet énuméré, jamais au milieu.
enum ObjectifDeMission {
	BALAYER,   ## Mettre l'adversaire à terre : la fin de combat d'aujourd'hui, et elle vaut pour toute mission
}


## Les moments où une mission peut déclencher quelque chose (variable de mission en dictionnaire
## `[trigger, script]`). Ils existent déjà dans le déroulé du combat : le travail d'un patron de mission est de se
## BRANCHER dessus. On ajoute à la fin (règle des énumérés), jamais au milieu.
enum DeclencheurDeMission {
	DEBUT_DE_COMBAT,      ## Avant le premier tour : un dialogue d'ouverture, une unité qui était cachée
	DEBUT_D_UN_TOUR,      ## Le tour d'un camp commence : des renforts tous les N tours, une relève
	FIN_D_UN_TOUR,        ## Le tour d'un camp s'achève : un compte à rebours, une porte qui se referme
	UNE_CREATURE_MEURT,   ## Des leurs ou des nôtres : un chef qui change de forme, une clé qui tombe
	UNE_CREATURE_ARRIVE,  ## Sur une case : atteindre un point, toucher un objet, entrer dans une embuscade
	UNE_ZONE_ENVAHIE,     ## Un camp tient toutes les cases d'un rectangle peint : tenir un point, ouvrir une porte
	OBJECTIF_CHANGE,      ## Voir `ObjectifDeMission` : une seconde phase qui commence
	UN_NOMBRE_DE_TOURS,   ## Atteint : la défense qui doit tenir dix tours
}


## Le libellé d'un déclencheur pour ce qui se montre à l'écran (même règle que `nom_du_mode` : les mots affichés
## vivent ici, à un seul endroit).
static func nom_du_declencheur(declencheur: int) -> String:
	match declencheur:
		DeclencheurDeMission.DEBUT_DE_COMBAT:
			return Traduction.texte("MISSION_DECLENCHEUR_DEBUT_DE_COMBAT_TEXT")
		DeclencheurDeMission.DEBUT_D_UN_TOUR:
			return Traduction.texte("MISSION_DECLENCHEUR_DEBUT_D_UN_TOUR_TEXT")
		DeclencheurDeMission.FIN_D_UN_TOUR:
			return Traduction.texte("MISSION_DECLENCHEUR_FIN_D_UN_TOUR_TEXT")
		DeclencheurDeMission.UNE_CREATURE_MEURT:
			return Traduction.texte("MISSION_DECLENCHEUR_UNE_CREATURE_MEURT_TEXT")
		DeclencheurDeMission.UNE_CREATURE_ARRIVE:
			return Traduction.texte("MISSION_DECLENCHEUR_UNE_CREATURE_ARRIVE_TEXT")
		DeclencheurDeMission.UNE_ZONE_ENVAHIE:
			return Traduction.texte("MISSION_DECLENCHEUR_UNE_ZONE_ENVAHIE_TEXT")
		DeclencheurDeMission.OBJECTIF_CHANGE:
			return Traduction.texte("MISSION_DECLENCHEUR_OBJECTIF_CHANGE_TEXT")
		DeclencheurDeMission.UN_NOMBRE_DE_TOURS:
			return Traduction.texte("MISSION_DECLENCHEUR_UN_NOMBRE_DE_TOURS_TEXT")
	return Traduction.texte("COMBAT_MODE_INCONNU_TEXT") % declencheur


## L'écran de combat de la partie, selon le mode. Un seul endroit décide : `GameState.lancer_combat`, par où passent
## le donjon, la carte du monde et l'écran de mise au point.
##
## Sans argument — ou avec un mode négatif — la réponse est celle de `COMBAT_SUR_LE_PLATEAU`.
static func ecran_de_combat(mode: int = -1) -> String:
	var choisi := mode if mode >= 0 else mode_de_combat_par_defaut()
	return BATTLE_SCREEN_TACTIQUE if joue_sur_le_plateau(choisi) else BATTLE_SCREEN
## Combien de fois on relance un tirage pour qu'une classe s'ouvre. C'est une BORNE, pas un nombre de tirages
## garanti : la boucle s'arrête au PREMIER tirage qui ouvre une classe (voir
## CreationPersonnage._rouler_tirage_ouvert), et si le catalogue n'en permet aucun elle rend le dernier tirage
## plutôt que de tourner sans fin.
const TIRAGES_MAX_POUR_UNE_CLASSE: int = 200
## Les deux facteurs qui feraient passer le jeu au temps réel : le projet est un crawler au tour par tour, ces
## deux-là servent une ÉVENTUALITÉ (voir `FicheEntite.vitesse_cases`, `FicheItem.range_squares`,
## `FicheCapacite.range_squares`). `PIXELS_PAR_CASE` est lu à chaque conversion case ↔ pixel par le plateau tactique
## (`Engine/tactique/plateau_tactique.gd`) et par `combat_tactical.gd`, `pixels_de_cases` sert à la vitesse des
## fiches, `SECONDES_PAR_ROUND` à la même conversion (`FicheEntite`). Le temps réel lui-même n'existe pas.
##
## `PIXELS_PAR_CASE` : le côté d'une case des grilles (rencontres, donjons), en pixels.
const PIXELS_PAR_CASE: float = 64.0
## Combien d'affixes au plus sur un même objet (voir FicheAffixe et Affixes, la génération de préfixes et de
## suffixes) : 2 = un préfixe et un suffixe. C'est le plafond que `Affixes.enrichir` respecte, quelle que soit
## l'expression de dés demandée.
const AFFIXES_MAX_PAR_OBJET: int = 2
const AFFIXES_MAX_OBJET_MAGIQUE: int = 2
const AFFIXES_MAX_OBJET_RARE: int = 3
const AFFIXES_MAX_OBJET_EPIQUE: int = 4
const AFFIXES_MAX_OBJET_MYTHIQUE: int = 5
const AFFIXES_MAX_OBJET_LEGENDAIRE: int = 6
const AFFIXES_MAX_OBJET_ARTEFACT: int = 8
const AFFIXES_MAX_OBJET_DIVIN: int = 10
## Combien de secondes dure un round : le « timer » du mode temps réel (de l'ordre de la seconde pour un
## action-RPG, jusqu'à 6 secondes pour un jeu à pause active où le round garde son sens). Un jeu qui veut du temps
## réel pur descend cette valeur.
const SECONDES_PAR_ROUND: float = 6.0
## Combien de cases un combattant parcourt dans son tour quand rien ne le déclare : une fiche qui écrit sa
## `vitesse_cases` parle pour elle (règle du « 0 = je ne dis rien »), les héros muets se déplacent de ce nombre de
## cases. Valeur de DÉPART, à régler ici.
const CASES_DE_MOUVEMENT_PAR_DEFAUT: int = 6
## Taille de l'arène par défaut, en CASES : le plateau d'un combat tactique dont le LIEU ne déclare aucun terrain
## (voir FicheTerrainCombat et TerrainsDeCombat.pour_le_lieu). À PIXELS_PAR_CASE la case, 24 × 14 font
## 1536 × 896 pixels, ce qui laisse place au panneau des actions et au journal sur un écran 1920 × 1080.
const LARGEUR_ARENE_PAR_DEFAUT: int = 24
const HAUTEUR_ARENE_PAR_DEFAUT: int = 14


## La conversion des CASES en PIXELS, à un seul endroit : les fiches comptent en cases — l'unité du jeu de plateau
## — et un écran compte en pixels. Une VITESSE a besoin des deux constantes : voir
## `FicheEntite.get_pixels_par_seconde`.
static func pixels_de_cases(cases: float) -> float:
	return cases * PIXELS_PAR_CASE
## La place d'une créature sur la grille, en cases : la traduction du GABARIT de D&D (`FicheEntite.gabarit`,
## déduit du sprite à l'import) en un rectangle de cases. Le plateau ne connaît que des rectangles, c'est ici qu'on
## décide lesquels, et ces nombres ne sont recopiés nulle part ailleurs.
##
##   • MOYENNE et moins (Très petite, Petite, Moyenne) : UNE case ;
##   • GRANDE : 2×2 (un ogre, une monture) ;
##   • ÉNORME : 3×3 (un géant) ;
##   • GIGANTESQUE : 4×4 (un dragon ancien).
static func cases_du_gabarit(gabarit: Gabarit) -> Vector2i:
	match gabarit:
		Gabarit.GRANDE:
			return Vector2i(2, 2)
		Gabarit.ENORME:
			return Vector2i(3, 3)
		Gabarit.GIGANTESQUE:
			return Vector2i(4, 4)
		_:
			return Vector2i.ONE
## Où vivent les signes de chance (`Resources/Feats/Lucky signs`) : les dons qu'un personnage de d20 TIRE AU SORT en
## arrivant, à la création comme au chargement du roster de départ. C'est le dossier qui fait le catalogue : un
## fichier déposé là est pris, rien n'est à énumérer nulle part (voir `SignesDeChance`).
const DOSSIER_SIGNES_DE_CHANCE: String = "res://Resources/Feats/Lucky signs"

# Les trois régimes d'un pouvoir porté par un objet. C'EST L'OBJET QUI PAIE, jamais les réserves du personnage —
# la capacité garde donc son coût réel, sans doublon.
#
#    • REGIME_A_VOLONTE (-1) : l'objet ne paie rien, le pouvoir se lance sans fin ;
#    • REGIME_RESERVE   (0)  : chaque usage prend une charge de la RÉSERVE de l'objet
#                              (`FicheItem.charges_actuelles`), que plusieurs pouvoirs peuvent partager ;
#    • > 0                    : N usages par jour, à déclarer en formule (« 3 », « 1d4+1 »).
#
# Le chiffre se lit dans `FicheItem.power_use` (une formule écrite dans les .tres) ; l'ancien `power_charges`, un
# tableau d'entiers, reste lu quand `power_use` est muet.
const REGIME_A_VOLONTE: int = -1
const REGIME_RESERVE: int = 0

## Le délai d'un parchemin raté, pour la RECOPIE seulement : le même SORT ne se réessaie pas avant ces heures-là.
## Le réglage `Options.get_parchemins_survivent_a_l_echec()` décide si l'objet survit pour le retenter ; un lancer
## raté n'attend rien, en combat il coûte le tour.
##
## Il se compte sur l'horloge du jeu (`TempsJeu.get_minutes_totales()`), comme le délai d'identification et les
## réassorts de boutique. Un échec « sans option » consomme l'objet : ce délai ne court pas.
const DELAI_REESSAI_PARCHEMIN_HEURES: float = 24.0

## Se cacher : facteur appliqué aux dégâts d'un coup porté depuis la cachette (une action offensive depuis la
## cachette donne AVANTAGE + DÉGÂTS DOUBLÉS) — 2 = doublés, comme la vulnérabilité « double dégâts » de la fatigue.
const DISCRETION_MULTIPLICATEUR: int = 2
## L'avantage dans le d100 : `ReglesD100._issue_de_touche` touche quand `val >= seuil`, donc ABAISSER le seuil rend
## le coup plus facile — c'est l'équivalent de l'avantage du d20 (deux dés, on garde le meilleur), où l'on ne peut
## pas relancer un dé qui n'existe pas.
const DISCRETION_MALUS_SEUIL_D100: int = 10

# Le dossier des icônes de la carte (villes, donjons, lieux remarquables : « town.png », « donjon.png »,
# « site.png », « mausolee.png », « grotte.png »…). C'est la fiche du lieu qui pose la sienne (`FicheSite.icone`,
# voir `FicheSite.get_icone_carte`) : sans icône déclarée, le lieu n'en pose pas sur la carte.
const DOSSIER_ICONES_CARTE: String = "res://Assets/Icons/Worldmap/"

# L'icône d'une ROUTE vers une autre région (`FicheSite.icone`, type LIAISON) : elle se définit comme celle
# d'un lieu, et l'éditeur la pose sur une porte neuve — l'auteur peut la changer dans la ligne de la porte
# (voir EditeurDeRegion.MenuLiaisonIcone).
const ICONE_ROUTE_CARTE: String = "res://Assets/Icons/Worldmap/route.png"

# Les fonds par défaut de la fenêtre d'animation du combat : celle-ci n'habille QUE la fenêtre d'un coup, quand ni la
# mission, ni son terrain, ni le lieu n'ont déclaré de fond. La RÉSERVE GÉNÉRALE (`DOSSIER_FONDS_DE_COMBAT`) reste
# celle des autres écrans de combat.
#
# C'est le dossier qui fait la liste (voir `FondsDeCombat.fonds_du_popup`) ; dossier absent ou vidé, la fenêtre
# reprend la réserve générale au lieu de rester sans image.
const DOSSIER_FONDS_DU_POPUP: String = "res://Assets/Backgrounds/Battle/FE/"

# Le dossier de la réserve générale des combats : il n'habille que les combats qui n'ont rien capturé et dont le
# niveau n'a rien déclaré (voir `FondsDeCombat.choisir`), donc les combats de mise au point. La fenêtre d'un coup a
# sa réserve, juste au-dessus.
#
# C'est le dossier qui fait la liste : renommer ou déplacer une image ne demande aucun autre changement.
const DOSSIER_FONDS_DE_COMBAT: String = "res://Assets/Backgrounds/Battle/PSIV/"

# La MUSIQUE : les mêmes règles que les fonds, sans image. Un champ `AudioStream` sur une fiche suffit à ce
# qu'elle ait un son (voir les fiches : `FicheRegion.musique`, `FicheRencontre.musique`…) ; rien de déclaré =
# rien n'est joué. Les deux seules choses qui ne viennent pas d'une fiche :
#
#   • LA RÉSERVE DES MUSIQUES DE COMBAT : un dossier qui fait la liste (voir `MusiquesDeCombat`), tirée au
#     hasard quand la rencontre en cours ne déclare pas la sienne. Dossier absent ou vidé : aucun combat n'a
#     de musique de réserve, jamais d'erreur.
#   • LES SONS GÉNÉRIQUES DU JEU (clic de bouton, rupture de combat, achat, vente, sacrement, fabrication, les
#     deux repos, montée de niveau, mort d'un personnage ou d'un monstre, musique du menu) : ils vivent dans la
#     configuration du jeu (`ConfigurationPartie`), pas ici.
const DOSSIER_MUSIQUES_DE_COMBAT: String = "res://Assets/Audio/Music/Battle/"

# Le volume du joueur, en POUR CENT (0 = muet, 100 = plein). Ce sont les valeurs de départ quand `user://options.cfg`
# ne dit rien ; le joueur les règle dans l'écran d'options (voir Options.get_volume_musique / get_volume_effets).
const SON_VOLUME_MUSIQUE_DEFAUT: int = 100
const SON_VOLUME_EFFETS_DEFAUT: int = 100
# Les durées de fondu, en secondes : entre deux musiques de contexte, et vers une musique d'événement puis retour.
const SON_FONDU_MUSIQUE_SECONDES: float = 0.6
const SON_FONDU_EVENEMENT_SECONDES: float = 0.4
# Combien d'effets courts peuvent sonner en même temps (le pool de lecteurs de l'autoload `Son`).
const SON_LECTEURS_EFFETS: int = 8
# LA MUSIQUE BAISSE SOUS UN SON (le repos à l'auberge, le repos au campement : `Son.jouer_son_sur_la_musique`) :
# la musique de fond descend à ce niveau (en dB) le temps que le son joue, puis remonte à son niveau d'avant.
# -80 dB est le silence de Godot ; -12 dB laisse la musique au quart de sa puissance, bien derrière le son.
const SON_VOLUME_SOUS_UN_SON_DB: float = -12.0
# La durée du fondu de baisse et de remontée de la musique sous un son (secondes).
const SON_FONDU_BAISSE_SECONDES: float = 0.3

# Les portraits des personnages : un personnage porte le sien dans `FicheEntite.icon`, et DEUX dossiers sont
# balayés — celui du JEU (livré avec lui) et celui des DONNÉES de l'utilisateur (`user://`, à côté des sauvegardes et
# du fichier d'options), où il dépose les siens sans toucher au projet. Voir Engine/utils/portraits.gd.
const DOSSIER_PORTRAITS: String = "res://Assets/Portraits/"
const DOSSIER_PORTRAITS_JOUEUR: String = "user://portraits/"

# Les catégories d'un état, pour les levées (l'effet DISPEL). Une levée annonce ce qu'elle sait prendre : vide,
# elle est UNIVERSELLE ; sinon, seules les entrées dont une catégorie est annoncée tombent. Chaque entrée a DEUX
# sources de catégories, et une levée les interroge toutes les deux :
#
#   1. LE GENRE DE L'EFFET qui l'a posée — c'est ici : `ApplyDispel` du classeur retire les MODIFICATIONS DE
#      STATISTIQUES, donc les BOOST comme les CURSE. Un état de dégâts par tour (un poison) est « damage », un
#      état qui rend des points (une régénération) est « heal » ;
#   2. `Statut.categorie` — un mot LIBRE écrit sur l'état (« maladie », « type_a »…).
#
# DISPEL, WEAPON_DAMAGE et EXECUTION n'ont PAS de catégorie : ce sont des gestes, pas des états qu'on porte.
const CATEGORIE_BOOST: String = "boost"
const CATEGORIE_CURSE: String = "curse"
const CATEGORIE_DAMAGE: String = "damage"
const CATEGORIE_HEAL: String = "heal"


## Comment une levée d'états décide de ce qu'elle prend, au choix PAR DISPEL.
##
## C'est une DONNÉE : un effet DISPEL du catalogue qui ne porte pas ce champ prend ce qu'il sait prendre SANS JET.
## Les deux méthodes qui jettent un dé lisent les marques du lancement — tout état posé par un sort porte le NIVEAU
## de qui l'a posé et l'EMPLACEMENT qu'il a coûté (voir `FicheEntite.ajouter_etat`), et toute levée est elle-même un
## lancement : les règles ne comparent que des nombres déjà connus.
enum MethodeDispel {
	## AUCUN JET : la levée prend tout ce qu'elle sait prendre. LE DÉFAUT.
	AUCUNE,
	## L'ÉDITION 3 : `le dé + le niveau de QUI LANCE` contre `DD_BASE + le niveau de QUI A POSÉ l'état`.
	NIVEAU_DU_LANCEUR,
	## L'ÉDITION 5 : AUTOMATIQUE tant que l'état a coûté un emplacement inférieur ou égal à celui que la levée
	## dépense, et un JET au-delà. Dépenser un emplacement au-dessus relève le seuil d'autant (le SURCLASSEMENT),
	## sans qu'aucune donnée ait à porter un « niveau d'emplacement ».
	EMPLACEMENT,
}


## Le mot qui veut dire « tous les types » dans un bonus de sauvegarde : le bonus est un dictionnaire
## { type : montant }, et cette clé-ci dit « contre tout » — `{ "tout": 2 }`. Il est proposé dans les trois menus
## (classe, race, objet) avec les autres mots (voir `Statuts.get_vocabulaire_du_bonus_de_sauvegarde`) et ne veut
## rien dire ailleurs : ce n'est pas un type.
const MOT_DE_TOUS_LES_TYPES: String = "tout"

## Les catégories d'un GENRE d'effet — le mot à écrire dans `EffetCapacite.categories_dispel` pour lever
## ce genre d'état. Rend une chaîne vide pour les genres qui ne sont pas des états (voir ci-dessus).
static func get_categorie_du_genre(genre: GameConstants.Effect) -> String:
	match genre:
		GameConstants.Effect.BOOST:
			return CATEGORIE_BOOST
		GameConstants.Effect.CURSE:
			return CATEGORIE_CURSE
		GameConstants.Effect.DAMAGE:
			return CATEGORIE_DAMAGE
		GameConstants.Effect.HEAL:
			return CATEGORIE_HEAL
	return ""


## Toutes les catégories qu'un genre d'effet peut donner — c'est la liste des mots que la jeu connaît
## déjà, à côté de ceux que l'auteur invente sur ses états (`Statut.categorie`).
static func get_categories_connues() -> PackedStringArray:
	return PackedStringArray([CATEGORIE_BOOST, CATEGORIE_CURSE, CATEGORIE_DAMAGE, CATEGORIE_HEAL])


## Les familles de levée que le jeu connaît d'avance : écrire un mot ICI le fait proposer aux DEUX champs qui
## parlent cette langue (`Statut.categorie` et `EffetCapacite.categories_dispel`), même si aucun état ne le porte
## encore. Elle complète `get_categories_connues()` (les quatre genres, qui viennent du CODE) et les mots déjà portés
## par les états du catalogue (`Statuts.get_categories_de_levee` réunit les trois sources, sans doublon).
##
## Ce n'est pas un verrou : les deux champs sont des CHAÎNES à menu ouvert (`PROPERTY_HINT_ENUM_SUGGESTION`, voir
## MenusDeLInspecteur), un mot écrit sur un état sans passer par ici reste permis et devient proposé. Un mot est
## comparé tel quel : « maladie » ici et « Maladie » sur un état sont deux familles.
const CATEGORIES_DE_LEVEE: Array[String] = [
	"level_drain", "stat_drain", "maladie", "malédiction", "poison", "peur", "charme", "sommeil",
	"blindness", "deafness", "silence", "stat_boost", "stat_malus",
	"protection_phy", "protection_mag"
]

# Le mode de sauvegarde de la partie.
#
#   • `false` — LE MODE HARDCORE, celui du jeu aujourd'hui : la partie s'écrit toute seule à chaque changement
#     d'écran, à chaque début et fin de combat et à chaque geste de gestion ; les boutons « Sauvegarder » sont
#     CACHÉS ;
#   • `true` — LE MODE MANUEL, à venir : plus aucune écriture automatique, et deux boutons rendus au joueur (la
#     taverne et le menu de camp), plus un « Quitter sans sauvegarder » au hub.
#
# On ne la lit qu'à un seul endroit : `Options.get_mode_par_defaut`, comme valeur de DÉPART d'une installation neuve.
const SAUVEGARDE_MANUELLE: bool = false


## Il n'y a pas de fonction de lecture ici : la question « cette partie est-elle en mode manuel ? » n'a qu'une
## réponse, celle de la PARTIE — `GameState.sauvegarde_manuelle()`, qui lit `SaveData.mode_sauvegarde`. Cette
## constante-ci ne dit que le mode de départ des parties à venir.

# Ce qu'on a en poche et au niveau quand une partie commence : NIVEAU_DEPART hisse d'un coup le roster de départ ET
# tout personnage créé. Les deux valeurs sont du CODE, rien en jeu ne les change.
#
# Une sauvegarde déjà enregistrée n'est jamais retouchée : seules les fiches du roster au moment où on les charge, et
# les créations, en tiennent compte.
const OR_DEPART: int = 100
const NIVEAU_DEPART: int = 1

## Méthodes pour les jet de caractéristiques de nouveaux personnages
## En mode REPARTITION on part sur une base de 8 (en d20) ou 4 (en d100)
const REPARTITION_NORMAL: String = "1d10e+6"
const REPARTITION_HIGH: String = "1d10e+12"
const REPARTITION_HEROIC: String = "1d10e+18"
const TIRAGE_NORMAL: String = "3d6"
const TIRAGE_HIGH: String = "4d6h3"
const TIRAGE_HEROIC: String = "5d6h3"

## La puissance des personnages (STANDARD, ELEVEE, HEROIQUE) : elle ne dit pas COMMENT on tire les caractéristiques
## — c'est la MÉTHODE (voir MethodeCaracteristiques) — mais AVEC QUOI : les six constantes du dessus, trois par
## méthode. C'est elle que l'écran d'options propose, et c'est ELLE qui choisit le jet (voir get_jet_de).
enum PuissanceCaracteristiques {
	STANDARD,
	ELEVEE,
	HEROIQUE
}


## Le jet que donne un couple (MÉTHODE, PUISSANCE) : les six constantes du dessus, réunies ici pour que l'écran
## d'options et la création lisent au même endroit. Les `match` sont voulus plutôt qu'un dictionnaire imbriqué :
## ajouter une puissance est une branche à écrire, et les six constantes restent visibles juste au-dessus.
static func get_jet_de(methode: MethodeCaracteristiques, puissance: PuissanceCaracteristiques) -> String:
	if methode == MethodeCaracteristiques.TIRAGE:
		match puissance:
			PuissanceCaracteristiques.ELEVEE:
				return TIRAGE_HIGH
			PuissanceCaracteristiques.HEROIQUE:
				return TIRAGE_HEROIC
			_:
				return TIRAGE_NORMAL
	match puissance:
		PuissanceCaracteristiques.ELEVEE:
			return REPARTITION_HIGH
		PuissanceCaracteristiques.HEROIQUE:
			return REPARTITION_HEROIC
		_:
			return REPARTITION_NORMAL


## Le nom affiché d'une puissance, pour l'écran d'options et les journaux. Le mot vit ICI et nulle part
## ailleurs, comme celui des méthodes (voir get_nom_methode_caracteristiques).
static func get_nom_puissance(puissance: PuissanceCaracteristiques) -> String:
	match puissance:
		PuissanceCaracteristiques.ELEVEE:
			return Traduction.texte("CONST_NOM_PUISSANCE_TEXT_ELEVEE")
		PuissanceCaracteristiques.HEROIQUE:
			return Traduction.texte("CONST_NOM_PUISSANCE_TEXT_HEROIQUE")
		_:
			return Traduction.texte("CONST_NOM_PUISSANCE_TEXT_DEFAUT")


## Les CLÉS des ressources : le code les nomme par ici, jamais à la main. Les noms, prix et départs vivent
## dans les fiches `FicheRessource` déclarées par la partie (`ConfigurationPartie.dossier_ressources`).
const RESSOURCE_CAMP: String = "camp"
const RESSOURCE_BRICOLAGE: String = "bricolage"
const RESSOURCE_COMPOSANTES: String = "composantes"
const RESSOURCE_TROUSSES: String = "trousses"
## L'alchimie vient des SITES (un filon, un jardin, une tour de mage) et servira à distiller ; le précieux vient des
## mêmes lieux et se vend — c'est ce que le camp ne produit pas.
const RESSOURCE_ALCHIMIE: String = "alchimie"
const RESSOURCE_PRECIEUX: String = "precieux"


enum GroupeRestriction {
	ALL,
	ARCANE,
	DIVINE,
	MARTIAL,
	EXPERT,
	SIMPLE,
	WAR,
	LIGHT,
	MEDIUM,
	HEAVY,
	MARTIAL_ARCANE,
	MARTIAL_DIVINE,
	MARTIAL_EXPERT,
	EXPERT_ARCANE,
	EXPERT_DIVINE,
	ARCANE_DIVINE,
	MARTIAL_ARCANE_EXPERT,
	MARTIAL_ARCANE_DIVINE,
	MARTIAL_EXPERT_DIVINE
}


## Les groupes de restriction d'un objet : cette table dit qui est dans chaque groupe, et nulle part ailleurs.
## La liste est VIDE pour ALL (« tout le monde »), et un groupe à la liste VIDE laisse aussi passer tout le monde
## (voir groupe_autorise_classe) : un groupe sans classe ne doit pas fermer un objet par accident.
##
## Les quatre MÉTIERS : ARCANE (les lanceurs de sorts profanes), DIVINE (les serviteurs des dieux), MARTIAL (ceux
## qui se battent en armure), EXPERT (roublards, bardes, artisans). Les cinq MAÎTRISES, nommées comme les
## catégories du jeu : SIMPLE (« sait manier une arme simple », qui contient tout le monde, martiales comprises —
## ce n'est donc pas elle qui restreint vraiment) ; WAR (les ARMES DE GUERRE, la liste COURTE qui restreint,
## aujourd'hui les mêmes classes que les MARTIAL) ; LIGHT / MEDIUM / HEAVY (l'armure que la classe peut porter).
## Les six CROISÉS de la fin de l'énuméré se déduisent de cette table (voir GROUPES_COMBINES).
##
## Les dix héros du d100 et les MONSTRES (MONSTRE, MONSTRE_3ED/4ED/5ED, MINION) ne sont dans aucun groupe de métier :
## ce sont des personnages ou des adversaires, pas des classes — les y ajouter est un réglage.
const GROUPES_DE_CLASSES: Dictionary = {
	GroupeRestriction.ALL: [],
	GroupeRestriction.ARCANE: [
		Classes.MAGE, Classes.SORCIER, Classes.PSION, Classes.BISHOP,
	],
	GroupeRestriction.DIVINE: [
		Classes.CLERC, Classes.DRUIDE, Classes.PALADIN, Classes.BISHOP,
	],
	GroupeRestriction.MARTIAL: [
		Classes.GUERRIER, Classes.BARBARE, Classes.PALADIN, Classes.RODEUR, Classes.SAMURAI,
		Classes.NINJA, Classes.MOINE,
	],
	GroupeRestriction.EXPERT: [
		Classes.VOLEUR, Classes.BARDE, Classes.ALCHIMISTE, Classes.INGENIEUR,
	],
	GroupeRestriction.SIMPLE: [
		Classes.VOLEUR, Classes.MAGE, Classes.CLERC, Classes.BARDE, Classes.MOINE, Classes.DRUIDE,
		Classes.SORCIER, Classes.PSION, Classes.ALCHIMISTE, Classes.INGENIEUR,
		Classes.GUERRIER, Classes.BARBARE, Classes.PALADIN, Classes.RODEUR, Classes.SAMURAI,
		Classes.NINJA,
		],
	# LES ARMES DE GUERRE — la liste COURTE de qui les manie (SIMPLE contient tout le monde). Aujourd'hui les mêmes
	# classes que les MARTIAL ; à régler ici si elles doivent différer.
	GroupeRestriction.WAR: [
		Classes.GUERRIER, Classes.BARBARE, Classes.PALADIN, Classes.RODEUR, Classes.SAMURAI,
		Classes.NINJA,# Classes.MOINE,
	],
	GroupeRestriction.LIGHT: [
		Classes.VOLEUR, Classes.BARDE, Classes.RODEUR, Classes.DRUIDE, Classes.CLERC,
		Classes.SORCIER, Classes.ALCHIMISTE, Classes.INGENIEUR, Classes.GUERRIER,
		Classes.BARBARE, Classes.PALADIN, Classes.SAMURAI, Classes.NINJA,
	],
	GroupeRestriction.MEDIUM: [
		Classes.GUERRIER, Classes.BARBARE, Classes.PALADIN, Classes.RODEUR, Classes.CLERC,
		Classes.DRUIDE, Classes.SAMURAI, Classes.NINJA, Classes.BARDE,
	],
	GroupeRestriction.HEAVY: [
		Classes.GUERRIER, Classes.PALADIN, Classes.SAMURAI,
	],
}


## Les groupes croisés : les PAIRES (et triples) des quatre métiers. Ils ne se règlent pas ici — un groupe croisé
## est la RÉUNION de ses groupes (« martiales OU arcanes ») et se DÉDUIT de GROUPES_DE_CLASSES. Régler MARTIAL
## met donc à jour MARTIAL_ARCANE, MARTIAL_DIVINE et MARTIAL_EXPERT du même coup, et une classe ajoutée y entre
## seule : aucune classe n'est écrite deux fois dans ce fichier.
##
## Si l'un de ces groupes doit un jour avoir SA PROPRE liste, indépendante des deux qu'il croise, il suffit d'écrire
## son entrée dans GROUPES_DE_CLASSES : la liste écrite reprend la main (voir get_classes_du_groupe).
const GROUPES_COMBINES: Dictionary = {
	GroupeRestriction.MARTIAL_ARCANE: [GroupeRestriction.MARTIAL, GroupeRestriction.ARCANE],
	GroupeRestriction.MARTIAL_DIVINE: [GroupeRestriction.MARTIAL, GroupeRestriction.DIVINE],
	GroupeRestriction.MARTIAL_EXPERT: [GroupeRestriction.MARTIAL, GroupeRestriction.EXPERT],
	GroupeRestriction.EXPERT_ARCANE: [GroupeRestriction.EXPERT, GroupeRestriction.ARCANE],
	GroupeRestriction.EXPERT_DIVINE: [GroupeRestriction.EXPERT, GroupeRestriction.DIVINE],
	GroupeRestriction.ARCANE_DIVINE: [GroupeRestriction.ARCANE, GroupeRestriction.DIVINE],
	GroupeRestriction.MARTIAL_ARCANE_EXPERT: [GroupeRestriction.MARTIAL, GroupeRestriction.ARCANE, GroupeRestriction.EXPERT],
	GroupeRestriction.MARTIAL_ARCANE_DIVINE: [GroupeRestriction.MARTIAL, GroupeRestriction.ARCANE, GroupeRestriction.DIVINE],
	GroupeRestriction.MARTIAL_EXPERT_DIVINE: [GroupeRestriction.MARTIAL, GroupeRestriction.EXPERT, GroupeRestriction.DIVINE],
}


# La largeur d'une INFO-BULLE, en CARACTÈRES. Godot ne coupe pas le texte d'une bulle : une description d'une seule
# longue phrase — « A creature you touch regains a number of hit points… », ce que portent les sorts importés du
# compendium — sortait par la droite de l'écran. Ce sont donc nos affichages qui plient, aux mots, à cette largeur.
#
# Plus grand, la bulle s'élargit ; plus petit, elle monte en hauteur. Voir PopupFichePerso.
const LARGEUR_INFO_BULLE: int = 100

# Les capacités qu'on ne peut pas lancer : MASQUÉES (le défaut), ou GRISÉES. Grisées, elles disent qu'elles
# EXISTENT et que c'est le COÛT qui bloque — un sort de niveau 3 quand on n'a aucun emplacement de niveau 3.
#
# Ça ne concerne que la liste d'actions du combat (voir FicheEntite.get_capacites_a_proposer_en_combat) : la FICHE
# de personnage montre toujours tout, et le menu de camp propose exprès ce qu'on ne peut pas payer.
const AFFICHER_LES_CAPACITES_INUTILISABLES: bool = false

# La CHARGE (l'encombrement) : les seuils, par système. C'est ici qu'on règle le rythme du jeu.
##
##   • en d20, un MULTIPLICATEUR DE LA FORCE, en kilos : on porte sans peine 2,5 fois sa Force ;
##   • en d100, un NOMBRE D'OBJETS de sac (l'équipement ne compte pas, voir Charge).
##
## Au-delà du PREMIER seuil on est ENCOMBRÉ : malus au combat, et la marche use plus vite. Au-delà du SECOND on
## est SURCHARGÉ : immobilisé, il faut jeter des objets pour avancer. Voir Charge.
const CHARGE_D20_ENCOMBRE: float = 2.5
const CHARGE_D20_SURCHARGE: float = 5.0
const CHARGE_D100_ENCOMBRE: int = 8
const CHARGE_D100_SURCHARGE: int = 15

## Les valeurs de modification, par seuil et par système : c'est le pendant des seuils ci-dessus, chaque palier a
## donc la sienne — on peut durcir la surcharge sans toucher à l'encombrement.
##
## Deux systèmes, deux échelles : en d20 les jets se comptent en petites unités (1, 2), en d100 en dizaines de pour
## cent (5, 10). Ce sont `get_malus_encombrement` et `get_malus_surcharge` qui choisissent la bonne selon le SYSTÈME
## DE LA PARTIE — les appelants ne connaissent que ces deux fonctions.
const CHARGE_D20_EFFET_ENCOMBRE: int = 1
const CHARGE_D20_EFFET_SURCHARGE: int = 2
const CHARGE_D100_EFFET_ENCOMBRE: int = 5
const CHARGE_D100_EFFET_SURCHARGE: int = 10

## La marche coûte plus cher quand on est chargé : le rythme de fatigue est multiplié d'autant (1,5 = un tiers
## d'usure en plus qu'un camarade léger, voir Charge et Fatigue).
const FATIGUE_ENCOMBRE: float = 1.5

# La FATIGUE : les rythmes, les seuils et les durées. C'est ici qu'on règle l'usure du jeu.
##
## Elle n'existe qu'en d20 : le d100 est un jeu d'un autre genre, le classeur d'origine ne connaît pas l'usure, on
## l'y ignore complètement — rien ne s'accumule, aucun palier ne s'applique, rien ne s'affiche (ni la fiche, ni les
## tableaux de l'auberge, de la taverne et du temple, ni la ligne du donjon). Voir Fatigue.est_geree().
##
## La fatigue est une valeur FINE : le calcul n'est jamais arrondi, et un pas de donjon vaut 0,17 point (2 minutes à
## 5/heure) — c'est leur SOMME qui compte. Seule l'ÉCRITURE pour le joueur est un entier TRONQUÉ (49,5 se lit 49),
## pour ne jamais annoncer plus de fatigue qu'il n'y en a (voir Fatigue.get_texte).
const FATIGUE_MAX: int = 100              # le bout du rouleau
const FATIGUE_PAR_HEURE_DONJON: float = 3.0   # marcher sous terre
const FATIGUE_PAR_HEURE_ROUTE: float = 1.0    # marcher sur la route
## Chacun s'use à son rythme selon sa CONSTITUTION : le ratio vaut `15 / Constitution`, et c'est la VALEUR de la
## caractéristique — pas son modificateur — qui compte. 15 = le rythme nominal, 10 = une fois et demie plus vite,
## 20 = 0,75 fois. Voir Fatigue.get_ratio_constitution.
const FATIGUE_CONSTITUTION_REFERENCE: int = 15
const FATIGUE_SEUIL_FATIGUE: int = 60     # « Fatigué » : −1 à tout les jets et dd
const FATIGUE_SEUIL_EPUISE: int = 80      # « Épuisé » : −2 à tout les jets et dd
const FATIGUE_SEUIL_ROMPU: int = 100      # « Rompu » : −4 à tout et double dégâts subis
const FATIGUE_EFFET_SEUIL_1: int = 1
const FATIGUE_EFFET_SEUIL_2: int = 2
const FATIGUE_EFFET_SEUIL_3: int = 4
const MINUTES_PAR_PAS: float = 1.0        # la durée d'un pas de donjon (l'étage peut en décider autrement)
## LE DÉPLACEMENT SUR LA CARTE EST FLUIDE : le pion glisse le long de son chemin hexagonal en temps réel. Cette
## constante est la cadence de ce temps réel — le nombre de SECONDES RÉELLES que coûte UNE HEURE DE JEU de marche.
## Une case qui coûte 2 h à traverser prend donc 6 s, une case à 6 h (marais) en prend 18 : le pion ralentit sur
## les terrains difficiles. La baisser accélère toute la carte, la monter la ralentit.
const SECONDES_PAR_HEURE_DE_MARCHE: float = 1.5
## La cadence des ÉVÉNEMENTS DE ROUTE : un tirage d'événement au plus toutes ces heures de marche. C'est
## l'ancienne « étape » de 4 h, qui ne pilote plus le déplacement (celui-ci est continu, voir
## SECONDES_PAR_HEURE_DE_MARCHE) : elle ne cadence plus que ce que la route raconte. Un trajet plus long que ça
## juge donc plusieurs fois, et la dernière portion d'un trajet juge quand même une fois (voir
## Voyage.tirer_evenements). Baisser cette valeur rend la route plus bavarde.
const HEURES_PAR_CRENEAU: float = 4.0
const MINUTES_FOUILLE: float = 10.0       # une inspection de case
const MINUTES_GESTE: float = 10.0         # forcer une serrure, désamorcer, enfoncer une porte
## Ce que vaut un ROUND hors combat, en MINUTES : une durée écrite en rounds doit s'éteindre aussi dans un donjon,
## et c'est alors l'horloge de la partie qui la compte, comme un pas (MINUTES_PAR_PAS), une fouille
## (MINUTES_FOUILLE), un geste (MINUTES_GESTE) et un créneau d'événements de route (HEURES_PAR_CRENEAU). Elle vaut
## la durée d'un PAS : une bénédiction de dix rounds tient dix minutes de marche.
const MINUTES_PAR_ROUND: float = MINUTES_PAR_PAS
## Ce qu'un combat coûte à l'horloge, en MINUTES : les deux écrans l'ajoutent en terminant (voir
## FinDeCombat.clore_la_rencontre), une protection de huit heures en survit donc trente-deux rencontres.
const MINUTES_COMBAT: float = 15.0

## CE QUE LA NUIT EFFACE, PAR QUALITÉ DE REPOS : la part de la fatigue accumulée qui disparaît ainsi que la quantité de SP récupérée (la seconde réserve, voir get_nom_reserve_sp)
## (0,25 = un quart). Ce sont les valeurs des qualités du jeu — voir Repos et QualiteRepos.
const REPOS_RATIO_CAMP: float = 0.25
const REPOS_RATIO_ECURIE: float = 0.35
const REPOS_RATIO_DORTOIR: float = 0.5
const REPOS_RATIO_CHAMBRE: float = 0.85
const REPOS_RATIO_SUITE: float = 1.0

# type de repos utilisé pour les pv/mp
const REPOS_BASE_TYPE: int = RestTypeValues.ROLL

# quantités de pv/mp regagnés en style qty
const REPOS_CAMP_PV_ROLL: String = "0"
const REPOS_ECURIE_PV_ROLL: String = "1"
const REPOS_DORTOIR_PV_ROLL: String = "1d8"
const REPOS_CHAMBRE_PV_ROLL: String = "2d8"
const REPOS_SUITE_PV_ROLL: String = "4d8"

# ratios de pv/mp regagnés en style %
const REPOS_CAMP_PV_PERCENT: float = 0.10
const REPOS_ECURIE_PV_PERCENT: float = 0.25
const REPOS_DORTOIR_PV_PERCENT: float = 0.50
const REPOS_CHAMBRE_PV_PERCENT: float = 0.75
const REPOS_SUITE_PV_PERCENT: float = 1.0

# niveau maximum des slots regagnés au repos
const REPOS_CAMP_SLOTS_MAX: int = 3
const REPOS_ECURIE_SLOTS_MAX: int = 5
const REPOS_DORTOIR_SLOTS_MAX: int = 7
const REPOS_CHAMBRE_SLOTS_MAX: int = -1
const REPOS_SUITE_SLOTS_MAX: int = -1

# Les prix des services de la ville — l'auberge et le temple. Un prix est celui du CATALOGUE ; un LIEU peut le
# MAJORER (voir FicheSite.majoration_prix_auberge et majoration_prix_temple) : la majoration est un réglage du site,
# le prix est celui du service.
#
# --- L'AUBERGE : le prix d'UNE personne, par qualité de lit (voir Repos.get_qualites).
const PRIX_AUBERGE_ECURIE: int = 0
const PRIX_AUBERGE_DORTOIR: int = 5
const PRIX_AUBERGE_CHAMBRE: int = 20
const PRIX_AUBERGE_SUITE: int = 50

# Les prix des sacrements du temple vivent dans leurs fiches (`Resources/Sacrements`) : la résurrection, le
# miracle et la réparation du drain se paient par niveau, et `ServicesDuTemple.cout_pour` multiplie leur `cout`.

# Le DD des sorts et des capacités : la difficulté qu'une cible doit ATTEINDRE pour échapper à un effet
## (« DD 15, sauvegarde de Vigueur »). Sa formule s'écrit une seule fois, dans EffetCapacite.get_dd() :
##
##     DD = la BASE ci-dessous
##          + le modificateur de la caractéristique du lanceur (celle que l'effet déclare, stat_dd)
##          + les bonus de son DD (objets, dons, états, et le malus d'action de la fatigue)
##          + la croissance de niveau (une FORMULE, réglée sur l'effet ou sur la fiche, voir CROISSANCES_DE_DD)
const DD_BASE: int = 10

## La difficulté de la levée d'états de l'ÉDITION 3 : 11 + le niveau du lanceur (le « caster level check » du
## 3.5, dont le DD vaut 11 + le niveau de lanceur de l'effet qu'on dissipe).
##
## Elle est séparée de `DD_BASE` : l'une règle la magie qu'on lance, l'autre la magie qu'on DÉFAIT (voir
## FicheEntite._levee_par_le_niveau_du_lanceur). L'édition 5, elle, utilise `DD_BASE` : 10 + le niveau du sort visé.
const DD_DE_LA_LEVEE_3E: int = 11

## La croissance du DD par le NIVEAU, en FORMULE : certaines éditions font monter la difficulté des sorts avec
## celui qui les lance, et c'est la seule façon de donner un DD à un pouvoir qui n'en a pas d'écrit. `niveau` y
## est le niveau du LANCEUR (bonus de niveau de lanceur compris) et une formule VIDE vaut 0 — le défaut, et le
## cas de la 3e édition.
##
##   • ""                    — la difficulté ne suit pas le niveau (le défaut) ;
##   • "niveau / 2"          — la moitié du niveau, arrondie vers le bas (la 4e édition) ;
##   • "niveau"              — le niveau entier ;
##   • DD_BONUS_DE_MAITRISE  — le bonus de maîtrise de la 5e : c'est LUI que la 5e ajoute, pas le niveau ;
##   • et toute autre formule — le champ est ouvert, voir CROISSANCES_DE_DD pour celles que le menu propose.
##
## Un `dd_fixe` écrit sur l'effet (« DC 18 » du compendium) l'emporte sur tout cela : une difficulté ÉCRITE ne se
## calcule pas. Formule lue à un seul endroit : `FicheEntite.get_dd_de_base`, qui l'évalue par `Formules.valeur`.

## La formule du bonus de maîtrise (5e édition), `niveau` étant celui du LANCEUR : +2 du niveau 1 au 4, puis +1
## tous les quatre niveaux (+3 au 5, +4 au 9, +5 au 13, +6 au 17) — et au-delà elle continue de monter.
##
## Elle sert le DD des sorts (`get_dd_de_base`) et le terme général de la 5e (`FicheEntite.get_bonus_edition` :
## sauvegardes maîtrisées, compétences, CA). L'attaque a son propre terme, sur les données (voir TERMES_D_ATTAQUE).
const DD_BONUS_DE_MAITRISE: String = "2 + (niveau - 1) / 4"

## La moitié du niveau, arrondie vers le bas — la formule de la 4e édition, PARTAGÉE comme la précédente : la
## croissance « demi-niveau » du DD et le terme général de la 4e (`FicheEntite.get_bonus_edition`, qui sert sa CA,
## son initiative et ses sauvegardes). C'est une formule, jamais un énuméré.
const TERME_DEMI_NIVEAU: String = "niveau / 2"

## Les croissances de DD que le menu propose (voir MenusDeLInspecteur) : le défaut (vide), puis les trois règles
## connues. Aide à la SAISIE, jamais un verrou : une formule que ce catalogue ne connaît pas s'écrit quand même.
const CROISSANCES_DE_DD: Array[String] = [
	"",
	TERME_DEMI_NIVEAU,
	"niveau",
	DD_BONUS_DE_MAITRISE,
]

# La CUMULABILITÉ d'un modificateur : quand deux sources touchent la MÊME valeur, s'ajoutent-elles ou une seule
## compte-t-elle ? C'est la question que pose chaque lecture de statistique (voir FicheEntite.get_stat_totale) :
##
##     total = la base + TOUS les modificateurs CUMULABLES + UN SEUL modificateur non cumulable
##
## Le défaut dépend de la SOURCE : un OBJET et un DON sont PERMANENTS (deux anneaux +1 donnent +2, deux dons se
## cumulent) ; un ÉTAT est TEMPORAIRE (deux renforts sur la même valeur n'en laissent qu'un, le plus fort de la
## famille du DERNIER POSÉ, voir FicheEntite._gagnant_des_non_cumulables). Voir EffetCapacite.cumul (par effet) et
## FicheItem.cumulable (par pièce).
enum Cumul {
	SELON_LA_SOURCE,  ## le défaut : un objet ou un don se cumule, un état concourt
	CUMULABLE,        ## s'ajoute toujours, même à un autre modificateur de la même valeur
	NON_CUMULABLE     ## concourt pour la place unique, quelle que soit sa source
}

# Règles du jeu
# Deux points de configuration du moteur. Un jour, des options de partie les basculeront ;
# en attendant, c'est ICI qu'on choisit, et nulle part ailleurs.
## PV de départ d'un personnage de niveau 1 : true = le MAXIMUM de son dé de vie (la convention D&D), false = le
## dé est LANCÉ, comme à chaque montée de niveau.
const PV_MAX_AU_NIVEAU_1: bool = false

## PV maximum à la montée de niveau : true = chaque montée donne le MAXIMUM du dé de vie de la classe (au lieu du
## dé lancé), comme la convention de `PV_MAX_AU_NIVEAU_1` au niveau 1 — les deux vont naturellement ensemble.
##
## Comme lui, ce n'est que le DÉPART : c'est le RÉGLAGE du joueur qui tranche
## (`Options.get_pv_max_a_la_montee`), et cette constante est le défaut d'une installation neuve.
const PV_MAX_A_LA_MONTEE: bool = false

## Les PV des ennemis : true = au début de chaque rencontre, les points de vie d'une créature ENNEMIE sont TIRÉS
## de ses dés de vie (`FicheEntite.hd`) au lieu d'être lus dans sa fiche — cinq gobelins de « 3d8 » n'ont donc plus
## tous 13 PV.
##
## Le repli est automatique : une fiche qui n'ÉCRIT PAS de dés de vie garde les PV de sa fiche, cas de tout le
## bestiaire du d100. Voir `FicheEntite.hd`, dont le défaut est VIDE pour cette raison : un défaut « 1d10 » aurait
## fait jeter tout le bestiaire du d100 à 1-10 PV.
##
## Elle vaut pour tout ce qui entre en scène, alliés invoqués compris : les bandes d'une rencontre, un renfort
## d'IA en cours de combat, un allié invoqué par la troupe, et la nouvelle forme d'une métamorphose. Un HÉROS
## garde les siens (ils sont gagnés niveau après niveau, voir appliquer_definition_classe).
##
## Comme les deux réglages de PV qui précèdent, ce n'est que le DÉPART : c'est le RÉGLAGE du joueur qui tranche
## (`Options.get_pv_des_ennemis_tires`).
const PV_DES_ENNEMIS_TIRES: bool = false

## Le SYSTÈME DE RÈGLES d'une partie. Le d20 (D&D / Wizardry) et le d100 (le moteur d'origine, celui de l'Excel)
## ne se mélangent jamais dans la même partie : c'est une option FIXE, choisie ici, et tout le jeu s'y conforme —
## les définitions de classe et de race, les caractéristiques utilisées, les fiches de monstre
## (`FicheEntite.systeme`) et les pouvoirs (`FicheCapacite.systeme`), qui portent tous leur système.
enum SystemeRegles {
	D20,  ## D&D / Wizardry : classe d'armure, bonus de touche, 6 caractéristiques
	D100, ## Le moteur d'origine : att/def/matt/mdef, Agilité et Mental, PV et dégâts plus élevés
	## Le JEU STRATÉGIQUE (SRPG), troisième jeu du moteur : ce n'est pas un mode, c'est un SYSTÈME — un mode dit
	## comment se joue une bataille (plateau, déploiement, quantités), un système comment le monde marche (qui
	## touche, qui critique, ce que la feuille affiche). Il contient le socle du d100 (dégâts, effets, résistances),
	## les quatre règles du combat stratégique (voir `ReglesStrategiques`), son vocabulaire (Skill, Speed, Magie,
	## Résistance, Luck — voir `NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME`) et sa feuille (à venir). La feuille de
	## personnage, elle, ne connaît que le système.
	##
	## Ajouté en fin d'énuméré : le système part dans la sauvegarde sous forme d'index
	## (`SaveData.systeme_de_regles`), donc insérer au milieu rebrancherait les parties existantes.
	SRPG
}

## Le mode de sauvegarde d'une partie : c'est une propriété de la PARTIE et non un réglage qu'on retourne en
## jouant — il se choisit à la création (le défaut vient des options, voir Options.get_mode_par_defaut), part dans
## la sauvegarde, et une partie commencée ne change plus de mode.
##
##   • HARDCORE — la partie s'écrit TOUTE SEULE : à chaque changement d'écran, à chaque début et fin de combat, à
##     chaque geste de gestion.
##   • MANUEL — l'écriture automatique ne touche jamais le slot du joueur : elle alimente une sauvegarde
##     AUTOMATIQUE à part (voir GameState.chemin_autosave), qu'on ne reprend que depuis l'écran de chargement ; le
##     slot ne bouge que sur un geste explicite (taverne, menu de camp).
##
## Une sauvegarde d'avant ce champ est HARDCORE.
enum ModeSauvegarde {
	HARDCORE,  ## La partie s'écrit seule : le joueur ne peut rien annuler
	MANUEL     ## Le slot du joueur ne bouge que sur « Sauvegarder » ; l'autosave garde la reprise
}


## Le nom du mode, tel qu'il s'écrit à l'écran (la liste des sauvegardes). Comme les noms de réserves
## (voir get_nom_reserve_magie), le mot vit ICI et nulle part ailleurs.
static func get_nom_mode(mode: ModeSauvegarde) -> String:
	return Traduction.texte("CONST_NOM_MODE_TEXT_MANUEL" if mode == ModeSauvegarde.MANUEL else "CONST_NOM_MODE_TEXT_HARDCORE")

## L'ÉDITION du d20 : les trois donjons « d20 ascendant » que ce moteur sait faire tourner. Ce n'est pas un
## système de règles — la partie reste en d20 (voir SystemeRegles) —, c'est l'édition qui dit COMMENT les nombres
## se construisent au fil des niveaux ; elle se porte sur l'ENTITÉ, pas sur la partie.
##
## Ce que chacune ajoute au NIVEAU (voir FicheEntite.get_terme_edition) :
##   • 3e : les compétences se paient en POINTS répartis à chaque montée, et un terme de niveau pour les
##     SAUVEGARDES seules (« 2 + niveau/2 » pour celles que la classe MAÎTRISE, « niveau/3 » pour les autres) ;
##   • 4e : la moitié du niveau, arrondie vers le bas, sur TOUT ce qui se compare — CA, défenses, compétences,
##     initiative ;
##   • 5e : le bonus de maîtrise (2 + (niveau-1)/4) sur les compétences et les sauvegardes MAÎTRISÉES seulement.
## Les termes affectant les jets d'attaque et le DD des sorts sont séparés dans terme_attaque et scaling_dd.
enum EditionD20 {
	EDITION_3,  ## points de compétence, plus les termes de ses sauvegardes (attaque et DD réglés à part)
	EDITION_4,  ## + niveau/2 partout (sauf attaque à régler ailleurs)
	EDITION_5   ## + bonus de maîtrise (compétences et sauvegardes maîtrisées, attaque et DD réglés à part)
}

## Les trois jets de sauvegarde du d20, par leur nom : celui que les fiches écrivent dans les trois champs de
## `FicheEntite` (`vigueur`, `reflexe`, `volonte`), dans la liste `sauvegardes_maitrisees` — lue par
## « `nom_stat in sauvegardes_maitrisees` » — et dans les clés du dictionnaire `sauvegardes` d'une classe. Une faute
## de frappe y est SILENCIEUSE : « viguer » ne maîtrise rien et rien ne le dit. C'est ce catalogue qui donne son menu
## au champ comme à la clé du dictionnaire (voir `MenusDeLInspecteur`), et ces trois mots sont aussi les noms des
## champs de `FicheEntite` : on ne les renomme pas.
const SAUVEGARDES: Array[String] = ["vigueur", "reflexe", "volonte"]

## Les deux formules du terme de la 3e édition pour les sauvegardes : la MÊME paire que pose la 5e — la
## sauvegarde que la classe MAÎTRISE (`FicheEntite.sauvegardes_maitrisees`) contre les autres — avec d'autres
## nombres, la maîtrisée suivant le niveau de près et l'ordinaire de loin.
##
## La division est ENTIÈRE, celle de tout le projet (le Fix() du classeur VBA, voir Formules) : « niveau/2 » vaut
## 0 au niveau 1 et « niveau/3 » vaut 0 jusqu'au niveau 3 ; l'arrondi n'est pas écrit ici, il est dans la lecture
## de la formule. C'est `FicheEntite.get_terme_edition` qui les lit, et personne ne les recopie en clair.
const TERME_SAUVEGARDE_MAITRISEE_EDITION_3: String = "2 + niveau / 2"
const TERME_SAUVEGARDE_ORDINAIRE_EDITION_3: String = "niveau / 3"

## Le lexique du terme d'attaque, pour le menu du champ `terme_attaque`. La règle vit dans les DONNÉES, sur le
## champ `terme_attaque` de la CLASSE et de la FICHE, exactement comme la croissance du DD. Ce que chaque édition
## y écrit :
##
##   • 3e : RIEN (le vide vaut 0) — c'est la TABLE de la classe qui parle, elle seule ;
##   • 4e : « niveau / 2 » ;
##   • 5e : le bonus de maîtrise.
##
## Aide à la SAISIE, jamais un verrou : une formule que ce catalogue ne connaît pas s'y écrit quand même.
const TERMES_D_ATTAQUE: Array[String] = [
	"",
	TERME_DEMI_NIVEAU,
	"niveau",
	DD_BONUS_DE_MAITRISE,
]

## Les trois progressions d'attaque de la 3e, proposées par le menu (voir MenusDeLInspecteur) : elles s'écrivent
## dans le champ `attaque` de la classe, comme n'importe quelle progression. Le clerc est à 3/4 (« +0, +1, +2,
## +3, +3, +4… », la progression du prêtre du livre), pas à 2/3.
##
## Ce sont des suggestions, jamais un verrou : la classe peut écrire sa propre formule.
const PROGRESSIONS_D_ATTAQUE_3E: Array[String] = [
	"",
	"niveau",
	"niveau * 3 / 4",
	"niveau / 2",
]

## Le malus de la 3e édition sur une arme que la classe ne maîtrise pas : la maîtrise d'une arme n'est pas une
## CONDITION pour frapper — tout le monde frappe avec tout —, mais une arme dont la classe ne connaît pas la famille
## se manie MAL : −4 au jet d'attaque. C'est le pendant du choix de la 5e (l'arme inconnue ne reçoit pas le bonus
## de maîtrise) et le contraste avec la 4e (l'arme CONNUE ajoute son bonus, voir `FicheItem.bonus_maitrise_4e`).
##
## C'est un malus comme un autre, et il SE CUMULE : un personnage qui frappe de la MAIN SECONDAIRE avec une arme
## inconnue paie les DEUX — ce −4 et `penalite_main_secondaire` —, pour deux raisons différentes.
##
## Négatif, et écrit tel quel : la valeur s'ajoute au jet d'attaque, et la porter à 0 éteint la règle. Seul lecteur :
## `FicheEntite.get_ajustement_de_maitrise_de_l_arme`, et personne ne recopie « -4 » ailleurs.
const MALUS_ARME_NON_MAITRISEE_EDITION_3: int = -4

## Comment le repos rend les PV et les MP : un RÉGLAGE DE LA PARTIE, offert en choix dans le fichier de
## configuration (voir ConfigurationPartie.repos_type) :
##
##   • ROLL    : on rend un JET, lu par DiceUtils (« 1 », « 1d8 », « 2d8 »…) et augmenté du MODIFICATEUR DE
##               CONSTITUTION du personnage ;
##   • PERCENT : on rend une PART de ce qui manque (0.5 = la moitié, 1.0 = tout).
##
## Les deux ne concernent que les PV et les MP (les mêmes constantes servent aux deux réserves : REPOS_*_PV_ROLL /
## REPOS_*_PV_PERCENT, plus bas) ; le SP, la fatigue et les emplacements de sorts ont leurs propres réglages, voir
## Repos et QualiteRepos. `REPOS_BASE_TYPE` n'est que le point de départ du code : c'est la configuration de la
## partie qui fait foi (voir Repos.get_type_de_repos).
enum RestTypeValues {
	ROLL,
	PERCENT
}

## Le nom AFFICHÉ d'un mode de repos, pour le journal du démarrage et les écrans.
const NOMS_REPOS_TYPES: Dictionary = {
	RestTypeValues.ROLL: "REPOS_TYPE_ROLL_TEXT",
	RestTypeValues.PERCENT: "REPOS_TYPE_PERCENT_TEXT",
}

static func get_nom_repos_type(type: RestTypeValues) -> String:
	return Traduction.texte(NOMS_REPOS_TYPES.get(type, "CONST_NOM_REPOS_TYPE_TEXT"))

## Le nom d'une édition, pour le journal et les écrans. Rend « d20 » si l'édition est inconnue.
static func get_nom_edition(edition: EditionD20) -> String:
	match edition:
		EditionD20.EDITION_3:
			return Traduction.texte("CONST_NOM_EDITION_TEXT_EDITION_3")
		EditionD20.EDITION_4:
			return Traduction.texte("CONST_NOM_EDITION_TEXT_EDITION_4")
		EditionD20.EDITION_5:
			return Traduction.texte("CONST_NOM_EDITION_TEXT_EDITION_5")
	return Traduction.texte("d20")

## Le système de règles PAR DÉFAUT du projet : la seule ligne à changer pour faire un jeu en d100.
##
## Ce n'est pas la vérité en cours de partie : celle-ci vit dans `GameState.systeme_de_regles`,
## qui est sauvegardée (un jeu joue d20 ou d100, jamais les deux). Cette constante ne sert qu'à
## initialiser ce champ.
const SYSTEME_DE_REGLES: SystemeRegles = SystemeRegles.D20

const NOMS_SYSTEMES: Dictionary = {
	SystemeRegles.D20: "d20",
	SystemeRegles.D100: "d100",
	## Le nom court du jeu stratégique, celui qu'on lit dans un journal (« Système : srpg »).
	SystemeRegles.SRPG: "SYSTEME_SRPG_TEXT"
}

## Nom court d'un système ("d20"), pour les journaux et les résumés.
static func get_nom_systeme(systeme: SystemeRegles) -> String:
	return Traduction.texte(NOMS_SYSTEMES.get(systeme, "d20"))

## Le nom affiché de la réserve de magie : « TP » en d100 (points de technique du classeur
## d'origine), « MP » en d20. En interne la réserve reste `mp_*`.
static func get_nom_reserve_magie() -> String:
	return Traduction.texte("COMMON_TP_TEXT" if GameState.systeme_de_regles == SystemeRegles.D100 else "CONST_NOM_RESERVE_MAGIE_TEXT_MP")


## Le nom affiché de la SECONDE RÉSERVE (`sp_actuels` / `sp_max`) : « SP », le nom de ses variables.
##
## Ne pas confondre avec la VIGUEUR, qui appartient au jet de défense du d20 : le champ
## `FicheEntite.vigueur`, la clé `sauvegardes["vigueur"]`, le bonus d'objet `bonus_vigueur`,
## l'abrégé « VIG » et `TypeSauvegarde.VIGUEUR` (voir ReglesD20.DEFENSES_DE_SAUVEGARDE).
##
## Comme les autres noms de réserves et de modes (voir get_nom_reserve_magie, get_nom_mode), le mot
## vit ici et nulle part ailleurs : les écrans et les journaux le lisent.
static func get_nom_reserve_sp() -> String:
	return Traduction.texte("CONST_NOM_RESERVE_SP_TEXT")


## ==============================================================================
## COMMENT ON NOMME LA DÉFENSE ET L'ATTAQUE D'UN OBJET
## ==============================================================================
## Un objet qui renforce la défense écrit toujours dans `bonus_classe_armure`, mais les deux systèmes
## ne l'appellent pas pareil : « CA » en d20 (classe d'armure qui s'ajoute à 10), « Déf » en d100
## (défense calculée : Constitution + l'armure, voir STATS_DERIVEES_D100). Idem pour le bonus
## d'attaque : « Attaque » en d20, « Att » en d100. C'est de l'AFFICHAGE : la donnée ne change pas
## de champ.
static func get_nom_defense() -> String:
	return Traduction.texte("CONST_NOM_DEFENSE_TEXT_DEF" if GameState.systeme_de_regles == SystemeRegles.D100 else "COMMON_CA_TEXT")


static func get_nom_attaque() -> String:
	return Traduction.texte("COMMON_ATT_TEXT" if GameState.systeme_de_regles == SystemeRegles.D100 else "COMMON_ATTAQUE_TEXT")


## Le malus d'encombrement dans l'échelle du système : 2 points en d20, 10 en d100. Seul le palier
## « Encombré » s'en sert (voir Charge).
static func get_malus_encombrement() -> int:
	if GameState.systeme_de_regles == SystemeRegles.D100:
		return CHARGE_D100_EFFET_ENCOMBRE
	return CHARGE_D20_EFFET_ENCOMBRE


## Le malus de surcharge, sur le même principe, avec sa propre valeur dans chaque système. Il
## s'ajoute à l'immobilisation, punition principale de ce palier.
static func get_malus_surcharge() -> int:
	if GameState.systeme_de_regles == SystemeRegles.D100:
		return CHARGE_D100_EFFET_SURCHARGE
	return CHARGE_D20_EFFET_SURCHARGE


## ==============================================================================
## COMMENT UN PERSONNAGE OBTIENT SES CARACTÉRISTIQUES
## ==============================================================================
## Un choix de RÈGLES : les deux jeux n'ont pas la même création. Le d20 (Wizardry) fait répartir
## une réserve de points ; le d100 ne distribue rien : on choisit une classe, et c'est elle qui
## donne le profil (base fixe + ses modificateurs de classe, comme une race en donne en d20).
enum MethodeCaracteristiques {
	AUCUNE,      ## base fixe (BASES_SANS_REPARTITION : 10 en d20, 7 en d100) + les modificateurs
	REPARTITION, ## base + une réserve de points à répartir : le d20 / Wizardry
	TIRAGE       ## un lancer de jet par caractéristique (voir ConfigurationPartie.jet_caracteristiques)
}

## La méthode est une règle de partie (`ConfigurationPartie.methode_caracteristiques`), lue par
## `CreationPersonnage.get_methode()`. Ce qui reste ici, c'est la valeur de DÉPART d'un système,
## pour une configuration qui n'en dit rien.
const METHODE_CARACTERISTIQUES_PAR_SYSTEME: Dictionary = {
	## Répartition d'une réserve de points.
	SystemeRegles.D20: MethodeCaracteristiques.REPARTITION,
	## Base fixe donnée par la classe.
	SystemeRegles.D100: MethodeCaracteristiques.AUCUNE,
}

static func get_methode_caracteristiques_par_defaut(systeme: SystemeRegles) -> MethodeCaracteristiques:
	return METHODE_CARACTERISTIQUES_PAR_SYSTEME.get(systeme, MethodeCaracteristiques.REPARTITION)


## La base d'une répartition, par système : le plancher de chaque caractéristique AVANT les
## modificateurs (la race et la classe les ajoutent, voir `CreationPersonnage.get_stats_finales`).
## Le d100 part de 4 contre 8 en d20 : ses profils de classe sont plus généreux.
##
## Ne concerne que la répartition : le mode AUCUNE a `BASES_SANS_REPARTITION`, le mode TIRAGE part
## du dé.
const BASES_DE_REPARTITION: Dictionary = {
	SystemeRegles.D20: 8,
	SystemeRegles.D100: 4,
}

static func get_base_de_repartition(systeme: SystemeRegles) -> int:
	return int(BASES_DE_REPARTITION.get(systeme, 8))


## Le jet par défaut d'une méthode, lu par `DiceUtils.get_value` (voir
## `ConfigurationPartie.jet_caracteristiques`) :
##   • REPARTITION : ce qui remplit la RÉSERVE de points, entier fixe (« 27 ») ou dés
##     (« 1d10e+4 » : la réserve est alors tirée à chaque personnage) ;
##   • TIRAGE : ce qui est lancé UNE FOIS PAR CARACTÉRISTIQUE (« 4d6h3 », notation de DiceUtils).
## Un nombre est une formule sans dé : c'est l'usage de la valeur qui distingue les deux modes.
## Jamais `int(texte)` : Godot COLLE les chiffres qu'il rencontre, `int("1d10e+4")` vaut 1104.
## Le défaut suit la MÉTHODE, pas le système.
const JETS_CARACTERISTIQUES_PAR_METHODE: Dictionary = {
	MethodeCaracteristiques.AUCUNE: "",
	MethodeCaracteristiques.REPARTITION: "1d10e+4",
	MethodeCaracteristiques.TIRAGE: "4d6h3",
}

static func get_jet_caracteristiques_par_defaut(methode: MethodeCaracteristiques) -> String:
	return str(JETS_CARACTERISTIQUES_PAR_METHODE.get(methode, "15"))


## La base du mode AUCUNE, par système : 10 en d20 (où ce mode n'arrive jamais), 7 en d100, où c'est
## le mode du classeur. Le modificateur de la race et le profil de la classe s'y ajoutent.
##
## C'est une BASE, pas une valeur : le profil d'une classe du d100 s'exprime en « colonnes B- du
## classeur − cette base » (voir `DefinitionClasse.modificateurs_stats`). La changer
## décale les profils avec elle : `base + profil = la feuille` doit rester vrai.
const BASES_SANS_REPARTITION: Dictionary = {
	SystemeRegles.D20: 10,
	SystemeRegles.D100: 7,
	## Le SRPG partage la base du d100, son socle.
	SystemeRegles.SRPG: 7,
}

static func get_base_sans_repartition(systeme: SystemeRegles) -> int:
	return int(BASES_SANS_REPARTITION.get(systeme, 7))


## Les caractéristiques du SRPG sont dans `STATS_SYSTEME_SRPG`, auprès des deux autres listes de
## système.

## Cette caractéristique est-elle de celles qu'une CLASSE peut nommer, DANS SON SYSTÈME ? La question
## se pose par système : la Chance du SRPG n'existe pas en d100, et une classe d100 qui la nommerait
## créerait un champ que personne ne lit. La liste vient de `get_stats_du_systeme`, seule source.
static func est_une_caracteristique_de_classe(cle: String, systeme: SystemeRegles) -> bool:
	return get_stats_du_systeme(systeme).has(cle)


## Les noms affichés des caractéristiques, par système : dans le jeu SRPG, les mêmes
## caractéristiques se lisent avec les mots de son jeu — Skill, Speed, Defense, Magie,
## Résistance — et sa Chance garde son nom.
##
## Les CLÉS DU CODE NE CHANGENT PAS : « intelligence » reste `intelligence` dans les fiches, les
## formules et les sauvegardes ; seule la LECTURE change. `mag = intelligence + bonus magique`
## continue de valoir sans qu'aucune formule soit touchée.
const NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME: Dictionary = {
	SystemeRegles.SRPG: {
		"force": "CARACTERISTIQUE_FORCE_TEXT",
		"dexterite": "CARACTERISTIQUE_SRPG_DEXTERITE_TEXT",
		"agilite": "CARACTERISTIQUE_SRPG_AGILITE_TEXT",
		"constitution": "CARACTERISTIQUE_SRPG_CONSTITUTION_TEXT",
		"intelligence": "STAT_DERIVEE_MAGIE_TEXT",
		"mental": "COMMON_RESISTANCE_TEXT",
		"chance": "CARACTERISTIQUE_CHANCE_TEXT",
	},
}

## Le nom affiché d'une caractéristique pour un système : celui qu'il déclare, sinon le nom court
## du moteur. Un système muet (ou -1, « je ne me prononce pas ») ne change rien à l'affichage.
static func get_nom_de_caracteristique(cle: String, systeme: int = -1) -> String:
	var table: Dictionary = NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME.get(systeme, {})
	if table.has(cle):
		return Traduction.texte(str(table[cle]))
	return str(cle).capitalize()

const NOMS_METHODES_CARACTERISTIQUES: Dictionary = {
	MethodeCaracteristiques.AUCUNE: "CREATION_METHODE_AUCUNE_TEXT",
	MethodeCaracteristiques.REPARTITION: "CREATION_METHODE_REPARTITION_TEXT",
	MethodeCaracteristiques.TIRAGE: "CREATION_METHODE_TIRAGE_TEXT"
}

## Nom affiché d'une méthode de création ("répartition de points"), pour les écrans et les journaux.
## Le paramètre est OBLIGATOIRE : la méthode est celle de la PARTIE, connue de
## `CreationPersonnage.get_methode()`.
static func get_nom_methode_caracteristiques(methode: MethodeCaracteristiques) -> String:
	return Traduction.texte(NOMS_METHODES_CARACTERISTIQUES.get(methode, "CONST_NOM_METHODE_CARACTERISTIQUES_TEXT"))

###########################
## Tables & Enums
###########################
## La RARETÉ — « la catégorie de niveau » d'une chose du jeu : elle fixe qui perce qui (voir
## `rarete_perce`), et c'est la même échelle pour tout le jeu, affixes compris (`FicheAffixe.rarete`,
## `Affixes.enrichir`).
##
## L'ORDRE EST LA RÈGLE : il va du plus commun au plus rare. « AUCUN » est en tête et ne se compare
## jamais : c'est le DÉFAUT « cette donnée ne se prononce pas ». Une valeur s'ajoute À LA FIN
## (l'énuméré se sauvegarde en indices).
##
## « COMMUN » est aussi le niveau des protections « contre les armes non magiques » : ni AUCUN (arme
## ordinaire, le défaut) ni COMMUN ne les percent, MAGIQUE et au-dessus les percent — effet partagé
## `Resources/Effects/*_armes_non_magiques*.tres` (voir `Outils/armes_non_magiques_des_monstres.gd`).
enum Rarete {
	AUCUN, # 0 — « je ne me prononce pas », ni une source ni une protection
	COMMUN, # 1
	MAGIQUE, # 2
	RARE, # 3
	EPIQUE, # 4
	MYTHIQUE, # 5
	LEGENDAIRE, # 6
	ARTEFACT, # 7
	DIVIN, # 8
}


## Les MATIÈRES D'ARME, second axe à côté de `Rarete`. La rareté dit « assez puissant pour percer ? »,
## la matière dit « de quoi la lame est-elle faite ? » : une arme DIVINE en fer ne blesse pas un
## loup-garou mieux qu'une hache ordinaire — voir `matiere_perce`.
##
## Les deux matières du compendium 5e : ARGENT (lycanthropes, la plupart des diables) et ADAMANTINE
## (golems, gargouille, le xorn...). Une valeur s'ajoute À LA FIN (l'énuméré se sauvegarde en
## indices). AUCUNE est le DÉFAUT « je ne me prononce pas » : ni une arme ni une protection qui se
## taisent ne percent quoi que ce soit (même garantie que `Rarete.AUCUN`).
enum Matiere {
	AUCUNE, # 0 — « je ne me prononce pas »
	ARGENT, # 1 — les armes argentées
	ADAMANTINE, # 2 — les armes en adamantine
	FER_FROID,
	MITHRIL
}


## La couleur d'une rareté pour les écrans, INDEXÉE PAR L'ÉNUMÉRÉ (voir `get_couleur_rarete`).
const RARITY_COLORS: Dictionary = {
	Rarete.AUCUN: Color.WHITE,
	Rarete.COMMUN: Color.WHITE,
	Rarete.MAGIQUE: Color.WEB_GREEN,
	Rarete.RARE: Color.DODGER_BLUE,
	Rarete.EPIQUE: Color.MEDIUM_PURPLE,
	Rarete.MYTHIQUE: Color.CRIMSON,
	Rarete.LEGENDAIRE: Color.GOLD,
	Rarete.ARTEFACT: Color.GOLDENROD,
	Rarete.DIVIN: Color.DEEP_PINK
}

enum TypeDegats {
	TRANCHANT, #0
	PERFORANT, #1
	CONTONDANT, #2
	FEU, #3
	FROID, #4
	ACIDE, #5
	ELECTRICITE, #6
	FORCE, #7
	MAGIQUE, #8
	SACRE, #9
	NECROTIQUE, #10
	SOIN, #11
	## Ajouté EN FIN d'énumération : les types sont sauvegardés comme des index (résistances des
	## fiches, éléments des capacités), insérer au milieu rebrancherait les éléments existants.
	POISON, #12
	## ==============================================================================
	## LES TYPES DU d100 (classeur d'origine, feuille « Party data »)
	## ==============================================================================
	## Le d100 a sa propre liste de 24 types (voir TYPES_DEGATS_SYSTEME_D100). Les deux jeux
	## partagent cet énuméré : un type qui veut dire la même chose des deux côtés (Feu, Poison,
	## Sacré…) n'existe qu'une fois. Toujours en fin d'énumération, comme POISON.
	PHYSIQUE,      ## « Physical » : un coup qui n'a pas d'élément propre
	ENERGIE,       ## « Energy »
	EAU,
	TERRE,
	AIR,
	GRAVITE,       ## « Gravity »
	LUMIERE,       ## « Light »
	PSYCHIQUE,   #20     ## « Psychic » : les attaques mentales
	BIO,         #21    ## « Bio » : ne touche que le vivant
	MECHANIQUE,  #22    ## « Mech » : ne touche que les machines
	MORT_VIVANT, #23   ## « Undead » : ne touche que les morts-vivants
	DESTRUCTION,   ## « Destroy »
	## Hors des 24 : « None » (aucun élément) et « Weapon » (l'élément de l'arme tenue).
	AUCUN,
	ARME,
	## Ajouté EN FIN d'énumération : c'est le « thunder » de D&D 5e. Le d100 garde ses 24 types de
	## la feuille et ne s'en sert pas.
	SONIQUE #27
}

## Le nom des types de dégâts, en minuscules et dans l'ordre de l'énuméré : seule façon de nommer
## un type (journal de combat de `ReglesCombat`, menu de l'inspecteur).
##
## L'ORDRE EST CELUI DE L'ÉNUMÉRÉ, donc le rang est la valeur : `get_noms_des_types_de_degats()[3]`
## est « feu » et `TypeDegats.FEU` vaut 3. C'est ce qui permet de nommer la clé d'une résistance
## écrite en chiffres dans les fiches (« 3 ») ; un chiffre faux vise le mauvais élément, en silence.
static func get_noms_des_types_de_degats() -> Array[String]:
	var noms: Array[String] = []
	for nom in TypeDegats.keys():
		noms.append(str(nom).to_lower())
	return noms

## Les types du d20 (D&D / Wizardry) : ceux que ses règles attaquent et que sa fiche affiche.
##
## Les deux derniers (PSYCHIQUE, SONIQUE) sont AJOUTÉS À LA FIN pour ne pas déplacer les treize
## premiers, dont l'ordre est celui que la fiche affiche et celui des résistances déjà écrites.
const TYPES_DEGATS_SYSTEME_D20: Array[TypeDegats] = [
	TypeDegats.TRANCHANT, TypeDegats.PERFORANT, TypeDegats.CONTONDANT, TypeDegats.FEU,
	TypeDegats.FROID, TypeDegats.ACIDE, TypeDegats.ELECTRICITE, TypeDegats.FORCE,
	TypeDegats.MAGIQUE, TypeDegats.SACRE, TypeDegats.NECROTIQUE, TypeDegats.SOIN,
	TypeDegats.POISON, TypeDegats.PSYCHIQUE, TypeDegats.SONIQUE
]

## Les 24 types du d100, DANS L'ORDRE DE LA FEUILLE D'ORIGINE. Les résistances du d100 sont
## MULTIPLICATIVES : 1 = normal, 0,5 = résiste, 1,5 = vulnérable, 0 = le type ne fait rien.
## BIO / MECHANIQUE / MORT_VIVANT ne sont pas des éléments mais des NATURES : presque tout est à 0
## dessus, seuls les êtres du type correspondant sont à 1 (une capacité « Mech » ne touche donc que
## les machines, une « Bio » que le vivant).
const TYPES_DEGATS_SYSTEME_D100: Array[TypeDegats] = [
	TypeDegats.PHYSIQUE, TypeDegats.TRANCHANT, TypeDegats.PERFORANT, TypeDegats.CONTONDANT,
	TypeDegats.ENERGIE, TypeDegats.MAGIQUE, TypeDegats.FEU, TypeDegats.FROID,
	TypeDegats.ACIDE, TypeDegats.ELECTRICITE, TypeDegats.EAU, TypeDegats.TERRE,
	TypeDegats.AIR, TypeDegats.GRAVITE, TypeDegats.LUMIERE, TypeDegats.POISON,
	TypeDegats.SOIN, TypeDegats.PSYCHIQUE, TypeDegats.BIO, TypeDegats.MECHANIQUE,
	TypeDegats.MORT_VIVANT, TypeDegats.DESTRUCTION, TypeDegats.SACRE, TypeDegats.NECROTIQUE
]

## Les types d'un système : ce que ses règles attaquent, et ce que sa fiche propose.
static func get_types_du_systeme(systeme: SystemeRegles) -> Array[TypeDegats]:
	return TYPES_DEGATS_SYSTEME_D100 if systeme == SystemeRegles.D100 else TYPES_DEGATS_SYSTEME_D20

## La catégorie ER — les cinq éléments du d20 : ce que protège une « ER n », celle de la fiche
## (`FicheEntite.er`) comme celle des effets qui visent `EffectTarget.ER`.
##
## C'est une CATÉGORIE, pas un type : un effet ER ignore son propre `type_degats` et couvre ces
## cinq-là d'un coup — feu, froid, électricité, acide, poison. C'est le pendant de la liste des
## trois types PHYSIQUES de la DR, dans `FicheEntite.get_reduction_totale` (des POINTS retirés, là
## où une ER est un POURCENTAGE). Une seule source : la règle
## (`FicheEntite.get_resistance_totale`) lit cette liste, jamais une copie.
const TYPES_ELEMENTAIRES: Array[TypeDegats] = [
	TypeDegats.FEU, TypeDegats.FROID, TypeDegats.ELECTRICITE, TypeDegats.ACIDE, TypeDegats.POISON
]

enum TypeItem {
	ARME,
	ARMURE,
	BOUCLIER,
	ACCESSOIRE,
	CONSOMMABLE,
	OBJET_QUETE,
	MISC,
	TRESOR,
	AUCUN,
	TOUS
}

enum SlotType {
	AUCUN, #Concommables, misc items
	MAIN_D, #Arme principale
	MAIN_G, #Bouclier, arme secondaire, torche
	DEUX_MAINS, #Armes à deux mains
	TORSE, #Armures, robes
	TETE, #Casques
	EPAULES, #Capes
	BRAS, #Bracelets
	MAINS, #Gants
	TAILLE, #Ceintures
	JAMBES, #
	PIEDS, #Bottes
	ANNEAU_G,
	ANNEAU_D,
	AMULETTE
}

enum Classes {
	GUERRIER,
	VOLEUR,
	MAGE,
	CLERC,
	BARBARE,
	PALADIN,
	RODEUR,
	BARDE,
	SAMURAI,
	NINJA,
	BISHOP,
	MOINE,
	DRUIDE,
	SORCIER, # Warlock
	MONSTRE, # default 5E monster
	ALL,
	## ==============================================================================
	## LES CLASSES DU d100 (classeur d'origine, feuille « XP table »)
	## ==============================================================================
	## Les dix héros de la campagne d'origine servent de « classes » — c'est ainsi que la
	## feuille les nomme — plus cinq archétypes de monstres. Ce sont des PLACEHOLDERS : les
	## renommer ici ne change aucun index (voir DefinitionsPersonnage). Toujours en fin
	## d'énumération : les classes sont sauvegardées par index.
	CHAZ,
	ALYS,
	RIKA,
	GRYZ,
	RUNE,
	RAJA,
	HAHN,
	KYRA,
	WREN,
	DEMI,
	MINION,
	ELITE,
	CHAMPION,
	CASTER,
	BOSS,
	## ==============================================================================
	## Autres possibilités pour le d20
	## ==============================================================================
	PSION,
	ALCHIMISTE,
	INGENIEUR,
	## ==============================================================================
	## LES TROIS MONSTRES DU d20, un par ÉDITION (voir EditionD20)
	## ==============================================================================
	## Ils existent pour qu'une créature puisse MONTER DE NIVEAU selon les règles de son édition :
	## c'est la classe qui porte la progression, comme pour un personnage. Toujours en fin
	## d'énumération : les classes sont sauvegardées par index.
	ABERRATION_3ED,
	ANIMAL_3ED,
	CONSTRUCT_3ED,
	DRAGON_3ED,
	ELEMENTAL_3ED,
	FEY_3ED,
	GIANT_3ED,
	HUMANOID_3ED,
	MAGICAL_BEAST_3ED,
	MONSTROUS_HUMANOID_3ED,
	OOZE_3ED,
	OUTSIDER_3ED,
	PLANT_3ED,
	UNDEAD_3ED,
	VERMIN_3ED,
	ARTILLERY_4ED,
	BRUTE_4ED,
	CONTROLLER_4ED,
	LURKER_4ED,
	SKIRMISHER_4ED,
	SOLDIER_4ED,
	## ==============================================================================
	## New classes ID for d100 (FE variant)
	## ==============================================================================
	FE_ARCHER, # Base unit
	FE_ASSASSIN, # Thief evolution
	FE_BARD, # Base unit
	FE_BISHOP, # Cleric evolution
	FE_CLERIC, # Base unit
	FE_DANCER, # Base unit
	FE_DRUID, # Sage evolution
	FE_FIGHTER, # Mercenary evolution (sword)
	FE_GENERAL, # Knight evolution (heavy, all melee weapons)
	FE_GLADIATOR, # Warrior evolution (axe)
	FE_HERO, # Main character
	FE_INFANTRY, # Base unit (spear)
	FE_KNIGHT, # Base unit (heavy, all melee weapons)
	FE_LORD, # Hero evolution
	FE_MAGE, # Base unit
	FE_MERCENARY, # Base unit (sword)
	FE_MONK, # Dancer evolution
	FE_NINJA, # Special class
	FE_PSION, # Special class
	FE_SAGE, # Base unit
	FE_SAMOURAI, # Special class
	FE_SOLDIER, # Infantry evolution (spear)
	FE_SNIPER, # Archer evolution
	FE_THIEF, # Base unit
	FE_TROUBADOUR, # Bard evolution
	FE_WIZARD, # Mage evolution
	FE_WARRIOR, # Base unit (axe)
	FE_HORSE_ARCHER, # Base mounted unit
	FE_HORSE_CAVALIER, # Base mounted unit (light)
	FE_HORSE_PALADIN, # Cavalier evolution (heavy)
	FE_HORSE_SNIPER, # Horse archer evolution
	FE_PEGASUS_KNIGHT, # Special unit
	FE_WYVERN_KNIGHT, # Special unit
	FE_DRAGON_KNIGHT, # Special unit
	FE_DRAGON_SORCERER, # Special unit
	FE_DRAGON, # Monster class
	FE_GIANT, # Monster class
	FE_MONSTER, # Monster class
	ENSORCELEUR, # Sorcerer, arcane
	SHAMAN, # Sorcerer, divine equivalent
	PSYCHIC_WARRIOR
}

enum Races {
	HUMAIN,
	NAIN,
	ELFE,
	HALFELIN,
	MONSTRE,
	ALL,
	GNOME,
	ORC,
	GOBELIN,
	KOBOLD,
	DRAGONBORN,
	ELADRIN,
	AASIMAR,
	TIEFLING,
	LIZARDMAN,
	MINOTAUR,
	NUMAN,
	PARMANIAN,
	MOTAVIAN,
	DEZOLISIAN,
	CYBORG,
	ESPER,
	## ==============================================================================
	## New races ID for d100 (FE variant)
	## ==============================================================================
	FE_GENERIC,
}

enum Alignements {
	NONE,
	GOOD,
	NEUTRAL,
	EVIL,
	ALL
}

enum Abilities {
	STRENGTH,
	DEXTERITY,
	CONSTITUTION,
	INTELLIGENCE,
	WISDOM,
	NONE,
	## Ajoutées en FIN d'énumération, comme partout : un objet garde l'index qu'il a sauvegardé.
	## Le d100 s'en sert vraiment (toucher, esquiver, magie), le d20 les ignore.
	AGILITY,
	MENTAL,
	## Le CHARISME de la fiche (le « chance » des caractéristiques) : le d20 s'en sert (le paladin y
	## ajoute son Charisme à ses sauvegardes), le d100 non. Ajouté EN FIN : un .tres garde l'index.
	CHANCE
}

## Style de magie d'une CLASSE : c'est lui qui décide comment les capacités
## d'une classe se paient. Les MÉCANIQUES sont dans FicheEntite (peut_lancer/payer_cout),
## le style est fourni par DefinitionClasse.
enum StyleMagie {
	MANA, ## Tout le monde dépense du mana (réserve linéaire, pas de préparation)
	SLOTS, ## Lanceurs à emplacements de sorts (D&D/Wizardry), avec mémorisation
	MIXTE ## Les deux dans la même partie : le mage prépare, le prêtre dépense du mana
}

## Comment on monte de niveau — c'est LA RÈGLE DE LA PARTIE, et elle seule : elle vit dans
## `ConfigurationPartie.mode_montee`, le système ne fournit qu'une VALEUR DE DÉPART (voir
## `get_mode_montee_par_defaut`).
##
##   • IMMEDIATE    : l'XP suffit — on monte tout de suite, même en plein donjon ;
##   • REPOS        : il faut avoir CAMPÉ ou DORMI à l'auberge pour que la montée soit proposée ;
##   • ENTRAINEMENT : uniquement au centre d'entraînement, dans une ville qui en a un. Si la
##                    classe ne déclare AUCUN coût (`cout_entrainement`), la montée y est GRATUITE ;
##                    une table renseignée fait payer ce coût en plus.
enum ModeMontee {
	IMMEDIATE,
	REPOS,
	ENTRAINEMENT
}

## Le nom AFFICHÉ d'un mode de montée, pour les journaux et les écrans (« Progression : … »).
const NOMS_MODES_MONTEE: Dictionary = {
	ModeMontee.IMMEDIATE: "MONTEE_MODE_IMMEDIATE_TEXT",
	ModeMontee.REPOS: "MONTEE_MODE_REPOS_TEXT",
	ModeMontee.ENTRAINEMENT: "MONTEE_MODE_ENTRAINEMENT_TEXT"
}

static func get_nom_mode_montee(mode: ModeMontee) -> String:
	return Traduction.texte(NOMS_MODES_MONTEE.get(mode, "CONST_NOM_MODE_MONTEE_TEXT"))


## LA VALEUR DE DÉPART d'un système : ce n'est PAS une règle, c'est le point de départ qu'une
## configuration prend quand elle n'en dit rien (voir ConfigurationPartie.defaut). Le d20 demande un
## repos, le d100 monte dès que l'XP est là — son classeur ne connaît pas d'auberge.
const MODE_MONTEE_PAR_SYSTEME: Dictionary = {
	SystemeRegles.D20: ModeMontee.REPOS,
	SystemeRegles.D100: ModeMontee.IMMEDIATE
}

static func get_mode_montee_par_defaut(systeme: SystemeRegles) -> ModeMontee:
	return MODE_MONTEE_PAR_SYSTEME.get(systeme, ModeMontee.REPOS)


## LE STYLE DE CALCUL DE LA COURBE D'XP d'une classe (`DefinitionClasse.xp_courbe_style`) : la courbe prend
## le relais QUAND `xp_par_niveau` s'arrête, ou seule si la table est vide. Les trois champs D2/D3/D4
## (`DefinitionClasse.xp_courbe_d2/d3/d4`) gardent leur nom de cellule du classeur, mais chaque style les lit
## à sa manière — le commentaire de chaque membre dit laquelle.
##
## Dans TOUS les styles : `D2` est le palier du niveau 2 quand il n'y a PAS de table (avec une table, la
## courbe part de son DERNIER palier, qui sert d'ancre) ; `D2 = 0` veut dire « pas de courbe » ; et le
## palier ne redescend jamais, même avec des coefficients absurdes.
enum XpCourbeStyle {
	## La récursion de la feuille de calcul (le défaut — les classes existantes n'ont rien à changer) :
	##   niveau 2   : `D2`
	##   niveau 3   : `ARRONDI(B2 × (2 × (3/2)^(3 − D3) − D4))`
	##   niveau ≥ 4 : `ARRONDI(B(n−1) × (2 × (n/(n−1))^(2n/(n−1) − D3) − 1))`
	## D3 = vitesse à laquelle la montée en régime s'installe ; D4 = décalage du niveau 3 seulement.
	FEUILLE,
	## Un PAS constant ajouté à chaque niveau : `palier(n) = palier(n−1) + ARRONDI(D2 × D3 + D4)`.
	## D3 = part de D2 ajoutée par niveau (1 = un D2 complet) ; D4 = montant fixe en plus.
	LINEAIRE,
	## Une FORME en puissance, ramenée au dernier palier connu : `forme(n) = (n−1)^D3 + D4 × (n−1)`.
	## D3 = puissance (1 = linéaire, 2 = quadratique, entre = intermédiaire) ; D4 = pente linéaire ajoutée.
	POLYNOMIALE,
	## Un POURCENTAGE par niveau, ramené au dernier palier connu : le palier est multiplié par
	## `1 + D3 + D4 × j` à chaque niveau (j = 0 au niveau 3, 1 au niveau 4…, donc le taux D3 s'accélère de D4).
	## D3 = taux par niveau (0,25 = +25 %) ; D4 = accélération du taux par niveau (0 = taux constant).
	GEOMETRIQUE
}


## ==============================================================================
## LES TABLES D'XP PRÉRÉGLÉES
## ==============================================================================
## Une table d'XP par niveau — XP TOTALE nécessaire pour ÊTRE au niveau, index 0 = niveau 1 = 0 — que
## PLUSIEURS CLASSES PARTAGENT. Une classe choisit la sienne dans `DefinitionClasse.xp_table_prereglee` :
## quand elle en nomme une, c'est ELLE qui parle à la place de son `xp_par_niveau` écrit à la main.
## Corriger un chiffre ici corrige toutes les classes qui la nomment — une seule source.
##
## VIDE ou nom inconnu : la classe garde son `xp_par_niveau` (une faute de frappe ne fait perdre sa table à
## personne). Les paliers doivent MONTER avec le niveau — `Tests/test_courbe_xp.gd` le vérifie.
const XP_TABLES_PREREGLEES: Dictionary = {
	# La table de D&D 5e / du d20 (20 niveaux).
	"dd5": [
		0, 300, 900, 2700, 6500, 14000, 23000, 34000, 48000, 64000,
		85000, 100000, 120000, 140000, 165000, 195000, 225000, 265000, 305000, 355000,
	],
	# La table de D&D 4e / du d20 (30 niveaux).
	"dd4": [
		0, 1000, 2250, 3750, 5500, 7500, 10000, 13000, 16500, 20500,
		26000, 32000, 39000, 47000, 57000, 69000, 83000, 99000, 119000, 143000,
		175000, 210000, 255000, 310000, 375000, 450000, 550000, 675000, 825000, 1000000,
	],
	# Les tables de D&D 3e (PF) / du d20 (20 niveaux)
	"pf_fast": [
		0, 1300, 3300, 6000, 10000, 15000, 23000, 34000, 50000, 71000,
		105000, 145000, 210000, 295000, 425000, 600000, 850000, 1200000, 1700000, 2400000,
	],
	"pf_medium": [
		0, 2000, 5000, 9000, 15000, 23000, 35000, 51000, 75000, 105000,
		155000, 220000, 315000, 445000, 635000, 890000, 1300000, 1800000, 2550000, 3600000,
	],
	"pf_slow": [
		0, 3000, 7500, 14000, 23000, 35000, 53000, 77000, 115000, 160000,
		235000, 330000, 475000, 665000, 955000, 1350000, 1900000, 2700000, 3850000, 5350000,
	],
	# ADD style (20 niveaux, non "official" tables)
	"add_1250": [
		0, 1250, 2500, 5000, 10000, 20000, 41000, 50000, 100000, 250000, 
		500000, 750000, 1000000, 1250000, 1500000, 1750000, 2000000, 2250000, 2500000, 2750000,
	],
	"add_1500": [
		0, 1500, 3000, 6000, 12000, 24000, 49000, 75000, 150000, 325000, 
		575000, 825000, 1075000, 1325000, 1575000, 1825000, 2075000, 2325000, 2575000, 2825000,
	],
	"add_1750": [
		0, 1750, 3500, 7000, 14000, 28000, 57000, 100000, 200000, 400000, 
		650000, 900000, 1150000, 1400000, 1650000, 1900000, 2150000, 2400000, 2650000, 2900000,
	],
	"add_2000": [
		0, 2000, 4000, 8000, 16000, 32000, 64000, 125000, 250000, 475000, 
		725000, 975000, 1225000, 1475000, 1725000, 1975000, 2225000, 2475000, 2725000, 2975000,
	],
	"add_2250": [
		0, 2250, 4500, 9000, 18000, 36000, 75000, 150000, 300000, 550000, 
		800000, 1050000, 1300000, 1550000, 1800000, 2050000, 2300000, 2550000, 2800000, 3050000,
	],
	"add_2500": [
		0, 2500, 5000, 10000, 20000, 40000, 80000, 175000, 350000, 600000, 
		875000, 1150000, 1425000, 1700000, 1975000, 2250000, 2525000, 2800000, 3075000, 3350000,
	],
	# --- Les cinq tables « Wizardry » (50 niveaux) ---
	# Elles suivent la même progression : 800 × k par palier DOUBLÉ jusqu'au niveau 11, puis chaque
	# niveau vaut `1,2 × le précédent + 0,2 × (le doublement virtuel du niveau 12)` — les cinq tables
	# sont ce même calcul pour k = 1 / 1,25 / 1,5 / 1,75 / 2.
	"wiz_low": [
		0, 800, 1600, 3200, 6400, 12800, 25600, 51200, 102400, 204800,
		409600, 655360, 950272, 1304166, 1728839, 2238446, 2849975, 3583810, 4464412, 5521134,
		6789200, 8310880, 10136896, 12328115, 14957578, 18112933, 21899359, 26443070, 31895524, 38438468,
		46290001, 55711841, 67018049, 80585498, 96866437, 116403564, 139848116, 167981579, 201741734, 242253920,
		290868544, 349206092, 419211150, 503217220, 604024504, 724993244, 870155732, 1044350718, 1253384701, 1504225481,
	],
	"wiz_medium": [
		0, 1000, 2000, 4000, 8000, 16000, 32000, 64000, 128000, 256000,
		512000, 819200, 1187840, 1630208, 2161049, 2798058, 3562468, 4479760, 5580510, 6901410,
		8486490, 10388586, 12671101, 15410119, 18696940, 22641125, 27374147, 33053773, 39869324, 48047985,
		57862378, 69639649, 83772374, 100731644, 121082768, 145504116, 174809733, 209976473, 252176561, 302816666,
		363584792, 436506543, 524012644, 629019965, 755028750, 906239292, 1087691942, 1305435122, 1566726938, 1880277117,
	],
	"wiz_high": [
		0, 1200, 2400, 4800, 9600, 19200, 38400, 76800, 153600, 307200,
		614400, 983040, 1425408, 1956249, 2593258, 3357668, 4274960, 5375710, 6696610, 8281690,
		10183786, 12466301, 15205319, 18492140, 22436325, 27169347, 32848973, 39664524, 47843185, 57657578,
		69434849, 83567574, 100526844, 120877968, 145299316, 174604933, 209771673, 251971761, 302611866, 363379992,
		436301743, 523807844, 628815165, 754823950, 906034492, 1087487142, 1305230322, 1566522138, 1880072317, 2256332531,
	],
	"wiz5_hybrid": [
		0, 1400, 2800, 5600, 11200, 22400, 44800, 89600, 179200, 358400,
		716800, 1146880, 1662976, 2282291, 3025469, 3917282, 4987457, 6271667, 7812719, 9661981,
		11881095, 14544031, 17739554, 21574181, 26175733, 31697595, 38323829, 46275309, 55817085, 67267216,
		81007373, 97495561, 117281386, 141024376, 169515964, 203705869, 244733755, 293967218, 353047373, 423943559,
		509018982, 611109489, 733618097, 880628426, 1057040820, 1268735692, 1522769538, 1827610153, 2193418891, 2632389389,
	],
	"wiz_elite": [
		0, 1600, 3200, 6400, 12800, 25600, 51200, 102400, 204800, 409600,
		819200, 1310720, 1900544, 2608332, 3457677, 4476891, 5699947, 7167614, 8928814, 11042254,
		13578382, 16621735, 20273758, 24656185, 29915097, 36225791, 43798623, 52886021, 63790898, 76876750,
		92579772, 111423398, 134035749, 161170570, 193732355, 232806497, 279695467, 335962231, 403482347, 484506486,
		581735452, 698410211, 838419921, 1006431573, 1208045555, 1449982333, 1740306466, 2088695425, 2506762175, 3008442290,
	],
	# Les 40 niveaux du jeu stratégique (SRPG_FE) : 100 XP par niveau, plafonnés à leur dernier palier
	# tant que la classe n'a pas de courbe.
	"srpg": [
		0, 100, 200, 300, 400, 500, 600, 700, 800, 900,
		1000, 1100, 1200, 1300, 1400, 1500, 1600, 1700, 1800, 1900,
		2000, 2100, 2200, 2300, 2400, 2500, 2600, 2700, 2800, 2900,
		3000, 3100, 3200, 3300, 3400, 3500, 3600, 3700, 3800, 3900,
	],
	# Les dix paliers du d20 personnalisé : la courbe prend le relais à partir du niveau 11.
	"d20_10_paliers": [0, 100, 300, 600, 1000, 1600, 2400, 3500, 5000, 7000],
	# La table de style Diablo 2 (100 niveaux).
	"diablo_style": [
		0, 500, 1500, 3750, 7875, 14175, 22680, 32886, 44396, 57715,
		72144, 90180, 112725, 140906, 176132, 220165, 275207, 344008, 430010, 537513,
		671891, 839864, 1049830, 1312287, 1640359, 2050449, 2563061, 3203826, 3902260, 4663553,
		5493363, 6397855, 7383752, 8458379, 9629723, 10906488, 12298162, 13815086, 15468534, 17270791,
		19235252, 21376515, 23710491, 26254525, 29027522, 32050088, 35344686, 38935798, 42850109, 47116709,
		51767302, 56836449, 62361819, 68384473, 74949165, 82104680, 89904191, 98405658, 107672256, 117772849,
		128782495, 140783010, 153863570, 168121381, 183662396, 200602101, 219066380, 239192444, 261129853, 285041630,
		311105466, 339515048, 370481492, 404234916, 441026148, 481128591, 524840254, 572485967, 624419793, 681027665,
		742730244, 809986056, 883294891, 963201521, 1050299747, 1145236814, 1248718217, 1361512946, 1484459201, 1618470619,
		1764543065, 1923762030, 2097310703, 2286478756, 2492671933, 2717422497, 2962400612, 3229426756, 3520485254, 3837739017,
	],
}

## Les NOMS des tables pré-réglées, dans l'ordre du catalogue — ce que le menu de l'inspecteur propose.
static func get_noms_des_tables_xp() -> Array[String]:
	var noms: Array[String] = []
	for nom in XP_TABLES_PREREGLEES:
		noms.append(str(nom))
	return noms


## La table pré-réglée d'un nom, en tableau d'entiers (VIDE si le nom n'est pas au catalogue).
static func get_table_xp_prereglee(nom: String) -> Array[int]:
	var table: Array[int] = []
	var source: Variant = XP_TABLES_PREREGLEES.get(nom)
	if source is Array:
		for valeur in source:
			table.append(int(valeur))
	return table


## Un coût qui dépend du style passe par `DefinitionClasse.get_cout_capacite()`, qui traduit le
## style de la CLASSE en AbilityCost. Alias de `StyleMagie`.
const MAGIE_MANA := StyleMagie.MANA
const MAGIE_EMPLACEMENTS := StyleMagie.SLOTS
const MAGIE_MIXTE := StyleMagie.MIXTE

enum Target {
	ALL,
	ALLY,
	ENEMY,
	ENEMY_GROUP,
	ALL_ALLY,
	ALL_ENEMY,
	SELF,
	ANY
}

## QUI un piège prend (voir `FichePiege.cible`) : un piège n'a pas de camp, il prend la troupe qui passe.
##   • EQUIPE            : toute la troupe vivante ;
##   • PREMIER           : le PREMIER de l'ordre de marche (la tête de troupe) ;
##   • AU_HASARD_PONDERE : un membre vivant tiré au poids de l'ordre de marche (le premier pèse le plus).
## Sur un échec cuisant de désamorçage (plus de `ReglesCombat.a_echoue_de_loin`), un piège PREMIER ou
## AU_HASARD_PONDERE prend CELUI QUI DÉSAMORÇAIT : ces deux modes ne servent qu'un piège déclenché sans
## avoir été vu. Un piège EQUIPE prend la troupe entière, déclenché ou non par un désamorceur.
enum CiblagePiege {
	EQUIPE,
	PREMIER,
	AU_HASARD_PONDERE
}

## QUI subit l'ÉPREUVE d'un événement (voir `EvenementVoyage.test_cible`). Même idée que le ciblage d'un
## piège, en plus simple — et SANS pondération cette fois :
##   • EQUIPE    : toute la troupe VIVANTE (un seul jet, par le MEILLEUR du groupe sur ce qui est testé,
##                 comme la route calme ; l'issue s'applique à toute la troupe) ;
##   • AU_HASARD : UN membre vivant tiré au sort à poids ÉGAL (non pondéré par l'ordre de marche, contrairement
##                 au piège AU_HASARD_PONDERE) : c'est lui qui tente, et lui seul reçoit l'issue.
enum CiblageEvenement {
	EQUIPE,
	AU_HASARD
}

## Où mène une TÉLÉPORTATION offerte par un pouvoir : les deux sorts du classeur d'origine,
## « Hinas » (sortir du donjon) et « Ryuka » (rejoindre une ville déjà connue). Le pouvoir ne
## fait que DÉCLARER sa destination ; c'est le jeu qui l'exécute.
enum Teleportation {
	AUCUNE,
	ENTREE_DONJON,
	SITE_CONNU
}


## Nom affichable d'une téléportation de pouvoir.
static func get_nom_teleportation(teleportation: Teleportation) -> String:
	match teleportation:
		Teleportation.ENTREE_DONJON:
			return Traduction.texte("CONST_NOM_TELEPORTATION_TEXT_ENTREE_DONJON")
		Teleportation.SITE_CONNU:
			return Traduction.texte("CONST_NOM_TELEPORTATION_TEXT_SITE_CONNU")
		_:
			return Traduction.texte("CONST_NOM_TELEPORTATION_TEXT_DEFAUT")

enum Distance {
	CLOSE = 1,  # Mêlée / Ligne de front (Portée >= 1)
	MEDIUM = 2, # Lance, Hallebarde, Dague de jet (Portée >= 2)
	LONG = 3    # Arc, Arbalète, Magie (Portée >= 3)
}

## Qui est qui sur un plateau tactique : le plateau ne connaît qu'un CAMP, qu'il compare à un autre
## pour savoir qui l'on traverse (on traverse un allié, pas un ennemi, voir PlateauTactique). C'est
## ici qu'on donne un sens à ces valeurs.
## Le camp de la troupe du joueur est 0 : c'est l'ordre habituel, et le sens du silence.
enum CampTactique {
	HEROS,   # la troupe du joueur (voir GameState.equipe_active)
	ENNEMIS  # la rencontre en cours (voir GameState.rencontre_en_cours)
}

## Ce qu'un pouvoir (ou une capacité) demande pour être lancé : la DONNÉE en décide, jamais la
## classe (voir FicheCapacite.cost). Une classe qui a des emplacements ET du mana peut donc utiliser
## les deux selon ce que ses sorts déclarent.
enum AbilityCost {
	NONE,
	MP,
	SP,
	SLOT,
	ATWILL,
	ENCOUNTER,
	DAILY,
	RECHARGE
}

## L'EFFET D'UN POUVOIR DU CLASSEUR — l'état qu'il POSE, ou les deux cas particuliers qui n'en posent
## aucun. Deux colonnes du classeur parlent ce vocabulaire :
##   • sa colonne 16, « Target », quand le « Type » vaut « Effect », « Dispel » ou « Death » — l'action
##     PRINCIPALE du pouvoir, posée dans `ParametresD100.statut_principal` ;
##   • sa colonne 22, « EffType » — le SECOND effet, dans `ParametresD100.type_effet_secondaire`.
##
## Ces valeurs sont des indices : on AGRANDIT la liste EN FIN, jamais au milieu. Tout se pose à la
## main dans « Paramètres d100 » du pouvoir, pouvoirs déjà importés compris.
enum EffetDuClasseur {
	AUCUN,          ## Rien — le défaut, et ce que devient tout mot que le classeur ne nomme pas.
	MORT,           ## « Death » : tout ce que la cible a en PV lui est retiré.
	POISON,         ## « Poison »
	MALADIE,        ## « Disease »
	PARALYSIE,      ## « Paralysis »
	SOMMEIL,        ## « Sleep »
	SCEAUX,         ## « Seals »
	SOIGNER_TOUT,   ## « Cure status » : le masque d'états de la cible RETOMBE À ZÉRO, tout d'un coup.
}

## Ce qu'une protection ANTI-MAGIE fait du sort qu'elle arrête : « protect » annule le sort sur le
## personnage, « reflect » renvoie l'effet au lanceur, « absorb » protège ET nourrit les slots du
## personnage du niveau de sort absorbé, sans dépasser son maximum. La protection reste
## individuelle : les autres personnages sont atteints normalement.
##
## Les trois annulent le sort sur leur porteur — c'est ce qui les distingue d'une immunité, qui n'a
## ni valeur ni choix ; ce qui change, c'est ce qu'elles font EN PLUS.
enum ProtectionMagique {
	## AUCUNE (le défaut) = ce n'est pas une protection : rien ne s'y oppose.
	AUCUNE,
	## Le sort s'arrête là, simplement. Défaut d'un effet qui se déclare « protection magique » sans
	## rien dire de plus.
	PROTEGE,
	## Le sort s'arrête ici ET REPART VERS SON LANCEUR, qui le subit à son tour — sa sauvegarde est
	## jouée pour lui, ses résistances s'appliquent. Un sort ne se renvoie qu'UNE FOIS (voir
	## `ApplicationEffets._renvois_en_cours`), sinon deux protections se le renverraient sans fin.
	RENVOIE,
	## Le sort s'arrête, et la fiche RÉCUPÈRE UN EMPLACEMENT DU NIVEAU ABSORBÉ — un emplacement
	## dépensé qu'elle remplit, jamais au-delà de ce qu'elle peut avoir à ce niveau (voir
	## `FicheEntite.get_slots_max`, qui compte les dons). Un tour de magie (niveau 0) n'en rend aucun.
	ABSORBE,
}

## Les mots des trois protections, dans l'ordre de l'énumération ci-dessus : le menu les lit ici, un
## seul endroit à corriger quand l'une change de nom (voir `EffetCapacite._validate_property` et
## `MenusDeLInspecteur`). Le premier mot est « aucune », le défaut de l'énumération.
const LES_PROTECTIONS_MAGIQUES: Array[String] = ["aucune", "protège", "renvoie", "absorbe"]

## Ce que fait un effet. WEAPON_DAMAGE est AJOUTÉ EN FIN : ces valeurs sont des indices, on
## n'insère jamais au milieu.
enum Effect {
	DAMAGE,
	HEAL,
	BOOST,
	CURSE,
	DISPEL,
	## Des dégâts tirés de l'ARME de celui qui frappe, à un pourcentage de ceux-ci — le « coup
	## brutal » à 300 % des dégâts d'arme. Le pourcentage s'écrit dans FicheCapacite.formule, en
	## ENTIER et sans décimale, et il est validé : voir EffetCapacite.pourcentage_de_degats_d_arme().
	WEAPON_DAMAGE,
	## LA MORT SUBITE du classeur (« Type » ou « EffType » = « Death », 17 pouvoirs) : ce n'est PAS
	## une valeur de dégâts. Le VBA écrit `ApplyDamage(defpos, HP, HP, 0)` : la cible tombe à 0 PV,
	## sans résistance, sans absorption et sans le plancher de 1 dégât de DoDamage. Le 9999 que le
	## classeur porte ailleurs n'est qu'une valeur de formule (voir Docs/VBA/GameScripts.bas).
	EXECUTION,
	## L'ÉTAT DU CATALOGUE, et rien d'autre : cet effet ne produit AUCUNE valeur — il POSE l'état que
	## son `statuts_infliges` nomme (voir EffetCapacite.statuts_infliges). C'est lui qui donne à un état
	## ses chances et sa place dans la liste des effets d'un coup.
	##
	## AJOUTÉ EN FIN D'ÉNUMÉRATION : les .tres et les parties sauvegardent cet index, un décalage
	## rebrancherait tous les effets existants.
	STATUT,
	## LA RIPOSTE — un effet qui ne s'applique pas maintenant, mais quand son porteur est frappé.
	## C'est un EFFET : il a les mêmes champs que les autres (TYPE DE DÉGÂTS, FORMULE, paliers de
	## niveau, état infligé) et GRANDIT donc avec le lanceur. L'autre porte (celle d'un ÉTAT, voir
	## Statut.effets_riposte) est figée dans sa donnée.
	##
	## Elle se lit comme une riposte, pas comme des dégâts : sa `formule`, son `type_degats` et sa
	## `cible_stat` décrivent ce qui TOMBERA SUR L'ATTAQUANT plus tard, et sa `duree_tours` est la
	## durée de la PROTECTION. AJOUTÉ EN FIN D'ÉNUMÉRATION : l'index se sauvegarde dans les .tres.
	RIPOSTE,
	## INSONSIBLE À UN TYPE DE DÉGÂTS : l'effet lit sa liste `types_degats_proteges`, et son porteur n'en
	## subit AUCUN dégât — ni réduction, ni résistance, ni absorption. La liste nomme un ÉLÉMENT (feu,
	## poison…) comme un TYPE D'ATTAQUE (tranchant, perforant, contondant) : c'est la même que celle
	## d'une RÉSISTANCE et d'une ABSORPTION, `EffetCapacite.type_degats` n'étant plus lu par aucune
	## protection (voir FicheEntite.est_immunise_au_type_de_degats, l'unique juge, et
	## ReglesCombat.mitiger, qui l'appelle).
	##
	## L'immunité est ABSOLUE : elle bat une ABSORPTION de plus de 100 %, qui ne rend alors pas un seul
	## PV, comme `est_immunise_contre` l'emporte sur une résistance aux états. Elle ne rend pas
	## intouchable : une cible à 100 % de résistance au feu est touchée par un sort de feu et ne subit
	## aucun dégât.
	IMMUNITE_TYPE_DEGATS,
	## INSONSIBLE À UN ÉTAT DU CATALOGUE : l'effet lit sa liste `statuts_immunises` (des identifiants de
	## `Statuts`), et ces états ne se posent JAMAIS sur son porteur (voir FicheEntite.appliquer_statut,
	## point de passage unique des états). Il fusionne avec les immunités DÉJÀ connues (fiche, race,
	## capacité passive) : une seule liste, plusieurs sources (voir FicheEntite.get_immunites).
	IMMUNITE_STATUTS,
	## INSONSIBLE À UNE CAPACITÉ PRÉCISE : l'effet lit sa liste `types_capacites` (des `FicheCapacite`), et ces
	## capacités-là ne l'atteignent pas — elles ne le PRENNENT même pas pour cible, ce qui évite à l'IA de gaspiller son
	## tour (voir ReglesCombat.la_cible_repond_au_pouvoir, et FicheEntite.ecarte_la_capacite).
	IMMUNITE_CAPACITE,
	## INSONSIBLE AUX SORTS D'UN NIVEAU D'EMPLACEMENT : l'effet lit sa `formule`, qui est le NIVEAU — un nombre,
	## 0 pour un tour de magie —, et tout sort dépensé dans un emplacement de ce niveau le rate.
	## Ne concerne que ce qui COÛTE UN EMPLACEMENT : un pouvoir du classeur, une arme ou un piège n'en
	## dépensent aucun et ne sont donc jamais arrêtés par cette immunité-là.
	IMMUNITE_SORT_NIVEAU,
	## L'INVOCATION : l'effet tire UNE CLÉ AU HASARD dans son dictionnaire d'invocations, lit la
	## formule de cette clé (« 1d3 ») et fait apparaître AUTANT de créatures que la formule le dit —
	## la valeur de la clé étant la fiche de ce qui vient. Plusieurs clés = un CHOIX.
	##
	## La résolution appartient à l'ÉCRAN, pas à la règle : on ne fait naître quelqu'un qu'à une PLACE,
	## et seule la géométrie du terrain sait où (voir `IaSpecifiques.resoudre_une_invocation` et les
	## portes `faire_naitre_pres_de` de chaque écran). Le combat classique exige que l'une des deux
	## places derrière l'invocateur soit libre ; sur la grille, une case libre suffit. Seuls les
	## monstres invoquent pour le moment. AJOUTÉE EN FIN D'ÉNUMÉRATION : l'index est sauvegardé dans
	## les .tres.
	INVOCATION,
	## UN OBJET SE DONNE : l'effet lit `EffetCapacite.objet` (une `FicheItem`) et met une COPIE de cet
	## objet dans le SAC de la cible — jamais équipé.
	##
	## La place se demande à la CHARGE (`Charge.peut_recevoir`) : le sac plein du SRPG, la surcharge du
	## d20 et du d100, une règle par système. Sans la place, l'objet n'est PAS pris et le journal le
	## dit. L'écran peut demander AVANT, pour proposer de jeter quelque chose (voir
	## `CombatTactique._faire_de_la_place_pour`).
	## AJOUTÉ EN FIN D'ÉNUMÉRATION : cet index se sauvegarde dans les .tres.
	OBJET,
	## LE PENDANT : un objet s'en va. Il lit le même champ `objet` et le RETIRE du sac de la cible — par
	## IDENTITÉ, ou à défaut par IDENTIFIANT : l'objet du catalogue n'est pas la copie qui dort dans un
	## sac. Un objet ÉQUIPÉ n'est pas dans le sac (`equiper_item` l'en sort) : pour le lui prendre, il
	## faut d'abord le déséquiper.
	## AJOUTÉ EN FIN D'ÉNUMÉRATION : cet index se sauvegarde dans les .tres.
	OBJET_RETIRE,
	## LE DRAIN — une COMBINAISON, pas un effet de plus : il PREND d'un côté et REND de l'autre, avec
	## SA formule et SA cible d'effet.
	##   • la moitié qui prend vise la CIBLE et suit les règles des DÉGÂTS quand `cible_stat` est une
	##     réserve (HP, MP, SP, PV temporaires), celles d'une MALÉDICTION quand c'est une statistique ;
	##   • la moitié qui rend vise LE LANCEUR et suit les règles du SOIN (une réserve) ou du RENFORT
	##     (une statistique, posé comme un état) — même `cible_stat`, donc un drain de mana rend du mana.
	##
	## Le LANCEUR n'est pas sa cible : c'est la seule chose que le drain ajoute au moteur. Sans lanceur
	## (piège, dalle, autel), seule la perte a lieu. `ApplicationEffets._appliquer_un_drain` en fait
	## DEUX effets ordinaires qui passent par la porte commune, ce qui lui donne d'emblée mitigation,
	## résistances, absorption, sauvegarde, cible de réserve et journal.
	## AJOUTÉ EN FIN D'ÉNUMÉRATION : cet index se sauvegarde dans les .tres.
	DRAIN,
	## LA PROTECTION ANTI-MAGIE — le seul effet du projet qui CONSOMME quelque chose en protégeant. Ses
	## trois paramètres : le TYPE — `EffetCapacite.protection_magique` (voir
	## `GameConstants.ProtectionMagique`) ; la VALEUR TOTALE — la `formule` de l'effet (« 20 »), posée
	## dans l'entrée de l'état (`etat["valeur"]`), dépensée à chaque sort arrêté, ce qui la rend
	## INDIVIDUELLE et la fait voyager avec la sauvegarde ; le NIVEAU MAXIMUM —
	## `EffetCapacite.niveau_max_du_sort` (0 = les tours de magie seuls).
	##
	## À chaque sort arrêté, sa valeur diminue du NIVEAU DU SORT (l'emplacement payé) ; à zéro elle se
	## DISSIPE, et sa durée est celle de tout effet qui dure. Un sort au-dessus de son maximum ne lui
	## coûte RIEN : il passe. Elle ne concerne que ce qui coûte un emplacement, comme
	## IMMUNITE_SORT_NIVEAU. AJOUTÉ EN FIN D'ÉNUMÉRATION : l'index est sauvegardé dans les .tres.
	PROTECTION_MAGIQUE,
	## LA LEVÉE QUI NE PREND QUE CE QU'ELLE NOMME : c'est la forme que prend ce que la fiche d'une
	## capacité portait depuis les débuts du moteur (`statuts_soignes` / `statut_soigne` /
	## `soigne_tous_les_statuts`). Un Antidote qui nomme le poison ne lève QUE lui, et la SolDew écrit
	## « * » pour tout.
	##
	## Un DISPEL n'est pas un CURE_STATUT : un Dispel prend par CATÉGORIES — et tout, quand il n'en
	## annonce aucune —, un Cure_statut ne prend QUE les états de sa liste `statuts_leves`, ses deux
	## sentinelles (« * », « all-status_alive ») étant les seules à élargir sa portée.
	CURE_STATUT,
	## INSONSIBLE À UN TYPE D'ATTAQUE : l'effet lit sa liste `types_immunises` (les MOTS de `types` :
	## « psychique », « spell », « objet », « feu »…), et tout effet qui en porte un ne l'atteint pas.
	## Elle ne dit pas un élément mais une NATURE : « spell » arrête les SORTS quels que soient leurs
	## dégâts, « psychique » arrête ce qui se déclare tel, même sans dégâts.
	##
	## C'est la plus large des immunités d'EFFET, et la seule qui arrête l'effet ENTIER :
	## IMMUNITE_TYPE_DEGATS ne prend que les DÉGÂTS d'un élément, IMMUNITE_STATUTS que l'ÉTAT posé.
	## Elle se demande EFFET PAR EFFET (voir ApplicationEffets), pas par capacité comme
	## IMMUNITE_CAPACITE : un sort qui frappe l'esprit ET brûle le corps est refusé sur son effet
	## psychique et passe sur l'autre. AJOUTÉ EN FIN D'ÉNUMÉRATION : l'index est sauvegardé dans les .tres.
	IMMUNITE_TYPES,
}

enum EffectTarget {
	HP,
	MP,
	SP,
	MR,
	SR,
	AC,
	DR,
	ER,
	FOR,
	DEX,
	CON,
	INT,
	SAG,
	LUC,
	VIG,
	REF,
	VOL,
	ALL_STATS,
	ALL_SAVES,
	ALL_RESISTANCES,
	## Une résistance AU-DELÀ de 100 % : la cible SE NOURRIT de l'élément. Le nom reste
	## « absorption » parce que c'est celui des données (statut « Peau de flammes »), mais le moteur
	## l'applique comme une résistance de 100 + la valeur : +50 d'absorption vaut +150, soit la moitié
	## des dégâts bruts rendue en PV.
	##
	## Les TYPES DE DÉGÂTS sont obligatoires ici : l'absorption ne touche QUE ceux qu'elle nomme —
	## « Peau de flammes » est du FEU. C'est la différence avec ALL_RESISTANCES (tous les types à la
	## fois) et avec ER / DR, qui sont des CATÉGORIES et ignorent leur propre `type_degats`. C'est la
	## liste `EffetCapacite.types_degats_proteges` qui les porte — la même que celle d'une RÉSISTANCE
	## et d'une IMMUNITE_TYPE_DEGATS, et elle peut en nommer PLUSIEURS. Une liste VIDE n'absorbe rien.
	## Ajouté en fin d'énumération (valeurs sauvegardées en clair dans les .tres et les parties).
	ABSORPTION,
	## Les quatre dernières caractéristiques du moteur (voir CARACTERISTIQUES), ajoutées en fin pour
	## la même raison. AGI et MEN servent vraiment au d100 ; STAT_9 et STAT_10 sont deux réserves qui
	## attendent encore leur nom.
	AGI,
	MEN,
	STAT_9,
	STAT_10,
	## Les quatre statistiques DÉRIVÉES du d100 (voir STATS_DERIVEES_D100), ajoutées en fin
	## d'énumération : les .tres et les parties sauvegardent cet index. ATTAQUE sert aux DEUX systèmes
	## : en d20 c'est le bonus d'attaque de la classe, en d100 la Force.
	ATTAQUE,
	MAGIE,
	DEFENSE,
	MDF,
	## Pénétration des sorts (le « Pen » du d20) : ce qu'un personnage oppose à la résistance aux
	## sorts d'un défenseur. Ajouté EN FIN d'énumération : l'index est sauvegardé dans les .tres.
	PEN,
	## Les trois COMPÉTENCES de la fiche (voir FicheEntite.get_bonus_competence) : un don ou un état
	## peut les modifier comme une caractéristique — « Crochetage +2 ». Ajoutées en FIN
	## d'énumération : l'index est sauvegardé dans les .tres.
	## Ce ne sont PAS des caractéristiques : ALL_STATS ne les touche donc pas.
	CROCHETAGE,
	DESAMORCAGE,
	PERCEPTION,
	## L'INITIATIVE : ce qui s'ajoute au jet d'ordre du combat (voir combat.gd,
	## _generer_ordre_initiative : 1d20 + le modificateur de Dextérité + cette valeur). Le d20 s'en
	## sert ; le d100 a sa propre formule (ReglesD100.jet_initiative, sur l'Agilité).
	INITIATIVE,
	## Le NOMBRE D'ATTAQUES par action (FicheEntite.get_nb_attaques) : un monstre qui frappe
	## trois fois, une arme rapide, un don de combattant. Toujours au moins 1.
	NB_ATTAQUES,
	## Les trois MAXIMUMS des réserves : les PV, la réserve de MAGIE (MP en d20, TP en d100, voir
	## GameConstants.get_nom_reserve_magie) et le SP (voir GameConstants.get_nom_reserve_sp). Ces
	## cibles ne DONNENT pas les PV, elles en donnent la place : les PV se gagnent en se soignant ou
	## en se reposant (voir FicheEntite.get_pv_max_totale).
	PV_MAX,
	MP_MAX,
	SP_MAX,
	## Les EMPLACEMENTS DE SORTS : un don ou un état qui en ajoute. La VALEUR est le NOMBRE
	## (`formule` = « 2 », un CURSE le retire) et le NIVEAU vient de l'effet lui-même
	## (`EffetCapacite.niveau_effet` = 3) ; le `niveau_slot` de la CAPACITÉ ne survit que comme REPLI de
	## lecture pour les dons déjà écrits. Une même capacité peut donc porter DEUX effets, un emplacement
	## de niveau 1 et un de niveau 2. Voir FicheEntite.get_slots_max(niveau).
	EMPLACEMENTS_SORTS,
	## Les HUIT AUTRES COMPÉTENCES de la liste commune (voir COMPETENCES, juste en dessous). Un don ou
	## un état peut les viser comme une caractéristique. Ajoutées en FIN d'énumération : l'index est
	## sauvegardé dans les .tres. Comme les trois premières, ce ne sont PAS des caractéristiques :
	## ALL_STATS ne les touche pas.
	ATHLETISME,
	ACROBATIES,
	DISCRETION,
	INVESTIGATION,
	CONNAISSANCES,
	MEDECINE,
	SURVIE,
	PERSONNALITE,
	## La DISSIMULATION (le « concealment ») : le pendant OFFENSIF de la résistance à la magie. Là où
	## la RM fait rater un SORT, elle fait rater une ATTAQUE — un pourcentage de chances qu'un coup se
	## perde AVANT son jet de touche (voir ReglesCombat.dissimule). Cible d'effet BOOST/CURSE : l'état
	## « Flou » en donne 20, « Dissimulation » 50. Ajoutée en FIN d'énumération : l'index est
	## sauvegardé dans les .tres.
	DISSIMULATION,
	## Les PV TEMPORAIRES : ce qu'un sort ou une potion PRÊTE au-dessus du maximum (« False Life », un
	## bouclier d'énergie). La valeur se crédite aux PV COURANTS, qui peuvent donc dépasser le maximum,
	## et le MÊME MONTANT est repris quand la durée s'achève — voir FicheEntite.ajouter_pv_temporaires.
	## C'est un EMPRUNT : les points empruntés sont les derniers de la réserve, donc les premiers que
	## les dégâts retirent, et l'échéance peut tuer celui qui les avait reçus. Cible d'effet HEAL : la
	## valeur, les dés et la croissance d'un soin servent tels quels. Ajoutée en FIN d'énumération.
	PV_TEMPORAIRES,
	## Les ATTAQUES DE LA MAIN SECONDAIRE (d20 seulement) : une par défaut pour qui tient une arme
	## LÉGÈRE dans chaque main, et c'est ce compteur qu'un DON augmente. Même mécanique que NB_ATTAQUES :
	## le champ de la fiche est le cas de base, les dons et les états s'y ajoutent (voir
	## FicheEntite.get_attaques_de_la_main_secondaire). Ajoutée en FIN d'énumération.
	ATTAQUES_MAIN_SECONDAIRE,
	## Le BONUS AUX DÉGÂTS : ce qu'une créature ajoute à TOUT ce qu'elle inflige — le coup d'épée comme
	## le sort. C'est une statistique comme une autre (le champ de la fiche est la base, les objets,
	## les états et les dons s'y ajoutent).
	##
	## À ne pas confondre avec `Effect.WEAPON_DAMAGE`, qui dit « tant de POUR CENT des dégâts d'ARME »
	## et n'a de sens que dans un pouvoir qui frappe ; celui-là est une valeur de la FICHE, lue au
	## moment où les dégâts partent. Le d100 augmente ses dégâts par son Attaque (voir
	## ReglesD100.valeurs_degats). Ajouté en FIN d'énumération.
	DEGATS,
	## TOUS LES JETS : ce qu'un personnage FAIT, par opposition à ce qu'il EST. C'est la cible des
	## malus d'ACTION — la fatigue notamment : « −2 à tous les jets de dés, à ses défenses (CA, jets de
	## sauvegarde) et à ses calculs de DD ». Elle touche l'attaque, les défenses, l'initiative, les
	## dégâts, les compétences et les sorts, mais JAMAIS une caractéristique.
	##
	## C'est l'inverse d'ALL_STATS : « toutes les caractéristiques » AFFAIBLIT le personnage, « tous
	## les jets » le GÊNE. La liste de ce qu'elle touche vit dans FicheEntite._est_jet. Ajoutée en FIN
	## d'énumération.
	TOUS_JETS,
	## Le DD DES SORTS ET DES CAPACITÉS : la difficulté que la cible doit ATTEINDRE pour échapper à un
	## effet — « DD 15, sauvegarde de Vigueur ». Un don, un objet ou un état peut la HAUSSER, le malus
	## d'ACTION de la fatigue la BAISSE (elle figure dans FicheEntite.CIBLES_DE_JET).
	##
	## Ce nom ne porte QUE les bonus : la BASE, la caractéristique du lanceur et la croissance de
	## niveau se calculent dans EffetCapacite.get_dd(), à partir de GameConstants.DD_BASE. Ajouté en
	## FIN d'énumération.
	DD,
	## L'ATTAQUE DES SORTS : le pendant d'« attaque » pour un sort qui demande un jet de touche (voir
	## FicheCapacite.is_spell_attack). Ce n'est PAS un bonus d'arme : ce nom porte ce qui ne vaut que
	## pour les sorts, et le total vaut « attaque (la table de la classe) + le modificateur de sa
	## caractéristique + ceci » — voir FicheCapacite.get_attaque_de_sort(). Les malus d'ACTION visent
	## les DEUX (FicheEntite.CIBLES_DE_JET). Ajoutée en FIN d'énumération.
	ATTAQUE_SORT,
	## AUCUN APPORT — le « Nul » du classeur : une entrée VIDE dans une liste déroulante n'est pas
	## sélectionnable, donc on ne pourrait plus RETIRER une statistique une fois posée.
	##
	## Deux orthographes pour la même chose : les .tres déjà écrits portent la chaîne VIDE quand une
	## colonne n'apporte rien (le classeur écrit « Nul »), et ceux qu'on videra à la main porteront
	## « aucun ». `FicheEntite._string_vers_effect_target` traduit les deux vers ce membre, qui ne lit
	## aucune statistique. Ajouté en FIN d'énumération.
	AUCUN,
	## La RÉSISTANCE MAGIQUE AUX ÉTATS : le second des deux chiffres « MagicResist% » du bestiaire de
	## Wizardry V. Là où `MR` annule un sort qui FRAPPE, celle-ci annule un ÉTAT SUBI : le sommeil, la
	## pétrification, la mort subite, un drain. Un pourcentage de chances, tiré au d100 quand l'état se
	## pose (voir ReglesCombat.resister_aux_statuts). Cible d'effet BOOST/CURSE comme la RM et la
	## dissimulation.
	##
	## AJOUTÉE APRÈS `AUCUN`, seul endroit où cela se fait : `AUCUN` est une VRAIE valeur, écrite dans
	## les .tres et les parties, et l'insérer au milieu décalerait son index — tous les effets « aucun
	## apport » se mettraient à viser une statistique.
	STATUTS_RESISTANCE,
	## La VITESSE EN CASES — la statistique du PLATEAU TACTIQUE (voir
	## `FicheEntite.get_vitesse_cases_totale` et `ReglesTactiques.points_de_mouvement`). Un objet, un don
	## ou un ÉTAT peut l'allonger : « Hâte » donne +2 cases. Ajoutée en FIN d'énumération : l'index est
	## sauvegardé dans les .tres.
	VITESSE_CASES,
	## La RÉSISTANCE AU TYPE DE DÉGÂTS DE L'EFFET : un pourcentage sur les types que l'effet déclare
	## dans sa liste `types_degats_proteges` (elle en nomme autant qu'on veut), exactement comme
	## ABSORPTION le fait. C'est la cible pour écrire « bouclier de feu : +50 % de résistance au feu » :
	## ALL_RESISTANCES couvre TOUS les types, `ER` la catégorie des cinq éléments, `DR` celle des trois
	## physiques, et ABSORPTION ne dit que l'au-delà de 100 %.
	##
	## AU-DESSUS DE 100 elle vaut ABSORPTION : c'est la MÊME échelle (voir
	## FicheEntite.get_resistance_totale), seule change le mot écrit dans la donnée. Ajoutée EN FIN
	## d'énumération.
	RESISTANCE,
	## La PÉNALITÉ DU JET DE LA MAIN SECONDAIRE : ce qu'un combattant SUBIT quand il frappe de la
	## gauche — le jet de cette main la SOUSTRAIT (voir FicheEntite.get_bonus_attaque_arme(true)).
	##
	## C'est une statistique comme les autres : le champ de la fiche est la base (0 par défaut), et un
	## DON, un OBJET ou un ÉTAT s'y ajoute — une valeur NÉGATIVE est donc un bonus. Elle ne touche QUE
	## la touche, jamais les dégâts (voir GameConstants.BONUS_DEGATS_MAIN_SECONDAIRE). Ajoutée EN FIN
	## d'énumération.
	PENALITE_MAIN_SECONDAIRE,
	## Les SAUVEGARDES CONTRE CERTAINS TYPES : le pendant CIBLÉ de `ALL_SAVES`. Un effet qui la vise
	## n'entre PAS dans le total ordinaire d'une sauvegarde (`FicheEntite.get_stat_totale` ne le voit
	## jamais, donc aucune addition en double), et la porte du jet l'ajoute quand le type correspond
	## (voir `ReglesD20.bonus_de_sauvegarde_contre`).
	##
	## Elle ne sert à rien sans sa liste de types (`EffetCapacite.types`, et celle de la capacité par
	## défaut) : une liste VIDE vaut « tous les types », soit l'ancien `ALL_SAVES`. Ajoutée EN FIN
	## d'énumération.
	SAUVEGARDES_CONTRE_TYPES,
	## Le TRIANGLE DES ARMES DU MODE STRATÉGIQUE : miroir des trois champs de `FicheItem` du même nom,
	## qu'aucun EFFET ne pouvait viser — ni un don, ni un état, ni une entrée conditionnelle.
	##   • `BONUS_TOUCHER`   — le pourcentage de chances de TOUCHER (`FicheItem.bonus_toucher`, lu par
	##     `ReglesStrategiques.bonus_de_toucher`) ;
	##   • `BONUS_CRITIQUE`  — le pourcentage de chances de CRITIQUE (`FicheItem.bonus_critique`) ;
	##   • `BONUS_PUISSANCE` — la précision MAGIQUE (`FicheItem.bonus_power`, lu par
	##     `ReglesStrategiques.bonus_de_puissance`).
	## Ces trois noms n'existent que pour le stade STRATÉGIQUE : les autres systèmes les laissent à zéro.
	## Ajoutées EN FIN d'énumération.
	BONUS_TOUCHER,
	BONUS_CRITIQUE,
	BONUS_PUISSANCE,
	## La MAÎTRISE DES ARMES PAR LES CATÉGORIES — trois cibles pour une seule question : l'arme tenue
	## appartient-elle à une des familles que cet effet nomme ? Elles se lisent dans
	## `EffetCapacite.categories` (les mots de `GameConstants.CATEGORIES_D20`).
	##   • `MAITRISE_CATEGORIE_ARME` — l'effet ENSEIGNE ces familles, ce que lit
	##     `FicheEntite.get_familles_d_armes_enseignees_par_les_effets`, aux côtés de la liste de la CLASSE ;
	##   • `ATTAQUE_CATEGORIE_ARME` — un bonus (ou malus) au JET D'ATTAQUE ;
	##   • `DEGATS_CATEGORIE_ARME` — un bonus aux DÉGÂTS, dans les mêmes conditions.
	##
	## Aucune n'est une statistique ordinaire et aucune n'entre dans `get_stat_totale` : elles ne valent
	## que pour une ATTAQUE D'ARME, et leur valeur dépend de l'arme tenue — sinon l'attaque des SORTS
	## profiterait d'un bonus d'épée. Elles sont lues par
	## `FicheEntite.get_bonus_par_categorie_d_arme`. Une liste de familles VIDE vaut « TOUTES LES
	## ARMES » ; sans arme en main (les poings, la griffe d'un monstre), les trois se taisent.
	## Ajoutées EN FIN d'énumération.
	MAITRISE_CATEGORIE_ARME,
	ATTAQUE_CATEGORIE_ARME,
	DEGATS_CATEGORIE_ARME,
	## Le « DISPEL CHECK » : ce qu'un don, un objet ou un état ajoute au DÉ de la levée d'états, dans les
	## DEUX éditions (voir FicheEntite.bonus_de_levee). Il figure aussi dans CIBLES_DE_JET, parce que
	## c'est un GESTE : un mage épuisé dissipe moins bien.
	##
	## À ne pas confondre avec deux voisines : « plus d'emplacements » est `EMPLACEMENTS_SORTS`, qui
	## ajoute des emplacements AU NIVEAU annoncé par la capacité ; « un niveau de lanceur relevé » est
	## `NIVEAU_DE_LANCEUR`. Ajouté EN FIN d'énumération.
	JET_DE_LEVEE,
	## Le « CASTER LEVEL BONUS » (3e) : ce qu'un don, un objet ou un état ajoute au NIVEAU DU LANCEUR, « ce
	## qui fait que les sorts qui scalent avec le niveau deviennent plus puissants ». STATISTIQUE comme le
	## DD (base 0 : elle ne porte que des bonus), et un SEUL lecteur : `FicheEntite.niveau_de_lanceur()`,
	## que nomment les formules qui scalent, le DD, la durée et le niveau que porte un état posé. C'est le
	## plus large des trois : un anneau « +1 niveau de lanceur » rend tous les sorts de son porteur un
	## cran plus forts.
	NIVEAU_DE_LANCEUR,
	## Le « SLOT SCALING BONUS » (5e) : ce qu'un effet ajoute aux PALIERS D'EMPLACEMENT d'un sort, donc au
	## niveau de puissance que lit `EffetCapacite.slot_scaling` — sans qu'aucun emplacement
	## supplémentaire n'existe. Il ne change PAS l'emplacement payé : `niveau_d_emplacement_depense`
	## reste ce que le lanceur a dépensé (donc le seuil automatique de la levée du 5e) ; ce bonus-ci ne
	## touche que la PUISSANCE de l'effet. Son seul lecteur est
	## `FicheEntite.slots_de_scaling(slots_en_plus)`.
	BONUS_DE_SCALING,
	## Les ACTIONS DU TOUR : les réserves `actions` et `minor_actions` d'une fiche sont des cibles d'effet
	## comme les autres statistiques — un BOOST/CURSE (« +1 action », « -1 action mineure ») les augmente
	## ou les réduit, exactement comme NB_ATTAQUES ou VITESSE_CASES.
	##
	## La fiche en porte la BASE, et `FicheEntite.get_actions_max_totales()` /
	## `get_actions_mineures_max_totales()` sont les seules portes de lecture : c'est ce total que
	## `ActionsDeCombat.reinitialiser_le_tour` verse dans les réserves du tour. Ajoutées EN FIN
	## d'énumération.
	ACTIONS,
	ACTIONS_MINEURES,
	## La FATIGUE ACCUMULÉE d'un personnage (`FicheEntite.fatigue`, voir `Fatigue`) : 0 = reposé,
	## `GameConstants.FATIGUE_MAX` = à bout. C'est un COMPTEUR, pas une statistique : il ne s'additionne
	## pas dans `get_stat_totale`, il s'écrit avec la porte unique `FicheEntite.ajouter_fatigue` (bornée,
	## qui pose elle-même le palier correspondant).
	##
	## Cible d'effet : un `DAMAGE` l'AUGMENTE de sa formule (« 10 » = dix points de fatigue en plus), un
	## `HEAL` la fait REDESCENDRE. L'effet suit la sauvegarde et les chances comme les autres, et un
	## système qui ignore la fatigue (le d100, voir `Fatigue.est_geree`) ne bouge rien et ne dit rien.
	## Ajoutée EN FIN d'énumération : l'index est sauvegardé dans les .tres et les parties.
	FATIGUE
}

## Les compétences vivent désormais dans les fiches `FicheCompetence` lues par `Competences`
## (`ConfigurationPartie.dossier_competences`). Les fonctions ci-dessous restent le point d'entrée
## historique du moteur et de ses menus ; elles délèguent au catalogue.

enum EffectDuration {
	INSTANT,
	ROUNDS,
	HOURS,
	PERMANENT
}

## Les ÉTATS DU JEU — une seule liste, pour les deux systèmes.
##
## C'est le vocabulaire commun (celui du moteur d'origine, Wizardry/VBA, voir Docs/VBA) : les mêmes
## NOMS servent en d20 et en d100, le d100 en utilise simplement moins ; ce qui change d'un système
## à l'autre, ce sont les MÉCANIQUES. Le catalogue jouable est `Engine/fiches/statuts.gd`
## (`Statuts`) : chaque `Statut` déclare son `etat` (une entrée d'ici) et porte ses effets et ses
## drapeaux ; les identifiants du catalogue sont ces noms-là, en minuscules (« sleep »…).
##
## L'énuméré est SAUVEGARDÉ EN INDICES : on n'insère JAMAIS au milieu, on ajoute à la fin.
enum States {
	NONE,
	SLEEP, # d100/d20: Ne peut pas agir, effectue un jet de sauvegarde à chaque tour et si réussi se réveille (attention en d100 revoir la formule des jets de sauvegarde dans le classeur!) - Disparaît à la fin du combat
	POISON, # d100/d20: Subit get_value("poison_strength") à chaque début de tour ou pas en déplacement dans le donjon (à régler aussi pour les déplacements sur la carte!)
	PARALYSIS, # d100/d20: Ne peut pas agir, jet de sauvegarde à chaque début de tour (d100). En d20 ne peut agir et offre un bonus aux attaquants (avantage qui est un paramètre de formule dans DiceUtils) - Ne disparaît pas à la fin du combat
	DEFENSE, # d100/d20: En mode défense jusqu'au début du prochain tour. La réduction des dégâts n'est PAS dans l'état, et elle diffère selon le système : en d100 le moteur la calcule au moment des dégâts (se_defend, facteur 0,75, seulement sur des dégâts de PV) ; en d20 il n'y en a AUCUNE, la posture n'y donne que des défenses.
	HASTE, # d100/d20: Effectue une action supplémentaire (un tour supplémentaire), en d20 fatigue +50 à la fin de l'effet
	SLOW, # d20: -5 en initiative, cappé à une attaque maximum par tour même si capable de plus
	STUN, # d20: Similaire à paralysie (offre un avantage), s'arrête automatiquement à la fin du tour suivant/fin du combat
	CONFUSED, # d100/d20: Effectue une action au hasard (peut cibler allié ou ennemi, attaque, capacité, défense ou ne rien faire)
	CHARMED, # d100/d20: Actions contrôlée par l'ennemi, jet de sauvegarde à chaque tour pour tenter de résister (comme le sommeil)
	DEAD, # d100/d20: Peut uniquement être ciblé par les capacités avec le flag target_dead (à ajouter en variable sous no_attack)
	ASHES, # d20: Ne peut être réscussité que par un souhait ou miracle au temple (état de mort supérieur, incinéré/désintégré)
	BLIND, # d20: Désavantage aux jets d'attaque (d20, voir la formule dans DiceUtils)
	SEALED, # d100/d20: Ne peux utiliser de capacités autres que attaque standard, recharge, daily, encounter ou objets (pas de sort consommant mp/tp ou slot)
	PETRIFIED, # d20: Changé en pierre, retiré du combat (considéré comme "mort", nécessite un sort spécifique ou le temple pour revenir de chair - ne perds pas de pv)
	FATIGUED, # d20: fatigue > 60 -1 sur tous les jets
	EXHAUSTED, # d20: fatigue > 80 -2 sur tous les jets
	DRAINED, # d20: fatigue >=100 -2 sur tous les jets et subit double dégâts
	ONGOING, # d20/d100: subit des dégâts continus à chaque tour (comme le poison, mais associé à un élément de la liste : ongoing 1d6 froid, ongoing 1d3 none…), qui se cumulent pendant leur durée respective ; offre souvent un jet de sauvegarde pour y mettre fin.
	DISEASE, # d100/d20: la maladie — le classeur a l'état (« Disease » dans GetStatusName) et ses monstres s'en servent
	STATE_SCRIPT_1, # d100/d20: libre, pour scripter un comportement unique (un boss, une énigme) — retiré en fin de combat
	STATE_SCRIPT_2, # d100/d20: idem
	# Les états FAVORABLES et les DEBUFFS que le catalogue porte déjà : des suites d'effets plutôt
	# que des conditions au sens strict, mais le moteur les applique comme les autres (l'état est le
	# porteur des effets et de la durée).
	BLESSING, # d20/d100: une faveur divine, on encaisse et on frappe mieux
	SHIELD, # d20/d100: une barrière invisible qui absorbe les coups
	STONESKIN, # d20/d100: un épiderme minéral qui émousse les armes physiques
	FLAMESKIN, # d20/d100: le feu ne blesse plus, il nourrit et riposte aux attaques reçues
	REGENERATION, # d20/d100: les chairs se referment d'elles-mêmes, tour après tour
	RAGE, # d20/d100: une fureur qui donne de la force et retire toute prudence
	WEAKEN, # d20/d100: les forces quittent les muscles
	FEAR, # d20/d100: la terreur fait trembler la main et la volonté
	CURSE, # d20/d100: un mauvais sort qui pèse sur tout
	# La DISSIMULATION (le « concealment ») : l'image se brouille et une attaque peut passer à côté
	# SANS même être jetée — pendant offensif de la résistance à la magie. Deux degrés au catalogue :
	# « Flou » (20 %) et « Dissimulation » (50 %).
	BLUR, # d100/d20: 20 % des attaques à jet de touche ratent automatiquement
	CONCEALED, # d100/d20: idem, à 50 %
	REINFORCED, # Increase all abilities by X (ALL_STATS)
	HP_DRAINED, # Reduction in max hp (cumulative)
	LEVEL_DRAINED, # -1 to all rolls as well as AC and DD (TOUS_JETS inclut cela), -5 maximum hp, [-1 effective level (slots?)] for each level drained
	DIVINE_RANK, # Increase almost everything for each rank and provide resistances/immunities (TOUS_JETS + ER/DR increased)
	# La CACHETTE : le personnage s'est fondu dans l'ombre en combat (voir Discretion, et le statut
	# « hidden » du catalogue). Rien à voir avec la DISSIMULATION (`CONCEALED`) : ici le porteur n'est
	# plus CHOISI comme cible — ni une attaque, ni une capacité à cible UNIQUE. Il est ignoré dans le
	# choix, jamais « raté » par un jet ; une capacité de MASSE ne choisit personne et le touche quand
	# même. Ajouté À LA FIN : l'énuméré se sauvegarde en indices.
	HIDDEN, # d20/d100: invisible : écarté du choix des cibles de l'IA
	# L'INTRIGUE (le « STATE_PLOT » du classeur) : tant que la créature le porte, elle NE MEURT PAS —
	# elle encaisse et reste à 1 PV, coups surpuissants et morts subites compris (« Bio »,
	# « Destruction », tout ce qui passe par Effect.EXECUTION).
	# C'est un GARDE-FOU DE SCÉNARIO, pas une invulnérabilité de combat : un boss à plusieurs formes ne
	# doit pas mourir à la première manche (le classeur le porte sur les deux premières formes du
	# Profound Darkness, dont la transformation se déclenche à 10 % de PV).
	# Ajouté À LA FIN : l'énuméré se sauvegarde en indices, on n'insère jamais au milieu.
	PLOT, # d20/d100: ne peut pas mourir : reste à 1 PV quoi qu'elle encaisse
	NEUTRALIZED, #d100/d20: similaire à SEALED, mais ne peut utiliser que les attaques de base ou objets (aucune capacité possible)
	# DÉTRUIT : la troisième façon de tomber, à côté de « Mort » et de « Cendres » — un mort-vivant que
	# « Mort » ne prend pas tombe à « Détruit ». Il n'a pas de mécanique propre : il rejoint la famille
	# des états RÉSERVÉS AUX MORTS (`Statut.reserve_aux_morts`, voir le `.tres` du même nom) — un vivant
	# qui le reçoit tombe (FicheEntite.appliquer_statut met ses PV à zéro, `tomber_si_mort` fait le
	# reste), une levée universelle le laisse en place, il ne s'efface pas tout seul.
	# Ajouté À LA FIN : l'énuméré se sauvegarde en indices, on n'insère jamais au milieu.
	DESTROYED # d20/d100: détruit — la mort de ce qui refuse la mort : ne se relève pas tout seul
}

enum TypeSauvegarde { AUCUNE, VIGUEUR, REFLEXE, VOLONTE }
## Quelles caractéristiques portent une sauvegarde du d20 : DEUX, et c'est la MEILLEURE des deux qui
## compte. La Vigueur prend la Force ou la Constitution, les Réflexes l'Intelligence ou la Dextérité,
## la Volonté la Sagesse ou le Charisme (le champ `chance`, voir GameConstants.Abilities.CHANCE).
##
## Forme `{ String: Array[String] }` : la CLÉ est le nom de la sauvegarde en minuscules
## (`sauvegardes["vigueur"]`, `FicheItem.bonus_vigueur`, `ReglesD20.DEFENSES_DE_SAUVEGARDE`), la
## VALEUR les deux identifiants que lit `FicheEntite.get_modificateur`. Le d100 n'a pas de
## sauvegardes : cette table ne sert qu'au d20, lue par `FicheEntite.get_modificateur_de_sauvegarde`.
const CARACTERISTIQUES_DE_SAUVEGARDE: Dictionary = {
	"vigueur": ["force", "constitution"],
	"reflexe": ["intelligence", "dexterite"],
	"volonte": ["sagesse", "chance"],
}


## Les deux caractéristiques qui portent une sauvegarde, dans l'ordre où la table les écrit.
## Une sauvegarde inconnue n'a aucune source : c'est une liste VIDE, jamais une erreur.
static func get_caracteristiques_de_sauvegarde(sauvegarde: String) -> Array:
	return CARACTERISTIQUES_DE_SAUVEGARDE.get(sauvegarde, [])
## Ce qu'un effet devient quand la cible RÉUSSIT sa sauvegarde. AUCUN est le défaut et veut dire
## « non concerné » : ni annulé ni réduit, l'effet s'applique normalement. Un effet qui doit s'annuler
## sur une sauvegarde réussie doit le DIRE (ANNULE) : toute valeur égale au défaut étant omise d'un
## .tres, un défaut à ANNULE ferait annuler silencieusement tout effet qui ne l'écrit pas.
enum EffetSauvegarde { AUCUN, ANNULE, DEMI_DEGATS }
enum TypeCapacite { ACTIF, PASSIF }

## Type d'action qu'une capacité consomme pendant un tour.
##
## Chaque entité dispose par tour de `FicheEntite.actions` actions STANDARD (1 par défaut) et de
## `FicheEntite.minor_actions` actions MINEURES (1 par défaut) ; le déplacement garde sa propre
## réserve sur le plateau et vaut une action MOUVEMENT en classique. `FicheCapacite.type_action` dit
## ce que la capacité dépense :
##   • AUCUNE    — action gratuite : aucune réserve entamée ;
##   • MOUVEMENT — consomme le déplacement du tour ;
##   • MINEURE   — consomme une action mineure ;
##   • STANDARD  — consomme une action standard (défaut).
## L'ordre est sauvegardé tel quel dans les `.tres` : les valeurs nouvelles s'ajoutent À LA FIN.
enum TypeAction { AUCUNE, MOUVEMENT, MINEURE, STANDARD }

## Le TYPE D'ENTITÉ D'UNE CRÉATURE : le type de créature du d20 (les quatorze types de D&D 5e) plus
## `ALL` pour « tous les types ».
##   • sur une ENTITÉ (`FicheEntite.type_entite`), il dit ce qu'elle EST — `HUMANOIDE` par défaut ;
##   • sur une CAPACITÉ (`FicheCapacite.targettype`), QUI elle peut prendre — `ALL` par défaut, filtre de
##     cible ;
##   • sur un EFFET (`EffetCapacite.targettype`), le sens suit le TYPE d'effet : `DAMAGE`/`HEAL` (et
##     les effets ordinaires) filtrent la cible, tandis que `BOOST`/`CURSE` en font une CONDITION
##     « bonus/malus CONTRE ce type » (voir `BonusConditionnels`).
##
## C'est ce qui distingue les morts-vivants sans faire dépendre la règle de la classe ou de la race.
## LES VALEURS S'AJOUTENT À LA FIN : l'énuméré est sauvegardé par index dans les `.tres`.
enum TypeEntite {
	HUMANOIDE,
	MORT_VIVANT,
	ABERRATION,
	BETE,
	CELESTE,
	CREATURE_ARTIFICIELLE,
	DRAGON,
	ELEMENTAIRE,
	FEE,
	FIELEON,
	GEANT,
	MONSTRUOSITE,
	VASE,
	PLANTE,
	ALL
}

## Le nom affiché d'un type d'entité, en français, dans l'ordre et avec les accents du jeu.
const NOMS_TYPES_ENTITES: Dictionary = {
	TypeEntite.HUMANOIDE: "TYPE_ENTITE_HUMANOIDE_TEXT",
	TypeEntite.MORT_VIVANT: "TYPE_DEGATS_MORT_VIVANT_TEXT",
	TypeEntite.ABERRATION: "TYPE_ENTITE_ABERRATION_TEXT",
	TypeEntite.BETE: "TYPE_ENTITE_BETE_TEXT",
	TypeEntite.CELESTE: "TYPE_ENTITE_CELESTE_TEXT",
	TypeEntite.CREATURE_ARTIFICIELLE: "TYPE_ENTITE_CREATURE_ARTIFICIELLE_TEXT",
	TypeEntite.DRAGON: "TYPE_ENTITE_DRAGON_TEXT",
	TypeEntite.ELEMENTAIRE: "TYPE_ENTITE_ELEMENTAIRE_TEXT",
	TypeEntite.FEE: "TYPE_ENTITE_FEE_TEXT",
	TypeEntite.FIELEON: "TYPE_ENTITE_FIELEON_TEXT",
	TypeEntite.GEANT: "TYPE_ENTITE_GEANT_TEXT",
	TypeEntite.MONSTRUOSITE: "TYPE_ENTITE_MONSTRUOSITE_TEXT",
	TypeEntite.VASE: "TYPE_ENTITE_VASE_TEXT",
	TypeEntite.PLANTE: "TYPE_ENTITE_PLANTE_TEXT",
	TypeEntite.ALL: "COMMON_TOUS_TEXT"
}

## Le nom lisible d'un type d'entité, pour les journaux, les fiches et les menus. Un type inconnu ne lève pas.
static func get_nom_type_entite(type_entite: TypeEntite) -> String:
	return Traduction.texte(NOMS_TYPES_ENTITES.get(type_entite, "COMMON_INCONNU_TEXT"))

## La règle unique d'appariement des types : un côté `ALL` laisse passer, sinon les deux types doivent
## être les mêmes. Toutes les portes du jeu passent par ici.
static func type_entite_correspond(type_vise: TypeEntite, type_de_l_entite: TypeEntite) -> bool:
	if type_vise == TypeEntite.ALL or type_de_l_entite == TypeEntite.ALL:
		return true
	return type_vise == type_de_l_entite

## Propriétés spéciales des armes (FicheItem.proprietes). Une arme peut en cumuler plusieurs ; liste
## vide pour une arme normale. Les règles de ces propriétés sont dans FicheEntite
## (get_caracteristique_arme, get_modificateur_degats_arme).
enum ProprieteArme {
	VERSATILE, # Utilisable à une ou deux mains : à deux mains, +50 % au modificateur de dégâts
	FINESSE,   # Utilise le meilleur modificateur entre Force et Dextérité
	## LÉGÈRE : la SEULE arme à une main qu'on puisse porter en MAIN SECONDAIRE (voir
	## FicheItem.peut_aller_dans). En d20, deux armes légères frappent, la gauche avec la MOITIÉ de son
	## modificateur. En d100 elle ne sert à rien : une deuxième arme y ajoute à l'ATTAQUE.
	## Ajoutée en FIN d'énumération : les .tres sauvegardent cet index.
	LEGERE,
	## À DISTANCE : l'arme SE TIRE (arc, arbalète, arme à feu) au lieu de se manier au corps à corps.
	## C'est la seule donnée du catalogue qui puisse le dire : la `portee` ne sépare rien (une hallebarde
	## et un arc sont à 2) et la caractéristique non plus (l'arc long frappe à la FORCE). La majoration
	## de deux mains ne vaut donc QUE pour une arme de mêlée (voir
	## FicheEntite.get_modificateur_degats_arme). Ajoutée en FIN d'énumération.
	DISTANCE
	# Prochaines propriétés possibles : LOURDE, ALLONGE, LANCEE, ARME_D_HAST...
}

enum TYPE_ZONE {DONJON, WILDERNESS}
## Le troisième type de lieu, « SITE » — le POINT D'INTÉRÊT : une icône sur la carte, avec une action
## et, si l'on veut, un écran. Sa fiche dit tout (voir FicheSite, groupe « Point d'intérêt ») : écran à
## ouvrir, texte, question, geste, rencontre, nombre de visites.
## Le quatrième, « LIAISON » — une ROUTE vers une autre région (`FicheRegion.liaisons`) : elle se définit
## dans la MÊME classe `FicheSite` et sur la carte comme un lieu (même icône, même case), mais ce n'en est
## pas un : on la franchit (voir FicheSite.est_une_liaison).
## À LA FIN DE LA LISTE : la valeur d'un énuméré ne se déplace pas, elle est écrite dans les .tres.
enum TYPE_SITE {TOWN, DONJON, SITE, LIAISON}


## ==============================================================================
## LE GABARIT D'UNE CRÉATURE (sa taille au sens de D&D)
## ==============================================================================
## Les six tailles de D&D 5e, du plus petit au plus grand : elles disent quelle place une créature
## mérite à l'écran et serviront aux règles qui s'y intéressent (une prise, une bousculade, la taille
## des emplacements de l'écran de combat).
##
## La table est calibrée sur les sprites du dossier PSIV, où la taille du FICHIER est celle de la
## créature : 54 px = un humain, 62 px = un peu plus grand, 80 px = « Large ». La catégorie se lit sur
## la PLUS GRANDE des deux dimensions ; les boss dépassent 100 px de haut et vont jusqu'à 320 de large.
enum Gabarit {
	TRES_PETITE,  ## Tiny — plus petit qu'un enfant
	PETITE,       ## Small — un enfant, un kobold (jusqu'à 50 px PSIV)
	MOYENNE,      ## Medium — un humain (54 px PSIV, le ZiosGuard)
	GRANDE,       ## Large — un ogre, une monture (80 px PSIV)
	ENORME,       ## Huge — un géant (90-100 px PSIV)
	GIGANTESQUE   ## Gargantuan — un dragon ancien, un boss (plus de 100 px, jusqu'à 320 de large)
}


## ==============================================================================
## LES QUÊTES — CE QU'UN OBJECTIF DEMANDE, ET OÙ EN EST UNE QUÊTE
## ==============================================================================
## Ce qu'un objectif de quête demande (voir ObjectifQuete, FicheQuete et `Quetes`). Chaque valeur est un
## FAIT QUE LE JEU SAIT DÉJÀ NOTER, et tous entrent par le MÊME guichet : `Quetes.signaler`.
##
## Où chaque fait est signalé (une ligne à chaque fois, voir `Quetes.signaler`) : la mort d'une créature
## dans `FicheEntite.tomber_si_mort` ; les cases, caches, pièges, serrures et coffres dans
## `Scenes/Dungeon/dungeon.gd` ; les usages d'un lieu dans `PointInteret.marquer_usage` ; l'atelier
## dans `Artisanat.tenter` ; les ventes dans `Marche.vendre` et `Boutique.vendre` ; le niveau dans
## `FicheEntite.augmenter_niveau` ; le temps dans `GameState.avancer_le_temps` / `dormir_une_nuit`.
## `RAMENER` n'a pas encore de guichet : il se comptera à la remise, avec le tableau des contrats.
## LA VALEUR S'AJOUTE À LA FIN : elle est écrite dans les `.tres`.
enum TypeObjectif {
	TUER,        ## N créatures. `cle` = le nom du FICHIER de la créature (« goblin »), vide = n'importe laquelle.
	EXPLORER,    ## N cases d'un donjon. `lieu` = l'identifiant de l'ÉTAGE (`DonjonEtage.id_etage`), vide = tous.
	ATTEINDRE,   ## Un lieu précis de la carte. `lieu` = l'identifiant du SITE (`quantite` vaut 1).
	RAMENER,     ## N objets portés jusqu'à un endroit. `cle` = l'objet, `lieu` = où les apporter.
	TROUVER,     ## N cachettes trouvées (double fond, butin caché). `lieu` = l'étage du donjon.
	OUVRIR,      ## N serrures (une porte crochetée ou enfoncée) ou N coffres ouverts. `lieu` = l'étage.
	DESAMORCER,  ## N pièges désamorcés. `lieu` = l'étage.
	UTILISER,    ## N usages d'un lieu de la carte. `cle` = l'identifiant du site, `lieu` = le même.
	FABRIQUER,   ## N objets sortis de l'atelier. `cle` = l'objet fabriqué, vide = n'importe lequel.
	NIVEAU,      ## Atteindre le niveau N (le meilleur personnage de la guilde). `quantite` = N.
	TENIR,       ## Tenir N jours à partir de l'acceptation (le nombre d'aubes franchies).
	COMMERCE,    ## Vendre pour N pièces d'or (le total des ventes). `quantite` = les pièces.
}

## Où en est une quête (voir FicheQuete et `Quetes`) : ce que la PARTIE retient d'une quête, la même
## chose pour toutes les équipes de la partie.
##
## CETTE VALEUR PART DANS LA SAUVEGARDE, comme un entier : une valeur nouvelle s'ajoute À LA FIN.
## Il n'y a pas de valeur pour « jamais touchée » : l'ABSENCE de la quête dans l'état de la partie le
## dit, et `Quetes.JAMAIS_VUE` le nomme pour les écrans.
enum EtatQuete { ACCEPTEE, TERMINEE, ECHOUEE }


## Le préfixe et le suffixe d'un objet : le TYPE dit de quel côté du nom le mot se pose —
## « Flamboyante Épée longue » / « Épée longue de la Furie » — et c'est la seule chose qu'il décide
## (voir `FicheAffixe` et `Affixes`).
enum TypeAffixe { PREFIXE, SUFFIXE }


## L'échelle des affixes est celle du jeu : un affixe se range sur `GameConstants.Rarete`, la même que
## les effets, les armes et les protections.
##
## C'est l'ordre CROISSANT de `Rarete` qui permet à un butin de savoir quels affixes il a le droit de
## poser (voir `Affixes.enrichir`, qui reçoit un PLAFOND). « AUCUN » n'y est jamais un plafond
## raisonnable (il ne se compare pas) : c'est à l'appelant de dire lequel.


## La forme de la zone d'un pouvoir : les quatre formes de D&D 4e, puis CONE, EXPLOSION et LINE.
##   • SINGLE — une seule créature, celle qu'on vise : la forme de tout l'existant, et le défaut ;
##   • BLAST — un carré posé CONTRE le lanceur et s'étendant vers la case visée (« close blast 3 ») ;
##   • BURST — un carré CENTRÉ sur la case visée (« area burst 2 » : deux cases dans CHAQUE direction,
##     donc 5 × 5) ; `FicheCapacite.largeur_de_zone` en fait un RECTANGLE centré (la hauteur reste 2 × taille + 1,
##     la largeur est le nombre total de cases) ;
##   • WALL — une LIGNE de cases, tracée du lanceur vers la case visée ; `largeur_de_zone` l'épaissit ;
##   • CONE — un cône qui PART de soi, 8 directions, largeur = distance : n'utilise JAMAIS range_squares ;
##   • EXPLOSION — un rayon posé sur la case visée : le carré du burst, mais les coins abattus ;
##   • LINE — une ligne qui PART de soi, 8 directions : n'utilise jamais range_squares ; `largeur_de_zone` l'épaissit.
##
## Deux nombres différents : la PORTÉE de lancement est `FicheCapacite.range_squares`, le CÔTÉ de la forme
## est `FicheCapacite.taille_de_zone` (0 = « je ne dis rien », la forme retombe sur SINGLE). Les valeurs
## s'ajoutent À LA FIN : l'ordre déjà écrit est celui des données.
enum FormeDeZone { SINGLE, BLAST, BURST, WALL, CONE, EXPLOSION, LINE }


## Ce qu'un pouvoir demande à faire, une fois qu'on sait À QUI il s'adresse : la règle est
## `ReglesCombat.genre_de_pouvoir`, la seule.
##   • AUCUN — ce pouvoir ne prend pas cette cible par le chemin d'un coup : rien à lancer ici ;
##   • COUP_HOSTILE — un pouvoir du classeur qui vise un ennemi passe par une ATTAQUE (jet de touche,
##     dégâts, absorption), comme une arme ;
##   • EFFET_DU_CLASSEUR — un pouvoir du classeur dont la valeur n'est PAS un coup sur les points de vie :
##     elle devient un EFFET (soin, renfort, affaiblissement, réserve vidée), au chemin commun à tous
##     les effets du jeu ;
##   • JET_DE_TOUCHE — une capacité d20 qui DEMANDE un jet d'attaque (voir FicheCapacite.is_spell_attack,
##     et FicheCapacite.utilise_l_arme pour un coup porté avec l'arme en main).
## AUCUN est la réponse par défaut de l'interface : un système qui ne dit rien ne fait rien.
enum GenreDePouvoir { AUCUN, COUP_HOSTILE, EFFET_DU_CLASSEUR, JET_DE_TOUCHE }


## Une source de cette catégorie perce-t-elle cette protection ? C'est LA RÈGLE, écrite une seule fois :
## `FicheEntite.get_resistance_totale` et `FicheEntite.est_immunise_au_type_de_degats` la lisent.
##
## IL FAUT UNE CATÉGORIE DES DEUX CÔTÉS : « AUCUN » — le défaut d'une source comme d'une protection — ne
## perce rien et n'est jamais percé. Sinon la plus haute l'emporte : une source DIVINE perce une
## résistance COMMUNE, l'inverse non.
static func rarete_perce(categorie_de_la_source: Rarete, categorie_de_la_protection: Rarete) -> bool:
	if categorie_de_la_source == Rarete.AUCUN or categorie_de_la_protection == Rarete.AUCUN:
		return false
	return int(categorie_de_la_source) > int(categorie_de_la_protection)


## Une source de cette matière perce-t-elle cette protection ? C'est la règle du SECOND AXE.
##
## Ce n'est pas une échelle comme `Rarete` : LES MATIÈRES NE SE COMPARENT PAS, ELLES SE RECONNAISSENT. Une
## lame d'argent perce une protection qui nomme l'argent, et rien de plus — la règle est donc une ÉGALITÉ,
## là où `rarete_perce` est une supériorité. « AUCUNE » (le défaut d'une source comme d'une protection) ne
## perce rien et n'est jamais percée.
static func matiere_perce(matiere_de_la_source: Matiere, matiere_qui_perce: Matiere) -> bool:
	if matiere_de_la_source == Matiere.AUCUNE or matiere_qui_perce == Matiere.AUCUNE:
		return false
	return matiere_de_la_source == matiere_qui_perce


## Une protection est-elle percée par ce qui frappe ? La question du combat, sur les deux axes à la fois.
## Chaque axe que la protection NOMME est une condition à remplir :
##   • `categorie_de_la_protection` = COMMUN ⇒ il faut une source d'une catégorie STRICTEMENT supérieure
##     (`rarete_perce`) ;
##   • `matiere_qui_perce` = ARGENT ⇒ il faut une source de cette matière-là (`matiere_perce`) ;
##   • les DEUX annoncés ⇒ LES DEUX À LA FOIS ; rien d'annoncé (AUCUN et AUCUNE) ⇒ la protection n'est
##     PERCÉE par personne.
## C'est la seule fonction que lisent les juges (immunité et résistance, voir FicheEntite).
static func protection_percee(
	categorie_de_la_source: Rarete,
	matiere_de_la_source: Matiere,
	categorie_de_la_protection: Rarete,
	matiere_qui_perce: Matiere
) -> bool:
	var par_la_rarete := categorie_de_la_protection != Rarete.AUCUN
	var par_la_matiere := matiere_qui_perce != Matiere.AUCUNE
	if not par_la_rarete and not par_la_matiere:
		return false
	if par_la_rarete and not rarete_perce(categorie_de_la_source, categorie_de_la_protection):
		return false
	if par_la_matiere and not matiere_perce(matiere_de_la_source, matiere_qui_perce):
		return false
	return true


## Le nom d'une matière, tel qu'on l'écrirait dans un écran ou un journal : le mot vit ICI et nulle part
## ailleurs, et le défaut a un nom lui aussi.
static func get_nom_matiere(matiere: Matiere) -> String:
	match matiere:
		Matiere.ARGENT:
			return Traduction.texte("CONST_NOM_MATIERE_TEXT_ARGENT")
		Matiere.ADAMANTINE:
			return Traduction.texte("CONST_NOM_MATIERE_TEXT_ADAMANTINE")
		Matiere.AUCUNE:
			return Traduction.texte("COMMON_AUCUNE_TEXT")
	return Traduction.texte("COMMON_AUCUNE_TEXT")


## Le nom d'une rareté, tel qu'on l'écrirait dans un écran ou un journal. AUCUN a un nom lui aussi
## (« Aucune ») : un écran qui l'affiche n'a pas à traiter le défaut à part.
static func get_nom_rarete(rarete: Rarete) -> String:
	match rarete:
		Rarete.AUCUN:
			return Traduction.texte("COMMON_AUCUNE_TEXT")
		Rarete.MAGIQUE:
			return Traduction.texte("TYPE_DEGATS_MAGIQUE_TEXT")
		Rarete.RARE:
			return Traduction.texte("CONST_NOM_RARETE_TEXT_RARE")
		Rarete.EPIQUE:
			return Traduction.texte("CONST_NOM_RARETE_TEXT_EPIQUE")
		Rarete.MYTHIQUE:
			return Traduction.texte("CONST_NOM_RARETE_TEXT_MYTHIQUE")
		Rarete.LEGENDAIRE:
			return Traduction.texte("CONST_NOM_RARETE_TEXT_LEGENDAIRE")
		Rarete.ARTEFACT:
			return Traduction.texte("CONST_NOM_RARETE_TEXT_ARTEFACT")
		Rarete.DIVIN:
			return Traduction.texte("CONST_NOM_RARETE_TEXT_DIVIN")
	return Traduction.texte("CONST_NOM_RARETE_TEXT_COMMUN")


## La couleur d'une rareté (voir RARITY_COLORS, la seule table qui les porte). Le défaut « aucune »
## s'affiche en blanc : un appelant n'a jamais à traiter AUCUN à part.
static func get_couleur_rarete(rarete: Rarete) -> Color:
	return RARITY_COLORS.get(rarete, Color.WHITE)


## Les bornes du barème, en pixels du dossier PSIV (voir get_gabarit_pour_dimension).
const GABARIT_BORNE_PETITE := 50
const GABARIT_BORNE_MOYENNE := 70
const GABARIT_BORNE_GRANDE := 80
const GABARIT_BORNE_ENORME := 100

## Les sprites de monstres du projet sont les versions MODERNISÉES, dessinées à l'échelle ×3 des
## fichiers d'origine (PSIV, Wizardry). Toute dimension LUE DANS UNE IMAGE doit être divisée par ce
## facteur avant d'être passée au barème : c'est ce que fait l'import du classeur.
const FACTEUR_MODERNISATION := 3


## Le nom d'un gabarit, tel qu'on l'écrit dans les écrans.
static func get_nom_gabarit(gabarit: Gabarit) -> String:
	match gabarit:
		Gabarit.TRES_PETITE:
			return Traduction.texte("CONST_NOM_GABARIT_TEXT_TRES_PETITE")
		Gabarit.PETITE:
			return Traduction.texte("CONST_NOM_GABARIT_TEXT_PETITE")
		Gabarit.GRANDE:
			return Traduction.texte("CONST_NOM_GABARIT_TEXT_GRANDE")
		Gabarit.ENORME:
			return Traduction.texte("CONST_NOM_GABARIT_TEXT_ENORME")
		Gabarit.GIGANTESQUE:
			return Traduction.texte("CONST_NOM_GABARIT_TEXT_GIGANTESQUE")
	return Traduction.texte("CONST_NOM_GABARIT_TEXT_MOYENNE")


## Le gabarit que mérite une créature d'après la PLUS GRANDE des deux dimensions de son image, en
## pixels du dossier PSIV (voir l'énuméré ci-dessus). Une image MODERNISÉE (les ×3 de Assets/generated)
## doit d'abord être ramenée à l'échelle PSIV : on divise la dimension par trois.
static func get_gabarit_pour_dimension(dimension_pixels: int) -> Gabarit:
	if dimension_pixels > GABARIT_BORNE_ENORME:
		return Gabarit.GIGANTESQUE
	if dimension_pixels > GABARIT_BORNE_GRANDE:
		return Gabarit.ENORME
	if dimension_pixels > GABARIT_BORNE_MOYENNE:
		return Gabarit.GRANDE
	if dimension_pixels > GABARIT_BORNE_PETITE:
		return Gabarit.MOYENNE
	return Gabarit.PETITE

const NOMS_CLASSES: Dictionary = {
	Classes.GUERRIER: "CLASSE_GUERRIER_TEXT",
	Classes.VOLEUR: "CLASSE_VOLEUR_TEXT",
	Classes.MAGE: "CLASSE_MAGE_TEXT",
	Classes.CLERC: "CLASSE_CLERC_TEXT",
	Classes.BARBARE: "CLASSE_BARBARE_TEXT",
	Classes.PALADIN: "CLASSE_PALADIN_TEXT",
	Classes.RODEUR: "CLASSE_RODEUR_TEXT",
	Classes.BARDE: "CLASSE_BARDE_TEXT",
	Classes.SAMURAI: "CLASSE_SAMURAI_TEXT",
	Classes.NINJA: "CLASSE_NINJA_TEXT",
	Classes.BISHOP: "CLASSE_BISHOP_TEXT",
	Classes.MOINE: "CLASSE_MOINE_TEXT",
	Classes.DRUIDE: "CLASSE_DRUIDE_TEXT",
	Classes.SORCIER: "CLASSE_SORCIER_TEXT",
	## --- Les classes du d100 (feuille « XP table » de CampaignPS4) ---
	Classes.CHAZ: "CLASSE_CHAZ_TEXT",
	Classes.ALYS: "CLASSE_ALYS_TEXT",
	Classes.RIKA: "CLASSE_RIKA_TEXT",
	Classes.GRYZ: "CLASSE_GRYZ_TEXT",
	Classes.RUNE: "CLASSE_RUNE_TEXT",
	Classes.RAJA: "CLASSE_RAJA_TEXT",
	Classes.HAHN: "CLASSE_HAHN_TEXT",
	Classes.KYRA: "CLASSE_KYRA_TEXT",
	Classes.WREN: "CLASSE_WREN_TEXT",
	Classes.DEMI: "CLASSE_DEMI_TEXT",
	Classes.MINION: "CLASSE_MINION_TEXT",
	Classes.ELITE: "CLASSE_ELITE_TEXT",
	Classes.CHAMPION: "CLASSE_CHAMPION_TEXT",
	Classes.CASTER: "CLASSE_CASTER_TEXT",
	Classes.BOSS: "CLASSE_BOSS_TEXT",
	Classes.MONSTRE: "CLASSE_MONSTRE_TEXT",
	## --- Les trois monstres du d20, un par édition (voir EditionD20) ---
	## Ils ne se proposent jamais au joueur (`CLASSES_INDISPONIBLES`), mais portent un nom lisible :
	## c'est celui qu'affichent le bestiaire, la fiche et le journal.
	Classes.ALL: "CLASSE_ALL_TEXT"
}

const NOMS_RACES: Dictionary = {
	Races.HUMAIN: "RACE_HUMAIN_TEXT",
	Races.NAIN: "RACE_NAIN_TEXT",
	Races.ELFE: "RACE_ELFE_TEXT",
	Races.HALFELIN: "RACE_HALFELIN_TEXT",
	Races.MONSTRE: "CLASSE_MONSTRE_TEXT",
	Races.ALL: "RACE_ALL_TEXT",
	# Les quatre races du d100 : leurs définitions sont écrites à la main dans
	# Resources/Races/d100_ps4. Sans nom ICI, une fiche d'hero afficherait « Inconnue ».
	Races.NUMAN: "RACE_NUMAN_TEXT",
	Races.PARMANIAN: "RACE_PARMANIAN_TEXT",
	Races.MOTAVIAN: "RACE_MOTAVIAN_TEXT",
	Races.DEZOLISIAN: "RACE_DEZOLISIAN_TEXT",
	Races.CYBORG: "RACE_CYBORG_TEXT"
}

const NOMS_ALIGNEMENTS: Dictionary = {
	Alignements.NONE: "COMMON_AUCUN_TEXT",
	Alignements.GOOD: "ALIGNEMENT_GOOD_TEXT",
	Alignements.NEUTRAL: "ALIGNEMENT_NEUTRAL_TEXT",
	Alignements.EVIL: "ALIGNEMENT_EVIL_TEXT",
	Alignements.ALL: "COMMON_TOUS_TEXT"
}

const NOMS_PROPRIETES_ARME: Dictionary = {
	ProprieteArme.VERSATILE: "PROPRIETE_ARME_VERSATILE_TEXT",
	ProprieteArme.FINESSE: "PROPRIETE_ARME_FINESSE_TEXT",
	ProprieteArme.LEGERE: "COMMON_LEGERE_TEXT",
	ProprieteArme.DISTANCE: "PROPRIETE_ARME_DISTANCE_TEXT"
}

const NOMS_TYPES_ITEM: Dictionary = {
	TypeItem.ARME: "TYPE_ITEM_ARME_TEXT",
	TypeItem.ARMURE: "TYPE_ITEM_ARMURE_TEXT",
	TypeItem.BOUCLIER: "TYPE_ITEM_BOUCLIER_TEXT",
	TypeItem.ACCESSOIRE: "TYPE_ITEM_ACCESSOIRE_TEXT",
	TypeItem.CONSOMMABLE: "TYPE_ITEM_CONSOMMABLE_TEXT",
	TypeItem.OBJET_QUETE: "TYPE_ITEM_OBJET_QUETE_TEXT",
	TypeItem.MISC: "COMMON_DIVERS_TEXT",
	TypeItem.TRESOR: "TYPE_ITEM_TRESOR_TEXT",
	# Ces deux-là ne sont JAMAIS le type d'un objet : ce sont les deux réponses possibles d'une
	# boutique à la question « qu'est-ce que tu rachètes ? » (voir FicheBoutique.types_achetes).
	TypeItem.AUCUN: "COMMON_AUCUN_TEXT",
	TypeItem.TOUS: "COMMON_TOUS_TEXT"
}

## Abréviations utilisées dans le journal de combat (ex: "FOR +3")
const ABREVIATIONS_CARACTERISTIQUES: Dictionary = {
	Abilities.STRENGTH: "FOR",
	Abilities.DEXTERITY: "DEX",
	Abilities.CONSTITUTION: "CON",
	Abilities.INTELLIGENCE: "INT",
	Abilities.WISDOM: "SAG",
	Abilities.AGILITY: "AGI",
	Abilities.MENTAL: "MEN"
}

const NOMS_TYPES_DEGATS: Dictionary = {
	TypeDegats.TRANCHANT: "TYPE_DEGATS_TRANCHANT_TEXT",
	TypeDegats.PERFORANT: "TYPE_DEGATS_PERFORANT_TEXT",
	TypeDegats.CONTONDANT: "TYPE_DEGATS_CONTONDANT_TEXT",
	TypeDegats.FEU: "TYPE_DEGATS_FEU_TEXT",
	TypeDegats.FROID: "TYPE_DEGATS_FROID_TEXT",
	TypeDegats.ACIDE: "TYPE_DEGATS_ACIDE_TEXT",
	TypeDegats.ELECTRICITE: "TYPE_DEGATS_ELECTRICITE_TEXT",
	TypeDegats.FORCE: "CARACTERISTIQUE_FORCE_TEXT",
	TypeDegats.MAGIQUE: "TYPE_DEGATS_MAGIQUE_TEXT",
	TypeDegats.SACRE: "TYPE_DEGATS_SACRE_TEXT",
	## --- Les types propres au d100 (voir TYPES_DEGATS_SYSTEME_D100) ---
	TypeDegats.PHYSIQUE: "TYPE_DEGATS_PHYSIQUE_TEXT",
	TypeDegats.ENERGIE: "TYPE_DEGATS_ENERGIE_TEXT",
	TypeDegats.EAU: "TYPE_DEGATS_EAU_TEXT",
	TypeDegats.TERRE: "TYPE_DEGATS_TERRE_TEXT",
	TypeDegats.AIR: "TYPE_DEGATS_AIR_TEXT",
	TypeDegats.GRAVITE: "TYPE_DEGATS_GRAVITE_TEXT",
	TypeDegats.LUMIERE: "TYPE_DEGATS_LUMIERE_TEXT",
	TypeDegats.PSYCHIQUE: "TYPE_DEGATS_PSYCHIQUE_TEXT",
	## Le sonique : le « thunder » de D&D 5e.
	TypeDegats.SONIQUE: "TYPE_DEGATS_SONIQUE_TEXT",
	TypeDegats.BIO: "TYPE_DEGATS_BIO_TEXT",
	TypeDegats.MECHANIQUE: "TYPE_DEGATS_MECHANIQUE_TEXT",
	TypeDegats.MORT_VIVANT: "TYPE_DEGATS_MORT_VIVANT_TEXT",
	TypeDegats.DESTRUCTION: "TYPE_DEGATS_DESTRUCTION_TEXT",
	TypeDegats.AUCUN: "COMMON_AUCUN_TEXT",
	TypeDegats.ARME: "TYPE_ITEM_ARME_TEXT",
	TypeDegats.NECROTIQUE: "TYPE_DEGATS_NECROTIQUE_TEXT",
	TypeDegats.SOIN: "TYPE_DEGATS_SOIN_TEXT",
	TypeDegats.POISON: "TYPE_DEGATS_POISON_TEXT"
}

const NOMS_SLOTS: Dictionary = {
	SlotType.MAIN_D: "SLOT_MAIN_D_TEXT",
	SlotType.MAIN_G: "SLOT_MAIN_G_TEXT",
	SlotType.DEUX_MAINS: "SLOT_DEUX_MAINS_TEXT",
	SlotType.TORSE: "SLOT_TORSE_TEXT",
	SlotType.TETE: "SLOT_TETE_TEXT",
	SlotType.EPAULES: "SLOT_EPAULES_TEXT",
	SlotType.BRAS: "SLOT_BRAS_TEXT",
	SlotType.MAINS: "SLOT_MAINS_TEXT",
	SlotType.TAILLE: "SLOT_TAILLE_TEXT",
	SlotType.JAMBES: "SLOT_JAMBES_TEXT",
	SlotType.PIEDS: "SLOT_PIEDS_TEXT",
	SlotType.ANNEAU_G: "SLOT_ANNEAU_G_TEXT",
	SlotType.ANNEAU_D: "SLOT_ANNEAU_D_TEXT",
	SlotType.AMULETTE: "SLOT_AMULETTE_TEXT"
}

## Les slots NOMMÉS, avec leur RANG (« Main droite:1 ») : ce qu'il faut pour le menu des clés d'un
## équipement. Une clé entière a besoin des deux : `NOMS_SLOTS` donne le NOM, la clé de cette table
## donne le rang, et c'est ce que `MenusDeLInspecteur` attend d'un mot qui ne tombe pas à sa place
## dans sa liste. `NOMS_SLOTS.values()` ne suffit pas : les slots commencent à 1 (AUCUN n'en est un) et
## l'ordre d'écriture de la table est celui du corps, pas celui des valeurs.
static func get_noms_des_slots() -> Array[String]:
	var noms: Array[String] = []
	for slot: int in NOMS_SLOTS:
		noms.append("%s:%d" % [Traduction.texte(str(NOMS_SLOTS[slot])), slot])
	return noms

# Fonctions pratiques pour récupérer le nom en toute sécurité
## Les classes d'un groupe. Pour un groupe SIMPLE, c'est la liste écrite dans GROUPES_DE_CLASSES. Pour
## un groupe CROISÉ (MARTIAL_ARCANE…), c'est la RÉUNION des deux groupes qu'il croise, sans doublon
## (le Paladin, martial ET divin, ne s'y compte qu'une fois). Une liste ÉCRITE dans
## GROUPES_DE_CLASSES a toujours la main sur le croisement.
static func get_classes_du_groupe(groupe: GroupeRestriction) -> Array:
	var ecrites: Array = GROUPES_DE_CLASSES.get(groupe, [] as Array)
	if not ecrites.is_empty():
		return ecrites
	var classes: Array = []
	for base in GROUPES_COMBINES.get(groupe, [] as Array):
		for classe in GROUPES_DE_CLASSES.get(base as GroupeRestriction, [] as Array):
			if not classes.has(classe):
				classes.append(classe)
	return classes


## Le groupe d'objet laisse-t-il passer cette classe ? ALL (le défaut) laisse passer tout le monde, et un
## groupe à la liste vide aussi : un groupe sans classe ne doit pas fermer un objet par accident.
static func groupe_autorise_classe(groupe: GroupeRestriction, classe: Classes) -> bool:
	if groupe == GroupeRestriction.ALL:
		return true
	var liste: Array = get_classes_du_groupe(groupe)
	return liste.is_empty() or liste.has(classe)


## Le NOM d'un groupe, pour les écrans et les info-bulles (même rôle que get_nom_classe).
static func get_nom_groupe(groupe: GroupeRestriction) -> String:
	match groupe:
		GroupeRestriction.ARCANE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_ARCANE")
		GroupeRestriction.DIVINE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_DIVINE")
		GroupeRestriction.MARTIAL:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MARTIAL")
		GroupeRestriction.EXPERT:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_EXPERT")
		GroupeRestriction.SIMPLE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_SIMPLE")
		GroupeRestriction.WAR:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_WAR")
		GroupeRestriction.LIGHT:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_LIGHT")
		GroupeRestriction.MEDIUM:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MEDIUM")
		GroupeRestriction.HEAVY:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_HEAVY")
		GroupeRestriction.MARTIAL_ARCANE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MARTIAL_ARCANE")
		GroupeRestriction.MARTIAL_DIVINE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MARTIAL_DIVINE")
		GroupeRestriction.MARTIAL_EXPERT:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MARTIAL_EXPERT")
		GroupeRestriction.EXPERT_ARCANE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_EXPERT_ARCANE")
		GroupeRestriction.EXPERT_DIVINE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_EXPERT_DIVINE")
		GroupeRestriction.ARCANE_DIVINE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_ARCANE_DIVINE")
		GroupeRestriction.MARTIAL_ARCANE_EXPERT:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MARTIAL_ARCANE_EXPERT")
		GroupeRestriction.MARTIAL_ARCANE_DIVINE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MARTIAL_ARCANE_DIVINE")
		GroupeRestriction.MARTIAL_EXPERT_DIVINE:
			return Traduction.texte("CONST_NOM_GROUPE_TEXT_MARTIAL_EXPERT_DIVINE")
	return Traduction.texte("CLASSE_ALL_TEXT")


static func get_nom_classe(id_classe: Classes) -> String:
	# Aucun écran ne doit appeler cette table : le NOM D'UNE CLASSE VIENT DE SA RESSOURCE
	# (DefinitionsPersonnage.nom_de_classe(id_classe)), qui la lit et SIGNALE proprement celle qui manque.
	# Ce qui reste ici n'est qu'un repli : les FABRIQUES du code (DefinitionsPersonnage._fabriquer_*) et
	# l'outil qui écrit les ressources (Outils/), et le bestiaire pour les monstres, qui n'ont pas de
	# ressource — ce repli-là est normal et ne se signale pas.
	return Traduction.texte(NOMS_CLASSES.get(id_classe, "COMMON_INCONNU_TEXT"))
static func get_nom_race(id_race: Races) -> String:
	# Même règle : voir get_nom_classe ci-dessus, et DefinitionsPersonnage.nom_de_race.
	return Traduction.texte(NOMS_RACES.get(id_race, "COMMON_INCONNUE_TEXT"))


## L'abréviation d'une classe — TROIS LETTRES, pour les tableaux d'écran où la place est comptée
## (« Gue N1 »).
##
## Ce n'est qu'un DÉFAUT : une `DefinitionClasse` qui écrit son propre `abrege` gagne (voir
## DefinitionClasse.get_abrege). Une classe ABSENTE de cette table ne reste pas muette : on prend les
## trois premières lettres de son nom (voir get_abrege_classe).
const ABREGES_CLASSES: Dictionary = {
	## --- Les classes du d20 ---
	Classes.GUERRIER: "Gue",
	Classes.VOLEUR: "Vol",
	Classes.MAGE: "Mag",
	Classes.CLERC: "Cle",
	Classes.BARBARE: "Bar",
	Classes.PALADIN: "Pal",
	Classes.RODEUR: "Rod",
	Classes.BARDE: "Brd",
	Classes.SAMURAI: "Sam",
	Classes.NINJA: "Nin",
	Classes.BISHOP: "Bis",
	Classes.MOINE: "Moi",
	Classes.DRUIDE: "Dru",
	Classes.SORCIER: "Sor",
	Classes.MONSTRE: "Mns",
	## Le passe-partout (ALL / MONSTRE passent partout) : il n'est pas une classe, il les accepte.
	Classes.ALL: "Tou",
	## --- Les classes du d100 (les dix héros du classeur, puis ses archétypes) ---
	Classes.CHAZ: "Chz",
	Classes.ALYS: "Aly",
	Classes.RIKA: "Rik",
	Classes.GRYZ: "Gry",
	Classes.RUNE: "Run",
	Classes.RAJA: "Raj",
	Classes.HAHN: "Hah",
	Classes.KYRA: "Kyr",
	Classes.WREN: "Wre",
	Classes.DEMI: "Dem",
	Classes.MINION: "Min",
	Classes.ELITE: "Eli",
	Classes.CHAMPION: "Cha",
	Classes.CASTER: "Cas",
	Classes.BOSS: "Bos",
	## --- Les autres possibilités du d20 ---
	Classes.PSION: "Psi",
	Classes.ALCHIMISTE: "Alc",
	Classes.INGENIEUR: "Ing",
	## --- Les monstres d'édition (la classe qui porte leur progression) ---
}


## L'abréviation d'une classe : celle de la table ci-dessus, sinon les trois premières lettres de son
## nom. Jamais vide pour une classe qui a un nom.
static func get_abrege_classe(id_classe: Classes) -> String:
	if ABREGES_CLASSES.has(id_classe):
		return str(ABREGES_CLASSES[id_classe])
	var nom := get_nom_classe(id_classe)
	return nom.substr(0, 3)

static func get_nom_slot(id_slot: SlotType) -> String:
	return Traduction.texte(NOMS_SLOTS.get(id_slot, "COMMON_AUCUN_TEXT"))

static func get_nom_alignement(id_alignement: Alignements) -> String:
	return Traduction.texte(NOMS_ALIGNEMENTS.get(id_alignement, "COMMON_AUCUN_TEXT"))

static func get_nom_propriete(propriete: ProprieteArme) -> String:
	return Traduction.texte(NOMS_PROPRIETES_ARME.get(propriete, "COMMON_INCONNUE_TEXT"))


## Le système que dit un chemin de fichier : « d100 » ou « d20 » quelque part dans son dossier.
## Seul le DOSSIER parle, jamais le nom du fichier (`d20_custom/d100_robin.tres` reste un d20), et
## « d100 » est testé avant « d20 ».
##
## Rend -1 quand le chemin ne dit rien : c'est à l'appelant de décider.
static func systeme_du_chemin(chemin: String) -> int:
	var dossier := chemin.get_base_dir()
	if dossier.contains("d100"):
		return int(SystemeRegles.D100)
	if dossier.contains("d20"):
		return int(SystemeRegles.D20)
	return -1


## Tous les `.tres` d'un dossier, SOUS-DOSSIERS COMPRIS : c'est ainsi qu'un catalogue se lit sans liste
## à tenir à jour. L'ordre est celui du disque, les appelants trient.
##
## La lecture passe par `FileUtils.get_files_in_dir`, indispensable à l'export : dans un build, Godot
## range `guerrier_classe.tres.remap` et met le contenu binaire dans `.godot/exported/`, si bien qu'un
## filtre sur « finit par .tres » ne trouve plus rien.
static func fichiers_de(dossier: String) -> PackedStringArray:
	var trouves := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dossier):
		return trouves
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		trouves.append(chemin)
	for sous_dossier in DirAccess.get_directories_at(dossier):
		trouves.append_array(fichiers_de("%s/%s" % [dossier, sous_dossier]))
	return trouves


## Le NOM d'un COÛT de capacité, pour les listes qui font CHOISIR un coût (l'atelier de l'arène).
## C'est le vocabulaire de FicheEntite.get_cout_texte, sans la valeur ni la surcharge du porteur :
## celles-là n'existent qu'une fois la capacité posée sur une fiche.
static func get_nom_cout(cout: AbilityCost) -> String:
	match cout:
		AbilityCost.MP:
			return Traduction.texte("CONST_NOM_COUT_TEXT_MP")
		AbilityCost.SP:
			return get_nom_reserve_sp()
		AbilityCost.SLOT:
			return Traduction.texte("CONST_NOM_COUT_TEXT_SLOT")
		AbilityCost.ATWILL:
			return Traduction.texte("CONST_NOM_COUT_TEXT_ATWILL")
		AbilityCost.ENCOUNTER:
			return Traduction.texte("CONST_NOM_COUT_TEXT_ENCOUNTER")
		AbilityCost.RECHARGE:
			return Traduction.texte("CONST_NOM_COUT_TEXT_RECHARGE")
		AbilityCost.DAILY:
			return Traduction.texte("CONST_NOM_COUT_TEXT_DAILY")
		_:
			return Traduction.texte("CONST_NOM_COUT_TEXT_DEFAUT")


## ==============================================================================
## LES COMPÉTENCES (voir le catalogue COMPETENCES, plus haut)
## ==============================================================================

## L'identifiant qui PORTE la progression d'une compétence : « desamorcage » est le même savoir que
## « crochetage ». Un nom hors catalogue revient tel quel.
static func competence_principale(id_competence: String) -> String:
	return Competences.competence_principale(id_competence)


## Les identifiants de compétence, dans l'ordre du catalogue : l'identifiant PRINCIPAL de chaque entrée,
## celui qui porte la progression (« desamorcage » est le même savoir que « crochetage », voir
## `competence_principale`). C'est ce qu'un menu doit proposer, et rien d'autre : ce sont les mots que
## les fiches de CLASSE écrivent dans `competences_de_classe`.
static func get_ids_des_competences() -> Array[String]:
	return Competences.get_ids()


## Ce que sert une compétence, tel que le catalogue le dit — le texte des info-bulles. Vide si
## l'identifiant est inconnu. La CARACTÉRISTIQUE se lit avec `get_stat_caracteristique_competence`.
static func get_utilisation_competence(id_competence: String) -> String:
	return Competences.get_usages(id_competence)


## Le nom LISIBLE d'une compétence : « Crochetage / Désamorçage », « Personnalité »…
static func get_nom_competence(id_competence: String) -> String:
	return Competences.get_nom(id_competence)


## Le nom AFFICHÉ d'une catégorie de capacité (« Don », « Sort », « Compétence », « Aptitude ») : la donnée
## garde son mot d'origine pour les recherches, l'écran lit celui de la langue.
static func get_nom_categorie_capacite(categorie: String) -> String:
	match categorie:
		"Don":
			return Traduction.texte("COMMON_DON_TEXT")
		"Sort":
			return Traduction.texte("COMMON_SORT_TEXT")
		"Compétence":
			return Traduction.texte("COMMON_COMPETENCE_TEXT")
		"Aptitude":
			return Traduction.texte("COMMON_APTITUDE_TEXT")
		_:
			return Traduction.texte(categorie)


## Le NOM DE STATISTIQUE qui porte une compétence : c'est avec lui qu'on demande le modificateur
## (FicheEntite.get_modificateur). On stocke un nom et non un `Abilities` parce que « Chance » — le CHA
## des livres — n'a pas d'entrée dans cet énuméré.
##
## Les compétences qui se jouent sur la DEXTÉRITÉ (acrobaties, discrétion, crochetage/désamorçage) sont
## celles dont la pénalité d'armure se retranche. La question se pose au CATALOGUE, jamais sur une liste
## écrite à la main : c'est la caractéristique de la compétence qui répond (voir COMPETENCES).
const STAT_DE_DEXTERITE: String = "dexterite"


## Cette compétence se joue-t-elle sur la Dextérité ? C'est la question que pose la pénalité d'armure.
static func competence_utilise_la_dexterite(competence: String) -> bool:
	return Competences.utilise_la_dexterite(competence)


static func get_stat_caracteristique_competence(id_competence: String) -> String:
	return Competences.get_stat(id_competence)

## "FOR", "DEX"... Chaîne vide si la caractéristique n'a pas d'abréviation (NONE)
static func get_abrege_caracteristique(ability: Abilities) -> String:
	return ABREVIATIONS_CARACTERISTIQUES.get(ability, "")


## ==============================================================================
## LES DIX CARACTÉRISTIQUES DU MOTEUR
## ==============================================================================
## Le moteur porte un jeu COMPLET de dix caractéristiques : chaque fiche, de personnage comme de monstre,
## les a toutes, même si son système n'en lit que six. Ça évite de retoucher les sauvegardes le jour où
## le vocabulaire bouge, et ça permet à un objet de servir dans les deux systèmes.
##
## Une partie joue D20 ou D100 (voir SYSTEME_DE_REGLES), et c'est ce choix qui décide des
## caractéristiques affichées, tirées à la création et lues par les règles.

## Toutes les caractéristiques, dans l'ordre d'affichage. Les deux dernières sont des
## RÉSERVES : pas encore de nom dans les règles, mais la place est prise.
const CARACTERISTIQUES: Array[String] = [
	"force", "dexterite", "constitution", "intelligence", "sagesse", "chance",
	"agilite", "mental", "stat_9", "stat_10"
]

## Les caractéristiques sur lesquelles un jet de sauvegarde peut porter : les HUIT NOMMÉES, réunies des
## deux systèmes (les six du d20 et les six du d100, qui en partagent quatre).
## `FicheEntite.get_stat_totale` lit exactement ces mots-là, et c'est ce que le classeur écrivait en dur
## sur ses états (« DoSavingThrow(Con, 80) »).
##
## Les deux RÉSERVES (`stat_9`, `stat_10`) n'y sont pas : elles ne servent à aucun jet. C'est une
## PROPOSITION, pas une contrainte : `Statut.jet_stat` reste une chaîne à menu ouvert.
const CARACTERISTIQUES_DE_JET: Array[String] = [
	"force", "dexterite", "constitution", "intelligence", "sagesse", "chance", "agilite", "mental"
]

## Abréviation de chaque caractéristique, pour les colonnes et le journal ("FOR +3").
const ABREVIATIONS_STATS: Dictionary = {
	"force": "FOR",
	"dexterite": "DEX",
	"constitution": "CON",
	"intelligence": "INT",
	"sagesse": "SAG",
	"chance": "CHA",
	"agilite": "AGI",
	"mental": "MEN",
	"stat_9": "S9",
	"stat_10": "S10"
}

## Les sigles, par système : les mêmes caractéristiques écrites avec les sigles de son jeu — DEF
## (« Defense » du classeur, notre Constitution), SKL, SPD, MAG, RES. Le d100 écrit DEX/CON/AGI/INT/MEN
## pour ces mêmes clés.
##
## C'est de l'AFFICHAGE PUR (voir NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME) : les CLÉS du code ne changent
## pas — « constitution » reste `constitution` dans les fiches, les formules et les sauvegardes. Un
## système muet (ou -1) garde les sigles d'ABREVIATIONS_STATS.
const ABREVIATIONS_STATS_PAR_SYSTEME: Dictionary = {
	SystemeRegles.SRPG: {
		"force": "FOR",
		"constitution": "DEF",
		"agilite": "SPD",
		"dexterite": "SKL",
		"intelligence": "MAG",
		"mental": "RES",
		"chance": "LCK"
	},
}

## Nom affiché de chaque caractéristique.
const NOMS_CARACTERISTIQUES: Dictionary = {
	"force": "CARACTERISTIQUE_FORCE_TEXT",
	"dexterite": "CARACTERISTIQUE_DEXTERITE_TEXT",
	"constitution": "CARACTERISTIQUE_CONSTITUTION_TEXT",
	"intelligence": "CARACTERISTIQUE_INTELLIGENCE_TEXT",
	"sagesse": "CARACTERISTIQUE_SAGESSE_TEXT",
	"chance": "CARACTERISTIQUE_CHANCE_TEXT",
	"agilite": "CARACTERISTIQUE_AGILITE_TEXT",
	"mental": "CARACTERISTIQUE_MENTAL_TEXT",
	"stat_9": "CARACTERISTIQUE_STAT_9_TEXT",
	"stat_10": "CARACTERISTIQUE_STAT_10_TEXT"
}

## Les six caractéristiques du d20 (D&D / Wizardry) : celles qu'on affiche et qu'on fait tirer.
const STATS_SYSTEME_D20: Array[String] = [
	"force", "dexterite", "constitution", "intelligence", "sagesse", "chance"
]

## Les six du d100 (le moteur d'origine). La Sagesse y devient le MENTAL (défense magique) et la Chance
## y devient l'AGILITÉ (esquive et compétences) ; la DEXTERITE sert à toucher sur les attaques de base.
## FOR/CON/INT/MEN nourrissent les quatre statistiques dérivées.
const STATS_SYSTEME_D100: Array[String] = [
	"force", "constitution", "agilite", "dexterite", "intelligence", "mental"
]

## Les caractéristiques du SRPG (voir `SystemeRegles.SRPG`) : les six du d100 — le socle de ses formules,
## qu'il étend (`ReglesStrategiques extends ReglesD100`) — PLUS la Chance, dont ses règles se servent.
##
## L'ORDRE EST CELUI DE L'AFFICHAGE, que la création et la fiche suivent : « FOR, DEF, SKL, SPD, MAG, RES,
## LCK ». Le Skill vient donc AVANT le Speed, là où le d100 range l'Agilité avant la Dextérité.
const STATS_SYSTEME_SRPG: Array[String] = [
	"force", "constitution", "dexterite", "agilite", "intelligence", "mental", "chance"
]

## Les caractéristiques d'un système : ce qu'affiche la fiche, ce que tire la création.
## Un `match` explicite et non un ternaire : à trois systèmes, un système ajouté demain ne se glisse pas
## dans la branche du d20 sans qu'on le voie.
static func get_stats_du_systeme(systeme: SystemeRegles) -> Array[String]:
	match systeme:
		SystemeRegles.D100:
			return STATS_SYSTEME_D100
		SystemeRegles.SRPG:
			return STATS_SYSTEME_SRPG
		_:
			return STATS_SYSTEME_D20


## ==============================================================================
## QUAND ON A LE DROIT DE MONTER DE NIVEAU
## ==============================================================================
## Quand on a le droit de monter de niveau : ce n'est pas une règle du système mais le MODE DE MONTÉE de
## la partie (voir `ModeMontee` et ConfigurationPartie.mode_montee), le système ne fournissant qu'une
## VALEUR DE DÉPART (`get_mode_montee_par_defaut`).
## Ce qui décide ensuite est le mode : `FicheEntite.a_l_autorisation_de_monter` et
## `CreationPersonnage.entrainer` (le centre d'entraînement, seul chemin du mode ENTRAINEMENT).

## Le SIGLE d'une caractéristique pour un système : le sien s'il en déclare un, celui du moteur sinon. Un
## système muet (ou -1) ne change rien à l'affichage.
static func get_abrege_stat(cle: String, systeme: int = -1) -> String:
	var table: Dictionary = ABREVIATIONS_STATS_PAR_SYSTEME.get(systeme, {})
	if table.has(cle):
		return str(table[cle])
	var abrege: String = ABREVIATIONS_STATS.get(cle, cle)
	return abrege

static func get_nom_caracteristique(cle: String) -> String:
	var nom: String = NOMS_CARACTERISTIQUES.get(cle, cle)
	return Traduction.texte(nom)


## ==============================================================================
## LES QUATRE STATISTIQUES DÉRIVÉES DU d100
## ==============================================================================
## Le classeur d'origine ne fait pas attaquer avec la Force : chaque fiche porte quatre valeurs
## DÉRIVÉES, chacune partant d'une caractéristique et recevant les bonus de l'équipement (colonnes E-
## de Party data : Att 10 = For 8 + E-Att 2). Il n'y a PAS de classe d'armure dans ce système.
##
## Les règles y accèdent par leur NOM (`FicheEntite.get_stat_totale()`), et c'est ce que déclare chaque
## pouvoir du classeur : `HitAtt`, `HitDef`, `DamAtt`, `DamDef` désignent la statistique qui attaque et
## celle qui défend (ParametresD100.stat_attaque / stat_defense).
##
## « attaque » veut dire la même CHOSE dans les deux systèmes — ce qui touche — mais elle ne se calcule
## pas pareil : en d20 c'est la table de la classe (`bonus_attaque`), en d100 c'est la Force.
const STATS_DERIVEES_D100: Dictionary = {
	"attaque": "force",        ## Att : toucher physique
	"magie": "intelligence",   ## Mag : toucher magique
	"defense": "constitution", ## Def : encaisser le physique
	"mdf": "mental"            ## Mdf : encaisser le magique
}

## Les mêmes quatre dérivées, dites par chaque système : les deux nomment la même dérivée autrement,
## comme les caractéristiques (voir NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME).
##   • le d100, et le d20 qui n'a pas de dérivées à lui (les quatre sont celles du d100, voir plus haut) ;
##   • le SRPG : « Résistance » plutôt que « Défense magique », et « Defense » pour ce qui vient de la
##     Constitution.
##
## C'est de l'AFFICHAGE PUR : les CLÉS du code ne changent pas — « mdf » reste `mdf` dans les fiches, les
## formules et les sauvegardes.
const NOMS_STATS_DERIVEES_D100: Dictionary = {
	"attaque": "COMMON_ATTAQUE_TEXT",
	"magie": "STAT_DERIVEE_MAGIE_TEXT",
	"defense": "COMMON_DEFENSE_TEXT",
	"mdf": "STAT_DERIVEE_MDF_TEXT"
}

const NOMS_STATS_DERIVEES_SRPG: Dictionary = {
	"attaque": "COMMON_ATTAQUE_TEXT",
	"magie": "STAT_DERIVEE_SRPG_MAGIE_TEXT",
	"defense": "STAT_DERIVEE_SRPG_DEFENSE_TEXT",
	"mdf": "STAT_DERIVEE_SRPG_MDF_TEXT"
}

## Nom affiché d'une statistique dérivée DANS LE SYSTÈME DE LA PARTIE (« Rempart » en SRPG, « Défense
## magique » en d100), ou la clé elle-même quand on ne la connaît pas.
##
## L'APPELANT NE PASSE RIEN, comme pour `get_nom_defense` : c'est la partie qui décide, et un écran ne peut
## donc pas l'oublier. Un `match` explicite plutôt qu'un ternaire « d100 sinon d20 », pour qu'un système
## ajouté demain ne se glisse pas dans la branche du d20 (la leçon de `get_stats_du_systeme`).
static func get_nom_stat_derivee(cle: String) -> String:
	match GameState.systeme_de_regles:
		SystemeRegles.SRPG:
			return Traduction.texte(NOMS_STATS_DERIVEES_SRPG.get(cle, cle))
		_:
			## Le d100 a ses mots ; le d20 n'a aucune statistique dérivée à lui, il garde donc les mêmes
			## libellés qu'avant — et tout système qui ne se prononce pas retombe ici, jamais ailleurs.
			return Traduction.texte(NOMS_STATS_DERIVEES_D100.get(cle, cle))

## Les abrégés de ces mêmes quatre dérivées, chacun dans sa colonne, à côté des noms : changer une
## ligne d'ici suffit à modifier ce que montrent les écrans, pour un système seulement s'il le faut.
const ABREVIATIONS_STATS_DERIVEES_D100: Dictionary = {
	"attaque": "Att",
	"magie": "Mag",
	"defense": "Déf",
	"mdf": "Mdf"
}

const ABREVIATIONS_STATS_DERIVEES_SRPG: Dictionary = {
	"attaque": "ATT",
	"magie": "PUI",
	"defense": "PRT",
	"mdf": "RMP"
}

## L'abrégé d'une statistique dérivée DANS LE SYSTÈME DE LA PARTIE, ou la clé elle-même si on ne la connaît pas.
## Même lecture que `get_nom_stat_derivee` : c'est la partie qui décide, l'appelant ne passe donc rien.
static func get_abrege_stat_derivee(cle: String) -> String:
	match GameState.systeme_de_regles:
		SystemeRegles.SRPG:
			return ABREVIATIONS_STATS_DERIVEES_SRPG.get(cle, cle)
		_:
			return ABREVIATIONS_STATS_DERIVEES_D100.get(cle, cle)


## Le mot d'une statistique qui a jugé un coup de touche, tel qu'un joueur le lit : « Dextérité »,
## « Agilité », ou l'abrégé court d'une dérivée du classeur (« Att », « Déf », « Mag », « Mdf »).
##
## Deux vocabulaires : un pouvoir du classeur touche sur ce que ses colonnes déclarent — le plus souvent
## une DÉRIVÉE (« attaque », « defense »), dont l'abrégé est le mot juste — tandis qu'une attaque qui ne
## déclare rien (celle de TOUS LES PERSONNAGES, voir ReglesD100.parametres_de_l_attaque_de_base) touche
## sur des CARACTÉRISTIQUES : la Dextérité contre l'Agilité.
##
## Une clé VIDE ou « aucun » (le « Nul » du classeur) ne dit rien, et l'appelant garde alors ses mots de
## toujours (voir JournalDeCombat.chiffres_du_coup). Le d20 en bénéficie sans rien savoir : ses résultats
## ne portent aucune clé.
static func get_nom_de_la_stat_de_touche(cle: String) -> String:
	var propre := cle.strip_edges()
	if propre.is_empty() or propre == "aucun":
		return ""
	if STATS_DERIVEES_D100.has(propre):
		return get_abrege_stat_derivee(propre)
	return get_nom_caracteristique(propre)

## Les sigles des six valeurs de combat du SRPG : les deux moitiés des formules de toucher du système —
## PRE et ESQ pour l'arme, PWR et RFL pour un pouvoir, CRT et EVI pour le critique (voir
## `ReglesStrategiques`, qui les calcule ; la fiche ne fait que les écrire). Elles n'existent que dans ce
## jeu : une seule table suffit, sans connaître la partie en cours.
##
## C'est de l'AFFICHAGE PUR : les CLÉS sont les noms des RÈGLES (les fonctions de `ReglesStrategiques`)
## et ne changent jamais — seul le SIGLE écrit à l'écran se change ici.
const SIGLES_VALEURS_DE_COMBAT_SRPG: Dictionary = {
	"precision": "PRE",
	"esquive": "ESQ",
	"critique": "CRT",
	"evitement": "EVI",
	"puissance_magique": "FOC",
	"reflet_magique": "EGD"
}

## Le sigle affiché d'une valeur de combat du SRPG, ou la clé elle-même si on ne la connaît pas.
static func get_sigle_valeur_de_combat(cle: String) -> String:
	return SIGLES_VALEURS_DE_COMBAT_SRPG.get(cle, cle)


## Les abréviations des trois défenses de sauvegarde du d20 — « VIG », « REF », « VOL » — par leur nom
## de FICHE (`ReglesD20.DEFENSES_DE_SAUVEGARDE` : « vigueur », « reflexe », « volonte »).
##
## Elles sont ici parce que la fiche d'adversaire les affiche aussi, à côté de la CA, et qu'un fichier du
## MOTEUR ne peut pas lire une constante d'écran. L'ORDRE, lui, vient des RÈGLES : cette table ne fait
## que NOMMER ce que le moteur sauvegarde.
const ABREVIATIONS_DEFENSES_DE_SAUVEGARDE: Dictionary = {
	"vigueur": "VIG",
	"reflexe": "REF",
	"volonte": "VOL"
}

## L'abréviation d'une défense de sauvegarde, ou son nom de fiche si on ne la connaît pas.
static func get_abrege_defense_de_sauvegarde(cle: String) -> String:
	return ABREVIATIONS_DEFENSES_DE_SAUVEGARDE.get(cle, cle)

## La caractéristique d'où part une dérivée ("force" pour « attaque »). Vide si inconnue.
static func get_source_stat_derivee(cle: String) -> String:
	return STATS_DERIVEES_D100.get(cle, "")

static func get_nom_type_degats(type_degats: TypeDegats) -> String:
	return Traduction.texte(NOMS_TYPES_DEGATS.get(type_degats, "COMMON_INCONNU_TEXT"))

static func get_nom_type_item(type_item: TypeItem) -> String:
	return Traduction.texte(NOMS_TYPES_ITEM.get(type_item, "COMMON_DIVERS_TEXT"))


## Nom lisible de ce qu'une capacité ou un état vise (EffectTarget) : sert aux résumés affichés
## (« défense +1 »). Une seule table pour tout le jeu, sinon chaque écran invente son vocabulaire.
static func get_nom_cible_effet(cible: EffectTarget) -> String:
	match cible:
		EffectTarget.HP: return Traduction.texte("COMMON_PV_TEXT")
		EffectTarget.PV_TEMPORAIRES: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_PV_TEMPORAIRES")
		EffectTarget.MP: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_MANA")
		EffectTarget.SP: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_STAMINA")
		EffectTarget.MR: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_RESISTANCE_MAGIE")
		EffectTarget.SR: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_RESISTANCE_SORTS")
		# La résistance aux états, en toutes lettres : c'est un POURCENTAGE et son résumé (« résistance
		# aux états +50 ») doit se lire sans abréviation. Elle ne se confond ni avec la RM (les sorts
		# qui frappent) ni avec SR (le d20).
		EffectTarget.STATUTS_RESISTANCE: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_RESISTANCE_ETATS")
		# La vitesse du plateau tactique, en cases par round (« vitesse en cases +2 ») : c'est un effet
		# d'état qui l'allonge (voir « Hâte »).
		EffectTarget.VITESSE_CASES: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_VITESSE_CASES")
		# La résistance AU TYPE DE L'EFFET : elle se lit avec son type de dégâts, comme l'absorption.
		EffectTarget.RESISTANCE: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_10")
		# La résistance AU TYPE DE L'EFFET : elle se lit avec son type de dégâts, comme l'absorption.
		EffectTarget.RESISTANCE: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_10")
		# Ces trois-là SUIVENT LE SYSTÈME : les noms viennent de get_nom_attaque / get_nom_defense, les
		# MÊMES que partout ailleurs.
		EffectTarget.AC: return get_nom_defense()
		EffectTarget.DR: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_RESISTANCE_PHYSIQUE")
		EffectTarget.ER: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_RESISTANCE_ELEMENTAI")
		EffectTarget.ABSORPTION: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_ABSORPTION")
		EffectTarget.ALL_STATS: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_CARACTERISTIQUES")
		EffectTarget.TOUS_JETS: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_JETS")
		# La PÉNALITÉ DE LA MAIN SECONDAIRE : un MALUS, et son résumé doit se lire comme tel (« pénalité
		# main secondaire 4 »). Un don qui l'annule écrit une valeur négative, et le résumé suit.
		EffectTarget.PENALITE_MAIN_SECONDAIRE: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_PENALITE_MAIN")
		EffectTarget.DD: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_DD_SORTS")
		EffectTarget.ATTAQUE_SORT: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_ATTAQUE_SORTS")
		EffectTarget.ALL_SAVES: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_SAUVEGARDES")
		EffectTarget.SAUVEGARDES_CONTRE_TYPES: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_SAUVEGARDES_CONTRE")
		EffectTarget.ALL_RESISTANCES: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_RESISTANCES")
		EffectTarget.FOR: return Traduction.texte("CARACTERISTIQUE_FORCE_TEXT")
		EffectTarget.DEX: return Traduction.texte("CARACTERISTIQUE_DEXTERITE_TEXT")
		EffectTarget.CON: return Traduction.texte("CARACTERISTIQUE_CONSTITUTION_TEXT")
		EffectTarget.INT: return Traduction.texte("CARACTERISTIQUE_INTELLIGENCE_TEXT")
		EffectTarget.SAG: return Traduction.texte("CARACTERISTIQUE_SAGESSE_TEXT")
		EffectTarget.LUC: return Traduction.texte("CARACTERISTIQUE_CHANCE_TEXT")
		EffectTarget.AGI: return Traduction.texte("CARACTERISTIQUE_AGILITE_TEXT")
		EffectTarget.MEN: return Traduction.texte("CARACTERISTIQUE_MENTAL_TEXT")
		EffectTarget.STAT_9: return Traduction.texte("CARACTERISTIQUE_STAT_9_TEXT")
		EffectTarget.STAT_10: return Traduction.texte("CARACTERISTIQUE_STAT_10_TEXT")
		EffectTarget.VIG: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_VIGUEUR")
		EffectTarget.REF: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_REFLEXES")
		EffectTarget.VOL: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_VOLONTE")
		EffectTarget.PEN: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_PENETRATION_SORTS")
		# Les quatre dérivées du d100, ABRÉGÉES comme dans le classeur d'origine : « +3 ATT » se lit
		# mieux qu'un résumé qui déroule le mot entier.
		EffectTarget.ATTAQUE: return get_nom_attaque()
		EffectTarget.MAGIE: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_MATT")
		EffectTarget.DEFENSE: return get_nom_defense()
		EffectTarget.MDF: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_MDEF")
		# La dissimulation se dit en toutes lettres, comme la RM : c'est un POURCENTAGE, et son
		# résumé (« dissimulation +20 ») doit se lire sans abréviation dans une infobulle.
		EffectTarget.DISSIMULATION: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_DISSIMULATION")
		# Les dégâts, en toutes lettres : c'est ce que lit le résumé d'un état (« dégâts +2 »).
		EffectTarget.DEGATS: return Traduction.texte("COMMON_DEGATS_TEXT_2")
		# Les trois cibles de la MAÎTRISE DES ARMES : un don, un état ou une arme peut ENSEIGNER une famille,
		# ou donner un bonus qui ne vaut que pour elle — « attaque (épée) +1 » se distingue de « dégâts
		# (épée) +2 ».
		EffectTarget.MAITRISE_CATEGORIE_ARME: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_MAITRISE_ARMES")
		EffectTarget.ATTAQUE_CATEGORIE_ARME: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_ATTAQUE_FAMILLE")
		EffectTarget.DEGATS_CATEGORIE_ARME: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_DEGATS_FAMILLE")
		EffectTarget.ACTIONS: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_ACTIONS_TOUR")
		EffectTarget.ACTIONS_MINEURES: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_ACTIONS_MINEURES")
		EffectTarget.FATIGUE: return Traduction.texte("CONST_NOM_CIBLE_EFFET_TEXT_FATIGUE")
		_: return Traduction.texte("?")

## Met en forme un modificateur avec son signe : "+3", "-2", "+0"
static func formater_modificateur(valeur: int) -> String:
	return "+%d" % valeur if valeur >= 0 else str(valeur)


## Le VOCABULAIRE DU JOURNAL, écrit une fois. Ces trois fonctions rendent du texte balisé : un piège, un
## autel et un sort se lisent de la même façon, quelle que soit la source.
##
## Elles ne savent rien des équipes ni des écrans : qui est un héros, qui est un monstre, c'est
## l'appelant qui le dit en passant `est_un_heros`.

## Le nom d'une créature, coloré pour le journal : les héros d'un côté, les monstres de l'autre.
static func colorer_un_nom(nom: String, est_un_heros: bool) -> String:
	var couleur := COULEUR_NOM_JOUEUR if est_un_heros else COULEUR_NOM_ENNEMI
	return colorer_une_ligne(nom, couleur)


## Le nom d'une capacité — un sort, un pouvoir —, coloré pour le journal.
static func colorer_une_capacite(nom: String) -> String:
	return colorer_une_ligne(nom, COULEUR_NOM_CAPACITE)


## Une ligne du journal : son texte est enveloppé dans la couleur de l'événement, comme le fait l'écran de
## combat (voir combat.gd::_log).
static func colorer_une_ligne(texte: String, couleur: Color) -> String:
	return "[color=#%s]%s[/color]" % [couleur.to_html(false), texte]
