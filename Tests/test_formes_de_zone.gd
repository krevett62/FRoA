extends Node

## ⭐⭐⭐ LES FORMES DE ZONE, ÉPROUVÉES SANS AUCUN ÉCRAN (14 déc. 2026).
##
## C'est la lecture que ce projet fait des quatre formes de D&D 4e — la demande de l'auteur : « pour la forme :
## single, blast, burst et wall (regarde la 4ème édition de d&d) ». Ces essais montent une origine et un lanceur
## à la main et COMPTENT : une forme est d'abord un nombre de cases, à un endroit précis.
##
## ⚠️ AUCUN FICHIER DU CATALOGUE N'EST OUVERT, aucune valeur du jeu n'est recopiée : les cases attendues sont
## écrites ici comme la GÉOMÉTRIE de la forme, jamais comme une donnée de l'auteur (qui n'en a encore écrit
## aucune). Et rien n'est sauvé.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Les cases d'une forme, rangées : deux formes qui couvrent la même zone se comparent alors sans dépendre de
## l'ordre dans lequel les cases ont été énumérées.
func _les_cases(
	forme: GameConstants.FormeDeZone, taille: int, origine: Vector2i, lanceur: Vector2i
) -> Array[Vector2i]:
	var cases := ReglesTactiques.cases_d_une_forme(forme, taille, origine, lanceur)
	cases.sort()
	return cases


func _rangees(cases: Array[Vector2i]) -> Array[String]:
	var texte: Array[String] = []
	for cellule in cases:
		texte.append("(%d,%d)" % [cellule.x, cellule.y])
	return texte


## ==============================================================================
## 1. LA RÈGLE DU ZÉRO : SANS TAILLE, UNE SEULE CASE
## ==============================================================================

## ⭐⭐⭐ C'EST ELLE QUI PROTÈGE TOUT L'EXISTANT : une capacité qui n'écrit pas de taille de zone — c'est-à-dire
## TOUTES aujourd'hui — vise une seule case, quelle que soit la forme déclarée. Sans cette règle, un « burst »
## écrit par distraction couvrirait neuf cases sur un sort qui n'en visait qu'une.
func test_sans_taille_la_forme_retombe_sur_une_case() -> void:
	_debut("Sans taille écrite, toute forme retombe sur une seule case")

	var zero := Vector2i.ZERO
	_egal(
		_les_cases(GameConstants.FormeDeZone.SINGLE, 0, Vector2i(3, 4), zero).size(), 1,
		"Une forme sans taille ne couvre qu'UNE case"
	)
	_egal(
		_les_cases(GameConstants.FormeDeZone.BURST, 0, Vector2i(3, 4), zero),
		_les_cases(GameConstants.FormeDeZone.SINGLE, 9, Vector2i(3, 4), zero),
		"…et un burst de taille 0 couvre EXACTEMENT ce qu'un single couvre : la case visée"
	)
	_egal(
		_les_cases(GameConstants.FormeDeZone.WALL, 0, Vector2i(3, 4), zero)[0], Vector2i(3, 4),
		"…y compris un mur : sans taille, il n'y a pas de ligne à tracer"
	)

	_fin("Sans taille écrite, toute forme retombe sur une seule case")


## ==============================================================================
## 2. LE BURST : UN CARRÉ CENTRÉ SUR LA CASE VISÉE
## ==============================================================================

## ⭐⭐⭐ UN BURST 2 COUVRE DEUX CASES DANS CHAQUE DIRECTION — donc 5 × 5, et non 4 × 4 : c'est la définition de
## la quatrième édition, et l'erreur d'un cran est l'erreur naturelle. On vérifie le NOMBRE, les COINS, et
## l'absence de ce qui est juste au-delà — un carré trop grand passerait sinon sans qu'on le voie.
func test_un_burst_est_un_carre_centre() -> void:
	_debut("Un burst couvre un carré centré sur la case visée")

	var centre := Vector2i(10, 8)
	var zero := Vector2i.ZERO
	var un := _les_cases(GameConstants.FormeDeZone.BURST, 1, centre, zero)
	_egal(un.size(), 9, "Un burst 1 couvre 3 × 3 = 9 cases")
	_verifier(un.has(centre), "…dont la case visée elle-même")
	_verifier(un.has(centre + Vector2i(1, 1)), "…et ses quatre coins")
	_verifier(un.has(centre + Vector2i(-1, -1)), "…des deux côtés")
	_verifier(
		not un.has(centre + Vector2i(2, 0)),
		"…mais PAS la case qui est à deux : un burst n'est pas un disque qui déborde"
	)

	var deux := _les_cases(GameConstants.FormeDeZone.BURST, 2, centre, zero)
	_egal(deux.size(), 25, "Un burst 2 couvre 5 × 5 = 25 cases : deux cases dans CHAQUE direction")

	_fin("Un burst couvre un carré centré sur la case visée")


## ==============================================================================
## 3. LE BLAST : UN CARRÉ POSÉ CONTRE LE LANCEUR
## ==============================================================================

## ⭐⭐⭐ LE BLAST PART DE SOI, ET VA VERS LA CASE VISÉE : c'est ce qui le distingue du burst, qui est centré sur
## le clic. On vérifie donc les cases EXACTES — le carré touche le lanceur, il est du bon côté, et il ne le
## recouvre pas.
func test_un_blast_part_du_lanceur_vers_la_case_visee() -> void:
	_debut("Un blast est un carré posé contre le lanceur, du côté de la case visée")

	var lanceur := Vector2i(5, 5)
	var loin := Vector2i(9, 5)
	var cases := _les_cases(GameConstants.FormeDeZone.BLAST, 2, loin, lanceur)

	_egal(cases.size(), 4, "Un blast 2 couvre 2 × 2 = 4 cases")
	_egal(
		_rangees(cases).size(), 4,
		"…et chacune est une case à part (aucun doublon)"
	)
	_verifier(
		cases.has(Vector2i(6, 5)) and cases.has(Vector2i(6, 4)),
		"Il commence JUSTE À CÔTÉ du lanceur, du côté où l'on a cliqué"
	)
	_verifier(
		cases.has(Vector2i(7, 5)) and cases.has(Vector2i(7, 4)),
		"…et s'étend VERS la case visée, pas derrière soi"
	)
	_verifier(not cases.has(lanceur), "Le lanceur n'est jamais dans sa propre zone")

	_fin("Un blast est un carré posé contre le lanceur, du côté de la case visée")


## ==============================================================================
## 4. LE MUR : CE QU'ON POSE, À LA DISTANCE QU'ON VEUT
## ==============================================================================

## ⭐⭐⭐ LE MUR SE POSE À DISTANCE, ET LA CASE VISÉE EN EST LE MILIEU (15 déc. 2026, décision de l'auteur : « pour
## le mur oui on peut le poser à distance et la case visée doit représenter le "milieu" de la zone, en utilisant
## taille de zone pour la taille du mur. Pour les effets partant du personnage on a line »). Il ne part donc plus
## du lanceur : c'est la LIGNE qui fait cela, et les deux ne se confondent plus — l'un se pose, l'autre jaillit.
## ⚠️⚠️ CET ESSAI A ÉTÉ ROUGE AVANT D'ÊTRE VERT, et c'est ce qui compte : il affirmait l'ancienne règle, il a dit
## exactement ce qui changeait (« attendu (6,5),(7,5),(8,5), obtenu (8,5),(9,5),(10,5) »), et c'est l'auteur qui a
## tranché entre les deux. Un essai mis à jour sans avoir rougi ne prouverait rien.
func test_un_mur_se_pose_a_distance_et_la_case_visee_en_est_le_milieu() -> void:
	_debut("Un mur se pose à distance, et la case visée en est le milieu")

	var lanceur := Vector2i(5, 5)

	var vers_la_droite := _les_cases(GameConstants.FormeDeZone.WALL, 3, Vector2i(9, 5), lanceur)
	_egal(
		_rangees(vers_la_droite),
		["(8,5)", "(9,5)", "(10,5)"] as Array[String],
		"Un mur de 3 posé sur (9,5) occupe une case avant, la case visée, une case après"
	)
	_verifier(
		vers_la_droite.has(Vector2i(9, 5)),
		"…et la case VISÉE est dedans : c'est elle qui donne le milieu"
	)
	_verifier(
		not vers_la_droite.has(lanceur),
		"…donc le mur ne touche plus le lanceur : il est POSÉ, il ne part pas de lui"
	)

	# ⚠️ CE CLIC EST À GAUCHE *ET* PLUS BAS, mais l'écart est FRANC (1 contre 4) : la direction est donc le Y, et
	# le mur descend. C'est ce qui prouve que la direction n'est pas « la première case venue ».
	var vers_le_bas := _les_cases(GameConstants.FormeDeZone.WALL, 2, Vector2i(4, 9), lanceur)
	_egal(
		_rangees(vers_le_bas),
		["(4,8)", "(4,9)"] as Array[String],
		"Un mur de 2 posé sur (4,9) descend : une case avant, la case visée"
	)

	_fin("Un mur se pose à distance, et la case visée en est le milieu")


## ⭐⭐⭐ L'EXPLOSION ATTEINT SA LONGUEUR (16 déc. 2026, retour de l'auteur : « sur une explosion je n'ai plus la
## longueur totale de la zone, il manque une case — elle ressemble presque à un blast »). La marge se RETIRAIT du
## rayon au carré, donc une zone de 6 s'arrêtait à 5 en ligne droite : une case de moins que la taille demandée.
##
## ⚠️ CET ESSAI NE FIXE AUCUN NOMBRE DE LA MARGE, et c'est voulu : il exige seulement que la ligne droite aille
## jusqu'à `taille`, ce qui doit rester vrai quelle que soit la valeur que l'auteur donne à son bouton.
func test_une_explosion_atteint_sa_taille_en_ligne_droite() -> void:
	_debut("Une explosion atteint sa taille en ligne droite, et pas au-delà")

	var centre := Vector2i(10, 8)
	var zero := Vector2i.ZERO
	for taille in [2, 3, 6]:
		var cases := _les_cases(GameConstants.FormeDeZone.EXPLOSION, taille, centre, zero)
		_verifier(
			cases.has(centre + Vector2i(taille, 0)),
			"Une explosion de %d atteint sa case %d en ligne droite" % [taille, taille]
		)
		_verifier(cases.has(centre - Vector2i(taille, 0)), "…et dans le sens opposé")
		_verifier(cases.has(centre + Vector2i(0, taille)), "…et sur l'autre axe")
		_verifier(cases.has(centre - Vector2i(0, taille)), "…dans les quatre sens")
		_verifier(
			not cases.has(centre + Vector2i(taille + 1, 0)),
			"…et pas PLUS LOIN que sa taille"
		)
		_verifier(
			not cases.has(centre + Vector2i(taille, taille)),
			"…tandis que le COIN reste abattu : c'est ce qui la sépare d'un burst"
		)

	_fin("Une explosion atteint sa taille en ligne droite, et pas au-delà")


## ==============================================================================
## 5. LE CÔNE, LA LIGNE, ET L'EXPLOSION (15 déc. 2026, demandes de l'auteur)
## ==============================================================================

## ⭐⭐⭐ LE CÔNE PART DE SOI ET S'OUVRE : c'est ce qui le distingue du burst, qui est posé sur la case visée. On
## vérifie trois choses ensemble — il commence À CÔTÉ du lanceur, il s'élargit en s'éloignant, et sa largeur est
## BORNÉE (sinon ce serait un triangle qui bave).
func test_un_cone_part_du_lanceur_et_s_ouvre() -> void:
	_debut("Un cône part du lanceur et s'ouvre en s'éloignant")

	var lanceur := Vector2i(5, 5)
	var loin := Vector2i(9, 5)
	var cases := _les_cases(GameConstants.FormeDeZone.CONE, 3, loin, lanceur)

	_egal(cases.size(), 7, "Un cône de 3 couvre 1 + 3 + 3 = 7 cases")
	_verifier(not cases.has(lanceur), "Le lanceur n'est jamais dans son propre cône")
	_verifier(cases.has(Vector2i(6, 5)), "Il commence JUSTE À CÔTÉ du lanceur, du côté visé")
	_verifier(
		cases.has(Vector2i(8, 4)) and cases.has(Vector2i(8, 6)),
		"…et il s'OUVRE : au bout, il est plus large qu'au départ"
	)
	_verifier(
		not cases.has(Vector2i(8, 3)),
		"…mais sa largeur est bornée : le cône ne bave pas sur le côté"
	)

	_fin("Un cône part du lanceur et s'ouvre en s'éloignant")


## ⭐⭐⭐ LE CÔNE EN DIAGONALE (15 déc. 2026) : sa capture montrait une LIGNE au lieu d'un cône — le MÊME défaut que
## le blast, laissé ici par mégarde. La largeur se comptait sur « (dy, dx) », qui n'est une perpendiculaire que si
## l'un des deux composants vaut zéro. On vérifie donc que le cône s'ouvre DES DEUX CÔTÉS de la diagonale.
func test_un_cone_en_diagonale_s_ouvre_au_lieu_de_faire_une_ligne() -> void:
	_debut("Un cône en diagonale s'ouvre des deux côtés, au lieu de faire une ligne")

	var lanceur := Vector2i(5, 5)
	var coin := Vector2i(8, 8)
	var cases := _les_cases(GameConstants.FormeDeZone.CONE, 3, coin, lanceur)

	_verifier(
		cases.has(Vector2i(6, 8)) and cases.has(Vector2i(8, 6)),
		"Il s'ouvre DES DEUX CÔTÉS de la diagonale : une ligne n'aurait que son axe"
	)
	_verifier(
		cases.has(Vector2i(6, 6)),
		"…et il commence juste à côté du lanceur, par la diagonale"
	)
	_verifier(not cases.has(lanceur), "Le lanceur n'est jamais dans son propre cône")

	# ⭐⭐⭐ LA BANDE EST PLEINE, ET C'EST LE DÉFAUT QUE L'ANCIEN ESSAI NE POUVAIT PAS VOIR (16 déc. 2026) : il
	# sondait des cases SYMÉTRIQUES autour de l'axe — de quoi vérifier que le cône s'OUVRE, jamais qu'il est PLEIN.
	# Or en diagonale, un pas perpendiculaire est un pas EN COIN : les cases de la bande ne se touchent que par un
	# angle, et le dessin se lit en pointillé. C'est ce que la capture de l'auteur a montré, et sa décision est de
	# BOUCHER les trous. On sonde donc l'INTÉRIEUR de la bande, entre l'axe et le flanc.
	var plein := _les_cases(GameConstants.FormeDeZone.CONE, 3, lanceur + Vector2i(3, 3), lanceur)
	_verifier(
		plein.has(lanceur + Vector2i(2, 1)) and plein.has(lanceur + Vector2i(1, 2)),
		"…et la bande est PLEINE : les cases du coude, entre l'axe et les flancs, ne manquent pas"
	)

	# ⭐⭐⭐ ET EN DIAGONALE LE CÔNE EST PLUS COURT (16 déc. 2026, décision de l'auteur) : « on est en diagonale du
	# coup il faut recalculer la longueur maxi […] avec le calcul diagonale = 1.5 (arrondi à l'inférieur) ». Chaque
	# pas en coin coûte 1,5, donc la même taille porte moins loin — c'est la règle de distance du projet, et elle se
	# lit ICI et nulle part ailleurs. ⚠️ L'ESSAI NE FIXE PAS LE NOMBRE DE CASES : il vérifie que la diagonale
	# s'arrête AVANT la taille demandée, et qu'elle va quand même à mi-chemin — ce qui reste vrai quelle que soit
	# la valeur exacte que l'auteur voudra, et ce qui rougirait si la diagonale reprenait la longueur du droit.
	var long := _les_cases(GameConstants.FormeDeZone.CONE, 6, lanceur + Vector2i(6, 6), lanceur)
	_verifier(long.has(lanceur + Vector2i(3, 3)), "Un cône de 6 en diagonale va au moins à mi-chemin")
	_verifier(
		not long.has(lanceur + Vector2i(6, 6)),
		"…et il s'ARRÊTE AVANT la taille demandée : en coin, une case coûte 1,5"
	)

	# ⭐⭐⭐ AUCUNE CASE DÉTACHÉE (16 déc. 2026) : c'est l'assertion qui manquait à tout ce fichier, et elle a été
	# trouvée par la MESURE, pas à l'œil — un cône de 6 laissait la case (6,2), le bout d'un flanc, sans aucune
	# voisine par un côté. Elle balaie donc les huit tailles, et refuse toute case qui n'a pas d'voisine
	# orthogonale. ⚠️ Une forme dont une case ne touche le reste par AUCUN côté n'est pas une forme : c'est un point
	# perdu au milieu du plateau, et aucune capture ne le montre franchement — seul un comptage le dit.
	for une_taille in range(3, 9):
		var une_forme := _les_cases(
			GameConstants.FormeDeZone.CONE, une_taille, lanceur + Vector2i(une_taille, une_taille), lanceur
		)
		for une_case in une_forme:
			var touche := false
			for pas_voisin in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if une_forme.has(une_case + pas_voisin):
					touche = true
					break
			_verifier(
				touche,
				"Aucune case du cône de %d n'est détachée (coupable : %s)" % [
					une_taille, str(une_case - lanceur)
				]
			)

	_fin("Un cône en diagonale s'ouvre des deux côtés, au lieu de faire une ligne")


## ⭐⭐⭐ LE MUR QU'ON FAIT PIVOTER (15 déc. 2026, demande de l'auteur : « pour le mur, il serait possible
## d'activer le clic bouton droit afin de l'orienter dans les 8 directions, en le faisant pivoter à chaque clic ? »).
## La règle accepte donc une direction IMPOSÉE, et elle l'emporte sur celle que le clic suggérait : c'est ce qui
## permet de poser un mur EN COIN en visant tout droit, ce qu'aucun clic ne permettrait.
func test_un_mur_accepte_une_direction_imposee() -> void:
	_debut("Un mur accepte une direction imposée, qui l'emporte sur le clic")

	var lanceur := Vector2i(5, 5)
	# ⚠️ ON VISE TOUT DROIT, vers la droite : sans direction imposée, le mur serait horizontal.
	var vise_tout_droit := Vector2i(9, 5)

	var impose := ReglesTactiques.PAS_DES_HUIT_DIRECTIONS[1]
	_egal(impose, Vector2i(1, 1), "La deuxième des huit directions est la diagonale descendante")

	var cases := ReglesTactiques.cases_d_une_forme(
		GameConstants.FormeDeZone.WALL, 3, vise_tout_droit, lanceur, impose
	)
	cases.sort()
	# ⚠️⚠️ DEUX CASES EN DIAGONALE, ET NON TROIS (16 déc. 2026, standardisation demandée par l'auteur) : un mur de
	# 3 posé en coin ne couvre que ce que trois points achètent en diagonale — et la troisième case coûterait 4.
	# L'assertion a été VUE ROUGE avant d'être mise à jour (« attendu : ["(8,4)", "(9,5)", "(10,6)"], obtenu :
	# ["(8,4)", "(9,5)"] »), et c'est ce reçu qui prouve que la règle est bien passée par le mur.
	# ⚠️ ET LE « MILIEU » N'EXISTE PLUS QUAND LA LONGUEUR EST PAIRE : sur deux cases, la case visée est une
	# EXTRÉMITÉ. Sa règle ne peut pas être tenue à la lettre pour un mur de longueur paire — c'est la diagonale qui
	# la raccourcit, pas un choix de ma part, et l'assertion juste en dessous continue de dire qu'elle est dedans.
	_egal(
		_rangees(cases),
		["(8,4)", "(9,5)"] as Array[String],
		"Le mur suit la direction IMPOSÉE, en diagonale, et il est plus court"
	)
	_verifier(
		cases.has(vise_tout_droit),
		"…et la case visée reste DANS le mur"
	)

	_fin("Un mur accepte une direction imposée, qui l'emporte sur le clic")


## ⭐⭐ LA LIGNE PART DE SOI, ELLE AUSSI — et c'est sur la DIAGONALE qu'elle se juge : un clic dans le coin donne
## une ligne en coin. Avec les quatre directions d'avant, ce clic aurait tracé une ligne tout droit vers la droite,
## et l'essai l'aurait dit.
func test_une_ligne_part_du_lanceur_et_suit_la_diagonale() -> void:
	_debut("Une ligne part du lanceur, et suit la diagonale quand on clique dans le coin")

	var lanceur := Vector2i(5, 5)
	var coin := Vector2i(7, 7)
	var cases := _les_cases(GameConstants.FormeDeZone.LINE, 3, coin, lanceur)

	# ⚠️⚠️ DEUX CASES EN DIAGONALE, ET NON TROIS (16 déc. 2026, standardisation demandée par l'auteur : « il faut
	# standardiser la diagonale pour les types line, explosion et wall ») : une ligne de 3 tirée en coin ne porte
	# pas à trois cases, parce que la troisième coûterait 4 points. Elle en couvre donc 2.
	# ⚠️ L'assertion a été VUE ROUGE avant d'être mise à jour (« attendu : ["(6,6)", "(7,7)", "(8,8)"], obtenu :
	# ["(6,6)", "(7,7)"] ») — c'est le reçu qui prouve que la ligne passe bien par la longueur partagée.
	_egal(
		_rangees(cases),
		["(6,6)", "(7,7)"] as Array[String],
		"Deux cases en DIAGONALE, à partir de la case voisine du lanceur : en coin, la troisième coûte 4"
	)
	_verifier(not cases.has(lanceur), "Le lanceur n'est jamais dans sa propre ligne")

	_fin("Une ligne part du lanceur, et suit la diagonale quand on clique dans le coin")


## ⭐⭐⭐ LE BLAST EN DIAGONALE (demande explicite de l'auteur : « la possibilité pour les blast et les cones de
## viser les diagonales »). Le carré ne se contente pas d'exister : il se pose CONTRE le lanceur, en coin, donc il
## se touche par un coin et non par un côté. C'est la case de contact qui prouve la direction.
func test_un_blast_se_pose_en_diagonale() -> void:
	_debut("Un blast vise les diagonales : il se pose contre le lanceur, en coin")

	var lanceur := Vector2i(5, 5)
	var coin := Vector2i(7, 7)
	var cases := _les_cases(GameConstants.FormeDeZone.BLAST, 2, coin, lanceur)

	_egal(cases.size(), 4, "Un blast 2 couvre toujours 2 × 2 = 4 cases, même en diagonale")
	_verifier(
		cases.has(Vector2i(6, 6)),
		"Il commence JUSTE À CÔTÉ du lanceur — par le COIN, puisqu'on a cliqué en diagonale"
	)
	_verifier(
		cases.has(Vector2i(7, 7)),
		"…et il s'étend VERS la case visée, qui est bien dedans"
	)
	_verifier(not cases.has(lanceur), "Le lanceur n'est jamais dans son propre blast")

	_fin("Un blast vise les diagonales : il se pose contre le lanceur, en coin")


## ⭐⭐⭐ L'EXPLOSION EST LE BURST LES COINS ABATTUS (demande de l'auteur : les bursts « sont des rectangles »). La
## case qui la distingue du burst est le COIN ÉLOIGNÉ : elle y est pour un burst, elle n'y est pas pour une
## explosion. Et elle reste plus large qu'un losange, sans quoi ce serait un autre gabarit.
func test_une_explosion_est_un_burst_aux_coins_abattus() -> void:
	_debut("Une explosion est un burst dont les coins sont abattus")

	var centre := Vector2i(10, 8)
	var zero := Vector2i.ZERO
	var explosion := _les_cases(GameConstants.FormeDeZone.EXPLOSION, 3, centre, zero)
	var burst := _les_cases(GameConstants.FormeDeZone.BURST, 3, centre, zero)

	_verifier(explosion.has(centre), "Le centre de l'explosion en fait partie")
	_verifier(
		not explosion.has(centre + Vector2i(3, 3)),
		"…et le COIN, lui, est abattu : c'est exactement ce qui la sépare du burst"
	)
	_verifier(
		explosion.size() < burst.size(),
		"Une explosion couvre donc MOINS qu'un burst de même taille"
	)
	# ⚠️⚠️⚠️ ET ON NE FIXE PAS L'ÉPAISSEUR DE SES BORDS : l'auteur règle l'élargissement avec une constante
	# (GameConstants.EXPLOSION_MARGE_DE_RAYON) et l'a demandée « à tester ». Un essai qui recopierait la forme
	# exacte d'aujourd'hui rougirait au premier tour de vis sans rien dire du mécanisme. On vérifie donc ce qui doit
	# rester vrai à TOUT réglage : le centre est dedans, le coin est dehors, et la croix des quatre voisines tient —
	# sans elle, une marge trop grande viderait l'explosion au lieu de la resserrer.
	for direction in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_verifier(
			explosion.has(centre + direction),
			"…et ses quatre cases voisines tiennent dedans, quel que soit le réglage"
		)

	_fin("Une explosion est un burst dont les coins sont abattus")
