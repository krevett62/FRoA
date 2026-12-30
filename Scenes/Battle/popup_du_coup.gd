class_name PopupDuCoup
extends Control

## La fenêtre d'un coup, style « Fire Emblem » : l'attaquant à gauche, le défenseur à droite, le fond du champ de
## bataille derrière eux, et sous chaque nom SA barre de vie (et sa réserve de magie quand il en a une) avec ce
## qu'il a pour toucher. Les bonus/malus d'armes et de magies prendront une ligne de plus sous les chiffres.
##
## ELLE NE CALCULE RIEN : les chiffres viennent d'`ApercuDuCoup` — donc des MÊMES fonctions que le combat — et les
## barres de la vignette partagée (`HeroBattleCard`). Elle ne décide rien non plus : qui est un héros, quel fond se
## pose derrière et QUAND elle s'ouvre appartiennent à l'ÉCRAN, qui le lui passe (voir `ouvrir`).

## Émis quand le joueur referme la fenêtre (un clic, ou un `fermer` demandé par l'écran) : ce que l'écran attend
## pour reprendre son récit.
signal ferme

## Émis à l'instant où le coup porte : la réaction du défenseur, le verdict et la barre de vie tombent juste
## avant, dans `jouer_la_reaction_du_defenseur`, et le journal suit de tout près.
##
## Le journal passe par une attente (`attendre_l_instant_du_coup`) et non par ce signal : l'écran attend AUSSI le
## clic juste après, et un joueur qui clique pendant l'animation rendrait un second `await` impossible. Émis UNE
## fois par coup, même quand le défenseur n'a rien à jouer : c'est un INSTANT, pas une animation.
signal le_coup_touche

## La vignette se charge par son chemin : elle n'a pas de `class_name`, et une constante préchargée donne son TYPE
## sans inscrire un nom nouveau au catalogue global du jeu.
const CarteDeCombat := preload("res://Scenes/Hub/hero_battle_card.gd")

@onready var fond: TextureRect = find_child("Fond", true, false)
## Le cadre de la fenêtre, qui coupe ce qui dépasse (voir `calage_du_fond`) : le fond du décor est plus haut que la
## fenêtre, exprès, pour montrer son sol ENTIER. `clip_contents` est réglé dans la scène, et c'est la moitié du
## réglage : sans lui, le décor déborderait par-dessus le reste de l'écran.
@onready var cadre: Panel = find_child("Cadre", true, false)
@onready var vignette_attaquant: CarteDeCombat = find_child("VignetteAttaquant", true, false)
@onready var vignette_defenseur: CarteDeCombat = find_child("VignetteDefenseur", true, false)
@onready var lignes_attaquant: VBoxContainer = find_child("LignesAttaquant", true, false)
@onready var lignes_defenseur: VBoxContainer = find_child("LignesDefenseur", true, false)
@onready var conseil: Label = find_child("Conseil", true, false)
## Le texte du résultat, entre les deux cartes et dans la bande claire. C'est un RichTextLabel parce que la ligne
## reçue est CELLE DU JOURNAL DE COMBAT, avec son dé et ses couleurs : un `Label` afficherait les balises en clair.
@onready var resultat: RichTextLabel = find_child("Resultat", true, false)

## Le flash du coup (voir `_flasher`) : un `ColorRect` blanc translucide posé sur TOUT l'écran, le temps d'un éclair.
## Créé à la première utilisation, jamais dans la scène, ce qui en fait le DERNIER enfant de la fenêtre : il est donc
## dessiné par-dessus tout ce qu'elle montre.
var _flash: ColorRect = null

## Ce que la fenêtre garde pour l'instant du coup :
##   • `_verdict` — la ligne du coup, telle que le journal l'écrira, POSÉE à l'ouverture (l'écran la compose une
##     seule fois) mais écrite à l'impact (voir `montrer_le_resultat` et `_ecrire_le_verdict`) ;
##   • `_defenseur` — la fiche qui encaisse, gardée pour relire sa vie À L'IMPACT (`_montrer_les_reserves_a_jour`) ;
##   • `_pv_avant_la_touche` — sa vie d'AVANT ce coup, telle que sa bande la montre jusque-là.
var _verdict: String = ""
var _couleur_du_verdict := Color(0, 0, 0, 0)
var _defenseur: FicheEntite = null
## L'autre combattant, retenu parce qu'une contre-attaque INVERSE LES RÔLES : c'est alors LUI qui encaisse, et la
## fenêtre doit pouvoir relire sa barre de vie.
var _attaquant: FicheEntite = null
## Qui frappe dans cette passe : faux pour le coup ordinaire, VRAI le temps de la contre-attaque, où les rôles sont
## inversés. Remis à faux à chaque ouverture (voir `ouvrir`) : un duel resté dans l'état inversé ferait jouer le
## suivant à l'envers.
var _en_contre_attaque: bool = false
var _pv_avant_la_touche: int = -1
## La distance du coup, EN CASES : ce que l'ÉCRAN sait et que la fenêtre ne peut pas deviner, lui seul voyant le
## plateau. C'est elle qui décide si les deux corps se rapprochent (voir `_le_coup_part_de_pres`), par la MÊME règle
## que le geste joué (`jouer_les_gestes`) et la même constante (`GameConstants.CASES_DU_CONTACT`).
## `-1` = « l'écran ne l'a pas dite » : la fenêtre retombe alors sur la portée de l'arme.
var _distance_du_coup: int = -1

## L'instant du coup, mesuré une fois pour toutes au moment où le geste de l'attaquant part, et gardé jusqu'au coup
## suivant (`ouvrir` l'oublie).
##
## `instant_de_l_impact` se demande DEUX fois par coup — pour faire réagir le défenseur, puis par l'écran qui attend
## avant d'écrire son journal —, et entre les deux le CLIP A PU CHANGER (une attaque qui se termine rend la main au
## repos). Mesurer deux fois ferait diverger les deux attentes.
var _instant_du_coup: float = -1.0

## Ce que la fenêtre dit au joueur pour qu'il sache qu'elle attend un geste. Vide : un mot dans la bande du bas
## recouvrait le verdict, et la fenêtre se ferme de toute façon au premier clic. La place et la porte restent : il
## n'y a qu'à écrire un mot ici pour en changer.
const MOT_DE_SORTIE := ""

## Les chiffres sont écrits avec les mots du journal (« Toucher », « Critique », « Dégâts ») : le lecteur lit le
## même coup dans les deux, et il n'y a qu'un vocabulaire à changer.
const MOT_DE_TOUCHE := "POPUP_DU_COUP_MOT_TOUCHER_TEXT"
const MOT_DE_CRITIQUE := "POPUP_DU_COUP_MOT_CRITIQUE_TEXT"
const MOT_DE_DEGATS := "COMMON_DEGATS_TEXT"

## La part de chaque geste où le coup porte : une planche de Fire Emblem DIT l'instant de son coup dans son `.txt`,
## et chaque geste a le sien. La part se lit d'abord dans la SÉRIE ELLE-MÊME (voir
## `AnimationsDeCreature.part_du_coup_mesuree`) : l'outil d'import écrit la mesure dans la ressource de la classe, ce
## qui permet à PLUSIEURS classes de cohabiter — chacune a un clip nommé `attack`, et leurs coups n'y tombent pas au
## même endroit.
##
## La table ci-dessous est le REPLI, pour les séries qui ne disent rien et les planches faites à la main. C'est une
## TABLE et non une condition : la part appartient au CLIP, pas au verdict du coup — une planche sans geste critique
## en joue un autre, et c'est la part de CET AUTRE clip qui vaut. Le DÉFAUT (ni série, ni table) est la part de
## l'attaque ordinaire.
const PART_DE_L_IMPACT: Dictionary = {
	&"attack_critical": GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE_CRITIQUE,
}

## Le suffixe d'un geste LANCÉ : `attack_ranged` pour le lancer, `attack_critical_ranged` pour la critique lancée (le
## mode 6 de la planche FE). C'est la DISTANCE du coup qui le demande (voir `GameConstants.CASES_DU_CONTACT` —
## au-delà d'une case, l'arme est lancée), et l'instant du coup n'est pas au même endroit du geste (voir
## `PART_DE_L_IMPACT`).
##
## Une planche qui ne connaît pas le geste lancé joue ses gestes ordinaires, jamais son repos :
## `_geste_de_l_attaquant` essaie les candidats dans l'ordre, un par un.
const SUFFIXE_DE_LA_DISTANCE: String = "_ranged"

## Les couleurs des lignes de chiffres, par le vocabulaire du journal partagé : les DÉGÂTS prennent la couleur qui
## blesse (voir `GameConstants.COULEUR_DEGATS`), les deux pourcentages se lisent en clair, et le nom de l'arme est
## plus sourd — c'est la ligne qu'on lit en dernier.
const COULEUR_D_UN_CHIFFRE := Color(0.94, 0.95, 1.0)
const COULEUR_DE_L_ARME := Color(0.74, 0.76, 0.84)

## Les trois images d'une réserve : EXACTEMENT celles de la vignette du jeu (voir `herobattlecard.tscn`), pour qu'une
## réserve lue dans la fenêtre d'un duel ressemble à celle du bandeau du donjon.
##
## `barre_vide.png` est `empty.png` (200×40, dont le dessin n'occupe qu'une bande en haut) taillée à 200×20 et
## assombrie vers l'ardoise. Cette constante tient l'invariant : la vignette et la fenêtre montrent la même barre vide.
const TEXTURE_DE_FOND_DE_BARRE := preload("res://Assets/Textures/Bars/barre_vide.png")
const TEXTURE_DE_VIE := preload("res://Assets/Textures/Bars/health.png")
const TEXTURE_DE_MAGIE := preload("res://Assets/Textures/Bars/magic.png")
## La valeur se lit sur la barre ENTIÈRE, pleine comme vide : lettre claire et CONTOUR sombre, la convention du projet
## pour une étiquette posée sur une image (voir `GameConstants.CONTOUR_DES_ETIQUETTES` pour l'épaisseur), la même que
## les lignes de chiffres et les valeurs de la vignette.
const COULEUR_DE_LA_VALEUR_DE_RESERVE := Color(1, 1, 1, 1)
## La couleur du contour, celle de la vignette (elle n'a pas de constante partagée : la scène de la carte la porte).
const CONTOUR_DE_LA_VALEUR_DE_RESERVE := Color(0.05, 0.05, 0.08, 0.95)
const TAILLE_DE_LA_VALEUR_DE_RESERVE := 20


## Combien les deux combattants se rapprochent du centre quand le coup se porte de près : un décalage en PIXELS posé
## sur chaque vignette (l'une vers la droite, l'autre vers la gauche), réglé ici à l'œil. Grossir la valeur rapproche
## les deux corps ; la mettre à zéro remet le duel aux extrémités.
const RESSERREMENT_DU_CORPS_A_CORPS: float = 200.0

## La portée qui sépare les deux façons de se battre : au-delà, le coup part de loin. Se lit sur la donnée du jeu
## (`FicheItem.portee`, « 1 = Mêlée, >1 = Distance »).
const PORTEE_DU_CORPS_A_CORPS: int = 2

## Le flash d'un coup : un blanc très transparent, qui éclaire l'écran d'un coup sans le voiler.
##
## Il sert parce qu'une planche de combat ne contient aucune image de coup subi : les codes `C04` et `C15` des
## dossiers FE sont des ordres au MOTEUR, et un défenseur qui encaisse garde sa pose de repos (voir
## `AnimationsDeCreature.ETATS_DE_REACTION`, qui ne joue rien plutôt qu'un faux geste). Le flash est alors tout ce que
## le joueur voit de l'impact.
const FLASH_DU_COUP := Color(1.0, 1.0, 1.0, 0.18)
## Le temps que ce flash met à s'éteindre : à peine plus qu'un clignement, pour qu'il souligne le coup sans le cacher.
const DUREE_DU_FLASH: float = 0.22
## La mort frappe plus fort que l'ordinaire : un flash un peu plus opaque, un peu plus chaud (le blanc pur se
## confondait avec un coup ordinaire) et un peu plus long à s'éteindre — sans jamais voiler l'image, puisqu'on regarde
## tomber celui qu'on vient d'abattre. Un die est déjà ralenti (voir `RALENTI_DE_LA_MORT`).
const FLASH_DE_LA_MORT := Color(1.0, 0.9, 0.82, 0.3)
## Le temps d'extinction du flash d'une mort : plus long que celui d'un coup, à peine plus court qu'un souffle.
const DUREE_DE_LA_MORT: float = 0.34
## Le critique a le sien, distingué par sa COULEUR et pas seulement par sa force : un ambre chaud, là où un coup
## ordinaire est blanc. Son geste (`attack_critical`) et son dé multiplicateur diffèrent aussi.
const FLASH_DU_CRITIQUE := Color(1.0, 0.78, 0.35, 0.28)
## Ce que vaut le ralenti d'un mort : un FACTEUR, pas une vitesse, appliqué PAR-DESSUS la cadence du duel (voir
## `GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL`) — un mort tombe donc plus lentement qu'un coup normal.
##
## Sans clip de mort il ne se voit pas (voir `AnimationsDeCreature.ETATS_DE_REACTION`) : il porte sur ce que la
## créature JOUE, et une planche qui a son `die` le montre au ralenti.
const RALENTI_DE_LA_MORT: float = 0.45


func _ready() -> void:
	if conseil != null:
		conseil.text = MOT_DE_SORTIE


## Ouvrir la fenêtre sur un coup — la SEULE porte, tout ce dont elle a besoin vient de l'appelant :
##   • `regles` — les règles du combat EN COURS (`ReglesStrategiques` au mode stratégique), d'où viennent les nombres ;
##   • `attaquant`, `defenseur` — les deux fiches, dans l'ordre de l'écran (le premier à gauche) ;
##   • `image` — LE FOND du champ de bataille, choisi par l'écran (voir `CombatTactique._poser_le_decor`) ;
##   • `attaquant_est_un_heros`, `defenseur_est_un_heros` — de quel côté chacun se bat, ce qui donne sa couleur au
##     nom (voir `CombatTactique._est_du_cote_des_heros`) ;
##   • `capacite` — le POUVOIR qui frappe, quand c'en est un (aucune = l'attaque de base, l'arme tenue) ;
##   • `pv_du_defenseur_avant_la_touche` — la vie de la cible TELLE QU'ELLE ÉTAIT AVANT CE COUP, fournie par
##     l'écran : les règles ont DÉJÀ appliqué les dégâts quand la fenêtre s'ouvre (voir
##     `ActionsDeCombat.resoudre_un_coup`), la fiche ne se souvient donc plus de ce qu'elle valait. La bande la montre
##     jusqu'à l'impact, puis relit la fiche. `-1` (défaut) = « montre la vie du moment » ;
##   • `distance` — la distance du coup, EN CASES (voir `_distance_du_coup`). Facultative : `-1` = « pas transmise »,
##     la fenêtre retombe alors sur la portée de l'arme tenue.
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
	# Un coup = un instant : celui du coup d'avant ne vaut plus rien (voir `_instant_du_coup`, que `jouer_les_gestes`
	# mesure sur le geste qui part).
	_instant_du_coup = -1.0
	# La distance du coup arrive avec l'ouverture (voir `_distance_du_coup`) : c'est le seul moment où l'écran la
	# donne, et le duel la demande DEUX FOIS — pour la mise en place (juste en dessous) et pour le geste (voir
	# `jouer_les_gestes`), qui ne doit pas en décider une autre.
	_distance_du_coup = distance
	# Les deux panneaux, par la porte unique de l'aperçu : exactement les nombres que le combat jugera, l'esquive
	# adverse et l'équipement tenu compris (voir ApercuDuCoup).
	var panneaux := ApercuDuCoup.des_deux_cotes(regles, attaquant, defenseur, capacite)
	_remplir_un_cote(vignette_attaquant, lignes_attaquant, panneaux.get("attaquant", {}), attaquant,
		attaquant_est_un_heros, HORIZONTAL_ALIGNMENT_LEFT)
	_remplir_un_cote(vignette_defenseur, lignes_defenseur, panneaux.get("defenseur", {}), defenseur,
		defenseur_est_un_heros, HORIZONTAL_ALIGNMENT_RIGHT, _pv_avant_la_touche)
	# De près ou de loin : quand le coup se porte d'UNE case ou moins, les deux combattants viennent vers le centre de
	# la fenêtre — l'attaquant vers la droite, le défenseur vers la gauche —, c'est ce que montre un duel au contact.
	# Au-delà, ils restent aux extrémités : le tir se lit d'un bout à l'autre du cadre.
	#
	# C'est la même question que celle du geste, tranchée par la même règle (voir `_le_coup_part_de_pres` et
	# `GameConstants.CASES_DU_CONTACT`) : un combattant dont le dessin part en lancer ne peut pas se tenir à toucher
	# son adversaire. Une PORTÉE d'arme n'y répond pas — elle dit jusqu'où l'on atteint, pas d'où l'on frappe.
	var arme: FicheItem = attaquant.get_arme_equipee()
	var ecart := RESSERREMENT_DU_CORPS_A_CORPS if _le_coup_part_de_pres() else 0.0
	if vignette_attaquant != null:
		vignette_attaquant.decaler_l_image(ecart)
	if vignette_defenseur != null:
		vignette_defenseur.decaler_l_image(-ecart)
	# Et on les grossit. La taille ne dépend PAS de la distance : c'est la taille D'UN DUEL, valable pour les deux corps
	# rapprochés comme pour le tireur et sa cible aux deux bouts — seule la MISE EN PLACE change. La valeur vit avec
	# les autres échelles du jeu (`GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`), et se pose à CHAQUE ouverture :
	# la vignette est réutilisée d'un coup à l'autre et ne garde rien de ce qu'on ne lui redemande pas.
	if vignette_attaquant != null:
		vignette_attaquant.regler_la_mise_en_scene(CarteDeCombat.MiseEnScene.DANS_UN_DUEL)
	if vignette_defenseur != null:
		vignette_defenseur.regler_la_mise_en_scene(CarteDeCombat.MiseEnScene.DANS_UN_DUEL)
	# Et on les descend dans leur vignette : c'est le SPRITE qui descend, pas la vignette, qui garde sa place dans sa
	# colonne (elle ne montre de toute façon que son image ici, voir `cacher_les_infos`), donc les nombres de la bande
	# du bas ne bougent pas. La valeur vit dans `GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL` et se pose APRÈS le
	# grossissement, en pixels d'écran, à chaque ouverture.
	if vignette_attaquant != null:
		vignette_attaquant.descendre_l_image(GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL)
	if vignette_defenseur != null:
		vignette_defenseur.descendre_l_image(GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL)
	# Et on règle leur cadence : elle vaut pour les deux, à chaque ouverture, la vignette étant réutilisée d'un duel à
	# l'autre (voir `HeroBattleCard.regler_la_vitesse_de_l_image`, qui repart de la vitesse d'origine avant
	# d'appliquer celle-ci). C'est le RALENTI D'UN MORT qui s'y ajoutera, coup par coup, pas l'inverse.
	if vignette_attaquant != null:
		vignette_attaquant.regler_la_vitesse_de_l_image(GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL)
	if vignette_defenseur != null:
		vignette_defenseur.regler_la_vitesse_de_l_image(GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL)
	visible = true


## Le fond du décor est calé sur le BAS de la fenêtre.
##
## La fenêtre a exactement le rapport du décor (840×560, soit 3,5 fois les 240×160 des décors de combat, voir
## `GameConstants.FORMAT_DES_DECORS_DE_COMBAT`) : le décalage calculé ici vaut ZÉRO, et la règle reste comme GARDE-FOU
## pour un décor d'un autre format ou une fenêtre retouchée.
##
## Elle ne touche ni aux cartes ni à ce qu'elles disent : elle demande au décor de montrer son BAS au lieu de son
## milieu — la coupe se fait AU-DESSUS de la fenêtre, et `Cadre.clip_contents` arrête ce qui dépasse. Le sol reste donc
## ENTIER, ce qui laisse les cartes d'informations rentrer dedans.
##
## La règle est un CALCUL : on lit l'échelle qui fait couvrir la fenêtre par cette image-là, et on laisse dépasser
## au-dessus tout ce que cette échelle demande en plus de la hauteur. On mesure sur le CADRE, jamais sur le nœud du
## fond : celui-ci porte déjà le décalage, et la règle se prendrait les pieds dedans au second appel.
static func calage_du_fond(fenetre: Rect2, image: Texture2D) -> float:
	if image == null:
		return 0.0
	var sienne := image.get_size()
	if sienne.x <= 0.0 or sienne.y <= 0.0 or fenetre.size.x <= 0.0 or fenetre.size.y <= 0.0:
		return 0.0
	var echelle := maxf(fenetre.size.x / sienne.x, fenetre.size.y / sienne.y)
	# Un décor qui couvre déjà la fenêtre par sa hauteur n'est pas touché : le décalage est nul, il se centre comme
	# avant (le cas d'une image très large et courte).
	return -maxf(0.0, sienne.y * echelle - fenetre.size.y)


## Poser le calage sur le fond (voir `calage_du_fond`) : le seul endroit où le décalage s'écrit.
## Le coup se porte-t-il de près ? C'est la question du resserrement des deux corps, tranchée EXACTEMENT comme celle du
## geste joué (voir `jouer_les_gestes`) : une case ou moins, on frappe ; au-delà, on lance (voir
## `GameConstants.CASES_DU_CONTACT`).
##
## Elle lit d'abord la distance que l'écran a donnée : la fenêtre ne voit pas le plateau, et sans cette valeur elle ne
## saurait pas qu'une hachette de PORTÉE 2 vient d'être jetée depuis deux cases.
##
## Sans distance transmise, elle retombe sur la PORTÉE DE L'ARME (`PORTEE_DU_CORPS_A_CORPS`). Sans arme (un pouvoir, une
## attaque à mains nues), on ne rapproche RIEN : aucune donnée ne dit « de près ».
func _le_coup_part_de_pres() -> bool:
	if _distance_du_coup >= 0:
		return _distance_du_coup <= GameConstants.CASES_DU_CONTACT
	var arme: FicheItem = null if _attaquant == null else _attaquant.get_arme_equipee()
	return arme != null and arme.portee <= PORTEE_DU_CORPS_A_CORPS


func _caler_le_fond() -> void:
	if fond == null or cadre == null:
		return
	fond.offset_top = calage_du_fond(cadre.get_rect(), fond.texture)


## Refermer : elle se cache et le dit. Elle ne se libère pas elle-même — c'est l'écran qui la garde et qui la réutilise
## au coup suivant.
func fermer() -> void:
	if not visible:
		return
	# La ligne du coup part avec la fenêtre : elle est RÉUTILISÉE d'un duel à l'autre, et sans cet effacement le verdict
	# du coup d'avant resterait à l'écran dès la suivante ouverte, pendant toute l'approche du nouveau coup.
	_oublier_le_verdict()
	# Et le deuil différé part avec elle (voir `differer_le_deuil`) : rien ne doit rester en attente derrière la fenêtre
	# réutilisée au coup suivant.
	if vignette_attaquant != null:
		vignette_attaquant.differer_le_deuil(false)
	if vignette_defenseur != null:
		vignette_defenseur.differer_le_deuil(false)
	visible = false
	ferme.emit()


## Effacer la ligne du coup (voir `fermer`) : la place reste prête, elle est simplement VIDE.
##
## La chaîne gardée part avec le texte — c'est elle qui attend l'instant du coup —, et la couleur aussi : la garder
## ferait réapparaître l'ancienne ligne si un appelant oubliait d'en poser une nouvelle.
func _oublier_le_verdict() -> void:
	_verdict = ""
	_couleur_du_verdict = Color(0, 0, 0, 0)
	if resultat != null:
		resultat.text = ""


## Le résultat du coup, écrit entre les deux cartes. La fenêtre ne le calcule pas : le plateau résout le coup AVANT de
## l'ouvrir, elle reçoit donc le verdict en même temps que l'aperçu et l'écrit tel quel.
##
## Le texte est celui du journal, MOT POUR MOT : l'écran le compose UNE fois (voir `JournalDeCombat.ligne_attaque`) et
## l'envoie ici et dans le récit. VIDE = la zone reste muette. `couleur` sans alpha = le texte garde les siennes.
func montrer_le_resultat(texte: String, couleur: Color = Color(0, 0, 0, 0)) -> void:
	_verdict = texte
	_couleur_du_verdict = couleur
	# Rien ne s'écrit ici : le verdict paraît à l'INSTANT DU COUP, comme la réaction du défenseur, la barre de vie et
	# le journal (voir `jouer_les_gestes`). L'écran le pose à l'ouverture — le coup est déjà résolu — et la fenêtre le
	# garde jusqu'à ce que la hache descende.
	#
	# SANS GESTE À REGARDER (aucun instant à attendre), il s'écrit tout de suite.
	if instant_de_l_impact() <= 0.0:
		_ecrire_le_verdict()


## LE VERDICT PARAÎT — la seule écriture, appelée à l'instant du coup.
func _ecrire_le_verdict() -> void:
	if resultat == null or _verdict.is_empty():
		return
	var corps := _verdict
	if _couleur_du_verdict.a > 0.0:
		corps = "[color=#%s]%s[/color]" % [_couleur_du_verdict.to_html(false), _verdict]
	# Le centrage se demande DANS LE TEXTE : un RichTextLabel n'a pas d'alignement propre, convention du projet (le
	# BBCode dans les textes plutôt qu'un réglage de nœud).
	resultat.text = "[center]%s[/center]" % corps


## Les gestes du duel.
##
## L'ATTAQUANT JOUE, LE DÉFENSEUR NON : c'est le plateau qui montre déjà la touche ou la chute du défenseur sur son
## pion. L'esquive est donc la seule animation du défenseur ici, et elle ne se joue QUE sur un raté.
##
## `dodge`, `hurt` ET `die` SONT DES FAMILLES DE LA RÈGLE (voir `AnimationsDeCreature.FAMILLES`), pas des noms de
## clip : une planche qui n'en a pas garde sa pose de repos, et le repli sur `idle` vit dans la règle
## (`AnimationsDeCreature._clip_pour`). Le défenseur joue l'une des trois, selon ce qui vient d'être résolu :
##   • `die`   — il vient de tomber (`coup["tombe"]`) ;
##   • `dodge` — le coup a raté ;
##   • `hurt`  — il encaisse (la famille `hurt`, `touche`, `blesse`).
##
## Le coup se joue en deux temps, que l'instant du coup sépare : TOUT DE SUITE l'attaquant joue son geste — sa CRITIQUE
## quand le coup en est une, son geste de raté quand il a manqué (voir `_geste_de_l_attaquant`) —, et À L'INSTANT DU
## COUP le défenseur réagit, l'écran s'éclaire, le verdict s'écrit, la barre de vie tombe et `le_coup_touche` prévient
## l'écran. Cet instant vient du geste lui-même (`HeroBattleCard.duree_du_geste_en_cours`) : il suit la planche de la
## classe et la cadence réglée, et une créature sans série n'attend RIEN.
func jouer_les_gestes(touche: bool, tombe: bool = false, critique: bool = false, distance: int = 1,
		en_contre_attaque: bool = false) -> void:
	# Qui joue ce coup-là : `en_contre_attaque` est la seule chose que la contre-attaque ajoute à un duel — les rôles
	# sont INVERSÉS, la vignette du défenseur frappe et celle de l'attaquant encaisse. Tout le reste de la fenêtre en
	# découle (voir `_vignette_qui_frappe`).
	_en_contre_attaque = en_contre_attaque
	# La distance du coup, EN CASES, est ce qui demande le geste lancé : l'écran seul sait où sont les deux corps (voir
	# GameConstants.CASES_DU_CONTACT, qui dit pourquoi ce n'est PAS la portée de l'arme).
	var a_distance := distance > GameConstants.CASES_DU_CONTACT
	if _vignette_qui_frappe() != null:
		# Un coup raté a son propre geste, du côté de celui qui frappe : une planche de FE décrit cette image-là en
		# toutes lettres (`attack_missed`, le mode 12 du classeur), alors que l'esquive d'en face n'existe pas toujours
		# — la règle ne joue alors RIEN plutôt qu'un faux geste (voir `AnimationsDeCreature.ETATS_DE_REACTION`).
		#
		# On le demande à la règle avant de le jouer : une série qui ne connaît pas `attack_missed` (une planche faite
		# à la main) reçoit son attaque ordinaire, sinon elle retomberait sur son repos.
		var geste := _geste_de_l_attaquant(touche, critique, a_distance)
		_vignette_qui_frappe().jouer_le_geste(geste)
		# On mesure l'instant tout de suite, sur le geste qui vient de partir (voir `_instant_du_coup`) : c'est la seule
		# occasion de savoir QUEL clip on regarde, après c'est le repos qui répondrait.
		# Et la part se demande au GESTE, pas au verdict du coup (voir `PART_DE_L_IMPACT`) : un critique ne porte pas au
		# même endroit de son geste, et une planche sans geste critique en joue un autre.
		_instant_du_coup = _vignette_qui_frappe().duree_du_geste_en_cours() * _part_de_l_impact(geste)
	_jouer_la_reaction_a_l_instant_du_coup(touche, tombe, critique)


## Attendre que le coup porte, sans rien jouer : c'est ce que fait l'écran avant d'écrire sa ligne au journal, pour
## que le récit suive l'animation au lieu de la précéder.
##
## L'attente est un simple minuteur, donc elle aboutit toujours, fenêtre refermée ou non : s'abonner à `le_coup_touche`
## obligerait l'écran à attendre deux signaux à la suite, et un clic du joueur pendant l'animation empêcherait le
## second d'arriver. Elle ne retarde rien quand il n'y a rien à voir (aucune série, donc aucun instant).
func attendre_l_instant_du_coup() -> void:
	var attente := instant_de_l_impact()
	if attente > 0.0:
		await get_tree().create_timer(attente).timeout


## Combien de secondes séparent le début du geste de l'instant où il touche — zéro quand il n'y a rien à attendre (une
## image fixe, une planche absente, une créature sans série).
##
## La part du geste est mesurée sur la planche FE et vit dans `GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE` (la ligne
## `C1A` de son `.txt`, « Normal hit ») : c'est le seul endroit à corriger pour une autre classe. Elle est mesurée une
## seule fois par coup (`_instant_du_coup`) : deux mesures pourraient tomber sur deux clips différents. C'est la seule
## porte de cet instant, publique pour être mesurable.
func instant_de_l_impact() -> float:
	if _instant_du_coup >= 0.0:
		return _instant_du_coup
	if _vignette_qui_frappe() == null:
		return 0.0
	return _vignette_qui_frappe().duree_du_geste_en_cours() * GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE


## Qui frappe, qui encaisse, qui perd des PV, et où se lit sa barre.
##
## Les quatre questions se posent dans la même passe : une contre-attaque inversant les rôles, la vignette qui geste
## n'est plus forcément celle de gauche, la réaction n'est plus forcément à droite, et celui qui tombe n'est plus
## `_defenseur`. Quatre lectures éparpillées finiraient par en oublier une.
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


## L'attente de l'instant, puis la suite du coup (voir `jouer_les_gestes`).
##
## Elle se lance sans qu'on l'attende : `jouer_les_gestes` n'est pas une coroutine et l'écran reprend sa main tout de
## suite — c'est LUI qui attend le clic du joueur, pas le coup. Un `await` dans `jouer_les_gestes` ferait patienter tout
## le tour d'un monstre pendant le duel.
func _jouer_la_reaction_a_l_instant_du_coup(touche: bool, tombe: bool, critique: bool = false) -> void:
	var attente := instant_de_l_impact()
	if attente > 0.0:
		await get_tree().create_timer(attente).timeout
	# La fenêtre peut avoir été fermée par le joueur, ou le combat être fini : on ne joue plus rien, mais l'instant
	# compte quand même. `is_instance_valid` suffit, une fenêtre refermée vit encore (réutilisée au coup suivant).
	if not is_instance_valid(self):
		return
	jouer_la_reaction_du_defenseur(touche, tombe, critique)


## Ce que le défenseur fait à l'instant du coup : sa réaction (`die` / `hurt` / `dodge`), le flash, le verdict qui
## s'écrit, la barre de vie qui tombe, et `le_coup_touche` donné à l'écran.
##
## Elle est publique : c'est la moitié « impact » du duel, que l'écran peut jouer SANS attendre un minuteur ;
## `jouer_les_gestes` ne fait que la programmer. Elle ne choisit rien : chaque geste est demandé à la règle
## (`jouer_le_geste` → `AnimationsDeCreature`), qui sait ce que la planche possède — un défenseur sans clip de mort ne
## tombe pas, il encaisse.
func jouer_la_reaction_du_defenseur(touche: bool, tombe: bool = false, critique: bool = false) -> void:
	# « Le défenseur » veut dire celui qui ENCAISSE (voir `_vignette_qui_encaisse`) : au coup ordinaire la vignette de
	# droite, en contre-attaque celle de gauche — ce nom est celui du RÔLE, pas celui d'un côté. C'est le seul endroit
	# où l'on sait QUEL coup vient d'être jugé, donc le seul qui puisse choisir le flash de l'impact.
	var encaisse := _vignette_qui_encaisse()
	if encaisse != null:
		if tombe:
			# Et il tombe au ralenti. Le ralenti se pose AVANT le geste : il doit valoir sur le clip que la règle va
			# choisir (`die`, ou rien si la planche ne sait pas mourir) — posé après, il ne s'appliquerait qu'au
			# suivant. Il S'AJOUTE à la cadence du duel, il ne la remplace pas.
			encaisse.regler_la_vitesse_de_l_image(
				GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL * RALENTI_DE_LA_MORT
			)
			encaisse.jouer_le_geste(&"die")
			_flasher(FLASH_DE_LA_MORT, DUREE_DE_LA_MORT)
		elif touche:
			encaisse.jouer_le_geste(&"hurt")
			# Trois flashs, trois coups qu'on distingue sans lire : blanc pour un coup ordinaire, ambre pour un
			# critique, blanc chaud et plus long pour une mort. Un critique qui tue reste une mort, et c'est la mort
			# qui se voit (voir la branche du dessus).
			_flasher(FLASH_DU_CRITIQUE) if critique else _flasher()
		else:
			encaisse.jouer_le_geste(&"dodge")
		# Le deuil tombe avec le coup (voir `_remplir_un_cote`) : c'est ici, et nulle part ailleurs, que le duel montre
		# ce que la fiche est devenue — grise si elle vient de tomber, blanche sinon. On ne décide rien : on redemande
		# à la vignette la teinte que la fiche MÉRITE.
		encaisse.differer_le_deuil(false)
		encaisse.rappeler_la_teinte(_fiche_qui_encaisse())
	_ecrire_le_verdict()
	_montrer_les_reserves_a_jour()
	le_coup_touche.emit()


## La barre de vie de la cible tombe à l'instant du coup.
##
## Elle montrait jusqu'ici la vie d'AVANT le coup (`_pv_avant_la_touche`, photographiée par l'écran) ; on relit
## maintenant la fiche. Elle ne CALCULE rien — les dégâts sont appliqués depuis longtemps, c'est l'AFFICHAGE qui
## attendait le bon moment — et le texte se demande à la règle (`texte_des_pv`, qui sait aussi écrire les PV empruntés).
func _montrer_les_reserves_a_jour() -> void:
	# Le côté n'est pas écrit ici : en contre-attaque c'est l'AUTRE qui perd des PV, et `_fiche_qui_encaisse` le dit —
	# la barre et la fiche vont donc toujours ensemble, quel que soit le sens du coup.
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


## Le geste de l'attaquant pour ce coup : sa CRITIQUE, son attaque, ou SON COUP RATÉ quand le coup n'a pas porté et que
## sa planche sait le mimer.
##
## Le critique passe avant tout : une planche de FE décrit une attaque critique à part entière (le mode 3), et l'instant
## du coup n'est pas au même endroit du geste. Pas de « critique raté » : l'issue critique n'est donnée qu'à un coup qui
## touche (`est_critique` lit la même issue que `a_touche`).
##
## La question se pose à la VIGNETTE, pas à la fiche : c'est elle qui tient la série que le duel joue, et la règle
## (`AnimationsDeCreature.nom_de`) seule sait si `attack_critical` existe — au mot près. Demander le geste à l'aveugle
## ferait retomber une planche qui l'ignore sur son REPOS.
##
## Le geste lancé, lui, se demande à la DISTANCE : on essaie les candidats dans l'ordre, et le premier que la planche
## sait jouer gagne — un jet qui rate garde ainsi son LANCER (`attack_ranged`, comme Fire Emblem, où le projectile
## part même quand la cible esquive), et une planche sans variante de distance retrouve ses gestes ordinaires.
func _geste_de_l_attaquant(touche: bool, critique: bool = false, a_distance: bool = false) -> StringName:
	var suffixe := SUFFIXE_DE_LA_DISTANCE if a_distance else ""
	var candidats: Array[StringName] = []
	if critique:
		candidats.append(StringName("attack_critical" + suffixe))
	elif not touche:
		candidats.append(StringName("attack_missed" + suffixe))
		if a_distance:
			candidats.append(StringName("attack" + suffixe))
	# Le dernier candidat est toujours le geste de l'arme (lancé ou non) : il existe sur toute planche qui sait
	# frapper, et c'est lui qui reste quand tout le reste manque.
	candidats.append(StringName("attack" + suffixe))
	var qui := _vignette_qui_frappe()
	for candidat in candidats:
		if qui != null and qui.sait_jouer(candidat):
			return candidat
	return &"attack"


## La part du clip qui part vraiment : celle que la SÉRIE porte (mesurée sur sa planche par l'outil d'import), à défaut
## sa ligne dans `PART_DE_L_IMPACT`, à défaut celle de l'attaque ordinaire.
##
## La mesure de la série passe avant : sans série (une image fixe), le repli garde le comportement d'avant. Elle se
## demande au GESTE, jamais au verdict : c'est le clip joué qui décide quand il touche (voir la table).
func _part_de_l_impact(geste: StringName) -> float:
	var qui := _vignette_qui_frappe()
	if qui != null:
		var mesuree := AnimationsDeCreature.part_du_coup_mesuree(qui.serie_en_cours(), geste)
		if mesuree > 0.0:
			return mesuree
	return float(PART_DE_L_IMPACT.get(geste, GameConstants.INSTANT_DU_COUP_DANS_L_ATTAQUE))


## Le flash du coup. Il couvre toute la fenêtre, qui couvre elle-même l'écran (la scène la pose en plein cadre,
## `anchors_preset` 15) : c'est donc bien le flash de l'écran.
##
## Il se crée ici à la première fois et il reste : c'est son alpha qu'on relance (voir `FLASH_DU_COUP`).
##
## Il ne prend pas le clic (`MOUSE_FILTER_IGNORE`) : c'est le clic qui referme la fenêtre et fait avancer le récit, et
## un flash qui l'avalerait ferait sauter un coup sur deux.
func _flasher(couleur: Color = FLASH_DU_COUP, duree: float = DUREE_DU_FLASH) -> void:
	if _flash == null:
		_flash = ColorRect.new()
		_flash.name = "Flash"
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_flash)
	# La couleur se pose à CHAQUE fois, pas seulement à la création : le même nœud sert tous les coups de la partie, un
	# critique après une mort garderait sinon l'ambre de la mort. C'est l'appelant qui dit de quel coup il s'agit.
	_flash.color = couleur
	_flash.modulate = Color(1.0, 1.0, 1.0, 1.0)
	var extinction := create_tween()
	extinction.tween_property(_flash, "modulate:a", 0.0, duree)


## Un côté : sa vignette (l'image de combat, SANS ses informations) puis SA BANDE — son nom, ses réserves, ses états en
## cours et ses chiffres.
##
## La fenêtre ne montre que les sprites, mais on ne jette pas la vignette : c'est le seul objet du projet qui sache
## animer une créature, et on lui demande simplement de CACHER SON HABILLAGE (`cacher_les_infos`).
##
## Rien n'est recopié ici : le texte d'une réserve et le dessin d'un état en cours se DEMANDENT à la vignette
## (`texte_des_pv`, `texte_des_mp`, `remplir_les_pastilles`) — deux écritures d'une même réserve finiraient par dire
## deux choses différentes.
func _remplir_un_cote(vignette: CarteDeCombat, lignes: VBoxContainer, panneau: Dictionary,
		fiche: FicheEntite, est_un_heros: bool, alignement: int, pv_a_montrer: int = -1) -> void:
	var couleur := GameConstants.COULEUR_ETIQUETTE_HEROS if est_un_heros \
		else GameConstants.COULEUR_ETIQUETTE_ENNEMI
	if vignette != null and fiche != null:
		# Le deuil attend l'impact : la fiche est DÉJÀ MORTE ici — le plateau a résolu le coup avant d'ouvrir la
		# fenêtre (voir `ActionsDeCombat.resoudre_un_coup`) — et `actualiser` relit son `est_vivant()`, ce qui
		# annoncerait la chute dès la première image. Posée AVANT `actualiser`, et c'est l'ordre qui compte : c'est lui
		# qui applique la teinte (voir `HeroBattleCard.rappeler_la_teinte`).
		vignette.differer_le_deuil()
		vignette.actualiser(fiche, 0, true, 0, false)
		vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Celui de gauche regarde vers la droite.
		#
		# Le DESSIN DE COMBAT REGARDE À GAUCHE — convention de Fire Emblem, où l'arme pointe vers l'adversaire : un
		# combattant non retourné regarde donc à gauche.
		#   • l'ATTAQUANT est à gauche : c'est LUI qu'on retourne, sinon il tourne le dos au défenseur ;
		#   • le DÉFENSEUR est à droite : il garde le dessin tel quel, et regarde donc vers l'attaquant.
		#
		# On ne retourne que ce qui regarde de PROFIL : une fiche SANS sprite de combat montre son PORTRAIT
		# (`get_sprite_classique` : le sprite, et le portrait en dernier recours), cadré de face, qu'un miroir rendrait
		# simplement à l'envers. Le miroir ne vaut donc que pour une image de combat (une série d'animation, ou un sprite).
		var a_une_image_de_combat := fiche.get_animations_classiques() != null or fiche.sprite != null
		vignette.retourner_l_image(a_une_image_de_combat and alignement == HORIZONTAL_ALIGNMENT_LEFT)
		vignette.teinter_le_nom(couleur)
		# En dernier, et c'est l'ordre qui compte : `actualiser` écrit les informations, on les cache juste après. Les
		# repères cachés restent comptés pour la place de l'image (voir `HeroBattleCard.cacher_les_infos`) : le sprite
		# garde sa taille et sa place.
		vignette.cacher_les_infos()
	_remplir_la_bande(lignes, vignette, panneau, fiche, couleur, alignement, pv_a_montrer)


## La bande d'un côté : son nom, ses deux réserves, ses états en cours, puis ses chiffres.
##
## Elle se vide avant de se remplir : la fenêtre est RÉUTILISÉE d'un coup à l'autre, et une bande qui s'ajouterait à
## elle-même montrerait le duel précédent sous le nouveau.
func _remplir_la_bande(lignes: VBoxContainer, vignette: CarteDeCombat, panneau: Dictionary,
		fiche: FicheEntite, couleur: Color, alignement: int, pv_a_montrer: int = -1) -> void:
	if lignes == null:
		return
	for enfant in lignes.get_children():
		lignes.remove_child(enfant)
		enfant.queue_free()
	if fiche == null:
		return

	# 1. LE NOM, dans la couleur de son camp — la même que celle de l'étiquette de la vignette.
	lignes.add_child(_une_ligne(fiche.nom, couleur, alignement))
	# 2. SES RÉSERVES : la barre de vie, puis celle de magie QUAND la créature en a une (une réserve absente ne
	# s'écrit pas « 0/0 » : la ligne n'existe pas).
	lignes.add_child(_une_reserve(fiche, true, pv_a_montrer))
	var magie := _une_reserve(fiche, false)
	magie.visible = fiche.get_mp_max_totale() > 0
	lignes.add_child(magie)
	# 3. SES ÉTATS EN COURS, dessinés par la vignette (`remplir_les_pastilles`), à côté du nom et des réserves qu'ils
	# modifient.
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


## Une barre de réserve, avec sa valeur écrite dessus : la MÊME composition que les deux barres de la vignette — mêmes
## images, même valeur centrée, même arrondi de barre (`nine_patch_stretch`).
##
## Elle ne calcule rien elle-même : le TEXTE vient de la règle de la vignette (`CarteDeCombat.texte_des_pv` /
## `texte_des_mp`), écrire ici « %d/%d » oublierait les PV empruntés. `pv_a_montrer` montre une réserve D'AVANT LE COUP :
## la cible affiche la vie qu'elle avait avant que la hache descende, et la baisse tombe à l'impact (voir
## `_montrer_les_reserves_a_jour`).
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
	# Un maximum jamais nul : une barre sans maximum n'a plus de sens à dessiner (même garde que la vignette).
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
	# Le contour n'est pas un décor : c'est lui qui rend le chiffre lisible AUSSI sur la partie vide de la barre (voir
	# `COULEUR_DE_LA_VALEUR_DE_RESERVE`), comme les lignes de chiffres.
	valeur.add_theme_color_override("font_outline_color", CONTOUR_DE_LA_VALEUR_DE_RESERVE)
	valeur.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)
	barre.add_child(valeur)
	return barre


## Les chiffres d'un côté, dans l'ordre où on les lit : ce qui touche, ce qui critique, ce que ça fait, et avec quoi.
##
## Un système qui ne donne aucun pourcentage (le d20, voir `ApercuDuCoup`) n'affiche pas de ligne vide. Les dégâts
## s'écrivent en FOURCHETTE quand les règles en annoncent une (« 4-7 »), et d'un seul chiffre quand les deux bornes se
## rejoignent — comme la fiche écrit « 2d8+3 » plutôt qu'un total inventé.
func _les_lignes_de_chiffres(panneau: Dictionary) -> Array:
	var lignes: Array = []
	var toucher := int(panneau.get("toucher", -1))
	var critique := int(panneau.get("critique", -1))
	if toucher >= 0:
		lignes.append({ "texte": "%s %d %%" % [Traduction.texte(MOT_DE_TOUCHE), toucher], "couleur": COULEUR_D_UN_CHIFFRE })
	if critique >= 0:
		lignes.append({ "texte": "%s %d %%" % [Traduction.texte(MOT_DE_CRITIQUE), critique], "couleur": COULEUR_D_UN_CHIFFRE })
	var minimum := int(panneau.get("degats_min", 0))
	var maximum := int(panneau.get("degats_max", 0))
	var fourchette := str(minimum) if minimum == maximum else "%d-%d" % [minimum, maximum]
	lignes.append({ "texte": "%s %s" % [Traduction.texte(MOT_DE_DEGATS), fourchette], "couleur": GameConstants.COULEUR_DEGATS })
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


## La fenêtre prend le clic, elle ne le laisse pas passer : c'est ce qui la referme, et ce qui empêche un clic de
## traverser jusqu'au plateau en dessous — l'écran qui l'ouvre attend d'ailleurs ce signal.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var souris := event as InputEventMouseButton
	if souris != null and souris.pressed and souris.button_index == MOUSE_BUTTON_LEFT:
		fermer()
		return
	if event.is_action_pressed("ui_accept"):
		fermer()
