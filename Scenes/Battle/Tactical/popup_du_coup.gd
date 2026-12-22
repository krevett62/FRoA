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

## ⚠️ LA VIGNETTE SE CHARGE PAR SON CHEMIN, ET C'EST VOULU : elle n'a jamais eu de `class_name` (le projet la prend
## par sa scène), et la fenêtre a besoin de son TYPE pour lui parler. Une constante préchargée le donne sans inscrire
## un nom nouveau au catalogue global du jeu — et sans dépendre d'un balayage de l'éditeur.
const CarteDeCombat := preload("res://Scenes/Hub/hero_battle_card.gd")

@onready var fond: TextureRect = find_child("Fond", true, false)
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

## Les couleurs des lignes de chiffres, par le vocabulaire du journal partagé : les DÉGÂTS prennent la couleur qui
## blesse (voir `GameConstants.COULEUR_DEGATS`), les deux pourcentages se lisent en clair, et le nom de l'arme est
## plus sourd — c'est la ligne qu'on lit en dernier.
const COULEUR_D_UN_CHIFFRE := Color(0.94, 0.95, 1.0)
const COULEUR_DE_L_ARME := Color(0.74, 0.76, 0.84)

## ⭐⭐⭐ LES TROIS IMAGES D'UNE RÉSERVE (22 déc. 2026) : ce sont EXACTEMENT celles de la vignette du jeu (voir
## `herobattlecard.tscn`) — une barre de vie se dessine partout avec ces images-là, et c'est ce qui fait qu'une réserve
## lue dans la fenêtre d'un duel ressemble à celle du bandeau du donjon.
const TEXTURE_DE_FOND_DE_BARRE := preload("res://Assets/Textures/Bars/empty.png")
const TEXTURE_DE_VIE := preload("res://Assets/Textures/Bars/health.png")
const TEXTURE_DE_MAGIE := preload("res://Assets/Textures/Bars/magic.png")
## ⚠️ LA VALEUR SE LIT EN NOIR PAR-DESSUS LA BARRE (le réglage de la vignette) : c'est la seule couleur qui se lise
## aussi bien sur le vert de la vie que sur le bleu de la magie.
const COULEUR_DE_LA_VALEUR_DE_RESERVE := Color(0, 0, 0, 1)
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
##   • `capacite` — le POUVOIR qui frappe, quand c'en est un (aucune = l'attaque de base, l'arme tenue).
func ouvrir(regles: ReglesD100, attaquant: FicheEntite, defenseur: FicheEntite, image: Texture2D,
		attaquant_est_un_heros: bool, defenseur_est_un_heros: bool, capacite: FicheCapacite = null) -> void:
	if fond != null:
		fond.texture = image
	# ⭐⭐⭐ LES DEUX PANNEAUX, PAR LA PORTE UNIQUE DE L'APERÇU : ce sont exactement les nombres que le combat jugera,
	# l'esquive adverse et l'équipement tenu compris (voir ApercuDuCoup).
	var panneaux := ApercuDuCoup.des_deux_cotes(regles, attaquant, defenseur, capacite)
	_remplir_un_cote(vignette_attaquant, lignes_attaquant, panneaux.get("attaquant", {}), attaquant,
		attaquant_est_un_heros, HORIZONTAL_ALIGNMENT_LEFT)
	_remplir_un_cote(vignette_defenseur, lignes_defenseur, panneaux.get("defenseur", {}), defenseur,
		defenseur_est_un_heros, HORIZONTAL_ALIGNMENT_RIGHT)
	# ⭐⭐⭐ DE PRÈS OU DE LOIN (22 déc. 2026, demande de l'auteur) : quand le coup part d'une arme de CORPS À CORPS — sa
	# portée vaut jusqu'à `PORTEE_DU_CORPS_A_CORPS`, c'est-à-dire 1 ou 2 — les deux combattants viennent vers le centre
	# de la fenêtre : l'attaquant vers la droite, le défenseur vers la gauche, et c'est ce que montre un duel au
	# contact. Au-delà, ils restent aux extrémités — le tir se lit alors d'un bout à l'autre du cadre.
	#
	# ⚠️⚠️ LA DÉCISION SE PREND ICI, ET NULLE PART AILLEURS : c'est la fenêtre qui reçoit les deux fiches, donc la seule
	# qui sache avec quoi l'on frappe. L'ÉCRAN, lui, n'a rien à transmettre — il donne déjà l'attaquant.
	# ⚠️ SANS ARME (un pouvoir, une attaque à mains nues), on ne rapproche RIEN : aucune donnée ne dit « de près », et
	# le duel garde sa mise en place d'origine plutôt que d'en inventer une.
	var arme: FicheItem = attaquant.get_arme_equipee()
	var ecart := RESSERREMENT_DU_CORPS_A_CORPS \
		if arme != null and arme.portee <= PORTEE_DU_CORPS_A_CORPS else 0.0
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
		vignette_attaquant.grossir_l_image(GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL)
	if vignette_defenseur != null:
		vignette_defenseur.grossir_l_image(GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL)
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


## REFERMER : elle se cache et le dit. ⚠️ ELLE NE SE LIBÈRE PAS ELLE-MÊME — c'est l'écran qui la garde et qui décide
## s'il la réutilise au coup suivant (ce qu'il fera : une fenêtre par coup, c'est une fenêtre de trop).
func fermer() -> void:
	if not visible:
		return
	visible = false
	ferme.emit()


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
	if resultat == null:
		return
	var corps := texte
	if couleur.a > 0.0:
		corps = "[color=#%s]%s[/color]" % [couleur.to_html(false), texte]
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
func jouer_les_gestes(touche: bool, tombe: bool = false) -> void:
	if vignette_attaquant != null:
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
		vignette_attaquant.jouer_le_geste(_geste_de_l_attaquant(touche))
	if vignette_defenseur == null:
		return
	if tombe:
		# ⭐⭐⭐ ET IL TOMBE AU RALENTI (22 déc. 2026, demande de l'auteur : « sur un die, ralentir animation + flash »).
		# ⚠️⚠️ LE RALENTI SE POSE AVANT LE GESTE, ET C'EST TOUT L'INTÉRÊT : il doit valoir sur le clip que la règle va
		# choisir (`die`, ou rien si la planche ne sait pas mourir) — posé après, il ne s'appliquerait qu'au suivant.
		# ⚠️ ET IL S'AJOUTE À LA CADENCE DU DUEL, il ne la remplace pas : un mort tombe plus lentement qu'un coup normal.
		vignette_defenseur.regler_la_vitesse_de_l_image(
			GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL * RALENTI_DE_LA_MORT
		)
		vignette_defenseur.jouer_le_geste(&"die")
		_flasher()
	elif touche:
		vignette_defenseur.jouer_le_geste(&"hurt")
		_flasher()
	else:
		vignette_defenseur.jouer_le_geste(&"dodge")


## ⭐⭐ LE GESTE DE L'ATTAQUANT POUR CE COUP (voir `jouer_les_gestes`) : son attaque, ou SON COUP RATÉ quand le coup n'a
## pas porté et que sa planche sait le mimer.
##
## ⚠️ LA QUESTION SE POSE À LA VIGNETTE, PAS À LA FICHE : c'est elle qui tient la série que le duel joue. Et c'est la
## règle (`AnimationsDeCreature.nom_de`) qui décide des clips, donc elle seule sait si `attack_missed` existe — au mot
## près. Demander le geste à l'aveugle ferait retomber une planche qui l'ignore sur son REPOS, et un raté ferait alors
## s'asseoir le combattant au lieu de le manquer.
func _geste_de_l_attaquant(touche: bool) -> StringName:
	if vignette_attaquant != null and not touche and vignette_attaquant.sait_jouer(&"attack_missed"):
		return &"attack_missed"
	return &"attack"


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
func _flasher() -> void:
	if _flash == null:
		_flash = ColorRect.new()
		_flash.name = "Flash"
		_flash.color = FLASH_DU_COUP
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_flash)
	_flash.modulate = Color(1.0, 1.0, 1.0, 1.0)
	var extinction := create_tween()
	extinction.tween_property(_flash, "modulate:a", 0.0, DUREE_DU_FLASH)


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
		fiche: FicheEntite, est_un_heros: bool, alignement: int) -> void:
	var couleur := GameConstants.COULEUR_ETIQUETTE_HEROS if est_un_heros \
		else GameConstants.COULEUR_ETIQUETTE_ENNEMI
	if vignette != null and fiche != null:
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
	_remplir_la_bande(lignes, vignette, panneau, fiche, couleur, alignement)


## LA BANDE D'UN CÔTÉ : son nom, ses deux réserves, ses états en cours, puis ses chiffres.
##
## ⚠️ ELLE SE VIDE AVANT DE SE REMPLIR : la fenêtre est RÉUTILISÉE d'un coup à l'autre (voir `_ouvrir_la_fenetre_du_
## coup`), et une bande qui s'ajouterait à elle-même montrerait le duel précédent sous le nouveau.
func _remplir_la_bande(lignes: VBoxContainer, vignette: CarteDeCombat, panneau: Dictionary,
		fiche: FicheEntite, couleur: Color, alignement: int) -> void:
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
	lignes.add_child(_une_reserve(fiche, true))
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
func _une_reserve(fiche: FicheEntite, est_la_vie: bool) -> TextureProgressBar:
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
	barre.value = fiche.pv_actuels if est_la_vie else fiche.mp_actuels

	var valeur := Label.new()
	valeur.name = "Valeur"
	valeur.text = CarteDeCombat.texte_des_pv(fiche) if est_la_vie else CarteDeCombat.texte_des_mp(fiche)
	valeur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	valeur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	valeur.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	valeur.add_theme_color_override("font_color", COULEUR_DE_LA_VALEUR_DE_RESERVE)
	valeur.add_theme_font_size_override("font_size", TAILLE_DE_LA_VALEUR_DE_RESERVE)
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
