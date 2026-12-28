class_name PopupDuCoup
extends Control

## ⭐⭐⭐ LA FENÊTRE D'UN COUP (21 déc. 2026) — le style « Fire Emblem » : l'attaquant à gauche, le défenseur à droite,
## le fond du champ de bataille derrière eux, et sous chaque nom SA barre de vie (et sa réserve de magie quand il en
## a une) avec ce qu'il a pour toucher.
##
## Demande de l'auteur : « attaquant à gauche, défenseur à droite, on affiche les noms de chacun, un background […]
## puis la barre de vie (et mp si existante) de chacun et les valeurs importantes pour toucher […] attention pas les
## valeurs de la fiche, mais les valeurs modifiées en % avec l'esquive adverse et les équipements utilisés ».
## ⚠️⚠️ LES BONUS/MALUS D'ARMES ET DE MAGIES (le « triangle » de FE) viendront plus tard, quand ce mode sera plus
## stable — c'est lui qui l'a dit, et la fenêtre est faite pour les accueillir : ils prendront une ligne de plus sous
## les chiffres, sans que rien d'autre bouge.
##
## ⚠️⚠️ ELLE NE CALCULE RIEN : les chiffres viennent d'`ApercuDuCoup` — donc des MÊMES fonctions que le combat —, et
## les barres viennent de la vignette partagée (`HeroBattleCard`), donc des mêmes lectures que le reste du jeu. Une
## fenêtre qui recomposerait un pourcentage finirait par annoncer autre chose que ce que le dé juge.
##
## ⚠️ ELLE NE DÉCIDE RIEN NON PLUS : qui est un héros, quel fond se pose derrière, et QUAND elle s'ouvre appartiennent
## à l'ÉCRAN, qui le lui passe (voir `ouvrir`). Elle le montre, et elle se ferme sur un clic.

## Émis quand le joueur referme la fenêtre (un clic, ou un `fermer` demandé par l'écran). ⚠️ C'est ce que l'écran
## attend pour reprendre son récit : la fenêtre ne sait pas ce qui vient après, et c'est voulu.
signal ferme

## ⭐⭐⭐ ÉMIS À L'INSTANT OÙ LE COUP PORTE (22 déc. 2026, demande de l'auteur : « on synchronise également l'affichage
## du journal et de la barre de vie avec cet instant »).
##
## ⚠️⚠️ C'EST L'INSTANT QUE TOUT LE RESTE ATTEINT EN MÊME TEMPS : la réaction du défenseur, le verdict et la barre de
## vie tombent juste avant, dans `jouer_la_reaction_du_defenseur`, et le journal suit de tout près.
##
## ⚠️⚠️ LE JOURNAL PASSE PAR UNE ATTENTE, PAS PAR CE SIGNAL, ET C'EST DÉLIBÉRÉ : l'écran des héros attend AUSSI le clic
## juste après, et un joueur qui clique pendant l'animation rendrait le second signal impossible à attendre (un `await`
## ne s'abonne qu'une fois, à l'endroit où on l'écrit). Un minuteur, lui, aboutit toujours — voir
## `attendre_l_instant_du_coup`, qui est exactement ce minuteur. Le signal reste pour tout autre témoin : c'est la seule
## porte où l'on peut se brancher sans rien connaître de la mécanique.
##
## ⚠️ Il est émis UNE fois par coup, même quand le défenseur n'a rien à jouer (une image fixe, une planche sans geste) :
## c'est un INSTANT, pas une animation.
signal le_coup_touche

## ⚠️ LA VIGNETTE SE CHARGE PAR SON CHEMIN, ET C'EST VOULU : elle n'a jamais eu de `class_name` (le projet la prend
## par sa scène), et la fenêtre a besoin de son TYPE pour lui parler. Une constante préchargée le donne sans inscrire
## un nom nouveau au catalogue global du jeu — et sans dépendre d'un balayage de l'éditeur.
const CarteDeCombat := preload("res://Scenes/Hub/hero_battle_card.gd")

@onready var fond: TextureRect = find_child("Fond", true, false)
## ⭐⭐⭐⭐⭐ LE CADRE DE LA FENÊTRE, ET IL COUPE CE QUI DÉPASSE (23 déc. 2026, voir `calage_du_fond`) : le fond du décor est
## plus haut que la fenêtre, exprès — c'est ce qui montre son sol ENTIER (la bande grise où les deux cartes
## d'informations doivent rentrer). ⚠️ `clip_contents` est réglé dans la scène, et c'est la moitié du réglage : sans lui,
## le décor déborderait par-dessus le reste de l'écran.
@onready var cadre: Panel = find_child("Cadre", true, false)
@onready var vignette_attaquant: CarteDeCombat = find_child("VignetteAttaquant", true, false)
@onready var vignette_defenseur: CarteDeCombat = find_child("VignetteDefenseur", true, false)
@onready var lignes_attaquant: VBoxContainer = find_child("LignesAttaquant", true, false)
@onready var lignes_defenseur: VBoxContainer = find_child("LignesDefenseur", true, false)
@onready var conseil: Label = find_child("Conseil", true, false)
## ⭐⭐⭐ LE TEXTE DU RÉSULTAT, entre les deux cartes et dans la bande claire (21 déc. 2026, demande de l'auteur :
## « texte affiché le résultat et effets du coup entre les deux infocards dans la zone blanche »).
##
## ⚠️⚠️ C'EST UN RichTextLabel, COMME PARTOUT AILLEURS (décision de l'auteur : « passe le en richtextlabel comme on
## fait partout ailleurs »), ET PAS UN CHOIX DE CONFORT : la ligne que la fenêtre reçoit est CELLE DU JOURNAL DE COMBAT
## — la même chaîne, avec son dé et ses couleurs. Un simple `Label` aurait affiché les balises en clair.
@onready var resultat: RichTextLabel = find_child("Resultat", true, false)

## ⭐⭐⭐ LE FLASH DU COUP (22 déc. 2026, voir `_flasher`) : un `ColorRect` blanc translucide posé sur TOUT l'écran, le
## temps d'un éclair.
## ⚠️⚠️ IL EST CRÉÉ À LA PREMIÈRE UTILISATION, PAS DANS LA SCÈNE : il ne sert qu'à cette fenêtre, une scène qui le
## porterait le montrerait à l'éditeur, et il est ainsi le DERNIER enfant de la fenêtre — donc dessiné par-dessus tout
## ce qu'elle montre.
var _flash: ColorRect = null

## ⭐⭐⭐ CE QUE LA FENÊTRE GARDE POUR L'INSTANT DU COUP (22 déc. 2026) :
##   • `_verdict` — la ligne du coup, telle que le journal l'écrira. Elle est POSÉE à l'ouverture (l'écran la compose
##     une seule fois) mais elle ne S'ÉCRIT qu'à l'impact (voir `montrer_le_resultat` et `_ecrire_le_verdict`) ;
##   • `_defenseur` — la fiche qui encaisse, gardée pour relire sa vie À L'IMPACT (`_montrer_les_reserves_a_jour`) ;
##   • `_pv_avant_la_touche` — sa vie d'AVANT ce coup, telle que sa bande la montre jusque-là.
var _verdict: String = ""
var _couleur_du_verdict := Color(0, 0, 0, 0)
var _defenseur: FicheEntite = null
## ⭐⭐ L'AUTRE COMBATTANT, RETENU DEPUIS LE 24 déc. 2026 PARCE QU'UNE CONTRE-ATTAQUE INVERSE LES RÔLES (règle du mode
## stratégique) : c'est alors LUI qui encaisse, et la fenêtre doit pouvoir relire sa barre de vie. Jusque-là seule la
## fiche du défenseur était gardée — c'était assez tant que le défenseur était toujours celui qui prenait le coup.
var _attaquant: FicheEntite = null
## ⭐⭐⭐ QUI FRAPPE DANS CETTE PASSE-LÀ (24 déc. 2026) : faux pour le coup ordinaire, VRAI le temps de la contre-attaque,
## où les rôles sont inversés. ⚠️⚠️ IL EST REMIS À FAUX À CHAQUE OUVERTURE (voir `ouvrir`) : un duel resté dans l'état
## inversé ferait jouer le duel suivant à l'envers, et ça ne se verrait pas au premier regard.
var _en_contre_attaque: bool = false
var _pv_avant_la_touche: int = -1
## ⭐⭐⭐⭐⭐ LA DISTANCE DU COUP, EN CASES (24 déc. 2026) : ce que l'ÉCRAN sait et que la fenêtre ne peut pas deviner — lui
## seul voit le plateau. ⚠️⚠️ C'EST ELLE QUI DÉCIDE SI LES DEUX CORPS SE RAPPROCHENT (voir `_le_coup_part_de_pres`), et
## c'est la MÊME règle que celle du geste joué (`jouer_les_gestes`), prise dans la même constante
## (`GameConstants.CASES_DU_CONTACT`). Les deux ont divergé une journée : la fenêtre se resserrait sur la **portée** de
## l'arme pendant que le duel jouait un **lancer**, et une hachette (portée 2) mettait donc les deux combattants l'un sur
## l'autre au milieu du cadre. ⚠️ `-1` = « l'écran ne l'a pas dite » : la fenêtre retombe alors sur l'ancienne règle.
var _distance_du_coup: int = -1

## ⭐⭐⭐ L'INSTANT DU COUP, MESURÉ UNE FOIS POUR TOUTES (22 déc. 2026) : il est pris au moment où le geste de l'attaquant
## part, et il garde cette valeur jusqu'au coup suivant (`ouvrir` l'oublie).
##
## ⚠️⚠️ C'EST INDISPENSABLE, ET PAS UNE OPTIMISATION : `instant_de_l_impact` se demande DEUX fois par coup — une fois
## pour faire réagir le défenseur, une fois par l'écran qui attend avant d'écrire son journal —, et entre les deux le
## CLIP A PU CHANGER (une attaque qui se termine rend la main au repos). Mesurer deux fois, c'est laisser les deux
## attentes diverger — et le journal arriver avant la réaction qu'il raconte.
var _instant_du_coup: float = -1.0

## Ce que la fenêtre dit au joueur pour qu'il sache qu'elle attend un geste.
##
## ⚠️⚠️ ELLE NE LE DIT PLUS (22 déc. 2026, demande de l'auteur : « enlever le clic pour continuer dans le texte de la
## fenêtre (il cache le journal) »). Le mot vivait dans la bande du bas, juste sous le verdict, et il le recouvrait —
## la fenêtre se ferme de toute façon au premier clic, et le joueur le sait depuis le premier coup.
##
## ⚠️ LA PLACE ET LA PORTE RESTENT, VIDES : le jour où l'auteur veut un autre mot à cet endroit, il n'y a qu'à
## l'écrire ici — rien d'autre à rebrancher.
const MOT_DE_SORTIE := ""

## ⚠️ LES CHIFFRES SONT ÉCRITS AVEC LES MOTS DU JOURNAL (« Toucher », « Critique », « dégâts ») : le lecteur lit le
## même coup dans les deux, et il n'y a donc qu'un vocabulaire à changer le jour où il en veut un autre.
const MOT_DE_TOUCHE := "Toucher"
const MOT_DE_CRITIQUE := "Critique"
const MOT_DE_DEGATS := "Dégâts"

## ⭐⭐⭐⭐ LA PART DE CHAQUE GESTE OÙ LE COUP PORTE (22 déc. 2026) : une planche de Fire Emblem DIT l'instant de son coup
## dans son `.txt`, et chaque geste a le sien.
##
## ⚠️⚠️ LA PART SE LIT D'ABORD DANS LA SÉRIE ELLE-MÊME (22 déc. 2026, voir `AnimationsDeCreature.part_du_coup_mesuree`) :
## l'outil d'import lit ce `.txt` de toute façon, et il écrit donc la mesure dans la ressource de la classe. C'est ce qui
## permet à PLUSIEURS classes de cohabiter — chacune a un clip nommé `attack`, et leurs coups n'y tombent pas au même
## endroit (mesuré sur le Warrior : 0,368 en mêlée, 0,439 sur sa critique, 0,758 sur sa critique LANCÉE).
##
## ⚠️⚠️ LA TABLE CI-DESSOUS EST LE REPLI, ET ELLE SERT ENCORE : la série du Warrior n'a pas encore été réextraite, et une
## planche faite à la main ne portera jamais cette mesure. Elle ne vaut donc que pour les séries qui ne disent rien —
## et les deux constantes de `GameConstants` disent comment elles ont été mesurées.
##
## ⚠️ C'EST UNE TABLE, ET PAS UNE CONDITION, POUR UNE RAISON PRÉCISE : la part appartient au CLIP, pas au verdict du
## coup. Une planche qui n'a pas de geste critique en joue un autre — le plus souvent son attaque —, et c'est alors la
## part de CET AUTRE clip qui vaut. Une condition « le coup était-il critique ? » donnerait l'instant du critique à une
## attaque ordinaire, et le défenseur réagirait à contretemps.
##
## ⚠️ LE DÉFAUT (tout ce qui n'est ni dans la série, ni dans la table) EST LA PART DE L'ATTAQUE ORDINAIRE, celle du mode 1.
const PART_DE_L_IMPACT: Dictionary = {
	&"attack_critical": GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE_CRITIQUE,
}

## ⭐⭐⭐⭐ LE SUFFIXE D'UN GESTE LANCÉ (22 déc. 2026, noms arrêtés par l'auteur : « attack_ranged /
## attack_critical_ranged c'est parfait avec ces noms »).
##
## ⚠️⚠️ IL NE S'AJOUTE PAS AU HASARD : c'est la DISTANCE du coup qui le demande (voir `GameConstants.CASES_DU_CONTACT`
## — au-delà d'une case, l'arme est lancée), et chaque geste le porte : `attack_ranged` pour le lancer,
## `attack_critical_ranged` pour la critique lancée (le mode 6 de la planche FE), sans oublier l'instant du coup, qui
## n'est pas au même endroit du geste (voir `PART_DE_L_IMPACT`).
##
## ⚠️ UNE PLANCHE QUI NE CONNAÎT PAS LE GESTE LANCÉ JOUE SES GESTES ORDINAIRES, jamais son repos : c'est
## `_geste_de_l_attaquant` qui essaie les candidats dans l'ordre, un par un.
const SUFFIXE_DE_LA_DISTANCE: String = "_ranged"

## Les couleurs des lignes de chiffres, par le vocabulaire du journal partagé : les DÉGÂTS prennent la couleur qui
## blesse (voir `GameConstants.COULEUR_DEGATS`), les deux pourcentages se lisent en clair, et le nom de l'arme est
## plus sourd — c'est la ligne qu'on lit en dernier.
const COULEUR_D_UN_CHIFFRE := Color(0.94, 0.95, 1.0)
const COULEUR_DE_L_ARME := Color(0.74, 0.76, 0.84)

## ⭐⭐⭐ LES TROIS IMAGES D'UNE RÉSERVE (22 déc. 2026) : ce sont EXACTEMENT celles de la vignette du jeu (voir
## `herobattlecard.tscn`) — une barre de vie se dessine partout avec ces images-là, et c'est ce qui fait qu'une réserve
## lue dans la fenêtre d'un duel ressemble à celle du bandeau du donjon.
##
## ⚠️⚠️ LA BARRE VIDE A ÉTÉ CHANGÉE ICI AUSSI LE 24 déc. 2026 : `empty.png` fait 200×40 pour une barre de 20, et son
## dessin n'occupe qu'une bande en haut — étirée, elle tombait à ~5 px et la partie vide n'était plus qu'un trait
## (signalé par l'auteur sur une capture de cette fenêtre, entouré en rouge). `barre_vide.png` est la MÊME image taillée
## à 200×20 et assombrie vers l'ardoise. ⭐ C'est CETTE constante qui tient l'invariant du commentaire ci-dessus : la
## vignette et la fenêtre doivent montrer la même barre vide, sans quoi le duel contredirait le bandeau du donjon.
const TEXTURE_DE_FOND_DE_BARRE := preload("res://Assets/Textures/Bars/barre_vide.png")
const TEXTURE_DE_VIE := preload("res://Assets/Textures/Bars/health.png")
const TEXTURE_DE_MAGIE := preload("res://Assets/Textures/Bars/magic.png")
## ⚠️⚠️ LA VALEUR SE LIT SUR LA BARRE ENTIÈRE, PLEINE COMME VIDE — et c'est là qu'était le défaut (24 déc. 2026,
## signalé par l'auteur : « les chiffres sont écrits en noir, lisibles barre pleine, illisibles dès qu'elle baisse »).
## Le noir se lisait bien sur le vert de la vie et le bleu de la magie, mais le fond d'une barre entamée est sombre
## (`barre_vide.png`) : le chiffre y disparaissait. ⭐ On prend donc la convention du projet pour une étiquette posée sur
## une image — lettre claire et CONTOUR sombre (voir `GameConstants.CONTOUR_DES_ETIQUETTES` pour l'épaisseur) — la même
## que les lignes de chiffres de cette fenêtre et que les valeurs de la vignette.
const COULEUR_DE_LA_VALEUR_DE_RESERVE := Color(1, 1, 1, 1)
## La couleur du contour, celle de la vignette (elle n'a pas de constante partagée : la scène de la carte la porte).
const CONTOUR_DE_LA_VALEUR_DE_RESERVE := Color(0.05, 0.05, 0.08, 0.95)
const TAILLE_DE_LA_VALEUR_DE_RESERVE := 20


## ⭐⭐⭐ COMBIEN LES DEUX COMBATTANTS SE RAPPROCHENT DU CENTRE QUAND LE COUP SE PORTE DE PRÈS (22 déc. 2026, demande de
## l'auteur : « resserrer les deux personnages vers le centre du popup quand ce sont des armes de corps à corps
## (range = 1/2), les laisser aux extrémités de la fenêtre dans les autres cas (range > 2) »).
##
## ⚠️ C'EST UN RÉGLAGE, PAS UN CALCUL : le décalage se donne en PIXELS, se pose sur chaque vignette (l'une vers la
## droite, l'autre vers la gauche) et se règle ici, à l'œil, entre deux essais. Grossir la valeur rapproche les deux
## corps ; la mettre à zéro remet le duel aux extrémités, exactement comme il était avant.
## ⚠️⚠️ ELLE A ÉTÉ RAPPROCHÉE UNE SECONDE FOIS (22 déc. 2026, capture de l'auteur à l'appui : « tu peux encore les
## rapprocher ») — ils se tenaient encore aux deux bords. C'est toujours un réglage, pas un calcul : à tourner à l'œil.
const RESSERREMENT_DU_CORPS_A_CORPS: float = 200.0

## ⭐ LA PORTÉE QUI SÉPARE LES DEUX FAÇONS DE SE BATTRE, telle que l'auteur l'a dite : « corps à corps (range = 1/2) »,
## « les autres cas (range > 2) ». C'est la seule frontière de cette règle, et elle se lit sur la donnée du jeu
## (`FicheItem.portee`, « 1 = Mêlée, >1 = Distance »).
const PORTEE_DU_CORPS_A_CORPS: int = 2

## ⭐⭐⭐ LE FLASH D'UN COUP (22 déc. 2026, demande de l'auteur : « sur un hurt on rajoutera un léger flash de l'écran
## (léger) et sur un die, ralentir animation + flash »).
##
## ⚠️⚠️ IL SERT PARCE QU'UNE PLANCHE DE COMBAT NE CONTIENT AUCUNE IMAGE DE COUP SUBI : les codes `C04` et `C15` des
## dossiers FE sont des ordres au MOTEUR, et un défenseur qui encaisse garde donc sa pose de repos (voir
## `AnimationsDeCreature.ETATS_DE_REACTION`, qui ne joue rien plutôt qu'un faux geste). Le flash est alors TOUT ce que
## le joueur peut voir de l'impact — d'où sa raison d'être, et sa discrétion.
##
## ⚠️ C'EST UN RÉGLAGE, PAS UN CALCUL : un blanc très transparent, qui éclaire l'écran d'un coup sans le voiler. Le
## monter donne un coup de tonnerre, le baisser un simple clignement d'œil.
const FLASH_DU_COUP := Color(1.0, 1.0, 1.0, 0.18)
## Le temps que ce flash met à s'éteindre : à peine plus qu'un clignement, pour qu'il souligne le coup sans le cacher.
const DUREE_DU_FLASH: float = 0.22
## ⭐⭐⭐⭐ LA MORT FRAPPE PLUS FORT QUE L'ORDINAIRE (24 déc. 2026, demande de l'auteur : « lors de la mort d'un
## personnage dans l'écran popup tu peux accentuer légèrement le flash du coup ? »).
##
## ⚠️⚠️ UN DIE EST DÉJÀ RALENTI (voir `RALENTI_DE_LA_MORT`), et le flash devait suivre : un peu plus opaque, un peu
## plus chaud (le blanc pur se confondait avec un coup ordinaire) et un peu plus long à s'éteindre — sans jamais voiler
## l'image, puisqu'on regarde justement tomber celui qu'on vient d'abattre.
const FLASH_DE_LA_MORT := Color(1.0, 0.9, 0.82, 0.3)
## Le temps d'extinction du flash d'une mort : plus long que celui d'un coup, à peine plus court qu'un souffle.
const DUREE_DE_LA_MORT: float = 0.34
## ⭐⭐⭐⭐ ET LE CRITIQUE A LE SIEN (même retour : « pareil sur un coup critique qu'on puisse bien les distinguer »).
##
## ⚠️⚠️ IL SE DISTINGUE PAR SA COULEUR, PAS SEULEMENT PAR SA FORCE : un ambre chaud, là où un coup ordinaire est blanc.
## Un critique ne se raconte pas comme les autres — le geste est différent (`attack_critical`), le dé multiplicateur
## l'est aussi, et le VERDICT mérite donc d'être vu du coin de l'œil, sans lire la ligne de journal.
const FLASH_DU_CRITIQUE := Color(1.0, 0.78, 0.35, 0.28)
## ⭐⭐⭐ CE QUE VAUT LE RALENTI D'UN MORT (22 déc. 2026, « sur un die, ralentir animation »).
##
## ⚠️⚠️ C'EST UN FACTEUR, PAS UNE VITESSE : il s'applique PAR-DESSUS la cadence du duel (voir
## `GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL`) — un mort tombe donc encore plus lentement qu'un coup normal,
## et régler l'une ne casse pas l'autre.
##
## ⚠️ SANS CLIP DE MORT, IL NE SE VOIT PAS (voir `AnimationsDeCreature.ETATS_DE_REACTION`) : il n'y a rien à ralentir
## dans une planche qui ne sait pas tomber. Il porte donc sur ce que la créature JOUE — une planche qui a son `die` le
## montre au ralenti, et c'est la seule chose que cette constante puisse promettre.
const RALENTI_DE_LA_MORT: float = 0.45


func _ready() -> void:
	if conseil != null:
		conseil.text = MOT_DE_SORTIE


## OUVRIR LA FENÊTRE SUR UN COUP — c'est la SEULE porte, et tout ce qu'elle a besoin de savoir vient de l'appelant :
##   • `regles` — les règles du combat EN COURS (`ReglesStrategiques` au mode stratégique), d'où viennent les nombres ;
##   • `attaquant`, `defenseur` — les deux fiches, dans l'ordre de l'écran (le premier à gauche) ;
##   • `image` — LE FOND du champ de bataille. ⚠️ L'écran le choisit, pas la fenêtre : c'est lui qui sait d'où vient
##     le décor (le fond du terrain de la mission, ceux du lieu, la réserve) — voir `CombatTactique._poser_le_decor`,
##     qui suit exactement la même règle ;
##   • `attaquant_est_un_heros`, `defenseur_est_un_heros` — de quel côté chacun se bat. ⚠️ LA FENÊTRE NE LE DEVINE
##     PAS : seul l'écran sait qui il a mis d'un côté ou de l'autre (voir `CombatTactique._est_du_cote_des_heros`), et
##     c'est ce qui donne sa couleur au nom ;
##   • `capacite` — le POUVOIR qui frappe, quand c'en est un (aucune = l'attaque de base, l'arme tenue) ;
##   • `pv_du_defenseur_avant_la_touche` — ⭐⭐⭐ LA VIE DE LA CIBLE TELLE QU'ELLE ÉTAIT AVANT CE COUP (22 déc. 2026,
##     demande de l'auteur : « on synchronise également l'affichage du journal et de la barre de vie avec cet
##     instant »). ⚠️⚠️ ELLE EST FOURNIE PAR L'ÉCRAN, ET ELLE LE DOIT : les règles ont DÉJÀ appliqué les dégâts quand
##     la fenêtre s'ouvre (voir `ActionsDeCombat.resoudre_un_coup`), donc la fiche ne se souvient plus de ce qu'elle
##     valait — l'écran, lui, la photographie juste avant de résoudre. La bande du défenseur montre cette valeur-ci
##     jusqu'à l'impact, puis relit la fiche : la barre tombe à l'instant où la hache descend, et pas avant.
##     ⚠️ `-1` (le défaut) = « montre la vie du moment » : c'est le cas d'une fenêtre ouverte hors d'un coup.
##   • `distance` — ⭐⭐⭐⭐⭐ LA DISTANCE DU COUP, EN CASES (24 déc. 2026, voir `_distance_du_coup`), telle que seul
##     l'écran peut la connaître. ⚠️ ELLE EST FACULTATIVE, ET `-1` VEUT DIRE « PAS TRANSMISE » : la fenêtre retombe
##     alors sur la portée de l'arme tenue, qui est ce qu'elle faisait avant ce paramètre.
func ouvrir(regles: ReglesD100, attaquant: FicheEntite, defenseur: FicheEntite, image: Texture2D,
		attaquant_est_un_heros: bool, defenseur_est_un_heros: bool, capacite: FicheCapacite = null,
		pv_du_defenseur_avant_la_touche: int = -1, distance: int = -1) -> void:
	if fond != null:
		fond.texture = image
		_caler_le_fond()
	_defenseur = defenseur
	_attaquant = attaquant
	_pv_avant_la_touche = pv_du_defenseur_avant_la_touche
	_en_contre_attaque = false
	# ⚠️ UN COUP = UN INSTANT : celui du coup d'avant ne vaut plus rien (voir `_instant_du_coup`, que `jouer_les_gestes`
	# mesure sur le geste qui part).
	_instant_du_coup = -1.0
	# ⭐⭐⭐⭐⭐ ET LA DISTANCE DU COUP ARRIVE AVEC L'OUVERTURE (24 déc. 2026, voir `_distance_du_coup`) : c'est le seul
	# moment où l'écran la donne, et il la donne justement parce que le duel la demande DEUX FOIS — pour la mise en place
	# (juste en dessous) et pour le geste (voir `jouer_les_gestes`), qui ne doit surtout pas en décider une autre.
	_distance_du_coup = distance
	# ⭐⭐⭐ LES DEUX PANNEAUX, PAR LA PORTE UNIQUE DE L'APERÇU : ce sont exactement les nombres que le combat jugera,
	# l'esquive adverse et l'équipement tenu compris (voir ApercuDuCoup).
	var panneaux := ApercuDuCoup.des_deux_cotes(regles, attaquant, defenseur, capacite)
	_remplir_un_cote(vignette_attaquant, lignes_attaquant, panneaux.get("attaquant", {}), attaquant,
		attaquant_est_un_heros, HORIZONTAL_ALIGNMENT_LEFT)
	_remplir_un_cote(vignette_defenseur, lignes_defenseur, panneaux.get("defenseur", {}), defenseur,
		defenseur_est_un_heros, HORIZONTAL_ALIGNMENT_RIGHT, _pv_avant_la_touche)
	# ⭐⭐⭐⭐⭐ DE PRÈS OU DE LOIN (22 déc. 2026, demande de l'auteur ; reposé sur la DISTANCE le 24 déc.) : quand le coup se
	# porte d'UNE case ou moins, les deux combattants viennent vers le centre de la fenêtre — l'attaquant vers la droite,
	# le défenseur vers la gauche —, et c'est ce que montre un duel au contact. Au-delà, ils restent aux extrémités : le
	# tir se lit alors d'un bout à l'autre du cadre.
	#
	# ⚠️⚠️⚠️ C'EST LA MÊME QUESTION QUE CELLE DU GESTE, ET ELLE SE TRANCHE PAR LA MÊME RÈGLE (voir `_le_coup_part_de_pres`
	# et `GameConstants.CASES_DU_CONTACT`) : un combattant dont le dessin part en lancer ne peut pas se tenir à toucher
	# son adversaire. Une PORTÉE d'arme ne répond pas à cette question-là — elle dit jusqu'où l'on atteint, pas d'où
	# l'on frappe —, et c'est ce qui mettait les deux figures l'une sur l'autre.
	var arme: FicheItem = attaquant.get_arme_equipee()
	var ecart := RESSERREMENT_DU_CORPS_A_CORPS if _le_coup_part_de_pres() else 0.0
	if vignette_attaquant != null:
		vignette_attaquant.decaler_l_image(ecart)
	if vignette_defenseur != null:
		vignette_defenseur.decaler_l_image(-ecart)
	# ⭐⭐⭐ ET ON LES GROSSIT (22 déc. 2026, demande de l'auteur : « c'est sûr que maintenant c'est très petit, peut-on
	# mettre une proportion x2.5 »). ⚠️⚠️ LA TAILLE NE DÉPEND PAS DE LA DISTANCE : c'est la taille D'UN DUEL, et elle
	# vaut aussi bien pour les deux corps rapprochés que pour le tireur et sa cible aux deux bouts de la fenêtre —
	# seule la MISE EN PLACE change (voir juste au-dessus). La valeur vit avec les autres échelles du jeu
	# (`GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`), c'est-à-dire là où l'auteur règle ces choses-là.
	# ⚠️ Elle se pose à CHAQUE ouverture : la vignette est réutilisée d'un coup à l'autre, et elle ne garde rien de ce
	# que personne ne lui redemande.
	if vignette_attaquant != null:
		vignette_attaquant.regler_la_mise_en_scene(CarteDeCombat.MiseEnScene.DANS_UN_DUEL)
	if vignette_defenseur != null:
		vignette_defenseur.regler_la_mise_en_scene(CarteDeCombat.MiseEnScene.DANS_UN_DUEL)
	# ⭐⭐⭐ ET ON LES DESCEND DANS LEUR VIGNETTE (23 déc. 2026, demande de l'auteur, mesurée sur une capture de cette
	# fenêtre : « on peut baisser les herocard qui affichent l'animation du sprite de 24px »). ⚠️⚠️ C'EST LE SPRITE QUI
	# DESCEND, PAS LA VIGNETTE : la vignette garde sa place dans sa colonne (et la vignette ne montre de toute façon que
	# son image ici, voir `cacher_les_infos`), donc les nombres de la bande du bas ne bougent pas. La valeur vit avec les
	# autres réglages de cette fenêtre (`GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL`), et elle se pose APRÈS le
	# grossissement, en pixels d'écran — comme le resserrement des armes de corps à corps.
	# ⚠️ À CHAQUE OUVERTURE, comme l'échelle et la cadence : la vignette est réutilisée d'un duel à l'autre.
	if vignette_attaquant != null:
		vignette_attaquant.descendre_l_image(GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL)
	if vignette_defenseur != null:
		vignette_defenseur.descendre_l_image(GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL)
	# ⭐⭐⭐ ET ON RÈGLE LEUR CADENCE (22 déc. 2026, retour de l'auteur : « en combat les animations sont très rapides, il
	# faut qu'on les ralentisse un peu »). ⚠️⚠️ ELLE VAUT POUR LES DEUX, À CHAQUE OUVERTURE : la vignette est réutilisée
	# d'un duel à l'autre et ne garde rien de ce que personne ne lui redemande (voir
	# `HeroBattleCard.regler_la_vitesse_de_l_image`, qui repart de la vitesse d'origine avant d'appliquer celle-ci).
	# ⚠️ C'est le RALENTI D'UN MORT qui s'y ajoutera, coup par coup — pas l'inverse (voir `jouer_les_gestes`).
	if vignette_attaquant != null:
		vignette_attaquant.regler_la_vitesse_de_l_image(GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL)
	if vignette_defenseur != null:
		vignette_defenseur.regler_la_vitesse_de_l_image(GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL)
	visible = true


## ⭐⭐⭐⭐⭐ LE FOND DU DÉCOR EST CALÉ SUR LE BAS DE LA FENÊTRE (23 déc. 2026, demande de l'auteur sur une capture de cette
## fenêtre : « tu arriverais à faire en sorte que les infocards rentrent dans la bande grise du fond de combat où c'est
## trop limite avec les infos affichées ? »).
##
## ⚠️⚠️ POURQUOI ELLE EXISTE — L'HISTORIQUE, MESURÉ LE 23 DÉC. 2026 SUR UNE FENÊTRE DE 880×470 : les décors de combat FE
## font 240×160 (voir `GameConstants.FORMAT_DES_DECORS_DE_COMBAT`), donc COUVRIR une fenêtre d'un AUTRE rapport oblige à en
## couper une bande. Répartie en haut ET en bas (le mode réglé dans la scène, `KEEP_ASPECT_COVERED`), cette coupe ramenait
## le sol du décor — la bande grise où les deux cartes d'informations doivent rentrer — à 132 px, quand les cartes en font
## 173 : elles dépassaient de 45 px AU-DESSUS du sol.
##
## ⭐⭐⭐⭐⭐ DEPUIS, LA FENÊTRE A EXACTEMENT LE RAPPORT DU DÉCOR : elle fait **840×560**, soit 3,5 fois le format des décors
## (question de l'auteur : « s'ils font 240x160 pourquoi ne pas utiliser une fenêtre à x2 précisément plutôt que x1.87 ? »,
## puis son choix : « fais le B »). Plus rien n'est coupé du décor, et LE DÉCALAGE CALCULÉ ICI VAUT DONC ZÉRO — c'est le
## résultat attendu, pas une panne. La règle reste en place comme GARDE-FOU : pour un décor qui n'aurait pas ce format (une
## mission qui apporte le sien), pour une fenêtre retouchée, et parce qu'elle dit en une ligne pourquoi le rapport compte.
##
## ⚠️⚠️ ELLE NE TOUCHE NI AUX CARTES NI À CE QU'ELLES DISENT, ET C'EST TOUT SON INTÉRÊT : quand elle s'applique, elle
## demande au décor de montrer son BAS au lieu de son milieu — la coupe ne se fait plus des deux côtés mais AU-DESSUS de la
## fenêtre, et c'est `Cadre.clip_contents` qui arrête ce qui dépasse. Le sol est alors ENTIER (mesuré : 584..775, soit
## 191 px pour des cartes de 173, qui rentrent dedans avec 14 px de marge).
##
## ⚠️ LA RÈGLE EST UN CALCUL, PAS UN CHIFFRE RECOPIÉ : on lit l'échelle qui fait couvrir la fenêtre par cette image-là, et
## on laisse dépasser au-dessus tout ce que cette échelle demande en plus de la hauteur de la fenêtre. Une fenêtre d'un
## autre format, ou un décor d'une autre taille, tombent donc juste tout seuls.
##
## ⚠️ ON MESURE SUR LE CADRE, JAMAIS SUR LE NŒUD DU FOND : celui-ci porte déjà le décalage, et la règle se prendrait les
## pieds dedans au second appel (mesuré : le second passage remettait le décalage à zéro).
static func calage_du_fond(fenetre: Rect2, image: Texture2D) -> float:
	if image == null:
		return 0.0
	var sienne := image.get_size()
	if sienne.x <= 0.0 or sienne.y <= 0.0 or fenetre.size.x <= 0.0 or fenetre.size.y <= 0.0:
		return 0.0
	var echelle := maxf(fenetre.size.x / sienne.x, fenetre.size.y / sienne.y)
	# ⚠️ UN DÉCOR QUI COUVRE DÉJÀ LA FENÊTRE PAR SA HAUTEUR N'EST PAS TOUCHÉ : le décalage est nul, et il se centre comme
	# avant (c'est le cas d'une image très large et courte).
	return -maxf(0.0, sienne.y * echelle - fenetre.size.y)


## POSER LE CALAGE SUR LE FOND (voir `calage_du_fond`, qui dit tout) : le seul endroit où le décalage s'écrit.
## ⭐⭐⭐⭐⭐ LE COUP SE PORTE-T-IL DE PRÈS ? (24 déc. 2026) — c'est la question du resserrement des deux corps, et elle se
## tranche EXACTEMENT comme celle du geste joué (voir `jouer_les_gestes`) : une case ou moins, on frappe ; au-delà, on
## lance (voir `GameConstants.CASES_DU_CONTACT`).
##
## ⚠️⚠️ ELLE LIT D'ABORD LA DISTANCE QUE L'ÉCRAN A DONNÉE, et ce n'est pas un détail : la fenêtre ne voit pas le plateau,
## et sans cette valeur elle ne saurait pas qu'une hachette de PORTÉE 2 vient d'être jetée depuis deux cases. C'est la
## seule façon d'être d'accord avec le geste, et donc avec ce que le joueur regarde.
##
## ⚠️ SANS DISTANCE TRANSMISE, ELLE RETOMBE SUR LA PORTÉE DE L'ARME (`PORTEE_DU_CORPS_A_CORPS`), qui est l'ancienne règle
## et celle des fenêtres ouvertes hors d'un vrai coup. ⚠️ SANS ARME (un pouvoir, une attaque à mains nues), on ne
## rapproche RIEN : aucune donnée ne dit « de près », et le duel garde sa mise en place d'origine plutôt que d'en inventer
## une.
func _le_coup_part_de_pres() -> bool:
	if _distance_du_coup >= 0:
		return _distance_du_coup <= GameConstants.CASES_DU_CONTACT
	var arme: FicheItem = null if _attaquant == null else _attaquant.get_arme_equipee()
	return arme != null and arme.portee <= PORTEE_DU_CORPS_A_CORPS


func _caler_le_fond() -> void:
	if fond == null or cadre == null:
		return
	fond.offset_top = calage_du_fond(cadre.get_rect(), fond.texture)


## REFERMER : elle se cache et le dit. ⚠️ ELLE NE SE LIBÈRE PAS ELLE-MÊME — c'est l'écran qui la garde et qui décide
## s'il la réutilise au coup suivant (ce qu'il fera : une fenêtre par coup, c'est une fenêtre de trop).
func fermer() -> void:
	if not visible:
		return
	# ⭐⭐⭐ LA LIGNE DU COUP PART AVEC LA FENÊTRE (22 déc. 2026, retour de l'auteur : « quand la fenêtre popup d'animation
	# présente un nouveau duel, la ligne de journal l'ancien est encore affichée, il faudrait l'effacer au clic du joueur
	# qui ferme la fenêtre en attendant sa réouverture au duel suivant »).
	# ⚠️⚠️ LA FENÊTRE EST RÉUTILISÉE d'un duel à l'autre — c'est l'écran qui la garde (voir juste au-dessus) : sans cet
	# effacement, le verdict du coup d'avant reste à l'écran dès que la suivante s'ouvre, et jusqu'à ce que l'impact
	# écrive le sien — c'est-à-dire pendant toute l'approche du nouveau coup, alors que rien ne s'est encore passé.
	_oublier_le_verdict()
	# ⭐⭐⭐ ET LE DEUIL DIFFÉRÉ PART AVEC ELLE (voir `differer_le_deuil`) : la fenêtre est réutilisée au coup suivant, qui
	# rouvrira ses deux côtés et reposera la question — mais rien ne doit rester en attente derrière elle.
	if vignette_attaquant != null:
		vignette_attaquant.differer_le_deuil(false)
	if vignette_defenseur != null:
		vignette_defenseur.differer_le_deuil(false)
	visible = false
	ferme.emit()


## ⭐⭐⭐ EFFACER LA LIGNE DU COUP (voir `fermer`) : la place reste prête, elle est simplement VIDE — c'est son état tant
## que l'écran n'a rien à dire (voir `montrer_le_resultat`).
##
## ⚠️ LA CHAÎNE GARDÉE PART AVEC LE TEXTE : c'est elle qui attend l'instant du coup, et la garder ferait réapparaître
## l'ancienne ligne si un appelant oubliait d'en poser une nouvelle. La couleur aussi, pour la même raison.
func _oublier_le_verdict() -> void:
	_verdict = ""
	_couleur_du_verdict = Color(0, 0, 0, 0)
	if resultat != null:
		resultat.text = ""


## ⭐⭐⭐ LE RÉSULTAT DU COUP, ÉCRIT ENTRE LES DEUX CARTES (21 déc. 2026, demande de l'auteur : « texte affiché le
## résultat et effets du coup entre les deux infocards dans la zone blanche »).
##
## ⚠️⚠️ LA FENÊTRE NE LE CALCULE PAS, ET ELLE N'A RIEN À ATTENDRE : le plateau résout le coup AVANT de l'ouvrir (mots
## de l'auteur : « le résultat est déjà connu lorsqu'on joue la fenêtre d'animation vu que c'est le plateau qui résout
## le combat en arrière »). Elle reçoit donc le verdict en même temps que l'aperçu, et elle l'écrit tel quel.
##
## ⭐⭐ LE TEXTE EST CELUI DU JOURNAL, MOT POUR MOT : l'écran le compose UNE fois (voir `JournalDeCombat.ligne_attaque`)
## et l'envoie aux deux endroits — ici et dans le récit. Le joueur lit donc exactement la même ligne colorée dans la
## fenêtre et dans le journal, et une correction n'aura jamais à être faite deux fois.
##
## ⚠️ VIDE = LA ZONE RESTE MUETTE : la place est prête, et c'est son état tant que l'écran n'a rien à dire.
## ⭐ `couleur` SANS ALPHA N'EST PAS UNE COULEUR : le texte garde alors les siennes (celles du journal).
func montrer_le_resultat(texte: String, couleur: Color = Color(0, 0, 0, 0)) -> void:
	_verdict = texte
	_couleur_du_verdict = couleur
	# ⚠️⚠️ RIEN NE S'ÉCRIT ICI (22 déc. 2026) : le verdict paraît à l'INSTANT DU COUP, comme la réaction du défenseur,
	# la barre de vie et le journal (voir `jouer_les_gestes`). L'écran le pose à l'ouverture — le coup est déjà résolu
	# quand la fenêtre s'ouvre — et la fenêtre le garde jusqu'à ce que la hache descende.
	#
	# ⚠️ SANS GESTE À REGARDER (une créature sans série, donc aucun instant à attendre), il s'écrit tout de suite :
	# une fenêtre qui n'anime rien n'a aucune raison de faire attendre son verdict.
	if instant_de_l_impact() <= 0.0:
		_ecrire_le_verdict()


## LE VERDICT PARAÎT — la seule écriture, appelée à l'instant du coup.
func _ecrire_le_verdict() -> void:
	if resultat == null or _verdict.is_empty():
		return
	var corps := _verdict
	if _couleur_du_verdict.a > 0.0:
		corps = "[color=#%s]%s[/color]" % [_couleur_du_verdict.to_html(false), _verdict]
	# ⚠️ LE CENTRAGE SE DEMANDE DANS LE TEXTE : un RichTextLabel n'a pas d'alignement propre, et c'est la même
	# convention que le reste du projet (le BBCode dans les textes plutôt qu'un réglage de nœud).
	resultat.text = "[center]%s[/center]" % corps


## ⭐⭐⭐ LES GESTES DU DUEL (21 déc. 2026, demande de l'auteur : « faire jouer l'animation uniquement l'attaquant (le
## défenseur joue son animation d'esquive si le coup rate) »).
##
## ⭐⭐ L'ATTAQUANT JOUE, LE DÉFENSEUR NON — ET C'EST VOULU : celui qui encaisse ne mime rien ici, c'est le plateau qui
## montre déjà sa touche ou sa chute sur son pion. Ce que la fenêtre ajoute, c'est ce qu'un duel a de plus : un coup
## RATÉ se voit sur celui qui l'esquive.
##
## ⚠️⚠️ L'ESQUIVE EST DONC LA SEULE ANIMATION DU DÉFENSEUR ICI, et elle ne se joue QUE sur un raté : un défenseur qui
## bougerait sur un coup porté mentirait sur ce qu'il vient de prendre.
##
## ⚠️ `dodge`, `hurt` ET `die` SONT DES FAMILLES DE LA RÈGLE (voir `AnimationsDeCreature.FAMILLES`), pas des noms de
## clip : une créature dont la planche n'en a pas garde simplement sa pose de repos, sans que rien ne casse.
##
## ⭐⭐⭐ LE DÉFENSEUR JOUE SA RÉACTION, ET SEULEMENT ELLE (22 déc. 2026, demande de l'auteur : « seul l'attaquant doit
## effectuer son animation d'attaque, le défenseur joue soit hit/dodge/dead avec repli sur idle ») :
##   • `die`  — il vient de tomber, et c'est ce qui vient d'être résolu (`coup["tombe"]`) ;
##   • `dodge`— le coup a raté, et c'est LA seule chose qu'un défenseur a à mimer d'un coup qui ne l'a pas touché ;
##   • `hurt` — il encaisse. ⚠️ « hit » dans ses mots, et c'est la MÊME famille (voir `AnimationsDeCreature.FAMILLES` :
##              `hurt`, `touche`, `blesse`).
## ⚠️⚠️ IL NE JOUE DONC JAMAIS SON ATTAQUE, et c'est tout l'objet de cette correction : les deux combattants mimaient
## le même geste. Le repli sur `idle` n'est pas écrit ici — il vit dans la RÈGLE (voir `AnimationsDeCreature._clip_pour`,
## qui rend le repos avant la première animation), donc il vaut pour toutes les créatures du jeu à la fois.
## ⭐⭐⭐⭐ LE COUP SE JOUE EN DEUX TEMPS, ET L'INSTANT DU COUP LES SÉPARE (22 déc. 2026, demande de l'auteur :
## « j'ai bien vu l'animation d'esquive et de coup raté en effet. Comme ça se joue exactement en même temps c'est un peu
## bancal ») :
##
##   • TOUT DE SUITE — l'ATTAQUANT joue son geste : c'est lui qu'on regarde, et il commence par lever sa hache. ⭐ Il
##     joue sa CRITIQUE quand le coup en est une, et son geste de raté quand il a manqué (voir `_geste_de_l_attaquant`) ;
##   • À L'INSTANT DU COUP — le DÉFENSEUR réagit, l'écran s'éclaire, le verdict s'écrit, la barre de vie tombe, et
##     `le_coup_touche` prévient l'écran, qui raconte alors le coup au journal.
##
## ⚠️⚠️ CET INSTANT N'EST PAS UNE DURÉE FIXE : il vient du geste lui-même (`HeroBattleCard.duree_du_geste_en_cours`),
## donc il suit la planche de la classe et la cadence réglée — un duel ralenti attend son impact plus longtemps, comme
## il faut. Une créature sans série n'attend RIEN : son coup porte tout de suite.
func jouer_les_gestes(touche: bool, tombe: bool = false, critique: bool = false, distance: int = 1,
		en_contre_attaque: bool = false) -> void:
	# ⭐⭐⭐⭐⭐ QUI JOUE CE COUP-LÀ (24 déc. 2026, règle du mode stratégique) : `en_contre_attaque` est LA SEULE chose que
	# la contre-attaque ajoute à un duel — les rôles sont INVERSÉS, donc c'est la vignette du défenseur qui frappe et
	# celle de l'attaquant qui encaisse. ⚠️⚠️ TOUT LE RESTE DE LA FENÊTRE EN DÉCOULE (voir `_vignette_qui_frappe`) :
	# l'écran n'a rien d'autre à transmettre, il connaît le verdict, il sait qui riposte, et il le dit ici.
	_en_contre_attaque = en_contre_attaque
	# ⭐⭐⭐ LA DISTANCE DU COUP EST CE QUI DEMANDE LE GESTE LANCÉ (22 déc. 2026, règle de l'auteur : « exactement dès
	# qu'on est à plus d'une case »). ⚠️⚠️ ELLE EST EN CASES, et c'est l'écran qui la donne : lui seul sait où sont les
	# deux corps (voir GameConstants.CASES_DU_CONTACT, qui dit pourquoi ce n'est PAS la portée de l'arme).
	var a_distance := distance > GameConstants.CASES_DU_CONTACT
	if _vignette_qui_frappe() != null:
		# ⭐⭐⭐ UN COUP RATÉ A SON PROPRE GESTE, DU CÔTÉ DE CELUI QUI FRAPPE (22 déc. 2026, retour de l'auteur : « je ne
		# vois toujours pas d'esquive quand il devrait y en avoir une »).
		#
		# ⚠️⚠️ UNE PLANCHE DE FE DÉCRIT CETTE IMAGE-LÀ EN TOUTES LETTRES (le mode 12 du classeur, extrait sous le nom
		# `attack_missed` : 22 images, la même longueur que l'attaque), et RIEN NE LA JOUAIT : l'attaquant balançait son
		# coup comme s'il avait porté, et le seul témoin du raté était l'esquive d'en face. Or celle-ci n'existe pas
		# toujours — une planche peut n'avoir aucune image d'esquive, et la règle ne joue alors RIEN plutôt qu'un faux
		# geste (voir `AnimationsDeCreature.ETATS_DE_REACTION`). Le geste du raté, lui, ne s'invente pas : il vient de
		# la MÊME planche que l'attaque, et il est donc le seul à pouvoir dire au joueur que le coup n'a pas porté.
		#
		# ⚠️ ET ON LE DEMANDE À LA RÈGLE AVANT DE LE JOUER : une série qui ne connaît pas `attack_missed` (une planche
		# faite à la main, par exemple) reçoit son attaque ordinaire — sans quoi elle serait retombée sur son repos, et
		# un raté aurait fait s'asseoir le combattant.
		var geste := _geste_de_l_attaquant(touche, critique, a_distance)
		_vignette_qui_frappe().jouer_le_geste(geste)
		# ⭐⭐ ET ON MESURE L'INSTANT TOUT DE SUITE, SUR LE GESTE QUI VIENT DE PARTIR (voir `_instant_du_coup`) : c'est
		# la seule occasion de savoir QUEL clip on regarde, puisqu'après c'est le repos qui répondrait.
		# ⚠️⚠️ ET LA PART SE DEMANDE AU GESTE, PAS AU VERDICT DU COUP (voir `PART_DE_L_IMPACT`) : un critique ne porte pas
		# au même endroit de son geste (0,44 contre 0,37), et une planche qui n'a pas de geste critique en joue un autre —
		# c'est la part de CELUI-LÀ qui vaut alors.
		_instant_du_coup = _vignette_qui_frappe().duree_du_geste_en_cours() * _part_de_l_impact(geste)
	_jouer_la_reaction_a_l_instant_du_coup(touche, tombe, critique)


## ⭐⭐⭐ ATTENDRE QUE LE COUP PORTE, SANS RIEN JOUER (22 déc. 2026) : c'est ce que fait l'écran avant d'écrire sa ligne
## au journal, pour que le récit suive l'animation au lieu de la précéder.
##
## ⚠️⚠️ ELLE EXISTE PARCE QUE LA FENÊTRE A DEUX MOMENTS À TENIR, ET QUE L'ÉCRAN DOIT POUVOIR ATTENDRE LE SIEN SANS
## RISQUER D'ATTENDRE LE CLIC : s'abonner à `le_coup_touche` pour écrire la ligne obligerait l'écran des héros à
## attendre deux signaux à la suite, et un joueur qui clique pendant l'animation empêcherait le second d'arriver.
## Ici, l'attente est un simple minuteur : elle aboutit toujours, fenêtre refermée ou non.
##
## ⚠️ ELLE NE RETARDE RIEN QUAND IL N'Y A RIEN À VOIR (aucune série, donc aucun instant) : elle rend la main sans
## suspendre, ce qui laisse les essais qui frappent sans animation rester synchrones.
func attendre_l_instant_du_coup() -> void:
	var attente := instant_de_l_impact()
	if attente > 0.0:
		await get_tree().create_timer(attente).timeout


## ⭐⭐ COMBIEN DE SECONDES SÉPARENT LE DÉBUT DU GESTE DE L'INSTANT OÙ IL TOUCHE — zéro quand il n'y a rien à attendre
## (une image fixe, une planche absente, une créature sans série).
##
## ⚠️ LA PART DU GESTE EST MESURÉE SUR LA PLANCHE FE, et elle vit dans `GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE`
## (la ligne `C1A` de son `.txt`, « Normal hit ») : c'est le seul endroit à corriger pour une autre classe.
## ⚠️ ELLE EST MESURÉE UNE SEULE FOIS PAR COUP (`_instant_du_coup`), au départ du geste : deux mesures pourraient tomber
## sur deux clips différents, et les deux attentes qui s'en servent ne diraient alors plus la même chose.
## ⚠️ C'EST LA SEULE PORTE DE CET INSTANT, et elle est publique pour être mesurable dans un essai.
func instant_de_l_impact() -> float:
	if _instant_du_coup >= 0.0:
		return _instant_du_coup
	if _vignette_qui_frappe() == null:
		return 0.0
	return _vignette_qui_frappe().duree_du_geste_en_cours() * GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE


## ⭐⭐⭐ QUI FRAPPE, QUI ENCAISSE, QUI PERD DES PV, ET OÙ SE LIT SA BARRE (24 déc. 2026, mode stratégique).
##
## ⚠️⚠️ LES QUATRE QUESTIONS SE POSENT DANS LA MÊME PASSE, ET C'EST POUR ÇA QU'ELLES SONT ICI : une contre-attaque
## inversant les rôles, la vignette qui geste n'est plus forcément celle de gauche, la réaction n'est plus forcément à
## droite, et celui qui tombe n'est plus `_defenseur`. Quatre lectures éparpillées auraient fini par en oublier une —
## exactement le genre d'oubli qui fait qu'une contre-attaque fait bouger la barre de vie du mauvais côté.
func _vignette_qui_frappe() -> CarteDeCombat:
	return vignette_defenseur if _en_contre_attaque else vignette_attaquant


## La vignette de celui qui reçoit le coup — l'autre, forcément (voir `_vignette_qui_frappe`).
func _vignette_qui_encaisse() -> CarteDeCombat:
	return vignette_attaquant if _en_contre_attaque else vignette_defenseur


## La fiche de celui qui perd des PV dans cette passe (voir `_montrer_les_reserves_a_jour`).
func _fiche_qui_encaisse() -> FicheEntite:
	return _attaquant if _en_contre_attaque else _defenseur


## La colonne d'infocards de celui qui encaisse — c'est là qu'est sa barre de vie.
func _lignes_qui_encaissent() -> VBoxContainer:
	return lignes_attaquant if _en_contre_attaque else lignes_defenseur


## ⭐⭐⭐ L'ATTENTE DE L'INSTANT, PUIS LA SUITE DU COUP (voir `jouer_les_gestes`).
##
## ⚠️⚠️ ELLE SE LANCE SANS QU'ON L'ATTENDE : `jouer_les_gestes` n'est pas une coroutine, et l'écran reprend donc sa main
## tout de suite — c'est LUI qui attend le clic du joueur, pas le coup. Sans cette séparation, un `await` dans
## `jouer_les_gestes` ferait patienter tout le tour d'un monstre pendant le duel.
func _jouer_la_reaction_a_l_instant_du_coup(touche: bool, tombe: bool, critique: bool = false) -> void:
	var attente := instant_de_l_impact()
	if attente > 0.0:
		await get_tree().create_timer(attente).timeout
	# ⚠️ LA FENÊTRE PEUT AVOIR ÉTÉ FERMÉE PAR LE JOUEUR, OU LE COMBAT ÊTRE FINI : dans ce cas on ne joue plus rien —
	# mais l'instant compte quand même, et c'est `is_instance_valid` qui le dit (une fenêtre refermée vit encore : elle
	# est réutilisée au coup suivant).
	if not is_instance_valid(self):
		return
	jouer_la_reaction_du_defenseur(touche, tombe, critique)


## ⭐⭐⭐ CE QUE LE DÉFENSEUR FAIT À L'INSTANT DU COUP (22 déc. 2026) : sa réaction (`die` / `hurt` / `dodge`), le flash,
## le verdict qui s'écrit, la barre de vie qui tombe, et l'avis donné à l'écran (`le_coup_touche`).
##
## ⚠️⚠️ ELLE EST PUBLIQUE, ET C'EST VOULU : c'est la moitié « impact » du duel, celle que l'écran et les essais doivent
## pouvoir jouer SANS attendre un minuteur (voir `Tests/test_combat_tactical`). `jouer_les_gestes`, elle, ne fait que la
## programmer (voir `_jouer_la_reaction_a_l_instant_du_coup`).
##
## ⚠️ ELLE NE CHOISIT RIEN : chaque geste est demandé à la règle (`jouer_le_geste` → `AnimationsDeCreature`), qui sait
## ce que la planche possède et ce qui remplace quoi — un défenseur sans clip de mort ne tombe pas, il encaisse.
func jouer_la_reaction_du_defenseur(touche: bool, tombe: bool = false, critique: bool = false) -> void:
	# ⚠️ « LE DÉFENSEUR » VEUT DIRE CELUI QUI ENCAISSE (voir `_vignette_qui_encaisse`) : au coup ordinaire c'est la
	# vignette de droite, en contre-attaque c'est celle de gauche — ce nom est celui du RÔLE, pas celui d'un côté.
	# ⭐⭐ ET LE CRITIQUE ARRIVE ICI DEPUIS LE 24 DÉC. 2026 : c'est le seul endroit où l'on sait QUEL coup vient d'être
	# jugé (voir `jouer_les_gestes`), donc le seul qui puisse choisir le flash de l'impact.
	var encaisse := _vignette_qui_encaisse()
	if encaisse != null:
		if tombe:
			# ⭐⭐⭐ ET IL TOMBE AU RALENTI (22 déc. 2026, demande de l'auteur : « sur un die, ralentir animation + flash »).
			# ⚠️⚠️ LE RALENTI SE POSE AVANT LE GESTE, ET C'EST TOUT L'INTÉRÊT : il doit valoir sur le clip que la règle va
			# choisir (`die`, ou rien si la planche ne sait pas mourir) — posé après, il ne s'appliquerait qu'au suivant.
			# ⚠️ ET IL S'AJOUTE À LA CADENCE DU DUEL, il ne la remplace pas : un mort tombe plus lentement qu'un coup normal.
			encaisse.regler_la_vitesse_de_l_image(
				GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL * RALENTI_DE_LA_MORT
			)
			encaisse.jouer_le_geste(&"die")
			_flasher(FLASH_DE_LA_MORT, DUREE_DE_LA_MORT)
		elif touche:
			encaisse.jouer_le_geste(&"hurt")
			# ⭐⭐⭐ TROIS FLASHS, TROIS COUPS QU'ON DISTINGUE SANS LIRE (24 déc. 2026) : blanc pour un coup ordinaire,
			# ambre pour un critique, blanc chaud et plus long pour une mort. Le critique passe AVANT, parce que le
			# geste qui vient d'être joué est le sien (`attack_critical`) : un critique qui tue reste une mort, et
			# c'est la mort qui se voit (voir la branche du dessus).
			_flasher(FLASH_DU_CRITIQUE) if critique else _flasher()
		else:
			encaisse.jouer_le_geste(&"dodge")
		# ⭐⭐⭐⭐⭐ LE DEUIL TOMBE AVEC LE COUP (24 déc. 2026, voir `_remplir_un_cote`) : c'est ICI, et nulle part
		# ailleurs, que le duel montre ce que la fiche est devenue — grise si elle vient de tomber, blanche sinon.
		# ⚠️ ON NE DÉCIDE RIEN : on redemande à la vignette la teinte que la fiche MÉRITE, à l'instant où le coup porte.
		encaisse.differer_le_deuil(false)
		encaisse.rappeler_la_teinte(_fiche_qui_encaisse())
	_ecrire_le_verdict()
	_montrer_les_reserves_a_jour()
	le_coup_touche.emit()


## ⭐⭐ LA BARRE DE VIE DE LA CIBLE TOMBE À L'INSTANT DU COUP (22 déc. 2026, demande de l'auteur : « on synchronise
## également l'affichage du journal et de la barre de vie avec cet instant »).
##
## ⚠️⚠️ ELLE MONTRAIT JUSQU'ICI LA VIE D'AVANT LE COUP (`_pv_avant_la_touche`, photographiée par l'écran juste avant de
## le résoudre) ; on relit maintenant la fiche, et la barre tombe. ⚠️ Elle ne CALCULE rien : les dégâts sont appliqués
## depuis longtemps — c'est l'AFFICHAGE qui attendait le bon moment —, et le texte se demande à la règle (`texte_des_pv`,
## qui sait aussi écrire les PV empruntés).
func _montrer_les_reserves_a_jour() -> void:
	# ⚠️ LE CÔTÉ N'EST PLUS ÉCRIT ICI : en contre-attaque c'est l'AUTRE qui perd des PV, et c'est `_fiche_qui_encaisse`
	# qui le dit — la barre et la fiche vont donc toujours ensemble, quel que soit le sens du coup.
	var encaisse := _fiche_qui_encaisse()
	var lignes := _lignes_qui_encaissent()
	if encaisse == null or lignes == null:
		return
	var barre := lignes.find_child("ReservePV", true, false) as TextureProgressBar
	if barre == null:
		return
	barre.value = encaisse.pv_actuels
	var valeur := barre.get_node_or_null("Valeur") as Label
	if valeur != null:
		valeur.text = CarteDeCombat.texte_des_pv(encaisse)


## ⭐⭐⭐ LE GESTE DE L'ATTAQUANT POUR CE COUP (voir `jouer_les_gestes`) : sa CRITIQUE, son attaque, ou SON COUP RATÉ quand
## le coup n'a pas porté et que sa planche sait le mimer.
##
## ⭐⭐⭐⭐⭐ ET LE CRITIQUE PASSE AVANT TOUT (22 déc. 2026, demande de l'auteur : « Celle-ci il faut qu'on la branche sur un
## coup critique du coup »). Une planche de FE décrit une attaque critique à part entière — le mode 3, où la hache tourne
## longuement avant de descendre, 75 images contre 22 —, elle était extraite depuis le début, et RIEN ne la jouait : un
## coup critique se racontait donc comme un coup ordinaire, alors que les règles le disent (`Issue.CRITIQUE`), que la
## fenêtre annonce fièrement son pourcentage, et que l'instant du coup n'est même pas au même endroit du geste.
##
## ⚠️ PAS DE « CRITIQUE RATÉ » : l'issue critique n'est donnée qu'à un coup qui touche (`est_critique` lit la même issue
## que `a_touche`), donc l'ordre des deux questions n'est jamais ambigu.
##
## ⚠️ LA QUESTION SE POSE À LA VIGNETTE, PAS À LA FICHE : c'est elle qui tient la série que le duel joue. Et c'est la
## règle (`AnimationsDeCreature.nom_de`) qui décide des clips, donc elle seule sait si `attack_critical` existe — au mot
## près. Demander le geste à l'aveugle ferait retomber une planche qui l'ignore sur son REPOS, et un coup critique ferait
## alors s'asseoir le combattant au lieu de le frapper.
##
## ⭐⭐⭐⭐ ET LE GESTE LANCÉ SE DEMANDE À LA DISTANCE (22 déc. 2026, règle de l'auteur : « exactement dès qu'on est à
## plus d'une case »). ⚠️⚠️ ON ESSAIE LES CANDIDATS DANS L'ORDRE, ET LE PREMIER QUE LA PLANCHE SAIT JOUER GAGNE — c'est
## la seule façon de rester juste sur une planche incomplète : un jet qui rate garde ainsi son LANCER (`attack_ranged`,
## comme Fire Emblem, où le projectile part même quand la cible esquive) au lieu de retomber sur un coup de contact dans
## le vide, et une planche sans aucune variante de distance retrouve ses gestes ordinaires.
func _geste_de_l_attaquant(touche: bool, critique: bool = false, a_distance: bool = false) -> StringName:
	var suffixe := SUFFIXE_DE_LA_DISTANCE if a_distance else ""
	var candidats: Array[StringName] = []
	if critique:
		candidats.append(StringName("attack_critical" + suffixe))
	elif not touche:
		candidats.append(StringName("attack_missed" + suffixe))
		if a_distance:
			candidats.append(StringName("attack" + suffixe))
	# ⚠️ LE DERNIER CANDIDAT EST TOUJOURS LE GESTE DE L'ARME (lancé ou non) : c'est lui qui reste quand tout le reste
	# manque, et il existe sur toute planche qui sait frapper.
	candidats.append(StringName("attack" + suffixe))
	var qui := _vignette_qui_frappe()
	for candidat in candidats:
		if qui != null and qui.sait_jouer(candidat):
			return candidat
	return &"attack"


## LA PART DU CLIP QUI PART VRAIMENT : celle que la SÉRIE porte (mesurée sur sa planche par l'outil d'import), à défaut
## sa ligne dans `PART_DE_L_IMPACT`, à défaut celle de l'attaque ordinaire.
##
## ⚠️⚠️ LA MESURE DE LA SÉRIE PASSE AVANT, ET C'EST LE POINT : sans série (une image fixe), ou pour une série qui n'en
## porte pas, rien ne change — le repli garde exactement le comportement d'avant.
## ⚠️ ELLE SE DEMANDE AU GESTE, jamais au verdict : c'est le clip joué qui décide quand il touche (voir la table).
func _part_de_l_impact(geste: StringName) -> float:
	var qui := _vignette_qui_frappe()
	if qui != null:
		var mesuree := AnimationsDeCreature.part_du_coup_mesuree(qui.serie_en_cours(), geste)
		if mesuree > 0.0:
			return mesuree
	return float(PART_DE_L_IMPACT.get(geste, GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE))


## ⭐⭐⭐ LE FLASH DU COUP (22 déc. 2026, demande de l'auteur : « sur un hurt on rajoutera un léger flash de l'écran
## (léger) et sur un die, ralentir animation + flash »).
##
## ⚠️⚠️ IL COUVRE TOUTE LA FENÊTRE, QUI COUVRE ELLE-MÊME L'ÉCRAN (la scène la pose en plein cadre, `anchors_preset`
## 15) : le flash est donc bien celui de l'écran, et pas seulement celui du cadre.
##
## ⚠️ IL SE CRÉE ICI, À LA PREMIÈRE FOIS, ET IL RESTE : refaire un nœud à chaque coup serait du travail pour rien —
## c'est son alpha qu'on relance (voir `FLASH_DU_COUP`).
##
## ⚠️⚠️ IL NE PREND PAS LE CLIC (`MOUSE_FILTER_IGNORE`) : c'est le clic qui referme la fenêtre et qui fait avancer le
## récit, et un flash qui l'avalerait ferait sauter un coup sur deux.
func _flasher(couleur: Color = FLASH_DU_COUP, duree: float = DUREE_DU_FLASH) -> void:
	if _flash == null:
		_flash = ColorRect.new()
		_flash.name = "Flash"
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_flash)
	# ⭐⭐⭐ LA COULEUR SE POSE À CHAQUE FOIS, ET PAS SEULEMENT À LA CRÉATION (24 déc. 2026) : le même nœud sert tous
	# les coups de la partie — un critique après une mort garderait sinon l'ambre de la mort, ou l'inverse. C'est
	# l'appelant qui dit de quel coup il s'agit (voir `jouer_la_reaction_du_defenseur`).
	_flash.color = couleur
	_flash.modulate = Color(1.0, 1.0, 1.0, 1.0)
	var extinction := create_tween()
	extinction.tween_property(_flash, "modulate:a", 0.0, duree)


## Un côté : sa vignette (l'image de combat, SANS ses informations depuis le 22 déc. 2026) puis SA BANDE — son nom, ses
## réserves, ses états en cours et ses chiffres.
##
## ⭐⭐⭐ LA FENÊTRE NE MONTRE QUE LES SPRITES (22 déc. 2026, demande de l'auteur : « dans cette fenêtre ce serait bien
## d'avoir uniquement le sprite et d'afficher les infos ailleurs »). ⚠️⚠️ CE N'EST PAS LA VIGNETTE QU'ON JETTE : c'est
## le seul objet du projet qui sache animer une créature (sa série d'images, sa bascule, son échelle, son geste, sa
## cadence), et on lui demande simplement de CACHER SON HABILLAGE (`cacher_les_infos`). Les informations vivent donc
## dans la bande du bas, avec les chiffres.
##
## ⚠️ RIEN N'EST RECOPIÉ ICI : le texte d'une réserve et le dessin d'un état en cours se DEMANDENT à la vignette
## (`texte_des_pv`, `texte_des_mp`, `remplir_les_pastilles`) — deux écritures d'une même réserve finiraient par dire
## deux choses différentes.
func _remplir_un_cote(vignette: CarteDeCombat, lignes: VBoxContainer, panneau: Dictionary,
		fiche: FicheEntite, est_un_heros: bool, alignement: int, pv_a_montrer: int = -1) -> void:
	var couleur := GameConstants.COULEUR_ETIQUETTE_HEROS if est_un_heros \
		else GameConstants.COULEUR_ETIQUETTE_ENNEMI
	if vignette != null and fiche != null:
		# ⭐⭐⭐⭐⭐ LE DEUIL ATTEND L'IMPACT (24 déc. 2026, défaut signalé par l'auteur : « un personnage qui meurt sur une
		# attaque est grisé dès le DÉBUT de l'action, avant d'avoir reçu le coup fatal »). ⚠️⚠️ LA FICHE EST DÉJÀ MORTE
		# ICI — le plateau a résolu le coup avant d'ouvrir la fenêtre (voir `ActionsDeCombat.resoudre_un_coup`) —, et
		# `actualiser` relit donc son `est_vivant()` : sans cette ligne, le duel annoncerait la chute dès sa première
		# image. ⭐ ELLE EST POSÉE AVANT `actualiser`, ET C'EST L'ORDRE QUI COMPTE : c'est lui qui applique la teinte (voir
		# `HeroBattleCard.rappeler_la_teinte`), et la poser après serait la poser une seconde fois, trop tard.
		vignette.differer_le_deuil()
		vignette.actualiser(fiche, 0, true, 0, false)
		vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# ⭐⭐⭐ CELUI DE GAUCHE REGARDE VERS LA DROITE (22 déc. 2026, retour de l'auteur : « l'animation d'attaque se
		# fait du mauvais côté (et l'idle aussi en fait tout semble inversé) »).
		#
		# ⚠️⚠️ LE DESSIN DE COMBAT REGARDE À GAUCHE, ET C'EST MESURÉ (planche-contact agrandie des images extraites) :
		# la hache part vers la gauche et se tient devant — la convention de Fire Emblem, où l'arme pointe vers
		# l'adversaire —, exactement comme le profil des bandes de MAP, que l'auteur a validé en jeu. Un combattant qui
		# n'est PAS retourné regarde donc à gauche.
		#   • l'ATTAQUANT est à gauche : sans miroir il tourne le dos au défenseur — d'où « l'attaque se fait du mauvais
		#     côté ». C'est LUI qu'on retourne, et il regarde alors vers sa cible ;
		#   • le DÉFENSEUR est à droite : il garde le dessin tel quel, et il regarde vers la gauche, donc vers
		#     l'attaquant.
		# ⚠️⚠️ LA VERSION D'AVANT FAISAIT L'INVERSE (elle retournait celui de droite), et les deux combattants se
		# tournaient alors le DOS — « tout semble inversé », mot pour mot.
		#
		# ⚠️ MAIS ON NE RETOURNE QUE CE QUI REGARDE DE PROFIL (22 déc. 2026, retour de l'auteur : « de nouveau les
		# sprites sont inversés »). Une fiche SANS sprite de combat montre son PORTRAIT (`get_sprite_classique` : le
		# sprite, et le portrait en dernier recours) — et un portrait se donne de FACE, cadré sur le visage : le mettre
		# en miroir ne le fait pas regarder de l'autre côté, ça le rend simplement à l'envers. Le miroir ne vaut donc
		# que pour une image de combat, celle qui a un côté où regarder (une série d'animation, ou un sprite).
		var a_une_image_de_combat := fiche.get_animations_classiques() != null or fiche.sprite != null
		vignette.retourner_l_image(a_une_image_de_combat and alignement == HORIZONTAL_ALIGNMENT_LEFT)
		vignette.teinter_le_nom(couleur)
		# ⚠️ EN DERNIER, ET C'EST L'ORDRE QUI COMPTE : `actualiser` écrit les informations, on les cache juste après.
		# Les repères cachés restent comptés pour la place de l'image (voir `HeroBattleCard.cacher_les_infos`) : le
		# sprite garde donc exactement la taille et la place réglées par l'auteur.
		vignette.cacher_les_infos()
	_remplir_la_bande(lignes, vignette, panneau, fiche, couleur, alignement, pv_a_montrer)


## LA BANDE D'UN CÔTÉ : son nom, ses deux réserves, ses états en cours, puis ses chiffres.
##
## ⚠️ ELLE SE VIDE AVANT DE SE REMPLIR : la fenêtre est RÉUTILISÉE d'un coup à l'autre (voir `_ouvrir_la_fenetre_du_
## coup`), et une bande qui s'ajouterait à elle-même montrerait le duel précédent sous le nouveau.
func _remplir_la_bande(lignes: VBoxContainer, vignette: CarteDeCombat, panneau: Dictionary,
		fiche: FicheEntite, couleur: Color, alignement: int, pv_a_montrer: int = -1) -> void:
	if lignes == null:
		return
	for enfant in lignes.get_children():
		lignes.remove_child(enfant)
		enfant.queue_free()
	if fiche == null:
		return

	# 1. LE NOM, dans la couleur de son camp — la même que celle de l'étiquette de la vignette (voir `_remplir_un_cote`).
	lignes.add_child(_une_ligne(fiche.nom, couleur, alignement))
	# 2. SES RÉSERVES : la barre de vie, puis celle de magie QUAND la créature en a une (une réserve absente ne
	# s'écrit pas « 0/0 » : la ligne n'existe pas, sinon un guerrier aurait l'air de manquer de ce qu'il n'a jamais eu).
	lignes.add_child(_une_reserve(fiche, true, pv_a_montrer))
	var magie := _une_reserve(fiche, false)
	magie.visible = fiche.get_mp_max_totale() > 0
	lignes.add_child(magie)
	# 3. SES ÉTATS EN COURS, dessinés par la vignette (voir son `remplir_les_pastilles`) — ils se lisaient sur l'image,
	# ils se lisent maintenant ici, à côté du nom et des réserves qu'ils modifient.
	var pastilles := HBoxContainer.new()
	pastilles.name = "Pastilles"
	pastilles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pastilles.alignment = BoxContainer.ALIGNMENT_BEGIN if alignement == HORIZONTAL_ALIGNMENT_LEFT \
		else BoxContainer.ALIGNMENT_END
	lignes.add_child(pastilles)
	if vignette != null:
		vignette.remplir_les_pastilles(pastilles, fiche)
	# 4. SES CHIFFRES, dans l'ordre où on les lit (ce qui touche, ce qui critique, ce que ça fait, avec quoi).
	for ligne in _les_lignes_de_chiffres(panneau):
		lignes.add_child(_une_ligne(str(ligne["texte"]), ligne["couleur"] as Color, alignement))


## ⭐⭐ UNE BARRE DE RÉSERVE, AVEC SA VALEUR ÉCRITE DESSUS (22 déc. 2026) : la MÊME composition que les deux barres de la
## vignette — mêmes images, même valeur noire centrée, même arrondi de barre (`nine_patch_stretch`) —, parce que c'est la
## réserve telle que le jeu la montre partout.
##
## ⚠️⚠️ ELLE NE CALCULE RIEN ELLE-MÊME : le TEXTE vient de la règle de la vignette (`CarteDeCombat.texte_des_pv` /
## `texte_des_mp`), et les valeurs des mêmes lectures qu'elle (le maximum, la réserve courante). Écrire ici « %d/%d »
## donnerait une deuxième façon de dire une réserve, et c'est celle-là qui oublierait les PV empruntés.
## ⭐⭐ `pv_a_montrer` MONTRE UNE RÉSERVE D'AVANT LE COUP (22 déc. 2026) : la cible d'un duel affiche la vie qu'elle
## avait avant que la hache descende, et la baisse tombera à l'instant de l'impact (voir `_montrer_les_reserves_a_jour`).
func _une_reserve(fiche: FicheEntite, est_la_vie: bool, pv_a_montrer: int = -1) -> TextureProgressBar:
	var barre := TextureProgressBar.new()
	barre.name = "ReservePV" if est_la_vie else "ReserveMP"
	barre.custom_minimum_size = Vector2(0.0, 20.0)
	barre.size_flags_horizontal = Control.SIZE_FILL
	barre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre.nine_patch_stretch = true
	barre.texture_under = TEXTURE_DE_FOND_DE_BARRE
	barre.texture_progress = TEXTURE_DE_VIE if est_la_vie else TEXTURE_DE_MAGIE
	# ⚠️ UN MAXIMUM JAMAIS NUL : une barre sans maximum n'a plus de sens à dessiner (même garde que la vignette).
	barre.max_value = maxf(1.0, fiche.get_pv_max_totale() if est_la_vie else fiche.get_mp_max_totale())
	barre.value = (fiche.pv_actuels if pv_a_montrer < 0 else pv_a_montrer) if est_la_vie else fiche.mp_actuels

	var valeur := Label.new()
	valeur.name = "Valeur"
	valeur.text = CarteDeCombat.texte_des_pv(fiche, pv_a_montrer) if est_la_vie \
		else CarteDeCombat.texte_des_mp(fiche)
	valeur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	valeur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	valeur.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	valeur.add_theme_color_override("font_color", COULEUR_DE_LA_VALEUR_DE_RESERVE)
	valeur.add_theme_font_size_override("font_size", TAILLE_DE_LA_VALEUR_DE_RESERVE)
	# ⚠️ LE CONTOUR N'EST PAS UN DÉCOR : c'est lui qui rend le chiffre lisible AUSSI sur la partie vide de la barre
	# (voir `COULEUR_DE_LA_VALEUR_DE_RESERVE`) — la même convention que les lignes de chiffres, juste en dessous.
	valeur.add_theme_color_override("font_outline_color", CONTOUR_DE_LA_VALEUR_DE_RESERVE)
	valeur.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)
	barre.add_child(valeur)
	return barre


## LES CHIFFRES D'UN CÔTÉ, dans l'ordre où on les lit : ce qui touche, ce qui critique, ce que ça fait, et avec quoi.
##
## ⚠️ UN SYSTÈME QUI NE DONNE AUCUN POURCENTAGE (le d20, voir `ApercuDuCoup`) n'affiche pas de ligne vide : ses deux
## lignes disparaissent et la fenêtre ne montre que ce qu'elle sait dire.
## ⚠️ LES DÉGÂTS S'ÉCRIVENT EN FOURCHETTE quand les règles en annoncent une (« 4-7 »), et d'un seul chiffre quand les
## deux bornes se rejoignent : le système a une variance, et annoncer un chiffre unique mentirait d'un côté ou de
## l'autre. C'est le même choix que la fiche, qui écrit « 2d8+3 » plutôt qu'un total inventé.
func _les_lignes_de_chiffres(panneau: Dictionary) -> Array:
	var lignes: Array = []
	var toucher := int(panneau.get("toucher", -1))
	var critique := int(panneau.get("critique", -1))
	if toucher >= 0:
		lignes.append({ "texte": "%s %d %%" % [MOT_DE_TOUCHE, toucher], "couleur": COULEUR_D_UN_CHIFFRE })
	if critique >= 0:
		lignes.append({ "texte": "%s %d %%" % [MOT_DE_CRITIQUE, critique], "couleur": COULEUR_D_UN_CHIFFRE })
	var minimum := int(panneau.get("degats_min", 0))
	var maximum := int(panneau.get("degats_max", 0))
	var fourchette := str(minimum) if minimum == maximum else "%d-%d" % [minimum, maximum]
	lignes.append({ "texte": "%s %s" % [MOT_DE_DEGATS, fourchette], "couleur": GameConstants.COULEUR_DEGATS })
	var arme := str(panneau.get("arme", ""))
	if not arme.is_empty():
		lignes.append({ "texte": arme, "couleur": COULEUR_DE_L_ARME })
	return lignes


func _une_ligne(texte: String, couleur: Color, alignement: int) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiquette.horizontal_alignment = alignement as HorizontalAlignment
	etiquette.add_theme_font_size_override("font_size", 22)
	etiquette.add_theme_color_override("font_color", couleur)
	etiquette.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	etiquette.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)
	return etiquette


## ⭐⚠️ LA FENÊTRE PREND LE CLIC, ELLE NE LE LAISSE PAS PASSER : c'est ce qui la referme, et c'est aussi ce qui
## empêche un clic de traverser jusqu'au plateau en dessous — l'écran qui l'ouvre attend d'ailleurs ce signal.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var souris := event as InputEventMouseButton
	if souris != null and souris.pressed and souris.button_index == MOUSE_BUTTON_LEFT:
		fermer()
		return
	if event.is_action_pressed("ui_accept"):
		fermer()
