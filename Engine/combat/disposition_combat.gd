class_name DispositionCombat
extends RefCounted

## ==============================================================================
## OÙ POSER LES MONSTRES SUR LE FOND D'UN COMBAT
## ==============================================================================
##
## Une seule fonction, pure : on lui donne la zone de pose (voir ZoneDePoseCombat), la distance de
## chaque groupe, la taille de son sprite et la place que l'interface se réserve ; elle rend un
## rectangle d'écran par groupe, du plus PROCHE au plus lointain (slot 0 = le plus proche).
##
## Quatre idées gouvernent tout :
##
##   1. LA DISTANCE FAIT LA LIGNE. Les créatures d'une même distance forment une ligne.
##
##   2. LA LIGNE A SA GRILLE. Cette grille est découpée en COLONNES DISJOINTES, large chacune de
##      1/n de la grille. Deux créatures d'une même ligne ne peuvent donc pas se recouvrir, quelle
##      que soit leur taille : c'est une garantie de construction, pas une correction après coup.
##      La grille se prend à la profondeur du membre LE PLUS LOIN de la ligne : c'est le seul cadre
##      où tous les membres tiennent sans marcher sur les murs.
##
##   3. LE PROFIL FAIT LA FORME. Dans sa ligne, une créature recule plus ou moins selon sa colonne :
##      c'est le profil. Les ailes qui reculent donnent un V, le centre qui recule donne un V
##      inversé, et cinq colonnes ainsi profilées donnent le pentacle. Le profil ne change JAMAIS
##      la ligne d'une créature : une créature au contact reste au contact.
##
##   4. LA TAILLE VIENT DU SPRITE. Un sprite est dessiné à sa taille de fichier multipliée par la
##      perspective de sa profondeur : gros au premier plan, petit au fond. Le gabarit n'est pas une
##      constante d'affichage, c'est l'image qui le porte — redessiner un monstre plus grand, c'est
##      le rendre plus grand.
##
## Les créatures mortes ont disparu de la liste : recalculer la disposition suffit à faire avancer
## les survivants quand une ligne s'éclaircit. Aucun cas particulier à prévoir.
##
## ⚠️ Deux créatures de LIGNES différentes peuvent se chevaucher : c'est la perspective elle-même
## (une ligne lointaine est plus petite et plus resserrée, donc elle passe derrière celle du contact).
## C'est une occlusion, comme dans une vraie scène — pas un défaut de calcul. Ce qui est interdit,
## c'est qu'une créature disparaisse entièrement derrière une autre (voir le test).

## La proportion PSIV : un pixel de sprite vaut deux pixels d'écran. Les sprites du projet sont les
## originaux multipliés par trois, donc un humain de 54 px (162 px dans le fichier) s'affiche à
## 324 px sur un écran de 1080 — exactement la part de l'écran qu'il occupait dans Phantasy Star IV.
## C'est la taille que prend un sprite placé tout au premier plan (la profondeur 0).
const ECHELLE_REFERENCE := 2.0

## Les bandes de profondeur ouvertes à chaque distance, en fraction de la zone (0 = premier
## plan, 1 = fond). Elles ne se touchent PAS : c'est la lecture de la distance qui est en jeu.
##
## Un monstre du contact ne doit jamais se retrouver à la même profondeur — donc à la même taille —
## qu'un monstre de la ligne suivante, sinon la distance ne se lit plus du tout. D'où les trous :
## le contact tient dans les quinze premiers centièmes, la ligne moyenne commence à 0.35, la
## lointaine à 0.68. Mesuré : la ligne moyenne s'affiche à 60 % du contact, la lointaine à 38 %.
##
## La bande LONG s'arrête à 0.85 et non à 1.0 : au point de fuite la zone libre n'est plus haute
## que de 211 px sur 1080 — une créature y tomberait sous trente pixels, donc hors de portée du
## clic et de l'œil.
const BANDES: Dictionary = {
	GameConstants.Distance.CLOSE: Vector2(0.00, 0.15),
	GameConstants.Distance.MEDIUM: Vector2(0.35, 0.55),
	GameConstants.Distance.LONG: Vector2(0.68, 0.85),
}

## En dessous de trois créatures il n'y a pas de forme à dessiner : deux créatures se tiennent
## côte à côte, à la même profondeur.
const RECUL_SANS_FORME := 0.25
## Le recul d'une colonne de profil est BRIDÉ à cette fraction de sa bande : une aile de V recule
## d'un peu, pas d'un rang entier (sinon elle rejoint la ligne suivante en profondeur et en taille).
const RECUL_MAX_DU_PROFIL := 0.5
## Une créature seule et Énorme ou Gigantesque recule : collée à l'objectif, elle ne laisserait
## voir que son ventre.
const RECUL_DES_GROSSES := 0.85
## Une ligne d'une seule créature se décale légèrement quand elle n'est pas la première : sans ça
## elle se tiendrait exactement derrière celle du contact.
const DECALAGE_SEUL := 0.25

## Les deux profils de profondeur.
enum Profil {
	V,          ## les ailes reculent, le centre vient au contact
	V_INVERSE,  ## le centre recule, les ailes viennent au contact
}

## Part de la largeur d'une colonne qu'une créature occupe au maximum : ses quatre-vingt-quinze
## centièmes, le reste étant l'air entre deux voisines.
const PART_DE_COLONNE := 0.95

## Combien la DISTANCE multiplie la taille d'un sprite, par-dessus la perspective.
##
## ⚠️ La perspective seule ne suffit pas à LIRE une règle de jeu. Mesuré sans ces facteurs, dans un
## couloir : la ligne moyenne sortait à 82 % de la ligne du contact — parce que celle-ci est bridée
## par la largeur de ses colonnes, ce qui écrase le rapport. La distance est pourtant une information
## de combat (c'est elle qui dit qui est à portée de quoi) : elle doit se voir.
##
## Ces facteurs élargissent l'écart SANS toucher à la géométrie : les pieds restent sur le sol de
## leur profondeur, les colonnes restent disjointes. Seule la grandeur change. Résultat mesuré pour
## le cas de l'auteur (trois centaures au contact, deux sorciers à distance moyenne) :
## le contact à 1.00, la ligne moyenne à 0.61, la lointaine à 0.29.
const FACTEURS_DISTANCE: Dictionary = {
	GameConstants.Distance.CLOSE: 1.0,
	GameConstants.Distance.MEDIUM: 0.78,
	GameConstants.Distance.LONG: 0.62,
}


## ==============================================================================
## LA DISPOSITION
## ==============================================================================

## Rend un rectangle d'écran par groupe, du plus proche (indice 0, le slot 0) au plus lointain.
##
## Chaque entrée est un dictionnaire :
##   "index_groupe" : le rang du groupe dans les listes fournies ;
##   "profondeur"   : 0 au premier plan, 1 au fond ;
##   "rect"         : le rectangle de l'EMPLACEMENT entier, étiquette comprise ;
##   "rect_sprite"  : le rectangle du sprite seul (ce qui reste une fois l'étiquette enlevée).
##
## `echelle_fond` est la proportion à laquelle un sprite est dessiné (voir ECHELLE_REFERENCE).
## `rect_reserve` est la place que l'interface s'occupe déjà (le panneau des actions et le journal) :
## aucune créature n'y va.
static func calculer(
		zone: ZoneDePoseCombat,
		distances: Array[GameConstants.Distance],
		tailles_sprite: Array[Vector2],
		taille_ecran: Vector2,
		echelle_fond: float = ECHELLE_REFERENCE,
		rect_reserve: Rect2 = Rect2(),
		hauteur_etiquette: float = 30.0,
		gabarits: Array[GameConstants.Gabarit] = []
	) -> Array[Dictionary]:
	var nombre := distances.size()
	if nombre <= 0 or zone == null:
		return []

	# 1. Les lignes : une par distance, dans l'ordre du contact vers le fond.
	var lignes := {}
	for i in range(nombre):
		var cle := int(distances[i])
		if not lignes.has(cle):
			lignes[cle] = [] as Array[int]
		lignes[cle].append(i)
	var cles: Array = lignes.keys()
	cles.sort()

	# 2. Le profil de la rencontre : les ailes reculent (V), ou le centre recule (V inversé).
	var proches := 0
	for d in distances:
		if d == GameConstants.Distance.CLOSE:
			proches += 1
	var profil := Profil.V_INVERSE if (nombre >= 3 and proches * 2 < nombre) else Profil.V

	# 3. Les places, ligne par ligne. La GRILLE est COMMUNE : elle est prise à la profondeur du membre
	#    le plus loin de la ligne la plus proche — celle qui a le plus de place, donc les colonnes les
	#    plus larges. La ligne de CONTACT y pose ses colonnes, une par membre et centrées : c'est elle
	#    qui donne le rythme du combat. Chaque ligne du fond pose ensuite ses membres dans le PLUS
	#    GRAND TROU resté libre entre les sprites DÉJÀ POSÉS (voir _place_la_plus_libre) : elle ne
	#    peut donc pas se retrouver sous une créature du premier plan, et l'œil distingue deux rangs.
	var resultat: Array[Dictionary] = []
	var n_reference := 1
	var gauche_grille := 0.0
	var largeur_grille := 1.0
	# Ce que les créatures déjà placées occupent VRAIMENT à l'écran : la bande horizontale de leur
	# sprite, à leur taille d'affichage. C'est là-dessus que les lignes du fond se placent.
	var occupe: Array[Vector2] = []
	for rang_ligne in range(cles.size()):
		var ligne: Array = lignes[cles[rang_ligne]]
		var n := ligne.size()

		# Les profondeurs de la ligne : celle de chaque membre, puis le recul de sa colonne.
		var profondeurs: Array[float] = []
		for k in range(n):
			var index: int = ligne[k]
			var recul := RECUL_SANS_FORME
			if n >= 3:
				recul = _recul_de_la_colonne(profil, k, n)
			if nombre == 1 and not gabarits.is_empty():
				var g: GameConstants.Gabarit = gabarits[index]
				if g == GameConstants.Gabarit.ENORME or g == GameConstants.Gabarit.GIGANTESQUE:
					recul = RECUL_DES_GROSSES
			profondeurs.append(_profondeur(distances[index], recul))

		# La ligne la plus proche donne la grille de tout le monde.
		if rang_ligne == 0:
			n_reference = n
			var t_grille := 0.0
			for t in profondeurs:
				t_grille = maxf(t_grille, t)
			var cadre := zone.pour_profondeur(t_grille)
			gauche_grille = float(cadre["x_gauche"]) * taille_ecran.x
			var droite_grille := float(cadre["x_droite"]) * taille_ecran.x
			# Le panneau des actions occupe le HAUT DROIT de l'écran : la grille s'arrête devant lui.
			# ⚠️ On ne décale pas les créatures une par une : une créature poussée hors du panneau
			# sort de sa colonne et vient se poser sur sa voisine (mesuré : 100 % de superposition du
			# plus petit, et toute la moitié droite de la ligne tassée). C'est la GRILLE qui doit
			# s'arrêter — toutes les colonnes restent alors régulières, et personne n'est masqué.
			if rect_reserve.size.x > 0.0 and rect_reserve.position.y <= taille_ecran.y * 0.25:
				droite_grille = minf(droite_grille, rect_reserve.position.x)
			largeur_grille = maxf(1.0, droite_grille - gauche_grille)

		var colonnes := maxi(n, n_reference)
		var largeur_colonne := PART_DE_COLONNE * largeur_grille / float(colonnes)
		for k in range(n):
			var index: int = ligne[k]
			var t: float = profondeurs[k]
			# Si tailles_sprite est plus courte que distances (un appelant distrait), on ne plante
			# pas : on retombe sur une silhouette humaine ×3, la plus courante du catalogue.
			var taille: Vector2 = tailles_sprite[index] if index < tailles_sprite.size() else Vector2(114, 162)
			# La ligne du contact tient son rythme ; les lignes du fond prennent la place la plus
			# libre de ce qui reste, sans jamais se poser sous une créature plus proche — et dans
			# l'espace que leur propre profondeur leur laisse.
			var part := clampf((float(k) + 0.5) / float(colonnes), 0.05, 0.95)
			if rang_ligne > 0:
				var place := zone.pour_profondeur(t)
				var naturelle := _taille_naturelle(zone, t, taille, echelle_fond, distances[index])
				var cadre := Vector2(float(place["x_gauche"]) * taille_ecran.x,
					float(place["x_droite"]) * taille_ecran.x)
				part = _place_la_plus_libre(occupe, gauche_grille, largeur_grille, cadre, naturelle.y)
			var x_centre := gauche_grille + part * largeur_grille
			var entree := _placer(zone, t, x_centre, taille, taille_ecran, echelle_fond,
				rect_reserve, hauteur_etiquette, largeur_colonne, distances[index])
			entree["index_groupe"] = index
			resultat.append(entree)
			# Ce que cette créature occupe à l'écran : les suivantes se placeront autour d'elle.
			var pose: Rect2 = entree["rect_sprite"]
			occupe.append(Vector2(pose.position.x, pose.end.x))

	# 4. L'ordre des slots : du plus proche au plus lointain. C'est la règle du slot 0.
	resultat.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["profondeur"]) < float(b["profondeur"]))

	return resultat


## Le recul (0 = le début de la bande, 1 = sa fin) de la colonne `k` sur `n`, selon le profil.
## Au centre la colonne est au contact ; aux extrémités elle est au fond — ou l'inverse.
##
## ⚠️ Le recul est BRIDÉ par RECUL_MAX_DU_PROFIL : une aile de V recule d'un peu, pas d'un rang
## entier. Sans cette bride, la colonne extrême d'une ligne de trois atteignait la fin de sa bande,
## donc la profondeur de la ligne suivante — le centaure de droite se retrouvait à la taille d'un
## sorcier « à distance moyenne », et l'œil ne lisait plus qu'une seule ligne.
static func _recul_de_la_colonne(profil: Profil, k: int, n: int) -> float:
	var ecart := absf(2.0 * float(k) / float(n - 1) - 1.0)  # 0 au centre, 1 aux extrémités
	return (ecart if profil == Profil.V else 1.0 - ecart) * RECUL_MAX_DU_PROFIL


## La place la plus LIBRE de la grille pour la prochaine créature d'une ligne du fond, en part (0..1).
##
## C'est la règle qui remplace l'arithmétique des intervalles. Celle-ci tombait juste tant que chaque
## ligne profonde avait MOINS de membres que la ligne de contact ; au-delà, il ne restait aucun
## intervalle libre et les membres surnuméraires se posaient PILE sur la ligne de contact — mesuré :
## deux centaures au contact et deux à distance moyenne se superposaient à 100 %, invisibles et
## impossibles à viser. Ici la question a toujours une réponse : on prend le plus grand espace libre,
## même quand les créatures se serrent.
##
## Trois choses bornent la recherche, et les trois comptent :
##   • la GRILLE (`gauche`, `largeur`) : la même pour toutes les lignes ;
##   • le CADRE de la profondeur de la créature, et sa propre largeur (`largeur_sprite`) : un monstre
##     lointain ne peut pas regagner un trou du premier plan. Sans ce cadre, le ramener de force
##     finissait par le poser DANS le sprite du contact (mesuré : 100 % caché, sous le nez du cadre) ;
##   • ce que les créatures DÉJÀ posées occupent vraiment : la bande horizontale de leur sprite,
##     à leur taille d'affichage. Une créature deux fois plus large ferme deux fois plus de place.
static func _place_la_plus_libre(occupe: Array[Vector2], gauche: float, largeur: float,
		cadre: Vector2, largeur_sprite: float) -> float:
	var demi := largeur_sprite * 0.5
	var debut := maxf(gauche, cadre.x + demi)
	var fin := minf(gauche + largeur, cadre.y - demi)
	if fin <= debut:
		return clampf((debut - gauche) / maxf(1.0, largeur), 0.0, 1.0)
	var bandes := occupe.duplicate()
	bandes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var precedent := debut
	var meilleur_debut := debut
	var meilleure_largeur := -1.0e20
	for bande: Vector2 in bandes:
		var trou: float = bande.x - precedent
		if trou > meilleure_largeur:
			meilleure_largeur = trou
			meilleur_debut = precedent
		precedent = maxf(precedent, bande.y)
	var trou_final := fin - precedent
	if trou_final > meilleure_largeur:
		meilleure_largeur = trou_final
		meilleur_debut = precedent
	var centre := meilleur_debut + meilleure_largeur * 0.5
	return clampf((centre - gauche) / maxf(1.0, largeur), 0.0, 1.0)


## La profondeur (0 = premier plan, 1 = fond) d'une distance, `recul` étant la position dans sa
## propre bande : 0 = le début de la bande, 1 = sa fin.
static func _profondeur(distance: GameConstants.Distance, recul: float) -> float:
	var bande: Vector2 = BANDES.get(distance, Vector2(0.0, 1.0))
	return lerpf(bande.x, bande.y, clampf(recul, 0.0, 1.0))


## La taille « naturelle » d'un sprite à une profondeur : celle du fichier, remise à l'échelle de
## référence, puis réduite par la perspective de sa profondeur — et par le facteur de sa distance
## (voir FACTEURS_DISTANCE). À la profondeur 0 et au contact, elle vaut taille_sprite × echelle_fond.
##
## Rend (hauteur, largeur). EN UN SEUL ENDROIT : le placement s'en sert pour savoir quelle place une
## créature réclame (voir _place_la_plus_libre), et _placer pour la dessiner. Deux formules pour la
## même taille finiraient par diverger, et la place réservée ne serait plus la place occupée.
static func _taille_naturelle(zone: ZoneDePoseCombat, t: float, taille_sprite: Vector2,
		echelle_fond: float, distance: GameConstants.Distance) -> Vector2:
	var perspective := zone.echelle_pour_profondeur(t) / maxf(0.001, zone.echelle_pour_profondeur(0.0))
	var facteur_distance: float = FACTEURS_DISTANCE.get(distance, 1.0)
	var hauteur := maxf(1.0, taille_sprite.y) * echelle_fond * perspective * facteur_distance
	var aspect := maxf(0.05, taille_sprite.x / maxf(1.0, taille_sprite.y))
	return Vector2(hauteur, hauteur * aspect)


## Le rectangle d'une créature : ses pieds sur le sol de SA profondeur, son centre sur la colonne
## que la ligne lui a donnée, et sa taille celle de son sprite à cette profondeur.
static func _placer(zone: ZoneDePoseCombat, t: float, x_centre: float, taille_sprite: Vector2,
		taille_ecran: Vector2, echelle_fond: float, rect_reserve: Rect2,
		hauteur_etiquette: float, largeur_max: float,
		distance: GameConstants.Distance = GameConstants.Distance.CLOSE) -> Dictionary:
	var place := zone.pour_profondeur(t)
	var naturelle := _taille_naturelle(zone, t, taille_sprite, echelle_fond, distance)
	var hauteur := naturelle.x
	var largeur := naturelle.y

	# Les plafonds : sa colonne, et l'espace vertical de sa profondeur.
	var hauteur_libre := zone.hauteur_pour_profondeur(t) * taille_ecran.y
	var reduction := minf(1.0, minf(maxf(24.0, largeur_max) / largeur, maxf(24.0, hauteur_libre) / hauteur))
	largeur *= reduction
	hauteur *= reduction

	var y_sol := float(place["y_sol"]) * taille_ecran.y

	# La grille commune peut poser une créature lointaine hors de SON propre cadre — au fond, les
	# murs se resserrent. On la ramène entre ses murs plutôt que de la voir déborder sur le mur.
	var x_min := float(place["x_gauche"]) * taille_ecran.x + largeur * 0.5
	var x_max := float(place["x_droite"]) * taille_ecran.x - largeur * 0.5
	if x_max > x_min:
		x_centre = clampf(x_centre, x_min, x_max)

	var rect_sprite := Rect2(x_centre - largeur * 0.5, y_sol - hauteur, largeur, hauteur)
	var rect := Rect2(rect_sprite.position.x, rect_sprite.position.y - hauteur_etiquette,
		rect_sprite.size.x, rect_sprite.size.y + hauteur_etiquette)

	# Le panneau des actions n'est plus contourné ici : c'est la GRILLE qui s'arrête devant lui (voir
	# calculer). Décaler une créature pour la sortir du panneau la faisait sortir de sa colonne et la
	# posait sur sa voisine — le remède était pire que le mal.
	return {
		"index_groupe": 0,
		"profondeur": t,
		"rect": rect,
		"rect_sprite": rect_sprite,
	}
