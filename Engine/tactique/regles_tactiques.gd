class_name ReglesTactiques
extends RefCounted

## ⭐⭐⭐ CE QU'UNE CRÉATURE APPORTE AU PLATEAU, ET DANS QUEL ORDRE ON JOUE (13 déc. 2026).
##
## Deux questions, et pas une de plus : ce que le plateau a besoin de savoir d'une fiche pour l'y poser et l'y
## faire marcher, et la FILE D'INITIATIVE — celle du crawler, mot pour mot.
##
## ⚠️ CE FICHIER NE CONNAÎT AUCUN ÉCRAN : ni le combat actuel, ni la scène tactique. C'est ce qui permet de
## l'éprouver sans monter quoi que ce soit, et c'est aussi ce qui fait que les deux écrans joueront le même
## jeu plutôt que deux ressemblances.

## ==============================================================================
## CE QUE LA FICHE DONNE AU PLATEAU
## ==============================================================================

## COMBIEN DE CASES CETTE CRÉATURE PARCOURT DANS SON TOUR (voir PlateauTactique.cases_accessibles).
##
## ⭐⭐ LA LECTURE VIT SUR LA FICHE (`FicheEntite.get_vitesse_cases_totale`) : sa vitesse déclarée, à défaut la
## valeur de départ du jeu, PLUS les cases que lui ajoutent ses objets, dons et états — c'est ainsi que
## « Hâte » allonge le pas de deux cases (17 déc. 2026). On ne lit donc JAMAIS le champ nu : une vitesse
## renforcée par un état doit se voir ici, et c'est le seul endroit qui décide du mouvement du plateau.
##
## ⚠️ ON NE PREND QUE LES CASES ENTIÈRES : une vitesse de 2,5 donne deux points de mouvement, parce qu'une
## demi-case ne fait pas un pas. Le jour où l'auteur voudra des demi-cases, c'est ici, et à un seul endroit.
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


## ⭐⭐⭐⭐⭐ LA CLASSE ET LA RACE QU'UNE FICHE DONNE AU PLATEAU (23 déc. 2026). Demandées par l'auteur pour les
## terrains qui ne se franchissent pas par tout le monde : « les classes/races autorisées à le franchir ».
##
## ⚠️⚠️ C'EST EXACTEMENT LE RÔLE DE `taille()` JUSTE AU-DESSUS : le plateau ne connaît AUCUNE fiche (sa doctrine,
## écrite en tête de `PlateauTactique` — il range des camps, des tailles et des énumérés, pas des créatures), donc
## c'est ici qu'une fiche se traduit en ce qu'il sait comparer. Un appelant qui pose un corps passe donc les trois
## ensemble (`taille`, `classe`, `race`) et n'a rien à décider lui-même.
##
## ⚠️ LE SILENCE VAUT LE MONSTRE ANONYME, comme sur `FicheEntite` : un corps qu'on ne peut pas décrire ne
## franchit pas un bois réservé aux elfes. Ne rien dire n'est pas une permission.
static func classe(creature: FicheEntite) -> GameConstants.Classes:
	if creature == null:
		return GameConstants.Classes.MONSTRE
	return creature.classe


static func race(creature: FicheEntite) -> GameConstants.Races:
	if creature == null:
		return GameConstants.Races.MONSTRE
	return creature.race


## ⭐⭐⭐ LES CASES QU'UNE FORME COUVRE, à partir de son ORIGINE (la case visée) et de son CÔTÉ en cases.
##
## C'est la lecture que ce projet fait des quatre formes de D&D 4e, à la demande de l'auteur (14 déc. 2026 :
## « single, blast, burst et wall (regarde la 4ème édition de d&d) »). Elle est écrite UNE fois, ici : l'écran
## qui surligne une zone et le pouvoir qui la frappe lisent donc la même, et le jour où l'une change, l'autre
## suit.
##
##   • SINGLE — la seule case visée ;
##   • BURST — un carré CENTRÉ sur la case visée : un burst 2 couvre deux cases dans chaque direction, donc un
##     carré de 5 × 5 (2 × taille + 1 de côté) ;
##   • BLAST — un carré de `taille` de côté, posé CONTRE le lanceur et s'étendant VERS la case visée : c'est la
##     « close blast 3 » de 4e, qui part de celui qui la lance. Sa largeur est centrée sur le lanceur ; pour un
##     côté pair elle penche d'une case du côté négatif — une convention, et une seule ;
##   • WALL — une LIGNE de `taille` cases, du lanceur vers la case visée, la première posée JUSTE À CÔTÉ de lui.
##
## ⚠️ UNE TAILLE DE 0 VEUT DIRE « je ne dis rien », la convention du projet : la forme retombe alors sur SINGLE,
## c'est-à-dire UNE case — exactement ce que faisait toute capacité avant que ces formes existent.
## ⚠️ RIEN N'EST ÉCRÊTÉ ICI : la règle rend les cases de la forme, même celles qui tombent hors du plateau.
## C'est l'écran, qui connaît la carte, qui garde ce qui s'y trouve (voir PlateauTactique.est_dans_la_carte) —
## une règle de grille n'a pas à savoir où la grille s'arrête, et c'est ce qui permet de l'éprouver seule.
@warning_ignore("integer_division")
static func cases_d_une_forme(
	forme: GameConstants.FormeDeZone,
	taille: int,
	origine: Vector2i,
	lanceur: Vector2i = Vector2i(-1, -1),
	direction: Vector2i = Vector2i.ZERO
) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if taille <= 0 or forme == GameConstants.FormeDeZone.SINGLE:
		cases.append(origine)
		return cases
	match forme:
		GameConstants.FormeDeZone.BURST:
			for y in range(origine.y - taille, origine.y + taille + 1):
				for x in range(origine.x - taille, origine.x + taille + 1):
					cases.append(Vector2i(x, y))
		GameConstants.FormeDeZone.EXPLOSION:
			# ⭐⭐⭐ LE RAYON, ET NON LE CARRÉ (15 déc. 2026, demande de l'auteur : les bursts « sont des
			# rectangles »). C'est le gabarit de la 4e : on part du carré du burst et on ABAT LES COINS, en ne
			# gardant que les cases dont le centre tombe dans le cercle (dx² + dy² <= taille²).
			# ⚠️⚠️ LA MARGE VIT DANS LES CONSTANTES (GameConstants.EXPLOSION_MARGE_DE_RAYON) : c'est le seul nombre
			# à tourner pour resserrer l'explosion, et l'auteur l'a demandé « à tester ». Le plancher `maxi(0, …)`
			# garantit que la case visée reste dedans, quelle que soit la marge.
			# ⚠️⚠️⚠️ LA MARGE ÉLARGIT, ELLE NE RESSERRE PLUS (16 déc. 2026, retour de l'auteur : « sur une explosion
			# je n'ai plus la longueur totale de la zone, il manque une case — elle ressemble presque à un blast »).
			# Elle se RETIRAIT du rayon au carré, et pour une zone de 6 cela donnait 36 − 2 = 34 : la case à 6 PILE
			# (36) était donc EXCLUE, et la ligne droite s'arrêtait à 5. C'est exactement la case qui manquait. Elle
			# s'AJOUTE maintenant : avec la même valeur, l'axe retrouve ses 6 cases et les coins restent abattus.
			# ⭐ LA MÉTHODE DE L'AUTEUR, ÉCRITE ICI POUR MÉMOIRE : « on dessine en cercle de taille cases de rayon et
			# seule les cases dont la zone est exposée à 50% ou plus dans le rayon sont comptées ». C'est ce que fait
			# le test du CENTRE (dx² + dy² <= rayon²) : une case dont le centre tombe à la distance du rayon est
			# couverte à peu près à moitié. La marge est là pour régler cet « à peu près ».
			# ⚠️ CE QUE CE CERCLE NE PEUT PAS DONNER, ET IL FAUT LE SAVOIR : sur une zone de 6, la diagonale s'arrête
			# à 4, jamais 5. La case (5,5) a son centre à 7,07 et son COIN LE PLUS PROCHE à 6,36 — donc AUCUNE part
			# d'elle n'est dans le cercle : ce n'est pas la formule qui la refuse, c'est la géométrie. Pour l'avoir,
			# il faut une marge d'au moins 14 (50 − 36), c'est-à-dire un cercle sensiblement plus large.
			# ⭐⭐⭐ LE RAYON SE MESURE AVEC LA DISTANCE DU PROJET (16 déc. 2026, décision de l'auteur : « il faut
			# standardiser la diagonale pour les types line, explosion et wall »). Une case est dans l'explosion quand
			# sa DISTANCE vaut au plus la taille — la même distance que les portées, le ciblage rouge et les
			# déplacements. La diagonale « coûte » donc 1,5 ici comme partout : sur une zone de 6, l'axe va à 6 et la
			# diagonale s'arrête à 4.
			# ⚠️⚠️ CE QUE ÇA RETIRE : le cercle euclidien (dx² + dy²) et SA MARGE
			# (GameConstants.EXPLOSION_MARGE_DE_RAYON) ne sont plus lus. Le calcul euclidien ne tombait juste que sur
			# les axes, et sa marge était un bricolage pour rattraper le bord ; la distance du projet, elle, est
			# celle de tout le reste — et une explosion qui parle la même langue que les portées vaut mieux qu'une
			# explosion qui a la sienne.
			for y in range(-taille, taille + 1):
				for x in range(-taille, taille + 1):
					var ecart := Vector2i(x, y)
					if PlateauTactique.distance(Vector2i.ZERO, ecart) <= taille:
						cases.append(origine + ecart)
		GameConstants.FormeDeZone.BLAST:
			var pas := _pas_d_une_direction(lanceur, origine)
			var debut := lanceur + pas
			if pas.x != 0 and pas.y != 0:
				# ⭐⭐ LE BLAST EN DIAGONALE (15 déc. 2026, demande de l'auteur : « 8 directions au lieu des 4 ») :
				# le carré reste DROIT et se pose sur le COIN — c'est le seul dessin qui touche le lanceur sans le
				# recouvrir et sans laisser de trou.
				# ⚠️⚠️ LE BIAIS QUI MARCHAIT SUR LES AXES NE MARCHE PLUS ICI, et l'essai l'a montré avant que ça
				# n'atteigne l'écran : « (dy, dx) » ne donne une perpendiculaire que si l'un des deux vaut zéro.
				# Sur une diagonale il rend le MÊME axe, le carré se replie et le lanceur se retrouve dans sa propre
				# zone — ce qu'aucune forme ne doit jamais faire.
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
			# ⭐⭐⭐ LE MUR SE POSE À DISTANCE, ET LA CASE VISÉE EST SON MILIEU (15 déc. 2026, décision de l'auteur :
			# « pour le mur oui on peut le poser à distance et la case visée doit représenter le "milieu" de la zone
			# (en utilisant taille de zone pour la taille du mur). Pour les effets partant du personnage on a line »).
			# ⚠️⚠️ C'EST UN DÉPLACEMENT, PAS UN AJOUT : le mur partait du lanceur, et un essai l'affirmait. C'est
			# l'auteur qui a tranché entre les deux, après que je lui ai posé la question — et l'essai le dit
			# maintenant à sa place. Le mur est donc ce qu'on POSE, la ligne ce qui PART de soi.
			# ⚠️ ET SEUL LE MUR ÉCOUTE LA DIRECTION IMPOSÉE : c'est lui qu'on fait pivoter au clic droit.
			var pas := _pas_d_une_direction(lanceur, origine, direction)
			# ⭐⭐⭐ LE MUR RACCOURCIT EN DIAGONALE LUI AUSSI (16 déc. 2026) : la longueur passe par la fonction
			# partagée, donc un mur de 6 posé en coin couvre moins de cases — et son MILIEU se recalcule avec, pour
			# que la case visée reste bien au centre de ce qu'on pose.
			var longueur := longueur_d_une_direction(taille, pas)
			var debut := origine - pas * (longueur / 2)
			for i in range(longueur):
				cases.append(debut + pas * i)
		GameConstants.FormeDeZone.LINE:
			# ⭐⭐ LA LIGNE PART DE SOI (l'auteur l'a listée parmi celles qui n'utilisent PAS range_squares : seuls
			# single, burst, wall et explosion s'en servent). Elle suit les huit directions, comme le cône et le
			# blast : la case visée ne donne que la DIRECTION, pas la distance.
			var pas := _pas_d_une_direction(lanceur, origine)
			# ⭐⭐⭐ LA LIGNE RACCOURCIT EN DIAGONALE (16 déc. 2026, standardisation demandée par l'auteur) : une
			# ligne de 6 tirée en coin ne porte pas à 6 cases mais à ce que vaut six points en diagonale.
			var longueur := longueur_d_une_direction(taille, pas)
			for i in range(1, longueur + 1):
				cases.append(lanceur + pas * i)
		GameConstants.FormeDeZone.CONE:
			# ⭐⭐⭐ LE CÔNE PART DE SOI (l'auteur : « blast et cone ont toujours leur origine au niveau du
			# personnage qui le lance ») et s'ouvre en s'éloignant : à la distance i, la largeur vaut i, donc le
			# cône à 90° du gabarit, dessiné en escalier. Les huit directions sont permises, comme pour le blast.
			# ⚠️⚠️⚠️ ET SA LARGEUR SE COMPTE SUR UNE VRAIE PERPENDICULAIRE, PAS SUR « (dy, dx) » : ce biais ne
			# marche que si l'un des deux composants vaut zéro — sur une diagonale il rend le MÊME axe, et le cône
			# se replie en UNE SEULE LIGNE. C'est exactement ce que la capture de l'auteur a montré le 15 déc. 2026,
			# et le défaut était déjà corrigé pour le blast sans l'être ici. On tourne donc d'un quart de tour :
			# (py, -px), qui donne bien (0,1) pour un pas vers la droite et (1,-1) pour un pas en diagonale.
			var pas := _pas_d_une_direction(lanceur, origine)
			var travers := Vector2i(pas.y, -pas.x)
			var en_diagonale: bool = pas.x != 0 and pas.y != 0
			# ⭐⭐⭐ LA LONGUEUR PASSE PAR LA FONCTION PARTAGÉE (16 déc. 2026, standardisation demandée par l'auteur) :
			# le cône, la ligne et le mur se raccourcissent en diagonale de la même façon, et il n'y a qu'un endroit
			# à changer si la règle bouge.
			var longueur := longueur_d_une_direction(taille, pas)
			for i in range(1, longueur + 1):
				var demi := i / 2
				for j in range(-demi, demi + 1):
					cases.append(lanceur + pas * i + travers * j)
					# ⭐⭐ ET ON BOUCHE LES TROUS (choix A de l'auteur, 16 déc. 2026) : en diagonale, le pas
					# perpendiculaire est un pas EN COIN, donc deux voisines de la bande ne se touchent que par un
					# angle et la forme se lit en POINTILLÉ — c'est ce que sa capture a montré. On ajoute la case du
					# COUDE qui les relie, et l'on prend celle des deux qui est la plus proche du lanceur, pour que la
					# bande s'épaississe VERS L'AXE et garde sa silhouette au lieu de baver d'un seul côté.
					if en_diagonale and j < demi:
						# ⚠️⚠️⚠️ LES DEUX COUDES POSSIBLES SONT « cell + (travers.x, 0) » ET « cell + (0, travers.y) », ET
						# J'AVAIS ÉCRIT −travers.x (16 déc. 2026) : le coude tombait donc du MAUVAIS CÔTÉ DU TROU, et la
						# dernière case d'un flanc se retrouvait DÉTACHÉE — mesuré, pas supposé : le cône de 6 laissait
						# (6, 2) sans aucune voisine par un côté. Les deux candidats touchent bien les DEUX cases de la
						# bande ; celui qu'on garde est celui des deux le plus proche du lanceur, pour que la bande
						# s'épaississe VERS L'AXE et garde sa silhouette au lieu de baver d'un seul côté.
						var coude_gauche := lanceur + pas * i + travers * j + Vector2i(0, travers.y)
						var coude_droite := lanceur + pas * i + travers * j + Vector2i(travers.x, 0)
						if PlateauTactique.distance(lanceur, coude_gauche) <= PlateauTactique.distance(lanceur, coude_droite):
							cases.append(coude_gauche)
						else:
							cases.append(coude_droite)
		_:
			cases.append(origine)
	return cases


## LE PAS D'UNE DIRECTION : la direction du lanceur vers la case visée, parmi les HUIT possibles — quatre droites
## et quatre diagonales. Toutes les formes qui partent DE soi en ont besoin (le blast, le cône, le mur, la ligne),
## et une seule fonction le dit pour toutes.
##
## ⭐⭐ LES DIAGONALES SONT PERMISES DEPUIS LE 15 DÉC. 2026 (demande de l'auteur : « la possibilité pour les blast
## et les cones de viser les diagonales, c'est-à-dire 8 directions au lieu des 4 actuelles »). Le tour est donc
## découpé en huit secteurs de 45° : la diagonale l'emporte dès qu'on s'écarte de moins de 22,5° de l'axe
## diagonal, soit quand les deux écarts restent dans un rapport de 0,414 (la tangente de 22,5°).
## ⭐ ET RIEN NE CHANGE POUR LES CLICS FRANCS : un clic tout droit reste tout droit. C'est ce qui garde les essais
## du mur verts sans les toucher — leurs deux cas (4 cases à droite, ou 1 à gauche pour 4 en bas) sont francs.
##
## ⚠️ Un clic SUR le lanceur n'a aucune direction : on prend alors l'axe des X vers la droite. Cela vaut mieux
## qu'une case vide ou qu'une erreur, et le cas ne se présente qu'à qui se vise soi-même.
## ⭐⭐⭐ LA LONGUEUR D'UNE FORME QUI S'ÉLOIGNE, EN DIAGONALE (16 déc. 2026, décision de l'auteur : « il faut
## standardiser la diagonale pour les types line, explosion et wall »). Un pas en coin vaut 1,5 — la règle de
## distance du PROJET, lue ici sur `PlateauTactique.distance` et nulle part ailleurs — donc la même taille porte
## moins loin. Le droit, lui, reste exactement son nombre de pas.
##
## ⚠️⚠️ ELLE SERT AU CÔNE, À LA LIGNE ET AU MUR, ET C'EST VOULU : ce sont les trois formes qui S'ÉLOIGNENT. Le burst
## et le blast n'y touchent pas, et l'auteur l'a dit : « on ne touche pas burst et blast qui sont spécifiques et
## simplement carré comme zones ».
##
## ⚠️ SI UN JOUR IL VEUT LA CASE DE TOLÉRANCE (une taille de 6 portant à 5 en diagonale au lieu de 4), C'EST ICI
## QUE ÇA SE DÉCIDE, une fois pour les trois, et jamais dans chaque forme.
static func longueur_d_une_direction(taille: int, pas: Vector2i) -> int:
	if pas.x == 0 or pas.y == 0:
		return taille
	var longueur := 0
	while longueur < taille and PlateauTactique.distance(Vector2i.ZERO, pas * (longueur + 1)) <= taille:
		longueur += 1
	return longueur


static func _pas_d_une_direction(
	lanceur: Vector2i, origine: Vector2i, direction: Vector2i = Vector2i.ZERO
) -> Vector2i:
	# ⭐⭐⭐ UNE DIRECTION IMPOSÉE L'EMPORTE (15 déc. 2026, demande de l'auteur : « pour le mur, il serait possible
	# d'activer le clic bouton droit afin de l'orienter dans les 8 directions, en le faisant pivoter à chaque
	# clic ? »). Le mur est la seule forme qui s'en sert : c'est la seule qu'on POSE — et une fois posée, on veut
	# pouvoir la tourner sans bouger la souris. Les formes qui PARTENT de soi (blast, cône, ligne) gardent leur
	# direction déduite du clic : elle découle de l'endroit où l'on vise, et la tourner serait une autre question.
	# ⚠️ Vecteur ZÉRO = « je ne dis rien » : la direction se déduit alors du lanceur et de la case visée, exactement
	# comme avant — c'est ce qui rend ce paramètre ADDITIF, et tous les essais déjà écrits restent vrais.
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
	# ⚠️ ENTIERS, PAS DE FLOTTANTS : on compare |dy| × 1000 à |dx| × 414 dans les deux sens. Le seuil est celui
	# des 22,5°, et le résultat est exactement reproductible (aucun arrondi de machine en chemin).
	if absi(ecart.y) * 1000 >= absi(ecart.x) * 414 and absi(ecart.x) * 1000 >= absi(ecart.y) * 414:
		return Vector2i(dx, dy)
	if absi(ecart.x) >= absi(ecart.y):
		return Vector2i(dx, 0)
	return Vector2i(0, dy)


## ⭐⭐⭐ LES HUIT DIRECTIONS, DANS L'ORDRE OÙ ON LES FAIT DÉFILER (15 déc. 2026) : c'est la table qui permet de
## faire PIVOTER un mur d'un huitième de tour à chaque clic droit. Elle vit ICI, avec la règle, une fois pour
## toutes — un écran qui la recopierait finirait par tourner dans l'autre sens que le jeu.
## ⚠️ L'index 0 n'est PAS « le nord » : c'est simplement l'ordre du tour, et un index de 0 veut dire « aucune
## direction imposée » dans cases_d_une_forme (la règle déduit alors du lanceur et de la case visée).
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


## L'IMAGE QUI LA REPRÉSENTE SUR LE PLATEAU : sa vue de dessus d'abord (`FicheEntite.sprite_tactique`), le
## sprite classique à défaut (`sprite`, celui des monstres du classeur), son portrait en dernier recours
## (`get_portrait()`, celui des héros et des créatures sans sprite).
##
## ⚠️ LA CHAÎNE VIT SUR LA FICHE (`FicheEntite.get_sprite_tactique()`), pas ici : ce relais existe pour que
## l'écran du plateau n'ait qu'un nom à connaître. La règle se change donc à un seul endroit.
## Nulle quand la fiche n'a rien — et un écran affiche alors son vide, comme partout.
## ⭐⭐⭐ LES TROIS FORMES QUI PARTENT DU LANCEUR — cône, ligne et blast (17 déc. 2026). Leur case visée ne donne
## qu'une DIRECTION : leur `range_squares` ne dit donc rien de la distance à laquelle elles touchent (voir
## `cases_d_une_forme` et `portee_effective_d_une_capacite`).
static func est_directionnelle(forme: GameConstants.FormeDeZone) -> bool:
	return (
		forme == GameConstants.FormeDeZone.CONE
		or forme == GameConstants.FormeDeZone.LINE
		or forme == GameConstants.FormeDeZone.BLAST
	)


## ⭐⭐⭐ JUSQU'OÙ PORTE UNE CAPACITÉ, ZONE COMPRISE (17 déc. 2026). Règle de l'auteur, mot pour mot : « on prend le
## range + 0.5*zone pour une attaque de zone en général sauf pour un cone/blast où on prend la zone et range = 0 ».
##
## ⚠️⚠️ LES FORMES DIRECTIONNELLES (cône, ligne, blast) sont à `taille_de_zone` : un cône de 4 menace à 4, quel que
## soit son `range_squares` — parce qu'il part du lanceur, comme le dit `cases_d_une_forme`.
## ⚠️ LES AUTRES ZONES se posent AUTOUR d'une case visée : elles débordent donc d'environ la moitié de leur côté
## (3 de côté débordent d'une case — la moitié, arrondie vers le bas).
## ⚠️ SINGLE n'a pas de zone : c'est sa portée en cases, et rien d'autre. Comme partout, une portée restée à 0
## (« je ne dis rien ») retombe sur la bande du combat classique, avec un minimum d'une case.
static func portee_effective_d_une_capacite(cap: FicheCapacite) -> int:
	if cap == null:
		return 0
	if est_directionnelle(cap.forme_de_zone):
		return maxi(0, cap.taille_de_zone)
	var portee := cap.range_squares
	if portee <= 0:
		portee = maxi(1, int(cap.portee))
	if cap.forme_de_zone == GameConstants.FormeDeZone.SINGLE:
		return portee
	return portee + int(cap.taille_de_zone / 2.0)


static func image_de(creature: FicheEntite) -> Texture2D:
	if creature == null:
		return null
	return creature.get_sprite_tactique()


## ==============================================================================
## LA FILE D'INITIATIVE (celle du crawler, mot pour mot)
## ==============================================================================

## L'ORDRE DU TOUR : tous les combattants, du plus vif au plus lent.
##
## ⭐⭐⭐ C'EST LA RÈGLE DU CRAWLER, DÉPLACÉE, PAS UNE SECONDE RÈGLE : l'écran de combat fait exactement ceci
## (`Scenes/Battle/combat.gd::_generer_ordre_initiative`, qui délègue maintenant). Le jet lui-même appartient
## au SYSTÈME de règles (`ReglesD20` : 1d20 + Dextérité + initiative ; `ReglesD100` : Agilité + une marge
## tirée de l'Agilité maximale) — cet écran-ci ne l'écrit pas, et le combat tactique non plus.
##
## ⚠️ `agilite_maximale` est la plus haute Agilité EN PRÉSENCE, tous camps confondus : le d100 en tire sa
## marge, le d20 l'ignore. Elle se calcule UNE fois pour tout le combat, ici.
##
## ⚠️ À VALEUR ÉGALE, L'ORDRE N'EST PAS GARANTI (le tri de Godot ne l'est pas), et c'est déjà le cas
## aujourd'hui en combat : deux créatures à la même initiative peuvent passer dans un ordre ou dans l'autre.
static func ordre_initiative(combattants: Array[FicheEntite], regles: ReglesCombat) -> Array[FicheEntite]:
	var tous: Array[FicheEntite] = []
	for combattant in combattants:
		if combattant != null:
			tous.append(combattant)

	# ⭐⭐⭐ UN SYSTÈME SANS INITIATIVE NE TRIE PAS (21 déc. 2026, mode stratégique : « pas d'initiative, le joueur
	# joue ses unités, ensuite l'adversaire joue ses unités »). La liste est rendue TELLE QUELLE, et c'est déjà
	# l'ordre voulu : `_tous_les_combattants` donne la troupe, ses invoqués, puis les groupes d'en face.
	#
	# ⚠️⚠️ ON NE COMPTE PAS SUR LE TRI POUR ÇA : le tri de Godot n'est PAS STABLE (voir l'avertissement plus bas),
	# donc une file où tous les jets valent 0 peut rendre n'importe quel ordre — et « le joueur d'abord » serait
	# alors une coïncidence. Rendre la liste reçue est la seule façon d'avoir un ordre PRÉVISIBLE.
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
