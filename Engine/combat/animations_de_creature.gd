class_name AnimationsDeCreature
extends RefCounted

## Quelle animation jouer pour une créature.
##
## Ce fichier est la RÈGLE, et rien d'autre : il ne connaît aucun écran, ne crée aucun nœud, ne mesure aucun
## rectangle. Les deux écrans — le plateau (`combat_tactical.gd`) et le combat classique (`combat.gd`) — lui
## demandent deux choses : quelle série appartient à cette créature ici, et quel CLIP jouer pour un état.
##
## LES DEUX SÉRIES NE SE REMPLACENT PAS (`serie_de`) : celle du plateau est vue de dessus, celle du classique de
## profil. Il n'y a donc AUCUN repli d'une série vers l'autre : une créature qui n'a que sa série tactique reste
## immobile en combat classique, et inversement.

## ==============================================================================
## LES FAMILLES D'ÉTATS : un nom anglais, ses synonymes français, et les variantes libres
## ==============================================================================

## Les états se cherchent par leur nom, avec tolérance (la règle écrite sur `FicheEntite.animations_tactiques`).
## Chaque famille accepte des synonymes français :
##   • `idle` — se tenir là : `idle` / `repos` / `default` (`default` est le repos des planches FE : sans lui, la
##     règle retombait sur `attack` et un combattant au repos lançait un coup)
##   • `walk` — avancer : `walk` / `marche`
##   • `attack` — frapper : `attack` / `attaque`
##   • `hurt` — encaisser : `hurt` / `touche` / `blesse`
##   • `dodge` — esquiver : `dodge` / `esquive` / `evite`
##   • `cast` — lancer un pouvoir : `cast` / `incantation` / `sort`
##   • `die` — tomber : `die` / `mort` / `dead`
##
## Une créature dont la planche n'a pas d'esquive ne joue RIEN dans la famille `dodge` (voir `serie_de` et l'absence
## de repli entre les séries) : jouer `hurt` sur un coup raté montrerait une créature qui encaisse ce qu'elle évite.
##
## LE PREMIER SYNONYME EST LE NOM DE BASE : un clip nommé exactement `hurt` gagne sur `blesse`, `idle` sur `repos`.
## Demander `walk` ou `marche` cherche la MÊME famille (`_souhaits_de`), comme `idle` et `repos`.
const FAMILLES: Dictionary = {
	# `default` EST LE REPOS DES PLANCHES FE : sans ce mot, la règle retombait sur la PREMIÈRE animation de la série,
	# c'est-à-dire `attack`, et les combattants attaquaient au repos. Les séries extraites portent plutôt `idle` ;
	# une planche qui emploie encore `default` comme repos reste servie par cette famille.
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

## Les quatre directions de la marche.
##
## UNE DIRECTION N'EST PAS UNE VARIANTE : les variantes se tirent AU HASARD (`attack1`, `attack2`…), alors qu'une
## créature qui monte doit montrer son dos. La direction se DEMANDE donc, et elle passe AVANT le nom de base :
## `walk_haut` gagne sur `walk`.
##
## `GAUCHE` n'est pas dessiné dans une planche FE : c'est `DROITE` MIROIR (voir `orienter`), et la règle le dit.
enum Direction { AUCUNE, DROITE, GAUCHE, HAUT, BAS }

## Le mot de chaque direction dans un nom de clip : `walk_droite`, `marche_haut`… Les deux langues sont acceptées,
## comme partout dans ce fichier (voir `FAMILLES`).
const MOTS_DE_DIRECTION: Dictionary = {
	Direction.DROITE: [&"droite", &"right"],
	Direction.HAUT: [&"haut", &"up"],
	Direction.BAS: [&"bas", &"down"],
}

## Les états qui retombent au repos une fois leur clip fini (un coup porté, encaissé, un sort lancé) : la créature ne
## reste pas figée dans sa posture. `die` n'en est PAS (un mort reste tombé), ni `walk` (c'est la fin du trajet qui
## le ramène au repos).
const ETATS_PASSAGERS: Array[StringName] = [&"attack", &"hurt", &"dodge", &"cast"]

## Les états de réaction : ceux qu'on n'invente jamais. Une réaction qu'une planche ne sait pas jouer ne se remplace
## pas par une autre animation — elle ne se joue pas du tout, et la créature garde sa pose.
##
## La dernière marche de la règle (« la première animation de la série », pour qu'une créature à un seul clip s'anime)
## est bonne pour un GESTE ACTIF (frapper, incanter, marcher) et fausse pour une réaction : elle donnait un coup pour
## une esquive et pour une mort.
const ETATS_DE_REACTION: Array[StringName] = [&"hurt", &"dodge", &"die"]


## ==============================================================================
## CE QUE LA CRÉATURE APPORTE, ET OÙ
## ==============================================================================

## La série de cette créature pour cet écran-ci. `tactique` = vrai pour le plateau (vue de dessus), faux pour l'écran
## classique (vue de profil). Rend null quand la créature n'en a pas — l'écran dessine alors une image fixe.
##
## ELLE PASSE PAR LA FICHE et par la règle de l'arme tenue : c'est `FicheEntite.serie_pour_l_arme` qui décide — la
## série de la CATÉGORIE de l'arme en main droite si la fiche en déclare une, la série ordinaire de l'écran sinon.
##
## TOUT LE MONDE PASSE PAR ICI (création d'un pion, changement d'arme, fenêtre d'un duel) : deux chemins séparés
## montreraient deux choses différentes pour la même créature.
static func serie_de(fiche: FicheEntite, tactique: bool) -> SpriteFrames:
	if fiche == null:
		return null
	return fiche.serie_pour_l_arme(tactique)


## L'image qu'un nœud montre en ce moment, qu'il soit animé ou non : c'est elle qui donne la taille à laquelle poser
## un sprite (les deux écrans ajustent leur échelle dessus). Rend null quand il n'y a rien à montrer.
##
## Pour un `AnimatedSprite2D`, c'est la texture de la PREMIÈRE IMAGE DU CLIP EN COURS : deux clips d'une même série
## n'ont pas forcément la même taille, donc l'échelle se recalcule à chaque changement d'état.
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

## La clé sous laquelle cette mesure voyage dans une série (métadonnée de la ressource). L'outil d'import l'écrit,
## les lignes ci-dessous la lisent : une seule écriture pour tout le jeu.
const CLE_DE_LA_PART: String = "part_du_coup"


## La part du geste où le coup porte, quand la série la porte.
##
## Une planche de Fire Emblem DIT où son coup tombe : dans son `.txt`, une ligne de commande s'appelle « Normal hit »
## (la `C1A`) ou « Critical hit », et sa position dans le geste EST l'instant du coup.
##
## CETTE PART APPARTIENT À LA CLASSE, PAS AU NOM DU CLIP : deux classes ont chacune un clip nommé `attack`, et leurs
## coups n'y tombent pas au même endroit (Warrior : 0,368 en mêlée, 0,439 en critique, 0,758 en critique lancée). Elle
## est écrite dans la série par l'outil d'import (`Outils/animations_fe_vers_series.gd`) : c'est une MESURE.
##
## Rend 0.0 quand la série ne dit rien : l'appelant garde sa propre valeur (voir `PopupDuCoup.PART_DE_L_IMPACT`).
## UNE PART NULLE EST UNE ABSENCE, PAS UNE MESURE : le geste n'a pas de coup (raté, garde, esquive).
static func part_du_coup_mesuree(serie: SpriteFrames, clip: StringName) -> float:
	if serie == null:
		return 0.0
	# `has_meta` AVANT `get_meta`, ET PAS UN DÉFAUT : `get_meta(clé, null)` ÉCRIT UNE ERREUR dans le journal quand la
	# clé manque, ce qui est le cas des séries sans cette mesure.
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

## Le décalage du corps dans sa fenêtre, en pixels d'image.
##
## Une planche de combat FE est une fenêtre qui contient TOUT le champ d'action de l'arme (267 px de large pour un
## corps de 25 chez le chevalier à la lance) : CENTRER L'IMAGE dans une vignette ne pose donc pas le PERSONNAGE au
## centre.
##
## Ce qu'on mesure n'est pas la boîte des pixels : le CORPS est la partie HAUTE de la figure, et une arme tenue est
## fine (3 à 9 px de haut là où le corps en fait 43). On garde les colonnes dont la plus haute suite de pixels opaques
## atteint la moitié de la plus haute (voir `PART_DU_CORPS`).
##
## LA MESURE EST FAITE UNE FOIS PAR IMAGE DE REPOS, ET RETENUE : les images d'un même geste n'ont pas la même boîte
## (l'arme balaie le cadre), et mesurer l'image en cours ferait GLISSER le personnage pendant qu'il frappe. La clé du
## carnet est l'image elle-même. Rend 0.0 quand rien n'est mesurable : l'appelant ne bouge rien.
static func decalage_du_corps(sprite: Node2D) -> float:
	return _mesure_du_corps(sprite).x


## La ligne des pieds, en pixels d'image.
##
## Tous les combattants se tiennent DEBOUT sur un sol plat : ce qui doit tomber au même endroit d'une classe à l'autre
## n'est pas le milieu du corps mais le BAS des pieds. Centrer les corps laissait deux figures de tailles différentes
## posées à des hauteurs différentes.
##
## Elle se lit sur les COLONNES DU CORPS, comme la largeur (voir `PART_DU_CORPS`), JAMAIS sur toute la boîte : une arme
## tenue descend parfois plus bas que les pieds et donnerait un sol trop bas, différent pour chaque arme.
##
## LE SENS EST CELUI DE L'ÉCRAN, comme pour la largeur : POSITIF veut dire « les pieds sont AU-DESSUS du centre », donc
## « descendre l'image pour les poser » ; la vignette ajoute la valeur telle quelle, multipliée par son échelle. Aucun
## changement de signe quand l'image est retournée : un miroir horizontal ne touche pas aux hauteurs.
static func decalage_vertical_des_pieds(sprite: Node2D) -> float:
	return _mesure_du_corps(sprite).y


## La mesure d'un combattant, pour les deux axes en une fois — faite une seule fois par image de repos, et retenue
## (voir `_corps_connus`) : deux combattants qui jouent la même planche partagent la même mesure.
static func _mesure_du_corps(sprite: Node2D) -> Vector2:
	if sprite == null:
		return Vector2.ZERO
	var image := _image_de_repos(sprite)
	if image == null:
		return Vector2.ZERO
	var cle := image.get_instance_id()
	# LA LIGNE DONNÉE SE REPOSE SUR LES DEUX CHEMINS, carnet ou pas : le carnet garde la mesure AUTOMATIQUE du dessin,
	# donc une relecture retomberait sinon sur l'ancienne valeur.
	if _corps_connus.has(cle):
		return _avec_la_ligne_donnee(sprite, image, _corps_connus[cle])
	var mesure := _mesurer_le_corps(image)
	_corps_connus[cle] = mesure
	return _avec_la_ligne_donnee(sprite, image, mesure)


## La ligne des pieds peut être *DONNÉE* par la série.
##
## Elle ne peut pas se deviner : sous les semelles il reste des pixels GRIS SOMBRES, de MÊME NATURE dans les deux cas —
## la hache du Warrior qui pend devant ses pieds, les bottes de fer d'un chevalier. Aucune couleur, aucune largeur,
## aucune clarté ne les sépare : c'est une différence de SENS, pas de teinte. LA LIGNE SE DEMANDE À LA SÉRIE (voir
## `GameConstants.LIGNE_DES_PIEDS`) ; la règle automatique ne sert que de repli.
##
## ELLE SE COMPTE DEPUIS LE BAS DU DESSIN, qui n'est pas le bas de la fenêtre : la mesure reste ainsi transposable et
## l'ancre de référence intacte.
static func _avec_la_ligne_donnee(sprite: Node2D, image: Texture2D, mesure: Vector2) -> Vector2:
	var ligne := _ligne_donnee(sprite)
	if ligne < 0.0:
		return mesure
	var dessin := image.get_image()
	if dessin == null:
		return mesure
	var bas_du_dessin := float(dessin.get_used_rect().end.y)
	return Vector2(mesure.x, image.get_size().y * 0.5 - (bas_du_dessin - ligne))


## La ligne de sol portée par la série, ou -1 quand la série ne la porte pas — valeur à part entière, pas un zéro :
## une ligne de 0 dit « les semelles touchent le bas du dessin », cas des chevaliers. Absente, la règle automatique
## décide (voir `_avec_la_ligne_donnee`).
static func _ligne_donnee(sprite: Node2D) -> float:
	if not (sprite is AnimatedSprite2D):
		return -1.0
	var series := (sprite as AnimatedSprite2D).sprite_frames
	if series == null or not series.has_meta(GameConstants.LIGNE_DES_PIEDS):
		return -1.0
	return float(series.get_meta(GameConstants.LIGNE_DES_PIEDS))


## L'image sur laquelle se mesure un combattant : le PREMIER dessin de son repos (voir `nom_de`, qui se rabat sur le
## premier clip quand la série n'a pas de repos). Une image fixe se mesure elle-même : elle n'a qu'un dessin.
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


## La mesure elle-même (voir `decalage_du_corps`) : le CENTRE de la silhouette pour la largeur, LA LIGNE DES PIEDS pour
## la hauteur, chacune ramenée au centre de la fenêtre.
## POSITIF en X : « le corps est à gauche du centre » (décaler l'image vers la droite) ; POSITIF en Y : « les pieds sont
## AU-DESSUS du centre » (descendre l'image). La mesure se donne en pixels d'image, comme la fenêtre.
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
	# LA BANDE SE COMPTE ENTIÈRE, PAS PAR SES INDICES : `(premiere + derniere) / 2` donne 62,5 pour une figure qui
	# remplit une fenêtre de 126 px (indices 0 à 125), là où son centre est 63. La colonne `derniere` fait un pixel de
	# large : elle compte donc pour un.
	var centre_du_corps := float(boite.position.x) + float(premiere + derniere + 1) * 0.5
	# 3. LA LIGNE DES PIEDS : le BAS de cette silhouette, dans les colonnes du corps et elles seules.
	# ON NE COMPTE JAMAIS TOUTE LA BOÎTE : une arme tenue descend parfois plus bas que les pieds et donnerait un sol
	# trop bas, différent selon l'arme.
	#
	# ET LA DERNIÈRE LIGNE OPAQUE N'EST PAS LES PIEDS : sous les semelles il reste toujours quelques lignes qui ne
	# sont pas le personnage — le trait noir du contour, l'ACIER de l'arme qui pend devant, l'OMBRE au sol (4 à 5 px
	# trop bas sur les quatre classes mesurées).
	#
	# CE QUI SÉPARE LES PIEDS DE CE QUI EST DESSOUS : LES PIEDS SONT EN COULEUR. Le tissu, le cuir et les bottes
	# portent une teinte ; l'acier, le trait et l'ombre ont une saturation NULLE. On garde donc la dernière ligne qui
	# porte encore LA MOITIÉ de la largeur colorée des jambes. LA LARGEUR DE RÉFÉRENCE SE PREND DANS LE BAS DU DESSIN,
	# jamais sur toute la figure : le plus large d'un combattant, ce sont ses épaules ou sa cape.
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
	# LA LIGNE DES PIEDS EST LE BORD DU BAS DE CETTE DERNIÈRE LIGNE, `+ 1` : la dernière ligne compte ENTIÈRE, et c'est
	# ce BORD qui touche le sol, pas son premier pixel.
	return Vector2(fenetre.x * 0.5 - centre_du_corps, fenetre.y * 0.5 - float(ligne_des_pieds))


## La boîte du dessin, en pixels d'image : la vignette tient LE DESSIN, pas la fenêtre de l'image.
##
## Une planche de combat du dépôt FE est une FENÊTRE bien plus large que le dessin qu'elle porte — 267×120 chez le
## chevalier à la lance pour une figure d'une trentaine de pixels. Tenir la fenêtre réservait donc à la figure la part
## des marges transparentes et le combattant apparaissait minuscule dans sa carte ; tenir le dessin lui rend toute la
## place, sans jamais la faire déborder.
##
## C'EST LA MÊME IMAGE DE REPOS que celle des décalages du corps (voir `_mesure_du_corps`), retenue de même. Rend
## `Vector2.ZERO` quand rien n'est mesurable : l'appelant se rabat sur la fenêtre de l'image.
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


## Part de hauteur qui définit le corps (voir `_mesurer_le_corps`) : une colonne appartient au corps quand sa plus haute
## suite de pixels atteint la MOITIÉ de la plus haute de la figure. C'est ce qui sépare le corps d'une arme tenue. La
## baisser réduirait la silhouette aux jambes ; la monter laisserait entrer la lame.
const PART_DU_CORPS: float = 0.5

## Le carnet des mesures, par image (voir `decalage_du_corps`) : une planche n'est mesurée qu'UNE fois par partie, et
## deux combattants qui jouent la même planche partagent la mesure.
static var _corps_connus: Dictionary = {}


## ==============================================================================
## LE CHOIX DU CLIP
## ==============================================================================

## Quel clip jouer pour cet état, dans cette série — les trois marches de la règle, dans l'ordre :
##   1. le NOM DE BASE, exactement (`hurt`, puis `touche`, puis `blesse`) — un clip précis a la priorité ;
##   2. sinon N'IMPORTE QUELLE VARIANTE de la famille, TIRÉE AU HASARD À CHAQUE FOIS (`attack2`, `attack3`,
##      `attack_griffes`…) : trois attaques déclarées font trois coups différents ;
##   3. sinon LE REPOS de la série quand elle en a un, puis LA PREMIÈRE ANIMATION : une créature à un seul clip
##      s'anime quand même.
##
## Rend `&""` quand il n'y a rien à jouer (série nulle ou vide) — l'appelant laisse alors son image tranquille.
## `rng` ne sert qu'à rendre un tirage REPRODUCTIBLE dans un test : en jeu, on ne le passe pas.
##
## `direction` est EN FIN DE LISTE EXPRÈS : une série sans `walk_haut` se rabat sur `walk`.
static func nom_de(
	serie: SpriteFrames, etat: StringName, rng: RandomNumberGenerator = null,
	direction: int = Direction.AUCUNE
) -> StringName:
	if serie == null:
		return &""
	# UNE ANIMATION SANS AUCUNE IMAGE NE COMPTE PAS — et il y en a TOUJOURS une : un `SpriteFrames` neuf arrive avec
	# une animation « default » VIDE. Sans ce filtre, une série à moitié réglée « jouerait » le vide.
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
	# `marche`. Un synonyme exact a déjà été rendu plus haut : il ne peut pas se retrouver ici.
	var variantes: Array[StringName] = []
	for nom in noms:
		for souhait in souhaits:
			if nom.begins_with(String(souhait)):
				variantes.append(StringName(nom))
				break
	if not variantes.is_empty():
		# Le tirage ne consomme le hasard GLOBAL que lorsqu'aucun `rng` n'est fourni.
		var tirage: int = randi_range(0, variantes.size() - 1) if rng == null else rng.randi_range(0, variantes.size() - 1)
		return variantes[tirage]

	# 3. LE REPOS DE LA SÉRIE, puis LA PREMIÈRE ANIMATION : une créature à un seul clip s'anime quand même.
	# LE REPOS PASSE AVANT : `get_animation_names()` rend les noms TRIÉS, donc l'ordre du .tres est perdu et c'était le
	# classement alphabétique qui décidait de la pose (un personnage n'ayant qu'un cycle de marche montrait sa MARCHE
	# ARRIÈRE pour frapper ou mourir).
	if etat != REPOS:
		for souhait in FAMILLES[REPOS]:
			if noms.has(String(souhait)):
				return StringName(souhait)
	# UNE RÉACTION QUE LA PLANCHE NE SAIT PAS JOUER NE SE JOUE PAS (voir ETATS_DE_REACTION) : la première animation de
	# la série serait `attack` (le Warrior porte ["attack", "attack_critical", "attack_missed", "dodge", "idle"]), donc
	# une esquive et une mort jouaient une ATTAQUE. `&""` veut dire « il n'y a rien à jouer » : l'appelant laisse son
	# image dans la pose où elle est.
	# LE REPOS, LUI, N'EST PAS ABANDONNÉ : sans pose d'attente il emprunte le premier clip, mais `jouer_sur`
	# l'IMMOBILISE sur sa première image (voir là-bas).
	if ETATS_DE_REACTION.has(etat):
		return &""
	return StringName(noms[0])


## Le nom de base d'un état, quel que soit le mot employé : `FAMILLES` est rangé PAR FAMILLE (« idle », « walk »…),
## et tout le monde n'appelle pas un état par son nom anglais.
##
## SANS CETTE TABLE, DEMANDER « repos » OU « marche » NE TROUVE RIEN : le moteur retombe alors sur la première
## animation de la série.
static func _souhaits_de(etat: StringName, direction: int = Direction.AUCUNE) -> Array:
	var souhaits: Array = []
	for famille in FAMILLES:
		if (FAMILLES[famille] as Array).has(etat):
			souhaits = FAMILLES[famille]
			break
	if souhaits.is_empty():
		souhaits = [etat]
	# LA DIRECTION PASSE EN PREMIER, MÊME AVANT LE NOM DE BASE : `walk_droite` gagne sur `walk`, sinon une planche qui
	# dessine les quatre sens ne montrerait jamais que le premier venu. `GAUCHE` se demande comme `DROITE` : c'est le
	# même dessin, retourné (voir `orienter`).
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


## Tourner une créature selon sa direction : `GAUCHE` est `DROITE` MIROIR, parce qu'une planche FE ne dessine qu'un
## côté — règle commune aux deux écrans. `AUCUNE`, `HAUT` et `BAS` remettent le miroir à zéro (une créature de dos
## n'est pas retournée).
static func orienter(sprite: AnimatedSprite2D, direction: int) -> void:
	if sprite == null or direction == Direction.AUCUNE:
		return
	sprite.flip_h = direction == Direction.GAUCHE


## La direction d'un pas sur une grille : `Vector2i` veut dire « +x = droite, +y = bas » sur le plateau comme dans
## toute grille de ce projet.
##
## UN PAS EN DIAGONALE DIT SON AXE LE PLUS FRANC : le chemin le plus court d'une grille commence souvent par une
## diagonale, et rendre `AUCUNE` pour un pas diagonal envoyait la marche dans le tirage au hasard des variantes
## (`walk_down`, `walk_up`, `walk_right`) et laissait `combat_tactical.directions_animees` sans direction.
##
## L'HORIZONTAL PASSE AVANT : un dessin de profil montre la foulée, et une diagonale équilibrée (autant en x qu'en y)
## prend donc le côté.
## `AUCUNE` NE RESTE QUE POUR UN PAS SUR PLACE : la règle garde alors la direction précédente.
static func direction_du_pas(depuis: Vector2i, vers: Vector2i) -> int:
	var pas := vers - depuis
	if pas == Vector2i.ZERO:
		return Direction.AUCUNE
	# LA COMPARAISON EST EN VALEUR ABSOLUE, donc elle vaut aussi pour un pas de plusieurs cases.
	if absi(pas.x) >= absi(pas.y):
		return Direction.DROITE if pas.x > 0 else Direction.GAUCHE
	return Direction.BAS if pas.y > 0 else Direction.HAUT


## Mettre un nœud dans cet état, et dire si on l'a fait. Rend `false` quand il n'y a rien à jouer (série absente) —
## l'appelant n'a alors rien à ajuster.
##
## UNE ANIMATION DÉJÀ EN COURS N'EST PAS RELANCÉE : deux coups de suite n'envoient pas le clip de douleur à zéro, et
## reposer `idle` ne fait pas sursauter la créature. C'est l'appelant qui décide du CHANGEMENT d'état.
static func jouer_sur(
	sprite: AnimatedSprite2D, etat: StringName, rng: RandomNumberGenerator = null,
	direction: int = Direction.AUCUNE
) -> bool:
	if sprite == null or sprite.sprite_frames == null:
		return false
	var nom := nom_de(sprite.sprite_frames, etat, rng, direction)
	if nom == &"":
		return false
	# ET LE MIROIR AVEC LE CLIP : demander la gauche à une planche qui ne dessine que la droite, c'est demander le même
	# dessin RETOURNÉ — les deux vont ensemble, ici, une fois pour les deux écrans.
	orienter(sprite, direction)
	if sprite.animation == nom and sprite.is_playing():
		return false
	# AU REPOS, UNE PLANCHE SANS POSE D'ATTENTE EMPRUNTE UNE IMAGE, ET ON L'IMMOBILISE : sans cela, le repli sur le
	# premier clip BOUCLE un coup et le combattant au repos mime une attaque en continu. Son image 0 le montre debout.
	sprite.play(nom)
	# LES REPOS ORIENTÉS SONT DE VRAIS REPOS : `idle_haut`, `idle_right`… sont ce que la DIRECTION demande (voir
	# `_souhaits_de`), donc une pose de repos dessinée sur PLUSIEURS images ne doit pas être clouée sur la première.
	# Le test est un PRÉFIXE, ce qui garde son sens au repli : un clip de marche ou d'attaque emprunté faute de repos
	# ne commence par aucun de ces mots.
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

## Le shader qui recolore le tissu, chargé une fois (voir `appliquer_la_palette`). Il ne touche qu'une FAMILLE de
## teinte et garde la saturation et la luminosité de chaque pixel, donc les ombres et les reflets survivent.
const SHADER_DE_LA_TEINTE: Shader = preload("res://Assets/Shaders/teinte_du_tissu.gdshader")


## Donner à ce sprite la couleur de tissu de sa fiche.
##
## C'EST LE SEUL ENDROIT QUI POSE CE MATÉRIAU : un écran ne connaît ni le shader ni la liste des palettes — il monte un
## sprite, puis demande ici qu'il prenne sa couleur. Deux écrans qui poseraient leur propre matériau finiraient par en
## montrer deux différents.
##
## ELLE SE RAPPELLE À CHAQUE (RE)MONTAGE : un pion reconstruit (changement d'arme, nouvelle rencontre) repart SANS
## matériau et perdrait sa couleur. Même règle que pour la série elle-même (voir `serie_de`).
##
## UN MATÉRIAU PAR SPRITE, JAMAIS PARTAGÉ : un `ShaderMaterial` est une RESSOURCE, donc partagée par référence — deux
## unités de palettes différentes écriraient leur couleur l'une chez l'autre.
##
## PALETTE « AUCUNE » (0, le défaut) OU HORS LISTE : le matériau est RETIRÉ (`null`), l'image reste celle du dépôt.
## ELLE PREND UN `CanvasItem`, ET PAS UN `Node2D` : un `Sprite2D` et un `TextureRect` portent tous deux un `material`.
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
