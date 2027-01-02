class_name ReglesTactiques
extends RefCounted

## Ce qu'une créature apporte au plateau, et dans quel ordre on joue.
##
## Deux questions : ce que le plateau doit savoir d'une fiche pour l'y poser et l'y faire marcher, et la
## FILE D'INITIATIVE — celle du crawler, mot pour mot.
##
## Ce fichier ne connaît aucun écran : ni le combat actuel, ni la scène tactique. Les deux écrans jouent
## donc le même jeu plutôt que deux ressemblances.

## ==============================================================================
## CE QUE LA FICHE DONNE AU PLATEAU
## ==============================================================================

## Combien de cases cette créature parcourt dans son tour (voir PlateauTactique.cases_accessibles).
##
## La lecture vit sur la fiche (`FicheEntite.get_vitesse_cases_totale`) : sa vitesse déclarée, à défaut la
## valeur de départ du jeu, PLUS les cases que lui ajoutent ses objets, dons et états — c'est ainsi que
## « Hâte » allonge le pas de deux cases. Ne jamais lire le champ nu : c'est le seul endroit qui décide du
## mouvement du plateau.
##
## Seules les cases ENTIÈRES comptent : une vitesse de 2,5 donne deux points de mouvement, car une demi-case
## ne fait pas un pas.
static func points_de_mouvement(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	return creature.get_vitesse_cases_totale()


## LA PLACE QUE CETTE CRÉATURE OCCUPE SUR LA GRILLE, en cases — le gabarit de sa fiche (voir
## `GameConstants.cases_du_gabarit`, la seule table). Une créature sans fiche tient sur une case.
static func taille(creature: FicheEntite) -> Vector2i:
	if creature == null:
		return Vector2i.ONE
	return GameConstants.cases_du_gabarit(creature.gabarit)


## La classe, la race, le vol et la nage qu'une fiche donne au plateau : les terrains qui ne se franchissent pas
## par tout le monde les comparent.
##
## Même rôle que `taille()` juste au-dessus : le plateau ne connaît AUCUNE fiche (sa doctrine est écrite en
## tête de `PlateauTactique`), donc c'est ici qu'une fiche se traduit en ce qu'il sait comparer. Un appelant
## qui pose un corps passe donc tout ensemble (`taille`, `classe`, `race`, `can_fly`, `can_swim`).
##
## Le silence vaut le monstre anonyme et piéton, comme sur `FicheEntite` : un corps qu'on ne peut pas décrire
## ne franchit pas un bois réservé aux elfes, ni l'eau, ni un obstacle. Ne rien dire n'est pas une permission.
static func classe(creature: FicheEntite) -> GameConstants.Classes:
	if creature == null:
		return GameConstants.Classes.MONSTRE
	return creature.classe


static func race(creature: FicheEntite) -> GameConstants.Races:
	if creature == null:
		return GameConstants.Races.MONSTRE
	return creature.race


## Ce corps VOLE-t-il ? Traduction de `FicheEntite.can_fly` pour le plateau, même porte que `classe()`.
static func can_fly(creature: FicheEntite) -> bool:
	if creature == null:
		return false
	return creature.can_fly


## Ce corps NAGE-t-il ? Traduction de `FicheEntite.can_swim` pour le plateau, même porte que `can_fly()`.
static func can_swim(creature: FicheEntite) -> bool:
	if creature == null:
		return false
	return creature.can_swim


## Les cases qu'une forme couvre, à partir de son ORIGINE (la case visée) et de son CÔTÉ en cases.
##
## Lecture des quatre formes de D&D 4e, écrite une seule fois ici : l'écran qui surligne une zone et le
## pouvoir qui la frappe lisent la même règle.
##
##   • SINGLE — la seule case visée ;
##   • BURST — un carré CENTRÉ sur la case visée : un burst 2 couvre un carré de 5 × 5 (2 × taille + 1) ;
##     `largeur` (FicheCapacite.largeur_de_zone) en fait un RECTANGLE centré : la largeur totale est
##     `largeur` cases, la hauteur reste `2 × taille + 1` ; 0 garde le carré ;
##   • BLAST — un carré de `taille` de côté, posé CONTRE le lanceur et s'étendant VERS la case visée (la
##     « close blast 3 » de 4e). Sa largeur est centrée sur le lanceur ; pour un côté pair elle penche
##     d'une case du côté négatif ;
##   • WALL — une LIGNE de `taille` cases, du lanceur vers la case visée, la première posée JUSTE À CÔTÉ de
##     lui ; `largeur` l'épaissit (0 ou 1 = trait d'une case) ;
##   • LINE — une ligne qui PART du lanceur ; `largeur` l'épaissit comme le mur.
##
## Une taille de 0 veut dire « je ne dis rien » : la forme retombe sur SINGLE, une seule case. Rien n'est
## écrêté ici : c'est l'écran, qui connaît la carte, qui garde ce qui s'y trouve (voir
## PlateauTactique.est_dans_la_carte).
@warning_ignore("integer_division")
static func cases_d_une_forme(
	forme: GameConstants.FormeDeZone,
	taille: int,
	origine: Vector2i,
	lanceur: Vector2i = Vector2i(-1, -1),
	direction: Vector2i = Vector2i.ZERO,
	plateau: PlateauTactique = null,
	largeur: int = 0
) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if taille <= 0 or forme == GameConstants.FormeDeZone.SINGLE:
		cases.append(origine)
		return cases
	if plateau != null and plateau.est_hexagonale():
		return _cases_d_une_forme_hexagonale(forme, taille, origine, lanceur, direction, plateau, largeur)
	match forme:
		GameConstants.FormeDeZone.BURST:
			var largeur_burst := largeur_de_la_forme(forme, taille, largeur)
			var gauche := -int(largeur_burst * 0.5)
			for y in range(origine.y - taille, origine.y + taille + 1):
				for x in range(origine.x + gauche, origine.x + gauche + largeur_burst):
					cases.append(Vector2i(x, y))
		GameConstants.FormeDeZone.EXPLOSION:
			# Le RAYON, et non le carré : on part du carré du burst et on ABAT LES COINS, en ne gardant que les
			# cases dont la DISTANCE vaut au plus la taille — la distance du projet, la même que les portées, le
			# ciblage et les déplacements. La diagonale « coûte » donc 1,5 ici comme partout : sur une zone de 6,
			# l'axe va à 6 et la diagonale s'arrête à 4.
			for y in range(-taille, taille + 1):
				for x in range(-taille, taille + 1):
					var ecart := Vector2i(x, y)
					if PlateauTactique.distance_carree(Vector2i.ZERO, ecart) <= taille:
						cases.append(origine + ecart)
		GameConstants.FormeDeZone.BLAST:
			var pas := _pas_d_une_direction(lanceur, origine)
			var debut := lanceur + pas
			if pas.x != 0 and pas.y != 0:
				# Le blast en diagonale : le carré reste DROIT et se pose sur le COIN — le seul dessin qui touche
				# le lanceur sans le recouvrir et sans laisser de trou.
				# Le biais « (dy, dx) » ne donne une perpendiculaire que si l'un des deux vaut zéro ; sur une
				# diagonale il rend le MÊME axe, le carré se replie et le lanceur se retrouve dans sa propre zone.
				for a in range(taille):
					for b in range(taille):
						cases.append(debut + Vector2i(pas.x * a, pas.y * b))
			else:
				# Sur les axes, rien ne change : le carré se compte de part et d'autre du pas, centré au mieux.
				var travers := Vector2i(pas.y, pas.x)
				var gauche := -(taille / 2)
				for i in range(taille):
					for j in range(gauche, gauche + taille):
						cases.append(debut + pas * i + travers * j)
		GameConstants.FormeDeZone.WALL:
			# Le mur se pose À DISTANCE, et la case visée est son MILIEU : le mur est ce qu'on POSE, la ligne ce
			# qui PART de soi. Seul le mur écoute la direction imposée, c'est lui qu'on fait pivoter au clic droit.
			var pas := _pas_d_une_direction(lanceur, origine, direction)
			# Le mur raccourcit en diagonale lui aussi : la longueur passe par la fonction partagée, donc un mur
			# de 6 posé en coin couvre moins de cases, et son MILIEU se recalcule avec pour que la case visée
			# reste au centre de ce qu'on pose.
			var longueur := longueur_d_une_direction(taille, pas)
			var debut := origine - pas * (longueur / 2)
			var largeur_mur := largeur_de_la_forme(forme, taille, largeur)
			var gauche := -int(largeur_mur * 0.5)
			for i in range(longueur):
				var centre := debut + pas * i
				for j in range(gauche, gauche + largeur_mur):
					cases.append(centre + _decalage_perpendiculaire(pas, j))
		GameConstants.FormeDeZone.LINE:
			# La ligne PART DE SOI et suit les huit directions, comme le cône et le blast : la case visée ne
			# donne que la DIRECTION, pas la distance.
			var pas := _pas_d_une_direction(lanceur, origine)
			# La ligne raccourcit en diagonale : une ligne de 6 tirée en coin ne porte pas à 6 cases.
			var longueur := longueur_d_une_direction(taille, pas)
			var largeur_ligne := largeur_de_la_forme(forme, taille, largeur)
			var gauche := -int(largeur_ligne * 0.5)
			for i in range(1, longueur + 1):
				var centre := lanceur + pas * i
				for j in range(gauche, gauche + largeur_ligne):
					cases.append(centre + _decalage_perpendiculaire(pas, j))
		GameConstants.FormeDeZone.CONE:
			# Le cône PART DE SOI et s'ouvre en s'éloignant : à la distance i, la largeur vaut i, donc le cône
			# à 90° du gabarit, dessiné en escalier. Les huit directions sont permises, comme pour le blast.
			# Sa largeur se compte sur une VRAIE perpendiculaire, pas sur « (dy, dx) » : ce biais ne marche que
			# si l'un des deux composants vaut zéro, sinon le cône se replie en UNE SEULE LIGNE. On tourne donc
			# d'un quart de tour : (py, -px).
			var pas := _pas_d_une_direction(lanceur, origine)
			var travers := Vector2i(pas.y, -pas.x)
			var en_diagonale: bool = pas.x != 0 and pas.y != 0
			# La longueur passe par la fonction partagée : le cône, la ligne et le mur se raccourcissent en
			# diagonale de la même façon, il n'y a qu'un endroit à changer si la règle bouge.
			var longueur := longueur_d_une_direction(taille, pas)
			for i in range(1, longueur + 1):
				var demi := i / 2
				for j in range(-demi, demi + 1):
					cases.append(lanceur + pas * i + travers * j)
					# On bouche les trous : en diagonale, le pas perpendiculaire est un pas EN COIN, donc deux
					# voisines de la bande ne se touchent que par un angle et la forme se lit en POINTILLÉ. On
					# ajoute la case du COUDE qui les relie, prise du côté le plus proche du lanceur, pour que la
					# bande s'épaississe VERS L'AXE au lieu de baver d'un seul côté.
					if en_diagonale and j < demi:
						# Les deux coudes candidats sont « cell + (travers.x, 0) » et « cell + (0, travers.y) » :
						# tous deux touchent les cases de la bande, on garde le plus proche du lanceur. Le signe
						# compte : −travers.x plaçait le coude du mauvais côté du trou et détachait un flanc.
						var coude_gauche := lanceur + pas * i + travers * j + Vector2i(0, travers.y)
						var coude_droite := lanceur + pas * i + travers * j + Vector2i(travers.x, 0)
						if PlateauTactique.distance_carree(lanceur, coude_gauche) <= PlateauTactique.distance_carree(lanceur, coude_droite):
							cases.append(coude_gauche)
						else:
							cases.append(coude_droite)
		_:
			cases.append(origine)
	return cases


## La largeur effective d'une forme, en cases. `largeur` = 0 veut dire « comportement historique » :
## 1 case pour LINE et WALL, carré `2 × taille + 1` pour BURST. Seules ces trois formes écoutent la largeur.
@warning_ignore("integer_division")
static func largeur_de_la_forme(forme: GameConstants.FormeDeZone, taille: int, largeur: int) -> int:
	if forme == GameConstants.FormeDeZone.BURST:
		return maxi(1, largeur) if largeur > 0 else maxi(1, 2 * taille + 1)
	if forme == GameConstants.FormeDeZone.LINE or forme == GameConstants.FormeDeZone.WALL:
		return maxi(1, largeur)
	return 1


## Décalage d'une case sur `largeur` perpendiculairement à une ligne ou à un mur carré.
##
## Sur les axes, la perpendiculaire est un pas simple. En diagonale, un pas perpendiculaire direct (1, -1)
## saute une case et détache la bande : chaque degré de largeur est donc pris sur un côté ou sur l'autre
## avec un pas horizontal ou vertical, ce qui forme une bande pleine et sans trou.
static func _decalage_perpendiculaire(pas: Vector2i, j: int) -> Vector2i:
	if j == 0:
		return Vector2i.ZERO
	if pas.x == 0 or pas.y == 0:
		return Vector2i(pas.y, pas.x) * j
	if j > 0:
		return Vector2i(pas.x * j, 0)
	return Vector2i(0, pas.y * (-j))


## Le pas d'une direction : du lanceur vers la case visée, parmi les HUIT possibles — quatre droites et quatre
## diagonales. Toutes les formes qui partent DE soi en ont besoin (blast, cône, mur, ligne).
##
## Le tour est découpé en huit secteurs de 45° : la diagonale l'emporte dès qu'on s'écarte de moins de 22,5° de
## l'axe diagonal, soit un rapport de 0,414 entre les deux écarts. Un clic SUR le lanceur n'a aucune direction :
## on prend alors l'axe des X vers la droite.
##
## La longueur d'une forme qui s'éloigne : un pas en coin vaut 1,5 — la règle de distance du PROJET, lue sur
## `PlateauTactique.distance_carree` — donc la même taille porte moins loin ; le droit reste son nombre de pas. Elle
## sert au CÔNE, à la LIGNE et au MUR, les trois formes qui s'éloignent ; le burst et le blast, carrés, n'y
## touchent pas. Une case de tolérance en diagonale se déciderait ici, une fois pour les trois.
static func longueur_d_une_direction(taille: int, pas: Vector2i) -> int:
	if pas.x == 0 or pas.y == 0:
		return taille
	var longueur := 0
	while longueur < taille and PlateauTactique.distance_carree(Vector2i.ZERO, pas * (longueur + 1)) <= taille:
		longueur += 1
	return longueur


## Les formes sur une grille HEXAGONALE (mode TACTIQUE) : même esprit que les formes carrées,
## mais mesurées en hexagones (distance cubique) et orientées sur les six directions.
##   • BURST et EXPLOSION — tous les hexagones à `taille` anneaux ou moins autour de l'origine ;
##   • LINE — une ligne de `taille` hexagones partant du lanceur vers la case visée ;
##   • WALL — un mur de `taille` hexagones centré sur la case visée, orienté par `direction` ;
##   • BLAST — un bloc de `taille` de côté posé juste devant le lanceur ;
##   • CONE — un cône qui s'élargit en s'éloignant du lanceur.
static func _cases_d_une_forme_hexagonale(
	forme: GameConstants.FormeDeZone,
	taille: int,
	origine: Vector2i,
	lanceur: Vector2i,
	direction: Vector2i,
	plateau: PlateauTactique,
	largeur: int = 0
) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if taille <= 0 or forme == GameConstants.FormeDeZone.SINGLE:
		cases.append(origine)
		return cases
	@warning_ignore("integer_division")
	match forme:
		GameConstants.FormeDeZone.BURST:
			if largeur > 0:
				var largeur_burst := maxi(1, largeur)
				var gauche := -int(largeur_burst * 0.5)
				for dy in range(-taille, taille + 1):
					for j in range(gauche, gauche + largeur_burst):
						cases.append(origine + Vector2i(j, dy))
			else:
				for dy in range(-taille, taille + 1):
					for dx in range(-taille * 2, taille * 2 + 1):
						var cellule := Vector2i(origine.x + dx, origine.y + dy)
						if plateau.distance(origine, cellule) <= taille:
							cases.append(cellule)
		GameConstants.FormeDeZone.EXPLOSION:
			for dy in range(-taille, taille + 1):
				for dx in range(-taille * 2, taille * 2 + 1):
					var cellule := Vector2i(origine.x + dx, origine.y + dy)
					if plateau.distance(origine, cellule) <= taille:
						cases.append(cellule)
		GameConstants.FormeDeZone.LINE:
			var pas := plateau.hex_direction_vers(lanceur, origine)
			var travers := (pas + 1) % 6
			var largeur_ligne := maxi(1, largeur)
			var gauche := -int(largeur_ligne * 0.5)
			for i in range(1, taille + 1):
				var centre := plateau.hex_avancer(lanceur, pas, i)
				for j in range(gauche, gauche + largeur_ligne):
					cases.append(plateau.hex_avancer(centre, travers, j))
		GameConstants.FormeDeZone.WALL:
			var pas := plateau.hex_direction_vers(lanceur, origine, direction)
			var debut := plateau.hex_avancer(origine, pas, -(taille / 2))
			var travers := (pas + 1) % 6
			var largeur_mur := maxi(1, largeur)
			var gauche := -int(largeur_mur * 0.5)
			for i in range(taille):
				var centre := plateau.hex_avancer(debut, pas, i)
				for j in range(gauche, gauche + largeur_mur):
					cases.append(plateau.hex_avancer(centre, travers, j))
		GameConstants.FormeDeZone.BLAST:
			# Le blast hexagonal est un rectangle approximatif de `taille` rangées de `taille` hexagones,
			# posé juste devant le lanceur et CENTRÉ sur l'axe de visée. ⚠️ Un seul pas latéral oblique
			# (comme pour le cône) donnerait un parallélogramme penché : la rangée du haut partirait
			# d'un cran à droite. On projette donc chaque hexagone sur l'axe et sur sa perpendiculaire.
			var pas := plateau.hex_direction_vers(lanceur, origine)
			var centre := plateau.centre_en_pixels(lanceur)
			var vecteur_direction := (
				plateau.centre_en_pixels(plateau.hex_voisine(lanceur, pas)) - centre
			)
			var longueur_pas := vecteur_direction.length()
			var axe := vecteur_direction.normalized()
			var perpendiculaire := Vector2(-axe.y, axe.x)
			# Les rangées hexagonales sont espacées de √3 / 2 fois la largeur d'un hexagone.
			var espacement_lateral := 0.5 * PlateauTactique.RACINE_CARREE_DE_3 * longueur_pas
			var gauche := -(taille / 2)
			for dy in range(-taille * 2, taille * 2 + 1):
				for dx in range(-taille * 2, taille * 2 + 1):
					var cellule := Vector2i(lanceur.x + dx, lanceur.y + dy)
					if cellule == lanceur or plateau.distance(lanceur, cellule) > taille + 1:
						continue
					var ecart := plateau.centre_en_pixels(cellule) - centre
					var avance := ecart.dot(axe)
					if avance <= 0.01 or avance > float(taille) * longueur_pas + 0.01:
						continue
					var rang := roundi(ecart.dot(perpendiculaire) / espacement_lateral)
					if rang < gauche or rang >= gauche + taille:
						continue
					cases.append(cellule)
		GameConstants.FormeDeZone.CONE:
			# Le cône hexagonal est un SECTEUR de ±30° autour de la direction visée (un secteur de 60°),
			# limité à `taille` hexagones de distance : il est donc symétrique par rapport à son axe.
			# ⚠️ On ne peut pas élargir rangée par rangée avec un seul pas latéral : sur l'hexagone, ce
			# pas latéral oblique décale une extrémité vers la droite et l'autre vers la gauche, et le cône
			# penche d'un côté (les hexagones du haut se retrouvent un cran trop à droite).
			var pas := plateau.hex_direction_vers(lanceur, origine)
			var centre := plateau.centre_en_pixels(lanceur)
			var vecteur_direction := (
				plateau.centre_en_pixels(plateau.hex_voisine(lanceur, pas)) - centre
			)
			var cosinus_30 := 0.5 * PlateauTactique.RACINE_CARREE_DE_3
			for dy in range(-taille, taille + 1):
				for dx in range(-taille * 2, taille * 2 + 1):
					var cellule := Vector2i(lanceur.x + dx, lanceur.y + dy)
					if cellule == lanceur or plateau.distance(lanceur, cellule) > taille:
						continue
					var ecart := plateau.centre_en_pixels(cellule) - centre
					if ecart.dot(vecteur_direction) >= (
						ecart.length() * vecteur_direction.length() * cosinus_30 - 0.01
					):
						cases.append(cellule)
		_:
			cases.append(origine)
	return cases


static func _pas_d_une_direction(
	lanceur: Vector2i, origine: Vector2i, direction: Vector2i = Vector2i.ZERO
) -> Vector2i:
	# Une direction imposée l'emporte : le mur est la seule forme qui s'en sert, c'est la seule qu'on POSE — et
	# une fois posée, on veut pouvoir la tourner sans bouger la souris. Les formes qui PARTENT de soi (blast,
	# cône, ligne) gardent leur direction déduite du clic.
	# Vecteur ZÉRO = « je ne dis rien » : la direction se déduit alors du lanceur et de la case visée, ce qui
	# rend ce paramètre ADDITIF.
	if direction != Vector2i.ZERO:
		return direction
	var ecart := origine - lanceur
	if ecart == Vector2i.ZERO:
		return Vector2i(1, 0)
	var dx := 1 if ecart.x > 0 else -1
	var dy := 1 if ecart.y > 0 else -1
	if ecart.x == 0:
		return Vector2i(0, dy)
	if ecart.y == 0:
		return Vector2i(dx, 0)
	# ENTIERS, PAS DE FLOTTANTS : on compare |dy| × 1000 à |dx| × 414 dans les deux sens. Le seuil est celui
	# des 22,5°, et le résultat est exactement reproductible (aucun arrondi de machine en chemin).
	if absi(ecart.y) * 1000 >= absi(ecart.x) * 414 and absi(ecart.x) * 1000 >= absi(ecart.y) * 414:
		return Vector2i(dx, dy)
	if absi(ecart.x) >= absi(ecart.y):
		return Vector2i(dx, 0)
	return Vector2i(0, dy)


## Les huit directions, dans l'ordre où on les fait défiler : c'est la table qui permet de faire PIVOTER un mur
## d'un huitième de tour à chaque clic droit. Elle vit ici, avec la règle, une fois pour toutes — un écran qui
## la recopierait finirait par tourner dans l'autre sens que le jeu.
## L'index 0 n'est PAS « le nord » : c'est l'ordre du tour, et un vecteur nul veut dire « aucune direction
## imposée » dans cases_d_une_forme (la règle déduit alors du lanceur et de la case visée).
const PAS_DES_HUIT_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, 1),
	Vector2i(0, 1),
	Vector2i(-1, 1),
	Vector2i(-1, 0),
	Vector2i(-1, -1),
	Vector2i(0, -1),
	Vector2i(1, -1),
]


## L'image qui la représente sur le plateau : sa vue de dessus d'abord (`FicheEntite.sprite_tactique`), le
## sprite classique à défaut (`sprite`, celui des monstres du classeur), son portrait en dernier recours
## (`get_portrait()`). Nulle quand la fiche n'a rien — un écran affiche alors son vide.
## La chaîne vit sur la fiche (`FicheEntite.get_sprite_tactique()`), pas ici : ce relais existe pour que
## l'écran du plateau n'ait qu'un nom à connaître.
##
## Les trois formes qui PARTENT du lanceur — cône, ligne et blast. Leur case visée ne donne qu'une DIRECTION :
## leur `range_squares` ne dit donc rien de la distance à laquelle elles touchent (voir `cases_d_une_forme`
## et `portee_effective_d_une_capacite`).
static func est_directionnelle(forme: GameConstants.FormeDeZone) -> bool:
	return (
		forme == GameConstants.FormeDeZone.CONE
		or forme == GameConstants.FormeDeZone.LINE
		or forme == GameConstants.FormeDeZone.BLAST
	)


## Jusqu'où porte une capacité, ZONE COMPRISE : `range` + 0,5 × zone pour une attaque de zone ordinaire, et la
## seule zone (`range` = 0) pour un cône ou un blast.
##
## Les formes DIRECTIONNELLES (cône, ligne, blast) sont donc à `taille_de_zone` : un cône de 4 menace à 4, quel
## que soit son `range_squares`, parce qu'il part du lanceur (voir `cases_d_une_forme`).
## Les autres zones se posent AUTOUR d'une case visée : elles débordent d'environ la moitié de leur côté (3 de
## côté débordent d'une case, la moitié arrondie vers le bas).
## SINGLE n'a pas de zone : sa portée en cases, et rien d'autre. Une portée restée à 0 (« je ne dis rien »)
## retombe sur la bande du combat classique, avec un minimum d'une case.
## `taille_effective` (optionnelle) laisse le mode armée passer la taille RÉDUITE de moitié de sa
## zone (voir ReglesArmee.taille_de_zone_armee) : -1 = la taille écrite sur la fiche, comme avant.
static func portee_effective_d_une_capacite(cap: FicheCapacite, taille_effective: int = -1) -> int:
	if cap == null:
		return 0
	var taille := cap.taille_de_zone if taille_effective < 0 else taille_effective
	if est_directionnelle(cap.forme_de_zone):
		return maxi(0, taille)
	var portee := cap.range_squares
	if portee <= 0:
		portee = maxi(1, int(cap.portee))
	if cap.forme_de_zone == GameConstants.FormeDeZone.SINGLE:
		return portee
	return portee + int(taille / 2.0)


static func image_de(creature: FicheEntite) -> Texture2D:
	if creature == null:
		return null
	return creature.get_sprite_tactique()


## ==============================================================================
## LA FILE D'INITIATIVE (celle du crawler, mot pour mot)
## ==============================================================================

## L'ordre du tour : tous les combattants, du plus vif au plus lent.
##
## C'est la règle du crawler, déplacée : le jet lui-même appartient au SYSTÈME de règles (`ReglesD20` :
## 1d20 + Dextérité + initiative ; `ReglesD100` : Agilité + une marge tirée de l'Agilité maximale).
##
## `agilite_maximale` est la plus haute Agilité EN PRÉSENCE, tous camps confondus : le d100 en tire sa marge,
## le d20 l'ignore. Elle se calcule UNE fois pour tout le combat, ici.
##
## À valeur égale, l'ordre n'est pas garanti (le tri de Godot ne l'est pas) : deux créatures à la même
## initiative peuvent passer dans un ordre ou dans l'autre.
static func ordre_initiative(combattants: Array[FicheEntite], regles: ReglesCombat) -> Array[FicheEntite]:
	var tous: Array[FicheEntite] = []
	for combattant in combattants:
		if combattant != null:
			tous.append(combattant)

	# Un système sans initiative ne trie pas (mode stratégique) : la liste est rendue TELLE QUELLE, et c'est
	# déjà l'ordre voulu — `_tous_les_combattants` donne la troupe, ses invoqués, puis les groupes d'en face.
	#
	# On ne compte pas sur le tri pour ça : le tri de Godot n'est PAS STABLE (voir l'avertissement plus haut),
	# donc une file où tous les jets valent 0 peut rendre n'importe quel ordre. Rendre la liste reçue est la
	# seule façon d'avoir un ordre PRÉVISIBLE.
	if not regles.a_une_initiative():
		return tous

	var agilite_maximale := 0
	for c in tous:
		agilite_maximale = maxi(agilite_maximale, c.get_stat_totale("agilite"))

	var jets: Dictionary = {}
	for c in tous:
		jets[c] = regles.jet_initiative(c, agilite_maximale)

	tous.sort_custom(func(a, b): return jets[a] > jets[b])
	return tous
