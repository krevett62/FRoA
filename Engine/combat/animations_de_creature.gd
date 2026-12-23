class_name AnimationsDeCreature
extends RefCounted

## ⭐⭐⭐ QUELLE ANIMATION JOUER POUR UNE CRÉATURE (17 déc. 2026, demande de l'auteur : « je pensais que ça avait
## été branché quand les animations (le champ) avait été créé… » — le champ existait depuis le 16, rien ne le
## lisait).
##
## Ce fichier est la RÈGLE, et rien d'autre : il ne connaît aucun écran, ne crée aucun nœud, ne mesure aucun
## rectangle. Les deux écrans — le plateau (`combat_tactical.gd`) et le combat classique (`combat.gd`) — lui
## demandent seulement DEUX choses : quelle série appartient à cette créature ici, et quel CLIP jouer pour un état.
## C'est ce qui fait qu'une créature s'anime de la même façon des deux côtés, au lieu de deux ressemblances.
##
## ⚠️⚠️ LES DEUX SÉRIES NE SE REMPLACENT PAS (`serie_de`) : celle du plateau est vue de dessus, celle de l'écran
## classique de profil — jouer l'une sur l'autre serait un mensonge, exactement comme pour les sprites. Contrairement
## aux sprites, il n'y a donc AUCUN repli d'une série vers l'autre : une créature qui n'a que sa série tactique
## reste immobile en combat classique, et inversement.

## ==============================================================================
## LES FAMILLES D'ÉTATS : un nom anglais, ses synonymes français, et les variantes libres
## ==============================================================================

## ⭐⭐ LES ÉTATS SE CHERCHENT PAR LEUR NOM, avec tolérance (la règle écrite sur `FicheEntite.animations_tactiques`,
## et c'est ici qu'elle vit désormais). Chaque famille accepte les synonymes français de l'auteur :
##   • `idle` — se tenir là : `idle` / `repos` / `default`  ⚠️⚠️ `default` EST LE REPOS DES PLANCHES FE, et c'est LA
##     correction du défaut signalé quatre fois par l'auteur (« les deux personnages jouent une animation d'attaque ») :
##     sans ce mot, la règle retombait sur `attack`, et un combattant au repos lançait donc un coup.
##     ⚠️⚠️ MESURÉ LE 22 DÉC. 2026 sur la série extraite du Warrior (celle que le catalogue porte aujourd'hui) :
##     `idle`, `attack`, `attack_missed`, `attack_critical`, `dodge` — le repos y est `idle`, et `default` ne sert plus
##     qu'aux planches qui l'emploient encore, dont la planche faite main de l'auteur à l'époque.
##   • `walk` — avancer : `walk` / `marche`
##   • `attack` — frapper : `attack` / `attaque`
##   • `hurt` — encaisser : `hurt` / `touche` / `blesse`
##   • `dodge` — esquiver : `dodge` / `esquive` / `evite`
##   • `cast` — lancer un pouvoir : `cast` / `incantation` / `sort`
##   • `die` — tomber : `die` / `mort` / `dead`
##
## ⭐⭐⭐ `dodge` EST NÉE LE 21 DÉC. 2026, d'une demande de l'auteur sur la fenêtre d'un duel : « le défenseur joue son
## animation d'esquive si le coup rate ». ⚠️ IL MANQUAIT UNE FAMILLE, PAS UN BRANCHEMENT : un écran qui aurait joué
## `hurt` sur un coup raté aurait montré une créature qui encaisse ce qu'elle vient d'éviter. Une créature dont la
## planche n'a pas d'esquive ne joue simplement RIEN dans cette famille — c'est le comportement voulu (voir `serie_de`
## et l'absence de repli entre les séries), et non un trou à combler par un clip de fortune.
##
## ⚠️ LE PREMIER SYNONYME EST LE NOM DE BASE, celui qui passe avant tout : un clip nommé exactement `hurt` gagne
## sur `blesse`, et `idle` sur `repos`.
##
## ⭐⭐ ET L'ÉTAT SE DIT DANS LES DEUX LANGUES : demander `walk` ou `marche` cherche la MÊME famille (`_souhaits_de`),
## comme `idle` et `repos`. L'auteur écrit en français ; l'écran, lui, passe les noms anglais.
const FAMILLES: Dictionary = {
	# ⭐⭐⭐⭐⭐ `default` EST LE REPOS DES PLANCHES FE (22 déc. 2026). C'est LA correction du défaut que l'auteur a
	# signalé quatre fois (« les deux personnages jouent une animation d'attaque ») : sans ce mot, la règle retombait sur
	# la PREMIÈRE animation de la série, c'est-à-dire `attack`, et les deux combattants attaquaient donc au repos.
	# ⚠️⚠️ MESURÉ LE 22 DÉC. 2026 : la série extraite du Warrior porte ["attack", "attack_critical", "attack_missed",
	# "dodge", "idle"] — plus de `default`, plus de `critique`, plus de `hurt`. Une planche qui emploie encore `default`
	# comme repos reste servie par cette famille ; c'est le cas de la planche faite main de l'auteur.
	&"idle": [&"idle", &"repos", &"default"],
	&"walk": [&"walk", &"marche"],
	&"attack": [&"attack", &"attaque"],
	&"hurt": [&"hurt", &"touche", &"blesse"],
	&"dodge": [&"dodge", &"esquive", &"evite"],
	&"cast": [&"cast", &"incantation", &"sort"],
	&"die": [&"die", &"mort", &"dead"],
}

## L'ÉTAT OÙ UNE CRÉATURE REVIENT D'ELLE-MÊME : ce que les deux écrans rejouent quand un geste est terminé.
const REPOS: StringName = &"idle"

## ⭐⭐⭐ LES QUATRE DIRECTIONS DE LA MARCHE (21 déc. 2026, légende de l'auteur pour sa colonne MAP : « ligne 2 =
## déplacement vers la droite (en mode flip H : vers la gauche), ligne 3 = vers le haut, ligne 4 = vers le bas »).
##
## ⚠️⚠️ UNE DIRECTION N'EST PAS UNE VARIANTE, ET C'EST TOUT L'INTÉRÊT DE CE BLOC : la règle tire les variantes AU
## HASARD (`attack1`, `attack2`…), ce qui est excellent pour des coups différents — mais une créature qui monte doit
## montrer son dos, pas tirer à la courte paille entre le haut et le bas. La direction se DEMANDE donc, et elle passe
## AVANT le nom de base : `walk_haut` gagne sur `walk`.
##
## ⭐ `GAUCHE` N'EST PAS DESSINÉE DANS UNE PLANCHE FE : c'est `DROITE` MIROIR (voir `orienter`), et c'est la règle
## qui le dit — pas chaque écran pour soi.
enum Direction { AUCUNE, DROITE, GAUCHE, HAUT, BAS }

## LE MOT DE CHAQUE DIRECTION DANS UN NOM DE CLIP : `walk_droite`, `marche_haut`… ⭐ Les DEUX LANGUES sont acceptées,
## comme partout dans ce fichier (voir `FAMILLES`) : l'auteur écrit en français, l'écran demande en anglais.
const MOTS_DE_DIRECTION: Dictionary = {
	Direction.DROITE: [&"droite", &"right"],
	Direction.HAUT: [&"haut", &"up"],
	Direction.BAS: [&"bas", &"down"],
}

## LES ÉTATS QUI RETOMBENT AU REPOS une fois leur clip fini — un coup porté, un coup encaissé, un sort lancé : la
## créature ne reste pas figée dans sa posture. ⭐ `die` n'en est PAS (un mort reste tombé), et `walk` non plus (c'est
## la fin du trajet qui le ramène au repos, pas la fin du clip).
const ETATS_PASSAGERS: Array[StringName] = [&"attack", &"hurt", &"dodge", &"cast"]

## ⭐⭐⭐⭐⭐ LES ÉTATS DE RÉACTION : CEUX QU'ON N'INVENTE JAMAIS (22 déc. 2026, le défaut signalé QUATRE fois par
## l'auteur : « les deux personnages jouent une animation d'attaque, ce n'est pas normal »).
##
## ⚠️⚠️ UNE RÉACTION QU'UNE PLANCHE NE SAIT PAS JOUER NE SE REMPLACE PAS PAR UNE AUTRE ANIMATION : elle ne se joue
## pas du tout, et la créature garde la pose où elle est. La dernière marche de la règle — « la première animation de
## la série », que l'auteur a demandée pour qu'une créature à un seul clip s'anime quand même — est bonne pour un
## GESTE ACTIF (frapper, incanter, marcher) et fausse pour une réaction : elle donnait un coup pour une esquive et
## pour une mort. C'est mesuré, pas supposé (voir le Warrior du catalogue).
const ETATS_DE_REACTION: Array[StringName] = [&"hurt", &"dodge", &"die"]


## ==============================================================================
## CE QUE LA CRÉATURE APPORTE, ET OÙ
## ==============================================================================

## LA SÉRIE DE CETTE CRÉATURE POUR CET ÉCRAN-CI. `tactique` = vrai pour le plateau (vue de dessus), faux pour
## l'écran classique (vue de profil). Rend null quand la créature n'en a pas — et l'écran dessine alors une image
## fixe, comme avant.
##
## ⭐⭐⭐⭐ ELLE PASSE PAR LA FICHE, ET PAR LA RÈGLE DE L'ARME TENUE (22 déc. 2026, demande de l'auteur : lire « l'objet
## équipé en main_D », et faire suivre le sprite de la carte « quand on utilise le menu équipement et qu'on change
## d'arme »). C'est `FicheEntite.serie_pour_l_arme` qui décide : la série de la CATÉGORIE de l'arme en main droite si la
## fiche en déclare une, la série ordinaire de l'écran sinon.
##
## ⚠️⚠️ ET TOUT LE MONDE PASSE PAR ICI : la création d'un pion, son rafraîchissement après un changement d'arme, et la
## fenêtre d'un duel. Deux chemins séparés finiraient par montrer deux choses différentes pour la même créature, et le
## défaut ne se verrait qu'après un changement d'arme — donc presque jamais en essai.
static func serie_de(fiche: FicheEntite, tactique: bool) -> SpriteFrames:
	if fiche == null:
		return null
	return fiche.serie_pour_l_arme(tactique)


## ⭐⭐ L'IMAGE QU'UN NŒUD MONTRE EN CE MOMENT, qu'il soit animé ou non : c'est elle qui donne la taille à laquelle
## poser un sprite (les deux écrans ajustent leur échelle dessus). Rend null quand il n'y a rien à montrer.
##
## ⚠️ Pour un `AnimatedSprite2D`, c'est la texture de la PREMIÈRE IMAGE DU CLIP EN COURS : deux clips d'une même
## série n'ont pas forcément la même taille, et c'est donc à chaque changement d'état que l'échelle se recalcule.
static func image_courante(sprite: Node2D) -> Texture2D:
	if sprite == null:
		return null
	if sprite is AnimatedSprite2D:
		var anime := sprite as AnimatedSprite2D
		if anime.sprite_frames == null or anime.animation == &"":
			return null
		if not anime.sprite_frames.has_animation(anime.animation):
			return null
		return anime.sprite_frames.get_frame_texture(anime.animation, 0)
	if sprite is Sprite2D:
		return (sprite as Sprite2D).texture
	return null


## ==============================================================================
## OÙ LE COUP TOMBE DANS UN GESTE
## ==============================================================================

## LA CLÉ SOUS LAQUELLE CETTE MESURE VOYAGE DANS UNE SÉRIE (métadonnée de la ressource). ⚠️ L'outil d'import l'écrit,
## les deux lignes ci-dessous la lisent : une seule écriture pour tout le jeu.
const CLE_DE_LA_PART: String = "part_du_coup"


## ⭐⭐⭐⭐⭐ LA PART DU GESTE OÙ LE COUP PORTE, QUAND LA SÉRIE LA PORTE (22 déc. 2026).
##
## Une planche de Fire Emblem DIT où son coup tombe : dans son `.txt`, une ligne de commande s'appelle « Normal hit »
## (la `C1A`) ou « Critical hit », et sa position dans le geste EST l'instant du coup.
##
## ⚠️⚠️ CETTE PART APPARTIENT À LA CLASSE, PAS AU NOM DU CLIP : deux classes ont chacune un clip nommé `attack`, et leurs
## coups n'y tombent pas au même endroit (mesuré sur le Warrior : 0,368 en mêlée, 0,439 sur sa critique, 0,758 sur sa
## critique LANCÉE — trois valeurs pour une seule planche). Une table rangée par nom de clip ne pouvait donc servir
## qu'UNE classe.
##
## ⚠️⚠️ ELLE EST ÉCRITE DANS LA SÉRIE ELLE-MÊME PAR L'OUTIL D'IMPORT (`Outils/animations_fe_vers_series.gd`), qui lit ce
## `.txt` de toute façon : c'est une MESURE, pas une saisie, et une classe de plus ne demande donc aucune retouche au
## jeu.
##
## Rend 0.0 quand la série ne dit rien (une planche faite à la main, une série extraite avant cette mesure) : l'appelant
## garde alors sa propre valeur (voir `PopupDuCoup.PART_DE_L_IMPACT`).
## ⚠️ UNE PART NULLE EST UNE ABSENCE, PAS UNE MESURE : le geste n'a pas de coup (un raté, une garde, une esquive), et
## l'appelant doit pouvoir le distinguer d'un zéro qu'on lui imposerait.
static func part_du_coup_mesuree(serie: SpriteFrames, clip: StringName) -> float:
	if serie == null:
		return 0.0
	# ⚠️⚠️ `has_meta` AVANT `get_meta`, ET PAS UN DÉFAUT : `get_meta(clé, null)` ÉCRIT UNE ERREUR dans le journal quand la
	# clé manque (mesuré), et c'est justement le cas de toutes les séries extraites avant cette mesure — le jeu crierait
	# donc à chaque coup porté, pour rien.
	if not serie.has_meta(CLE_DE_LA_PART):
		return 0.0
	var parties: Variant = serie.get_meta(CLE_DE_LA_PART)
	if not (parties is Dictionary):
		return 0.0
	var table: Dictionary = parties
	if not table.has(clip):
		return 0.0
	var part := float(table[clip])
	return part if part > 0.0 else 0.0


## ==============================================================================
## OÙ SE TIENT LE CORPS DANS SA FENÊTRE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE DÉCALAGE DU CORPS DANS SA FENÊTRE, en pixels d'image (22 déc. 2026, défaut signalé par l'auteur :
## « petit problème avec le chevalier, le sprite en combat se retrouve beaucoup trop près de l'adversaire »).
##
## ⚠️⚠️ POURQUOI CE DÉCALAGE EXISTE, ET C'EST MESURÉ : une planche de combat FE est une fenêtre qui contient TOUT le
## champ d'action de l'arme. Celle du chevalier à la lance fait 267 px de large pour un corps qui en fait 25 — donc
## CENTRER L'IMAGE dans une vignette ne pose pas le PERSONNAGE au centre. Mesuré sur sa planche : son corps est à 44 px
## du centre de sa fenêtre (et 65 px pour sa hache, dans l'autre sens, tandis que l'épée le met 27 px de l'autre côté),
## soit 140 px à l'écran dans le duel (×3,2) : le chevalier partait donc collé à son adversaire.
##
## ⭐⭐ CE QU'ON MESURE, ET POURQUOI CE N'EST PAS LA BOÎTE DES PIXELS : le CORPS est la partie HAUTE de la figure, et une
## arme tenue est fine — mesuré sur la planche du chevalier à la lance, ses 70 px de large ne font que 3 à 9 px de haut
## là où son corps en fait 43. On garde donc les colonnes dont la plus haute suite de pixels opaques atteint la moitié de
## la plus haute (voir `PART_DU_CORPS`). ⚠️ La simple BOÎTE des pixels opaques ne suffirait pas : elle contient la lame,
## qui est large, et son centre tombe déjà à 8 px du centre du corps (mesuré).
##
## ⚠️⚠️ LA MESURE EST FAITE UNE FOIS PAR IMAGE DE REPOS, ET RETENUE : les images d'un même geste n'ont pas la même boîte
## (l'arme balaie tout le cadre), et mesurer l'image en cours ferait GLISSER le personnage pendant qu'il frappe. La clé
## du carnet est l'image elle-même — deux combattants qui jouent la même planche partagent donc la même mesure.
##
## Rend 0.0 pour tout ce qui n'est pas mesurable (une image sans pixel, une série sans image) : l'appelant ne bouge rien.
static func decalage_du_corps(sprite: Node2D) -> float:
	return _mesure_du_corps(sprite).x


## ⭐⭐⭐⭐⭐ LA LIGNE DES PIEDS, EN PIXELS D'IMAGE (22 déc. 2026, retour de l'auteur : « il faut que tu alignes les pieds,
## pas le centre de la frame. Tous les sprites sont "posés" sur le même "sol" plat donc ce sont les pieds qui doivent être
## alignés »).
##
## ⚠️⚠️ ET C'EST LA BONNE MESURE, LÀ OÙ LE CENTRE DE LA SILHOUETTE ÉTAIT FAUSSE : tous les combattants se tiennent DEBOUT
## sur un sol plat, donc ce qui doit tomber au même endroit d'une classe à l'autre n'est pas le milieu de leur corps mais
## le BAS de leurs pieds. Centrer les corps laissait deux figures de tailles différentes posées à des hauteurs
## différentes — ce que l'auteur a vu tout de suite sur une capture (« personne n'est sur la même ligne »).
##
## ⚠️ ELLE SE LIT SUR LES COLONNES DU CORPS, comme la largeur (voir `PART_DU_CORPS`), JAMAIS sur toute la boîte : une
## arme tenue descend parfois plus bas que les pieds — mesuré sur la planche du chevalier, sa lance est large de 70 px
## pour 3 à 9 px de haut et son fer traîne sous le sol. Elle donnerait alors un sol trop bas, différent pour chaque arme.
##
## ⚠️ LE SENS EST CELUI DE L'ÉCRAN, comme pour la largeur : POSITIF veut dire « les pieds sont AU-DESSUS du centre », donc
## « descendre l'image pour les poser » — et la vignette ajoute la valeur telle quelle, multipliée par son échelle.
## ⚠️ AUCUN CHANGEMENT DE SIGNE QUAND L'IMAGE EST RETOURNÉE : un miroir horizontal ne touche pas aux hauteurs.
static func decalage_vertical_des_pieds(sprite: Node2D) -> float:
	return _mesure_du_corps(sprite).y


## LA MESURE D'UN COMBATTANT, POUR LES DEUX AXES EN UNE FOIS — faite une seule fois par image de repos, et retenue (voir
## `_corps_connus`) : deux combattants qui jouent la même planche partagent donc la même mesure.
static func _mesure_du_corps(sprite: Node2D) -> Vector2:
	if sprite == null:
		return Vector2.ZERO
	var image := _image_de_repos(sprite)
	if image == null:
		return Vector2.ZERO
	var cle := image.get_instance_id()
	# ⚠️⚠️ LA LIGNE DONNÉE SE REPOSE SUR LES DEUX CHEMINS, carnet ou pas (23 déc. 2026, pris par l'essai
	# `test_la_ligne_de_sol_dune_serie_est_honoree`) : le carnet garde la mesure AUTOMATIQUE du dessin, et une première
	# version la rendait telle quelle — donc la vignette honorait la donnée au premier calcul, puis toute relecture
	# (l'affichage, un essai, un autre combattant jouant la même planche) retombait sur l'ancienne valeur sans rien dire.
	if _corps_connus.has(cle):
		return _avec_la_ligne_donnee(sprite, image, _corps_connus[cle])
	var mesure := _mesurer_le_corps(image)
	_corps_connus[cle] = mesure
	return _avec_la_ligne_donnee(sprite, image, mesure)


## ⭐⭐⭐⭐⭐ LA LIGNE DES PIEDS PEUT ÊTRE *DONNÉE* PAR LA SÉRIE (23 déc. 2026, décision de l'auteur après sa mesure sous
## Photoshop : « la ligne "rose" représente les pieds du warrior, la ligne jaune les pieds des chevaliers … j'ai un écart
## de 18px avec le facteur 2.5x, il faudrait encore remonter les chevaliers de 7px »).
##
## ⚠️⚠️⚠️ POURQUOI ELLE NE PEUT PAS SE DEVINER : sous les semelles il reste des pixels GRIS SOMBRES, et ils sont de MÊME
## NATURE dans les deux cas — la HACHE du Warrior qui pend devant ses pieds, les BOTTES DE FER d'un chevalier. Mesuré :
## Warrior ligne 89, 9 pixels tous gris sombres, 0 coloré ; Chevalier épée lignes 82 à 85, 24, 20, 17 puis 14 pixels,
## presque tous gris sombres. Aucune couleur, aucune largeur, aucune clarté ne les sépare : c'est une différence de SENS,
## pas de teinte. ⇒ LA LIGNE SE DEMANDE À LA SÉRIE (voir `GameConstants.LIGNE_DES_PIEDS`), et la règle automatique ne sert
## que de repli pour les séries qui ne la portent pas encore.
##
## ⚠️ ELLE SE COMPTE DEPUIS LE BAS DU DESSIN, qui n'est pas le bas de la fenêtre : c'est ce qui rend la mesure de l'auteur
## directement transposable (6 px chez le Warrior, 1 px chez les chevaliers), et c'est aussi ce qui garde l'ancre de
## référence intacte.
static func _avec_la_ligne_donnee(sprite: Node2D, image: Texture2D, mesure: Vector2) -> Vector2:
	var ligne := _ligne_donnee(sprite)
	if ligne < 0.0:
		return mesure
	var dessin := image.get_image()
	if dessin == null:
		return mesure
	var bas_du_dessin := float(dessin.get_used_rect().end.y)
	return Vector2(mesure.x, image.get_size().y * 0.5 - (bas_du_dessin - ligne))


## LA LIGNE DE SOL PORTÉE PAR LA SÉRIE, ou **-1 quand la série ne la porte pas** — et c'est une valeur à part entière, pas
## un zéro : une ligne de 0 dit « les semelles touchent le bas du dessin », ce qui est le cas des chevaliers, dont les
## bottes SONT ce qu'il y a de plus bas. Absente, la règle automatique décide (voir `_avec_la_ligne_donnee`).
static func _ligne_donnee(sprite: Node2D) -> float:
	if not (sprite is AnimatedSprite2D):
		return -1.0
	var series := (sprite as AnimatedSprite2D).sprite_frames
	if series == null or not series.has_meta(GameConstants.LIGNE_DES_PIEDS):
		return -1.0
	return float(series.get_meta(GameConstants.LIGNE_DES_PIEDS))


## L'IMAGE SUR LAQUELLE SE MESURE UN COMBATTANT : le PREMIER dessin de son repos (voir `nom_de`, qui trouve le repos
## d'une série, et se rabat sur le premier clip quand elle n'en a pas — une planche sans pose d'attente garde alors la
## première image de ce qu'elle a). ⚠️ Une image fixe se mesure elle-même : elle n'a qu'un dessin.
static func _image_de_repos(sprite: Node2D) -> Texture2D:
	if sprite is AnimatedSprite2D:
		var animee := sprite as AnimatedSprite2D
		if animee.sprite_frames == null:
			return null
		var clip := nom_de(animee.sprite_frames, REPOS)
		if clip == &"":
			return null
		return animee.sprite_frames.get_frame_texture(clip, 0)
	return image_courante(sprite)


## ⭐⭐⭐⭐⭐ LA MESURE ELLE-MÊME (voir `decalage_du_corps`) : le CENTRE de la silhouette pour la largeur, et LA LIGNE DES
## PIEDS pour la hauteur, chacune ramenée au centre de la fenêtre.
## POSITIF en X veut dire « le corps est à gauche du centre » — donc « décaler l'image vers la droite pour le recentrer » ;
## POSITIF en Y veut dire « les pieds sont AU-DESSUS du centre » — donc « descendre l'image pour les poser ». Ce que
## l'appelant fait, avec son ÉCHELLE : la mesure se donne en pixels d'image, comme la fenêtre.
static func _mesurer_le_corps(image: Texture2D) -> Vector2:
	var img := image.get_image()
	if img == null:
		return Vector2.ZERO
	var fenetre := image.get_size()
	var boite := img.get_used_rect()
	if boite.size.x <= 0 or boite.size.y <= 0:
		return Vector2.ZERO
	# 1. LA PLUS HAUTE COLONNE de la figure : ce que le corps a de plus haut — une arme tenue ne l'atteint pas.
	var hauteurs := PackedInt32Array()
	hauteurs.resize(boite.size.x)
	hauteurs.fill(0)
	var plus_haute := 0
	for x in range(boite.position.x, boite.end.x):
		var suite := 0
		var meilleure := 0
		for y in range(boite.position.y, boite.end.y):
			suite = suite + 1 if img.get_pixel(x, y).a > 0.5 else 0
			meilleure = maxi(meilleure, suite)
		hauteurs[x - boite.position.x] = meilleure
		plus_haute = maxi(plus_haute, meilleure)
	if plus_haute <= 0:
		return Vector2.ZERO
	# 2. LA SILHOUETTE : les colonnes qui atteignent la moitié de cette hauteur, de la première à la dernière.
	var seuil := int(ceil(float(plus_haute) * PART_DU_CORPS))
	var premiere := -1
	var derniere := -1
	for i in range(hauteurs.size()):
		if hauteurs[i] < seuil:
			continue
		premiere = i if premiere < 0 else premiere
		derniere = i
	if premiere < 0:
		return Vector2.ZERO
	# ⚠️⚠️ LA BANDE SE COMPTE ENTIÈRE, PAS PAR SES INDICES (22 déc. 2026) : `(premiere + derniere) / 2` donne 62,5 pour
	# une figure qui remplit une fenêtre de 126 px (les indices vont de 0 à 125), là où son centre est 63. Ce demi-pixel
	# suffisait à décaler de 0,6 px l'image d'un essai qui remplit sa place — c'est-à-dire à faire bouger une vignette
	# qui, elle, n'avait rien à bouger. La colonne `derniere` fait un pixel de large : elle compte donc pour un.
	var centre_du_corps := float(boite.position.x) + float(premiere + derniere + 1) * 0.5
	# 3. LA LIGNE DES PIEDS : le BAS de cette silhouette, dans les colonnes du corps et elles seules.
	# ⚠️⚠️ ON NE COMPTE JAMAIS TOUTE LA BOÎTE : une arme tenue (la lance du chevalier, large de 70 px pour 3 à 9 px de
	# haut) descend parfois plus bas que les pieds, et elle donnerait alors un sol trop bas — différent selon l'arme
	# tenue, ce qui est exactement ce qu'on veut éviter.
	#
	# ⚠️⚠️⚠️ ET LA DERNIÈRE LIGNE OPAQUE N'EST PAS LES PIEDS (23 déc. 2026, trouvaille de l'auteur : « les pieds du
	# warrior sont "cachés" par sa hache (qui descend plus bas en "premier" plan) -> on le voit grâce au "cercle" d'ombre
	# que le personnage dessine à ses pieds il est légèrement plus haut »). Sous les semelles il reste TOUJOURS quelques
	# lignes qui ne sont pas le personnage : le trait noir du contour, l'ACIER de l'arme qui pend devant, et l'OMBRE au
	# sol. Les compter posait le sol 4 à 5 px trop bas sur les quatre classes mesurées (épée 4, lance 5, hache 5,
	# Warrior 5) — tout le monde était donc décalé, et un repère posé sur les vraies semelles le montre tout de suite.
	#
	# ⭐⭐⭐⭐⭐ CE QUI SÉPARE LES PIEDS DE CE QUI EST DESSOUS EST DÉJÀ DANS LE PROJET : LES PIEDS SONT EN COULEUR. Le tissu,
	# le cuir et les bottes portent une teinte ; l'acier, le trait et l'ombre ont une saturation NULLE — c'est la
	# distinction même de la palette.⭐ On garde donc la dernière ligne qui porte encore LA MOITIÉ de la largeur colorée
	# des jambes. ⚠️ LA LARGEUR DE RÉFÉRENCE SE PREND DANS LE BAS DU DESSIN, jamais sur toute la figure : l'endroit le
	# plus large d'un combattant est ses épaules ou sa cape, et il écraserait le seuil.
	var bas_du_corps := -1
	var haut_du_corps := -1
	var largeurs_colorees := {}
	for y in range(boite.position.y, boite.end.y):
		var opaque := false
		var colores := 0
		for i in range(premiere, derniere + 1):
			var couleur := img.get_pixel(boite.position.x + i, y)
			if couleur.a > 0.5:
				opaque = true
				if couleur.s > GameConstants.SATURATION_MINIMALE_DU_CORPS:
					colores += 1
		if opaque:
			haut_du_corps = y if haut_du_corps < 0 else haut_du_corps
			bas_du_corps = y
		if colores > 0:
			largeurs_colorees[y] = colores
	if bas_du_corps < 0:
		return Vector2(fenetre.x * 0.5 - centre_du_corps, 0.0)
	var ligne_des_pieds := bas_du_corps + 1
	# LA LARGEUR DE RÉFÉRENCE : la plus large étendue colorée du QUART BAS de la silhouette (les jambes, les bottes).
	var debut_du_bas := bas_du_corps - maxi(1, int(float(bas_du_corps - haut_du_corps) * 0.25))
	var plus_large := 0
	for y in largeurs_colorees:
		if int(y) >= debut_du_bas:
			plus_large = maxi(plus_large, int(largeurs_colorees[y]))
	# LES PIEDS : la dernière ligne qui porte encore la moitié de cette largeur, en remontant depuis le bas.
	if plus_large > 0:
		var seuil_des_pieds := int(ceil(float(plus_large) * 0.5))
		for y in range(bas_du_corps, debut_du_bas - 1, -1):
			if int(largeurs_colorees.get(y, 0)) >= seuil_des_pieds:
				ligne_des_pieds = y + 1
				break
	# ⚠️⚠️ LA LIGNE DES PIEDS EST LE BORD DU BAS DE CETTE DERNIÈRE LIGNE, `+ 1` : la dernière ligne compte ENTIÈRE, comme
	# la dernière colonne (voir la bande en largeur) — et c'est ce BORD qui touche le sol, pas son premier pixel.
	return Vector2(fenetre.x * 0.5 - centre_du_corps, fenetre.y * 0.5 - float(ligne_des_pieds))


## ⭐⭐⭐⭐⭐ LA BOÎTE DU DESSIN, EN PIXELS D'IMAGE (24 déc. 2026, demande de l'auteur : « le mode classique on a un cadre
## (la battle hero card) → le sprite la remplit/s'adapte ; le mode popup/animation, on a dû changer le rapport car les
## sprites ont une fenêtre plus large que le sprite lui-même »).
##
## ⚠️⚠️ CE QU'ELLE AJOUTE AUX ANIMATIONS DU PROJET, ET C'EST TOUT LE DÉFAUT QU'ELLE RÉPARE : une planche de combat du
## dépôt FE est une FENÊTRE bien plus large que le dessin qu'elle porte — 267×120 chez le chevalier à la lance pour une
## figure qui en fait une trentaine. La vignette tenait jusqu'ici la FENÊTRE dans sa place (le canevas de l'image) : elle
## réservait donc à la figure la part des marges transparentes, et le combattant apparaissait minuscule dans sa carte —
## c'est le défaut que l'auteur a vu en jouant en mode classique. Tenir LE DESSIN à la place rend à la figure toute la
## place qu'on lui donne, sans jamais la faire déborder : ses marges n'existent plus.
##
## ⚠️ C'EST LA MÊME IMAGE DE REPOS que celle des décalages du corps (voir `_mesure_du_corps`), et elle se retient de même :
## une planche n'est mesurée qu'une fois, et deux combattants qui jouent la même planche partagent la mesure.
##
## Rend `Vector2.ZERO` pour tout ce qui n'est pas mesurable (une image sans pixel, une série sans image) : l'appelant se
## rabat alors sur la fenêtre de l'image, comme avant.
static func boite_du_dessin(sprite: Node2D) -> Vector2:
	if sprite == null:
		return Vector2.ZERO
	var image := _image_de_repos(sprite)
	if image == null:
		return Vector2.ZERO
	var cle := image.get_instance_id()
	if _dessins_connus.has(cle):
		return _dessins_connus[cle]
	var boite := Vector2.ZERO
	var img := image.get_image()
	if img != null:
		var utilisee := img.get_used_rect()
		if utilisee.size.x > 0 and utilisee.size.y > 0:
			boite = Vector2(utilisee.size)
	_dessins_connus[cle] = boite
	return boite


## LE CARNET DES BOÎTES DE DESSIN, par image (voir `boite_du_dessin`) : même règle que `_corps_connus`.
static var _dessins_connus: Dictionary = {}


## ⭐⭐⭐⭐ LA PART DE HAUTEUR QUI DÉFINIT LE CORPS (voir `_mesurer_le_corps`) : une colonne appartient au corps quand sa
## plus haute suite de pixels atteint la MOITIÉ de la plus haute de la figure. C'est ce qui sépare le corps d'une arme
## tenue — mesuré sur la planche du chevalier à la lance, la lance fait 3 à 9 px de haut sur ses 70 px de large, le corps
## en fait 43. ⚠️ LA BAISSER RÉTRÉCIRAIT LA SILHOUETTE AUX SEULES JAMBES (le casque et les épaules sont plus étroits que
## le tronc) ; la monter laisserait entrer la lame.
const PART_DU_CORPS: float = 0.5

## LE CARNET DES MESURES, par image (voir `decalage_du_corps`) : une planche n'est mesurée qu'UNE fois par partie, et
## deux combattants qui jouent la même planche partagent la mesure.
static var _corps_connus: Dictionary = {}


## ==============================================================================
## LE CHOIX DU CLIP
## ==============================================================================

## ⭐⭐⭐ QUEL CLIP JOUER POUR CET ÉTAT, dans cette série — les trois marches de la règle, dans l'ordre :
##   1. le NOM DE BASE, exactement (`hurt`, puis `touche`, puis `blesse`) — un clip précis a la priorité ;
##   2. sinon N'IMPORTE QUELLE VARIANTE de la famille, TIRÉE AU HASARD À CHAQUE FOIS (`attack2`, `attack3`,
##      `attack_griffes`…) : trois attaques déclarées font trois coups différents, sans une ligne à écrire ;
##   3. sinon LE REPOS de la série quand elle en a un (voir plus bas), puis LA PREMIÈRE ANIMATION : une créature à
##      un seul clip s'anime quand même.
##
## Rend `&""` quand il n'y a rien à jouer (série nulle ou vide) — et l'appelant laisse alors son image tranquille.
## ⚠️ `rng` n'existe que pour rendre un tirage REPRODUCTIBLE dans un test : en jeu, on ne le passe pas.
##
## ⭐⭐ `direction` NON PLUS N'EST PAS OBLIGATOIRE, ET ELLE EST EN FIN DE LISTE EXPRÈS (21 déc. 2026) : tout ce qui
## appelait cette porte avant les directions continue de l'appeler de la même façon, et une série sans `walk_haut`
## se rabat sur `walk` — un jeu sans planches directionnelles ne perd donc rien.
static func nom_de(
	serie: SpriteFrames, etat: StringName, rng: RandomNumberGenerator = null,
	direction: int = Direction.AUCUNE
) -> StringName:
	if serie == null:
		return &""
	# ⚠️⚠️ UNE ANIMATION SANS AUCUNE IMAGE NE COMPTE PAS — et il y en a TOUJOURS une : un `SpriteFrames` neuf
	# arrive avec une animation « default » VIDE (mesuré, et c'est déjà le piège noté par Tests/test_vitesse_des_
	# effets.gd). Sans ce filtre, une série à moitié réglée ferait « jouer » le vide au lieu du seul clip réglé.
	var noms: Array[String] = []
	for animation in serie.get_animation_names():
		if serie.get_frame_count(animation) > 0:
			noms.append(animation)
	if noms.is_empty():
		return &""

	var souhaits: Array = _souhaits_de(etat, direction)
	# 1. LE NOM DE BASE (et ses synonymes), au mot près.
	for souhait in souhaits:
		if noms.has(String(souhait)):
			return StringName(souhait)

	# 2. LES VARIANTES DE LA FAMILLE, tirées au hasard — `attack2` commence par `attack`, `marche_lente` par
	# `marche`. ⚠️ Un nom qui EST déjà le synonyme exact a été rendu plus haut : il ne peut pas se retrouver ici.
	var variantes: Array[StringName] = []
	for nom in noms:
		for souhait in souhaits:
			if nom.begins_with(String(souhait)):
				variantes.append(StringName(nom))
				break
	if not variantes.is_empty():
		# ⚠️ Le tirage ne consomme le hasard GLOBAL que lorsqu'aucun `rng` n'est fourni : un test qui passe le sien
		# ne doit pas déranger la suite du jeu.
		var tirage: int = randi_range(0, variantes.size() - 1) if rng == null else rng.randi_range(0, variantes.size() - 1)
		return variantes[tirage]

	# 3. LE REPOS DE LA SÉRIE, puis LA PREMIÈRE ANIMATION : une créature à un seul clip s'anime quand même.
	# ⭐⭐ LE REPOS PASSE AVANT (17 déc. 2026) : « la première animation de la série » ne veut PAS dire la première du
	# fichier — cette API rend les noms TRIÉS (mesuré sur la planche d'Alys : dos, face, idle, walk), donc l'ordre du
	# .tres est perdu et c'était le classement alphabétique qui décidait de la pose. Un personnage qui n'a qu'un
	# cycle de marche montrait alors sa MARCHE ARRIÈRE pour frapper ou mourir ; il montre sa pose de repos.
	if etat != REPOS:
		for souhait in FAMILLES[REPOS]:
			if noms.has(String(souhait)):
				return StringName(souhait)
	# ⭐⭐⭐⭐⭐ UNE RÉACTION QUE LA PLANCHE NE SAIT PAS JOUER NE SE JOUE PAS (22 déc. 2026, voir ETATS_DE_REACTION).
	# ⚠️⚠️ LA PREMIÈRE ANIMATION DE LA SÉRIE SERAIT `attack` — mesuré le 22 déc. 2026 sur la série extraite du Warrior,
	# qui porte ["attack", "attack_critical", "attack_missed", "dodge", "idle"] : une esquive et une mort y jouaient donc
	# une ATTAQUE, et le repos aussi (avant que `default` n'entre dans la famille `idle`). `&""` veut dire « il n'y a
	# rien à jouer » :
	# l'appelant laisse alors son image tranquille, dans la pose où elle est.
	# ⚠️⚠️ LE REPOS, LUI, N'EST PAS ABANDONNÉ : sans pose d'attente, il emprunte le premier clip de la série — mais
	# `jouer_sur` l'IMMOBILISE sur sa première image (voir là-bas, et la planche-contact du Warrior de l'auteur, dont
	# l'image 0 le montre debout, hache au côté). Une image fixe vaut mieux qu'un faux geste.
	if ETATS_DE_REACTION.has(etat):
		return &""
	return StringName(noms[0])


## ⭐⭐⭐ LE NOM DE BASE D'UN ÉTAT, QUEL QUE SOIT LE MOT EMPLOYÉ : `FAMILLES` est rangé PAR FAMILLE (« idle »,
## « walk »…), et tout le monde n'appelle pas un état par son nom anglais — l'auteur, lui, écrit « marche ».
##
## ⚠️⚠️ SANS CETTE TABLE, DEMANDER « repos » OU « marche » NE TROUVAIT RIEN : le moteur retombait alors sur la
## première animation de la série, c'est-à-dire sur n'importe quoi (mesuré : la marche arrière pour un `die`).
static func _souhaits_de(etat: StringName, direction: int = Direction.AUCUNE) -> Array:
	var souhaits: Array = []
	for famille in FAMILLES:
		if (FAMILLES[famille] as Array).has(etat):
			souhaits = FAMILLES[famille]
			break
	if souhaits.is_empty():
		souhaits = [etat]
	# ⚠️⚠️ LA DIRECTION PASSE EN PREMIER, ET ELLE PASSE MÊME AVANT LE NOM DE BASE : `walk_droite` gagne sur `walk`,
	# sinon une planche qui dessine les quatre sens ne montrerait jamais que le premier venu. Et `GAUCHE` se demande
	# comme `DROITE` — c'est le même dessin, retourné (voir `orienter`).
	if direction == Direction.AUCUNE:
		return souhaits
	var vise: int = Direction.DROITE if direction == Direction.GAUCHE else direction
	if not MOTS_DE_DIRECTION.has(vise):
		return souhaits
	var diriges: Array = []
	for mot in MOTS_DE_DIRECTION[vise]:
		for souhait in souhaits:
			diriges.append(StringName("%s_%s" % [souhait, mot]))
	return diriges + souhaits


## ⭐⭐⭐ TOURNER UNE CRÉATURE SELON SA DIRECTION (21 déc. 2026) : `GAUCHE` est `DROITE` MIROIR, parce qu'une planche
## FE ne dessine qu'un côté — et c'est une RÈGLE, pas un détail d'écran : les deux écrans la suivent donc sans se
## concerter. `AUCUNE`, `HAUT` et `BAS` remettent le miroir à zéro (une créature de dos n'est pas retournée).
static func orienter(sprite: AnimatedSprite2D, direction: int) -> void:
	if sprite == null or direction == Direction.AUCUNE:
		return
	sprite.flip_h = direction == Direction.GAUCHE


## ⭐⭐⭐ LA DIRECTION D'UN PAS SUR UNE GRILLE (21 déc. 2026) : `Vector2i` veut dire « +x = droite, +y = bas » sur le
## plateau comme dans toute grille de ce projet.
##
## ⭐⭐⭐ UN PAS EN DIAGONALE DIT SON AXE LE PLUS FRANC (22 déc. 2026), et c'est LA correction du défaut que l'auteur a
## vu : « sur la map les sprites regardent toujours vers le bas, quel que soit leur mouvement ».
##
## ⚠️⚠️ CE QUI SE PASSAIT, MESURÉ AVANT DE CORRIGER : le chemin le plus court d'une grille commence TRÈS SOUVENT par
## une diagonale (une diagonale vaut 1,5 case là où deux pas droits en coûtent 2), et l'ancienne règle rendait `AUCUNE`
## pour tout pas diagonal — « mieux vaut la démarche de base qu'une direction inventée », disait-elle. Sur le plateau,
## cela donnait deux choses, toutes deux vues à l'écran :
##   • la MARCHE tombait dans le repli des VARIANTES, c'est-à-dire un tirage AU HASARD entre `walk_down`, `walk_up` et
##     `walk_right` : deux fois sur trois, le personnage marchait du mauvais côté ;
##   • le carnet du plateau (`combat_tactical.directions_animees`) ne recevait RIEN, donc la créature retombait au repos
##     de BASE — celui de tout le monde, face à l'écran, quel que soit son trajet.
##
## ⚠️ L'HORIZONTAL PASSE AVANT, ET C'EST UN CHOIX : un dessin de profil montre la foulée, et c'est la vue qui lit le
## mieux un déplacement qui a une part de côté. Une diagonale parfaitement équilibrée (autant en x qu'en y) prend donc
## le côté, comme une grille isométrique qui n'aurait que trois dessins.
## ⚠️ `AUCUNE` NE RESTE QUE POUR UN PAS SUR PLACE : une créature qui ne bouge pas ne dit rien de son regard, et la
## règle garde alors ce qu'elle avait.
static func direction_du_pas(depuis: Vector2i, vers: Vector2i) -> int:
	var pas := vers - depuis
	if pas == Vector2i.ZERO:
		return Direction.AUCUNE
	# ⚠️ LA COMPARAISON EST EN VALEUR ABSOLUE, donc elle vaut aussi pour un pas de plusieurs cases (un trajet qu'on
	# résumerait d'un coup) : c'est le même axe qui gagne.
	if absi(pas.x) >= absi(pas.y):
		return Direction.DROITE if pas.x > 0 else Direction.GAUCHE
	return Direction.BAS if pas.y > 0 else Direction.HAUT


## ⭐⭐ METTRE UN NŒUD DANS CET ÉTAT, et dire si on l'a fait. Rend `false` quand il n'y a rien à jouer (série absente,
## ou état introuvable ET série vide) — l'appelant n'a alors rien à ajuster.
##
## ⚠️⚠️ UNE ANIMATION DÉJÀ EN COURS N'EST PAS RELANCÉE : c'est ce qui permet d'encaisser deux coups de suite sans
## que le clip de douleur reparte de zéro, et de reposer `idle` à chaque rafraîchissement sans que la créature
## sursaute. C'est l'appelant qui décide du CHANGEMENT d'état ; ici, on ne fait que le tenir.
static func jouer_sur(
	sprite: AnimatedSprite2D, etat: StringName, rng: RandomNumberGenerator = null,
	direction: int = Direction.AUCUNE
) -> bool:
	if sprite == null or sprite.sprite_frames == null:
		return false
	var nom := nom_de(sprite.sprite_frames, etat, rng, direction)
	if nom == &"":
		return false
	# ⭐⭐ ET LE MIROIR AVEC LE CLIP (21 déc. 2026) : demander la gauche à une planche qui ne dessine que la droite,
	# c'est demander le même dessin RETOURNÉ — les deux vont donc ensemble, ici, une fois pour les deux écrans.
	orienter(sprite, direction)
	if sprite.animation == nom and sprite.is_playing():
		return false
	# ⭐⭐⭐⭐⭐ AU REPOS, UNE PLANCHE SANS POSE D'ATTENTE EMPRUNTE UNE IMAGE, ET ON L'IMMOBILISE (22 déc. 2026).
	#
	# C'est la réponse complète au défaut que l'auteur a signalé quatre fois (« les deux personnages jouent une
	# animation d'attaque ») : sa planche n'a ni `idle`, ni `repos`, ni même un `default` rempli — mais son image 0
	# est le combattant DEBOUT, hache au côté (vérifié sur sa propre planche-contact, image par image).
	#
	# ⚠️⚠️ SANS CETTE IMMOBILISATION, le repli sur le premier clip BOUCLE un coup : le combattant au repos mimait une
	# attaque en continu. Ici, il se tient tranquille sur une image — ce qui est exactement ce qu'un repos doit être.
	sprite.play(nom)
	# ⭐⭐⭐ ET LES REPOS ORIENTÉS SONT DE VRAIS REPOS (22 déc. 2026) : `idle_haut`, `idle_right`… sont exactement ce
	# que la DIRECTION demande (voir `_souhaits_de`, qui les met en tête de liste), donc ce qu'une créature immobile
	# joue sur le plateau — il n'y a aucune image de marche à figer là-dedans.
	# ⚠️⚠️ SANS CETTE RECONNAISSANCE, une pose de repos dessinée sur PLUSIEURS images serait clouée sur la première :
	# le test ci-dessous ne regardait que les mots EXACTS de la famille (`idle`, `repos`, `default`) et prenait donc
	# `idle_right` pour un clip emprunté.
	# ⚠️ Le test reste un PRÉFIXE, et c'est ce qui garde son sens au repli : un clip de marche ou d'attaque emprunté
	# faute de repos, lui, ne commence par aucun de ces mots.
	var vrai_repos := false
	for mot in FAMILLES[REPOS]:
		if String(nom).begins_with(String(mot)):
			vrai_repos = true
			break
	if etat == REPOS and not vrai_repos:
		sprite.pause()
		sprite.frame = 0
	return true


## CET ÉTAT RETOMBE-T-IL AU REPOS tout seul, une fois son clip fini ? (voir `ETATS_PASSAGERS`)
static func est_passager(etat: StringName) -> bool:
	return ETATS_PASSAGERS.has(etat)


## ==============================================================================
## LA COULEUR DE TISSU D'UNE UNITÉ
## ==============================================================================

## LE SHADER QUI RECOLORE LE TISSU, chargé une fois (voir `appliquer_la_palette`). ⚠️ Il ne touche qu'une FAMILLE de
## teinte et garde la saturation et la luminosité de chaque pixel — c'est ce qui fait survivre les ombres et les reflets
## (tout est expliqué dans le `.gdshader` lui-même).
const SHADER_DE_LA_TEINTE: Shader = preload("res://Assets/Shaders/teinte_du_tissu.gdshader")


## ⭐⭐⭐⭐⭐ DONNER À CE SPRITE LA COULEUR DE TISSU DE SA FICHE (22 déc. 2026, question de l'auteur : « godot est-il
## capable de changer les colorations d'un sprite si on lui donne je ne sais pas un paramètre sur l'unité/personnage afin
## d'avoir de la variété dans les couleurs (un peu comme le réglage "hue" dans photoshop) ? »).
##
## ⚠️⚠️ C'EST LE SEUL ENDROIT QUI POSE CE MATÉRIAU, ET C'EST VOULU : un écran ne doit connaître ni le shader, ni la liste
## des palettes, ni même le fait qu'il y en ait une. Il monte un sprite, puis demande ici qu'il prenne sa couleur. Deux
## écrans qui poseraient chacun leur matériau finiraient par en montrer deux différentes.
##
## ⚠️⚠️ ET ELLE SE RAPPELLE À CHAQUE (RE)MONTAGE : un pion reconstruit (un changement d'arme, une nouvelle rencontre)
## repart SANS matériau — c'est le cas de toute image neuve — et l'unité perdrait donc sa couleur au premier
## rafraîchissement. C'est la même règle que pour la série elle-même (voir `serie_de`).
##
## ⚠️ UN MATÉRIAU PAR SPRITE, JAMAIS UN MATÉRIAU PARTAGÉ : un `ShaderMaterial` est une RESSOURCE, donc partagée par
## référence — deux unités de palettes différentes dans le même combat écriraient sinon leur couleur chez l'autre, et le
## défaut serait invisible sur un combat à une seule couleur.
##
## ⚠️⚠️ PALETTE « AUCUNE » (0, le défaut) OU HORS LISTE : le matériau est RETIRÉ (`null`), donc l'image est exactement
## celle du dépôt, au pixel près. C'est ce qui laisse tout le catalogue d'aujourd'hui inchangé.
## ⚠️⚠️ ELLE PREND UN `CanvasItem`, ET PAS UN `Node2D` (22 déc. 2026) : un `Sprite2D` ET un `TextureRect` portent tous
## deux un `material`, mais le premier n'est pas l'autre. Un écran d'essai qui range ses images dans un conteneur a
## besoin du second, et la règle n'a aucune raison de lui refuser ce que le nœud sait faire.
static func appliquer_la_palette(sprite: CanvasItem, fiche: FicheEntite) -> void:
	if sprite == null:
		return
	if fiche == null or fiche.palette <= 0 or fiche.palette >= GameConstants.PALETTES_DE_TISSU.size():
		sprite.material = null
		return
	var materiaux := ShaderMaterial.new()
	materiaux.shader = SHADER_DE_LA_TEINTE
	materiaux.set_shader_parameter(&"teinte_du_tissu", GameConstants.TEINTE_DU_TISSU_D_ORIGINE)
	materiaux.set_shader_parameter(&"teinte_voulue", GameConstants.PALETTES_DE_TISSU[fiche.palette])
	materiaux.set_shader_parameter(&"tolerance", GameConstants.LARGEUR_DE_LA_TEINTE_DU_TISSU)
	sprite.material = materiaux
