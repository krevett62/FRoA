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
## ⭐⭐⭐ LE COMBAT TACTIQUE (13 déc. 2026) : une SECONDE scène de combat, montée à côté de l'écran actuel et
## jamais à sa place. C'est COMBAT_SUR_LE_PLATEAU, plus bas, qui décide laquelle des deux une partie ouvre.
const BATTLE_SCREEN_TACTIQUE: String = "res://Scenes/Battle/combat_tactical.tscn"
const DEBUG_COMBAT: String = "res://Scenes/Debug/combat_debug.tscn"
const DUNGEON_SCENE: String = "res://Scenes/Dungeon/dungeon.tscn"
# Constants
const MAX_EQUIPES: int = 4
const MAX_CHARACTERS: int = 20
const MAX_LEVEL: int = 500
const MAX_ATTRIBUTES: int = 100
const BASE_CRIT_MULTIPLIER: float = 1.5
## Majoration du modificateur de dégâts d'une arme tenue à DEUX MAINS : le personnage y ajoute
## 1,5 × le modificateur de la caractéristique de l'arme (« une fois et demie »).
const BONUS_DEGATS_DEUX_MAINS: float = 0.5
## Ce que la MAIN SECONDAIRE apporte à ses dégâts (d20 seulement, voir FicheEntite) : la moitié du
## modificateur de la caractéristique de l'arme légère. Une attaque de la main gauche est moins
## appuyée que celle de la main forte.
const BONUS_DEGATS_MAIN_SECONDAIRE: float = 0.5

## ⚠️⚠️ LA TABLE « BONUS_CONTRE_PEUBLES » A VÉCU ICI, ET ELLE A ÉTÉ RETIRÉE LE 22 DÉC. 2026 (le jour même où elle a
## été écrite) : l'auteur a dit non — « je t'avoue que je ne comprends pas le principe d'avoir ce BONUS_CONTRE_PEUBLES
## qui liste une constante de bonus dans le code (ça pollue les milliers de constantes qu'on a déjà) ». Il avait raison
## sur le fond : la DONNÉE n'a rien à faire dans le code, et la VALEUR d'un avantage n'a rien à faire dans une règle.
##
## ⭐⭐⭐ ELLE VIT MAINTENANT SUR LES FICHES, là où elle sert : `EffetConditionnel`, une entrée par (condition + effets),
## portée par `FicheItem.effets_conditionnels` et `FicheCapacite.effets_conditionnels`, et lue une seule fois par coup
## par `BonusConditionnels`. Le vocabulaire n'a pas bougé — race, classe, catégorie SRPG — et « fort / faible » est
## devenu un champ de l'entrée au lieu de deux tableaux.

## ⭐⭐⭐⭐⭐ LE VOCABULAIRE DU TRIANGLE DES ARMES (SRPG) — ET IL EST FAIT DE CHAÎNES (22 déc. 2026, question de l'auteur :
## « tu penses que je ferais mieux de faire un enum pour les propriétés des armes SRPG (le triangle). Quitte à l'élargir
## plutôt que des strings ? »).
##
## ⚠️⚠️ RÉPONSE : DES CHAÎNES, MAIS AVEC UN MENU DÉROULANT — et c'est cette liste qui le remplit. Un vrai `enum` (des
## entiers) se heurterait à la RÈGLE DES ÉNUMÉRÉS DE CE PROJET (« on ajoute à la fin », voir `ModeDeCombat` plus bas) :
## un `.tres` garde la VALEUR de l'énuméré, donc insérer une catégorie au MILIEU re-pointerait EN SILENCE tous les objets
## déjà réglés. Une CHAÎNE ne bouge pas : on élargit dans n'importe quel ordre, ce qui est exactement ce qu'un triangle
## demande quand il s'enrichit d'armes nouvelles.
## ⭐⭐ ET LE MENU DÉROULANT SUPPRIME LE SEUL PIÈGE DE CE VOCABULAIRE : une faute de frappe (« hache de jet » au lieu de
## « hache », ou « epee » sans accent — la comparaison ne DEVINE rien et les accents comptent) ne casse rien, elle fait
## que l'avantage ne se déclenche JAMAIS, en silence. C'est le genre de défaut qu'on ne voit qu'en jouant très longtemps.
##
## ⭐⭐⭐⭐⭐ PLUS AUCUNE RECOPIE : LES TROIS CHAMPS LISENT CETTE LISTE (25 déc. 2026). L'auteur a demandé de généraliser
## le menu calculé après l'essai concluant sur `EffetCapacite` (« Le @tool fonctionne! Tu peux généraliser et également
## l'appliquer aux autres fonctions qui utilisent des listes recopiées (types d'armes, etc...) ;) ») : `FicheItem` ET
## `FicheCapacite` (les deux fiches, celles que surveille `Tests/test_triangle_des_armes.gd`) ET `EffetConditionnel` (la
## liste d'un effet conditionnel, complétée le 24 déc. 2026 en même temps que « magie », « couteau » et « bâton »)
## complètent maintenant leur menu AVEC CETTE CONSTANTE, par leur `_validate_property` (voir `MenusDeLInspecteur`).
##
## ⚠️ POUR ÉLARGIR : ajouter le mot ICI, et RIEN D'AUTRE — les trois menus suivent tout seuls. L'essai du triangle, lui,
## n'éprouve plus une recopie (elle n'existe plus) mais le MÉCANISME : il vérifie que les trois champs proposent bien
## cette liste-là. L'ordre n'a aucune importance, et rien de ce qui est déjà écrit dans un `.tres` ne change.
##
## ⚠️ ET UNE CHAÎNE INATTENDUE RESTE PERMISE : l'annotation n'est qu'une aide à la SAISIE — la valeur rangée reste une
## chaîne, et le jeu ne refuse rien (l'auteur peut donc taper une catégorie nouvelle avant de l'ajouter ici).
## ⭐⭐⭐⭐⭐ TROIS MOTS DE PLUS (24 déc. 2026) : « magie », « couteau » et « bâton » — la magie d'incantation d'un prêtre ou
## d'un mage, le couteau d'un voleur et le bâton qui soigne n'étaient nulle part, et les planches de Fire Emblem les
## dessinent pourtant (voir `Outils/animations_fe_vers_series.gd`).
## ⚠️⚠️ ET LES ÉLÉMENTS (feu, eau, vent, terre, sacré, sombre) NE SONT PAS DES CATÉGORIES D'ANIMATION — l'auteur l'a dit le
## même jour : « les catégories que j'ai ajoutées ne sont pas pour les armes/animations mais pour le triangle à mettre dans
## les capacités ». Une incantation se dessine donc en « magie », pour le prêtre COMME pour le mage, et les éléments restent
## au triangle des capacités : deux vocabulaires voisins, jamais confondus.
const CATEGORIES_SRPG: Array[String] = ["épée", "lance", "hache", "arc", "feu", "eau", "vent", "terre", "sacré", "sombre", "hachette", "magie", "couteau", "bâton"]

## ⭐⭐⭐⭐ LES CATÉGORIES D'ARME DU d20 (demande de l'auteur, 25 déc. 2026 : « Pour la catégorie d'arme, crée une liste
## comme pour le SRPG (en la nommant "d20" de la même façon, des string mais provenant d'un array pour éviter les erreurs
## de frappe possibles) »).
##
## C'EST LA LISTE DES FAMILLES D'ARMES : celle que porte une arme (`FicheItem.d20_categories`, une liste — une arme
## peut en porter plusieurs, « épée » + « martiale », et c'est un « OU ») et celle dans laquelle une
## CLASSE puisera les armes qu'elle MAÎTRISE. C'est le pendant d20 de `CATEGORIES_SRPG` juste au-dessus — mêmes mots
## simples, un objet, une catégorie — et les deux NE SE MÉLANGENT PAS : celle du SRPG décide du triangle et de
## l'animation, celle-ci décide de ce qu'une classe SAIT manier. Un objet peut donc porter les deux.
##
## ⭐⭐⭐⭐⭐ PLUS AUCUNE RECOPIE, EUX NON PLUS (25 déc. 2026) : les QUATRE champs qui proposaient ces familles
## (`FicheItem.d20_categories`, `DefinitionClasse.armes_maitrisees`, `DefinitionRace.armes_maitrisees`,
## `EffetCapacite.categories`) complètent leur menu AVEC CETTE CONSTANTE, par leur `_validate_property` (voir
## `MenusDeLInspecteur`). ⚠️ `Tests/test_categories_d_arme.gd` les éprouve tous les quatre — il n'éprouve plus une
## recopie, mais le fait que chacun propose bien cette liste. ⚠️ Il n'y a donc plus QU'UN endroit à élargir : ici.
## ⚠️ ET UNE CHAÎNE INATTENDUE RESTE PERMISE : l'annotation n'est qu'une aide à la SAISIE — la valeur rangée reste une
## chaîne, et le jeu ne refuse rien (l'auteur peut donc taper une famille nouvelle avant de l'ajouter ici).
## ⚠️ La liste est un RÉGLAGE : le moteur ne connaît que des comparaisons de mots, jamais ces mots-là. Et une case VIDE
## n'appartient à aucune famille — c'est l'état de TOUT le catalogue d'aujourd'hui, qui ne change donc pas d'un pouce.
const CATEGORIES_D20: Array[String] = ["épée", "hache", "masse", "marteau", "dague", "lance", "arme d'hast", "bâton", "arc", "arbalète", "fronde", "sarbacane", "fléau", "fouet", "faucille", "pic", "dard", "filet", "exotique"]

## ⭐⭐⭐⭐⭐ LE VOCABULAIRE DES TYPES D'UN EFFET (demande de l'auteur, 25 déc. 2026 : « De la même façon tu pourrais
## passer la liste des types pour les jets de sauvegardes/effets en liste "fixée" pour éviter les erreurs de frappe ?
## On peut voir la liste à deux si tu veux ;) »).
##
## CE QUE CES MOTS SONT : ce contre quoi un bonus de sauvegarde compte (« +2 contre le feu », « +2 contre les sorts »),
## et l'étiquette qu'un effet se donne (`EffetCapacite.types` / `FicheCapacite.types`, lus par
## `ReglesCombat.types_de_l_effet`). ⚠️ Le moteur en DÉDUIT déjà la moitié : le type de dégâts de l'effet, l'état qu'il
## pose et sa famille, et « spell » ou « objet » selon la catégorie de sa capacité. Ce que la liste ci-dessous offre,
## ce sont donc les mots qu'on ÉCRIT À LA MAIN — les autres se déduisent, et les recopier ne sert à rien.
##
##   • LES TYPES DE DÉGÂTS, en minuscules — les mêmes mots que `TypeDegats` (« FEU » → « feu »), et l'essai
##     `Tests/test_types_d_effet.gd` échoue si l'un des deux oublie l'autre. `AUCUN` n'y est PAS : le moteur ne
##     l'ajoute jamais à un effet (sinon tous les sorts sans élément se ressembleraient) ;
##   • LES DEUX MOTS DE CATÉGORIE que le moteur pose lui-même : « spell » (une capacité rangée en « Sort ») et
##     « objet » (rangée en « Objet »).
##
## ⚠️⚠️ ET LES IDENTIFIANTS D'ÉTATS (« poison », « fear », « petrified »…) N'Y SONT PAS, VOLONTAIREMENT : ils
## appartiennent au CATALOGUE (34 aujourd'hui, dans `Resources/Statuts`), donc une liste figée ici serait périmée dès que
## l'auteur en ajoute un. ⭐⭐⭐⭐⭐ ILS SONT POURTANT PROPOSÉS À LA SAISIE — ET DEPUIS LE 25 DÉC. 2026 TOUT SEUL : SIX
## champs portent ce vocabulaire, et AUCUN ne le recopie. TROIS le demandent tel quel à
## `Statuts.get_vocabulaire_des_types_d_effet()` (`FicheCapacite.types`, `EffetCapacite.types` — ce que l'effet EST — et
## `EffetCapacite.types_vises` — ce qu'il VISE), et TROIS autres demandent la même liste PLUS le mot « tout »
## (`Statuts.get_vocabulaire_du_bonus_de_sauvegarde`) : ce sont les clés du dictionnaire `bonus_sauvegarde_contre` d'une
## CLASSE, d'une RACE et d'un OBJET. Tous le font dans leur `_validate_property` (voir `MenusDeLInspecteur`).
##
## ⚠️⚠️ ON A D'ABORD CRU QUE C'ÉTAIT IMPOSSIBLE, ET C'ÉTAIT VRAI SANS `@tool` : l'inspecteur de Godot ne construit pas
## d'instance d'un script qui n'est pas `@tool`, donc un `_validate_property` y restait SANS EFFET — les six menus
## portaient alors la liste RECOPIÉE à la main, et un état nouveau devait s'y écrire six fois. ⭐ L'essai du 25 déc.
## 2026 sur `EffetCapacite` a tranché l'inverse : avec `@tool`, ça marche (l'auteur : « Le @tool fonctionne! »). Un état
## déposé dans `Resources/Statuts` apparaît donc maintenant dans les six menus sans qu'on recopie rien.
##
## ⚠️ C'EST UNE AIDE À LA SAISIE, PAS UN VERROU : une chaîne inattendue reste permise, comme pour les catégories
## d'armes du d20 et du SRPG.
const TYPES_D_EFFET: Array[String] = [
	"tranchant", "perforant", "contondant", "feu", "froid", "acide", "electricite", "force", "magique",
	"sacre", "necrotique", "soin", "poison", "physique", "energie", "eau", "terre", "air", "gravite",
	"lumiere", "psychique", "bio", "mechanique", "mort_vivant", "destruction", "arme", "sonique",
	"spell", "objet",
]

## ⭐⭐⭐⭐⭐ LES PALETTES DE TISSU — LA VARIÉTÉ DE COULEUR D'UNE UNITÉ (22 déc. 2026, question de l'auteur : « godot
## est-il capable de changer les colorations d'un sprite si on lui donne je ne sais pas un paramètre sur
## l'unité/personnage afin d'avoir de la variété dans les couleurs (un peu comme le réglage "hue" dans photoshop) ? »,
## puis « je t'avoue qu'en graphisme je n'y connais pas grand chose »).
##
## ⚠️⚠️ CE N'EST PAS UNE TEINTE APPLIQUÉE À TOUTE L'IMAGE : le shader `Assets/Shaders/teinte_du_tissu.gdshader` ne
## touche QUE la famille de teinte du tissu (le bleu de l'armure — mesuré : 12 à 16 couleurs par planche, la peau est
## orangée et l'acier est gris, ni l'une ni l'autre n'y entrent). ⭐⭐⭐ Il garde la saturation ET la luminosité de chaque
## pixel, donc **les ombres et les reflets survivent** : c'est ce qui fait qu'un chevalier rouge a l'air d'un chevalier,
## et pas d'un aplat de peinture.
##
## ⭐⭐⭐ ICI ON N'ÉCRIT QUE LA COULEUR VOULUE, une par variante : `FicheEntite.palette` en choisit une par son NUMÉRO
## (le premier de cette liste = « aucune », qui ne change rien), et `AnimationsDeCreature.appliquer_la_palette` la pose.
##
## ⚠️⚠️ POURQUOI IL N'Y A PAS LA COULEUR D'ORIGINE DEDANS : les palettes DIFFÈRENT d'une classe à l'autre (mesuré : le
## bleu du Warrior est `#3030C0`, celui du chevalier `#4058A0`), donc on vise une TEINTE, pas une couleur — voir
## `TEINTE_DU_TISSU_D_ORIGINE`, juste en dessous.
##
## ⚠️⚠️⚠️ ET C'EST LA TEINTE, RIEN QUE LA TEINTE : le shader ne lit de la couleur voulue que son CANAL DE TEINTE (il
## écrit `vec3(vise.x, tsv.y, tsv.z)` — la teinte visée, la saturation et la luminosité DU PIXEL). Deux couleurs de même
## teinte — un rouge vif et un rouge pastel — rendent donc **exactement le même tissu** : une « variante plus claire »
## n'ajouterait rien. Ce qu'on écrit ici, ce sont des TEINTES NOUVELLES, jamais des nuances d'une teinte déjà prise.
##
## ⚠️ DES COULEURS SATURÉES SEULEMENT : un gris, un blanc ou un noir n'ont PAS de teinte du tout, et le shader ne saurait
## pas quelle famille reconnaître — ces teintes-là sont donc hors de portée du réglage (et ce n'est pas une question de
## clarté : écrire le bleu ciel très pâle ne marcherait pas plus qu'écrire le bleu vif).
##
## ⚠️⚠️ ON AJOUTE TOUJOURS À LA FIN, JAMAIS AU MILIEU : le NUMÉRO d'une variante est écrit dans les `.tres` (les fiches
## du catalogue et chaque placement de monstre sur une carte). Insérer une couleur au milieu recolorerait en silence
## toutes les unités déjà réglées, sans que rien ne le dise.
##
## ⭐⭐⭐⭐⭐ SEPT TEINTES DE PLUS (24 déc. 2026, demande de l'auteur : « tu pourrais m'introduire de nouvelles nuances
## pour la palette de couleur des unités stp ? »). Le cercle des teintes a été MESURÉ avant de choisir, et les sept
## comblent les zones vides : 0,17 → 0,36 (le plus grand désert, 0,19 de large — aucun vert clair entre l'olive et le
## vert), 0,73 → 0,88 (le pourpre), 0,52 → 0,62 (le bleu ciel), 0,62 → 0,73 (l'indigo) et 0,88 → 0,97 (le rose). Le plus
## grand trou de la palette est passé de 0,194 à 0,081 — c'est-à-dire SOUS la largeur de famille du shader (0,12), donc
## il n'y a plus aucun endroit du cercle où une couleur manquerait. ⚠️ Et rien n'a bougé pour l'existant : les treize
## premières lignes gardent leur numéro, comme les `.tres` qui les portent.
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
	Color(0.54, 0.35, 0.19),   # 12 — Brun        (teinte 0,076 — ⚠️ la même que l'orange : voir la note de l'essai)
	Color(0.55, 0.85, 0.20),   # 13 — Vert pomme  (teinte 0,244)
	Color(0.30, 0.85, 0.19),   # 14 — Vert tendre (teinte 0,306)
	Color(0.18, 0.85, 0.49),   # 15 — Menthe      (teinte 0,410)
	Color(0.25, 0.65, 0.92),   # 16 — Bleu ciel   (teinte 0,567)
	Color(0.33, 0.28, 0.88),   # 17 — Indigo      (teinte 0,681)
	Color(0.65, 0.18, 0.72),   # 18 — Pourpre     (teinte 0,812)
	Color(0.90, 0.35, 0.55),   # 19 — Rose        (teinte 0,939)
]

## ⭐⭐⭐⭐⭐ LES NOMS DES VARIANTES, DANS LE MÊME ORDRE QUE LES COULEURS (25 déc. 2026) — c'est ce que l'inspecteur
## propose dans le menu « palette », et c'est donc une DONNÉE, pas une décoration : ces vingt noms vivaient RECOPIÉS dans
## les deux fiches qui portent une palette (`FicheEntite.palette` et `UniteStrategique.palette`), et les deux les lisent
## maintenant ICI (voir `MenusDeLInspecteur`).
##
## ⚠️⚠️ AUTANT DE NOMS QUE DE COULEURS, DANS LE MÊME ORDRE : c'est ce que `Tests/test_palettes.gd` vérifie, et c'est la
## seule chose qui empêche le menu de proposer « Violet » pour un rose.
## ⚠️ ON AJOUTE À LA FIN, jamais au milieu (même règle que les couleurs ci-dessus) : un nom inséré décalerait le menu de
## toutes les fiches déjà réglées.
const NOMS_DES_PALETTES: Array[String] = [
	"Aucune", "Rouge", "Bordeaux", "Orange", "Or", "Olive", "Vert", "Émeraude", "Turquoise", "Bleu",
	"Violet", "Magenta", "Brun", "Vert pomme", "Vert tendre", "Menthe", "Bleu ciel", "Indigo", "Pourpre", "Rose",
]

## LA TEINTE DU TISSU D'ORIGINE, celle que le shader va CHERCHER dans l'image — le bleu des armures de Fire Emblem (le
## camp du joueur). ⚠️ Seule sa TEINTE compte, pas sa nuance : c'est ce qui lui permet de reconnaître le bleu de
## n'importe quelle classe sans qu'on ait à décrire chaque palette du dépôt.
## ⚠️⚠️ LE JOUR OÙ UNE CLASSE AURA UN TISSU D'UNE AUTRE FAMILLE (un vert, un rouge…), c'est ICI qu'on le dira — et il
## faudra alors que ce choix se fasse par CLASSE et non par unité (voir la note de `AnimationsDeCreature`).
const TEINTE_DU_TISSU_D_ORIGINE := Color(0.28, 0.4, 0.72)

## LA LARGEUR DE LA FAMILLE DE TEINTE, sur le cercle des couleurs (0,12 ≈ 43°). ⚠️ MESURÉ sur le chevalier : ses cinq
## nuances de tissu (du bleu clair au gris-bleu) tiennent dans cette bande, tandis que la peau (orangée) et l'acier (gris,
## donc sans teinte) restent dehors. L'ÉLARGIR ferait rougir la peau ; LA RÉTRÉCIR laisserait les nuances pâles en bleu.
const LARGEUR_DE_LA_TEINTE_DU_TISSU: float = 0.12

## ⭐⭐⭐⭐⭐ LA FENÊTRE DE RÉFÉRENCE DES COMBATTANTS (22 déc. 2026, décision de l'auteur : « je pense qu'on doit partir sur
## 2. car les prochaines classes auront ce problème et ensuite mettre à l'échelle de notre affichage d'animation pour que
## les tailles soient cohérentes pour toutes les unités »).
##
## ⚠️⚠️ POURQUOI ELLE EXISTE : la fenêtre qu'une planche de combat porte n'est pas la taille du personnage, c'est TOUT SON
## CHAMP D'ACTION — le javelot du chevalier fait 267 px de large pour un corps d'environ 70. Mise à l'échelle pour tenir
## ENTIÈRE dans sa place, la classe se retrouvait donc dessinée deux fois plus petite que le Warrior (mesuré : 42 px de
## figure chez le chevalier contre 49 chez le Warrior, dans un cadre 2,1 fois plus large).
##
## ⭐⭐⭐⭐⭐ CE N'EST DONC PLUS LA FENÊTRE DE LA CLASSE QU'ON FAIT TENIR, MAIS TOUJOURS CELLE-CI : toutes les classes sont
## dessinées à la MÊME échelle de dessin, et celle dont l'écran a été réglé (le Warrior) ne bouge pas d'un pixel.
##
## ⚠️⚠️ ET C'EST VOULU : une monture (un cheval, une wyverne) EST plus grande dans son dessin, elle restera donc plus
## grande à l'écran. Ce qui devient cohérent, c'est le RATIO de chaque unité, pas sa taille — ses mots.
##
## ⚠️ LA CONTREPARTIE EST LE DÉBORDEMENT : une arme longue sort de sa vignette au lieu de rapetisser son porteur, comme
## le faisaient déjà le grossissement du duel (`ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`) et son décalage vers le centre.
##
## ⚠️ ELLE NE SE CHANGE QUE POUR GROSSIR OU RAPETISSER **TOUTES** LES CLASSES D'UN COUP — c'est la taille de référence
## des planches du dépôt, prise sur la classe déjà validée.
const FENETRE_DE_REFERENCE_DES_COMBATTANTS := Vector2(126.0, 101.0)

## ⭐⭐⭐⭐⭐ LA SATURATION QUI SÉPARE LA SILHOUETTE DE CE QU'IL Y A SOUS SES PIEDS (23 déc. 2026, trouvaille de l'auteur :
## « les pieds du warrior sont "cachés" par sa hache (qui descend plus bas en "premier" plan) -> on le voit grâce au
## "cercle" d'ombre que le personnage dessine à ses pieds il est légèrement plus haut »).
##
## ⚠️⚠️ POURQUOI ELLE EXISTE : sous les semelles d'un combattant, il reste TOUJOURS quelques lignes qui ne sont pas ses
## pieds — le trait noir du contour, l'ARME qui pend devant, et l'OMBRE qu'il dessine au sol. Les compter posait le sol
## 4 à 5 px trop bas, et sur les quatre classes mesurées (chevalier à l'épée 4, à la lance 5, à la hache 5, Warrior 5) —
## donc tout le monde était décalé sans qu'on s'en aperçoive, jusqu'à ce qu'un repère soit posé sur les vraies semelles.
##
## ⭐⭐⭐⭐⭐ CE QUI LES DISTINGUE EST DÉJÀ DANS LE PROJET : LES PIEDS SONT EN COULEUR. Le tissu, le cuir et les bottes
## portent une teinte (saturation franche) ; l'acier de l'arme, le trait et l'ombre ont une saturation nulle — c'est
## exactement la distinction sur laquelle repose la palette (`Assets/Shaders/teinte_du_tissu.gdshader`, qui ne recolore
## que ce qui est teinté). Une ligne n'appartient donc au personnage que si elle porte des pixels COLORÉS.
##
## ⚠️ 0,15 LAISSE DEHORS les gris, l'acier et l'ombre, et garde les teintes même pâles du tissu. ⚠️⚠️ UNE CLASSE
## ENTIÈREMENT EN ACIER (un golem, une armure sans tissu) DEMANDERAIT UN RÉGLAGE : la règle est écrite pour du tissu, et
## elle retombe alors sur la dernière ligne opaque plutôt que de refuser de mesurer.
const SATURATION_MINIMALE_DU_CORPS: float = 0.15

## ⭐⭐⭐⭐⭐ LA LIGNE DE SOL QU'UNE SÉRIE PEUT PORTER (23 déc. 2026, décision de l'auteur après sa mesure sous Photoshop :
## « j'ai fait les lignes précisément sous photoshop … j'ai un écart de 18px avec le facteur 2.5x, il faudrait encore
## remonter les chevaliers de 7px »).
##
## ⚠️⚠️⚠️ ELLE EXISTE PARCE QUE LA LIGNE NE PEUT PAS SE DEVINER, ET C'EST MESURÉ : sous les semelles il reste toujours des
## pixels GRIS ET SOMBRES, et ils sont de MÊME NATURE dans les deux cas — chez le Warrior c'est sa HACHE qui pend devant
## ses pieds, chez un chevalier ce sont ses BOTTES DE FER. Les comptes le prouvent : Warrior ligne 89, 9 pixels tous gris
## sombres et 0 coloré ; Chevalier épée lignes 82 à 85, 24, 20, 17 puis 14 pixels, presque tous gris sombres. Aucune
## largeur, aucune clarté, aucune couleur ne les sépare : c'est une différence de SENS, pas de teinte.
##
## ⚠️ ELLE VIT DONC AVEC LE DESSIN, en UNE LIGNE à la fin du `.tres` de la série — `metadata/ligne_des_pieds = 6.0` —
## et sa valeur est le nombre de pixels entre les semelles et LE BAS DU DESSIN (pas le bas de la fenêtre). ⚠️⚠️ SEULE
## L'ABSENCE laisse la règle automatique décider (la dernière ligne colorée de la silhouette) : un 0 EST UNE VALEUR, et il
## dit « les semelles touchent le bas du dessin » — c'est le cas des chevaliers, dont les bottes SONT ce qu'il y a de plus
## bas (voir `AnimationsDeCreature._ligne_donnee`, qui ne rend −1 que si la série ne la porte pas du tout).
const LIGNE_DES_PIEDS: StringName = &"ligne_des_pieds"

## ⭐⭐⭐⭐⭐ L'ANCRAGE DE LA CLASSE DE RÉFÉRENCE, DANS SA PROPRE FENÊTRE (22 déc. 2026). C'est ce qui doit tomber au même
## endroit que chez elle, pour TOUTES les classes : LE CENTRE DU CORPS en largeur (X), LA LIGNE DES PIEDS en hauteur (Y).
##
## ⚠️⚠️ POURQUOI ELLE EXISTE, dans les mots de l'auteur : « sur le premier alignement … tu avais pris le warrior en
## référence vu qu'il était correct pour aligner et mettre à l'échelle les autres sprites. Là tu me dis que le warrior a
## bougé du coup quelle était ta référence pour aligner les sprites ? », puis « il faut que tu alignes les pieds, pas le
## centre de la frame. Tous les sprites sont "posés" sur le même "sol" plat donc ce sont les pieds qui doivent être
## alignés ». La classe validée règle donc L'ÉCHELLE (`FENETRE_DE_REFERENCE_DES_COMBATTANTS`) **ET L'ANCRAGE** : sans
## elle, chaque image recentrait son propre corps, la référence bougeait comme les autres, et l'alignement ne pouvait pas
## tomber juste (mesuré : ~9,5 px d'écart entre deux corps, ~24 px dans le duel avec le ×2,5).
##
## ⚠️⚠️ MESURÉE SUR LA SÉRIE DU WARRIOR (par `AnimationsDeCreature.decalage_du_corps` et `decalage_vertical_des_pieds`,
## sur son image de repos, dont la fenêtre EST celle du dessus : 126×101). ⚠️⚠️⚠️ SA VALEUR EN HAUTEUR A ÉTÉ REPOSÉE LE
## 23 déc. 2026 : elle valait −39,5, c'est-à-dire **le bas du dessin** — donc l'acier de sa hache, qui pend DEVANT ses
## pieds (trouvaille de l'auteur : « les pieds du warrior sont "cachés" par sa hache … on le voit grâce au "cercle"
## d'ombre que le personnage dessine à ses pieds il est légèrement plus haut »). Elle vaut maintenant −33,5, c'est-à-dire
## la dernière ligne EN COULEUR (ses bottes) : ses semelles, et non l'arme qui les cache. ⚠️ ELLE SE LIT COMME LES DEUX
## PORTES : positif = le corps est À GAUCHE du centre (X) ou les pieds AU-DESSUS (Y), donc une valeur NÉGATIVE dit « à
## droite et en dessous ».
##
## ⭐⭐⭐⭐⭐ C'EST LA LIGNE QUE TOUTES LES CLASSES VISENT — PAS LA PLACE DU WARRIOR (23 déc. 2026, décision de l'auteur :
## « tu peux ajuster le warrior de 2px vers le bas (et modifier la nouvelle référence dans ce cas vu qu'il aura bougé) »).
## ⚠️⚠️⚠️ LA DISTINCTION COMPTE, ET ELLE ÉVITE UN PIÈGE : la place du Warrior vient de SA PROPRE LIGNE, celle qu'il porte
## dans sa série (`metadata/ligne_des_pieds = 8.0`), pas de cette constante. Déplacer CETTE constante déplace donc TOUTES
## LES AUTRES CLASSES avec lui — l'écart entre elles ne change pas —, tandis que déplacer SA ligne ne bouge que lui.
## C'est pourquoi le descendre de 2 px s'est fait en passant sa ligne de 6 à 8, sans toucher à cette constante : les
## chevaliers sont restés, et l'écart s'est fermé de 2 px.
const ANCRAGE_DE_LA_CLASSE_DE_REFERENCE := Vector2(-7.0, -33.5)

## ⭐⭐⭐ L'ÉCHELLE DES ANIMATIONS DE L'ÉCRAN DE COMBAT CLASSIQUE (16 déc. 2026, demande de l'auteur : « les
## animations en mode classique il faut les grossir … un facteur x3 me semble pertinent »).
##
## Le plateau a la sienne et vaut 2 (`ECHELLE_DES_EFFETS`, dans combat_tactical.gd) : un effet y prend la taille
## d'une case, ce qui est sa raison d'être. Le corridor, lui, n'a pas de cases — ses effets sortaient donc à
## leur taille native, et l'écart se voyait à l'œil : des impacts minuscules à côté des portraits.
##
## C'EST ICI QU'ON LE RÈGLE, et c'est la seule chose qui décide de la taille d'un effet dans cet écran.
const ECHELLE_DES_ANIMATIONS_EN_CLASSIQUE: float = 3.0

## ⭐⭐⭐⭐⭐ LE FORMAT DES DÉCORS DE COMBAT — ET C'EST CELUI DE LA FENÊTRE D'UN DUEL (23 déc. 2026, question de l'auteur :
## « s'ils font 240x160 pourquoi ne pas utiliser une fenêtre à x2 précisément plutôt que x1.87 ? »).
##
## ⚠️⚠️ CES DEUX CHIFFRES SONT CEUX DES DÉCORS EUX-MÊMES (`Assets/Backgrounds/Battle/FE/`), et **TOUS** les partagent — c'est
## aussi la taille que `FondsDeCombat` fait couvrir à la fenêtre d'un coup. ⚠️⚠️⚠️ UN DÉCOR NE PEUT DONC PAS REMPLIR UNE
## FENÊTRE D'UN AUTRE RAPPORT SANS QU'ON EN COUPE UNE BANDE : c'est ce qui faisait dépasser les deux cartes d'informations
## au-dessus du sol de 45 px quand la fenêtre était en 880×470.
##
## ⭐⭐⭐⭐⭐ ET LA FENÊTRE A EXACTEMENT CE FORMAT DEPUIS LE 23 DÉC. 2026 : elle fait **840×560**, soit 3,5 fois ces deux
## nombres (240 × 3,5 = 840, 160 × 3,5 = 560) — décision de l'auteur, « fais le B ». **Aucune ligne du décor n'est donc
## coupée**, ni son sol ni son mur, et le cadrage automatique de `PopupDuCoup.calage_du_fond` devient nul : il ne sert plus
## que de garde-fou pour tout autre format de fenêtre ou de décor (une mission qui apporte le sien, par exemple).
##
## ⚠️⚠️ CE QUE ÇA CHANGE, ET LE SEUL RÉGLAGE QUI RESTE : la fenêtre grandit de 90 px, donc la ligne de sol descend d'autant
## et les combattants se retrouvent plus haut au-dessus d'elle — c'est `DESCENTE_DES_SPRITES_DANS_LE_DUEL` qui les y
## ramène (mot de l'auteur : « de toutes façon pour ajuster la hauteur des combattants on a une constante désormais »).
##
## ⚠️ LA TAILLE DE LA FENÊTRE VIT DANS LA SCÈNE, EN QUATRE OFFSETS (`popup_du_coup.tscn`, nœud `Cadre`) : elle ne peut pas
## lire cette constante, donc c'est l'essai `test_le_fond_du_duel_est_cale_sur_le_bas_de_la_fenetre` qui tient les deux
## ensemble — le jour où quelqu'un retouche la taille du cadre sans penser au décor, il le dit.
const FORMAT_DES_DECORS_DE_COMBAT := Vector2(240.0, 160.0)

## ⭐⭐⭐ L'ÉCHELLE DES ANIMATIONS DE LA FENÊTRE D'UN COUP (22 déc. 2026, demande de l'auteur : « c'est sûr que
## maintenant c'est très petit, peut-on mettre une proportion x2.5 (comme on a fait pour les vfx dans les autres modes
## entre x2/x3 en fonction) »).
##
## ⚠️⚠️ ELLE EXISTE PARCE QUE CETTE FENÊTRE N'A PAS DE CASES : le plateau grossit ses effets par la taille d'une case
## (`ECHELLE_DES_EFFETS`, qui vaut 2) et le corridor par `ECHELLE_DES_ANIMATIONS_EN_CLASSIQUE` (3) — mais les vignettes
## du duel, elles, ramènent simplement l'image à la place dont elles disposent. Or une PLANCHE DE COMBAT DU DÉPÔT FE
## emplit tout son canevas (126×101 chez le Warrior) : le combattant n'y fait plus que 64 px de haut, deux fois moins
## que sous une planche serrée à sa silhouette. Le grossissement rattrape cet écart SANS toucher au cadrage, qui est ce
## qui garantit qu'un personnage ne change ni de taille ni de place d'un geste à l'autre.
##
## ⚠️ C'EST UN MULTIPLICATEUR, PAS UN RECADRAGE : l'image est d'abord ajustée à sa place, puis multipliée. Ce qui
## dépasse sort de la vignette et se dessine par-dessus le cadre — c'est ce qu'un duel montre, et c'est voulu.
##
## C'EST ICI QU'ON LE RÈGLE, et c'est la seule chose qui décide de leur taille dans cette fenêtre
## (voir `PopupDuCoup.ouvrir`, qui le passe aux deux vignettes).
const ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL: float = 2.5

## ⭐⭐⭐ DE COMBIEN ON DESCEND LE SPRITE DANS LA VIGNETTE D'UN DUEL (23 déc. 2026, demande de l'auteur, mesurée sur une
## capture de la fenêtre : « on peut baisser les herocard qui affichent l'animation du sprite de 24px »).
##
## ⚠️⚠️ C'EST LE SPRITE QUI DESCEND DANS SA VIGNETTE, PAS LA VIGNETTE DANS SA COLONNE — et la nuance n'est pas gratuite :
## dans cette fenêtre la vignette ne montre QUE son image (voir `HeroBattleCard.cacher_les_infos`), donc l'œil voit bien
## la carte descendre ; mais sa place dans la colonne ne bouge pas, et les NOMBRES de la bande du bas restent où ils
## sont. Déplacer la vignette elle-même les aurait emportés avec elle.
##
## ⚠️ LA VALEUR SE LIT EN PIXELS D'ÉCRAN, comme le resserrement des armes de corps à corps
## (`PopupDuCoup.RESSERREMENT_DU_CORPS_A_CORPS`) et NON comme les mesures du cadrage (qui sont en pixels d'image) : elle
## se pose APRÈS le grossissement, donc elle vaut exactement ce qu'on mesure sur une capture de la fenêtre. Positif
## descend.
##
## ⚠️ ELLE EST POSÉE À CHAQUE OUVERTURE (voir `PopupDuCoup.ouvrir`) : la vignette est RÉUTILISÉE d'un duel à l'autre et
## ne garde rien de ce que personne ne lui redemande.
##
## ⚠️⚠️ ZÉRO EST LA VALEUR DE TOUS LES AUTRES ÉCRANS, et c'est ce qui garantit que rien ne bouge ailleurs : le bandeau
## du donjon, la taverne et l'écran de combat passent par le même placement sans jamais demander de descente.
##
## ⭐⭐⭐⭐⭐ ET ELLE PORTE UNE SECONDE BESOGNE DEPUIS QUE LA FENÊTRE A LE FORMAT DU DÉCOR (23 déc. 2026) : en passant de
## 880×470 à 840×560, la fenêtre a grandi de 90 px vers le haut, et les combattants — dont la zone vit EN HAUT de leur
## colonne — se sont retrouvés à flotter loin au-dessus du sol. C'est elle qui les repose dessus, et la valeur a été
## MESURÉE, pas devinée : à 24 px, les pieds du Warrior tombaient à **315** alors que le sol commence à **638** ; pour
## retrouver la composition validée (les semelles une quinzaine de pixels au-dessus du sol), il faut donc **332**.
## ⚠️⚠️ LES DEUX COMBATTANTS DESCENDENT ENSEMBLE, de la même valeur : leur alignement entre eux ne bouge pas d'un pixel.
##
## ⚠️ SI UNE AUTRE COMPOSITION EST VOULUE UN JOUR, deux voies : tourner ce nombre (le plus simple, c'est un réglage), ou
## descendre la ZONE des vignettes dans sa colonne (un espaceur qui pousse, dans la scène) et revenir ici à une petite
## valeur — la seconde laisse la mise en page décider, la première se règle à l'œil.
##
## C'EST ICI QU'ON LE RÈGLE, et c'est la seule chose qui décide de leur hauteur dans cette fenêtre.
const DESCENTE_DES_SPRITES_DANS_LE_DUEL: float = 115.0

## ⭐⭐⭐ LA VITESSE DES ANIMATIONS DE LA FENÊTRE D'UN COUP (22 déc. 2026, retour de l'auteur : « en combat les
## animations sont très rapides, il faut qu'on les ralentisse un peu »).
##
## ⚠️⚠️ LES DURÉES DES PLANCHES FE VIENNENT DU `.txt` DE LA SOURCE (un tick = 1/60 s), et jouées telles quelles elles
## donnent la cadence d'origine d'un jeu de Game Boy Advance : un coup d'arme dure 0,95 s et une ESQUIVE 0,13 s (huit
## images, à peine le temps de la voir). C'est la bonne vitesse pour la console, pas pour une fenêtre de duel qu'on
## regarde en grand.
##
## ⭐⭐ ELLE VAUT CELLE DES EFFETS DES DEUX AUTRES ÉCRANS (0,65, voir plus bas) : un duel se regarde donc à la cadence
## que l'auteur a déjà choisie pour le reste du jeu — c'est le même œil qui les juge.
##
## ⚠️ C'EST UNE ÉCHELLE DE VITESSE, PAS UN RALENTI : 1 vaut la cadence de la planche, moins vaut plus lent. Le ralenti
## d'un mort S'AJOUTE à elle (voir `PopupDuCoup.RALENTI_DE_LA_MORT`).
##
## ⚠️ ELLE NE TOUCHE QUE CETTE FENÊTRE : le plateau et le couloir gardent la leur, et les leurs ne concernent que les
## effets et les projectiles (voir `VITESSE_DES_ANIMATIONS_EN_TACTIQUE` / `EN_CLASSIQUE`, qui disent pourquoi).
##
## C'EST ICI QU'ON LE RÈGLE, et c'est la seule chose qui décide de leur cadence dans cette fenêtre
## (voir `PopupDuCoup.ouvrir`, qui la passe aux deux vignettes).
const VITESSE_DES_ANIMATIONS_DANS_LE_DUEL: float = 0.4

## ⭐⭐⭐ L'INSTANT OÙ UN COUP PORTE, DANS LE GESTE DE L'ATTAQUANT (22 déc. 2026, demande de l'auteur : « pourrais-tu
## estimer en regardant l'animation de l'attaque l'instant où la hache est légèrement "coupée" c'est l'instant où le
## coup touche. Si tu parviens à mesurer ce temps, on l'applique ensuite à toutes les actions du défenseur (die, dodge,
## hurt) et on synchronise également l'affichage du journal et de la barre de vie avec cet instant »).
##
## ⚠️⚠️ CE N'EST PAS UNE ESTIMATION À L'ŒIL : le `.txt` de la planche FE DIT l'instant du coup, en toutes lettres. Sa
## ligne `C1A` (« Normal hit ») est l'ordre donné au moteur de faire porter le coup, et elle est encadrée par `C15`
## (« Slight vibration of screen ») et `C1F` (« Play hit SFE ») — trois ordres qui tombent au même endroit du geste,
## juste après l'image du coup de hache. Sur le Warrior : 21 ticks sur les 57 de son attaque, soit 0,368 du clip.
##
## ⚠️⚠️ ET C'EST UNE PART DU GESTE, PAS UNE DURÉE : le geste joué dans un duel n'a pas toujours la même longueur (une
## classe a son propre nombre d'images, et la cadence se règle), mais le coup porte toujours au même ENDROIT du geste.
## C'est ce qui fait qu'une planche d'une autre classe tombe juste sans qu'on ait à la mesurer, et qu'un ralentissement
## déplace l'impact AVEC le reste de l'animation au lieu de le laisser sur place.
##
## ⭐⭐⭐⭐⭐ ET DEPUIS LE 22 DÉC. 2026, CETTE MESURE N'EST PLUS À FAIRE À LA MAIN POUR UNE AUTRE CLASSE : l'outil
## d'extraction (`Outils/animations_fe_vers_series.gd`, qui lit ce `.txt` de toute façon) écrit la part de chaque geste
## DANS la série de la classe, et le jeu la lit là EN PREMIER (`AnimationsDeCreature.part_du_coup_mesuree`). Ajouter une
## classe n'appelle donc plus aucune retouche ici.
##
## ⚠️⚠️ LA CONSTANTE CI-DESSOUS RESTE, ET ELLE SERT ENCORE : c'est le REPLI d'une série qui ne dit rien — la série du
## Warrior n'a pas encore été réextraite, et une planche faite à la main ne portera jamais cette mesure. Elle dit le mode
## 1 du Warrior, la seule classe extraite : 21 ticks sur ses 57 (voir `PopupDuCoup.instant_de_l_impact`, qui s'en sert, et
## qui n'attend rien du tout sur une image fixe).
const INSTANT_DU_COUP_DANS_L_ATTAQUE: float = 0.368

## ⭐⭐⭐⭐ LE MÊME INSTANT, POUR UN COUP CRITIQUE (22 déc. 2026, demande de l'auteur, en parlant de la planche d'attaque
## critique que rien ne jouait : « Celle-ci il faut qu'on la branche sur un coup critique du coup »).
##
## ⚠️⚠️ C'EST LA MÊME LECTURE, SUR LE MODE 3 DE LA PLANCHE (« Melee Critical Animation ») : sa ligne `C0A`
## (« Critical hit ») est encadrée par `C15` et `C1F`, exactement comme le mode 1 — mais elle tombe BEAUCOUP plus tard,
## après une longue prise d'élan où la hache tourne. Sur le Warrior : 58 ticks sur les 132 du geste, soit 0,4394.
##
## ⚠️⚠️ ET CES DEUX CHIFFRES DISENT CE QUE LE JEU JOUE VRAIMENT, VÉRIFIÉ SUR LA RESSOURCE : le mode 3 du `.txt` fait
## 75 images et 2,200 s, et le clip extrait en fait exactement 75 pour 2,200 s (le mode 1 : 22 images et 0,950 s, tout
## aussi juste). La lecture du `.txt` est donc bien celle du clip — c'est ce qui rend la part fiable.
##
## ⚠️ UNE CRITIQUE EST LONGUE : à la cadence du duel (0,35), ses 2,2 s durent 6,3 s à l'écran et le coup n'y porte qu'à
## 2,8 s. C'est la durée d'origine d'une critique de Fire Emblem ; ⚠️ c'est `VITESSE_DES_ANIMATIONS_DANS_LE_DUEL` qu'on
## relève pour la raccourcir, et elle vaut alors pour les deux gestes à la fois (voir `PART_DE_L_IMPACT`, dans
## `PopupDuCoup`, qui choisit entre les deux parts).
##
## ⭐⭐⭐⭐ ET LES DEUX GESTES LANCÉS, MESURÉS LE 22 DÉC. 2026 (aucune constante ici : l'outil les écrit dans la série) :
##   • le mode 5 du Warrior (`attack_ranged`) est une INCANTATION (`C05 #Call spell…`, la hache s'élève puis les images
##     refluent) et son `.txt` NE MARQUE AUCUN COUP — le sort porte le coup dans sa propre planche. La mesure se lit
##     alors sur le lancement du sort : 9 ticks sur 17, soit 0,529 ;
##   • son mode 6 (`attack_critical_ranged`) marque, lui, une « Critical hit » à 25 ticks sur 33, soit 0,758 — TRÈS loin
##     des 0,439 du contact, ce qui est normal : la critique lancée prend tout son temps de charge avant de frapper.
const INSTANT_DU_COUP_DANS_L_ATTAQUE_CRITIQUE: float = 0.439

## ⭐⭐⭐⭐ LA DISTANCE AU CONTACT, EN CASES (22 déc. 2026, règle donnée par l'auteur : « exactement dès qu'on est à plus
## d'une case »).
##
## ⚠️⚠️ ELLE DÉCIDE QUEL GESTE JOUE UN COUP : à cette distance ou moins, l'arme frappe (le mode 1 de la planche FE) ;
## au-delà, elle est LANCÉE (le mode 5, et le mode 6 pour la critique). C'est exactement la logique de Fire Emblem, où le
## choix du dessin suit la PORTÉE de l'attaque et non l'arme elle-même : la même hache frappe au contact et se jette à
## deux cases, et c'est ce qui fait qu'une seule créature a besoin de deux gestes.
##
## ⚠️⚠️ À NE PAS CONFONDRE AVEC LA PORTÉE D'UNE ARME (`FicheItem.portee`, et `PORTEE_DU_CORPS_A_CORPS` dans
## `PopupDuCoup`) : celles-là disent jusqu'où une arme ATTEINT — une lance porte à deux cases sans cesser d'être une arme
## de contact —, celle-ci dit à partir de quand le DESSIN change. Les deux notions coexistent, et les mélanger ferait
## jouer un lancer à une lance qui pique.
const CASES_DU_CONTACT: int = 1

## ⭐⭐⭐ LE DÉLAI ENTRE DEUX IMPACTS D'UN MÊME SORT (16 déc. 2026, demande de l'auteur : « j'aimerais en mode
## classique on puisse afficher plusieurs impacts avec un court délai entre eux sur certains sorts »).
##
## Un pouvoir qui déclare `FicheCapacite.nombre_d_impacts` > 1 pose le MÊME effet plusieurs fois de suite, à cette
## cadence : une pluie de météores, une volée d'éclairs.
##
## ⚠️⚠️ PUREMENT VISUEL, comme `projectiles_par_cible` sur le plateau : ce délai ne change AUCUNE règle — ni les
## coups portés, ni les jets, ni les dégâts. Seul l'œil les compte.
##
## C'EST ICI QU'ON LE RÈGLE, et c'est la seule chose qui décide de leur cadence.
const DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE: float = 0.15

## ⭐⭐⭐ L'ÉCART ENTRE DEUX IMPACTS D'UN MÊME SORT (16 déc. 2026, demande de l'auteur, ses mots : « Est-ce qu'il est
## possible quand on joue plusieurs impacts de leur mettre de légers offsets après le premier (premier centré et
## après un petit offset en x/y de 5 à 15 pixels pour commencer) ? »).
##
## Le PREMIER impact tombe au centre EXACT — rien ne change donc pour un pouvoir à un seul impact, ni pour l'image
## du sort lui-même. Chacun des suivants est décalé d'un peu dans les DEUX axes, entre ces deux bornes, avec un
## signe tiré au sort : c'est ce qui fait qu'une salve se VOIT. Sans cela, tous les impacts tomberaient l'un sur
## l'autre, et le nombre d'impacts ne se lirait pas.
##
## ⚠️ PUREMENT VISUEL, comme le nombre d'impacts lui-même. C'EST ICI QU'ON LE RÈGLE, et nulle part ailleurs.
const OFFSET_MIN_ENTRE_LES_IMPACTS_EN_CLASSIQUE: float = 15.0
const OFFSET_MAX_ENTRE_LES_IMPACTS_EN_CLASSIQUE: float = 25.0

# ⭐⭐⭐ LA SURPRISE D'UN COMBAT — LES QUATRE SEUILS, ET DEUX FAÇONS DE LA JET. C'est ICI qu'on les règle.
#
# HORS D'UN DONJON (la route, un lieu, un événement) — demande de l'auteur, 10 déc. 2026, mot pour mot :
#   « avant le début du combat (au moment de son initialisation dès que le moteur connaît le tirage) on effectue
#   le jet suivant 1d20 + perception (meilleur membre du groupe) - discretion (moins bon membre des adversaires)
#   -> si résultat < 3 le groupe est surpris, si résultat > 17 les monstres sont surpris »
#   • sous le seuil bas  → LE GROUPE est pris de court ;
#   • au-dessus du seuil haut → LES ENNEMIS sont pris de court ;
#   • entre les deux → personne, la manche de planification commence normalement.
# ⭐ C'est exactement ce que dit la fiche de la compétence Perception, écrite bien avant : « Evite la surprise
# lors des combats en extérieur ». La Discrétion des adversaires, elle, est celle du PLUS MALADROIT : c'est lui
# qui trahit la troupe (voir ReglesCombat.get_plus_mauvais_score_competence).
#
# DANS UN DONJON : un 1d100 NU (10 % / 10 %), la règle d'origine — décision de l'auteur : « en donjon je ne sais
# plus je crois que c'est un simple % +- c'est bien comme ça ».
const SURPRISE_EXTERIEUR_SEUIL_GROUPE: int = 3
const SURPRISE_EXTERIEUR_SEUIL_ENNEMIS: int = 17
const SURPRISE_DONJON_SEUIL_GROUPE: int = 10
const SURPRISE_DONJON_SEUIL_ENNEMIS: int = 90

# ⭐⭐⭐ LA CONNAISSANCE D'UN ADVERSAIRE : LES QUATRE SEUILS, EN FORMULES (demande de l'auteur, 8 déc. 2026,
# mot pour mot) :
#
#   « Seuil 1: DD = 10 + niveau du monstre (nom + stats affichés): texte du log XXX identifie gobelin
#     Seuil 2: DD = 14 + niveau du monstre (pv_max uniquement)
#     Seuil 3: DD = 18 + niveau (pv_actuels, pouvoirs/capacités)
#     Seuil 4: DD = 22 + niveau (résistances & réductions + RM/DIS) »
#
# ⚠️ ÉCRITS EN FORMULES, ET C'EST L'INTÉRÊT : `niveau` est le niveau du MONSTRE, et c'est le moteur de
# formules (`Formules.valeur`) qui le remplace — le même que pour les progressions de classe. On règle
# donc un seuil ICI, entre deux essais, sans toucher au code.
#
# ⚠️⚠️ L'ORDRE EST CELUI DES SECTIONS de `DescriptionAdversaire` : le premier seuil ouvre la première
# section, le deuxième la deuxième, et ainsi de suite. Ajouter une section demande donc un seuil ici, et
# réciproquement.
const IDENTIFICATION_SEUILS: Array[String] = ["10 + niveau", "14 + niveau", "18 + niveau", "22 + niveau"]

## ⭐⭐⭐ TOUT L'ÉQUILIBRAGE DE L'IDENTIFICATION — LES QUATRE RÉGLAGES, ET OÙ ILS SONT.
## L'auteur veut pouvoir tout régler au même endroit (« c'est plus facile de tout réunir dans des
## constantes pour l'équilibrage ensuite ») : ce commentaire est cette table des matières, pour qu'aucun
## ne se perde dans un fichier de deux mille lignes.
##   • `IDENTIFICATION_SEUILS` (juste au-dessus) : les quatre DD, en formules citant `niveau` ;
##   • `DELAI_IDENTIFICATION_HEURES` (ci-dessous) : le délai avant de pouvoir retenter sur le même objet ;
##   • `PRIX_TEMPLE_IDENTIFICATION` (« LE TEMPLE », plus bas) : ce que le prêtre prend par objet ;
##   • `COULEUR_OBJET_IDENTIFIE` (`Scenes/Hub/popup_fiche_perso.gd`) : la teinte du nom reconnu — la seule
##     des quatre qui soit de la présentation, donc la seule qui vive dans un écran.
## ⚠️ LE PRIX EST DANS LA LISTE DU TEMPLE PARCE QUE L'AUTEUR L'A TRANCHÉ AINSI (« ajouter le cout de
## l'identification à la liste déjà dans constants.gd ») : une liste de prix qui ne dit pas tous les prix
## est une liste qui ment. Le DÉLAI, lui, n'est pas un tarif — c'est une règle de jeu, et il reste avec
## les seuils qu'il sert.
## ⚠️ LE DÉLAI SE COMPTE SUR L'HORLOGE DU JEU (`TempsJeu.get_minutes_totales()`) : le même repère que les
## autels et les réassorts de boutique — pas une montre réelle.
const DELAI_IDENTIFICATION_HEURES: float = 24.0
const INVENTORY_SLOTS: int = 30

## ⭐⭐⭐⭐⭐ LA TEINTE DES CASES QUI COÛTENT PLUS CHER QU'UN SOL ORDINAIRE (23 déc. 2026).
##
## ⚠️⚠️ ELLE EXISTAIT DÉJÀ, MAIS EN DUR DANS LE DESSIN DE L'ÉCRAN TACTIQUE (`combat_tactical.gd`, le brun des
## terrains difficiles). Elle devient une constante réglable le jour où les terrains se mettent à porter LEUR
## PROPRE couleur (`FicheTypeDeTerrain.couleur`) : il fallait bien que la couleur d'hier ait un nom pour rester
## celle d'aujourd'hui.
##
## ⭐ ELLE SERT DONC DEUX FOIS, ET C'EST VOULU : c'est le défaut d'un type de terrain NEUF (celui que l'auteur
## crée dans l'inspecteur et n'a pas encore colorié), et c'est la couleur d'une case chère SANS type — un prix
## écrit à la main dans `FicheTerrainCombat.couts`. Un marais qui annonce sa couleur n'y touche pas.
const COULEUR_DU_TERRAIN_DIFFICILE := Color(0.45, 0.3, 0.15, 0.45)

## ⭐⭐⭐ LA LIMITE D'OBJETS DU SAC EN SRPG (demande de l'auteur, 21 déc. 2026 : « pas de système de fatigue ni de
## charge, juste une limite d'objets dans l'inventaire », six au maximum). C'est la SEULE règle de sac de ce jeu :
## le d20 PÈSE, le d100 s'ENCOMBRE au-delà de huit objets (voir CHARGE_D100_ENCOMBRE), le SRPG COMPTE — et ne compte
## que le sac, un objet équipé en sortant comme en d100 (voir Charge.get_charge). La fiche la lit sous la ligne qui
## remplace la charge, « Inventaire : 3 / 6 ».
const INVENTAIRE_MAX_SRPG: int = 6

## ⭐⭐⭐ LES ÉTIQUETTES DES COMBATTANTS SUR UN DÉCOR DE COMBAT (17 déc. 2026, demande de l'auteur : « changer la
## couleur, le blanc se voit plutôt mal »). Un nom se lit sur un décor de pierre, sur une forêt, ou par-dessus le
## portrait d'un personnage : il lui faut donc SA couleur ET UN CONTOUR SOMBRE — sans quoi « un texte vert sur du
## métal vert » ne se lit pas.
##
## ⭐⭐ ELLES VIVENT ICI, avec le reste des réglages : les étiquettes du plateau tactique ET la vignette d'un
## personnage les LISENT — une seule ligne règle donc les deux écrans.
##
## ⚠️⚠️ À NE PAS CONFONDRE avec les couleurs du JOURNAL, un peu plus bas (`COULEUR_NOM_JOUEUR`, `COULEUR_NOM_ENNEMI`,
## `COULEUR_NOM_CAPACITE`) : celles-ci colorent un NOM DANS UN TEXTE, celles-là une ÉTIQUETTE POSÉE SUR LE DÉCOR du
## combat. Les deux familles ne se règlent pas ensemble.
const COULEUR_ETIQUETTE_HEROS: Color = Color(0.55, 1.0, 0.6)
const COULEUR_ETIQUETTE_ENNEMI: Color = Color(1.0, 0.62, 0.55)
## L'ÉPAISSEUR DU CONTOUR NOIR d'un nom posé sur un décor (voir les deux couleurs ci-dessus).
const CONTOUR_DES_ETIQUETTES: int = 4

## ⭐⭐⭐ LE RYTHME DU TOUR D'UN MONSTRE SUR LE PLATEAU TACTIQUE (16 déc. 2026, demande de l'auteur, mot pour mot :
## « quand un ennemi agit, j'aimerais qu'on ralentisse un peu la vitesse des animations (projectiles) et j'aimerais
## qu'on ait besoin de cliquer entre chaque action (quand le log affiche le texte de l'action) comme en mode
## classique, pour le moment les ennemis enchaînent leurs actions sans repos »).
##
## ⚠️⚠️ LE CLIC QUI SÉPARE SES ACTIONS EST DEVENU UN RÉGLAGE (17 déc. 2026, voir `CLIC_A_CHAQUE_ACTION` plus bas) :
## quand il est allumé — le défaut — le tour d'un monstre s'arrête après son ACTION et attend le clic du joueur,
## même signal, même indicateur que l'écran classique (voir combat_tactical.gd::_attendre_le_repos). ⚠️ À lui seul,
## ce clic est le SEUL de son tour : son déplacement n'en demande plus, il laisse seulement passer
## `PAUSE_ENTRE_LES_ACTIONS`.
##
## Le SEUL temps qui reste écrit : le battement avant qu'un monstre se mette à jouer, pour qu'on ait le temps de
## lire « Au tour de X ». Tout le reste de son tour attend un clic.
const PAUSE_DE_L_IA: float = 0.45

## ⭐⭐⭐ LE CLIC ENTRE LES ACTIONS, ET CE QUI LE REMPLACE (17 déc. 2026 — demande de l'auteur, mot pour mot : « mettre
## une option dans constants.gd pour activer/désactiver le clic à chaque action » et « mettre une constante en
## secondes lorsque le clic est désactivé pour séparer les actions de chacun »).
##
##   • `CLIC_A_CHAQUE_ACTION` à `true` — LE DÉFAUT, ET RIEN NE CHANGE : chaque action attend le clic du joueur, dans
##     le couloir comme sur la grille ;
##   • à `false` : les actions s'enchaînent toutes seules, séparées par `PAUSE_ENTRE_LES_ACTIONS` secondes.
##
## ⚠️⚠️ SUR LA GRILLE, LE TOUR D'UN HÉROS N'EST JAMAIS AUTOMATISÉ (ses mots : « A la différence du classique le tour
## des personnages est en séquentiel donc on n'automatise que le tour des adversaires ») : le joueur y mène son
## personnage — déplacement, action, « Fin du tour ». Seuls les ADVERSAIRES jouent seuls, et seulement quand cette
## constante est éteinte.
## ⚠️ Dans le COULOIR, il n'y a pas cette distinction : c'est un seul flux, joueurs et créatures mêlés, et l'option
## vaut donc pour tout le monde.
const CLIC_A_CHAQUE_ACTION: bool = true

## ⭐⭐⭐ CE QUI SÉPARE DEUX ACTIONS QUAND LE CLIC EST ÉTEINT (voir ci-dessus), en SECONDES.
##
## ⚠️ ELLE SERT AUSSI SUR LA GRILLE QUAND LE CLIC EST ALLUMÉ : c'est le battement qui sépare le DÉPLACEMENT d'un
## adversaire de son action — le tour d'un adversaire ne demande plus qu'UN clic, à la fin (demande de l'auteur :
## « pour le tour d'un adversaire on doit cliquer après leur déplacement et après leur action -> possible de mettre
## un seul clic à la fin de son tour »).
const PAUSE_ENTRE_LES_ACTIONS: float = 1.5

## ⭐⭐⭐ LES DEUX VITESSES DES ANIMATIONS DE COMBAT, CÔTE À CÔTE (17 déc. 2026 — demande de l'auteur : « tu peux
## regarder s'il y a une valeur qui gère aussi la vitesse des animations en tactique ? Si oui tu peux la mettre avec
## VITESSE_DES_ANIMATIONS_EN_CLASSIQUE ? », puis « renomme en "tactique" et inclus les animations des joueurs
## également »).
##
## ⚠️⚠️ ELLES SE RÈGLENT SÉPARÉMENT PARCE QUE CE SONT DEUX ÉCRANS, PAS DEUX CAMPS : chacune ralentit TOUT LE MONDE
## chez elle — les créatures comme les héros. C'était l'inverse avant le 17 déc. 2026 : le plateau ne ralentissait
## que le tour des MONSTRES, et l'auteur a tranché — il ne voyait pas pourquoi on avait séparé.
##   • `VITESSE_DES_ANIMATIONS_EN_TACTIQUE` — SUR LA GRILLE : effets de pouvoir, projectiles ET coups portés.
##   • `VITESSE_DES_ANIMATIONS_EN_CLASSIQUE` — DANS LE COULOIR : les mêmes effets, posés par l'autre écran.
##
## 1 est la vitesse d'origine, PLUS PETIT EST PLUS LENT ; mettre 1 rend la vitesse d'origine à l'écran concerné.
##
## ⚠️⚠️ ELLES NE TOUCHENT QUE LES EFFETS ET LES PROJECTILES (les VFX), JAMAIS LE DÉPLACEMENT : la marche d'un
## sprite se paie en `DUREE_PAR_CASE` (combat_tactical.gd), et la vitesse d'une créature en cases
## (`FicheEntite.get_pixels_par_seconde`) est une statistique de fiche — aucune des deux ne lit ces constantes.
##
## ⚠️⚠️ LES DEUX RALLONGENT AUSSI LA VIE DE LEUR EFFET, par la règle partagée `EffetsVisuels.duree_a_vitesse` : un
## effet ralenti qui disparaîtrait à l'heure d'avant se ferait couper au milieu.
const VITESSE_DES_ANIMATIONS_EN_TACTIQUE: float = 0.65
const VITESSE_DES_ANIMATIONS_EN_CLASSIQUE: float = 0.65

## ⭐⭐⭐ CE QUI REND UNE CIBLE INDIGNE D'UN POUVOIR, POUR L'IA : sa résistance à l'ÉLÉMENT DE TOUCHE du pouvoir, en
## POUR CENT. Le classeur écrit la même règle dans ses fonctions de ciblage (`GameScripts.bas` : GetDamageTarget,
## GetStatusTarget, GetDebuffTarget, GetDeathspellTarget) — la cible n'est RETENUE que si
## `Cells(party, HitElem) >= 0.5`, c'est-à-dire si elle encaisse AU MOINS LA MOITIÉ de ce que le pouvoir lui envoie.
## Au-delà, l'IA ne la vise JAMAIS : et s'il ne reste alors personne dans toute l'équipe, elle repart à
## « PowerSelection », donc elle essaie un AUTRE pouvoir (voir IaDeMonstre.pouvoir_du_tour).
##
## ⚠️ 50 est la règle du classeur, mot pour mot (son « 0.5 »). Un nombre plus GRAND rend l'IA moins difficile ; à
## 100 elle ne refuserait plus que les immunités franches, ce que le classeur ne fait pas.
const RESISTANCE_QUI_ECARTE_UNE_CIBLE: int = 50

## ⭐⭐⭐ LE SEUIL D'UN RENFORT POUR L'IA, ET CE QUI LE FAIT BAISSER (18 déc. 2026 — demande de l'auteur, ses mots :
## « on peut passer le seuil à 70 - 20 par effet positif déjà sur la créature, ce qui réduit les chances d'un
## deuxième puis d'un troisième, mais la priorité revient à 70 % si elle subit un dispel »).
##
## La règle : le seuil vaut SEUIL_DE_RENFORT moins ECART_PAR_EFFET_POSITIF par effet FAVORABLE DÉJÀ PORTÉ — donc
## 70, 50, 30, 10, puis 0 (plus aucun renfort). L'IA continue de tirer AU POIDS lequel de ses renforts elle tente
## (voir IaDeMonstre.tirer_selon_poids) : ces deux nombres décident SI elle tente, pas lequel — et c'est voulu,
## l'auteur augmente le poids des sorts qu'il juge importants plutôt que de leur donner un tour de faveur.
##
## ⭐⭐ UN SEUIL COMPTÉ VIVANT VAUT MIEUX QU'UN PLAFOND ÉCRIT : la créature dépouillée par un dispel retrouve ses
## 70 % au tour suivant, parce que le compte se refait à chaque tour et que rien n'en est gardé en mémoire
## (IaDeMonstre.effets_positifs_en_cours). Un « deux renforts par combat » l'aurait laissée épuisée pour de bon.
##
## ⚠️ CE QUI COMPTE COMME « EFFET FAVORABLE » SE LIT SUR LA FICHE, jamais ici (FicheEntite.get_effets_actifs : un
## effet de BOOST ou de SOIN est favorable, et pour un état c'est le CATALOGUE qui tranche — Statut.positif). Le
## SOIN garde ses seuils à lui (45 % pour soi, 40 % pour un allié) : cette règle-ci ne concerne que les renforts.
const SEUIL_DE_RENFORT: int = 70
const ECART_PAR_EFFET_POSITIF: int = 20

# ==============================================================================
# LA CRÉATURE INVOQUÉE — QUI LA MÈNE
# ==============================================================================
## ⭐⭐⭐ QUI PILOTE UNE CRÉATURE QU'ON VIENT D'INVOQUER (21 déc. 2026 — demande de l'auteur, ses mots : « je préfère
## (a) et (b) dans un premier temps, en insérant un bool qu'on peut désactiver si on veut avoir le contrôle manuel
## (pour certains cas et/ou debug ou si changement d'avis au moins ça demandera aucun changement juste la valeur à
## changer sur true/false) »).
##
## ⚠️ LES DEUX COMPORTEMENTS EXISTENT ET SONT ÉPROUVÉS : cette constante ne les remplace pas, elle CHOISIT. La
## créature entre dans l'ordre du tour dans les deux cas — ce qui change est QUI décide de son tour.
##
## VRAI (le défaut) — ELLE SE JOUE TOUT SEUL, la voie « b » de l'auteur : « gérée elle-même par son IA mais ciblant
## les adversaires et considérant les joueurs en alliés ». Rien à écrire pour cela : l'écran ne connaît que des
## CAMPS (voir PlateauTactique et GameConstants.CampTactique), et « la cible la plus proche » comme « les cibles à
## portée » SAUTENT les mêmes camps. Un allié posé au camp des héros se bat donc pour eux sans une ligne de plus —
## et les créatures d'en face le voient comme une cible, exactement comme un héros.
##
## FAUX — LE JOUEUR LA COMMANDE, la voie « a » : elle ouvre SA main au lieu de jouer seule (ses boutons, ses cibles
## rouges, son déplacement), comme un héros de la troupe. Voir CombatTactical._ouvrir_la_main, le seul endroit qui
## tranche entre la main du joueur et l'IA.
##
## ⚠️⚠️ AUJOURD'HUI, LA VOIE MANUELLE NE VAUT QUE POUR LA GRILLE (21 déc. 2026) : le plateau tactique ouvre la main
## du joueur à tout ce qu'il commande (voir `CombatTactical._ouvrir_la_main`), tandis que le COULOIR n'a pas d'écran
## de planification pour une créature invoquée — sa manche se planifie pour les héros, à l'avance. Un allié du
## couloir joue donc TOUJOURS par l'IA, et sa voie manuelle sera un ajout, pas un réglage. C'est écrit ici plutôt que
## caché : la constante est vraie partout où la question se pose aujourd'hui, elle ne promet pas plus.
##
## ⚠️ LA VALEUR À TOURNER EST CELLE-CI, ET RIEN D'AUTRE : ni les données, ni les fiches, ni le catalogue.
const L_INVOQUE_EST_MENE_PAR_L_IA: bool = true

# ==============================================================================
# LES FORMES DE ZONE — DE COMBIEN L'EXPLOSION SE RESSERRE
# ==============================================================================
## ⭐⭐⭐ LE BOUTON À TOURNER POUR L'EXPLOSION (15 déc. 2026, demande de l'auteur : « pour l'explosion c'est presque
## nickel je réduirais un poil l'élargissement de la zone dans ta formule (à tester) »).
##
## L'explosion garde les cases dont le centre tombe dans un cercle (dx² + dy² <= taille²) ; cette marge se retire du
## rayon AU CARRÉ, donc elle ABAT LES COINS et resserre la forme. Plus elle est grande, plus l'explosion se rapproche
## du losange ; à 0, elle redevient le cercle le plus large possible. C'est le seul nombre à changer pour régler ça.
## ⚠️ ET ELLE EST PLAFONNÉE POUR QUE L'EXPLOSION NE DISPARAISSE JAMAIS : la case visée y reste toujours, même sur
## une explosion de taille 1 avec une marge énorme — sans ce plancher, la formule exclurait jusqu'au centre.
const EXPLOSION_MARGE_DE_RAYON: int = 2

# ==============================================================================
# LES COULEURS DU JOURNAL — UNE palette, pour tout le monde
# ==============================================================================
## ⭐⭐⭐ DÉCISION DE L'AUTEUR (14 déc. 2026) : « Le module écrit déjà en couleur […] plus propre à terme et
## rendra les mêmes couleurs quel que soit l'utilisateur final. » Autrement dit, c'est le MODULE PARTAGÉ qui
## rédige les phrases du journal ET leur mise en forme : un piège, un autel, un sort et un coup d'épée se lisent
## donc de la même façon.
##
## ⚠️⚠️ LA PALETTE VIT ICI, UNE FOIS, ET NULLE PART AILLEURS : elle était recopiée dans l'écran de combat, et
## deux écrans qui recopient la même couleur finissent par ne plus se ressembler. Qui veut une teinte du journal
## la change ici.
const COULEUR_DEGATS := Color.CRIMSON                    # Rouge       : ce qui blesse
const COULEUR_SOIN := Color.LIME_GREEN                   # Vert        : ce qui rend des points de vie
const COULEUR_DEBUFF := Color.ORANGE                     # Orange      : ce qui affaiblit
const COULEUR_BUFF := Color.DODGER_BLUE                  # Bleu        : ce qui renforce
const COULEUR_MISS := Color(0.52, 0.60, 0.72)            # Gris-bleu   : ce qui rate — franchement plus sourd que le texte des jets, pour qu'un raté se repère d'un coup d'œil
const COULEUR_NOM_JOUEUR := Color(0.42, 0.90, 0.45)      # Vert        : les héros du groupe
const COULEUR_NOM_ENNEMI := Color(0.36, 0.78, 1.00)      # Bleu/cyan   : les monstres
const COULEUR_NOM_CAPACITE := Color(0.72, 0.68, 1.00)    # Violet clair : sorts et capacités
const COULEUR_SEPARATEUR_LOG := Color(0.62, 0.62, 0.70)  # Gris clair  : les séparateurs de round

## ⭐⭐⭐ LE DÉFAUT DU PROJET : l'écran de combat qu'ouvre une configuration qui ne dit RIEN de son mode. Les DEUX
## scènes existent CÔTE À CÔTE — celle-ci ne remplace jamais l'autre — mais depuis le 21 déc. 2026 c'est le MODE de
## la configuration (classique / tactique / stratégique, voir `ModeDeCombat`) qui décide : cette constante ne sert
## plus qu'aux fichiers qui n'en parlent pas encore.
##
## ⚠️⚠️ LE PLATEAU NE SAIT PAS ENCORE FINIR UN COMBAT : il annonce la victoire et s'arrête là — ni butin, ni
## fuite, ni retour au donjon, ni écran de fin. Le mettre à vrai sert donc à REGARDER le plateau, pas encore à
## mener une campagne.
const COMBAT_SUR_LE_PLATEAU: bool = true

## ⭐⭐⭐ LES TROIS FAÇONS DE JOUER UN COMBAT (21 déc. 2026, décision de l'auteur) : l'écran d'origine, le plateau
## tactique, et le STRATÉGIQUE — le style « Fire Emblem / Shining Force » : des unités par camp, sans les
## emplacements d'une rencontre, sur une carte dessinée.
##
## ⚠️⚠️ C'EST UNE ÉCHELLE, ET C'EST VOULU : le mode stratégique, c'est LA TACTIQUE PLUS DEUX DÉBLOCAGES — le nombre
## d'unités par camp (voir PLAFOND_DE_MONSTRES et PLAFOND_DE_LA_TROUPE) et les animations de combat. Un mode qui
## « ajoute » se relit d'un coup d'œil ; trois modes qui se contredisent, non. Les deux premiers, eux, sont deux
## ÉCRANS différents (l'original et le plateau), pas deux degrés du même.
##
## ⚠️ ET LE STRATÉGIQUE SE JOUE SUR LE MÊME ÉCRAN QUE LA TACTIQUE : ce qui le distingue, ce sont ses DÉBLOCAGES et
## ses DONNÉES (une `FicheMission` : sa carte, ses deux camps, ses positions, son objectif), jamais une seconde copie
## des règles — deux écrans qui recopient la même résolution finissent par ne plus jouer le même jeu, et c'est toute
## la raison d'être de `JournalDeCombat`.
enum ModeDeCombat {
	CLASSIQUE,     ## L'écran d'origine : la troupe d'un côté, cinq emplacements de monstres de l'autre
	TACTIQUE,      ## Le plateau : la troupe contre une rencontre, chacun déployé selon sa distance
	STRATEGIQUE,   ## Le plateau PLUS les deux déblocages : le nombre d'unités, et les animations de combat
}

## ⭐⭐⭐ LES DEUX PLAFONDS QUE LE MODE STRATÉGIQUE LÈVE (21 déc. 2026, l'auteur : « le mode stratégique vient en
## supplément juste débloquer les limitations du nombre d'unités et ajouter le système d'animations »).
##
## ⚠️⚠️ ILS VIVENT ICI, AVEC LES AUTRES RÉGLAGES DU JEU, ET PAS DANS L'ÉCRAN QUI LES APPLIQUE : c'est ce que l'auteur
## édite pour régler son jeu, et une rencontre de donjon, un écran de mise au point et une mission doivent parler du
## MÊME cinq et du MÊME six.
const PLAFOND_DE_MONSTRES: int = 5
const PLAFOND_DE_LA_TROUPE: int = 6

## LE MODE QUE LA CONSTANTE CI-DESSUS IMPLIQUE : c'est la réponse d'une configuration qui ne dit RIEN de son mode.
static func mode_de_combat_par_defaut() -> int:
	return ModeDeCombat.TACTIQUE if COMBAT_SUR_LE_PLATEAU else ModeDeCombat.CLASSIQUE


## ⭐⭐⭐ LES DEUX QUESTIONS QU'UN ÉCRAN SE POSE SUR UN MODE (21 déc. 2026) : ce mode joue-t-il sur le plateau, et les
## plafonds d'unités tombent-ils ?
##
## ⚠️⚠️ ELLES VIVENT ICI POUR QU'AUCUN ÉCRAN NE RÉÉCRIVE LA RÈGLE À SA FAÇON : le jour où un quatrième mode arrive,
## c'est cette fonction-là qu'on relit, et il n'y a qu'un endroit à corriger.
static func joue_sur_le_plateau(mode: int) -> bool:
	return mode == ModeDeCombat.TACTIQUE or mode == ModeDeCombat.STRATEGIQUE


static func les_plafonds_tombent(mode: int) -> bool:
	# ⭐⭐⭐ LES DEUX MODES À PLATEAU LÈVENT LES PLAFONDS (règle de l'auteur, 21 déc. 2026 : « mode tactique : défaut à
	# 6/6 […] réglage possible (pas de maxi) ; mode stratégique : défaut à 6/6 […] réglage possible (pas de maxi) »).
	#
	# ⚠️⚠️ CE N'EST PAS QU'UNE QUESTION DE CURSEUR : c'est ici que l'écran du plateau décide combien de groupes d'une
	# rencontre il LIT (`combat_tactical._la_rencontre` : au-delà de `PLAFOND_DE_MONSTRES`, il n'en prenait que cinq). Un
	# essai réglé à huit groupes en tactique se faisait donc couper à cinq DANS le combat. Les deux modes qui se jouent
	# sur le plateau lisent maintenant tout ce qu'on leur donne ; le classique, lui, garde les plafonds du jeu — une
	# rencontre de donjon tient dans son écran, c'est tout son principe.
	return mode == ModeDeCombat.TACTIQUE or mode == ModeDeCombat.STRATEGIQUE


## ⭐ LES NOMS DES MODES, POUR CE QUI SE MONTRE À L'ÉCRAN (21 déc. 2026) : l'arène s'en sert pour dire ce qu'elle
## s'apprête à jouer. ⚠️ CE SONT LES MÊMES MOTS QUE LA LISTE DE `ConfigurationPartie.mode_de_combat` — deux libellés
## qui divergeraient seraient pires que pas de libellé du tout.
static func nom_du_mode(mode: int) -> String:
	match mode:
		ModeDeCombat.CLASSIQUE:
			return "Classique (couloir)"
		ModeDeCombat.TACTIQUE:
			return "Tactique"
		ModeDeCombat.STRATEGIQUE:
			return "Stratégique"
	return "Inconnu (%d)" % mode


## ⭐⭐ CE QU'IL FAUT FAIRE POUR GAGNER UNE MISSION (21 déc. 2026). ⚠️ UN SEUL EST JUGÉ AUJOURD'HUI, exactement
## comme le plateau en juge un : METTRE L'ADVERSAIRE À TERRE (voir `CombatTactical._annoncer_la_fin`). Les autres —
## survivre, tenir un point, protéger quelqu'un — s'ajouteront À LA FIN de cet énuméré le jour où l'écran saura les
## juger ; jamais au milieu, c'est la règle des énumérés de ce projet.
enum ObjectifDeMission {
	BALAYER,   ## Mettre l'adversaire à terre : la fin de combat d'aujourd'hui, et elle vaut pour toute mission
}


## ⭐⭐⭐ LES MOMENTS OÙ UNE MISSION PEUT DÉCLENCHER QUELQUE CHOSE (21 déc. 2026, demande de l'auteur : « comme on a des
## triggers que tu as cités, il faut passer la variable de la mission en dictionnaire (array[trigger, script]) »).
##
## ⚠️⚠️ CHACUN DE CES MOMENTS EXISTE DÉJÀ DANS LE DÉROULÉ DU COMBAT — l'écran tactique les traverse tous — et le travail
## d'un patron de mission est de se BRANCHER dessus, jamais d'inventer un second déroulé. C'est ce qui rend cette liste
## honnête : on n'ajoute pas un moteur, on NOMME des instants qui ont déjà lieu.
##
## ⚠️ ON AJOUTE À LA FIN (la règle des énumérés de ce projet) : un déclencheur rangé au milieu changerait la VALEUR de
## tous ceux qui le suivent, et les missions déjà écrites joueraient autre chose sans que personne ne l'ait demandé.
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


## ⭐ LE LIBELLÉ D'UN DÉCLENCHEUR, POUR CE QUI SE MONTRE À L'ÉCRAN (même règle que `nom_du_mode` : les mots affichés
## vivent ici, à un seul endroit, et l'écran ne les réinvente pas).
static func nom_du_declencheur(declencheur: int) -> String:
	match declencheur:
		DeclencheurDeMission.DEBUT_DE_COMBAT:
			return "Début du combat"
		DeclencheurDeMission.DEBUT_D_UN_TOUR:
			return "Début d'un tour"
		DeclencheurDeMission.FIN_D_UN_TOUR:
			return "Fin d'un tour"
		DeclencheurDeMission.UNE_CREATURE_MEURT:
			return "Une créature meurt"
		DeclencheurDeMission.UNE_CREATURE_ARRIVE:
			return "Une créature arrive sur une case"
		DeclencheurDeMission.UNE_ZONE_ENVAHIE:
			return "Une zone est envahie"
		DeclencheurDeMission.OBJECTIF_CHANGE:
			return "L'objectif change"
		DeclencheurDeMission.UN_NOMBRE_DE_TOURS:
			return "Un nombre de tours est atteint"
	return "Inconnu (%d)" % declencheur


## L'écran de combat de la partie, selon le mode. ⭐ Un seul endroit décide : GameState.lancer_combat, par où
## passent le donjon, la carte du monde et l'écran de mise au point.
##
## ⚠️ SANS ARGUMENT — ou avec un mode négatif —, LA RÉPONSE EST CELLE D'AVANT : c'est la constante de l'auteur qui
## parle, et tout ce qui lisait cette porte hier continue de lire exactement la même chose.
static func ecran_de_combat(mode: int = -1) -> String:
	var choisi := mode if mode >= 0 else mode_de_combat_par_defaut()
	return BATTLE_SCREEN_TACTIQUE if joue_sur_le_plateau(choisi) else BATTLE_SCREEN
## ⭐⭐⭐ COMBIEN DE FOIS ON RELANCE UN TIRAGE POUR QU'UNE CLASSE S'OUVRE (demande de l'auteur, 12 déc. 2026 :
## « en méthode roll il est possible de ne pas avoir les prérequis pour aucune classe — [relancer] afin
## d'avoir toujours au minimum une classe accessible »).
##
## ⚠️ C'est une BORNE, pas un nombre de tirages garanti : la boucle s'arrête au PREMIER tirage qui ouvre une
## classe (voir CreationPersonnage._rouler_tirage_ouvert). Et si le catalogue n'en permet aucun — des
## exigences plus hautes que ce que les dés d'une partie peuvent donner — elle rend le dernier tirage plutôt
## que de tourner sans fin : la ligne rouge de l'écran d'entraînement dit alors ce qui manque.
const TIRAGES_MAX_POUR_UNE_CLASSE: int = 200
## ⭐⭐⭐ LES DEUX FACTEURS QUI FERAIENT PASSER LE JEU AU TEMPS RÉEL (préparation, 12 déc. 2026) : le projet
## est un crawler au tour par tour, et ces deux-là servent une ÉVENTUALITÉ — un action-RPG bâti sur le même
## moteur (voir `FicheEntite.vitesse_cases`, `FicheItem.range_squares`, `FicheCapacite.range_squares`).
##
## ⚠️⚠️ CE COMMENTAIRE DISAIT « RIEN NE LES LIT AUJOURD'HUI » — C'EST FAUX : `PIXELS_PAR_CASE` est lu à chaque
## conversion case ↔ pixel par le plateau tactique (`Engine/tactique/plateau_tactique.gd`) et par
## `combat_tactical.gd`, et `pixels_de_cases` sert à la vitesse des fiches ; `SECONDES_PAR_ROUND` est lu par cette
## même conversion (`FicheEntite`). ⭐ L'éventualité, elle, tient toujours : ces deux constantes ne font pas un
## temps réel — c'est la GRILLE EN PIXELS qui existe aujourd'hui, pas une horloge.
##
## ⭐ COMBIEN DE PIXELS FAIT UNE CASE : le côté d'une case des grilles (rencontres, donjons). À RÉGLER le
## jour où la grille du mode temps réel existera.
const PIXELS_PAR_CASE: float = 64.0
## ⭐⭐⭐ COMBIEN D'AFFIXES AU PLUS SUR UN MÊME OBJET (voir FicheAffixe et Affixes, la génération de préfixes
## et de suffixes) : 2 = un préfixe et un suffixe, la règle de l'usage — « Flamboyante Épée longue de la
## Furie ». C'est le PLAFOND que `Affixes.enrichir` respecte, quelle que soit l'expression de dés demandée.
const AFFIXES_MAX_PAR_OBJET: int = 2
const AFFIXES_MAX_OBJET_MAGIQUE: int = 2
const AFFIXES_MAX_OBJET_RARE: int = 3
const AFFIXES_MAX_OBJET_EPIQUE: int = 4
const AFFIXES_MAX_OBJET_MYTHIQUE: int = 5
const AFFIXES_MAX_OBJET_LEGENDAIRE: int = 6
const AFFIXES_MAX_OBJET_ARTEFACT: int = 8
const AFFIXES_MAX_OBJET_DIVIN: int = 10
## ⭐ COMBIEN DE SECONDES DURE UN ROUND : c'est le « timer » du mode temps réel. L'auteur en donne deux
## ordres de grandeur — de l'ordre de la SECONDE pour un action-RPG à la Diablo, jusqu'à 6 SECONDES pour un
## jeu à pause active où le round garde tout son sens. La valeur ci-dessous est celle du second cas : un jeu
## qui veut du temps réel pur la descend.
const SECONDES_PAR_ROUND: float = 6.0
## ⭐⭐⭐ COMBIEN DE CASES UN COMBATTANT PARCOURT DANS SON TOUR quand rien ne le déclare (demande de l'auteur,
## 13 déc. 2026, pour le combat tactique : « vitesse_cases, avec un défaut quand rien n'est déclaré »).
## Une fiche qui écrit sa `vitesse_cases` parle pour elle — c'est la règle du « 0 = je ne dis rien » —, et
## tous les héros d'aujourd'hui, qui sont muets, se déplacent donc de ce nombre de cases.
## ⚠️ C'est une valeur de DÉPART, à régler ici et nulle part ailleurs.
const CASES_DE_MOUVEMENT_PAR_DEFAUT: int = 6
## ⭐⭐⭐ LA TAILLE DE L'ARÈNE PAR DÉFAUT (13 déc. 2026) : le plateau d'un combat tactique dont le LIEU ne
## déclare aucun terrain (voir FicheTerrainCombat et TerrainsDeCombat.pour_le_lieu).
## Elle est en CASES — et à PIXELS_PAR_CASE la case, 24 × 14 font 1536 × 896 pixels sur un écran de
## 1920 × 1080 : il reste de quoi poser le panneau des actions et le journal en bas.
## ⚠️ Des valeurs de DÉPART, à régler ici et nulle part ailleurs.
const LARGEUR_ARENE_PAR_DEFAUT: int = 24
const HAUTEUR_ARENE_PAR_DEFAUT: int = 14


## ⭐⭐⭐ LA CONVERSION, À UN SEUL ENDROIT : des CASES en PIXELS. Les fiches comptent en cases — l'unité du jeu
## de plateau — et un écran en temps réel compte en pixels : c'est ici, et nulle part ailleurs, que le facteur
## s'applique. Une VITESSE, elle, a besoin des deux constantes : voir `FicheEntite.get_pixels_par_seconde`.
static func pixels_de_cases(cases: float) -> float:
	return cases * PIXELS_PAR_CASE
## ⭐⭐⭐ LA PLACE D'UNE CRÉATURE SUR LA GRILLE, EN CASES (demande de l'auteur, 13 déc. 2026 : « 2×2 pour les
## Grandes, 3×3 pour les Énormes »). C'est la traduction du GABARIT de D&D — nos fiches le portent depuis
## toujours (`FicheEntite.gabarit`, déduit du sprite à l'import) — en un rectangle de cases sur un plateau
## tactique. Le plateau, lui, ne connaît que des rectangles : c'est ici qu'on décide lesquels.
##
## ⚠️ UNE SEULE TABLE, ET ELLE EST ICI : le jour où l'auteur veut un géant plus large, il change cette
## fonction, et rien ne recopie ces nombres ailleurs.
##
##   • MOYENNE et moins (Très petite, Petite, Moyenne) : UNE case — le cas de tout le monde aujourd'hui,
##     donc de tous les combats actuels ;
##   • GRANDE : 2×2 (un ogre, une monture) ;
##   • ÉNORME : 3×3 (un géant) ;
##   • GIGANTESQUE : 4×4 (un dragon ancien).
##
## ⚠️ Le nombre des GIGANTESQUES est la suite logique des deux précédents, et le SEUL de ces quatre que
## l'auteur n'ait pas chiffré : c'est un choix de ma part, à corriger d'un mot s'il le voit autrement.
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
## ⭐⭐⭐ OÙ VIVENT LES SIGNES DE CHANCE (`Resources/Feats/Lucky signs`) : les dons qu'un personnage de d20
## TIRE AU SORT en arrivant, à la création comme au chargement du roster de départ. Demande de l'auteur,
## 10 déc. 2026 : « j'aimerai en d20 introduire une influence du score de chance sur les personnages. A la
## création au centre d'entraînement ou à l'initialisation du roster de base, chaque personnage tire une
## capacité parmis celles listées dans le dossier "res://Resources/Feats/Lucky signs/" ».
## ⚠️ C'EST LE DOSSIER QUI FAIT LE CATALOGUE, comme partout ailleurs dans ce projet (voir DefinitionRace,
## le catalogue des objets, les régions) : un fichier déposé là est pris, rien n'est à énumérer nulle part.
## L'auteur en ajoute et en retire autant qu'il veut (voir `SignesDeChance`).
const DOSSIER_SIGNES_DE_CHANCE: String = "res://Resources/Feats/Lucky signs"

# ⭐⭐⭐ LES TROIS RÉGIMES D'UN POUVOIR PORTÉ PAR UN OBJET (refonte du 10 déc. 2026, demande de l'auteur :
# « pour un parchemin ou une baguette contenant un sort cela oblige à dupliquer la ressource de
# capacité … ne peut-on pas faire différemment ? »). C'EST L'OBJET QUI PAIE, jamais les réserves du
# personnage — la capacité garde donc SON coût réel, sans doublon.
#
#    • REGIME_A_VOLONTE (-1) : l'objet ne paie rien, le pouvoir se lance sans fin ;
#    • REGIME_RESERVE   (0)  : chaque usage prend une charge de la RÉSERVE de l'objet
#                              (`FicheItem.charges_actuelles`) — plusieurs pouvoirs peuvent la
#                              partager, comme un bâton ;
#    • > 0                    : N usages par jour, à déclarer en formule (« 3 », « 1d4+1 »).
#
# ⚠️ Le chiffre se lit dans `FicheItem.power_use` (une formule, écrite dans les .tres) ; l'ancien
# `power_charges`, un tableau d'entiers, reste lu quand `power_use` est muet — c'est ce qui laisse les
# objets déjà écrits se comporter exactement comme avant, sans réimportation.
const REGIME_A_VOLONTE: int = -1
const REGIME_RESERVE: int = 0

## ⭐⭐⭐ LE DÉLAI D'UN PARCHEMIN RATÉ (demande de l'auteur, 9 déc. 2026 : « on pourra ajouter une option que
## les parchemins ne soient pas consommés en cas d'échec (pour l'écriture dans un grimoire, délai de 24h pour
## réessayer le même sort, pour le lancement en plein combat juste le tour de perdu sans l'objet) »).
##
## C'est le délai de la RECOPIE seulement : le même SORT ne se réessaie pas avant ces heures-là, et c'est le
## réglage `Options.get_parchemins_survivent_a_l_echec()` qui décide si l'objet survit pour le retenter. Un
## lancer raté, lui, n'attend rien : en combat il coûte le tour, et c'est tout.
##
## ⚠️ IL SE COMPTE SUR L'HORLOGE DU JEU (`TempsJeu.get_minutes_totales()`), comme le délai d'identification et
## les réassorts de boutique — pas une montre réelle. Un échec « sans option » consomme l'objet : il n'y a alors
## rien à retenter, et ce délai ne court pas.
const DELAI_REESSAI_PARCHEMIN_HEURES: float = 24.0

## ⭐⭐⭐ SE CACHER (demande de l'auteur, 8 déc. 2026) : « une action offensive depuis la cachette donne
## AVANTAGE + DÉGÂTS DOUBLÉS ». C'est le facteur appliqué aux dégâts d'un coup porté depuis la
## cachette — 2 = doublés, comme la vulnérabilité « double dégâts » de la fatigue.
const DISCRETION_MULTIPLICATEUR: int = 2
## ⭐⭐⭐ L'AVANTAGE DANS LE d100 (décision de l'auteur, 8 déc. 2026) : « ce serait plutôt −X au seuil car
## plus le seuil est bas plus c'est facile en d100 (si c'est le cas fait −10) ». C'EST le cas :
## `ReglesD100._issue_de_touche` touche quand `val >= seuil`, donc ABAISSER le seuil rend le coup plus
## facile — c'est l'équivalent exact de l'avantage du d20 (deux dés, on garde le meilleur), où l'on ne
## peut pas relancer un dé qui n'existe pas.
const DISCRETION_MALUS_SEUIL_D100: int = 10

# ⭐⭐ LES ICÔNES DE LA CARTE : une par type de lieu, nommée d'après la VALEUR de TYPE_SITE
# (« town.png », « donjon.png », « site.png »). Un lieu peut poser la sienne (`FicheSite.icone`) ; à défaut,
# c'est celle de son type qui s'affiche (voir `FicheSite.get_icone_carte`) — personne n'a donc à l'assigner
# à la main pour un lieu ordinaire.
const DOSSIER_ICONES_CARTE: String = "res://Assets/Icons/Worldmap/"

# ⭐⭐⭐ LES FONDS PAR DÉFAUT DE LA FENÊTRE D'ANIMATION DU COMBAT (21 déc. 2026, demande de l'auteur : « pour ce qui est
# des terrains par défaut (backgrounds) en combat tu pourrais spécifier une autre liste par défaut uniquement pour le
# popup d'animation (on garde la liste actuelle pour les écrans de combat autres) ? Si oui utilises le dossier
# res://Assets/Backgrounds/Battle/FE/ »).
#
# ⚠️⚠️ DEUX RÉSERVES, ET C'EST VOULU : la RÉSERVE GÉNÉRALE (`DOSSIER_FONDS_DE_COMBAT`) reste celle des autres écrans
# de combat, et elle n'a pas bougé d'un chemin. Celle-ci n'habille QUE la fenêtre d'un coup, quand ni la mission ni son
# terrain ni le lieu n'ont déclaré de fond — un plateau vu de dessus veut une vue de couloir, une fenêtre de duel veut
# un décor de rencontre, et c'est exactement la distinction que l'auteur demande.
#
# ⚠️ C'EST LE DOSSIER QUI FAIT LA LISTE, comme partout dans ce projet : l'auteur y ajoute et en retire des images
# autant qu'il veut, rien n'est à énumérer nulle part (voir `FondsDeCombat.fonds_du_popup`). Dossier absent ou vidé, la
# fenêtre reprend la réserve générale au lieu de rester sans image — le zéro du projet.
const DOSSIER_FONDS_DU_POPUP: String = "res://Assets/Backgrounds/Battle/FE/"

# ⭐⭐⭐ LE DOSSIER DE LA RÉSERVE GÉNÉRALE DES COMBATS (21 déc. 2026, demande de l'auteur : « pour les autres fonds par
# défaut ils sont listés dans fonds_de_combat.gd tu peux passer ça dans constants.gd avec un simple dossier (plutôt que
# de lister tous les fichiers un par un comme on avait fait au début : de plus je crois que c'est le dernier endroit dans
# les scripts qui liste des fichiers directement donc sensible au moindre déplacement de fichiers. En listant un dossier
# c'est une ligne à changer c'est tout) »).
#
# ⚠️⚠️ IL AVAIT RAISON, ET C'ÉTAIT BIEN LE DERNIER : ce dossier ÉTAIT une liste de vingt-quatre chemins écrits en toutes
# lettres. Renommer ou déplacer une image demandait donc de rouvrir un fichier de moteur — et l'oublier ne cassait rien
# visiblement : le fond tombait simplement dans le vide. Le dossier, lui, ne peut pas mentir.
#
# ⚠️ ELLE N'HABILLE QUE les combats qui n'ont rien capturé et dont le niveau n'a rien déclaré (voir
# `FondsDeCombat.choisir`) — donc les combats de mise au point. La fenêtre d'un coup a SA réserve, juste au-dessus.
const DOSSIER_FONDS_DE_COMBAT: String = "res://Assets/Backgrounds/Battle/PSIV/"

# ⭐⭐ LES PORTRAITS DES PERSONNAGES (demande de l'auteur, 7 déc. 2026). Un personnage porte le sien dans
# `FicheEntite.icon`, et DEUX dossiers sont balayés : celui du JEU (livré avec lui) et celui des DONNÉES
# de l'utilisateur (`user://`, à côté des sauvegardes et du fichier d'options), où il dépose les siens
# sans toucher au projet. Voir Engine/utils/portraits.gd.
const DOSSIER_PORTRAITS: String = "res://Assets/Portraits/"
const DOSSIER_PORTRAITS_JOUEUR: String = "user://portraits/"

# ⭐⭐⭐ LES CATÉGORIES D'UN ÉTAT, POUR LES LEVÉES (l'effet DISPEL). Une levée annonce ce qu'elle sait
# prendre : vide, elle est UNIVERSELLE ; sinon, seules les entrées dont une catégorie est annoncée
# tombent. Chaque entrée a DEUX sources de catégories, et une levée les interroge toutes les deux :
#
#   1. LE GENRE DE L'EFFET qui l'a posée — c'est ici, et c'est la fidélité au classeur : `ApplyDispel`
#      y retire les MODIFICATIONS DE STATISTIQUES, donc les BOOST comme les CURSE. Un état de dégâts
#      par tour (un poison) est « damage », un état qui rend des points (une régénération) est « heal » ;
#   2. `Statut.categorie` — un mot LIBRE écrit par l'auteur sur l'état (« maladie », « type_a »…) : ce
#      qui permet à un sort de ne lever que ce qu'il nomme.
#
# ⚠️ DISPEL, WEAPON_DAMAGE et EXECUTION n'ont PAS de catégorie : ce ne sont pas des états qu'on porte,
# ce sont des gestes (dissiper, frapper à la place d'une arme, tuer d'un coup).
const CATEGORIE_BOOST: String = "boost"
const CATEGORIE_CURSE: String = "curse"
const CATEGORIE_DAMAGE: String = "damage"
const CATEGORIE_HEAL: String = "heal"


## ⭐⭐⭐⭐⭐ COMMENT UNE LEVÉE D'ÉTATS DÉCIDE DE CE QU'ELLE PREND — le choix de l'auteur, PAR DISPEL, et sa
## demande du 25 déc. 2026 : « laisser le choix par dispel on est obligé de séparer ».
##
## ⚠️⚠️ C'EST UNE DONNÉE, ET LE DÉFAUT NE CHANGE RIEN DU TOUT : les 83 effets DISPEL du catalogue ne portent pas
## ce champ, donc ils prennent ce qu'ils savent prendre SANS JET, exactement comme leur classeur le faisait —
## « tous les dispel ne sont pas forcément concernés, certains ont une chance de 100 % … rien ne changerait
## pour eux ».
##
## ⭐⭐⭐ LES DEUX MÉTHODES QUI JETTENT UN DÉ LISENT LES MARQUES DU LANCEMENT : tout état posé par un sort porte
## le NIVEAU de qui l'a posé et l'EMPLACEMENT qu'il a coûté (voir `FicheEntite.ajouter_etat`), et toute levée
## est elle-même un lancement, donc elle porte les mêmes. Les deux règles ne comparent donc que des nombres
## DÉJÀ connus : rien à faire porter à une valeur d'effet.
enum MethodeDispel {
	## AUCUN JET : la levée prend tout ce qu'elle sait prendre. LE DÉFAUT — le comportement d'hier, et celui de
	## tout ce qui existe aujourd'hui.
	AUCUNE,
	## L'ÉDITION 3 : `le dé + le niveau de QUI LANCE` contre `DD_BASE + le niveau de QUI A POSÉ l'état`.
	NIVEAU_DU_LANCEUR,
	## L'ÉDITION 5 : AUTOMATIQUE tant que l'état a coûté un emplacement inférieur ou égal à celui que la levée
	## dépense, et un JET au-delà. ⭐ C'est ici que le SURCLASSEMENT agit : dépenser un emplacement au-dessus
	## relève le seuil d'autant, sans qu'aucune donnée ait à porter un « niveau d'emplacement ».
	EMPLACEMENT,
}


## ⭐⭐⭐⭐ LE MOT QUI VEUT DIRE « TOUS LES TYPES » DANS UN BONUS DE SAUVEGARDE (25 déc. 2026) : l'ancienne forme d'un
## bonus conditionnel — un montant SEUL et une liste de types VIDE — voulait dire « contre tout » (« +2 à toutes mes
## sauvegardes »). Depuis que ce bonus est un dictionnaire { type : montant }, il faut une CLÉ pour le dire, et c'est
## celle-ci : `{ "tout": 2 }`.
##
## ⚠️ IL EST PROPOSÉ DANS LES TROIS MENUS (classe, race, objet) comme les autres mots — voir
## `Statuts.get_vocabulaire_du_bonus_de_sauvegarde` — et il ne veut RIEN dire ailleurs : ce n'est pas un type.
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


## ⭐⭐⭐⭐⭐ LES FAMILLES DE LEVÉE QUE LE JEU CONNAÎT D'AVANCE (26 déc. 2026 — demande de l'auteur : « comment je rajoute
## des éléments dans la liste désormais, vu qu'avant c'était des string libres ? … il faudrait que tu ajoutes la liste
## des possibles ici même s'ils ne sont pas encore utilisés »).
##
## C'est LA liste des possibles, et elle sert à ça : écrire un mot ICI le fait proposer aux DEUX champs qui parlent
## cette langue (`Statut.categorie` et `EffetCapacite.categories_dispel`), même si AUCUN état ne le porte encore.
## Elle s'ajoute donc à `get_categories_connues()` (les quatre genres, qui viennent du CODE) et aux mots que les états
## du catalogue portent déjà (`Statuts.get_categories_de_levee` réunit les trois sources, sans doublon).
##
## ⚠️⚠️ CE N'EST PAS UN VERROU, ET ÇA NE LE SERA PAS : les deux champs sont des CHAÎNES à menu OUVERT
## (`PROPERTY_HINT_ENUM_SUGGESTION`, voir MenusDeLInspecteur) — un mot écrit dans un état sans passer par ici reste
## permis, et se met simplement à être proposé lui aussi. ⭐ Il y a donc DEUX façons d'ajouter un mot : l'écrire sur un
## état (il apparaît tout seul), ou l'écrire ici (il apparaît avant même d'être utilisé).
##
## ⚠️ Un mot est comparé tel quel par les levées : « maladie » ici et « Maladie » sur un état sont deux familles.
const CATEGORIES_DE_LEVEE: Array[String] = [
	"level_drain", "stat_drain", "maladie", "malédiction", "poison", "peur", "charme", "sommeil",
	"blindness", "deafness", "silence", "stat_boost", "stat_malus",
	"protection_phy", "protection_mag"
]

# ⭐⭐⭐ LE MODE DE SAUVEGARDE DE LA PARTIE (demande de l'auteur, 7 déc. 2026).
#
#   • `false` — LE MODE HARDCORE, celui du jeu aujourd'hui : la partie s'écrit TOUTE SEULE à chaque
#     changement d'écran, à chaque début et à chaque fin de combat, et à chaque geste de gestion (voir
#     les appels à GameState.sauvegarder_partie des écrans). Les boutons « Sauvegarder » sont alors
#     CACHÉS : ils n'auraient rien à faire, et les montrer ferait croire le contraire.
#   • `true` — LE MODE MANUEL, à venir : plus aucune écriture automatique, et deux boutons rendus au
#     joueur (la taverne et le menu de camp), plus un « Quitter sans sauvegarder » au hub.
#
# ⚠️ ON NE LA LIT QU'À UN SEUL ENDROIT : `Options.get_mode_par_defaut`, qui s'en sert comme valeur de
# DÉPART d'une installation neuve (voir Engine/jeu/options.gd).
const SAUVEGARDE_MANUELLE: bool = false


## ⚠️⚠️ IL N'Y A PAS DE FONCTION DE LECTURE ICI, ET C'EST VOULU : la question « cette partie est-elle en
## mode manuel ? » n'a qu'une seule réponse possible, celle de la PARTIE — `GameState.sauvegarde_manuelle()`,
## qui lit `SaveData.mode_sauvegarde`. Cette constante-ci ne dit que le mode de départ des parties à venir.

# ⭐⭐ CE QU'ON A EN POCHE ET AU NIVEAU QUAND UNE PARTIE COMMENCE. C'est ICI qu'on règle le départ du
# jeu, et c'est le premier endroit à regarder quand on veut essayer une mécanique tardive sans jouer
# dix heures pour y arriver : NIVEAU_DEPART hisse d'un coup le roster de départ ET tout personnage
# créé. Les deux valeurs sont du CODE : rien en jeu ne les change.
#
# ⚠️ Une sauvegarde DÉJÀ ENREGISTRÉE n'est jamais retouchée — un héros de niveau 12 le reste, quel
# que soit le réglage. Seules les fiches du roster au moment où on les charge, et les créations, en
# tiennent compte : relancez une partie NEUVE après avoir bougé les valeurs.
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

## ⭐⭐⭐ LA PUISSANCE DES PERSONNAGES (demande de l'auteur, 11 déc. 2026 : « puissance des personnages :
## STANDARD, ELEVEE, HEROIQUE »). Elle ne dit pas COMMENT on tire les caractéristiques — c'est la MÉTHODE
## (voir MethodeCaracteristiques) — mais AVEC QUOI : les six constantes du dessus, trois par méthode.
##
## ⚠️ C'est elle que l'écran d'options propose au joueur, et c'est ELLE qui choisit le jet : personne
## n'a à deviner laquelle lire (voir get_jet_de).
enum PuissanceCaracteristiques {
	STANDARD,
	ELEVEE,
	HEROIQUE
}


## ⭐⭐⭐ LE JET QUE DONNE UN COUPLE (MÉTHODE, PUISSANCE) : les six constantes du dessus, réunies ici pour que
## l'écran d'options et la création lisent au même endroit.
##
## ⚠️ Les `match` sont VOULUS, plutôt qu'un dictionnaire imbriqué : ajouter une puissance, c'est une branche
## à écrire, et les six constantes qu'on règle restent VISIBLES juste au-dessus.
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
			return "Élevée"
		PuissanceCaracteristiques.HEROIQUE:
			return "Héroïque"
		_:
			return "Standard"


## ⭐⭐⭐ LES QUATRE RESSOURCES DE LA PARTIE (demande de l'auteur, 6 déc. 2026 — la quatrième, « Trousses de
## soins », ajoutée le 7) : ce que la guilde consomme pour camper, pour crocheter, pour panser les blessures
## et pour lancer les sorts qui exigent des composantes.
## Le dictionnaire donne, pour chacune : son libellé LONG (les écrans de détail), son libellé COURT (le
## bandeau), son PRIX d'achat chez les marchands en po, et ce qu'on en a AU DÉBUT d'une partie (« depart »).
##
## ⚠️ TOUT SE RÈGLE ICI, RESSOURCE PAR RESSOURCE. Le départ n'est plus un chiffre commun aux trois (demande
## de l'auteur : « c'est possible de les séparer pour spécifier individuellement ? ») : il est posé à côté du
## nom et du prix de celle qu'il concerne. Trois ressources, trois réglages indépendants — on peut donner du
## matériel de bricolage sans donner une seule composante.
##
## ⚠️ LES PRIX ET LES DÉPARTS SONT ICI POUR ÊTRE RÉGLÉS — l'auteur les ajuste entre deux essais.
## ⚠️ L'ORDRE des clés est celui du bandeau et des rayons de marchand.
## ⚠️ Un « depart » absent vaut ZÉRO (voir get_ressources_depart).
## ⭐⭐⭐ LES RESSOURCES DE LA PARTIE (demande de l'auteur, 6 déc. 2026 ; la quatrième « Trousses de soins »
## ajoutée le 7 ; les deux dernières, « Matériaux d'alchimie » et « Matériaux précieux », le 8) : ce que la
## guilde consomme pour camper, pour crocheter, pour panser les blessures, pour lancer les sorts qui exigent
## des composantes, et — à venir — pour distiller des potions et tailler du précieux.
## Le dictionnaire donne, pour chacune : son libellé LONG (les écrans de détail), son libellé COURT (le
## bandeau), son PRIX d'achat chez les marchands en po, et ce qu'on en a AU DÉBUT d'une partie (« depart »).
##
## ⚠️ TOUT SE RÈGLE ICI, RESSOURCE PAR RESSOURCE. Le départ n'est plus un chiffre commun (demande
## de l'auteur : « c'est possible de les séparer pour spécifier individuellement ? ») : il est posé à côté du
## nom et du prix de celle qu'il concerne — on peut donner du matériel de bricolage sans donner une seule
## composante.
##
## ⚠️ LES PRIX ET LES DÉPARTS SONT ICI POUR ÊTRE RÉGLÉS — l'auteur les ajuste entre deux essais.
## ⚠️ L'ORDRE des clés est celui du bandeau et des rayons de marchand.
## ⚠️ Un « depart » absent vaut ZÉRO (voir get_ressources_depart).
## ⭐⭐ AJOUTER UNE RESSOURCE NE DEMANDE RIEN D'AUTRE QUE CES DEUX ENDROITS (le dictionnaire et sa clé) : le
## bandeau, les paiements, la sauvegarde et le départ lisent tous le dictionnaire — vérifié le 8 déc. 2026.
const RESSOURCES: Dictionary = {
	"camp": {"nom": "Ressources de camp", "court": "Camp", "prix": 10, "depart": 10},
	"bricolage": {"nom": "Matériel de bricolage", "court": "Bricolage", "prix": 25, "depart": 2},
	"composantes": {"nom": "Composantes de sort", "court": "Composantes", "prix": 50, "depart": 0},
	"trousses": {"nom": "Trousses de soins", "court": "Trousses", "prix": 15, "depart": 2},
	"alchimie": {"nom": "Matériaux d'alchimie", "court": "Alchimie", "prix": 30, "depart": 0},
	"precieux": {"nom": "Matériaux précieux", "court": "Précieux", "prix": 100, "depart": 0},
}
## Les CLÉS des ressources : le code les nomme par ici, jamais à la main.
const RESSOURCE_CAMP: String = "camp"
const RESSOURCE_BRICOLAGE: String = "bricolage"
const RESSOURCE_COMPOSANTES: String = "composantes"
const RESSOURCE_TROUSSES: String = "trousses"
## ⭐ Les deux dernières : l'alchimie vient des SITES (un filon, un jardin, une tour de mage) et servira à
## distiller ; le précieux vient des mêmes lieux et se vend — c'est ce que le camp ne produit pas.
const RESSOURCE_ALCHIMIE: String = "alchimie"
const RESSOURCE_PRECIEUX: String = "precieux"


## ⭐⭐⭐ CE QUE LA GUILDE POSSÈDE AU DÉBUT, ressource par ressource — prêt à être donné à la partie : le
## « depart » de chaque entrée de RESSOURCES, dans l'ordre du dictionnaire.
## C'est la SEULE façon de lire un départ (GameState.reinitialiser_les_ressources et le chargement d'une
## vieille sauvegarde passent par ici) : un réglage dans RESSOURCES se voit donc partout d'un coup.
## ⚠️ Une ressource sans « depart » écrit commence à zéro, plutôt que d'empêcher le jeu de démarrer.
## `depuis` n'est là que pour ÉPROUVER la loi avec un dictionnaire à soi (voir test_ressources) : en jeu on
## ne le passe jamais, et les constantes de l'auteur sont alors la seule source.
static func get_ressources_depart(depuis: Dictionary = RESSOURCES) -> Dictionary:
	var depart: Dictionary = {}
	for cle in depuis:
		depart[cle] = int((depuis[cle] as Dictionary).get("depart", 0))
	return depart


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


## ⭐⭐⭐ LES GROUPES DE RESTRICTION D'UN OBJET (demande de l'auteur, 7 déc. 2026) : « un paramètre nommé
## restriction_groupe où tu ajouteras un enum {ALL, ARCANE, DIVINE, MARTIAL, EXPERT, SIMPLE, LIGHT, MEDIUM,
## HEAVY}, défaut sur ALL. On associe chaque valeur de cette enum à un array de classes : ça permet de créer
## des restrictions rapides sans avoir à taper chaque classe individuellement pour les objets les plus
## communs. »
##
## ⚠️ C'EST ICI QU'ON RÈGLE QUI EST DANS CHAQUE GROUPE, et nulle part ailleurs : la table qui suit est un
## réglage, pas une règle. La liste est VIDE pour ALL — « tout le monde », donc le comportement d'avant.
## ⚠️ Un groupe à la liste VIDE laisse aussi passer tout le monde (voir groupe_autorise_classe) : un groupe
## sans classe ne doit pas fermer un objet par accident, il doit se VOIR dans cette table.
##
## Les trois noms de MÉTIER, tels qu'on les lit dans les livres :
##   ARCANE — les lanceurs de sorts profanes ;        DIVINE — les serviteurs des dieux ;
##   MARTIAL — ceux qui se battent en armure ;        EXPERT — les débrouillards (roublards, bardes, artisans).
## Et les cinq de MAÎTRISE, nommés comme les catégories du jeu :
##   SIMPLE — « sait manier une arme simple ». ⭐⭐ ELLE CONTIENT TOUT LE MONDE, MARTIALES COMPRISES (décision
##            de l'auteur, 10 déc. 2026 : « les armes simples sont utilisables aussi par les martial, sinon un
##            guerrier ne pourrait pas utiliser un bâton ou une dague »). Ce n'est donc PAS un groupe qui
##            restreint grand-chose — la liste courte, celle qui restreint vraiment, c'est WAR, juste après.
##   WAR — les ARMES DE GUERRE : c'est la liste COURTE qui restreint. ⭐ Elle suit aujourd'hui les MARTIAL ;
##            elle peut s'en écarter le jour où une classe maniera la guerre sans être martiale (un Barde,
##            par exemple) — c'est un réglage, comme le reste de cette table.
##   LIGHT / MEDIUM / HEAVY — ce que la classe peut porter comme ARMURE.
## Et les six CROISÉS, à la fin de l'énuméré : les PAIRES des quatre métiers, déduites de la table ci-dessous
## (voir GROUPES_COMBINES, plus bas — ils ne se règlent pas ici).
##
## ⚠️ LES DIX HÉROS DU d100 (CHAZ, ALYS, RIKA, GRYZ, RUNE, RAJA, HAHN, KYRA, WREN, DEMI) NE SONT DANS AUCUN
## GROUPE DE MÉTIER : ce sont des PERSONNAGES, pas des classes — leur métier est écrit sur leur fiche et leur
## kit, pas ici. Un objet qui restreint par métier ne leur est donc pas ouvert tant que tu ne les y mets pas :
## c'est un réglage, pas une règle. Ajoute-les au groupe qui leur convient.
## ⚠️ Les MONSTRES non plus, volontairement (MONSTRE, MONSTRE_3ED/4ED/5ED, MINION) : ils ne s'équipent pas
## comme des héros, et les y mettre ouvrirait ou fermerait des objets sans que personne l'ait demandé.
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
	# ⭐ LES ARMES DE GUERRE — la liste COURTE de qui les manie (SIMPLE, lui, contient tout le monde : voir
	# plus haut). Aujourd'hui les mêmes classes que les MARTIAL ; à régler ici si elles doivent différer.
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


## ⭐⭐⭐ LES GROUPES CROISÉS (demande de l'auteur, 7 déc. 2026 : « j'ai besoin de groupes en plus et je devrais
## être bon : MARTIAL_ARCANE, MARTIAL_DIVINE, MARTIAL_EXPERT, EXPERT_ARCANE, EXPERT_DIVINE, ARCANE_DIVINE »).
## Ce sont les six PAIRES des quatre métiers : il n'en existe pas d'autre, la liste est donc complète.
##
## ⭐⭐ ILS NE SE RÈGLENT PAS ICI : un groupe croisé est la RÉUNION de ses deux groupes (« martiales OU
## arcanes ») et se DÉDUIT de GROUPES_DE_CLASSES. Régler MARTIAL met donc à jour MARTIAL_ARCANE,
## MARTIAL_DIVINE et MARTIAL_EXPERT du même coup, et une classe ajoutée y entre toute seule : rien ne peut
## être périmé, et aucune classe n'est écrite deux fois dans ce fichier.
## ⚠️ Si un jour l'un de ces six doit avoir SA PROPRE liste, indépendante des deux qu'il croise, il suffit
## d'écrire son entrée dans GROUPES_DE_CLASSES : la liste écrite reprend la main (voir get_classes_du_groupe).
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


## LE NOM LONG d'une ressource, tel que le donnent les écrans de détail (« Ressources de camp »). Un
## identifiant inconnu revient tel quel : l'appelant décide de ce qu'il en fait, comme partout ici.
static func get_nom_ressource(cle: String) -> String:
	return str((RESSOURCES.get(cle, {}) as Dictionary).get("nom", cle))


## ⭐⭐⭐ LES ÉVÉNEMENTS DE « ROUTE CALME » (demande de l'auteur, 7 déc. 2026) : « des évènements
## "automatiques" de voyage quand la route est calme : tirage au hasard entre cueillette, chasse, trouvaille
## mineure, plantes médicinales… quand il ne se passe rien sur une étape (aucun évènement), on tire un élément
## de cette table au hasard auquel on associe une compétence. Le jet réussi, on gagne une ressource ; le jet
## raté, l'évènement reste silencieux (la route est calme...). Un seul jet par étape, on prend le meilleur de
## l'équipe active. »
##
## ⚠️ TOUT SE RÈGLE ICI, ET RIEN NE SE CODE : ajouter une ligne suffit. Chaque entrée dit trois choses — ce
## qu'on raconte, ce qu'il faut réussir, ce qu'on gagne :
##   nom         : le titre montré au joueur.
##   texte       : l'ambiance, en une phrase.
##   competences : la ou les compétences qui peuvent le réussir (identifiants du catalogue COMPETENCES, plus
##                 haut). Le groupe envoie son MEILLEUR sur chacune, et c'est le meilleur des deux qui tente —
##                 une seule fois, jamais deux jets.
##   dd          : la difficulté à égaler ou dépasser. C'est le DD de l'auteur.
##   gain        : ce qu'on obtient. Trois formes, et la ligne prend celle qui lui convient :
##                   {"ressource": "camp", "formule": "1d3"}       → la réserve de la partie
##                   {"objet": "potion_of_healing", "formule": "1"} → un objet du catalogue, PAR IDENTIFIANT
##                                                                    (voir CatalogueObjets)
##                   {"or": "2d6"}                                   → la bourse
##                 La formule suit DiceUtils (« 1 », « 1d3 », « 1d3+2 »). Sans « gain », l'entrée est une
##                 simple saynète : elle se raconte et ne donne rien.
##
## ⚠️ CHAQUE LIGNE PORTE SON `poids` (demande de l'auteur, 10 déc. 2026) : « à part les évènements de route
## calme auxquels j'aimerais que tu rajoute un poids stp ». Plus il est haut, plus la ligne sort souvent ; le
## défaut est 10 (voir Voyage.POIDS_PAR_DEFAUT_ROUTE_CALME), et c'est le poids que portent les neuf lignes
## ci-dessous — donc le tirage ne change pas tant qu'on n'y touche pas.
## ⭐⭐ UN POIDS NUL MET LA LIGNE EN RÉSERVE : elle reste écrite, se lit, et ne sort JAMAIS. C'est ainsi qu'on
## retire un événement sans le perdre (même règle que EvenementVoyage.poids).
## ⚠️ L'ORDRE des clés est celui du catalogue, pour la lecture seulement : le tirage l'ignore.
const EVENEMENTS_ROUTE_CALME: Dictionary = {
	# (code de l'auteur : « cueillette », survie, DD 12, +1d3 ressource de camp)
	"cueillette": {
		"nom": "Cueillette",
		"texte": "Des buissons chargés de baies mûres bordent le sentier.",
		"competences": ["survie"],
		"dd": 12,
		"poids": 10,
		"gain": {"ressource": "camp", "formule": "1d3"},
	},
	# (code de l'auteur : « chasse », survie, DD 15, +1d3+2 ressource de camp)
	"chasse": {
		"nom": "Chasse",
		"texte": "Une piste fraîche traverse la route : de quoi nourrir la troupe, si on sait la suivre.",
		"competences": ["survie"],
		"dd": 15,
		"poids": 10,
		"gain": {"ressource": "camp", "formule": "1d3+2"},
	},
	# (code de l'auteur : « bricolage », survie, DD 15, +1 matériel de bricolage)
	"bois_de_reparation": {
		"nom": "Bois de réparation",
		"texte": "Un arbre mort, droit et sec, à portée de hache.",
		"competences": ["survie"],
		"dd": 15,
		"poids": 10,
		"gain": {"ressource": "bricolage", "formule": "1"},
	},
	# (code de l'auteur : « récolte », survie OU médecine, DD 15, +1 trousse de soins)
	"recolte": {
		"nom": "Récolte",
		"texte": "Un talus dense, à l'écart du chemin : de quoi refaire une trousse de soins.",
		"competences": ["survie", "medecine"],
		"dd": 15,
		"poids": 10,
		"gain": {"ressource": "trousses", "formule": "1"},
	},
	# (code de l'auteur : « alchimie », médecine, DD 20, 1 potion of healing)
	"distillation_de_soins": {
		"nom": "Distillation de soins",
		"texte": "Une source claire, un feu de camp et les herbes qu'il faut : la nuit peut servir à ça.",
		"competences": ["medecine"],
		"dd": 20,
		"poids": 10,
		"gain": {"objet": "potion_of_healing", "formule": "1"},
	},
	# (code de l'auteur : « alchimie », connaissance, DD 20, 1 alchemist fire flask)
	"feu_gregrois": {
		"nom": "Feu grégeois",
		"texte": "Résine, huile et chiffons : de quoi préparer une fiole qui brûlera longtemps.",
		"competences": ["connaissances"],
		"dd": 20,
		"poids": 10,
		"gain": {"objet": "alchemist_s_fire_flask", "formule": "1"},
	},
	# (code de l'auteur : « alchimie », connaissance, DD 20, 1 acid vial)
	"eau_forte": {
		"nom": "Eau-forte",
		"texte": "Un minéral noir et friable affleure : la bonne pierre pour un acide qui mord.",
		"competences": ["connaissances"],
		"dd": 20,
		"poids": 10,
		"gain": {"objet": "acid_vial", "formule": "1"},
	},
	# ⭐ PROPOSITION : les composantes de sort se récoltent aussi sur la route. Retire la ligne si elle ne te
	# plaît pas — la table n'en dépend pas.
	"herboristerie": {
		"nom": "Herboristerie",
		"texte": "À l'ombre d'un vieux mur, un carré d'herbes rares que personne n'a cueillies.",
		"competences": ["medecine", "connaissances"],
		"dd": 13,
		"poids": 10,
		"gain": {"ressource": "composantes", "formule": "1"},
	},
	# ⭐ PROPOSITION : une trouvaille mineure, en or. Retire la ligne si elle ne te plaît pas.
	"ruine_de_pierre": {
		"nom": "Ruine de pierre",
		"texte": "Un pan de mur effondré : sous les pierres, quelque chose accroche la lumière.",
		"competences": ["connaissances", "perception"],
		"dd": 16,
		"poids": 10,
		"gain": {"or": "2d6"},
	},
}

# ⭐⭐ LA LARGEUR D'UNE INFO-BULLE, EN CARACTÈRES. C'est ici qu'on la règle.
#
# ⚠️ Godot NE COUPE PAS le texte d'une bulle : une description d'UNE SEULE longue phrase — « A
# creature you touch regains a number of hit points equal to 1d8 + your spellcasting ability
# modifier… », ce que portent les sorts importés du compendium — s'étalait d'un bout à l'autre de
# l'écran et sortait par la droite (signalé par l'auteur, capture à l'appui). Ce sont donc nos
# affichages qui plient, aux mots, à cette largeur-là.
#
# Plus grand, la bulle s'élargit ; plus petit, elle monte en hauteur. Voir PopupFichePerso.
const LARGEUR_INFO_BULLE: int = 100

# ⭐⭐ OÙ L'ÉQUIPE EST ENVOYÉE QUAND ON PART EN EXPLORATION. C'est ICI qu'on règle le départ du jeu.
#
#   • une SCENE (le défaut) : on ouvre cet écran, l'équipe part de la ville — WORLDMAP pour jouer
#     normalement ;
#   • l'IDENTIFIANT D'UN LIEU (« cryptes_cendregarde », « cendregarde », celui d'une FicheSite) :
#     l'équipe y est TÉLÉPORTÉE d'un coup, et l'écran du lieu s'ouvre (le donjon, le hub d'une ville).
#     C'est l'outil pour éprouver une zone précise sans y marcher.
const LIEU_DE_DEPART: String = WORLDMAP

# ⭐⭐ LE MENU DE DEBUG, CACHÉ DERRIÈRE CETTE CONSTANTE. À `true`, la touche F10 ouvre une petite
# fenêtre PAR-DESSUS n'importe quel écran — combat compris : elle ouvre la fiche de chaque membre de
# l'équipe active (on y écrit tout ce qu'une fiche accepte) et téléporte l'équipe à n'importe quel
# lieu, ou sur la carte du monde.
#
# ⚠️ C'est un outil de DÉVELOPPEMENT, et rien d'autre : à `false`, plus rien n'existe dans le jeu —
# pas de touche, pas de fenêtre. Aucune partie ne s'en aperçoit.
const DEBUG_ENABLED: bool = true

# ⭐⭐ LES CAPACITÉS QU'ON NE PEUT PAS LANCER : MASQUÉES (le défaut), ou GRISÉES. Demande de l'auteur
# (10 déc. 2026) : « s'il est possible de masquer les capacités non utilisables (actuellement elles sont
# grisées) -> mettre un switch dans les constantes ».
#
# ⚠️ C'EST UN RÉGLAGE D'ESSAI, PAS DE JEU : grisées, elles disent qu'elles EXISTENT et que c'est le COÛT qui
# bloque — un sort de niveau 3 quand on n'a aucun emplacement de niveau 3, par exemple. C'est ce qu'on veut
# regarder en mettant au point ; en jouant, elles ne sont que du bruit dans la liste des actions.
#
# ⚠️ ÇA NE CONCERNE QUE LA LISTE D'ACTIONS DU COMBAT (voir FicheEntite.get_capacites_a_proposer_en_combat) :
# la FICHE de personnage montre toujours tout, et le menu de camp propose exprès ce qu'on ne peut pas payer
# — le repos rend les réserves, et le bouton éteint y dit justement ce qui manque.
const AFFICHER_LES_CAPACITES_INUTILISABLES: bool = false

# ⭐⭐ LA CHARGE (l'encombrement) : LES SEUILS, PAR SYSTÈME. C'est ICI qu'on règle le rythme du jeu.
##
##   • EN d20, un MULTIPLICATEUR DE LA FORCE, en kilos : on porte sans peine 2,5 fois sa Force ;
##   • EN d100, un NOMBRE D'OBJETS de sac (l'équipement ne compte pas, voir Charge).
##
## Au-delà du PREMIER seuil, on est ENCOMBRÉ : malus au combat, et la marche use plus vite. Au-delà du
## SECOND, on est SURCHARGÉ : immobilisé, il faut jeter des objets pour avancer. Voir Charge.
const CHARGE_D20_ENCOMBRE: float = 2.5
const CHARGE_D20_SURCHARGE: float = 5.0
const CHARGE_D100_ENCOMBRE: int = 8
const CHARGE_D100_SURCHARGE: int = 15

## ⭐⭐⭐ LES VALEURS DE MODIFICATION, PAR SEUIL ET PAR SYSTÈME (demande de l'auteur, 8 déc. 2026 :
## « tu peux me passer ces valeurs de modification par seuil dans constants comme c'est fait pour la
## fatigue »). C'est le pendant des seuils ci-dessus, et chaque palier a donc LA SIENNE : on peut
## durcir la surcharge sans toucher à l'encombrement.
##
## ⚠️ DEUX SYSTÈMES, DEUX ÉCHELLES — c'est pourquoi il y a quatre constantes et non deux, exactement
## comme les seuils : en d20 les jets se comptent en petites unités (2), en d100 en dizaines de pour
## cent (10). La même morsure, dite deux fois. Ce sont `get_malus_encombrement` et
## `get_malus_surcharge` qui choisissent la bonne selon le SYSTÈME DE LA PARTIE — les appelants ne
## connaissent que ces deux fonctions.
const CHARGE_D20_EFFET_ENCOMBRE: int = 1
const CHARGE_D20_EFFET_SURCHARGE: int = 2
const CHARGE_D100_EFFET_ENCOMBRE: int = 5
const CHARGE_D100_EFFET_SURCHARGE: int = 10

## ⭐ ET LA MARCHE COÛTE PLUS CHER QUAND ON EST CHARGÉ : le rythme de fatigue est multiplié d'autant
## (1,5 = un tiers d'usure en plus que ses camarades légers, voir Charge et Fatigue).
const FATIGUE_ENCOMBRE: float = 1.5

# ⭐⭐ LA FATIGUE : LES RYTHMES, LES SEUILS ET LES DURÉES. C'est ici qu'on règle l'usure du jeu.
##
## ⭐⭐ ELLE N'EXISTE QU'EN d20 : l'auteur l'a tranché — le d100 est un jeu d'un autre genre, le
## classeur d'origine ne connaît pas l'usure, on l'y IGNORE complètement. Dans ce système rien ne
## s'accumule, aucun palier ne s'applique, et RIEN ne s'affiche (ni la fiche, ni les tableaux de
## l'auberge, de la taverne et du temple, ni la ligne du donjon). Voir Fatigue.est_geree().
##
## La fatigue est une valeur FINE : on n'arrondit JAMAIS le calcul, ni la valeur portée par un
## personnage. Un pas de donjon vaut 0,17 point (2 minutes à 5/heure), et c'est leur SOMME qui
## compte : trente pas valent exactement une heure de marche. Seule l'ÉCRITURE pour le joueur est un
## entier — et elle est TRONQUÉE (49,5 se lit 49), pour ne jamais annoncer plus de fatigue qu'il n'y
## en a (voir Fatigue.get_texte).
const FATIGUE_MAX: int = 100              # le bout du rouleau
const FATIGUE_PAR_HEURE_DONJON: float = 3.0   # marcher sous terre
const FATIGUE_PAR_HEURE_ROUTE: float = 1.0    # marcher sur la route
## ⭐⭐ ET CHACUN S'USE À SON RYTHME, SELON SA CONSTITUTION : le ratio vaut `15 / Constitution`, et
## c'est la VALEUR de la caractéristique — pas son modificateur — qui compte. 15 = le rythme
## nominal, 10 = une fois et demie plus vite, 20 = 0,75 fois (un quart plus lentement), 8 = presque
## le double. Voir Fatigue.get_ratio_constitution.
const FATIGUE_CONSTITUTION_REFERENCE: int = 15
const FATIGUE_SEUIL_FATIGUE: int = 60     # « Fatigué » : −1 à tout les jets et dd
const FATIGUE_SEUIL_EPUISE: int = 80      # « Épuisé » : −2 à tout les jets et dd
const FATIGUE_SEUIL_ROMPU: int = 100      # « Rompu » : −4 à tout et double dégâts subis
const FATIGUE_EFFET_SEUIL_1: int = 1
const FATIGUE_EFFET_SEUIL_2: int = 2
const FATIGUE_EFFET_SEUIL_3: int = 4
const MINUTES_PAR_PAS: float = 1.0        # la durée d'un pas de donjon (l'étage peut en décider autrement)
## ⭐⭐ LA LONGUEUR D'UNE ÉTAPE DE VOYAGE, en heures. Un trajet de la carte ne se fait plus d'une
## traite : il se découpe en étapes de cette durée, et CHACUNE raconte ce qui lui arrive — c'est ce qui
## fait qu'un combat a lieu EN CHEMIN et non à l'arrivée, et ce qui laisse le temps de camper entre
## deux (demande de l'auteur : « 1 tous les X heures, message à chaque fois, puis on arrive à
## destination »). Baisser cette valeur rend la route plus bavarde ; la monter la rend plus rare.
const HEURES_PAR_ETAPE: float = 4.0
const MINUTES_FOUILLE: float = 10.0       # une inspection de case
const MINUTES_GESTE: float = 10.0         # forcer une serrure, désamorcer, enfoncer une porte
## ⭐⭐⭐ CE QUE VAUT UN ROUND HORS COMBAT, EN MINUTES. Règle de l'auteur (21 déc. 2026), mot pour mot :
## « ROUNDS : durée en rounds de combat (hors combat, on convertit cette durée en MINUTES pour faire simple
## -> on a les constantes MINUTES_PAR_PAS, MINUTES_FOUILLE, MINUTES_GESTE, HEURES_PAR_ETAPE pour calculer
## ça) ». Une durée écrite en rounds doit donc s'éteindre AUSSI dans un donjon, et c'est alors l'horloge de
## la partie qui la compte — comme le font déjà un pas (MINUTES_PAR_PAS), une fouille (MINUTES_FOUILLE), un
## geste (MINUTES_GESTE) et une étape de voyage (HEURES_PAR_ETAPE).
## Elle vaut la durée d'un PAS : une bénédiction de dix rounds tient dix minutes de marche, et c'est ici
## qu'on la règle d'un coup d'œil sans toucher à la règle.
const MINUTES_PAR_ROUND: float = MINUTES_PAR_PAS
## ⭐⭐⭐ CE QU'UN COMBAT COÛTE À L'HORLOGE, EN MINUTES. Même règle, mot pour mot : « HOURS : durée en heures
## (là il faut qu'on rajoute une constante MINUTES_COMBAT avec les autres, on peut considérer 15.0) ; quand
## le combat se termine on incrémente l'horloge — du coup on ne calcule pas la durée en combat, on considère
## l'effet comme PERMANENT sur ce genre de sort, on ajoute 15' à l'horloge à la fin de chaque combat ».
## C'est ce que les deux écrans ajoutent en terminant (voir FinDeCombat.clore_la_rencontre) : une protection
## de huit heures en survit donc trente-deux rencontres, et pas une de moins.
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

# ⭐⭐ LES PRIX DES SERVICES DE LA VILLE — l'auberge et le temple. C'est ICI qu'on les règle, avec les
# ratios de repos juste au-dessus : l'auteur veut tout regrouper dans ce fichier.
#
# ⚠️ Un prix est celui du CATALOGUE. Un LIEU peut le MAJORER (voir FicheSite.majoration_prix_auberge et
# majoration_prix_temple — une auberge au bout de la région, un temple de village) : la majoration est un
# réglage du site, le prix est celui du service.
#
# --- L'AUBERGE : le prix d'UNE personne, par qualité de lit (voir Repos.get_qualites).
const PRIX_AUBERGE_ECURIE: int = 0
const PRIX_AUBERGE_DORTOIR: int = 5
const PRIX_AUBERGE_CHAMBRE: int = 20
const PRIX_AUBERGE_SUITE: int = 50

# --- LE TEMPLE : le prix d'un sacrement (voir ServicesDuTemple.SERVICES), par fidèle.
# ⚠️ La RÉSURRECTION et le MIRACLE se paient PAR NIVEAU : le prix écrit ici est celui du premier
# niveau, et ServicesDuTemple.cout_pour le multiplie.
const PRIX_TEMPLE_BENEDICTION: int = 50
const PRIX_TEMPLE_PROTECTION: int = 100
const PRIX_TEMPLE_SOIN: int = 50
const PRIX_TEMPLE_POISON: int = 50
const PRIX_TEMPLE_MALADIE: int = 150
const PRIX_TEMPLE_MALEDICTION: int = 250
## ⭐ LE DRAIN DE NIVEAU (demande de l'auteur, 16 déc. 2026). Il se paie PAR NIVEAU DRAINÉ, comme la
## résurrection : le prix du catalogue est celui d'UN niveau, et le service multiplie par ce que la
## fiche a perdu. Réparer une perte qu'on a subie trois fois coûte donc trois fois.
const PRIX_TEMPLE_DRAIN: int = 300
const PRIX_TEMPLE_RESURRECTION: int = 500
const PRIX_TEMPLE_MIRACLE: int = 1500
# ⭐⭐⭐ IDENTIFIER UN OBJET (demande de l'auteur, 8 déc. 2026 : « on peut également ajouter au temple un
# bouton pour identifier les objets (100po / objet) »). ⚠️ C'EST LE SEUL SACREMENT QUI PORTE SUR UNE CHOSE
# ET NON SUR UN FIDÈLE : on paie 100 po PAR OBJET, et le prêtre nomme la chose sans aucun jet — c'est
# exactement ce que le prix achète (voir ServicesDuTemple, service « identification »).
const PRIX_TEMPLE_IDENTIFICATION: int = 100

## ⭐⭐ L'ÉCHELLE DE LA RÉGION : les PIXELS de la carte parcourus en une heure de marche. C'est LE réglage
## qui donne sa taille à la région — `Voyage.duree_heures` = distance (en pixels) / cette valeur, donc
## une valeur plus petite = une région plus vaste. Un région peut en décider autrement pour lui tout
## seul (FicheRegion.pixels_par_heure) ; c'est celle-ci qui sert quand il ne dit rien.
const REGION_PIXELS_PAR_HEURE: float = 60.0

# ⭐⭐ LE DD DES SORTS ET DES CAPACITÉS : la difficulté qu'une cible doit ATTEINDRE pour échapper à un
## effet — « DD 15, sauvegarde de Vigueur ». Sa formule s'écrit UNE seule fois, dans
## EffetCapacite.get_dd() :
##
##     DD = la BASE ci-dessous
##          + le modificateur de la caractéristique du lanceur (celle que l'effet déclare, stat_dd)
##          + les bonus de son DD (objets, dons, états, et le malus d'action de la fatigue)
##          + la croissance de niveau (une FORMULE, réglée sur l'effet ou sur la fiche — le champ est
##            ouvert : voir CROISSANCES_DE_DD pour celles que le menu propose)
##
## ⚠️ C'est ici qu'on règle la difficulté de toute la magie du jeu : le « 10 » qui était écrit en
## clair dans combat.gd n'y est plus.
const DD_BASE: int = 10

## ⭐⭐⭐⭐ LA DIFFICULTÉ DE LA LEVÉE D'ÉTATS DE L'ÉDITION 3 : « c'est 11 + le niveau du lanceur » (correction
## de l'auteur, 25 déc. 2026 — le vrai « caster level check » du 3.5, dont le DD vaut 11 + le niveau de
## lanceur de l'effet qu'on dissipe).
##
## ⚠️ ELLE EST SÉPARÉE DE `DD_BASE`, ET CE N'EST PAS UN DOUBLON : les deux valent 10 et 11, mais elles ne
## règlent pas la même chose — l'une la magie qu'on lance, l'autre la magie qu'on DÉFAIT. C'est ici qu'on
## règle celle-ci, et nulle part ailleurs (voir FicheEntite._levee_par_le_niveau_du_lanceur).
## ⚠️ L'ÉDITION 5, ELLE, UTILISE `DD_BASE` : sa règle est celle de tout le jeu — 10 + le niveau du sort visé.
const DD_DE_LA_LEVEE_3E: int = 11

## ⭐⭐⭐ LA CROISSANCE DU DD PAR LE NIVEAU — UNE FORMULE, ET RIEN D'AUTRE (revu le 5 janv. 2027). Certaines
## éditions font monter la difficulté des sorts avec celui qui les lance — et c'est la seule façon de donner
## un DD à un pouvoir qui n'en a pas d'écrit et que rien ne caractéristique (un monstre du compendium, un
## souffle).
##
## ⚠️⚠️ ELLE S'ÉCRIT EN FORMULE, JAMAIS EN ÉNUMÉRÉ (décision de l'auteur : « on a utilisé un enum pour le
## DD_scaling un peu partout (classe, entite, effet) alors qu'on aurait pu simplement utiliser une formule
## comme on le faisait déjà ailleurs »). L'énuméré enfermait quatre cas, et il fallait ne JAMAIS insérer au
## milieu (les .tres stockaient son INDEX, qu'un décalage aurait fait mentir en silence). Une formule dit la
## même chose, s'écrit dans la fiche, et accepte une règle neuve sans qu'on touche au moteur.
## `niveau` y est le NIVEAU DU LANCEUR (bonus de niveau de lanceur compris), et une formule VIDE vaut 0 —
## c'est le défaut, et le cas de la 3e édition.
##
##   • ""                    — la difficulté ne suit pas le niveau (le défaut) ;
##   • "niveau / 2"          — la moitié du niveau, arrondie vers le bas (la 4e édition) ;
##   • "niveau"              — le niveau entier ;
##   • DD_BONUS_DE_MAITRISE  — le bonus de maîtrise de la 5e : c'est LUI que la 5e ajoute, pas le niveau ;
##   • et toute autre formule — le champ est ouvert, voir CROISSANCES_DE_DD pour celles que le menu propose.
##
## ⚠️ Un `dd_fixe` écrit sur l'effet (« DC 18 » du compendium) l'emporte sur tout cela : une
## difficulté ÉCRITE ne se calcule pas.
##
## ⚠️ ELLE N'EST LUE QU'À UN ENDROIT : `FicheEntite.get_dd_de_base`, qui l'évalue par `Formules.valeur`.

## ⭐⭐⭐ LA FORMULE DU BONUS DE MAÎTRISE (5e édition), ÉCRITE EN FORMULE COMME LE RESTE : c'est ici qu'on la
## règle entre deux essais, sans toucher au code, et `niveau` est celui du LANCEUR. La progression de la 5e :
## +2 du niveau 1 au 4, puis +1 tous les quatre niveaux (+3 au 5, +4 au 9, +5 au 13, +6 au 17) — et au-delà
## elle continue de monter, parce qu'un plafond de campagne n'a rien à faire dans une formule.
##
## ⚠️⚠️ ELLE SERT LE DD DES SORTS (`get_dd_de_base`) ET, DEPUIS LE 5 JANV. 2027, LE TERME GÉNÉRAL DE LA 5e
## (`FicheEntite.get_bonus_edition`) — celui de ses sauvegardes maîtrisées, de ses compétences et de sa CA,
## qui l'écrivait en clair de son côté : si bien que régler l'un ne réglait pas l'autre. ⚠️ L'ATTAQUE, ELLE,
## A SON PROPRE TERME, sur les données (voir TERMES_D_ATTAQUE).
const DD_BONUS_DE_MAITRISE: String = "2 + (niveau - 1) / 4"

## ⭐⭐⭐ LA MOITIÉ DU NIVEAU, ARRONDIE VERS LE BAS — la formule de la 4e édition, elle aussi PARTAGÉE : la
## croissance « demi-niveau » du DD et le terme général de la 4e (`FicheEntite.get_bonus_edition`, qui sert sa
## CA, son initiative et ses sauvegardes).
## ⚠️ C'EST UNE FORMULE, jamais un énuméré : voir la croissance du DD juste au-dessus.
const TERME_DEMI_NIVEAU: String = "niveau / 2"

## ⭐⭐⭐ LES CROISSANCES DE DD QUE LE MENU PROPOSE (voir MenusDeLInspecteur) : d'abord le défaut (vide), puis
## les trois règles connues. ⚠️ C'EST UNE AIDE À LA SAISIE, JAMAIS UN VERROU : le champ reste une chaîne, et
## une formule que ce catalogue ne connaît pas s'écrit quand même — c'est ainsi qu'une cinquième règle
## s'ajoute sans qu'on touche au moteur.
const CROISSANCES_DE_DD: Array[String] = [
	"",
	TERME_DEMI_NIVEAU,
	"niveau",
	DD_BONUS_DE_MAITRISE,
]

# ⭐⭐ LA CUMULABILITÉ D'UN MODIFICATEUR — quand DEUX sources touchent la MÊME valeur, s'ajoutent-elles,
## ou une seule compte-t-elle ? C'est la question que pose chaque lecture de statistique (voir
## FicheEntite.get_stat_totale), et la réponse tient en une ligne :
##
##     total = la base + TOUS les modificateurs CUMULABLES + UN SEUL modificateur non cumulable
##
## Le défaut dépend de la SOURCE, parce que c'est sa nature qui le dit :
##   • un OBJET et un DON sont PERMANENTS — deux anneaux +1 donnent +2, deux dons se cumulent ;
##   • un ÉTAT est TEMPORAIRE — deux renforts sur la même valeur n'en laissent qu'un, le plus fort
##     de la famille du DERNIER POSÉ (voir FicheEntite._gagnant_des_non_cumulables).
##
## C'est le « sauf cas particuliers » de l'auteur : une pièce qui ne s'ajoute pas à une autre, une
## bénédiction qui s'ajoute au contraire à l'objet qu'on porte. Voir EffetCapacite.cumul (par effet)
## et FicheItem.cumulable (par pièce).
enum Cumul {
	SELON_LA_SOURCE,  ## le défaut : un objet ou un don se cumule, un état concourt
	CUMULABLE,        ## s'ajoute toujours, même à un autre modificateur de la même valeur
	NON_CUMULABLE     ## concourt pour la place unique, quelle que soit sa source
}

# Règles du jeu
# Deux points de configuration du moteur. Un jour, des options de partie les basculeront ;
# en attendant, c'est ICI qu'on choisit, et nulle part ailleurs.
## PV de départ d'un personnage de niveau 1 : true = le MAXIMUM de son dé de vie (la convention
## D&D — un personnage qui commence avec 1 PV n'est pas jouable), false = le dé est LANCÉ, comme
## à chaque montée de niveau.
const PV_MAX_AU_NIVEAU_1: bool = false

## ⭐⭐⭐ PV MAXIMUM À LA MONTÉE DE NIVEAU (demande de l'auteur, 8 déc. 2026 : « je veux aussi rajouter
## l'option des pv max à la montée de niveau (un nouveau paramètre à ajouter mais vu qu'on a l'option
## maximize sur le lancer de dés ce ne devrais pas être trop compliqué) »).
## true = chaque montée donne le MAXIMUM du dé de vie de la classe (au lieu du dé lancé), comme la
## convention de `PV_MAX_AU_NIVEAU_1` au niveau 1 — les deux vont naturellement ensemble.
## ⚠️ Comme lui, ce n'est que le DÉPART : c'est le RÉGLAGE du joueur qui tranche (`Options.get_pv_max_a_la_montee`),
## et cette constante est le défaut d'une installation neuve.
const PV_MAX_A_LA_MONTEE: bool = false

## ⭐⭐⭐ LES PV DES ENNEMIS (demande de l'auteur, 25 déc. 2026 : « je voudrais implémenter les pv tirés au
## lancement de chaque rencontre ... uniquement sur une option activée ou non », et « si aucune valeur de hd,
## repli sur la valeur de pv écrite »).
##
## true = au début de chaque rencontre, les points de vie d'une créature ENNEMIE sont TIRÉS de ses dés de vie
## (`FicheEntite.hd`) au lieu d'être lus dans sa fiche : cinq gobelins de « 3d8 » n'ont donc plus tous 13 PV.
##
## ⚠️⚠️ LE REPLI EST AUTOMATIQUE, ET C'EST LUI QUI REND LA RÈGLE UNIVERSELLE : une fiche qui n'ÉCRIT PAS de
## dés de vie garde les PV de sa fiche. C'est le cas de tout le bestiaire du d100, qui n'en écrit jamais — et
## c'est pourquoi l'auteur peut dire la même chose des autres systèmes : le jour où leurs fiches porteront un
## `hd`, la règle les concernera sans qu'une ligne ne change. Voir `FicheEntite.hd`, dont le défaut est VIDE
## pour cette raison : un défaut « 1d10 » aurait fait jeter tout le bestiaire du d100 à 1-10 PV.
##
## ⭐⭐ ELLE VAUT POUR TOUT CE QUI ENTRE EN SCÈNE, ALLIÉS INVOQUÉS COMPRIS (demande de l'auteur, 25 déc. 2026 :
## « les créatures invoquées alliées comme ennemis devraient avoir le même traitement à partir du moment où
## l'option est activée ») : les bandes d'une rencontre, un renfort d'IA en cours de combat, un allié invoqué par
## la troupe, et la nouvelle forme d'une métamorphose.
## ⚠️ UN HÉROS GARDE LES SIENS (ils sont gagnés niveau après niveau, voir appliquer_definition_classe) : sa fiche
## EST la partie, elle ne passe jamais par la porte qui tire.
##
## ⚠️ Comme les deux réglages de PV qui précèdent, cette constante n'est que le DÉPART : c'est le RÉGLAGE du
## joueur qui tranche (`Options.get_pv_des_ennemis_tires`).
const PV_DES_ENNEMIS_TIRES: bool = false

## LE SYSTÈME DE RÈGLES D'UNE PARTIE. Le d20 (D&D / Wizardry) et le d100 (le moteur d'origine,
## celui de l'Excel) ne se mélangent JAMAIS dans la même partie : c'est une option FIXE, choisie
## ici, et tout le jeu s'y conforme — les définitions de classe et de race, les caractéristiques
## utilisées, les fiches de monstre (FicheEntite.systeme) et les pouvoirs
## (FicheCapacite.systeme), qui portent tous leur système pour qu'on puisse ranger deux jeux
## de ressources côte à côte.
##
## C'est ce qui permet de faire deux créations différentes avec le même moteur.
enum SystemeRegles {
	D20,  ## D&D / Wizardry : classe d'armure, bonus de touche, 6 caractéristiques
	D100, ## Le moteur d'origine : att/def/matt/mdef, Agilité et Mental, PV et dégâts plus élevés
	## ⭐⭐⭐ LE JEU STRATÉGIQUE (SRPG) — LE TROISIÈME JEU DU MOTEUR (décision de l'auteur, 21 déc. 2026 : « il faut
	## qu'on fasse comme ça dans l'enum, appelle le système "SRPG" »).
	##
	## ⚠️⚠️ CE N'EST PAS UN MODE, C'EST UN SYSTÈME — et c'est la correction d'une couture. Ses règles vivaient jusqu'ici
	## accrochées au MODE stratégique (`ReglesCombat.pour_systeme` commençait par « si le mode est stratégique… »), alors
	## qu'un MODE dit COMMENT SE JOUE UNE BATAILLE (le plateau, le déploiement, les quantités) et qu'un SYSTÈME dit
	## COMMENT LE MONDE MARCHE (qui touche, qui critique, ce que la feuille affiche). Le mode stratégique était donc un
	## troisième système qui s'ignorait — et la feuille de personnage, qui ne connaît QUE le système (mesuré : elle ne
	## cite jamais le mode), ne pouvait pas le savoir.
	##
	## ⭐ CE QU'IL CONTIENT : le socle du d100 (dégâts, effets, résistances — inchangés, mots de l'auteur), PLUS les
	## quatre règles du combat stratégique (voir `ReglesStrategiques`), PLUS son vocabulaire (Skill, Speed, Magie,
	## Résistance, Luck — voir `NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME`), PLUS sa feuille (à venir).
	##
	## ⭐⭐ ET IL OUVRE LA PORTE À CE QUI SUIT : une expérience qui se calcule autrement (chantier annoncé : « créer ce
	## nouveau système simplifiera le fait d'avoir une méthode de calcul différente pour l'xp »), et le plateau utilisé
	## avec n'importe quelles règles — « on peut très bien utiliser le plateau et les cartes en d20 ».
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRÉ, comme tout ce qui se sauvegarde : le système part dans la sauvegarde sous forme
	## d'index (`SaveData.systeme_de_regles`), donc insérer au milieu rebrancherait les parties existantes.
	SRPG
}

## ⭐⭐⭐ LE MODE DE SAUVEGARDE D'UNE PARTIE (demande de l'auteur, 7 déc. 2026). C'est une propriété de la
## PARTIE et non un réglage qu'on retourne en jouant : le mode se choisit à la création (le défaut vient
## des options, voir Options.get_mode_par_defaut), il part dans la sauvegarde, et une partie commencée ne
## change PLUS de mode — passer de HARDCORE à MANUEL en cours de jeu serait une triche d'une seconde.
##
##   • HARDCORE — la partie s'écrit TOUTE SEULE : à chaque changement d'écran, à chaque début et fin de
##     combat, à chaque geste de gestion. Le joueur ne décide de rien, donc il ne peut rien annuler.
##   • MANUEL — l'écriture automatique ne touche JAMAIS le slot du joueur : elle alimente une sauvegarde
##     AUTOMATIQUE à part (voir GameState.chemin_autosave), qu'on ne peut reprendre QUE depuis l'écran de
##     chargement. Le slot, lui, ne bouge que sur un geste explicite : les boutons « Sauvegarder » de la
##     taverne et du menu de camp.
##
## ⚠️ Une sauvegarde d'avant ce champ est HARDCORE : c'est ce qu'elle était, et rien ne la change.
enum ModeSauvegarde {
	HARDCORE,  ## La partie s'écrit seule : le joueur ne peut rien annuler
	MANUEL     ## Le slot du joueur ne bouge que sur « Sauvegarder » ; l'autosave garde la reprise
}


## Le nom du mode, tel qu'il s'écrit à l'écran (la liste des sauvegardes). Comme les noms de réserves
## (voir get_nom_reserve_magie), le mot vit ICI et nulle part ailleurs.
static func get_nom_mode(mode: ModeSauvegarde) -> String:
	return "MANUEL" if mode == ModeSauvegarde.MANUEL else "HARDCORE"

## ⭐ L'ÉDITION du d20 : les trois donjons « d20 ascendant » que ce moteur sait faire tourner.
##
## ⚠️ Ce n'est PAS un système de règles : la partie reste en d20 (voir SystemeRegles), et c'est
## l'édition qui dit COMMENT les nombres se construisent au fil des niveaux. Elle se porte sur
## l'ENTITÉ, pas sur la partie.
##
## Les trois se distinguent par ce qu'elles ajoutent au NIVEAU (voir FicheEntite.get_terme_edition) :
##   • 3e : les compétences se paient en POINTS répartis à chaque montée, et un terme de niveau
##     pour les SAUVEGARDES seules (« 2 + niveau/2 » pour celles que la classe MAÎTRISE, « niveau/3 »
##     pour les autres);
##   • 4e : la moitié du niveau, arrondie vers le bas, sur TOUT ce qui se compare — CA,
##     défenses, compétences, initiative ;
##   • 5e : le bonus de maîtrise (2 + (niveau-1)/4) sur les compétences et les
##     sauvegardes MAÎTRISÉES seulement.
## Les termes affectant les jets d'attaque et le DD des sorts sont séparés dans terme_attaque
## et scaling_dd (pour les 3 éditions)
enum EditionD20 {
	EDITION_3,  ## points de compétence, plus les termes de ses sauvegardes (attaque et DD réglés à part)
	EDITION_4,  ## + niveau/2 partout (sauf attaque à régler ailleurs)
	EDITION_5   ## + bonus de maîtrise (compétences et sauvegardes maîtrisées, attaque et DD réglés à part)
}

## ⭐⭐⭐⭐⭐ LES TROIS JETS DE SAUVEGARDE DU d20, PAR LEUR NOM (25 déc. 2026 — demande de l'auteur : « regardes avec @tool si
## on peut avoir une liste qui découlerait de la liste des capacités connues de la ressource pour alimenter les
## dictionnaires qui les demandent »).
##
## ⚠️⚠️ CE NOM EST CELUI QUE LES FICHES ÉCRIVENT, ET IL N'ÉTAIT TENU EN CLAIR NULLE PART avant ce jour : il vit dans les
## trois champs de `FicheEntite` (`vigueur`, `reflexe`, `volonte`), dans la liste `sauvegardes_maitrisees` — lue par
## « `nom_stat in sauvegardes_maitrisees` » — et dans les CLÉS du dictionnaire `sauvegardes` d'une classe. ⭐ Une faute de
## frappe y est SILENCIEUSE : « viguer » ne maîtrise rien, « volontee » ne reçoit aucun bonus, et rien ne le dit. C'est ce
## catalogue qui donne son menu au champ comme à la clé du dictionnaire (voir `MenusDeLInspecteur`).
##
## ⚠️ Ces trois mots sont AUSSI les noms des champs de `FicheEntite` : on ne les renomme donc pas.
const SAUVEGARDES: Array[String] = ["vigueur", "reflexe", "volonte"]

## ⭐⭐⭐ LES DEUX FORMULES DU TERME DE LA 3e ÉDITION POUR LES SAUVEGARDES (demande de l'auteur, 24 déc. 2026 :
## « en 3ème tu peux faire un truc similaire à la 5ème et mettre un terme d'édition tel que :
## maîtrisée: 2 + niveau/2, non maîtrisée: niveau/3 — arrondi à l'inférieur comme d'habitude »).
##
## LA RÈGLE : c'est la MÊME paire que pose la 5e — la sauvegarde que la classe MAÎTRISE
## (`FicheEntite.sauvegardes_maitrisees`) contre les autres —, avec d'autres nombres : la maîtrisée suit
## le niveau de près, l'ordinaire le suit de loin. La 3e n'a donc plus de terme NUL sur une sauvegarde.
##
## ⚠️ LA DIVISION EST ENTIÈRE, celle de tout le projet (le Fix() du classeur VBA, voir Formules) :
## « niveau/2 » vaut 0 au niveau 1 et « niveau/3 » vaut 0 jusqu'au niveau 3. L'arrondi vers le bas n'est
## donc PAS écrit ici — il est dans la lecture de la formule, et nulle part ailleurs.
## ⚠️⚠️ ELLES VIVENT ICI ET NULLE PART AILLEURS : c'est `FicheEntite.get_terme_edition` qui les LIT, et
## personne ne recopie « 2 + niveau/2 » en clair.
const TERME_SAUVEGARDE_MAITRISEE_EDITION_3: String = "2 + niveau / 2"
const TERME_SAUVEGARDE_ORDINAIRE_EDITION_3: String = "niveau / 3"

## ⭐⭐⭐⭐⭐ LE LEXIQUE DU TERME D'ATTAQUE — POUR LE MENU DU CHAMP `terme_attaque` (5 janv. 2027).
##
## ⚠️⚠️ CE N'EST PLUS LA RÈGLE, ET C'EST TOUT LE CHANGEMENT. La décision de l'auteur : « j'aurais plutôt posé
## le terme_attaque_edition comme on a fait pour le scaling_DD (sur la definition de classe ET la ficheEntite)
## avec un défaut à "". On lit ensuite l'attaque quelle que soit l'édition (3e/4e/5e) : terme + table […]
## plutôt que d'avoir les termes enregistrés dans constant.gd avec des calculs compliqués, faire comme le DD ».
##
## LA RÈGLE VIT DONC DANS LES DONNÉES, sur le champ `terme_attaque` de la CLASSE et de la FICHE — exactement
## comme la croissance du DD, qui a quitté son énuméré le même jour. Ce que chaque édition y écrit :
##
##   • 3e : RIEN (le vide vaut 0) — c'est la TABLE de la classe qui parle, elle seule ;
##   • 4e : « niveau / 2 » ;
##   • 5e : le bonus de maîtrise.
##
## ⚠️ C'est une AIDE À LA SAISIE, jamais un verrou : le champ reste une chaîne, et une formule que ce
## catalogue ne connaît pas s'y écrit quand même — c'est ainsi qu'une quatrième règle s'ajoute sans qu'on
## touche au moteur.
const TERMES_D_ATTAQUE: Array[String] = [
	"",
	TERME_DEMI_NIVEAU,
	"niveau",
	DD_BONUS_DE_MAITRISE,
]

## ⭐⭐⭐ LES TROIS PROGRESSIONS D'ATTAQUE DE LA 3e, PROPOSÉES PAR LE MENU (voir MenusDeLInspecteur) : elles
## s'écrivent dans le champ `attaque` de la classe, comme n'importe quelle progression.
##
## ⚠️ LE CLERC EST À 3/4, ET C'EST L'AUTEUR QUI S'EST CORRIGÉ (25 déc. 2026 : « Arf je me suis planté pour
## le clerc c'est 3/4 * niveau et pas 2/3 ») : sa première demande disait 2/3, la valeur juste est celle-ci
## — et c'est bien la progression du prêtre du livre (+0, +1, +2, +3, +3, +4…).
##
## ⚠️⚠️ CE SONT DES SUGGESTIONS, JAMAIS UN VERROU, et l'énuméré qui les nommait a disparu : il n'a JAMAIS
## servi (aucune classe du projet ne déclarait de progression, mesuré le 5 janv. 2027), et il obligeait le
## moteur à tenir la correspondance « nom → formule » que la classe peut écrire elle-même.
const PROGRESSIONS_D_ATTAQUE_3E: Array[String] = [
	"",
	"niveau",
	"niveau * 3 / 4",
	"niveau / 2",
]

## ⭐⭐⭐⭐ LE MALUS DE LA 3e ÉDITION SUR UNE ARME QUE LA CLASSE NE MAÎTRISE PAS (règle de l'auteur, 25 déc. 2026 :
## « en 3e les malus sont cumulables » — c'est la règle qui accompagnait celle du −4 sur une arme inconnue).
##
## LA RÈGLE : en 3e, la maîtrise d'une arme n'est pas une CONDITION pour frapper — tout le monde frappe avec tout —,
## mais une arme dont la classe ne connaît pas la famille se manie MAL : −4 au jet d'attaque. C'est le pendant exact
## du choix de la 5e (là, l'arme inconnue ne reçoit pas le bonus de maîtrise) et le contraste avec la 4e (là, l'arme
## CONNUE ajoute son propre bonus, voir `FicheItem.bonus_maitrise_4e`).
##
## ⚠️⚠️ C'EST UN MALUS COMME UN AUTRE, ET IL SE CUMULE : rien n'écrase rien. Un personnage qui frappe de la MAIN
## SECONDAIRE avec une arme inconnue paie les DEUX — ce −4 et la pénalité de sa main gauche
## (`penalite_main_secondaire`) — parce que ce sont deux raisons différentes : la famille qu'il ne connaît pas, et la
## main qui n'est pas la bonne. Le jour où une capacité lui enseignera la famille, c'est ce −4 SEUL qui disparaît.
##
## ⚠️ NÉGATIF, ET ÉCRIT TEL QUEL : la valeur S'AJOUTE au jet d'attaque. La porter à 0 éteint la règle sans toucher une
## ligne de code. Le seul endroit qui la lit est `FicheEntite.get_ajustement_de_maitrise_de_l_arme`, et personne ne
## recopie « -4 » ailleurs.
const MALUS_ARME_NON_MAITRISEE_EDITION_3: int = -4

## ⭐⭐⭐ COMMENT LE REPOS REND LES PV ET LES MP — un RÉGLAGE DE LA PARTIE, offert en choix dans le
## fichier de configuration (voir ConfigurationPartie.repos_type) :
##
##   • ROLL    : on rend un JET, lu par DiceUtils (« 1 », « 1d8 », « 2d8 »…) et augmenté du
##               MODIFICATEUR DE CONSTITUTION du personnage ;
##   • PERCENT : on rend une PART de ce qui manque (0.5 = la moitié, 1.0 = tout).
##
## Les deux ne concernent QUE les PV et les MP — les mêmes constantes servent aux deux réserves
## (REPOS_*_PV_ROLL / REPOS_*_PV_PERCENT, plus bas). Le SP, la fatigue et les emplacements de
## sorts ont leurs propres réglages, qui ne changent pas avec ce choix : voir Repos et QualiteRepos.
##
## ⚠️ `REPOS_BASE_TYPE` n'est que le POINT DE DÉPART du code : ensuite, c'est la configuration de la
## partie qui fait foi (voir Repos.get_type_de_repos, seul endroit qui pose la question).
enum RestTypeValues {
	ROLL,
	PERCENT
}

## Le nom AFFICHÉ d'un mode de repos, pour le journal du démarrage et les écrans.
const NOMS_REPOS_TYPES: Dictionary = {
	RestTypeValues.ROLL: "repos au jet (+ modificateur de Constitution)",
	RestTypeValues.PERCENT: "repos au pourcentage",
}

static func get_nom_repos_type(type: RestTypeValues) -> String:
	return NOMS_REPOS_TYPES.get(type, "repos au jet")

## Le nom d'une édition, pour le journal et les écrans. Rend « d20 » si l'édition est inconnue.
static func get_nom_edition(edition: EditionD20) -> String:
	match edition:
		EditionD20.EDITION_3:
			return "d20 (3e édition)"
		EditionD20.EDITION_4:
			return "d20 (4e édition)"
		EditionD20.EDITION_5:
			return "d20 (5e édition)"
	return "d20"

## ⚠️ Le réglage de règles de la PARTIE (voir le commentaire des caractéristiques plus bas).
## C'est une `static var` et non une `const` pour une seule raison : l'écran de mise au point des
## combats (Scenes/Debug/combat_debug.tscn) doit pouvoir basculer d20/d100 pour essayer une
## ressource dans les deux systèmes. Rien d'autre ne l'écrit, et une valeur changée à l'exécution
## ne survit pas au redémarrage : le projet reste la référence.
## Le système de règles PAR DÉFAUT du projet : la seule ligne à changer pour faire un jeu en d100.
##
## ⚠️ Ce n'est PAS la vérité en cours de partie : celle-ci vit dans `GameState.systeme_de_regles`,
## qui est sauvegardée (un jeu joue d20 ou d100, jamais les deux). Cette constante ne sert qu'à
## initialiser ce champ — la lire pour juger un jet serait une erreur.
const SYSTEME_DE_REGLES: SystemeRegles = SystemeRegles.D20

const NOMS_SYSTEMES: Dictionary = {
	SystemeRegles.D20: "d20",
	SystemeRegles.D100: "d100",
	## ⭐ Le nom court du jeu stratégique (21 déc. 2026) : c'est lui qu'on lit dans un journal (« Système : srpg »).
	SystemeRegles.SRPG: "srpg"
}

## Nom court d'un système ("d20"), pour les journaux et les résumés.
static func get_nom_systeme(systeme: SystemeRegles) -> String:
	return NOMS_SYSTEMES.get(systeme, "d20")

## Le nom AFFICHÉ de la réserve de magie : le d100 l'appelle « TP » (les points de technique
## du classeur d'origine), le d20 « MP ». C'est purement de l'affichage — en interne la
## réserve reste `mp_*`, et la SECONDE réserve a son propre nom juste en dessous.
static func get_nom_reserve_magie() -> String:
	return "TP" if GameState.systeme_de_regles == SystemeRegles.D100 else "MP"


## ⭐⭐⭐ LE NOM AFFICHÉ DE LA SECONDE RÉSERVE (`sp_actuels` / `sp_max`) : « SP », le nom de ses variables,
## et rien d'autre (demande de l'auteur, 9 déc. 2026 : « ce que tu appelles “vigueur” [...] je souhaite
## que tu le nommes SP comme sa référence dans les variables »).
##
## ⚠️⚠️ NE PAS CONFONDRE AVEC LA VIGUEUR : le mot « Vigueur » appartient au JET DE DÉFENSE du d20 — le
## champ `FicheEntite.vigueur`, la clé `sauvegardes["vigueur"]`, le bonus d'objet `bonus_vigueur`,
## l'abrégé « VIG » et l'énuméré `TypeSauvegarde.VIGUEUR` (voir ReglesD20.DEFENSES_DE_SAUVEGARDE) — et à
## lui SEUL. Cette réserve-ci n'a jamais été une vigueur : c'est un réservoir de plus, et deux choses qui
## ne veulent pas dire la même chose ne peuvent pas porter le même mot à l'écran.
##
## ⚠️ Comme les autres noms de réserves et de modes (voir get_nom_reserve_magie, get_nom_mode), le mot
## vit ICI et nulle part ailleurs : les écrans et les journaux le LISENT.
static func get_nom_reserve_sp() -> String:
	return "SP"


## ==============================================================================
## COMMENT ON NOMME LA DÉFENSE ET L'ATTAQUE D'UN OBJET
## ==============================================================================
## Un objet qui renforce la défense écrit TOUJOURS dans le même champ — `bonus_classe_armure` —
## mais les deux systèmes ne l'appellent pas pareil : le d20 dit « CA » (sa classe d'armure
## s'ajoute à 10), le d100 dit « Déf » (sa défense se CALCULE : Constitution + l'armure, voir
## STATS_DERIVEES_D100). Même chose pour le bonus d'attaque : « Attaque » en d20, « Att » en
## d100, où c'est la Force qui touche. C'est de l'AFFICHAGE — la donnée ne change pas de champ.
static func get_nom_defense() -> String:
	return "Déf" if GameState.systeme_de_regles == SystemeRegles.D100 else "CA"


static func get_nom_attaque() -> String:
	return "Att" if GameState.systeme_de_regles == SystemeRegles.D100 else "Attaque"


## ⭐⭐ LE MALUS D'ENCOMBREMENT, dans l'échelle du système : il vient des constantes ci-dessus (2 points
## en d20, 10 en d100). Même morsure, deux façons de la dire — c'est le palier « Encombré » qui s'en
## sert, et lui seul (voir Charge).
static func get_malus_encombrement() -> int:
	if GameState.systeme_de_regles == SystemeRegles.D100:
		return CHARGE_D100_EFFET_ENCOMBRE
	return CHARGE_D20_EFFET_ENCOMBRE


## ⭐⭐ LE MALUS DE SURCHARGE, sur le même principe : le second palier a SA valeur (demande de l'auteur,
## 8 déc. 2026), pour qu'on puisse les régler séparément. Il s'ajoute à l'immobilisation, qui reste la
## punition principale de ce palier.
static func get_malus_surcharge() -> int:
	if GameState.systeme_de_regles == SystemeRegles.D100:
		return CHARGE_D100_EFFET_SURCHARGE
	return CHARGE_D20_EFFET_SURCHARGE


## ==============================================================================
## COMMENT UN PERSONNAGE OBTIENT SES CARACTÉRISTIQUES
## ==============================================================================
## Un choix de RÈGLES, comme SYSTEME_DE_REGLES — ni une affaire de classe ni un style de jeu : les deux jeux
## n'ont pas la même création. Le d20 (Wizardry) fait répartir une réserve de points ; le
## d100 ne distribue RIEN : on choisit une classe, et c'est elle qui donne le profil (base
## fixe + ses modificateurs de classe, comme une race en donne en d20).
enum MethodeCaracteristiques {
	AUCUNE,      ## base fixe (BASES_SANS_REPARTITION : 10 en d20, 7 en d100) + les modificateurs
	REPARTITION, ## base + une réserve de points à répartir : le d20 / Wizardry
	TIRAGE       ## un lancer de jet par caractéristique (voir ConfigurationPartie.jet_caracteristiques)
}

## ⭐ LA MÉTHODE EST UNE RÈGLE DE PARTIE (ConfigurationPartie.methode_caracteristiques), comme le mode
## de montée : l'auteur la choisit dans le fichier de configuration de son jeu. Ce qui reste ICI,
## c'est la valeur de DÉPART d'un système, pour une configuration qui n'en dit rien — et c'est
## CreationPersonnage.get_methode() qui lit.
##
## ⚠️ Elle vivait ici en `const METHODE_CARACTERISTIQUES` : c'était un réglage de partie déguisé en
## constante du moteur. Rien d'autre ne l'a remplacée — la valeur de la partie l'a fait.
const METHODE_CARACTERISTIQUES_PAR_SYSTEME: Dictionary = {
	## Le d20 (Wizardry) fait répartir une réserve de points…
	SystemeRegles.D20: MethodeCaracteristiques.REPARTITION,
	## …et le d100 ne distribue RIEN : on choisit une classe, et c'est elle qui donne le profil.
	SystemeRegles.D100: MethodeCaracteristiques.AUCUNE,
}

static func get_methode_caracteristiques_par_defaut(systeme: SystemeRegles) -> MethodeCaracteristiques:
	return METHODE_CARACTERISTIQUES_PAR_SYSTEME.get(systeme, MethodeCaracteristiques.REPARTITION)


## ⭐ LA BASE D'UNE RÉPARTITION, par système : c'est le plancher d'où part chaque caractéristique,
## AVANT les modificateurs (la race les ajoute, la classe aussi — voir CreationPersonnage
## .get_stats_finales). Le d20 part de 8, le d100 de 4 : son classeur donne des profils de classe
## plus généreux, la base est donc plus basse pour retrouver les mêmes totaux.
##
## ⚠️ Ne concerne QUE la répartition : le mode AUCUNE a la sienne (BASES_SANS_REPARTITION, 10 en d20
## et 7 en d100) et le mode TIRAGE part du dé lui-même.
const BASES_DE_REPARTITION: Dictionary = {
	SystemeRegles.D20: 8,
	SystemeRegles.D100: 4,
}

static func get_base_de_repartition(systeme: SystemeRegles) -> int:
	return int(BASES_DE_REPARTITION.get(systeme, 8))


## ⭐ LE JET PAR DÉFAUT D'UNE MÉTHODE — la même chaîne, lue par DiceUtils (voir
## ConfigurationPartie.jet_caracteristiques) :
##   • REPARTITION : ce qui remplit la RÉSERVE de points, un entier fixe (« 27 ») ou des dés
##     (« 1d10e+4 » : la réserve est alors tirée à chaque personnage) ;
##   • TIRAGE : ce qui est lancé UNE FOIS PAR CARACTÉRISTIQUE (« 4d6h3 », notation de DiceUtils).
## ⚠️ Les deux lectures passent par `DiceUtils.get_value` : un nombre est une formule sans dé, et une
## formule est légitime dans les DEUX modes. Ce qui les distingue n'est pas la chaîne écrite, c'est ce
## qu'on en fait — une réserve qu'on répartit, ou une valeur qui remplace la caractéristique.
## ⚠️ Et JAMAIS `int(texte)` : Godot COLLE les chiffres qu'il rencontre, si bien que
## int(« 1d10e+4 ») vaut 1104 — c'est ainsi que l'écran de création a affiché « 1104 points à
## répartir » le jour où ce jet a été écrit dans le champ des points.
## ⚠️ Le défaut suit la MÉTHODE, pas le système : c'est elle qui lit la chaîne, et un défaut de
## répartition en mode TIRAGE donnerait un même score à tout le monde.
const JETS_CARACTERISTIQUES_PAR_METHODE: Dictionary = {
	MethodeCaracteristiques.AUCUNE: "",
	MethodeCaracteristiques.REPARTITION: "1d10e+4",
	MethodeCaracteristiques.TIRAGE: "4d6h3",
}

static func get_jet_caracteristiques_par_defaut(methode: MethodeCaracteristiques) -> String:
	return str(JETS_CARACTERISTIQUES_PAR_METHODE.get(methode, "15"))


## ⭐⭐ LA BASE DU MODE AUCUNE, par système : 10 en d20 (où ce mode n'arrive jamais — le d20 répartit
## ou tire), **7 en d100**, où c'est le mode du classeur. Le modificateur de la race et le profil de
## la classe s'y AJOUTENT, comme partout.
##
## ⚠️ C'est une BASE, pas une valeur : le profil d'une classe du d100 est exprimé en « colonnes B- du
## classeur − cette base » (voir DefinitionsPersonnage.MODIFICATEURS_D100_PAR_CLASSE). La changer
## décale donc les profils avec elle : ce qui doit rester vrai, c'est `base + profil = la feuille`.
const BASES_SANS_REPARTITION: Dictionary = {
	SystemeRegles.D20: 10,
	SystemeRegles.D100: 7,
	## ⭐ Le SRPG partage la base du d100 (c'est son socle) : 7 (21 déc. 2026).
	SystemeRegles.SRPG: 7,
}

static func get_base_sans_repartition(systeme: SystemeRegles) -> int:
	return int(BASES_SANS_REPARTITION.get(systeme, 7))


## ⭐⭐⭐ LES CARACTÉRISTIQUES DU SRPG : voir `STATS_SYSTEME_SRPG`, à côté des deux autres listes de système — c'est là
## que la vérité vit depuis le 21 déc. 2026. ⚠️ La liste était ici, accrochée au MODE ; elle est partie avec le reste.

## Cette caractéristique est-elle de celles qu'une CLASSE peut nommer, DANS SON SYSTÈME ? ⚠️⚠️ LA QUESTION SE POSE PAR
## SYSTÈME, JAMAIS DANS L'ABSOLU (21 déc. 2026) : la Chance du SRPG n'existe pas en d100, et une classe d100 qui la
## nommerait créerait un champ que personne ne lit. La liste vient donc de `get_stats_du_systeme`, seule source.
static func est_une_caracteristique_de_classe(cle: String, systeme: SystemeRegles) -> bool:
	return get_stats_du_systeme(systeme).has(cle)


## ⭐⭐⭐ LES NOMS AFFICHÉS, PAR SYSTÈME (21 déc. 2026) : dans le jeu SRPG, les mêmes caractéristiques se lisent avec
## les mots de son jeu — Skill, Speed, Defense, Magie, Résistance — et sa Chance garde son nom.
##
## ⚠️⚠️ PAR SYSTÈME, ET PLUS PAR MODE : cette table était rangée sous `ModeDeCombat.STRATEGIQUE`, comme si le plateau
## décidait du vocabulaire des règles. Un mode dit comment se joue une bataille ; ce que le monde appelle la Dextérité
## appartient au jeu qu'on joue. Même correction que pour les règles elles-mêmes.
##
## ⚠️⚠️ LES CLÉS DU CODE NE CHANGENT PAS, ET C'EST TOUT L'INTÉRÊT : « intelligence » reste `intelligence` dans les
## fiches, les formules et les sauvegardes ; seule la LECTURE change. `mag = intelligence + bonus magique` continue
## donc de valoir sans qu'une seule formule soit touchée.
const NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME: Dictionary = {
	SystemeRegles.SRPG: {
		"force": "Force",
		"dexterite": "Skill",
		"agilite": "Speed",
		"constitution": "Defense",
		"intelligence": "Magie",
		"mental": "Résistance",
		"chance": "Chance",
	},
}

## LE NOM AFFICHÉ D'UNE CARACTÉRISTIQUE pour un système : celui qu'il déclare, et le nom court du moteur sinon —
## un système muet (ou -1, « je ne me prononce pas ») ne change donc RIEN à ce que les écrans affichent aujourd'hui.
static func get_nom_de_caracteristique(cle: String, systeme: int = -1) -> String:
	var table: Dictionary = NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME.get(systeme, {})
	if table.has(cle):
		return str(table[cle])
	return str(cle).capitalize()

const NOMS_METHODES_CARACTERISTIQUES: Dictionary = {
	MethodeCaracteristiques.AUCUNE: "aucune répartition",
	MethodeCaracteristiques.REPARTITION: "répartition de points",
	MethodeCaracteristiques.TIRAGE: "tirage de dés"
}

## Nom affiché d'une méthode de création ("répartition de points"), pour les écrans et les
## journaux. Le paramètre est OBLIGATOIRE : la méthode est celle de la PARTIE, et c'est
## CreationPersonnage.get_methode() qui la connaît — la lui faire deviner ici ferait une seconde
## source de vérité.
static func get_nom_methode_caracteristiques(methode: MethodeCaracteristiques) -> String:
	return NOMS_METHODES_CARACTERISTIQUES.get(methode, "inconnue")

###########################
## Tables & Enums
###########################
## ⭐⭐⭐⭐⭐ LA RARETÉ — « LA CATÉGORIE DE NIVEAU » D'UNE CHOSE DU JEU (7 janv. 2027, demande de l'auteur : « une
## catégorie de niveau aux effets et armes, pour que si la source a une catégorie supérieure à celle d'une
## résistance ou d'une immunité à un type de dégâts, elle l'ignore »).
##
## ⚠️⚠️ L'ORDRE EST LA RÈGLE : il va du plus commun au plus rare, et c'est lui qui dit qui perce qui (voir
## `rarete_perce`). « AUCUN » est en TÊTE ET NE SE COMPARE JAMAIS : c'est le DÉFAUT, il veut dire « cette donnée ne
## se prononce pas » — et une source comme une protection qui se taisent ne percent rien (décision de l'auteur :
## « il faut une catégorie des DEUX côtés »).
## ⚠️ UNE VALEUR S'AJOUTE À LA FIN (l'énuméré se sauvegarde en indices) : « AUCUN » est la seule exception, et c'est
## la tête de l'échelle depuis toujours.
##
## ⭐ UNE SEULE ÉCHELLE POUR TOUT LE JEU (même demande) : elle remplace celle des affixes, qui n'en était qu'une
## moitié — cinq niveaux, sans « magique », « mythique », « artefact » ni « divin » (voir FicheAffixe.rarete et
## Affixes.enrichir, qui reçoivent donc celle-ci). ⚠️ AUCUN `.tres` du projet ne stockait de rareté d'affixe : le
## remplacement ne touche aucune donnée. Les huit noms de RARITY_COLORS en étaient déjà les huit niveaux.
##
## ⭐⭐⭐⭐⭐ « COMMUN » EST AUSSI LE NIVEAU DES PROTECTIONS « CONTRE LES ARMES NON MAGIQUES » (8 janv. 2027) : c'est la
## lecture exacte du « resistance to bludgeoning, piercing, and slashing from NONMAGICAL weapons » de 5e — la
## protection est du niveau d'une arme ORDINAIRE, donc une source d'AUCUN (une arme ordinaire, le défaut du jeu) ni de
## COMMUN ne la percent, et MAGIQUE et au-dessus la percent. Les 126 fiches du bestiaire d20 concernées la portent par
## l'effet partagé `Resources/Effects/*_armes_non_magiques*.tres` (voir
## `Outils/armes_non_magiques_des_monstres.gd`, la passe qui les a posées, et `Tests/test_armes_non_magiques.gd`).
enum Rarete {
	AUCUN, # 0 — « je ne me prononce pas », ni une source ni une protection
	COMMUN, # 1
	MAGIQUE, # 2 — l'ancien « peu commun » des affixes
	RARE, # 3
	EPIQUE, # 4
	MYTHIQUE, # 5
	LEGENDAIRE, # 6
	ARTEFACT, # 7
	DIVIN, # 8
}


## ⭐⭐⭐⭐⭐ LES MATIÈRES D'ARME — LE SECOND AXE, À CÔTÉ DE `Rarete` (10 janv. 2027, demande de l'auteur : « il faut
## faire une catégorie en parallèle »).
##
## Une matière répond à une AUTRE question que la rareté, et les deux ne se mélangent JAMAIS : la rareté dit « assez
## puissant pour percer ? », la matière dit « de quoi la lame est-elle faite ? ». Une arme DIVINE en fer ne blesse pas
## un loup-garou mieux qu'une hache ordinaire, et une lame d'argent reste une lame d'argent — voir `matiere_perce`.
##
## ⭐ LES DEUX MATIÈRES SONT CELLES DU COMPENDIUM 5e (mesuré : 27 créatures « silvered », 8 « adamantine ») : les
## lycanthropes et la plupart des diables veulent de l'ARGENT, les golems, la gargouille, l'horreur casquée, le xorn
## et Ogremoch de l'ADAMANTINE. Une valeur s'ajoute À LA FIN (l'énuméré se sauvegarde en indices).
## ⚠️ AUCUNE est le DÉFAUT et veut dire « je ne me prononce pas » : ni une arme ni une protection qui se taisent ne
## percent quoi que ce soit (même garantie que `Rarete.AUCUN`).
enum Matiere {
	AUCUNE, # 0 — « je ne me prononce pas »
	ARGENT, # 1 — les armes argentées
	ADAMANTINE, # 2 — les armes en adamantine
	FER_FROID,
	MITHRIL
}


## La couleur d'une rareté, pour les écrans qui l'affichent — INDEXÉE PAR L'ÉNUMÉRÉ, comme lui.
## ⚠️ Elle n'est lue par personne aujourd'hui : c'est la table que l'auteur tenait à la main, mise à la bonne clé
## le jour où l'échelle est devenue unique (voir `get_couleur_rarete`).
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
	## Ajouté EN FIN d'énumération : les types sont sauvegardés comme des index (dans les
	## résistances des fiches, les éléments des capacités…), insérer au milieu rebrancherait
	## tous les éléments existants sur le mauvais type.
	POISON, #12
	## ==============================================================================
	## LES TYPES DU d100 (classeur d'origine, feuille « Party data »)
	## ==============================================================================
	## Le d100 a sa propre liste de 24 types (voir TYPES_DEGATS_SYSTEME_D100). Les deux jeux
	## ne se mélangent jamais dans une partie, mais ils PARTAGENT cet énuméré : un type qui
	## veut dire la même chose des deux côtés (Feu, Poison, Sacré…) n'existe qu'une fois.
	## Toujours en fin d'énumération, pour la même raison que POISON.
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
	## Ajouté EN FIN d'énumération, comme les autres : c'est le « thunder » de D&D 5e, dont le
	## moteur n'avait pas l'équivalent (un son brutal, qui n'est ni la Force ni la Magie). Le d100
	## garde ses 24 types de la feuille et ne s'en sert pas.
	SONIQUE #27
}

## ⭐⭐⭐⭐ LE NOM DES TYPES DE DÉGÂTS, EN MINUSCULES ET DANS L'ORDRE DE L'ÉNUMÉRÉ (25 déc. 2026).
##
## ⚠️⚠️ C'EST LA SEULE FAÇON DE NOMMER UN TYPE DE DÉGÂTS, et elle est écrite ici parce que trois endroits en avaient
## besoin : le journal de combat (`ReglesCombat`), le menu de l'inspecteur — les clés d'une résistance s'écrivent en
## CHIFFRES dans les fiches, « 3 », et un chiffre faux donne une résistance au mauvais élément, en silence — et l'essai
## qui vérifie que chaque type est proposé. L'énuméré, lui, s'écrit en MAJUSCULES (la convention de Godot pour un membre)
## et les mots du jeu s'écrivent en minuscules comme le reste (« feu », jamais « Feu »), exactement comme le
## `TypeDegats.keys()[i].to_lower()` que les appelants faisaient à la main.
##
## ⚠️ L'ORDRE EST CELUI DE L'ÉNUMÉRÉ, DONC LE RANG EST LA VALEUR : `get_noms_des_types_de_degats()[3]` est « feu » et
## `TypeDegats.FEU` vaut 3. C'est ce qui permet de nommer la clé d'un dictionnaire écrite « 3 ».
static func get_noms_des_types_de_degats() -> Array[String]:
	var noms: Array[String] = []
	for nom in TypeDegats.keys():
		noms.append(str(nom).to_lower())
	return noms

## Les types du d20 (D&D / Wizardry) : ceux que ses règles attaquent et que sa fiche affiche.
##
## ⚠️ Les DEUX DERNIERS sont venus avec l'import de D&D 5e : sans eux, « thunder » (le sonique)
## n'avait aucun équivalent et « psychic » tombait sur un type absent de cette liste. Ils sont
## AJOUTÉS À LA FIN pour ne pas déplacer les treize premiers, dont l'ordre est celui que la fiche
## affiche et celui des résistances déjà écrites.
const TYPES_DEGATS_SYSTEME_D20: Array[TypeDegats] = [
	TypeDegats.TRANCHANT, TypeDegats.PERFORANT, TypeDegats.CONTONDANT, TypeDegats.FEU,
	TypeDegats.FROID, TypeDegats.ACIDE, TypeDegats.ELECTRICITE, TypeDegats.FORCE,
	TypeDegats.MAGIQUE, TypeDegats.SACRE, TypeDegats.NECROTIQUE, TypeDegats.SOIN,
	TypeDegats.POISON, TypeDegats.PSYCHIQUE, TypeDegats.SONIQUE
]

## Les 24 types du d100, DANS L'ORDRE DE LA FEUILLE D'ORIGINE. Les résistances du d100 sont
## MULTIPLICATIVES : 1 = normal, 0,5 = résiste, 1,5 = vulnérable, 0 = le type ne fait rien.
## ⚠️ Bio / Mécanique / Mort-vivant ne sont pas des éléments mais des NATURES : presque tout
## la région est à 0 dessus, et seuls les êtres du type correspondant sont à 1 (une capacité
## « Mech » ne touche donc que les machines, une « Bio » que le vivant).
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

## ⭐⭐⭐⭐⭐ LA CATÉGORIE ER — LES CINQ ÉLÉMENTS DU d20 (7 janv. 2027). C'est ce que protège une « ER n », celle de la
## fiche (`FicheEntite.er`) comme celle des effets qui visent `EffectTarget.ER` : l'auteur l'a nommée lui-même le
## 17 déc. 2026 (« ER et DR c'est un poil différent, en gros ce sont des catégories globales »).
##
## ⚠️ C'EST UNE CATÉGORIE, PAS UN TYPE : un effet ER ignore son propre `type_degats` et couvre ces cinq-là d'un coup —
## feu, froid, électricité, acide, poison. C'est le pendant de la liste des trois types PHYSIQUES, qui est celle de la
## DR et vit dans `FicheEntite.get_reduction_totale` (des POINTS retirés, là où une ER est un POURCENTAGE).
## ⚠️⚠️ UNE SEULE SOURCE : la règle (`FicheEntite.get_resistance_totale`) et sa doc lisent CETTE liste, jamais une
## copie — la liste était écrite en clair dans la branche ER jusqu'à ce que la « ER n » de la fiche ait besoin de la même.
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
	## renommer ici ne change aucun index, donc aucune sauvegarde (voir DefinitionsPersonnage).
	## ⚠️ Toujours en fin d'énumération : les classes sont sauvegardées par index.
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
	## Ils existent pour qu'une créature puisse MONTER DE NIVEAU en suivant les règles de son
	## édition : c'est la classe qui porte la progression, comme pour un personnage — un monstre
	## gagné par une formule ne peut pas suivre deux règles à la fois.
	## ⚠️ Toujours en fin d'énumération : les classes sont sauvegardées par index.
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
	## Le CHARISME de la fiche (le « chance » des caractéristiques) : le d20 s'en sert — le paladin
	## y ajoute son Charisme à toutes ses sauvegardes — et le d100 non. Ajouté EN FIN, comme les
	## précédents : un .tres garde l'index qu'il a sauvegardé.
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

## COMMENT ON MONTE DE NIVEAU — c'est LA RÈGLE DE LA PARTIE, et elle seule. Elle vit dans la
## configuration de partie (ConfigurationPartie.mode_montee) ; le système ne fournit plus qu'une
## VALEUR DE DÉPART (voir `get_mode_montee_par_defaut`), et ensuite c'est ce champ qui fait foi.
##
##   • IMMEDIATE    : l'XP suffit — on monte tout de suite, même en plein donjon ;
##   • REPOS        : il faut avoir CAMPÉ ou DORMI à l'auberge pour que la montée soit proposée ;
##   • ENTRAINEMENT : uniquement au centre d'entraînement, dans une ville qui en a un. ⭐ Si la
##                    classe ne déclare AUCUN coût (`cout_entrainement`), la montée y est GRATUITE :
##                    la seule limitation est d'être au centre. Une table renseignée fait payer
##                    ce coût en plus.
enum ModeMontee {
	IMMEDIATE,
	REPOS,
	ENTRAINEMENT
}

## Le nom AFFICHÉ d'un mode de montée, pour les journaux et les écrans (« Progression : … »).
const NOMS_MODES_MONTEE: Dictionary = {
	ModeMontee.IMMEDIATE: "montée immédiate, dès que l'XP suffit",
	ModeMontee.REPOS: "montée au repos (campement ou auberge)",
	ModeMontee.ENTRAINEMENT: "montée au centre d'entraînement"
}

static func get_nom_mode_montee(mode: ModeMontee) -> String:
	return NOMS_MODES_MONTEE.get(mode, "montée au repos")


## LA VALEUR DE DÉPART d'un système : ce n'est PAS une règle, c'est le point de départ qu'une
## configuration prend quand elle n'en dit rien (voir ConfigurationPartie.defaut). Le d20 demande un
## repos, le d100 monte dès que l'XP est là — son classeur ne connaît pas d'auberge.
const MODE_MONTEE_PAR_SYSTEME: Dictionary = {
	SystemeRegles.D20: ModeMontee.REPOS,
	SystemeRegles.D100: ModeMontee.IMMEDIATE
}

static func get_mode_montee_par_defaut(systeme: SystemeRegles) -> ModeMontee:
	return MODE_MONTEE_PAR_SYSTEME.get(systeme, ModeMontee.REPOS)

## Un coût qui dépend du style passe par DefinitionClasse.get_cout_capacite() :
## c'est lui qui traduit le style de la CLASSE en AbilityCost.
## On garde le type de donnée là où il n'y a qu'un type de magicien (aliases) :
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
			return "entrée du donjon"
		Teleportation.SITE_CONNU:
			return "lieu déjà connu"
		_:
			return "aucune"

enum Distance {
	CLOSE = 1,  # Mêlée / Ligne de front (Portée >= 1)
	MEDIUM = 2, # Lance, Hallebarde, Dague de jet (Portée >= 2)
	LONG = 3    # Arc, Arbalète, Magie (Portée >= 3)
}

## ⭐⭐⭐ QUI EST QUI SUR UN PLATEAU TACTIQUE (13 déc. 2026) : le plateau ne connaît qu'un CAMP — une valeur
## qu'il compare à une autre pour savoir qui l'on traverse (règle de l'auteur : « on traverse un allié, pas
## un ennemi », voir PlateauTactique). C'est ICI qu'on donne un sens à ces valeurs, et nulle part ailleurs.
## ⚠️ Le camp de la troupe du joueur est 0 : c'est l'ordre habituel, et le sens du silence.
enum CampTactique {
	HEROS,   # la troupe du joueur (voir GameState.equipe_active)
	ENNEMIS  # la rencontre en cours (voir GameState.rencontre_en_cours)
}

## Ce qu'un pouvoir (ou une capacité) demande pour être lancé : la DONNÉE en décide, jamais la
## classe (voir FicheCapacite.cost). Une classe qui a des emplacements dans sa table ET du mana
## peut donc utiliser les deux selon ce que ses sorts déclarent.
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

## ⭐⭐⭐ L'EFFET D'UN POUVOIR DU CLASSEUR — l'état qu'il POSE, ou les deux cas particuliers qui n'en
## posent aucun. Deux colonnes du classeur parlent ce vocabulaire, et il sert donc aux DEUX :
##   • sa colonne 16, « Target », quand le « Type » vaut « Effect », « Dispel » ou « Death » —
##     c'est l'action PRINCIPALE du pouvoir, et l'auteur la pose dans `ParametresD100.statut_principal` ;
##   • sa colonne 22, « EffType » — le SECOND effet, dans `ParametresD100.type_effet_secondaire`.
## Le VBA les compare toutes les deux dans des `Select Case` : « Poison », « Disease », « Paralysis »,
## « Sleep », « Seals », « Death », « Cure status » — et tout le reste retombait chez lui sur une simple
## phrase (« X is affected by secondary effect from action! »).
##
## ⭐ L'auteur l'a voulu en ENUM et non en chaîne : « ça fait plus propre qu'une string qui est sujette
## aux erreurs de frappe », et pour ajouter un effet un jour, on AGRANDIT la liste — ⚠️ EN FIN, comme
## pour `Effect` : ces valeurs sont des indices, on n'insère jamais au milieu.
##
## ⚠️⚠️ TOUT SE POSE À LA MAIN dans « Paramètres d100 » du pouvoir : les pouvoirs déjà importés portent
## les animations que l'auteur y a mises, et il ne veut plus d'import.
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

## ⭐⭐⭐⭐⭐ CE QU'UNE PROTECTION ANTI-MAGIE FAIT DU SORT QU'ELLE ARRÊTE (26 déc. 2026, demande de l'auteur :
## « le type de protection : protect/reflect/absorp (protect = annule le sort sur le personnage, reflect = renvoie
## l'effet sur le lanceur, absorb = protect + nourrit les slots du personnage du niveau de sort absorbé (sans
## dépasser son maximum évidemment). La protection reste individuelle, les autres personnages eux sont atteints
## normalement. »).
##
## ⚠️ LES TROIS ANNULENT LE SORT SUR LEUR PORTEUR : c'est leur point commun, et c'est ce qui les distingue d'une
## immunité, qui n'a ni valeur ni choix. Ce qui change, c'est ce qu'elles font EN PLUS.
##
## ⭐ Le vocabulaire est celui de l'auteur, traduit une fois : `PROTEGE` est son « protect », `RENVOIE` son
## « reflect », `ABSORBE` son « absorb ».
enum ProtectionMagique {
	## AUCUNE (le défaut) = ce n'est pas une protection : rien ne s'y oppose.
	AUCUNE,
	## Le sort s'arrête là, simplement. C'est la protection la plus discrète, et c'est le défaut d'un effet qui
	## se déclare « protection magique » sans rien dire de plus.
	PROTEGE,
	## Le sort s'arrête ici ET REPART VERS SON LANCEUR, qui le subit à son tour — sa sauvegarde est jouée pour
	## lui, et ses résistances s'appliquent. ⚠️ Un sort ne se renvoie qu'UNE FOIS (voir
	## `ApplicationEffets._renvois_en_cours`) : deux protections qui se renvoient l'une à l'autre s'arrêteraient
	## au premier renvoi, sans quoi elles se les renverraient sans fin.
	RENVOIE,
	## Le sort s'arrête, et la fiche RÉCUPÈRE UN EMPLACEMENT DU NIVEAU ABSORBÉ — un emplacement dépensé qu'elle
	## remplit, jamais au-delà de ce qu'elle peut avoir à ce niveau (voir `FicheEntite.get_slots_max`, qui compte
	## les dons). Un tour de magie (niveau 0) n'en rend aucun : il n'y a pas d'emplacement à rendre.
	ABSORBE,
}

## ⭐⭐⭐⭐⭐ LES MOTS DES TROIS PROTECTIONS, DANS L'ORDRE DE L'ÉNUMÉRATION CI-DESSUS — le menu les lit ici, et il
## n'y a donc qu'un endroit à corriger le jour où l'une d'elles change de nom (voir
## `EffetCapacite._validate_property`, et `MenusDeLInspecteur`). ⚠️ Le premier mot est « aucune » : c'est le défaut
## de l'énumération, celui d'un effet qui n'est pas une protection du tout.
const LES_PROTECTIONS_MAGIQUES: Array[String] = ["aucune", "protège", "renvoie", "absorbe"]

## Ce que fait un effet. ⚠️ WEAPON_DAMAGE est AJOUTÉ EN FIN : ces valeurs sont des indices, on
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
	## une valeur de dégâts. Le VBA écrit exactement ce qu'elle fait — `ApplyDamage(defpos, HP, HP, 0)`,
	## c'est-à-dire « retire-lui tout ce qu'il a » — donc la cible tombe à 0 PV, sans résistance, sans
	## absorption et sans le plancher de 1 dégât de DoDamage. Le 9999 que le classeur porte ailleurs
	## n'est qu'une valeur de formule, jamais appliquée telle quelle (voir Docs/VBA/GameScripts.bas).
	EXECUTION,
	## ⭐⭐⭐ L'ÉTAT DU CATALOGUE, ET RIEN D'AUTRE : cet effet ne produit AUCUNE valeur — il POSE l'état
	## que son `statut_inflige` nomme (voir EffetCapacite.statut_inflige). C'est lui qui donne à un état
	## ses chances et sa place dans la liste des effets d'un coup.
	##
	## Demande de l'auteur (18 déc. 2026) : « on ne peut pas gérer les on hit avec plusieurs effets… le
	## premier (les dégâts de l'attaque), le second (effet1), le troisième (effet2) » — le classeur de
	## Wizardry empile jusqu'à six attaques spéciales sur la même ligne, et le moteur ne savait en
	## poser qu'UNE (d'où la table de gravité de l'outil d'import, qui choisissait la plus grave).
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRATION, jamais au milieu : les .tres et les parties sauvegardent cet
	## index, et un décalage rebrancherait tous les effets existants.
	STATUT,
	## ⭐⭐⭐ LA RIPOSTE — UN EFFET QUI NE S'APPLIQUE PAS MAINTENANT, MAIS QUAND SON PORTEUR EST FRAPPÉ
	## (demande de l'auteur, 17 déc. 2026 : « j'aimerais une autre porte possible (si on veut un scaling ne
	## passant pas par un statut) : ce serait directement dans l'effet… un effet à l'enum qui serait
	## "riposte". Elle lit les valeurs de l'effet (type_degats, formule, statut infligé, scaling, etc.) et
	## là ça offre beaucoup de possibilités (ex un bouclier de feu qui procure 50 % de résistance (fixe) et
	## 1d6 dégâts de riposte PAR NIVEAU du lanceur → on crée une capacité active avec 2 effets (durée X
	## rounds) : un effet boost résistance feu 50 % qui reste fixe et un effet "riposte" 1d6 feu avec
	## scaling par niveau !) »).
	##
	## C'EST LA SECONDE PORTE DE LA RIPOSTE, et elle rend ce que l'autre ne pouvait pas : ici, la riposte
	## est un EFFET, donc elle a les mêmes champs que les autres — son TYPE DE DÉGÂTS, sa FORMULE, ses
	## PALIERS DE NIVEAU, les emplacements passés, l'état qu'elle inflige — et c'est ce qui la fait GRANDIR
	## AVEC LE LANCEUR. L'autre porte (celle d'un ÉTAT, voir Statut.effets_riposte) est figée dans sa donnée,
	## ce qui est exactement ce qu'on veut d'une protection écrite dans un .tres.
	##
	## ⚠️ ELLE SE LIT COMME UNE RIPOSTE, PAS COMME DES DÉGÂTS : sa `formule`, son `type_degats` et son
	## `cible_stat` décrivent ce qui TOMBERA SUR L'ATTAQUANT, plus tard — jamais ce qui tombe sur la cible
	## maintenant. C'est pourquoi sa `duree_tours` compte : c'est la durée de la PROTECTION.
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRATION comme les autres : cet index se sauvegarde dans les .tres.
	RIPOSTE,
	## ⭐⭐⭐ INSONSIBLE À UN TYPE DE DÉGÂTS (demande de l'auteur, 21 déc. 2026) : l'effet lit sa LISTE
	## `types_degats_proteges` (7 janv. 2027 — l'auteur : « pour ce qui est des immunités à un type de dégâts ou
	## d'attaque on pourrait passer par un array aussi comme les statuts/capacités ? »), et son porteur n'en subit
	## AUCUN dégât — ni réduction, ni résistance, ni absorption. La liste nomme ce qu'on veut : un ÉLÉMENT (feu,
	## poison…) comme un TYPE D'ATTAQUE (tranchant, perforant, contondant). ⚠️ La MÊME liste sert à une RÉSISTANCE et
	## à une ABSORPTION (c'est le type de l'effet qui dit ce qu'elle vaut), et `EffetCapacite.type_degats`, lui, reste
	## l'élément des dégâts INFLIGÉS par un effet ou d'une riposte — il n'est plus lu par aucune protection
	## (voir FicheEntite.est_immunise_au_type_de_degats, l'unique juge, et ReglesCombat.mitiger, qui l'appelle).
	## ⚠️ L'IMMUNITÉ EST ABSOLUE : elle bat une ABSORPTION de plus de 100 %, qui ne rend alors pas un seul PV,
	## exactement comme `est_immunise_contre` l'emporte sur une résistance aux états.
	## ⚠️ ELLE NE REND PAS INTOUCHABLE : on peut toucher le porteur, on ne lui fait rien. C'est la règle du
	## classeur que raconte Tests/test_regles_d100.gd — une cible à 100 % de résistance au feu est touchée par
	## un sort de feu et ne subit aucun dégât.
	IMMUNITE_TYPE_DEGATS,
	## INSONSIBLE À UN ÉTAT DU CATALOGUE : l'effet lit sa liste `statuts_immunises` (des identifiants de `Statuts`), et
	## ces états ne se posent JAMAIS sur son porteur — « Ragnar : insensible à Poison » au journal (voir
	## FicheEntite.appliquer_statut, le point de passage unique des états).
	## ⚠️ Il fusionne avec les immunités DÉJÀ connues (le champ `statuts_immunises` d'une fiche, d'une race, d'une
	## capacité passive) : une seule liste, plusieurs sources (voir FicheEntite.get_immunites).
	## ⭐⭐⭐⭐⭐ ET LE CHAMP SINGULIER `type_statuts` A ÉTÉ RETIRÉ (7 janv. 2027) : il servait exactement à cela, en une
	## seule valeur, et deux façons d'écrire la même protection finissent toujours par diverger.
	IMMUNITE_STATUTS,
	## INSONSIBLE À UNE CAPACITÉ PRÉCISE : l'effet lit sa liste `types_capacites` (des `FicheCapacite`), et ces
	## capacités-là ne l'atteignent pas — elles ne le PRENNENT même pas pour cible, ce qui évite à l'IA de gaspiller son
	## tour (voir ReglesCombat.la_cible_repond_au_pouvoir, et FicheEntite.ecarte_la_capacite).
	IMMUNITE_CAPACITE,
	## INSONSIBLE AUX SORTS D'UN NIVEAU D'EMPLACEMENT : l'effet lit sa `formule`, qui est le NIVEAU — un nombre,
	## 0 pour un tour de magie —, et tout sort dépensé dans un emplacement de ce niveau le rate.
	## ⚠️ NE CONCERNE QUE CE QUI COÛTE UN EMPLACEMENT : un pouvoir du classeur, une arme ou un piège n'en
	## dépensent aucun et ne sont donc jamais arrêtés par cette immunité-là.
	IMMUNITE_SORT_NIVEAU,
	## ⭐⭐⭐ L'INVOCATION (21 déc. 2026 — demande de l'auteur : « j'aimerais rajouter "Invocation" à l'énum. Celui-ci
	## lirait un champ Dictionary ["formule" -> ficheEntite] »).
	##
	## CE QUE L'EFFET FAIT : il tire UNE CLÉ AU HASARD dans son dictionnaire d'invocations, lit la formule de cette
	## clé (« 1d3 ») et fait apparaître AUTANT de créatures que la formule le dit — la valeur de la clé étant la
	## fiche de ce qui vient (« 1d3 » → kobold). Un dictionnaire à plusieurs clés est donc un CHOIX : deux créatures
	## possibles, deux quantités possibles.
	##
	## ⚠️ LA RÉSOLUTION APPARTIENT À L'ÉCRAN, PAS À LA RÈGLE : on ne fait naître quelqu'un qu'à une PLACE, et seule
	## la géométrie du terrain sait où (voir `IaSpecifiques.resoudre_une_invocation` et les portes
	## `faire_naitre_pres_de` que chaque écran écrit).
	## ⚠️⚠️ LE COULOIR A UNE CONDITION, LA GRILLE AUCUNE : le combat classique n'accueille un invoqué que si une des
	## deux places derrière l'invocateur est libre, là où une case libre suffit toujours sur le plateau. C'est la
	## condition de l'auteur, et elle vient du terrain, pas de l'effet.
	##
	## ⚠️ POUR LE MOMENT, SEULS LES MONSTRES INVOQUENT : le côté joueur du combat classique n'a pas d'emplacement
	## pour un allié invoqué, et c'est une décision encore ouverte. Sur la grille, rien ne l'empêche — c'est la
	## fiche qui décide, pas l'écran.
	##
	## ⚠️ AJOUTÉE EN FIN D'ÉNUMÉRATION comme toutes les autres : cet index se sauvegarde dans les .tres.
	INVOCATION,
	## ⭐⭐⭐⭐⭐ UN OBJET SE DONNE (23 déc. 2026 — demande de l'auteur : « un effet pourrait-il faire "gagner" ou
	## "prendre" un objet (FicheItem) ? ça ouvre beaucoup de possibilités en stratégiques comme en exploration
	## carte du monde en mode classique »).
	##
	## CE QUE L'EFFET FAIT : il lit `EffetCapacite.objet` (une `FicheItem`) et le met DANS LE SAC de la cible —
	## ⚠️ JAMAIS ÉQUIPÉ, c'est sa décision mot pour mot : « l'objet va dans le sac (jamais équipé
	## automatiquement) ». C'est une COPIE qui entre dans le sac, pas la ressource du catalogue.
	##
	## ⚠️⚠️ LA PLACE SE DEMANDE À LA CHARGE (`Charge.peut_recevoir`) : le sac plein du SRPG, la surcharge du d20
	## et du d100 — une règle par système, et c'est le seul module qui sache ce que chacun compte. Sans la place,
	## l'objet N'EST PAS pris et le journal le DIT (le projet ne perd jamais un objet en silence).
	## ⭐ Et l'écran, lui, peut demander AVANT : c'est la seule façon de proposer de jeter quelque chose, un choix
	## appartenant à un écran (voir `CombatTactique._faire_de_la_place_pour`).
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRATION comme toutes les autres : cet index se sauvegarde dans les .tres.
	OBJET,
	## ⭐⭐⭐ LE PENDANT : UN OBJET S'EN VA (le « prendre » de la même demande). Il lit le même champ `objet` et le
	## RETIRE du sac de la cible — par IDENTITÉ, ou à défaut par IDENTIFIANT, comme toutes les comparaisons de
	## ressources du projet : l'objet du catalogue n'est pas la COPIE qui dort dans un sac.
	##
	## ⚠️ UN OBJET ÉQUIPÉ N'EST PAS DANS LE SAC (`equiper_item` l'en sort) : pour le lui prendre, il faut d'abord
	## le lui faire déséquiper. C'est voulu — ce qu'on tient à la main est plus dur à voler.
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRATION comme toutes les autres : cet index se sauvegarde dans les .tres.
	OBJET_RETIRE,
	## ⭐⭐⭐⭐⭐ LE DRAIN — UNE COMBINAISON, PAS UN EFFET DE PLUS (26 déc. 2026, demande de l'auteur : « un type
	## "drain" qui serait combinaison de damage/curse + heal/boost (facile à faire du coup celui-ci on a déjà tout,
	## là il s'agit juste de la combinaison des deux effets : ex inflige 1d4 dégâts à l'adversaire et soigne le
	## lanceur de 1d4 pv) »).
	##
	## CE QU'IL FAIT : il PREND d'un côté et REND de l'autre, avec SA formule et SA cible d'effet.
	##   • la moitié qui prend vise la CIBLE et suit les règles des DÉGÂTS quand `cible_stat` est une réserve
	##     (HP, MP, SP, PV temporaires), celles d'une MALÉDICTION quand c'est une statistique — c'est le
	##     « damage/curse » de la demande ;
	##   • la moitié qui rend vise LE LANCEUR et suit les règles du SOIN (une réserve) ou du RENFORT (une
	##     statistique, posé comme un état, avec la durée de l'effet) — c'est le « heal/boost », et comme c'est le
	##     même `cible_stat`, un drain de mana rend du mana et un drain de Force rend de la Force.
	##
	## ⚠️⚠️ LE LANCEUR N'EST PAS SA CIBLE : c'est la SEULE chose que le drain ajoute au moteur, et c'est pour cela
	## qu'il vit ici plutôt que dans une donnée. Sans LANCEUR (un piège, une dalle, un autel), la moitié qui rend
	## ne rend à personne : seule la perte a lieu, et elle a lieu normalement.
	##
	## ⭐⭐ IL N'EST PAS RÉSOLU ICI, ET C'EST LE POINT : `ApplicationEffets._appliquer_un_drain` en fait DEUX effets
	## ordinaires, qui passent chacun par la porte commune des effets. Il hérite donc d'un coup de tout ce qui est
	## déjà écrit — mitigation, résistances, absorption, sauvegarde, cible de réserve, journal — au lieu d'en
	## dupliquer la moindre ligne.
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRATION comme toutes les autres : cet index se sauvegarde dans les .tres.
	DRAIN,
	## ⭐⭐⭐⭐⭐ LA PROTECTION ANTI-MAGIE (26 déc. 2026) — le second effet demandé, et le seul du projet qui
	## CONSOMME quelque chose en protégeant. Les mots de l'auteur :
	## « un style de protection particulier contre la magie qui fonctionnerait selon 3 paramètres : le type de
	## protection (protect/reflect/absorp), la "valeur" totale que cette protection est capable de "supporter", ce
	## qu'elle affecte (niveau max des sort affecté par la protection, les autres traversent sans problème) ».
	##
	## SES TROIS PARAMÈTRES, ET OÙ ILS VIVENT :
	##   • le TYPE — `EffetCapacite.protection_magique` (voir `GameConstants.ProtectionMagique`) ;
	##   • la VALEUR TOTALE — la `formule` de l'effet (`« 20 »`), parce que c'est elle que la pose écrit dans
	##     l'entrée de l'état (`etat["valeur"]`) : c'est de LÀ que la protection se dépense, et c'est ce qui la
	##     rend INDIVIDUELLE — chaque porteur a la sienne, et elle voyage avec sa sauvegarde ;
	##   • le NIVEAU MAXIMUM — `EffetCapacite.niveau_max_du_sort` (un nombre ; 0 = les tours de magie seuls).
	##
	## ⭐⭐⭐⭐⭐ À CHAQUE SORT QU'ELLE ARRÊTE, SA VALEUR DIMINUE DU NIVEAU DU SORT (l'emplacement payé, comme
	## partout ailleurs : un sort surclassé coûte ce qu'il a coûté). Tant qu'il lui en reste, elle protège encore ;
	## à zéro, elle se DISSIPE — et sa durée, elle, est celle de tout effet qui dure. Un sort d'un niveau au-dessus
	## de son maximum ne lui coûte RIEN : il passe, tout simplement, comme le veut la demande.
	##
	## ⚠️ ELLE NE CONCERNE QUE CE QUI COÛTE UN EMPLACEMENT, exactement comme IMMUNITE_SORT_NIVEAU : un pouvoir du
	## classeur, une arme ou un piège n'en dépensent aucun et ne sont donc jamais arrêtés par elle.
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRATION comme toutes les autres : cet index se sauvegarde dans les .tres.
	PROTECTION_MAGIQUE,
	## ⭐⭐⭐⭐⭐ LA LEVÉE QUI NE PREND QUE CE QU'ELLE NOMME (5 janv. 2027 — demande de l'auteur : « ça ou alors on
	## doit différencier "Dispel" et "Cure_statut" (dispel reste un effet plus "universel" ou par catégories à part,
	## "cure_statut" ne soigne que les statut) »). C'est la forme que prend ce que la FICHE d'une capacité portait
	## depuis les débuts du moteur (`statuts_soignes` / `statut_soigne` / `soigne_tous_les_statuts`) : un Antidote
	## qui nomme le poison ne lève QUE lui, et la SolDew écrit « * » pour tout.
	##
	## ⚠️⚠️ UN DISPEL N'EST PAS UN CURE_STATUT, ET L'INVERSE AUSSI : un Dispel prend par CATÉGORIES — et tout, quand
	## il n'en annonce aucune —, un Cure_statut ne prend QUE les états de sa liste `statuts_leves`, ses deux
	## sentinelles (« * », « all-status_alive ») étant les seules à élargir sa portée. ⭐ C'EST CE QUI A FAIT CHOISIR
	## CETTE VOIE : les 83 effets DISPEL du catalogue ne changent pas d'un iota, alors qu'apprendre à un Dispel à
	## « ne prendre que ce qu'il nomme » aurait silencieusement rétréci ceux qui nomment déjà un état.
	CURE_STATUT,
	## ⭐⭐⭐⭐⭐ INSONSIBLE À UN TYPE D'ATTAQUE (demande de l'auteur, 7 janv. 2027) : « je ne pensais pas aux types
	## d'attaque mais c'est une bonne idée tu peux l'ajouter ».
	##
	## C'est la seconde moitié de sa phrase d'origine — « des immunités à un type de dégâts OU D'ATTAQUE » : l'effet
	## lit sa liste `types_immunises` (les MOTS de `types` : « psychique », « spell », « objet », « feu »…), et tout
	## effet qui en porte un ne l'atteint pas. Elle ne dit donc PLUS un élément mais une NATURE :
	##   • « insensible aux sorts » (`spell`) arrête les SORTS, quels que soient leurs dégâts ;
	##   • « insensible aux effets psychiques » (`psychique`) arrête ce qui se déclare tel, même sans dégâts.
	##
	## ⚠️⚠️ C'EST LA PLUS LARGE DES IMMUNITÉS D'EFFET, et la seule qui arrête l'effet ENTIER : IMMUNITE_TYPE_DEGATS
	## ne prend que les DÉGÂTS d'un élément, IMMUNITE_STATUTS que l'ÉTAT posé — un effet refusé ici ne fait RIEN.
	## ⚠️ ELLE SE DEMANDE EFFET PAR EFFET (voir ApplicationEffets), pas par capacité comme IMMUNITE_CAPACITE : un
	## sort qui frappe l'esprit ET brûle le corps est refusé sur son effet psychique et passe sur l'autre.
	##
	## ⚠️ AJOUTÉ EN FIN D'ÉNUMÉRATION comme toutes les autres : cet index se sauvegarde dans les .tres.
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
	## « absorption » parce que c'est celui des données (statut « Peau de flammes »), mais le
	## moteur l'applique comme une résistance de 100 + la valeur : +50 d'absorption vaut +150,
	## soit la moitié des dégâts bruts rendue en PV.
	##
	## ⚠️⚠️ LES TYPES DE DÉGÂTS SONT OBLIGATOIRES ICI (auteur, 17 déc. 2026 : « absorption doit
	## spécifier un type_degats obligatoirement ») : l'absorption ne touche QUE ceux qu'elle
	## nomme — « Peau de flammes » est du FEU. C'est la différence avec ALL_RESISTANCES (tous
	## les types à la fois) et avec ER / DR, qui sont des CATÉGORIES : ER couvre les cinq
	## éléments du d20 (feu, froid, électricité, acide, poison), DR les trois types physiques
	## (tranchant, perforant, contondant) — et ces deux-là ignorent leur propre `type_degats`.
	## ⭐⭐⭐⭐ C'EST LA LISTE `EffetCapacite.types_degats_proteges` QUI LES PORTE (7 janv. 2027,
	## l'auteur : « ok ça paraît bien aussi ») — la même que celle d'une RÉSISTANCE et d'une
	## IMMUNITE_TYPE_DEGATS, et elle peut en nommer PLUSIEURS. ⚠️ Le défaut a donc changé de
	## sens : une liste VIDE n'absorbe rien, là où le champ unique laissé à MAGIQUE absorbait
	## la magie (mesuré avant de changer : aucune donnée du projet ne s'y fiait).
	## Ajouté en fin d'énumération, jamais au milieu : les valeurs sont sauvegardées en
	## clair dans les .tres et dans les parties, un décalage rebrancherait les anciens effets.
	ABSORPTION,
	## Les quatre dernières caractéristiques du moteur (voir CARACTERISTIQUES), ajoutées en
	## fin pour la même raison. Agilité et Mental servent vraiment au d100 ; les deux
	## réserves attendent leur nom, mais elles ont déjà leur place ici.
	AGI,
	MEN,
	STAT_9,
	STAT_10,
	## Les quatre statistiques DÉRIVÉES du d100 (voir STATS_DERIVEES_D100), ajoutées en fin
	## d'énumération comme les précédentes — jamais au milieu : les .tres et les parties
	## sauvegardent cet index, un décalage rebrancherait tous les effets existants.
	## ATTAQUE sert aux DEUX systèmes : en d20 c'est le bonus d'attaque de la classe, en d100
	## la Force. Avant, un effet qui visait « attaque » retombait sur HP (il soignait !).
	ATTAQUE,
	MAGIE,
	DEFENSE,
	MDF,
	## Pénétration des sorts (le « Pen » du d20) : ce qu'un personnage oppose à la résistance
	## aux sorts d'un défenseur. Ajouté EN FIN d'énumération comme les précédents — les .tres et
	## les parties sauvegardent cet index, un décalage rebrancherait tous les effets existants.
	PEN,
	## Les trois COMPÉTENCES de la fiche (voir FicheEntite.get_bonus_competence) : un don ou un
	## état peut les modifier comme une caractéristique — « Crochetage +2 » pour un voleur né, la
	## main sûre d'un nain. Ajoutées en FIN d'énumération comme les précédentes, jamais au
	## milieu : les .tres et les parties sauvegardent cet index, un décalage rebrancherait tous
	## les effets existants.
	## ⚠️ Elles ne sont PAS des caractéristiques : « toutes les caractéristiques » (ALL_STATS)
	## ne les touche donc pas, volontairement — un buff de Force ne rend pas plus habile.
	CROCHETAGE,
	DESAMORCAGE,
	PERCEPTION,
	## L'INITIATIVE : ce qui s'ajoute au jet d'ordre du combat (voir combat.gd,
	## _generer_ordre_initiative : 1d20 + le modificateur de Dextérité + cette valeur).
	## ⚠️ Le champ `FicheEntite.initiative` existait déjà mais n'était lu par PERSONNE :
	## `get_stat_totale("initiative")` n'avait pas de cas et rendait 0. Le d20 s'en sert ;
	## le d100 a sa propre formule (ReglesD100.jet_initiative, sur l'Agilité).
	INITIATIVE,
	## Le NOMBRE D'ATTAQUES par action (FicheEntite.get_nb_attaques) : un monstre qui frappe
	## trois fois, une arme rapide, un don de combattant. Toujours au moins 1.
	NB_ATTAQUES,
	## Les trois MAXIMUMS des réserves : les PV, la réserve de MAGIE (le d20 l'appelle MP, le
	## d100 TP : même chiffre, voir GameConstants.get_nom_reserve_magie) et le SP (voir
	## GameConstants.get_nom_reserve_sp).
	## ⚠️ Jusqu'ici HP/MP/SP ne pouvaient PAS être des buffs : ils infligeaient ou soignaient
	## des dégâts, mais un « +10 PV » ne relevait aucun maximum. C'est ce que ces trois cibles
	## viennent faire — et elles ne DONNENT pas les PV, elles en donnent la place (les PV se
	## gagnent en se soignant ou en se reposant, voir FicheEntite.get_pv_max_totale).
	PV_MAX,
	MP_MAX,
	SP_MAX,
	## Les EMPLACEMENTS DE SORTS : un don ou un état qui en ajoute — « +2 emplacements de niveau 3 ».
	## ⭐⭐⭐ LA VALEUR EST LE NOMBRE (`formule` = « 2 », un CURSE le retire), ET LE NIVEAU VIENT DE L'EFFET
	## LUI-MÊME (`EffetCapacite.niveau_effet` = 3 ; correctif du 25 déc. 2026, l'auteur ayant trouvé la forme
	## ancienne illisible : « pourquoi la valeur doit être 1 si on veut augmenter les slots de niveau 3 et
	## pourquoi l'effet qui porte ce boost lit son niveau en tant que valeur ? »). Le niveau lu dans le
	## `niveau_slot` de la CAPACITÉ ne survit donc que comme REPLI de lecture pour les dons déjà écrits.
	## ⭐ C'est ce qui permet à une même capacité de porter DEUX effets — un emplacement de niveau 1 et un de
	## niveau 2 — ce que l'ancienne forme interdisait. Voir FicheEntite.get_slots_max(niveau).
	EMPLACEMENTS_SORTS,
	## ⭐ LES HUIT AUTRES COMPÉTENCES de la liste commune (voir COMPETENCES, juste en dessous).
	## Un don ou un état peut les viser comme une caractéristique : « Athlétisme +2 » pour un
	## colosse, l'œil du chasseur pour la Survie. Ajoutées en FIN d'énumération comme les
	## précédentes — les .tres et les parties sauvegardent cet index, un décalage au milieu
	## rebrancherait tous les effets existants.
	## ⚠️ Comme les trois premières, ce ne sont PAS des caractéristiques : ALL_STATS ne les touche
	## pas.
	ATHLETISME,
	ACROBATIES,
	DISCRETION,
	INVESTIGATION,
	CONNAISSANCES,
	MEDECINE,
	SURVIE,
	PERSONNALITE,
	## ⭐ LA DISSIMULATION (le « concealment ») : le pendant OFFENSIF de la résistance à la magie.
	## Là où la RM fait rater un SORT, elle fait rater une ATTAQUE — un pourcentage de chances qu'un
	## coup se perde AVANT même son jet de touche (voir ReglesCombat.dissimule). C'est donc une cible
	## d'effet BOOST/CURSE comme les autres : l'état « Flou » en donne 20, « Dissimulation » 50.
	## Ajoutée en FIN d'énumération comme toutes les précédentes : les .tres et les parties
	## sauvegardent cet index, un décalage au milieu rebrancherait tous les effets existants.
	DISSIMULATION,
	## ⭐ LES PV TEMPORAIRES : ce qu'un sort ou une potion PRÊTE au-dessus du maximum (« False Life »,
	## un bouclier d'énergie, une potion de vigueur). La valeur se crédite aux PV COURANTS, qui
	## peuvent donc dépasser le maximum, et le MÊME MONTANT est repris quand la durée s'achève — voir
	## FicheEntite.ajouter_pv_temporaires. C'est un EMPRUNT, pas un cadeau : les points empruntés sont
	## les derniers de la réserve (donc les premiers que les dégâts retirent), et l'échéance peut tuer
	## celui qui les avait reçus.
	## ⚠️ C'est une cible d'effet HEAL (`EffectTarget.PV_TEMPORAIRES` dans un effet de SOIN) : la
	## valeur, les dés et la croissance d'un soin servent donc tels quels.
	## Ajoutée en FIN d'énumération comme toutes celles du dessus : les .tres et les parties
	## sauvegardent cet index, un décalage au milieu rebrancherait tous les effets existants.
	PV_TEMPORAIRES,
	## ⭐ LES ATTAQUES DE LA MAIN SECONDAIRE (d20 seulement) : une par défaut pour qui tient une arme
	## LÉGÈRE dans chaque main, et c'est ce compteur qu'un DON augmente — « ce bretteur frappe deux
	## fois de la gauche ». Même mécanique que NB_ATTAQUES : le champ de la fiche est le cas de base,
	## les dons et les états s'y ajoutent (voir FicheEntite.get_attaques_de_la_main_secondaire).
	## Ajoutée en FIN d'énumération comme les précédentes — un décalage au milieu rebrancherait tous
	## les effets existants.
	ATTAQUES_MAIN_SECONDAIRE,
	## ⭐ LE BONUS AUX DÉGÂTS : ce qu'une créature ajoute à TOUT ce qu'elle inflige — le coup d'épée
	## comme le sort. C'est une statistique comme une autre (le champ de la fiche est la base, et les
	## objets, les états et les dons s'y ajoutent), donc une « Bénédiction » qui vise `DEGATS` vaut
	## pour les deux méthodes d'un seul coup.
	##
	## ⚠️ À NE PAS CONFONDRE avec `Effect.WEAPON_DAMAGE` : celui-ci dit « tant de POUR CENT des dégâts
	## d'ARME », et n'a de sens que dans un pouvoir qui frappe ; celui-là est une valeur de la FICHE,
	## qu'on lit au moment où les dégâts partent. Le d100 n'en a pas besoin — il augmente ses dégâts
	## par son Attaque (voir ReglesD100.valeurs_degats) — et personne ne l'écrit donc dans une partie
	## en d100.
	##
	## Ajouté en FIN d'énumération comme les précédents — un décalage au milieu rebrancherait tous
	## les effets existants.
	DEGATS,
	## ⭐⭐ TOUS LES JETS : ce qu'un personnage FAIT, par opposition à ce qu'il EST. C'est la cible
	## des malus d'ACTION — la fatigue, notamment : « −2 à tous les jets de dés, à ses défenses (CA,
	## jets de sauvegarde) et à ses calculs de DD ». Elle touche l'attaque, les défenses,
	## l'initiative, les dégâts, les compétences et les sorts, mais JAMAIS une caractéristique :
	## celles-ci disent ce qu'il est, et l'effort ne les change pas.
	##
	## ⚠️ C'est exactement l'inverse d'ALL_STATS : « toutes les caractéristiques » AFFAIBLIT le
	## personnage (un poison, une malédiction le rendent plus faible), « tous les jets » le GÊNE
	## (la fatigue, l'encombrement rendent ses gestes moins sûrs sans l'entamer). La liste de ce
	## qu'elle touche vit dans FicheEntite._est_jet.
	##
	## Ajoutée en FIN d'énumération comme toutes les précédentes : les .tres et les parties
	## sauvegardent cet index, un décalage au milieu rebrancherait tous les effets existants.
	TOUS_JETS,
	## ⭐ LE DD DES SORTS ET DES CAPACITÉS : la difficulté que la cible doit ATTEINDRE pour échapper
	## à un effet — « DD 15, sauvegarde de Vigueur ». C'est une statistique comme les autres : un
	## don, un objet ou un état peut la HAUSSER (« +1 au DD de vos sorts »), et le malus d'ACTION de
	## la fatigue la BAISSE — c'est ce que veut dire « −2 à ses calculs de DD » (elle figure dans
	## FicheEntite.CIBLES_DE_JET).
	##
	## ⚠️ Ce nom ne porte QUE les bonus : la BASE, la caractéristique du lanceur et la croissance
	## de niveau se calculent dans EffetCapacite.get_dd(), à partir de GameConstants.DD_BASE.
	## Ajouté en FIN d'énumération comme tous les précédents : les .tres et les parties sauvegardent
	## cet index, un décalage au milieu rebrancherait tous les effets existants.
	DD,
	## ⭐ L'ATTAQUE DES SORTS : le pendant d'« attaque » pour un sort qui demande un jet de touche
	## (voir FicheCapacite.is_spell_attack) — un « Firebolt » qui vise la CA comme n'importe quelle
	## arme. Elle n'est donc PAS un bonus d'arme : ce nom porte ce qui ne vaut que pour les sorts
	## (« +1 aux jets d'attaque des sorts »), et le total d'un sort vaut
	## « attaque (la table de la classe) + le modificateur de sa caractéristique + ceci » — voir
	## FicheCapacite.get_attaque_de_sort().
	## ⚠️ Les malus d'ACTION, eux, visent les DEUX (FicheEntite.CIBLES_DE_JET) : un mage fatigué
	## rate ses sorts comme ses coups d'épée.
	## Ajoutée en FIN d'énumération comme toutes les précédentes — jamais au milieu, les .tres et les
	## parties sauvegardent cet index.
	ATTAQUE_SORT,
	## ⭐⭐ AUCUN APPORT — le « Nul » du classeur, et une VRAIE valeur depuis le 16 déc. 2026 : l'auteur
	## a mesuré qu'une entrée VIDE dans une liste déroulante n'est pas sélectionnable, donc on ne pouvait
	## plus RETIRER une statistique une fois posée. Il fallait un choix nommé.
	##
	## ⚠️ DEUX ORTHOGRAPHES POUR LA MÊME CHOSE, ET C'EST VOULU : les .tres déjà écrits portent la chaîne
	## VIDE quand une colonne n'apporte rien (le classeur écrit « Nul »), et ceux qu'on videra à la main
	## porteront « aucun ». `FicheEntite._string_vers_effect_target` traduit les DEUX vers ce membre, qui
	## ne lit aucune statistique — rien n'est donc à reconvertir.
	## ⚠️ Ajouté en FIN d'énumération comme tous les autres : les .tres et les parties sauvegardent cet
	## index, un décalage au milieu rebrancherait tous les effets existants.
	AUCUN,
	## ⭐⭐⭐ LA RÉSISTANCE MAGIQUE AUX ÉTATS (17 déc. 2026) : le SECOND des deux chiffres « MagicResist% »
	## du bestiaire de Wizardry V, que l'auteur a expliqué — « deux valeurs de MR, une par sorte de sort ».
	## Là où `MR` annule un sort qui FRAPPE, celle-ci annule un ÉTAT SUBI : le sommeil, la pétrification,
	## la mort subite, un drain. Un pourcentage de chances, tiré au d100 quand l'état se pose (voir
	## ReglesCombat.resister_aux_statuts).
	##
	## C'est une cible d'effet BOOST/CURSE comme la RM et la dissimulation : un objet, un don ou un état
	## peut donc l'élever — « un sort de barrière magique vous donne 100 % de résistance aux états ».
	##
	## ⚠️⚠️ ELLE EST AJOUTÉE APRÈS `AUCUN`, ET C'EST LE SEUL ENDROIT OÙ CELA SE FAIT — précisément parce
	## que `AUCUN` est une VRAIE valeur, écrite dans les .tres et les parties : l'insérer au milieu
	## décalerait son index, et tous les effets « aucun apport » se mettraient à viser une statistique.
	## Ajouter ici, donc, pour la même raison que partout ailleurs : un index sauvegardé ne bouge pas.
	STATUTS_RESISTANCE,
	## ⭐⭐ LA VITESSE EN CASES (17 déc. 2026) — la statistique du PLATEAU TACTIQUE (voir
	## `FicheEntite.get_vitesse_cases_totale` et `ReglesTactiques.points_de_mouvement`). Elle permet à un
	## objet, un don ou un ÉTAT d'ALLONGER LE PAS : « Hâte » donne ainsi +2 cases, comme l'a proposé l'auteur
	## (« on peut peut-être ajouter +2 speed pour le mode tactique ? »).
	##
	## ⚠️ ELLE EST AJOUTÉE APRÈS `STATUTS_RESISTANCE`, donc à la toute fin — comme tout le reste, et pour la
	## même raison : l'index est sauvegardé dans les .tres et dans les parties, un décalage au milieu
	## rebrancherait tous les effets existants.
	VITESSE_CASES,
	## ⭐⭐⭐ LA RÉSISTANCE AU TYPE DE DÉGÂTS DE L'EFFET (17 déc. 2026 — demande de l'auteur : « pour la
	## RESISTANCE tu as raison et oui il faut faire exactement comme l'ABSORPTION (ce sera redondant si on met
	## une résistance > 100, mais pas grave les deux termes existeront dans l'enum) »).
	##
	## Une résistance en POURCENTAGE, sur les types que l'effet déclare dans sa liste
	## `types_degats_proteges` (⭐ 7 janv. 2027 : elle en nomme AUTANT qu'on veut — « Potion of Fire Resistance »
	## en nomme un, un sort qui protégerait du feu ET du froid en nomme deux), exactement comme ABSORPTION le
	## fait. C'est la cible qui manquait pour écrire « bouclier de feu : +50 % de résistance au feu » :
	## ALL_RESISTANCES couvre TOUS les types, `ER` la catégorie des cinq éléments, `DR` celle des trois
	## physiques, et ABSORPTION ne dit que le au-delà de 100 %.
	##
	## ⚠️ AU-DESSUS DE 100 ELLE VAUT ABSORPTION, et c'est assumé : c'est la MÊME échelle (voir
	## FicheEntite.get_resistance_totale), et la seule différence est le mot qu'on écrit dans la donnée.
	##
	## ⚠️ AJOUTÉE EN FIN D'ÉNUMÉRATION comme toutes les autres : cet index se sauvegarde dans les .tres.
	RESISTANCE,
	## ⭐⭐⭐ LA PÉNALITÉ DU JET DE LA MAIN SECONDAIRE (18 déc. 2026 — demande de l'auteur : « j'aimerais qu'on
	## définisse également un “Pénalité attaque main secondaire” — ça permet par la suite des dons améliorant
	## ce style de combat »). C'est ce qu'un combattant SUBIT quand il frappe de la gauche : le jet de cette
	## main la SOUSTRAIT (voir FicheEntite.get_bonus_attaque_arme(true)).
	##
	## C'est une statistique comme les autres, et c'est là tout son intérêt : le champ de la fiche est la base
	## (0 par défaut, donc RIEN ne change pour l'existant), et un DON, un OBJET ou un ÉTAT s'y ajoute — une
	## valeur NÉGATIVE est donc un bonus. Un don qui améliore ce style de combat n'est ainsi qu'une ligne de
	## donnée, jamais une ligne de code de plus.
	##
	## ⚠️ Elle ne touche QUE la touche, jamais les dégâts : ceux-ci ont leur propre règle (la moitié du
	## modificateur de la caractéristique en d20, voir GameConstants.BONUS_DEGATS_MAIN_SECONDAIRE).
	## ⚠️ AJOUTÉE EN FIN D'ÉNUMÉRATION COMME TOUTES LES AUTRES, et pour la même raison : les .tres et les
	## parties sauvegardent cet index, un ajout au milieu rebrancherait tous les effets existants.
	PENALITE_MAIN_SECONDAIRE,
	## ⭐⭐⭐ LES SAUVEGARDES CONTRE CERTAINS TYPES (18 déc. 2026 — demande de l'auteur : un bonus « spécifique
	## aux jets de sauvegarde, quels qu'ils soient, contre certains types »).
	##
	## C'est le pendant CIBLÉ de `ALL_SAVES` : un effet qui la vise n'entre PAS dans le total ordinaire d'une
	## sauvegarde (`FicheEntite.get_stat_totale` ne le voit jamais — donc aucune addition en double), et c'est
	## la porte du jet qui l'ajoute, quand et seulement quand le type correspond (voir
	## `ReglesD20.bonus_de_sauvegarde_contre`).
	##
	## ⚠️ ELLE NE SERT À RIEN SANS SA LISTE DE TYPES (`EffetCapacite.types`, et celle de la capacité par
	## défaut) : une liste VIDE vaut « tous les types », c'est-à-dire exactement l'ancien `ALL_SAVES`.
	##
	## ⚠️⚠️ AJOUTÉE APRÈS `PENALITE_MAIN_SECONDAIRE`, donc à la toute fin, comme toutes les précédentes : les
	## .tres et les parties sauvegardent cet index, un ajout au milieu rebrancherait tous les effets existants.
	SAUVEGARDES_CONTRE_TYPES,
	## ⭐⭐⭐⭐⭐ LE TRIANGLE DES ARMES DU MODE STRATÉGIQUE (22 déc. 2026 — demande de l'auteur : « je crois qu'il va
	## falloir agrandir un poil la liste des boost/curse disponibles (les valeurs qu'on a ajoutées spécifiquement pour les
	## objets du srpg : bonus toucher, bonus critique, bonus power) »).
	##
	## LES TROIS SONT LE MIROIR DES TROIS CHAMPS DE `FicheItem` DU MÊME NOM, et ils n'existaient jusqu'ici que par eux :
	## un objet pouvait écrire « +10 au toucher de ce mode » dans son champ, mais AUCUN EFFET ne pouvait le viser — donc
	## ni un don, ni un état, ni une entrée conditionnelle (`EffetConditionnel`) ne pouvaient dire la même chose.
	##
	##   • `BONUS_TOUCHER`  — le pourcentage de chances de TOUCHER de ce mode (`FicheItem.bonus_toucher`, lu par
	##     `ReglesStrategiques.bonus_de_toucher`) ;
	##   • `BONUS_CRITIQUE` — le pourcentage de chances de CRITIQUE (`FicheItem.bonus_critique`) ;
	##   • `BONUS_PUISSANCE`— la précision MAGIQUE, le pendant du précédent pour un pouvoir qui demande un jet de
	##     touche (`FicheItem.bonus_power`, lu par `ReglesStrategiques.bonus_de_puissance`).
	##
	## ⚠️⚠️ CES TROIS NOMS N'EXISTENT QUE POUR LE STADE STRATÉGIQUE : les autres systèmes les laissent à zéro, et une
	## fiche qui ne les vise pas ne change donc rien (la règle du silence, comme partout).
	##
	## ⚠️ AJOUTÉES EN FIN D'ÉNUMÉRATION COMME TOUTES LES PRÉCÉDENTES, et pour la même raison : les .tres et les parties
	## sauvegardent cet index, un ajout au milieu rebrancherait tous les effets existants.
	BONUS_TOUCHER,
	BONUS_CRITIQUE,
	BONUS_PUISSANCE,
	## ⭐⭐⭐⭐⭐ LA MAÎTRISE DES ARMES PAR LES CATÉGORIES (25 déc. 2026 — demande de l'auteur : « Tu peux du coup
	## ajouter les effets spécifiques pour la maitrise des catégories d'armes et les bonus liés également stp ;) »).
	##
	## TROIS CIBLES, UNE SEULE QUESTION : **l'arme tenue appartient-elle à une des familles que cet effet
	## nomme ?** Les familles se lisent dans `EffetCapacite.categories` (les mots de `GameConstants.CATEGORIES_D20`).
	##
	##   • `MAITRISE_CATEGORIE_ARME` — l'effet ENSEIGNE ces familles (« maîtrise des armes d'hast »), et c'est ce
	##     que lit `FicheEntite.get_familles_d_armes_enseignees_par_les_effets`, aux côtés de la liste de la CLASSE ;
	##   • `ATTAQUE_CATEGORIE_ARME` — un bonus (ou un malus) au JET D'ATTAQUE, quand l'arme est de ces familles ;
	##   • `DEGATS_CATEGORIE_ARME` — un bonus aux DÉGÂTS, dans les mêmes conditions.
	##
	## ⚠️⚠️ AUCUNE DES TROIS N'EST UNE STATISTIQUE ORDINAIRE, ET AUCUNE N'ENTRE DANS `get_stat_totale` : elles ne
	## valent que pour une ATTAQUE D'ARME, et leur valeur dépend de l'arme qu'on tient — un total ne peut donc pas
	## les porter, sinon l'attaque des SORTS profiterait d'un bonus d'épée. Elles sont lues par
	## `FicheEntite.get_bonus_par_categorie_d_arme`, exactement comme `SAUVEGARDES_CONTRE_TYPES` l'est par le jet de
	## sauvegarde : même patron, même raison.
	##
	## ⚠️ UNE LISTE DE FAMILLES VIDE VAUT « TOUTES LES ARMES » (la convention de `SAUVEGARDES_CONTRE_TYPES`) : il n'y
	## a donc qu'une façon d'écrire « +1 à l'attaque de toutes les armes ».
	## ⚠️ ET SANS ARME EN MAIN — les poings d'un héros, la griffe d'un monstre — LES TROIS SE TAISENT : il n'y a
	## aucune famille à reconnaître. Ce qu'on veut dire alors, c'est « +2 aux dégâts », qui existe déjà (`DEGATS`).
	##
	## ⚠️ AJOUTÉES EN FIN D'ÉNUMÉRATION COMME TOUTES LES PRÉCÉDENTES, et pour la même raison : les .tres et les
	## parties sauvegardent cet index, un ajout au milieu rebrancherait tous les effets existants.
	MAITRISE_CATEGORIE_ARME,
	ATTAQUE_CATEGORIE_ARME,
	DEGATS_CATEGORIE_ARME,
	## ⭐⭐⭐⭐⭐ LE « DISPEL CHECK » (décision de l'auteur, 25 déc. 2026 : « on pourrait avoir "dispel check"
	## qui permettrait d'y attribuer des bonus via don/item »). C'est ce qu'un don, un objet ou un état ajoute
	## au DÉ de la levée d'états, dans les DEUX éditions (voir FicheEntite.bonus_de_levee). Il est aussi dans
	## CIBLES_DE_JET, parce que c'est un GESTE : un mage épuisé dissipe moins bien.
	##
	## ⚠️⚠️ À NE PAS CONFONDRE AVEC DEUX VOISINES, et l'auteur les a nommées lui-même (25 déc. 2026) :
	##   • **PLUS D'EMPLACEMENTS** — « un objet/don avec boost, valeur 1, confère à son porteur 1 slot de
	##     niveau 1 supplémentaire » : c'est `EMPLACEMENTS_SORTS` (voir plus bas), qui ajoute des emplacements
	##     AU NIVEAU que la capacité qui porte l'effet annonce. Rien à ajouter ici, c'est déjà là ;
	##   • **UN NIVEAU DE LANCEUR RELEVÉ** — « un bonus au niveau du lanceur, ce qui fait que les sorts qui
	##     scalent avec le niveau deviennent plus puissants » (3e) / un « slot scaling bonus » (5e) : ce serait
	##     une AUTRE cible que celle-ci, et elle n'existe pas encore.
	##
	## ⚠️ AJOUTÉES EN FIN D'ÉNUMÉRATION COMME TOUTES LES PRÉCÉDENTES, et pour la même raison : les .tres et les
	## parties sauvegardent cet index, un ajout au milieu rebrancherait tous les effets existants.
	JET_DE_LEVEE,
	## ⭐⭐⭐⭐⭐ LE « CASTER LEVEL BONUS » (3e) — décision de l'auteur, 25 déc. 2026 : ce qu'un don, un objet ou un
	## état ajoute au NIVEAU DU LANCEUR, « ce qui fait que les sorts qui scalent avec le niveau deviennent plus
	## puissants ». C'est une STATISTIQUE comme le DD (base 0 : elle ne porte que des bonus), et elle a UN SEUL
	## lecteur : `FicheEntite.niveau_de_lanceur()`, que TOUT ce qui parle du niveau du lanceur nomme désormais —
	## les formules qui scalent, le DD, la durée, et le niveau que porte un état posé (donc la levée du 3e, qui
	## oppose deux niveaux de lanceur).
	## ⚠️⚠️ C'EST LE PLUS LARGE DES TROIS : un anneau « +1 niveau de lanceur » rend TOUS les sorts de son porteur
	## un cran plus forts. À ne poser qu'en connaissance de cause.
	NIVEAU_DE_LANCEUR,
	## ⭐⭐⭐⭐⭐ LE « SLOT SCALING BONUS » (5e) — décision de l'auteur, 25 déc. 2026. Ce qu'un effet ajoute aux
	## PALIERS D'EMPLACEMENT d'un sort, c'est-à-dire au niveau de puissance que lit `EffetCapacite.slot_scaling`
	## (« un sort de niveau 3 dans un emplacement de 5 frappe deux paliers de plus » : l'anneau en fait un de
	## plus, sans qu'aucun emplacement supplémentaire n'existe).
	## ⚠️⚠️ IL NE CHANGE PAS L'EMPLACEMENT PAYÉ, ET C'EST LA DISTINCTION QUI COMPTE : `niveau_d_emplacement_depense`
	## reste « ce que le lanceur a dépensé » (donc la marque que porte l'état, donc le seuil automatique de la
	## levée du 5e). Ce bonus-ci ne touche que la PUISSANCE de l'effet.
	## ⚠️ Son seul lecteur est `FicheEntite.slots_de_scaling(slots_en_plus)`.
	BONUS_DE_SCALING,
	## ⭐⭐⭐⭐⭐ LES ACTIONS DU TOUR (11 janv. 2027) — demande de l'auteur : que les réserves `actions` et
	## `minor_actions` d'une fiche soient des cibles d'effet comme les autres statistiques. Une capacité, un état,
	## un don ou un objet peut donc les AUGMENTER ou les RÉDUIRE par un BOOST/CURSE ("+1 action", "-1 action
	## mineure"), exactement comme NB_ATTAQUES ou VITESSE_CASES.
	##
	## ⚠️ La fiche en porte la BASE (`actions`, `minor_actions`), et `FicheEntite.get_actions_max_totales()` /
	## `get_actions_mineures_max_totales()` sont les SEULES portes de lecture : c'est ce total que
	## `ActionsDeCombat.reinitialiser_le_tour` verse dans les réserves du tour.
	## ⚠️ Ajoutées EN FIN D'ÉNUMÉRATION comme toutes les précédentes : les .tres et les parties sauvegardent
	## cet index, un ajout au milieu rebrancherait tous les effets existants.
	ACTIONS,
	ACTIONS_MINEURES
}

## ==============================================================================
## LES DIX COMPÉTENCES, COMMUNES AUX TROIS ÉDITIONS DU d20
## ==============================================================================
## Une liste VOLONTAIREMENT courte : on fait un jeu, pas une table de règles. Les mêmes dix
## partout, chacune avec SA caractéristique — c'est elle qui donne le modificateur du test
## (ReglesD20.resoudre_competence), et elle ne change pas d'une édition à l'autre.
##
## `id`   : le nom que la fiche sait lire (FicheEntite.get_bonus_competence).
## `ids`  : TOUS les noms qui partagent cette compétence. « Crochetage / Désamorçage » est un seul
##          savoir pour deux gestes : une seule PROGRESSION (les points de la 3e, le degré de la
##          4e/5e), mais deux champs de bonus fixes — le classeur donne au nain la main plus sûre
##          sur les pièges qu'un halfelin, et cela reste vrai.
## `caracteristique` : un NOM DE STATISTIQUE ("force", "sagesse", "chance"…), celui que lit
##          FicheEntite.get_modificateur. Et non un `Abilities` : « Chance » (le CHA des livres)
##          n'a pas d'entrée dans cet énuméré.
## ⭐⭐⭐ À QUOI SERT CHAQUE COMPÉTENCE, ÉCRIT UNE FOIS (demande de l'auteur, 8 déc. 2026 : « il faudra
## leur rajouter un tooltip en jeu pour préciser leurs différentes utilisations »). L'écran de
## compétences, la fiche du personnage et n'importe quel autre écran lisent CE texte, par
## `get_utilisation_competence` — c'est le même endroit pour tout le monde (une règle = un seul endroit).
##
## ⚠️ AUCUNE VALEUR N'Y EST RECOPIÉE : un DD, un seuil, un malus vivent dans leur règle (Serrure, Fouille,
## Discretion, la case du donjon…) et changent quand l'auteur les change — un texte qui les citerait
## vieillirait tout seul. Quand un usage n'existe pas encore, le texte le DIT (« aucun usage pour
## l'instant ») au lieu de laisser croire le contraire.
const COMPETENCES: Array[Dictionary] = [
	{"id": "athletisme", "nom": "Athlétisme", "ids": ["athletisme"],
		"caracteristique": "force",
		"usages": "Enfoncer une porte, résister à la fatigue : la cible porte sa propre solidité."},
	{"id": "acrobaties", "nom": "Acrobaties", "ids": ["acrobaties"],
		"caracteristique": "dexterite",
		"usages": "Eviter les effets d'un piège ou d'un sort visant les réflexes."},
	{"id": "crochetage", "nom": "Crochetage / Désamorçage", "ids": ["crochetage", "desamorcage"],
		"caracteristique": "dexterite",
		"usages": "Crocheter une serrure, et désamorcer un piège. Crocheter demande un matériel de bricolage, et un échec de plus de cinq points le casse. La difficulté est celle de la serrure ou du piège."},
	{"id": "discretion", "nom": "Discrétion", "ids": ["discretion"],
		"caracteristique": "dexterite",
		"usages": "En combat, se cacher : un jet contre la Perception du meilleur adversaire. Réussi, on reste caché du ciblage des adversaires — une capacité de masse touche quand même — et le premier coup porte avantage et dégâts doublés."},
	{"id": "investigation", "nom": "Investigation", "ids": ["investigation"],
		"caracteristique": "intelligence",
		"usages": "Chercher : fouiller un endroit, trouver un piège, un passage secret ou ce qu'un meuble dissimule. C'est elle qui révèle."},
	{"id": "connaissances", "nom": "Connaissances", "ids": ["connaissances"],
		"caracteristique": "intelligence",
		"usages": "Identifier un objet ou un monstre, et fabriquer des parchemins ou d'autres objets."},
	{"id": "medecine", "nom": "Médecine", "ids": ["medecine"],
		"caracteristique": "sagesse",
		"usages": "Trouver des plantes médicinales en voyageant, et fabriquer des potions."},
	{"id": "perception", "nom": "Perception", "ids": ["perception"],
		"caracteristique": "sagesse",
		"usages": "Repérer un adversaire, et repérer des indices en marchant, en score passif (10 + la valeur). Evite la surprise lors des combats en extérieur."},
	{"id": "survie", "nom": "Survie", "ids": ["survie"],
		"caracteristique": "sagesse",
		"usages": "Récolter des ressources en voyageant et se sortir de situations difficiles en pleine nature. C'est lévènement qui fixe la difficulté."},
	{"id": "personnalite", "nom": "Personnalité", "ids": ["personnalite"],
		"caracteristique": "chance",
		"usages": "Aucun usage en jeu pour l'instant."},
]


## CE QUE SERT UNE COMPÉTENCE, tel que le catalogue le dit — le texte que montrent les info-bulles.
## Vide si l'identifiant est inconnu (et un test vérifie que ça n'arrive pas).
## ⚠️ La CARACTÉRISTIQUE d'une compétence se lit avec `get_stat_caracteristique_competence`, qui
## existait déjà : il n'y en a qu'une.
static func get_utilisation_competence(id: String) -> String:
	for entree in COMPETENCES:
		if str(entree["id"]) == id:
			return str(entree.get("usages", ""))
	return ""

enum EffectDuration {
	INSTANT,
	ROUNDS,
	HOURS,
	PERMANENT
}

## LES ÉTATS DU JEU — **UNE SEULE LISTE, POUR LES DEUX SYSTÈMES**.
##
## C'est le vocabulaire commun (celui du moteur d'origine, Wizardry/VBA, voir Docs/VBA) : les
## mêmes NOMS servent en d20 et en d100, et le d100 en utilise simplement moins. Ce qui change
## d'un système à l'autre, ce sont les MÉCANIQUES, jamais le nom — c'est pourquoi il n'y a pas
## deux listes à tenir en parallèle.
##
## Le catalogue jouable est `Engine/fiches/statuts.gd` (`Statuts`) : chaque `Statut` déclare son `etat`
## (une entrée d'ici) et porte ses effets et ses drapeaux. Les identifiants du catalogue sont ces
## noms-là, en minuscules (« sleep », « paralysis », « sealed »…) : un test le vérifie, pour
## qu'aucune entrée ne puisse exister sans son état, ni l'inverse.
##
## ⚠️ L'énuméré est SAUVEGARDÉ EN INDICES dès qu'une valeur traîne dans une donnée : on n'insère
## JAMAIS au milieu, on ajoute à la fin (les ajouts sont regroupés en bas).
enum States {
	NONE,
	SLEEP, # d100/d20: Ne peut pas agir, effectue un jet de sauvegarde à chaque tour et si réussi se réveille (attention en d100 revoir la formule des jets de sauvegarde dans le classeur!) - Disparaît à la fin du combat
	POISON, # d100/d20: Subit get_value("poison_strength") à chaque début de tour ou pas en déplacement dans le donjon (à régler aussi pour les déplacements sur la carte!)
	PARALYSIS, # d100/d20: Ne peut pas agir, jet de sauvegarde à chaque début de tour (d100). En d20 ne peut agir et offre un bonus aux attaquants (avantage qui est un paramètre de formule dans DiceUtils) - Ne disparaît pas à la fin du combat
	DEFENSE, # d100/d20: En mode défense jusqu'au début du prochain tour. ⚠️ La réduction des dégâts n'est PAS dans l'état, et elle n'est PAS la même selon le système (vérifié le 17 déc. 2026) : en d100 le moteur la calcule au moment des dégâts (se_defend, facteur 0,75, et seulement sur des dégâts de PV) ; en d20 il n'y en a AUCUNE — la posture n'y donne que des défenses. Le commentaire d'origine promettait « dégâts réduits si touché » dans les deux systèmes : c'était faux.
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
	ONGOING, # d20/d100: subit des dégâts continus à chaque tour (comme le poison mais associé à un élément de la liste, nécessite plusieurs variables je pense on peut avoir ongoing 1d6 froid pour une morsure glaciale et ongoing 1d3 none pour un saignement par exemple qui se cumulent pendant leur durée respective) offre souvent un jet de sauvegarde pour mettre fin aux dégâts.
	DISEASE, # d100/d20: la maladie — le classeur a l'état (« Disease » dans GetStatusName) et ses monstres s'en servent
	STATE_SCRIPT_1, # d100/d20: libre, pour scripter un comportement unique (un boss, une énigme) — retiré en fin de combat
	STATE_SCRIPT_2, # d100/d20: idem
	# Les états FAVORABLES et les DEBUFFS que le catalogue porte déjà : ce sont des suites d'effets
	# plutôt que des conditions au sens strict, mais le moteur les applique exactement comme les
	# autres (l'état est le porteur des effets et de la durée). Ils vivent ici pour qu'il n'y ait
	# qu'une seule liste, et parce que la fiche les affiche comme les autres.
	BLESSING, # d20/d100: une faveur divine, on encaisse et on frappe mieux
	SHIELD, # d20/d100: une barrière invisible qui absorbe les coups
	STONESKIN, # d20/d100: un épiderme minéral qui émousse les armes physiques
	FLAMESKIN, # d20/d100: le feu ne blesse plus, il nourrit et riposte aux attaques reçues
	REGENERATION, # d20/d100: les chairs se referment d'elles-mêmes, tour après tour
	RAGE, # d20/d100: une fureur qui donne de la force et retire toute prudence
	WEAKEN, # d20/d100: les forces quittent les muscles
	FEAR, # d20/d100: la terreur fait trembler la main et la volonté
	CURSE, # d20/d100: un mauvais sort qui pèse sur tout
	# La DISSIMULATION (le « concealment ») : l'image se brouille, la silhouette se perd, et une
	# attaque peut passer à côté SANS même être jetée. C'est le pendant offensif de la résistance à
	# la magie, et le catalogue en porte deux degrés : « Flou » (20 %) et « Dissimulation » (50 %).
	BLUR, # d100/d20: 20 % des attaques à jet de touche ratent automatiquement
	CONCEALED, # d100/d20: idem, à 50 %
	REINFORCED, # Increase all abilities by X (ALL_STATS)
	HP_DRAINED, # Reduction in max hp (cumulative)
	LEVEL_DRAINED, # -1 to all rolls as well as AC and DD (TOUS_JETS inclut cela), -5 maximum hp, [-1 effective level (slots?)] for each level drained
	DIVINE_RANK, # Increase almost everything for each rank and provide resistances/immunities (TOUS_JETS + ER/DR increased)
	# ⭐⭐⭐ LA CACHETTE (demande de l'auteur, « ajout d'un statut "HIDDEN" », 8 déc. 2026) : le
	# personnage s'est fondu dans l'ombre en combat (voir Discretion, et le statut « hidden » du
	# catalogue). ⚠️ RIEN À VOIR AVEC LA DISSIMULATION (`CONCEALED`, qui fait rater un coup sur deux) :
	# ici on ne le CHOISIT plus du tout — ni une attaque, ni une capacité à cible UNIQUE. Il n'est donc
	# jamais « raté » par un jet : il est ignoré dans le choix. Une capacité de MASSE ne choisit
	# personne, et le touche quand même.
	# Ajouté À LA FIN : l'énuméré se sauvegarde en indices, on n'insère jamais au milieu.
	HIDDEN, # d20/d100: invisible : écarté du choix des cibles de l'IA
	# ⭐⭐⭐ L'INTRIGUE (le « STATE_PLOT » du classeur, expliqué par l'auteur le 16 déc. 2026) : tant que
	# la créature le porte, elle NE MEURT PAS — elle encaisse et reste à 1 PV, coups surpuissants et
	# morts subites compris (« Bio », « Destruction », tout ce qui passe par Effect.EXECUTION).
	#
	# ⚠️ C'EST UN GARDE-FOU DE SCÉNARIO, PAS UNE INVULNÉRABILITÉ DE COMBAT : il existe pour qu'un boss à
	# plusieurs formes ne meure pas à la première manche sur un coup qui ne devait pas arriver là. Le
	# classeur le porte sur les DEUX PREMIÈRES formes du Profound Darkness, dont la transformation se
	# déclenche à 10 % de PV : sans lui, un critique bien placé tuerait la forme I avant qu'elle ait pu
	# devenir la II, et le combat perdrait son troisième acte. La forme III, elle, n'en a plus besoin.
	#
	# ⚠️ Ajouté À LA FIN : l'énuméré se sauvegarde en indices, on n'insère jamais au milieu.
	PLOT, # d20/d100: ne peut pas mourir : reste à 1 PV quoi qu'elle encaisse
	NEUTRALIZED, #d100/d20: similaire à SEALED, mais ne peut utiliser que les attaques de base ou objets (aucune capacité possible)
	# ⭐⭐⭐⭐⭐ DÉTRUIT (demande de l'auteur, 7 janv. 2027) : « ajoutes l'état Destroyed dans la liste alors les trois
	# états dead, destroyed et ashes tuent tous les 3 — pourquoi cet état : cela permet des sorts par exemple qui
	# pourraient "tuer" une créature immunisée aux effets de mort (dead) standard (ex sort anti-mort vivant qui lui
	# servait immunisé à un sort de doigt de mort) ».
	#
	# C'est la TROISIÈME façon de tomber, à côté de « Mort » et de « Cendres » : un mort-vivant que « Mort » ne prend
	# pas tombe à « Détruit ». Il n'a donc PAS de mécanique propre — il rejoint la famille que le catalogue appelle les
	# états RÉSERVÉS AUX MORTS (`Statut.reserve_aux_morts`, voir le `.tres` du même nom) : un vivant qui le reçoit
	# tombe (FicheEntite.appliquer_statut met ses PV à zéro et `tomber_si_mort` fait le reste), une levée universelle
	# le laisse en place, et il ne s'efface pas tout seul.
	#
	# ⚠️ Ajouté À LA FIN : l'énuméré se sauvegarde en indices, on n'insère jamais au milieu.
	DESTROYED # d20/d100: détruit — la mort de ce qui refuse la mort : ne se relève pas tout seul
}

enum TypeSauvegarde { AUCUNE, VIGUEUR, REFLEXE, VOLONTE }
## ⭐ QUELLES CARACTÉRISTIQUES PORTENT UNE SAUVEGARDE du d20 (règle de l'auteur) : DEUX, et c'est la
## MEILLEURE des deux qui compte. La Vigueur prend donc la Force ou la Constitution, les Réflexes
## l'Intelligence ou la Dextérité, la Volonté la Sagesse ou le Charisme (le champ `chance` de la
## fiche — voir GameConstants.Abilities.CHANCE).
##
## ⭐ FORME : `{ String: Array[String] }`
##    • CLÉ — le nom de la sauvegarde, en minuscules, comme partout ailleurs (`sauvegardes["vigueur"]`,
##      `FicheItem.bonus_vigueur`, `ReglesD20.DEFENSES_DE_SAUVEGARDE`).
##    • VALEUR — les DEUX identifiants de caractéristique, ceux que lit `FicheEntite.get_modificateur`.
## ⚠️ Le d100 n'a pas de sauvegardes (son classeur compare l'Attaque à la Défense) : cette table ne
## sert qu'au d20, et c'est `FicheEntite.get_modificateur_de_sauvegarde` qui la lit — jamais un écran.
const CARACTERISTIQUES_DE_SAUVEGARDE: Dictionary = {
	"vigueur": ["force", "constitution"],
	"reflexe": ["intelligence", "dexterite"],
	"volonte": ["sagesse", "chance"],
}


## Les deux caractéristiques qui portent une sauvegarde, dans l'ordre où la table les écrit.
## Une sauvegarde inconnue n'a aucune source : c'est une liste VIDE, jamais une erreur.
static func get_caracteristiques_de_sauvegarde(sauvegarde: String) -> Array:
	return CARACTERISTIQUES_DE_SAUVEGARDE.get(sauvegarde, [])
## Ce qu'un effet devient quand la cible RÉUSSIT sa sauvegarde.
## AUCUN est le défaut et veut dire « non concerné » : ni annulé ni réduit, l'effet s'applique
## normalement — une sauvegarde réussie sans conséquence déclarée n'est pas une règle.
## ⚠️ Un effet qui doit s'annuler sur une sauvegarde réussie doit le DIRE (ANNULE) : ne jamais
## compter sur le défaut. Toute valeur égale au défaut étant omise d'un .tres, l'ancien défaut
## (ANNULE) faisait annuler silencieusement tout effet qui ne l'écrivait pas.
enum EffetSauvegarde { AUCUN, ANNULE, DEMI_DEGATS }
enum TypeCapacite { ACTIF, PASSIF }

## ⭐⭐⭐⭐⭐ LE TYPE D'ACTION QU'UNE CAPACITÉ CONSOMME PENDANT UN TOUR (11 janv. 2027).
##
## Chaque entité dispose, par tour, de `FicheEntite.actions` actions STANDARD (1 par défaut) et de
## `FicheEntite.minor_actions` actions MINEURES (1 par défaut) ; le déplacement garde sa propre réserve sur
## le plateau, et vaut une action MOUVEMENT en classique. Une capacité déclare donc dans
## `FicheCapacite.type_action` ce qu'elle dépense :
##   • AUCUNE    — action gratuite : aucune réserve entamée ;
##   • MOUVEMENT — consomme le déplacement du tour ;
##   • MINEURE   — consomme une action mineure ;
##   • STANDARD  — consomme une action standard (le défaut, et le comportement d'avant ce mécanisme).
##
## ⚠️ L'ORDRE EST CELUI DEMANDÉ PAR L'AUTEUR (« aucune, mouvement, mineure, standard ») ; on ajoute les
## valeurs nouvelles À LA FIN, jamais au milieu : un `.tres` garde l'index de l'énuméré.
enum TypeAction { AUCUNE, MOUVEMENT, MINEURE, STANDARD }

## ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ D'UNE CRÉATURE (12 janv. 2027).
##
## C'est le TYPE DE CRÉATURE du d20 (les quatorze types de D&D 5e), plus `ALL` pour dire « tous les types » :
##   • sur une ENTITÉ (`FicheEntite.type_entite`), il dit ce qu'elle EST — `HUMANOIDE` par défaut, pour que les
##     fiches existantes gardent un sens sans être réécrites ;
##   • sur une CAPACITÉ (`FicheCapacite.targettype`), il dit QUI elle peut prendre — c'est TOUJOURS un filtre de
##     cible, et `ALL` par défaut garde exactement le comportement d'avant ;
##   • sur un EFFET (`EffetCapacite.targettype`), le sens suit le TYPE d'effet (13 janv. 2027) : `DAMAGE`/`HEAL`
##     (et les autres effets ordinaires) filtrent la cible, tandis que `BOOST`/`CURSE` en font une CONDITION
##     « bonus/malus CONTRE ce type », comptée seulement face à une créature de ce type (voir `BonusConditionnels`).
##
## ⚠️ C'EST CE QUI PERMET DE DISTINGUER LES MORTS-VIVANTS (et les autres types) sans faire dépendre la règle de la
## classe ou de la race : un monstre 5e garde sa classe/race de monstre, mais porte ici son vrai type.
## ⚠️ LES VALEURS S'AJOUTENT À LA FIN : l'énuméré est sauvegardé par index dans les `.tres` et les parties.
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
	TypeEntite.HUMANOIDE: "Humanoïde",
	TypeEntite.MORT_VIVANT: "Mort-vivant",
	TypeEntite.ABERRATION: "Aberration",
	TypeEntite.BETE: "Bête",
	TypeEntite.CELESTE: "Céleste",
	TypeEntite.CREATURE_ARTIFICIELLE: "Créature artificielle",
	TypeEntite.DRAGON: "Dragon",
	TypeEntite.ELEMENTAIRE: "Élémentaire",
	TypeEntite.FEE: "Fée",
	TypeEntite.FIELEON: "Fiélon",
	TypeEntite.GEANT: "Géant",
	TypeEntite.MONSTRUOSITE: "Monstruosité",
	TypeEntite.VASE: "Vase",
	TypeEntite.PLANTE: "Plante",
	TypeEntite.ALL: "Tous"
}

## Le nom lisible d'un type d'entité, pour les journaux, les fiches et les menus. Un type inconnu ne lève pas.
static func get_nom_type_entite(type_entite: TypeEntite) -> String:
	return NOMS_TYPES_ENTITES.get(type_entite, "Inconnu")

## ⭐⭐⭐ LA RÈGLE UNIQUE D'APPARIEMENT DES TYPES : un côté `ALL` (« tous les types », ou une entité sans restriction)
## laisse passer ; sinon les deux types doivent être les mêmes. Toutes les portes du jeu passent par ici.
static func type_entite_correspond(type_vise: TypeEntite, type_de_l_entite: TypeEntite) -> bool:
	if type_vise == TypeEntite.ALL or type_de_l_entite == TypeEntite.ALL:
		return true
	return type_vise == type_de_l_entite

## Propriétés spéciales des armes (FicheItem.proprietes).
## Une arme peut en cumuler plusieurs ; laisser la liste vide pour une arme normale.
## Les RÈGLES de ces propriétés sont dans FicheEntite (get_caracteristique_arme,
## get_modificateur_degats_arme) : ajouter une propriété ici ne casse rien ailleurs.
enum ProprieteArme {
	VERSATILE, # Utilisable à une ou deux mains : à deux mains, +50 % au modificateur de dégâts
	FINESSE,   # Utilise le meilleur modificateur entre Force et Dextérité
	## ⭐ LÉGÈRE : la SEULE arme à une main qu'on puisse porter en MAIN SECONDAIRE (voir
	## FicheItem.peut_aller_dans). C'est la règle du d20 — deux armes légères, une dans chaque main,
	## et la gauche frappe une fois de plus avec la MOITIÉ de son modificateur. En d100 elle ne sert à
	## rien : une deuxième arme y ajoute à l'ATTAQUE (donc aux dégâts), et toutes conviennent.
	## Ajoutée en FIN d'énumération comme toujours : les .tres sauvegardent cet index.
	LEGERE,
	## ⭐⭐ À DISTANCE : l'arme SE TIRE (arc, arbalète, arme à feu) au lieu de se manier au corps à corps.
	## C'est la SEULE donnée du catalogue qui puisse le dire (mesuré le 10 déc. 2026) : la `portee` ne
	## sépare rien — une hallebarde, une pique et un bâton sont à 2, comme les arcs — et la
	## caractéristique non plus : l'arc long et les deux arbalètes frappent à la FORCE, comme une hache.
	## Ce que ça décide : la majoration de deux mains ne vaut QUE pour une arme de mêlée (voir
	## FicheEntite.get_modificateur_degats_arme), sans quoi un arc touchait un bonus de prise à deux mains.
	## Ajoutée en FIN d'énumération comme toujours : les .tres sauvegardent cet index.
	DISTANCE
	# Prochaines propriétés possibles : LOURDE, ALLONGE, LANCEE, ARME_D_HAST...
}

enum TYPE_ZONE {DONJON, WILDERNESS}
## ⭐⭐ LE TROISIÈME TYPE DE LIEU, « SITE » — le POINT D'INTÉRÊT (idée de l'auteur, 7 déc. 2026 : « on le
## représenterait juste par une icône sur la map », avec une action et, si l'on veut, un écran).
## Sa fiche dit tout (voir FicheSite, groupe « Point d'intérêt ») : l'écran à ouvrir, un texte à lire ou une
## question à poser, un geste (les effets d'un placeable), une rencontre, et le nombre de fois qu'on peut y
## revenir. Un lieu de ce type ne demande AUCUNE règle nouvelle pour exister.
## ⚠️ À LA FIN DE LA LISTE : la valeur d'un énuméré ne se déplace pas, elle est écrite dans les .tres.
enum TYPE_SITE {TOWN, DONJON, SITE}


## ==============================================================================
## LE GABARIT D'UNE CRÉATURE (sa taille au sens de D&D)
## ==============================================================================
## Les six tailles de D&D 5e, du plus petit au plus grand. Elles disent quelle place une créature
## mérite à l'écran, et elles serviront aux règles qui s'y intéressent un jour (une prise, une
## bousculade, ou la taille des emplacements de l'écran de combat).
##
## ⚠️ LA TABLE EST CELLE DE L'AUTEUR, calibrée sur les sprites du dossier PSIV : dans ce dossier, la
## taille du FICHIER EST la taille de la créature, parce que les images sont découpées au plus juste
## autour d'elle. Ses repères, vérifiés sur les 142 sprites : 54 px = un humain (le ZiosGuard, et la
## Dark Witch est du même gabarit que lui), 62 px = un peu plus grand (Browen486), 80 px = « Large ».
## ⚠️ La catégorie se lit sur la PLUS GRANDE des deux dimensions : un monstre large (80x48) est
## aussi « grand » qu'un monstre haut. Les boss du jeu sont au-delà : plus de 100 px de haut ET
## jusqu'à 320 de large.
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
## ⭐⭐⭐ CE QU'UN OBJECTIF DE QUÊTE DEMANDE (voir ObjectifQuete, FicheQuete et `Quetes`). Chaque valeur est
## un FAIT QUE LE JEU SAIT DÉJÀ NOTER — une case explorée, un monstre tué, un coffre ouvert — et tous
## entrent par le MÊME guichet : `Quetes.signaler`. C'est ce qui rend une quête paramétrable sans écrire
## une ligne de code : on choisit un type, une cible, un nombre.
##
## ⚠️ OÙ CHAQUE FAIT EST SIGNALÉ — les branchements, tous UNE ligne (voir `Quetes.signaler`) : la mort
## d'une créature dans `FicheEntite.tomber_si_mort` ; les cases, les caches, les pièges, les serrures et les
## coffres dans `Scenes/Dungeon/dungeon.gd` ; les usages d'un lieu dans `PointInteret.marquer_usage` ;
## l'atelier dans `Artisanat.tenter` ; les ventes dans `Marche.vendre` et `Boutique.vendre` ; le niveau dans
## `FicheEntite.augmenter_niveau` ; et le temps dans `GameState.avancer_le_temps` / `dormir_une_nuit`.
## ⚠️ `RAMENER` n'a pas encore de guichet : il se comptera à la remise, avec le tableau des contrats.
##
## ⚠️ LA VALEUR S'AJOUTE À LA FIN : elle est écrite dans les `.tres`, et un type ajouté au milieu
## déplacerait tous ceux d'après.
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

## ⭐⭐⭐ OÙ EN EST UNE QUÊTE (voir FicheQuete et `Quetes`). C'est ce que la PARTIE retient d'une quête
## qu'on a touchée — la même chose pour toutes les équipes de la partie (décision de l'auteur, 10 déc.
## 2026 : « les équipes sont indépendantes mais appartiennent à la même partie/guilde »).
##
## ⚠️⚠️ CETTE VALEUR PART DANS LA SAUVEGARDE, comme un entier : une nouvelle valeur s'ajoute À LA FIN,
## jamais au milieu.
## ⚠️ Il n'y a PAS de valeur pour « jamais touchée » : l'ABSENCE de la quête dans l'état de la partie veut
## exactement dire cela, et `Quetes.JAMAIS_VUE` le nomme pour les écrans.
enum EtatQuete { ACCEPTEE, TERMINEE, ECHOUEE }


## ⭐⭐⭐ LE PRÉFIXE ET LE SUFFIXE D'UN OBJET (préparation, 12 déc. 2026) : « un système de génération de
## suffixes et préfixes permettant de créer des objets avec des propriétés aléatoires ». Le TYPE dit de quel
## côté du nom le mot se pose — « Flamboyante Épée longue » / « Épée longue de la Furie » — et c'est la seule
## chose qu'il décide (voir `FicheAffixe` et `Affixes`).
enum TypeAffixe { PREFIXE, SUFFIXE }


## ⭐⭐⭐ L'ÉCHELLE DES AFFIXES A REJOINT CELLE DU JEU (7 janv. 2027) : un affixe se range désormais sur
## `GameConstants.Rarete`, la même que les effets, les armes et les protections, et il n'en existe plus deux.
##
## ⚠️ ELLE A ÉTÉ ÉCRITE ICI POUR LE BUTIN (12 déc. 2026) — « commune, uncommon, rare, epic, legendary », la même
## échelle que les tables de l'auteur, pour qu'un butin qui tire par rareté sache quels affixes il a le droit de
## poser (voir `Affixes.enrichir`, qui reçoit un PLAFOND). L'ordre CROISSANT de `Rarete` garde exactement ce sens ;
## « AUCUN » n'y est jamais un plafond raisonnable (il ne se compare pas), et c'est à l'appelant de dire lequel.


## ⭐⭐⭐ LA FORME DE LA ZONE D'UN POUVOIR (demande de l'auteur, 14 déc. 2026 : « pour la forme : single, blast,
## burst et wall (regarde la 4ème édition de d&d) »). Ce sont les quatre formes de D&D 4e, et voici comment ce
## projet les lit — écrit noir sur blanc pour que l'auteur puisse corriger la lecture avant qu'elle serve :
##   • SINGLE — une seule créature, celle qu'on vise. C'est la forme de TOUT l'existant, et le défaut ;
##   • BLAST — un carré posé CONTRE le lanceur et s'étendant vers la case visée (la « close blast 3 » de 4e) ;
##   • BURST — un carré CENTRÉ sur la case visée (l'« area burst 2 » de 4e : 2 veut dire deux cases dans CHAQUE
##     direction, donc un carré de 5 × 5) ;
##   • WALL — une LIGNE de cases, tracée du lanceur vers la case visée.
## ⚠️ DEUX NOMBRES DIFFÉRENTS, comme en 4e qui écrit « area burst 2 within 10 » : la PORTÉE de lancement est
## `FicheCapacite.range_squares`, et le CÔTÉ de la forme est `FicheCapacite.taille_de_zone` (0 = « je ne dis
## rien », la convention du projet — la forme retombe alors sur SINGLE).
## ⚠️⚠️ LES TROIS DERNIÈRES FORMES S'AJOUTENT À LA FIN (15 déc. 2026, demande de l'auteur : « tu pourrais ajouter
## dans le listing les zones CONE, EXPLOSION et LINE ») : l'ordre déjà écrit est celui des données, et déplacer un
## nom changerait le sens de ce qui existe.
##   • CONE      — un cône qui PART de soi, 8 directions, largeur = distance : n'utilise JAMAIS range_squares ;
##   • EXPLOSION — un rayon posé sur la case visée : le carré du burst, mais les coins abattus ;
##   • LINE      — une ligne qui PART de soi, 8 directions : n'utilise jamais range_squares.
enum FormeDeZone { SINGLE, BLAST, BURST, WALL, CONE, EXPLOSION, LINE }


## ⭐⭐⭐ CE QU'UN POUVOIR DEMANDE À FAIRE, une fois qu'on sait À QUI il s'adresse (14 déc. 2026). C'est ce que
## l'écran de combat décidait lui-même, et qu'un second écran doit décider PAREIL — voir
## ReglesCombat.genre_de_pouvoir, qui est désormais la seule règle, et ses deux surcharges :
##   • AUCUN — ce pouvoir ne prend pas cette cible par le chemin d'un coup : il n'y a rien à lancer ici ;
##   • COUP_HOSTILE — un pouvoir du classeur qui vise un ennemi passe par une ATTAQUE (jet de touche, dégâts,
##     absorption), exactement comme une arme ;
##   • EFFET_DU_CLASSEUR — un pouvoir du classeur dont la valeur n'est PAS un coup sur les points de vie : elle
##     devient un EFFET (un soin, un renfort, un affaiblissement, une réserve vidée), qui suit le chemin commun à
##     tous les effets du jeu ;
##   • JET_DE_TOUCHE — un sort d20 qui DEMANDE un jet d'attaque (voir FicheCapacite.is_spell_attack) : il vise la
##     défense comme une arme, mais avec sa propre caractéristique et ses propres bonus.
## ⚠️ AUCUN est la réponse par défaut de l'interface : un système qui ne dit rien ne fait rien.
enum GenreDePouvoir { AUCUN, COUP_HOSTILE, EFFET_DU_CLASSEUR, JET_DE_TOUCHE }


## ⭐⭐⭐⭐⭐ UNE SOURCE DE CETTE CATÉGORIE PERCE-T-ELLE CETTE PROTECTION ? — c'est LA RÈGLE, écrite une seule fois :
## `FicheEntite.get_resistance_totale` et `FicheEntite.est_immunise_au_type_de_degats` la lisent, et rien d'autre ne
## la réécrit.
##
## ⚠️⚠️ IL FAUT UNE CATÉGORIE DES DEUX CÔTÉS (décision de l'auteur, 7 janv. 2027) : « AUCUN » — le défaut d'une
## source comme d'une protection — ne perce rien et n'est jamais percée. Sans quoi tout ce qui existe aujourd'hui,
## qui ne se prononce pas, changerait de comportement du jour au lendemain.
## Sinon la plus haute l'emporte : une source DIVINE perce une résistance COMMUNE, l'inverse non.
static func rarete_perce(categorie_de_la_source: Rarete, categorie_de_la_protection: Rarete) -> bool:
	if categorie_de_la_source == Rarete.AUCUN or categorie_de_la_protection == Rarete.AUCUN:
		return false
	return int(categorie_de_la_source) > int(categorie_de_la_protection)


## ⭐⭐⭐⭐⭐ UNE SOURCE DE CETTE MATIÈRE PERCE-T-ELLE CETTE PROTECTION ? — LA RÈGLE DU SECOND AXE, écrite une seule
## fois (10 janv. 2027).
##
## ⚠️ CE N'EST PAS UNE ÉCHELLE COMME `Rarete` : LES MATIÈRES NE SE COMPARENT PAS, ELLES SE RECONNAISSENT. Une lame
## d'argent perce une protection qui nomme l'argent, et rien de plus ; l'argent ne « dépasse » pas l'adamantine, il
## est autre chose. C'est pourquoi la règle est une ÉGALITÉ, là où `rarete_perce` est une supériorité.
## ⚠️⚠️ « AUCUNE » (le défaut d'une source comme d'une protection) ne perce rien et n'est jamais percée — la même
## garantie des deux côtés que pour la rareté : rien de ce qui existe aujourd'hui ne change.
static func matiere_perce(matiere_de_la_source: Matiere, matiere_qui_perce: Matiere) -> bool:
	if matiere_de_la_source == Matiere.AUCUNE or matiere_qui_perce == Matiere.AUCUNE:
		return false
	return matiere_de_la_source == matiere_qui_perce


## ⭐⭐⭐⭐⭐ UNE PROTECTION EST-ELLE PERCÉE PAR CE QUI FRAPPE ? — LA QUESTION DU COMBAT, ET ELLE PORTE SUR LES DEUX AXES
## À LA FOIS (10 janv. 2027, décision de l'auteur, ses mots : « si on a quelque chose de spécifié en matériau et rareté
## on applique un ET il faut les 2 propriétés pour percer »).
##
## Chaque axe que la protection NOMME est une condition à remplir :
##   • `categorie_de_la_protection` = COMMUN (par exemple) ⇒ il faut une source d'une catégorie STRICTEMENT
##     supérieure (`rarete_perce`) ;
##   • `matiere_qui_perce` = ARGENT ⇒ il faut une source de cette matière-là (`matiere_perce`) ;
##   • les DEUX annoncés ⇒ LES DEUX À LA FOIS, c'est le ET de l'auteur ;
##   • rien d'annoncé (AUCUN et AUCUNE, le défaut de tout ce qui existe) ⇒ la protection n'est PERCÉE par personne.
## ⚠️⚠️ C'EST LA SEULE FONCTION QUE LISENT LES JUGES (immunité et résistance, voir FicheEntite) : la règle ne
## s'écrit plus qu'ici, et elle remplace `rarete_perce` seul — qui reste appelé pour l'axe de la rareté.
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


## Le nom d'une matière, tel qu'on l'écrirait dans un écran ou un journal — même discipline que `get_nom_rarete` : le
## mot vit ICI et nulle part ailleurs, et le défaut a un nom lui aussi.
static func get_nom_matiere(matiere: Matiere) -> String:
	match matiere:
		Matiere.ARGENT:
			return "Argentée"
		Matiere.ADAMANTINE:
			return "Adamantine"
		Matiere.AUCUNE:
			return "Aucune"
	return "Aucune"


## Le nom d'une rareté, tel qu'on l'écrirait dans un écran ou un journal. Le mot vit ICI et nulle
## part ailleurs — même discipline que les noms de gabarit, de méthode ou de puissance.
## ⚠️ AUCUN a un nom lui aussi (« Aucune ») : un écran qui l'affiche n'a pas à traiter le défaut à part.
static func get_nom_rarete(rarete: Rarete) -> String:
	match rarete:
		Rarete.AUCUN:
			return "Aucune"
		Rarete.MAGIQUE:
			return "Magique"
		Rarete.RARE:
			return "Rare"
		Rarete.EPIQUE:
			return "Épique"
		Rarete.MYTHIQUE:
			return "Mythique"
		Rarete.LEGENDAIRE:
			return "Légendaire"
		Rarete.ARTEFACT:
			return "Artefact"
		Rarete.DIVIN:
			return "Divin"
	return "Commun"


## La couleur d'une rareté (voir RARITY_COLORS, la seule table qui les porte). Le défaut « aucune » suit le sort de
## la fiche et s'affiche en blanc : un appelant n'a donc jamais à traiter AUCUN à part.
static func get_couleur_rarete(rarete: Rarete) -> Color:
	return RARITY_COLORS.get(rarete, Color.WHITE)


## Les bornes du barème, en pixels du dossier PSIV (voir get_gabarit_pour_dimension).
const GABARIT_BORNE_PETITE := 50
const GABARIT_BORNE_MOYENNE := 70
const GABARIT_BORNE_GRANDE := 80
const GABARIT_BORNE_ENORME := 100

## ⚠️ Les sprites de monstres du projet sont désormais les versions MODERNISÉES, dessinées à l'échelle
## ×3 des fichiers d'origine (le dossier PSIV comme celui de Wizardry). Toute dimension LUE DANS UNE
## IMAGE doit donc être divisée par ce facteur avant d'être passée au barème : c'est ce que fait
## l'import du classeur, et c'est ce que fait le test du gabarit.
const FACTEUR_MODERNISATION := 3


## Le nom d'un gabarit, tel qu'on l'écrit dans les écrans.
static func get_nom_gabarit(gabarit: Gabarit) -> String:
	match gabarit:
		Gabarit.TRES_PETITE:
			return "Très petite"
		Gabarit.PETITE:
			return "Petite"
		Gabarit.GRANDE:
			return "Grande"
		Gabarit.ENORME:
			return "Énorme"
		Gabarit.GIGANTESQUE:
			return "Gigantesque"
	return "Moyenne"


## Le gabarit que mérite une créature d'après la PLUS GRANDE des deux dimensions de son image, en
## pixels du dossier PSIV (la table de l'auteur, voir l'énuméré ci-dessus).
##
## ⚠️ Une image MODERNISÉE (les ×3 de Assets/generated) doit d'abord être ramenée à l'échelle PSIV :
## on divise alors la dimension par trois avant d'appeler cette fonction.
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
	Classes.GUERRIER: "Guerrier",
	Classes.VOLEUR: "Voleur",
	Classes.MAGE: "Mage",
	Classes.CLERC: "Clerc",
	Classes.BARBARE: "Barbare",
	Classes.PALADIN: "Paladin",
	Classes.RODEUR: "Rôdeur",
	Classes.BARDE: "Barde",
	Classes.SAMURAI: "Samouraï",
	Classes.NINJA: "Ninja",
	Classes.BISHOP: "Bishop",
	Classes.MOINE: "Moine",
	Classes.DRUIDE: "Druide",
	Classes.SORCIER: "Sorcier",
	## --- Les classes du d100 (feuille « XP table » de CampaignPS4) ---
	Classes.CHAZ: "Protecteur",
	Classes.ALYS: "Alys (Chasseur)",
	Classes.RIKA: "Rika (Danse-lame)",
	Classes.GRYZ: "Gryz (Colosse)",
	Classes.RUNE: "Rune (Mage)",
	Classes.RAJA: "Raja (Prêtre)",
	Classes.HAHN: "Hahn (Erudit)",
	Classes.KYRA: "Kyra (Esper)",
	Classes.WREN: "Wren (Machine de combat)",
	Classes.DEMI: "Demi (Androïde de support)",
	Classes.MINION: "Minion",
	Classes.ELITE: "Elite",
	Classes.CHAMPION: "Champion",
	Classes.CASTER: "Caster",
	Classes.BOSS: "Boss",
	Classes.MONSTRE: "Monstre",
	## --- Les trois monstres du d20, un par édition (voir EditionD20) ---
	## Ils ne se proposent jamais au joueur (`CLASSES_INDISPONIBLES`), mais ils portent un nom
	## lisible : c'est celui qu'affichent le bestiaire, la fiche et le journal quand une créature
	## monte de niveau selon les règles de SON édition.
	Classes.ALL: "Toutes les classes"
}

const NOMS_RACES: Dictionary = {
	Races.HUMAIN: "Humain",
	Races.NAIN: "Nain",
	Races.ELFE: "Elfe",
	Races.HALFELIN: "Halfelin",
	Races.MONSTRE: "Monstre",
	Races.ALL: "Toutes les races",
	# Les quatre races du d100 : leurs définitions sont écrites à la main dans
	# Resources/Races/d100_ps4. Sans nom ICI, une fiche d'hero afficherait « Inconnue ».
	Races.NUMAN: "Numan",
	Races.PARMANIAN: "Parmanien",
	Races.MOTAVIAN: "Motavien",
	Races.DEZOLISIAN: "Dezolisien",
	Races.CYBORG: "Cyborg"
}

const NOMS_ALIGNEMENTS: Dictionary = {
	Alignements.NONE: "Aucun",
	Alignements.GOOD: "Bon",
	Alignements.NEUTRAL: "Neutre",
	Alignements.EVIL: "Mauvais",
	Alignements.ALL: "Tous"
}

const NOMS_PROPRIETES_ARME: Dictionary = {
	ProprieteArme.VERSATILE: "Versatile",
	ProprieteArme.FINESSE: "Finesse",
	ProprieteArme.LEGERE: "Légère",
	ProprieteArme.DISTANCE: "À distance"
}

const NOMS_TYPES_ITEM: Dictionary = {
	TypeItem.ARME: "Arme",
	TypeItem.ARMURE: "Armure",
	TypeItem.BOUCLIER: "Bouclier",
	TypeItem.ACCESSOIRE: "Accessoire",
	TypeItem.CONSOMMABLE: "Consommable",
	TypeItem.OBJET_QUETE: "Objet de quête",
	TypeItem.MISC: "Divers",
	TypeItem.TRESOR: "Trésor",
	# ⚠️ Ces deux-là ne sont JAMAIS le type d'un objet : ce sont les deux réponses possibles d'une
	# boutique à la question « qu'est-ce que tu rachètes ? » (voir FicheBoutique.types_achetes).
	TypeItem.AUCUN: "Aucun",
	TypeItem.TOUS: "Tous"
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
	TypeDegats.TRANCHANT: "Tranchant",
	TypeDegats.PERFORANT: "Perforant",
	TypeDegats.CONTONDANT: "Contondant",
	TypeDegats.FEU: "Feu",
	TypeDegats.FROID: "Froid",
	TypeDegats.ACIDE: "Acide",
	TypeDegats.ELECTRICITE: "Électricité",
	TypeDegats.FORCE: "Force",
	TypeDegats.MAGIQUE: "Magique",
	TypeDegats.SACRE: "Sacré",
	## --- Les types propres au d100 (voir TYPES_DEGATS_SYSTEME_D100) ---
	TypeDegats.PHYSIQUE: "Physique",
	TypeDegats.ENERGIE: "Énergie",
	TypeDegats.EAU: "Eau",
	TypeDegats.TERRE: "Terre",
	TypeDegats.AIR: "Air",
	TypeDegats.GRAVITE: "Gravité",
	TypeDegats.LUMIERE: "Lumière",
	TypeDegats.PSYCHIQUE: "Psychique",
	## Ajouté avec l'import de D&D 5e : le sonique (« thunder ») manquait au moteur.
	TypeDegats.SONIQUE: "Sonique",
	TypeDegats.BIO: "Bio",
	TypeDegats.MECHANIQUE: "Mécanique",
	TypeDegats.MORT_VIVANT: "Mort-vivant",
	TypeDegats.DESTRUCTION: "Destruction",
	TypeDegats.AUCUN: "Aucun",
	TypeDegats.ARME: "Arme",
	TypeDegats.NECROTIQUE: "Nécrotique",
	TypeDegats.SOIN: "Soin",
	TypeDegats.POISON: "Poison"
}

const NOMS_SLOTS: Dictionary = {
	SlotType.MAIN_D: "Main droite",
	SlotType.MAIN_G: "Main gauche",
	SlotType.DEUX_MAINS: "Deux mains",
	SlotType.TORSE: "Torse",
	SlotType.TETE: "Tête",
	SlotType.EPAULES: "Épaules",
	SlotType.BRAS: "Bras",
	SlotType.MAINS: "Mains",
	SlotType.TAILLE: "Taille",
	SlotType.JAMBES: "Jambes",
	SlotType.PIEDS: "Pieds",
	SlotType.ANNEAU_G: "Anneau gauche",
	SlotType.ANNEAU_D: "Anneau droit",
	SlotType.AMULETTE: "Amulette"
}

## ⭐⭐⭐⭐⭐ LES SLOTS NOMMÉS, AVEC LEUR RANG — ce qu'il faut pour le menu des clés d'un équipement (25 déc. 2026).
##
## ⚠️⚠️ UNE CLÉ ENTIÈRE A BESOIN DES DEUX : `NOMS_SLOTS` donne le NOM, la clé de cette table donne le RANG (« Main
## droite:1 »), et c'est ce que `MenusDeLInspecteur` attend d'un mot qui ne tombe pas à sa place dans sa liste. L'appelant
## ne peut donc PAS se contenter de `NOMS_SLOTS.values()` : les slots commencent à 1 (AUCUN n'est un slot) et l'ordre
## d'écriture de la table est celui du corps, pas celui des valeurs (Torse = 4, Tête = 5, Deux mains = 3).
static func get_noms_des_slots() -> Array[String]:
	var noms: Array[String] = []
	for slot: int in NOMS_SLOTS:
		noms.append("%s:%d" % [NOMS_SLOTS[slot], slot])
	return noms

# Fonctions pratiques pour récupérer le nom en toute sécurité
## ⭐⭐⭐ LES CLASSES D'UN GROUPE. Pour un groupe SIMPLE, c'est la liste écrite dans GROUPES_DE_CLASSES, telle
## quelle. Pour un groupe CROISÉ (MARTIAL_ARCANE…), c'est la RÉUNION des deux groupes qu'il croise — « les
## martiales OU les arcanes » — sans doublon (le Paladin, martial ET divin, ne s'y compte qu'une fois).
## ⚠️ Une liste ÉCRITE dans GROUPES_DE_CLASSES a toujours la main sur le croisement : c'est ce qui permet de
## régler un croisé à part, un jour, sans changer le lecteur.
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


## ⭐⭐⭐ LE GROUPE D'OBJET LAISSE-T-IL PASSER CETTE CLASSE ? La seule question à poser pour un groupe : ALL
## (le défaut) laisse passer tout le monde, et un groupe à la liste vide aussi — un groupe sans classe ne
## doit pas fermer un objet par accident, il doit se voir dans GROUPES_DE_CLASSES.
static func groupe_autorise_classe(groupe: GroupeRestriction, classe: Classes) -> bool:
	if groupe == GroupeRestriction.ALL:
		return true
	var liste: Array = get_classes_du_groupe(groupe)
	return liste.is_empty() or liste.has(classe)


## Le NOM d'un groupe, pour les écrans et les info-bulles (même rôle que get_nom_classe).
static func get_nom_groupe(groupe: GroupeRestriction) -> String:
	match groupe:
		GroupeRestriction.ARCANE:
			return "Classes arcane"
		GroupeRestriction.DIVINE:
			return "Classes divines"
		GroupeRestriction.MARTIAL:
			return "Classes martiales"
		GroupeRestriction.EXPERT:
			return "Classes expertes"
		GroupeRestriction.SIMPLE:
			return "Armes simples"
		GroupeRestriction.WAR:
			return "Armes de guerre"
		GroupeRestriction.LIGHT:
			return "Armures légères"
		GroupeRestriction.MEDIUM:
			return "Armures intermédiaires"
		GroupeRestriction.HEAVY:
			return "Armures lourdes"
		GroupeRestriction.MARTIAL_ARCANE:
			return "Classes martiales ou arcanes"
		GroupeRestriction.MARTIAL_DIVINE:
			return "Classes martiales ou divines"
		GroupeRestriction.MARTIAL_EXPERT:
			return "Classes martiales ou expertes"
		GroupeRestriction.EXPERT_ARCANE:
			return "Classes expertes ou arcanes"
		GroupeRestriction.EXPERT_DIVINE:
			return "Classes expertes ou divines"
		GroupeRestriction.ARCANE_DIVINE:
			return "Classes arcanes ou divines"
		GroupeRestriction.MARTIAL_ARCANE_EXPERT:
			return "Classes martiales, arcanes ou expertes"
		GroupeRestriction.MARTIAL_ARCANE_DIVINE:
			return "Classes martiales, arcanes ou divines"
		GroupeRestriction.MARTIAL_EXPERT_DIVINE:
			return "Classes martiales, expertes ou divines"
	return "Toutes les classes"


static func get_nom_classe(id_classe: Classes) -> String:
	# ⚠️⚠️ AUCUN ÉCRAN NE DOIT APPELER CELLE-CI (16 déc. 2026, décision de l'auteur : « J'aimerais vraiment cesser
	# cette confusion avec les choses écrites en dur dans le code -> ça doit DEGAGER ! On utilise une ressource et
	# point »). ⭐ LE NOM D'UNE CLASSE VIENT DE SA RESSOURCE : DefinitionsPersonnage.nom_de_classe(id_classe), qui
	# lit la définition et SIGNALE proprement celle qui manque.
	# ⚠️⚠️ CE QUI S'ÉTAIT PASSÉ : l'écran de la fiche lisait cette table et affichait « Chaz (chasseur force) »
	# pendant que la ressource de la classe disait « Protecteur » — l'auteur changeait sa donnée, et le code
	# répondait à sa place.
	# ⚠️ Il ne reste donc qu'un usage : les FABRIQUES du code (DefinitionsPersonnage._fabriquer_*), qui donnent un
	# nom aux classes et races qui n'ont PAS de ressource — et l'outil qui écrit ces ressources (Outils/).
	# ⭐⭐⭐ ET CE N'EST PAS UN RESTE À SUPPRIMER (16 déc. 2026, deuxième décision de l'auteur : « les classes de
	# monstre … devraient avoir un repli car n'existent pas en ressource pour le moment dans aucun système »). Le
	# bestiaire a besoin du nom et de l'édition des monstres alors qu'AUCUN dossier ne les fournit : ce repli-là est
	# normal et ne se signale pas. ⚠️ Ce qui n'existe plus : un ÉCRAN qui lit cette table pour une classe jouée —
	# c'est ce qui affichait « Chaz (chasseur force) » au lieu de « Protecteur ».
	return NOMS_CLASSES.get(id_classe, "Inconnu")
static func get_nom_race(id_race: Races) -> String:
	# ⚠️ Même règle : voir get_nom_classe ci-dessus, et DefinitionsPersonnage.nom_de_race.
	return NOMS_RACES.get(id_race, "Inconnue")


## ⭐ L'ABRÉVIATION D'UNE CLASSE — TROIS LETTRES, pour les tableaux d'écran où la place est comptée
## (« Gue N1 » plutôt que « Guerrier · niveau 1 »).
##
## ⚠️ CE N'EST QU'UN DÉFAUT, et c'est voulu : une `DefinitionClasse` qui écrit son propre `abrege`
## gagne (voir DefinitionClasse.get_abrege). Les classes déjà écrites ne changent donc de rien —
## elles prennent celle d'ici — et une classe qui veut la sienne n'a qu'un champ à remplir.
##
## ⚠️ Une classe ABSENTE de cette table ne reste pas muette : on prend les trois premières lettres de
## son nom (voir get_abrege_classe), donc une classe ajoutée demain s'affiche sans toucher à ce code.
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
	return NOMS_SLOTS.get(id_slot, "Aucun")

static func get_nom_alignement(id_alignement: Alignements) -> String:
	return NOMS_ALIGNEMENTS.get(id_alignement, "Aucun")

static func get_nom_propriete(propriete: ProprieteArme) -> String:
	return NOMS_PROPRIETES_ARME.get(propriete, "Inconnue")


## ⭐ LE SYSTÈME QUE DIT UN CHEMIN DE FICHIER : « d100 » ou « d20 » quelque part dans son dossier.
## C'est ainsi qu'un catalogue se range sans qu'aucune liste n'ait à être tenue à jour — l'arène s'en
## sert pour ses monstres, son atelier pour les objets et les capacités.
##
## ⚠️ Le NOM DU FICHIER ne compte pas : `d20_custom/d100_robin.tres` reste un d20. Seul le dossier
## parle, et « d100 » est testé AVANT « d20 » (« d100 » ne contient pas « d20 », mais l'ordre est
## écrit pour qu'on n'ait pas à le vérifier).
##
## Rend -1 quand le chemin ne dit rien : c'est à l'appelant de décider (l'arène montre alors le
## fichier à tout le monde — un outil ne cache jamais ce qu'on vient d'écrire).
static func systeme_du_chemin(chemin: String) -> int:
	var dossier := chemin.get_base_dir()
	if dossier.contains("d100"):
		return int(SystemeRegles.D100)
	if dossier.contains("d20"):
		return int(SystemeRegles.D20)
	return -1


## Tous les `.tres` d'un dossier, SOUS-DOSSIERS COMPRIS : c'est ainsi qu'un catalogue se lit sans
## qu'aucune liste n'ait à être tenue à jour — l'arène voit un dossier de travail dès qu'on le crée.
## L'ordre est celui du disque, les appelants trient.
##
## ⚠️⚠️ LA LECTURE EST CELLE DE `FileUtils.get_files_in_dir`, ET C'EST INDISPENSABLE À L'EXPORT (mesuré le
## 18 déc. 2026, sur un paquet qui vient d'être écrit) : dans un build, Godot ne range pas
## `guerrier_classe.tres` dans son dossier mais `guerrier_classe.tres.remap`, et met le contenu binaire
## dans `.godot/exported/`. Un filtre sur « finit par .tres » ne trouve donc PLUS RIEN — mesuré :
## « aucune classe », « aucune race », puis « CONFIGURATION IMPOSSIBLE À JOUER » et le jeu s'arrête.
## ⚠️ ET IL N'Y A PAS DEUX FAÇONS DE LIRE UN DOSSIER : `FileUtils.get_files_in_dir` est le seul lister
## qui connaisse cette règle (il est déjà utilisé par le roster, l'arène, les régions, le marché…), et
## c'est lui que tous les catalogues prennent désormais — y compris cet appel-ci.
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
			return "Réserve magique"
		AbilityCost.SP:
			return get_nom_reserve_sp()
		AbilityCost.SLOT:
			return "Emplacement de sort"
		AbilityCost.ATWILL:
			return "À volonté"
		AbilityCost.ENCOUNTER:
			return "Par rencontre"
		AbilityCost.RECHARGE:
			return "Recharge (dé)"
		AbilityCost.DAILY:
			return "Par jour"
		_:
			return "Aucun (gratuit)"


## ==============================================================================
## LES COMPÉTENCES (voir le catalogue COMPETENCES, plus haut)
## ==============================================================================

## L'identifiant qui PORTE la progression d'une compétence : « desamorcage » est le même savoir
## que « crochetage ». Un nom hors catalogue revient tel quel — l'appelant décide de ce qu'il en
## fait (la fiche, elle, rend 0 pour une compétence qu'elle ne connaît pas).
static func competence_principale(id_competence: String) -> String:
	for entree in COMPETENCES:
		if (entree["ids"] as Array).has(id_competence):
			return str(entree["id"])
	return id_competence


## L'entrée du catalogue d'une compétence (dictionnaire vide si elle est inconnue).
static func get_entree_competence(id_competence: String) -> Dictionary:
	var principale := competence_principale(id_competence)
	for entree in COMPETENCES:
		if str(entree["id"]) == principale:
			return entree
	return {}


## ⭐⭐⭐⭐⭐ LES IDENTIFIANTS DE COMPÉTENCE, DANS L'ORDRE DU CATALOGUE (25 déc. 2026). L'identifiant PRINCIPAL de chaque
## entrée, celui qui porte la progression — « desamorcage » est le même savoir que « crochetage » (voir
## `competence_principale`), il n'a donc pas à figurer deux fois.
##
## ⭐ C'EST CE QU'UN MENU DOIT PROPOSER, ET RIEN D'AUTRE : ce sont exactement les mots que les fiches de CLASSE écrivent
## dans `competences_de_classe` (mesuré : les quatorze fiches du projet n'emploient que ceux-là, aucun inconnu). Un menu
## qui proposerait aussi les alias écrirait un mot que le catalogue range ailleurs.
static func get_ids_des_competences() -> Array[String]:
	var ids: Array[String] = []
	for entree in COMPETENCES:
		ids.append(str(entree["id"]))
	return ids


## Le nom LISIBLE d'une compétence : « Crochetage / Désamorçage », « Personnalité »…
static func get_nom_competence(id_competence: String) -> String:
	var entree := get_entree_competence(id_competence)
	return str(entree.get("nom", id_competence))


## Le NOM DE STATISTIQUE qui porte une compétence : c'est avec lui qu'on demande le modificateur
## (FicheEntite.get_modificateur). On stocke un nom et non un `Abilities` parce que « Chance » —
## le CHA des livres — n'a pas d'entrée dans cet énuméré.
## ⭐⭐⭐ LES COMPÉTENCES QUI SE JOUENT SUR LA DEXTÉRITÉ (demande de l'auteur, 7 déc. 2026) : « un paramètre
## nommé penalite_armure […] cette valeur se retranche aux tests de compétence utilisant la dextérité
## (acrobaties, discrétion, crochetage/désamorçage) ».
## ⚠️ La question se pose au CATALOGUE, jamais sur une liste écrite à la main : c'est la caractéristique de la
## compétence qui répond (voir COMPETENCES, plus haut). Une compétence ajoutée demain — ou déplacée d'une
## caractéristique à une autre — suit donc toute seule.
const STAT_DE_DEXTERITE: String = "dexterite"


## Cette compétence se joue-t-elle sur la Dextérité ? C'est la question que pose la pénalité d'armure.
static func competence_utilise_la_dexterite(competence: String) -> bool:
	return get_stat_caracteristique_competence(competence) == STAT_DE_DEXTERITE


static func get_stat_caracteristique_competence(id_competence: String) -> String:
	var entree := get_entree_competence(id_competence)
	return str(entree.get("caracteristique", "sagesse"))

## "FOR", "DEX"... Chaîne vide si la caractéristique n'a pas d'abréviation (NONE)
static func get_abrege_caracteristique(ability: Abilities) -> String:
	return ABREVIATIONS_CARACTERISTIQUES.get(ability, "")


## ==============================================================================
## LES DIX CARACTÉRISTIQUES DU MOTEUR
## ==============================================================================
## Le moteur porte un jeu COMPLET de dix caractéristiques : chaque fiche, de personnage comme
## de monstre, les a toutes, même si son système n'en lit que six. Ça évite de retoucher les
## sauvegardes le jour où le vocabulaire bouge, et ça permet à un objet de servir dans les
## deux systèmes.
##
## ⚠️ Un moteur, UN système : une partie joue D20 ou D100 (voir SYSTEME_DE_REGLES), et c'est
## ce choix qui décide des caractéristiques affichées, tirées à la création et lues par les
## règles. Les deux jeux ne se mélangent jamais dans la même partie.

## Toutes les caractéristiques, dans l'ordre d'affichage. Les deux dernières sont des
## RÉSERVES : pas encore de nom dans les règles, mais la place est prise.
const CARACTERISTIQUES: Array[String] = [
	"force", "dexterite", "constitution", "intelligence", "sagesse", "chance",
	"agilite", "mental", "stat_9", "stat_10"
]

## ⭐⭐⭐⭐ LES CARACTÉRISTIQUES SUR LESQUELLES UN JET DE SAUVEGARDE PEUT PORTER (26 déc. 2026 — question de l'auteur :
## « le "jet stat" d'un statut est une string, y a-t-il une raison pour que ce ne soit pas une liste ? »).
##
## Ce sont les HUIT NOMMÉES, réunies des deux systèmes (les six du d20 et les six du d100, qui en partagent quatre) :
## `FicheEntite.get_stat_totale` lit exactement ces mots-là, et c'est ce que le classeur écrivait en dur sur ses états
## (« DoSavingThrow(Con, 80) », « DoSavingThrow(Men, 70) »).
##
## ⚠️ LES DEUX RÉSERVES (`stat_9`, `stat_10`) N'Y SONT PAS : elles n'ont pas de nom et ne servent à aucun jet.
## ⚠️ C'est une PROPOSITION, pas une contrainte : `Statut.jet_stat` reste une chaîne à menu ouvert, donc une
## caractéristique dérivée ou un mot du catalogue peut s'y écrire quand même.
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

## ⭐⭐⭐ LES SIGLES, PAR SYSTÈME (demande de l'auteur, 21 déc. 2026) : les mêmes caractéristiques, écrites avec les
## sigles de son jeu — DEF (« Defense » du classeur, notre Constitution), SKL (« Skill »), SPD (« Speed »), MAG
## (« Magie »), RES (« Résistance »). Le d100 écrit DEX/CON/AGI/INT/MEN pour ces mêmes clés.
##
## ⚠️⚠️ C'EST DE L'AFFICHAGE PUR, comme les noms (voir NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME) : les CLÉS du code ne
## changent pas — « constitution » reste `constitution` dans les fiches, les formules et les sauvegardes. Seule la
## LECTURE change, et un système muet (ou -1, « je ne me prononce pas ») garde exactement les sigles d'aujourd'hui.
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
	"force": "Force",
	"dexterite": "Dextérité",
	"constitution": "Constitution",
	"intelligence": "Intelligence",
	"sagesse": "Sagesse",
	"chance": "Chance",
	"agilite": "Agilité",
	"mental": "Mental",
	"stat_9": "Réserve 1",
	"stat_10": "Réserve 2"
}

## Les six caractéristiques du d20 (D&D / Wizardry) : celles qu'on affiche et qu'on fait tirer.
const STATS_SYSTEME_D20: Array[String] = [
	"force", "dexterite", "constitution", "intelligence", "sagesse", "chance"
]

## Les six du d100 (le moteur d'origine). La Sagesse y devient le MENTAL (il donne la défense
## magique) et la Chance y devient l'AGILITÉ, qui sert à esquiver et aux
## compétences — le d100 n'a pas de classe d'armure, la DEXTERITE sert à toucher sur les attaques de base.
## FOR/CON/INT/MEN nourrissent les quatre statistiques dérivées (attaque, défense, attaque magique, défense magique).
const STATS_SYSTEME_D100: Array[String] = [
	"force", "constitution", "agilite", "dexterite", "intelligence", "mental"
]

## ⭐⭐⭐ LES CARACTÉRISTIQUES DU SRPG (le jeu stratégique, voir `SystemeRegles.SRPG`) : les six du d100 — le socle de
## ses formules, qu'il étend (`ReglesStrategiques extends ReglesD100`) — PLUS la Chance, que le d100 n'a pas et dont
## ses règles se servent (voir `ReglesStrategiques`).
##
## ⚠️⚠️ C'EST BIEN LA SEULE LISTE DE CE JEU, ET ELLE VIT ICI : elle était jusqu'au 21 déc. 2026 accrochée au MODE
## (`CARACTERISTIQUES_DU_MODE_STRATEGIQUE`), à côté d'une seconde liste rangée par système — deux endroits pour une
## seule vérité. Il n'y a plus qu'un axe : le système.
##
## ⚠️⚠️ L'ORDRE EST CELUI DE L'AFFICHAGE, ET C'EST CELUI DE L'AUTEUR (la création et la fiche le suivent) : il l'a
## écrit deux fois de la même façon — « FOR, DEF, SKL, SPD, MAG, RES, LCK » (21 déc. 2026). Le Skill vient donc
## AVANT le Speed, là où le d100 range l'Agilité avant la Dextérité : deux systèmes, deux lectures.
const STATS_SYSTEME_SRPG: Array[String] = [
	"force", "constitution", "dexterite", "agilite", "intelligence", "mental", "chance"
]

## Les caractéristiques d'un système : ce qu'affiche la fiche, ce que tire la création.
##
## ⚠️ UN `match` EXPLICITE, ET PLUS UN TERNAIRE : avec deux systèmes, « d100 sinon d20 » suffisait ; à trois, un
## système ajouté demain se serait glissé dans la branche du d20 sans que personne ne le voie.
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
## ⚠️ CE N'EST PLUS UNE RÈGLE DU SYSTÈME : c'est le MODE DE MONTÉE DE LA PARTIE — voir l'énuméré
## `ModeMontee`, en haut de ce fichier, et ConfigurationPartie.mode_montee. Le système ne fournit
## plus qu'une VALEUR DE DÉPART (`get_mode_montee_par_defaut`).
##
## Ce qui décide, ensuite, est le mode : `FicheEntite.a_l_autorisation_de_monter` (le bouton de la
## fiche, et un gain d'XP qui fait monter tout de suite ou pas) et `CreationPersonnage.entrainer`
## (le centre d'entraînement, seul chemin du mode ENTRAINEMENT).
## `AutorisationMontee` a été SUPPRIMÉE avec cette bascule : elle doublait `ModeMontee`.

## LE SIGLE D'UNE CARACTÉRISTIQUE pour un système : le sien s'il en déclare un, celui du moteur sinon — un système
## muet (ou -1, « je ne me prononce pas ») ne change donc RIEN à ce que les écrans affichent aujourd'hui.
static func get_abrege_stat(cle: String, systeme: int = -1) -> String:
	var table: Dictionary = ABREVIATIONS_STATS_PAR_SYSTEME.get(systeme, {})
	if table.has(cle):
		return str(table[cle])
	var abrege: String = ABREVIATIONS_STATS.get(cle, cle)
	return abrege

static func get_nom_caracteristique(cle: String) -> String:
	var nom: String = NOMS_CARACTERISTIQUES.get(cle, cle)
	return nom


## ==============================================================================
## LES QUATRE STATISTIQUES DÉRIVÉES DU d100
## ==============================================================================
## Le classeur d'origine ne fait pas attaquer avec la Force : chaque fiche porte quatre valeurs
## DÉRIVÉES, chacune partant d'une caractéristique et recevant en plus les bonus de
## l'équipement (les colonnes E- de Party data — vérifié : chez Alys, Att 10 = For 8 + E-Att 2,
## et Def 11 = Con 6 + E-Def 5). Il n'y a PAS de classe d'armure dans ce système.
##
## Les règles y accèdent par leur NOM (`FicheEntite.get_stat_totale()`), et c'est justement ce
## que déclare chaque pouvoir du classeur : `HitAtt`, `HitDef`, `DamAtt`, `DamDef` désignent la
## statistique qui attaque et celle qui défend (ParametresD100.stat_attaque / stat_defense).
##
## « attaque » veut dire la même CHOSE dans les deux systèmes — ce qui touche — mais elle ne se
## calcule pas de la même façon : en d20 c'est la table de la classe (`bonus_attaque`), en d100
## c'est la Force. Une partie ne joue qu'un système, donc le branchement est net.
const STATS_DERIVEES_D100: Dictionary = {
	"attaque": "force",        ## Att : toucher physique
	"magie": "intelligence",   ## Mag : toucher magique
	"defense": "constitution", ## Def : encaisser le physique
	"mdf": "mental"            ## Mdf : encaisser le magique
}

## ⭐⭐⭐ LES MÊMES QUATRE DÉRIVÉES, DITES PAR CHAQUE SYSTÈME (demande de l'auteur, 24 déc. 2026 : « tu peux les
## séparer pour le d100 et le SRPG ? »). Elles DIFFÈRENT, et c'est tout l'intérêt : les deux systèmes nomment la
## même dérivée autrement, exactement comme les caractéristiques (voir NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME).
##
##   • LE d100 (et le d20, qui n'a pas de dérivées à lui — les quatre sont celles du d100, voir plus haut) ;
##   • LE SRPG : « Résistance » plutôt que « Défense magique », et « Defense » pour ce qui vient de la
##     Constitution. Ce sont les mots que l'auteur a écrits le 21 déc. 2026 : « dans le jeu SRPG, les mêmes
##     caractéristiques se lisent avec les mots de son jeu — Skill, Speed, Defense, Magie, Résistance ».
##
## ⚠️⚠️ C'EST DE L'AFFICHAGE PUR : les CLÉS du code ne changent pas — « mdf » reste `mdf` dans les fiches, les
## formules et les sauvegardes. Seule la LECTURE change.
const NOMS_STATS_DERIVEES_D100: Dictionary = {
	"attaque": "Attaque",
	"magie": "Magie",
	"defense": "Défense",
	"mdf": "Défense magique"
}

const NOMS_STATS_DERIVEES_SRPG: Dictionary = {
	"attaque": "Attaque",
	"magie": "Puissance",
	"defense": "Protection",
	"mdf": "Rempart"
}

## Nom affiché d'une statistique dérivée DANS LE SYSTÈME DE LA PARTIE (« Résistance » en SRPG, « Défense
## magique » en d100), ou la clé elle-même quand on ne la connaît pas.
##
## ⚠️ L'APPELANT NE PASSE RIEN, comme pour `get_nom_defense` : c'est la partie qui décide, et un écran ne peut
## donc pas l'oublier. (Un jour, un écran qui montrerait un AUTRE système aura besoin du système en paramètre,
## comme `get_nom_de_caracteristique` — on le lui ajoutera ce jour-là.)
##
## ⚠️ UN `match` EXPLICITE, et pas un ternaire « d100 sinon d20 » : à trois systèmes, un système ajouté demain se
## glisserait dans la branche du d20 sans que personne ne le voie (la leçon de `get_stats_du_systeme`).
static func get_nom_stat_derivee(cle: String) -> String:
	match GameState.systeme_de_regles:
		SystemeRegles.SRPG:
			return NOMS_STATS_DERIVEES_SRPG.get(cle, cle)
		_:
			## Le d100 a ses mots ; le d20 n'a aucune statistique dérivée à lui, il garde donc les mêmes
			## libellés qu'avant — et tout système qui ne se prononce pas retombe ici, jamais ailleurs.
			return NOMS_STATS_DERIVEES_D100.get(cle, cle)

## ⭐⭐⭐ LES ABRÉGÉS DE CES MÊMES QUATRE DÉRIVÉES (demande de l'auteur, 24 déc. 2026 : « les abrégés de stats
## secondaires du d100 et du SRPG, j'aimerais les modifier »). Ils vivaient EN DUR dans la feuille de personnage
## (`Scenes/Hub/popup_fiche_perso.gd`), et les MÊMES pour les deux systèmes : on ne pouvait donc les changer qu'en
## touchant l'affichage, et jamais pour un seul des deux. Les voici, à côté des noms, chacun dans sa colonne.
##
## ⚠️ POUR L'INSTANT LES DEUX TABLES DISENT LA MÊME CHOSE : c'est un RANGEMENT, pas un choix de vocabulaire — rien
## n'a bougé à l'écran. Changer une ligne d'ici suffit désormais, et c'est ici que ça se fait.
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


## ⭐⭐⭐⭐⭐ LE MOT D'UNE STATISTIQUE QUI A JUGÉ UN COUP DE TOUCHE, tel qu'un joueur le lit : « Dextérité »,
## « Agilité », ou l'abrégé court d'une dérivée du classeur (« Att », « Déf », « Mag », « Mdf »).
##
## ⚠️⚠️ POURQUOI DEUX VOCABULAIRES (5 janv. 2027, retour de l'auteur : « j'ai encore des affichages buggés pour les
## personnages … il indique att def pour la touche alors que c'est dextérité agilité mais les valeurs en revanche
## semblent bonnes juste les labels des stats ») : un pouvoir du classeur touche sur ce que ses colonnes déclarent —
## le plus souvent une DÉRIVÉE (« attaque », « defense »), dont l'abrégé est le mot juste — tandis qu'une attaque
## qui ne déclare rien (celle de TOUS LES PERSONNAGES, voir ReglesD100.parametres_de_l_attaque_de_base) touche sur
## des CARACTÉRISTIQUES : la Dextérité contre l'Agilité. Écrire « Att » pour la seconde était donc faux — ces deux
## mots ne désignent pas la même chose.
##
## ⚠️ UNE CLÉ VIDE OU « aucun » (le « Nul » du classeur) NE DIT RIEN, et l'appelant garde alors ses mots de
## toujours : c'est ce que fait le journal, qui retombe sur `get_nom_attaque`/`get_nom_defense` (voir
## JournalDeCombat.chiffres_du_coup). Le d20 en bénéficie sans rien savoir : ses résultats ne portent aucune clé.
static func get_nom_de_la_stat_de_touche(cle: String) -> String:
	var propre := cle.strip_edges()
	if propre.is_empty() or propre == "aucun":
		return ""
	if STATS_DERIVEES_D100.has(propre):
		return get_abrege_stat_derivee(propre)
	return get_nom_caracteristique(propre)

## ⭐⭐⭐ LES SIGLES DES SIX VALEURS DE COMBAT DU SRPG (demande de l'auteur, 24 déc. 2026 : « peux-tu me passer les
## 6 valeurs (PRE, CRT, ESQ, etc…) en constante éditable si je souhaite modifier les sigles utilisés ? »).
##
## Ces six-là sont les DEUX MOITIÉS des formules de toucher de ce système : PRE et ESQ pour l'arme, PWR et RFL pour
## un pouvoir, CRT et EVI pour le critique (voir `ReglesStrategiques`, qui les calcule — la fiche ne fait que les
## écrire). Elles n'existent QUE dans ce jeu : le d100 et le d20 n'en ont aucune, il n'y a donc pas de table « par
## système » ici, une seule suffit, et elle n'a pas à connaître la partie en cours.
##
## ⚠️⚠️ C'EST DE L'AFFICHAGE PUR : les CLÉS sont les noms des RÈGLES (les fonctions de `ReglesStrategiques`), elles
## ne changent jamais — seul le SIGLE écrit à l'écran se change ici. La fiche lit cette table, les essais aussi
## (`Tests/test_fiche_srpg.gd`), donc un sigle modifié suit partout.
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


## ⭐⭐⭐ LES ABRÉVIATIONS DES TROIS DÉFENSES DE SAUVEGARDE DU d20 — « VIG », « REF », « VOL » —, par leur nom de
## FICHE (`ReglesD20.DEFENSES_DE_SAUVEGARDE` : « vigueur », « reflexe », « volonte »).
##
## ⚠️ ELLES VIVAIENT DANS L'ÉCRAN DE LA FICHE DE PERSONNAGE, dans une table locale. La fiche d'ADVERSAIRE les
## écrit désormais aussi, à côté de la CA (demande de l'auteur, 24 déc. 2026 : « sur la fiche d20, tu peux
## également afficher CA et jets de sauvegardes avec les stats de la créature ») — et un fichier du MOTEUR ne
## peut pas lire une constante d'écran. Elles sont ici, comme les abrégés de caractéristiques et les sigles du
## SRPG : deux écrans qui parlent du même jet l'appellent du même mot, et l'auteur les change à un seul endroit.
##
## ⚠️ L'ORDRE, LUI, N'EST PAS ICI : il vient des RÈGLES (ReglesD20.DEFENSES_DE_SAUVEGARDE). Cette table ne fait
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
	return NOMS_TYPES_DEGATS.get(type_degats, "Inconnu")

static func get_nom_type_item(type_item: TypeItem) -> String:
	return NOMS_TYPES_ITEM.get(type_item, "Divers")


## Nom lisible de ce qu'une capacité ou un état vise (EffectTarget). Sert aux résumés
## affichés (« défense +1 », « toutes les caractéristiques -2 ») : une seule table pour
## tout le jeu, sinon chaque écran invente son vocabulaire.
static func get_nom_cible_effet(cible: EffectTarget) -> String:
	match cible:
		EffectTarget.HP: return "PV"
		EffectTarget.PV_TEMPORAIRES: return "PV temporaires"
		EffectTarget.MP: return "mana"
		EffectTarget.SP: return "stamina"
		EffectTarget.MR: return "résistance à la magie"
		EffectTarget.SR: return "résistance aux sorts"
		# ⭐ LA RÉSISTANCE AUX ÉTATS, en toutes lettres comme les deux du dessus : c'est un POURCENTAGE,
		# et son résumé (« résistance aux états +50 ») doit se lire sans abréviation. Elle ne se
		# confond ni avec la RM (les sorts qui frappent) ni avec SR (le d20), et le mot « états » est
		# celui du reste du moteur — ce sont les états du catalogue qui sont visés.
		EffectTarget.STATUTS_RESISTANCE: return "résistance aux états"
		# ⭐ La vitesse du plateau tactique, en cases par round : elle se lit et s'affiche comme les autres
		# (« vitesse en cases +2 »), et c'est un effet d'état qui l'allonge (voir « Hâte »).
		EffectTarget.VITESSE_CASES: return "vitesse en cases"
		# ⭐ La résistance AU TYPE DE L'EFFET : elle se lit avec son type de dégâts, comme l'absorption.
		EffectTarget.RESISTANCE: return "résistance (de son type)"
		# ⭐ La résistance AU TYPE DE L'EFFET : elle se lit avec son type de dégâts, comme l'absorption.
		EffectTarget.RESISTANCE: return "résistance (de son type)"
		# ⭐⭐ CES TROIS-LÀ SUIVENT LE SYSTÈME (demande de l'auteur, 8 déc. 2026 : « en d100 Att/Def, en
		# d20 Attaque/CA ») : les noms viennent de get_nom_attaque / get_nom_defense, les MÊMES que
		# partout ailleurs — c'est tout l'intérêt de cette table unique, et sinon chaque écran
		# réinventerait le vocabulaire du système.
		EffectTarget.AC: return get_nom_defense()
		EffectTarget.DR: return "résistance physique"
		EffectTarget.ER: return "résistance élémentaire"
		EffectTarget.ABSORPTION: return "absorption"
		EffectTarget.ALL_STATS: return "toutes les caractéristiques"
		EffectTarget.TOUS_JETS: return "tous les jets"
		# ⭐ LA PÉNALITÉ DE LA MAIN SECONDAIRE (18 déc. 2026) : un MALUS, et son résumé doit se lire comme tel
		# (« pénalité main secondaire 4 »). Un don qui l'annule écrit une valeur négative, et le résumé suit.
		EffectTarget.PENALITE_MAIN_SECONDAIRE: return "pénalité main secondaire"
		EffectTarget.DD: return "DD des sorts"
		EffectTarget.ATTAQUE_SORT: return "attaque des sorts"
		EffectTarget.ALL_SAVES: return "toutes les sauvegardes"
		EffectTarget.SAUVEGARDES_CONTRE_TYPES: return "sauvegardes contre certains types"
		EffectTarget.ALL_RESISTANCES: return "toutes les résistances"
		EffectTarget.FOR: return "Force"
		EffectTarget.DEX: return "Dextérité"
		EffectTarget.CON: return "Constitution"
		EffectTarget.INT: return "Intelligence"
		EffectTarget.SAG: return "Sagesse"
		EffectTarget.LUC: return "Chance"
		EffectTarget.AGI: return "Agilité"
		EffectTarget.MEN: return "Mental"
		EffectTarget.STAT_9: return "Réserve 1"
		EffectTarget.STAT_10: return "Réserve 2"
		EffectTarget.VIG: return "Vigueur"
		EffectTarget.REF: return "Réflexes"
		EffectTarget.VOL: return "Volonté"
		EffectTarget.PEN: return "pénétration des sorts"
		# Les quatre dérivées du d100, ABRÉGÉES comme dans le classeur d'origine : « +3 ATT » se
		# lit mieux qu'un résumé qui déroule le mot entier. Elles manquaient, et un effet qui les
		# visait s'affichait « ? ».
		EffectTarget.ATTAQUE: return get_nom_attaque()
		EffectTarget.MAGIE: return "MATT"
		EffectTarget.DEFENSE: return get_nom_defense()
		EffectTarget.MDF: return "MDEF"
		# La dissimulation se dit en toutes lettres, comme la RM : c'est un POURCENTAGE, et son
		# résumé (« dissimulation +20 ») doit se lire sans abréviation dans une infobulle.
		EffectTarget.DISSIMULATION: return "dissimulation"
		# Les dégâts, en toutes lettres : c'est ce que lit le résumé d'un état (« dégâts +2 »).
		EffectTarget.DEGATS: return "dégâts"
		# ⭐⭐⭐⭐⭐ LES TROIS CIBLES DE LA MAÎTRISE DES ARMES (25 déc. 2026) : un don, un état ou une arme peut
		# ENSEIGNER une famille, ou donner un bonus qui ne vaut que pour elle. Le nom dit lequel des trois, et le
		# résumé d'un effet se lit donc sans se tromper — « attaque (épée) +1 » se distingue de « dégâts (épée) +2 ».
		EffectTarget.MAITRISE_CATEGORIE_ARME: return "maîtrise d'armes"
		EffectTarget.ATTAQUE_CATEGORIE_ARME: return "attaque (par famille d'arme)"
		EffectTarget.DEGATS_CATEGORIE_ARME: return "dégâts (par famille d'arme)"
		EffectTarget.ACTIONS: return "actions par tour"
		EffectTarget.ACTIONS_MINEURES: return "actions mineures par tour"
		_: return "?"

## Met en forme un modificateur avec son signe : "+3", "-2", "+0"
static func formater_modificateur(valeur: int) -> String:
	return "+%d" % valeur if valeur >= 0 else str(valeur)


## ⭐⭐⭐ LE VOCABULAIRE DU JOURNAL, ÉCRIT UNE FOIS (14 déc. 2026, décision de l'auteur). Ces trois fonctions
## rendent du texte balisé : c'est ce qui permet à un piège, à un autel et à un sort de se lire de la même façon,
## quelle que soit la source.
##
## ⚠️ ELLES NE SAVENT RIEN DES ÉQUIPES NI DES ÉCRANS : qui est un héros, qui est un monstre, c'est l'appelant qui
## le sait — il le dit en passant `est_un_heros`. Le jour où une fiche portera elle-même son camp, c'est ici, et
## à un seul endroit, que ça se lira.

## Le nom d'une créature, coloré pour le journal : les héros d'un côté, les monstres de l'autre.
static func colorer_un_nom(nom: String, est_un_heros: bool) -> String:
	var couleur := COULEUR_NOM_JOUEUR if est_un_heros else COULEUR_NOM_ENNEMI
	return colorer_une_ligne(nom, couleur)


## Le nom d'une capacité — un sort, un pouvoir —, coloré pour le journal.
static func colorer_une_capacite(nom: String) -> String:
	return colorer_une_ligne(nom, COULEUR_NOM_CAPACITE)


## Une ligne du journal : son texte est enveloppé dans la couleur de l'événement. C'est la même enveloppe que
## l'écran de combat pose depuis toujours (voir combat.gd::_log), et c'est elle qui fait qu'un autel se lit
## exactement comme un sort.
static func colorer_une_ligne(texte: String, couleur: Color) -> String:
	return "[color=#%s]%s[/color]" % [couleur.to_html(false), texte]
