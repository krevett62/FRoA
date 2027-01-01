class_name GenerateurDeDonjon
extends RefCounted

## LE GÉNÉRATEUR DE CARTES DE DONJON ET DE CAVERNE — hors du jeu, pour l'éditeur de cartes.
##
## Il ne connaît ni DonjonEtage, ni les rencontres, ni les trésors : il rend une GRILLE de codes de
## `CodesDonjon` (murs `#`, sol `.`, la SORTIE `E` sur la case d'arrivée et l'ESCALIER_BAS `S` sur la case
## la plus lointaine), plus la case et le sens d'arrivée. L'éditeur pose le résultat dans l'étage ouvert,
## et l'auteur retouche ensuite à la main : rien n'est généré en jeu.
##
## CINQ ALGORITHMES, deux familles :
##   • DONJON — `SALLES_ET_COULOIRS` (rectangles reliés par des couloirs en L), `SUBDIVISION_RECURSIVE`
##     (BSP : on coupe la surface en deux jusqu'à de petites salles, puis on relie les sœurs),
##     `MARCHE_ALEATOIRE` (un tunnel creusé au hasard, plus labyrinthique) ;
##   • CAVERNE — `AUTOMATE_CELLULAIRE` (amas organiques lissés par passes), `BRUIT_ET_SEUIL` (bruit de
##     Perlin/Simplex coupé à un seuil, grandes grottes arrondies).
##
## LE MÊME TRAVAIL DE FINITION POUR TOUS : on ne garde que la plus grande région de sol (les îlots
## coupés deviennent des murs), on pose la SORTIE sur une case d'arrivée qui a une voisine praticable,
## et l'ESCALIER_BAS sur la case la plus lointaine. Une carte trop pauvre (moins d'un huitième de sol) est
## retirée avec une graine dérivée — la même graine donne donc toujours la même carte.
##
## ⚠️ CE FICHIER N'EST PAS UNE RÈGLE DE JEU : il fabrique de la DONNÉE pour l'éditeur.

## Les algorithmes proposés, dans l'ordre du menu déroulant de l'éditeur.
enum Algorithme {
	SALLES_ET_COULOIRS,
	SUBDIVISION_RECURSIVE,
	MARCHE_ALEATOIRE,
	AUTOMATE_CELLULAIRE,
	BRUIT_ET_SEUIL,
}

## La table du menu : l'identifiant de l'algorithme et la clé de traduction de son nom.
const ALGORITHMES: Array[Dictionary] = [
	{"id": Algorithme.SALLES_ET_COULOIRS, "nom": "GENERATEUR_DONJON_ALGO_SALLES_TEXT"},
	{"id": Algorithme.SUBDIVISION_RECURSIVE, "nom": "GENERATEUR_DONJON_ALGO_BSP_TEXT"},
	{"id": Algorithme.MARCHE_ALEATOIRE, "nom": "GENERATEUR_DONJON_ALGO_MARCHE_TEXT"},
	{"id": Algorithme.AUTOMATE_CELLULAIRE, "nom": "GENERATEUR_DONJON_ALGO_AUTOMATE_TEXT"},
	{"id": Algorithme.BRUIT_ET_SEUIL, "nom": "GENERATEUR_DONJON_ALGO_BRUIT_TEXT"},
]

## Bornes d'une grille générée : la bordure est toujours un mur, et une grille plus petite n'aurait pas
## de quoi tenir une salle.
const LARGEUR_MINIMALE := 9
const HAUTEUR_MINIMALE := 7
const LARGEUR_MAXIMALE := 60
const HAUTEUR_MAXIMALE := 40

## Part du sol visée en caverne (et dans le bruit), et part minimale de sol gardée : sous ce seuil, la
## carte est considérée comme ratée et retirée avec une graine dérivée.
const PART_DE_SOL_CAVERNE := 0.45
const PART_DE_SOL_MINIMALE := 0.12
## Nombre d'essais avant de rendre la dernière carte obtenue, même pauvre.
const TENTATIVES := 6
## Plus petite feuille d'un BSP (bordure de salle comprise : la salle peinte a `FEUILLE_MINIMALE - 2`).
const FEUILLE_MINIMALE := 5
## Les 4 directions de marche et de regard : 0 Nord, 1 Est, 2 Sud, 3 Ouest.
const PAS_CARDINAUX: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
]

## Taille de carte proposée par défaut à l'éditeur.
const LARGEUR_PROPOSEE := 21
const HAUTEUR_PROPOSEE := 15


## ==============================================================================
## LA PORTE
## ==============================================================================

## Génère une carte. `graine` <= 0 tire une graine au hasard (et la REND dans le résultat, pour que la
## même carte puisse être redemandée). Rend un dictionnaire :
##   • `grille`    — `Array[String]`, les lignes de codes séparés par deux espaces (format DonjonEtage) ;
##   • `arrivee`   — `Vector2i`, la case d'arrivée (celle qui porte la SORTIE) ;
##   • `direction` — `int` (0 Nord, 1 Est, 2 Sud, 3 Ouest), le sens de regard d'arrivée ;
##   • `graine`    — `int`, la graine réellement utilisée.
## Un dictionnaire VIDE signale une carte impossible (grille sans aucune case de sol).
static func generer(algorithme: int, largeur: int, hauteur: int, graine: int = 0) -> Dictionary:
	var l := clampi(largeur, LARGEUR_MINIMALE, LARGEUR_MAXIMALE)
	var h := clampi(hauteur, HAUTEUR_MINIMALE, HAUTEUR_MAXIMALE)
	var graine_reelle: int = graine if graine > 0 else randi()
	var minimum := maxi(6, int(float(l * h) * PART_DE_SOL_MINIMALE))
	for essai in TENTATIVES:
		var hasard := RandomNumberGenerator.new()
		# Une graine dérivée par essai : la même graine redonne toujours la même carte.
		hasard.seed = graine_reelle + essai * 7919
		var sol := _semer(algorithme, l, h, hasard)
		sol = _garder_la_plus_grande_region(sol, l, h)
		if _compter_les_sols(sol, l, h) >= minimum or essai == TENTATIVES - 1:
			var resultat := _finir(sol, l, h, graine_reelle)
			if not resultat.is_empty():
				return resultat
	return {}


## Le nom traduit d'un algorithme, tel que le menu doit l'écrire.
static func nom_de(algorithme: int) -> String:
	for entree in ALGORITHMES:
		if int(entree["id"]) == algorithme:
			return Traduction.texte(str(entree["nom"]))
	return ""


## ==============================================================================
## LES CINQ SEMEURS — chacun rend une grille plate de 0 (mur) et 1 (sol)
## ==============================================================================

static func _semer(algorithme: int, largeur: int, hauteur: int, hasard: RandomNumberGenerator) -> PackedInt32Array:
	match algorithme:
		Algorithme.SUBDIVISION_RECURSIVE:
			return _subdivision_recursive(largeur, hauteur, hasard)
		Algorithme.MARCHE_ALEATOIRE:
			return _marche_aleatoire(largeur, hauteur, hasard)
		Algorithme.AUTOMATE_CELLULAIRE:
			return _automate_cellulaire(largeur, hauteur, hasard)
		Algorithme.BRUIT_ET_SEUIL:
			return _bruit_et_seuil(largeur, hauteur, hasard)
		_:
			return _salles_et_couloirs(largeur, hauteur, hasard)


static func _grille_vide(largeur: int, hauteur: int) -> PackedInt32Array:
	var sol := PackedInt32Array()
	sol.resize(largeur * hauteur)
	sol.fill(0)
	return sol


## --- Salles et couloirs -------------------------------------------------------------------------
static func _salles_et_couloirs(largeur: int, hauteur: int, hasard: RandomNumberGenerator) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var salles: Array[Rect2i] = []
	var souhaitees := clampi((largeur * hauteur) / 60, 3, 14)
	for essai in souhaitees * 60:
		if salles.size() >= souhaitees:
			break
		var largeur_max := maxi(3, mini(7, largeur - 4))
		var hauteur_max := maxi(3, mini(6, hauteur - 4))
		var taille := Vector2i(
			hasard.randi_range(3, largeur_max),
			hasard.randi_range(3, hauteur_max)
		)
		var x := hasard.randi_range(1, largeur - taille.x - 1)
		var y := hasard.randi_range(1, hauteur - taille.y - 1)
		var salle := Rect2i(x, y, taille.x, taille.y)
		var gene := false
		for autre in salles:
			# `grow(1)` laisse au moins une case de mur entre deux salles.
			if salle.grow(1).intersects(autre):
				gene = true
				break
		if gene:
			continue
		salles.append(salle)
		_creuser_rectangle(sol, largeur, salle)
	# Un couloir entre chaque salle et la précédente : tout est relié.
	for i in range(1, salles.size()):
		_relier(sol, largeur, hauteur, _centre(salles[i - 1]), _centre(salles[i]), hasard)
	# Et quelques boucles entre salles non voisines : moins d'impasse, plus de carrefours.
	var boucles := maxi(1, salles.size() / 3)
	for i in boucles:
		if salles.size() < 3:
			break
		var a := hasard.randi_range(0, salles.size() - 1)
		var b := hasard.randi_range(0, salles.size() - 1)
		if a == b:
			continue
		_relier(sol, largeur, hauteur, _centre(salles[a]), _centre(salles[b]), hasard)
	return sol


## --- Subdivision récursive (BSP) -----------------------------------------------------------------
static func _subdivision_recursive(largeur: int, hauteur: int, hasard: RandomNumberGenerator) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	_subdiviser(sol, largeur, hauteur, Rect2i(1, 1, largeur - 2, hauteur - 2), hasard)
	return sol


## Coupe `zone` en deux jusqu'à des feuilles de `FEUILLE_MINIMALE` au moins, peint une salle dans chaque
## feuille, et relie une salle de chaque moitié à la sœur. Rend les salles peintes sous cette zone.
static func _subdiviser(
	sol: PackedInt32Array, largeur: int, hauteur: int, zone: Rect2i, hasard: RandomNumberGenerator
) -> Array[Rect2i]:
	var peut_couper_en_x := zone.size.x >= 2 * FEUILLE_MINIMALE
	var peut_couper_en_y := zone.size.y >= 2 * FEUILLE_MINIMALE
	if not peut_couper_en_x and not peut_couper_en_y:
		var salle := zone.grow(-1)
		if salle.size.x < 2 or salle.size.y < 2:
			return []
		_creuser_rectangle(sol, largeur, salle)
		return [salle]
	var coupe_verticale: bool
	if peut_couper_en_x and peut_couper_en_y:
		coupe_verticale = zone.size.x > zone.size.y
		if zone.size.x == zone.size.y:
			coupe_verticale = hasard.randi_range(0, 1) == 0
		if hasard.randf() < 0.2:
			coupe_verticale = not coupe_verticale
	elif peut_couper_en_x:
		coupe_verticale = true
	else:
		coupe_verticale = false
	var zone_a: Rect2i
	var zone_b: Rect2i
	if coupe_verticale:
		var coupe := hasard.randi_range(FEUILLE_MINIMALE, zone.size.x - FEUILLE_MINIMALE)
		zone_a = Rect2i(zone.position, Vector2i(coupe, zone.size.y))
		zone_b = Rect2i(zone.position + Vector2i(coupe, 0), Vector2i(zone.size.x - coupe, zone.size.y))
	else:
		var coupe := hasard.randi_range(FEUILLE_MINIMALE, zone.size.y - FEUILLE_MINIMALE)
		zone_a = Rect2i(zone.position, Vector2i(zone.size.x, coupe))
		zone_b = Rect2i(zone.position + Vector2i(0, coupe), Vector2i(zone.size.x, zone.size.y - coupe))
	var salles_a := _subdiviser(sol, largeur, hauteur, zone_a, hasard)
	var salles_b := _subdiviser(sol, largeur, hauteur, zone_b, hasard)
	if not salles_a.is_empty() and not salles_b.is_empty():
		var salle_a: Rect2i = salles_a[hasard.randi_range(0, salles_a.size() - 1)]
		var salle_b: Rect2i = salles_b[hasard.randi_range(0, salles_b.size() - 1)]
		_relier(sol, largeur, hauteur, _centre(salle_a), _centre(salle_b), hasard)
	var toutes: Array[Rect2i] = []
	toutes.append_array(salles_a)
	toutes.append_array(salles_b)
	return toutes


## --- Marche aléatoire (tunnel) -------------------------------------------------------------------
static func _marche_aleatoire(largeur: int, hauteur: int, hasard: RandomNumberGenerator) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var position := Vector2i(
		hasard.randi_range(1, largeur - 2),
		hasard.randi_range(1, hauteur - 2)
	)
	var cible := maxi(6, int(float(largeur * hauteur) * PART_DE_SOL_CAVERNE))
	var dernier := Vector2i.ZERO
	var creusees := 0
	for pas in largeur * hauteur * 30:
		if sol[position.y * largeur + position.x] == 0:
			sol[position.y * largeur + position.x] = 1
			creusees += 1
		if creusees >= cible:
			break
		var direction: Vector2i
		if dernier != Vector2i.ZERO and hasard.randf() < 0.55:
			direction = dernier
		else:
			direction = PAS_CARDINAUX[hasard.randi_range(0, PAS_CARDINAUX.size() - 1)]
		var suivante := position + direction
		if suivante.x < 1 or suivante.y < 1 or suivante.x > largeur - 2 or suivante.y > hauteur - 2:
			# Au bord : on rebondit en tirant une autre direction (jamais de percement de la bordure).
			direction = PAS_CARDINAUX[hasard.randi_range(0, PAS_CARDINAUX.size() - 1)]
			suivante = position + direction
			if suivante.x < 1 or suivante.y < 1 or suivante.x > largeur - 2 or suivante.y > hauteur - 2:
				continue
		position = suivante
		dernier = direction
	return sol


## --- Automate cellulaire (caverne) ---------------------------------------------------------------
static func _automate_cellulaire(largeur: int, hauteur: int, hasard: RandomNumberGenerator) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	for y in range(1, hauteur - 1):
		for x in range(1, largeur - 1):
			if hasard.randf() < PART_DE_SOL_CAVERNE:
				sol[y * largeur + x] = 1
	# Règle 4-5 : une case a du sol si elle a au plus 4 voisines-murs parmi ses 8 voisines (les bords
	# comptent comme des murs). Cinq passes suffisent à lisser les amas.
	for passe in 5:
		var suivant := sol.duplicate()
		for y in range(1, hauteur - 1):
			for x in range(1, largeur - 1):
				var murs := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if dx == 0 and dy == 0:
							continue
						var nx := x + dx
						var ny := y + dy
						if nx < 0 or ny < 0 or nx >= largeur or ny >= hauteur or sol[ny * largeur + nx] == 0:
							murs += 1
				suivant[y * largeur + x] = 1 if murs <= 4 else 0
		sol = suivant
	return sol


## --- Bruit + seuil (grottes arrondies) -----------------------------------------------------------
static func _bruit_et_seuil(largeur: int, hauteur: int, hasard: RandomNumberGenerator) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var bruit := FastNoiseLite.new()
	bruit.seed = int(hasard.seed % 2147483647)
	bruit.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bruit.frequency = 2.5 / float(mini(largeur, hauteur))
	bruit.fractal_type = FastNoiseLite.FRACTAL_FBM
	bruit.fractal_octaves = 3
	var valeurs: Array[Dictionary] = []
	for y in range(1, hauteur - 1):
		for x in range(1, largeur - 1):
			valeurs.append({"valeur": bruit.get_noise_2d(float(x), float(y)), "x": x, "y": y})
	valeurs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["valeur"]) > float(b["valeur"])
	)
	var nombre := maxi(1, int(float(valeurs.size()) * PART_DE_SOL_CAVERNE))
	for i in nombre:
		var entree: Dictionary = valeurs[i]
		sol[int(entree["y"]) * largeur + int(entree["x"])] = 1
	return sol


## ==============================================================================
## LE TRAVAIL DE FINITION
## ==============================================================================

## Ne garde que la plus grande région de sol (4-voisines) : les îlots coupés redeviennent des murs, et
## tout le sol restant est atteignable depuis l'arrivée.
static func _garder_la_plus_grande_region(sol: PackedInt32Array, largeur: int, hauteur: int) -> PackedInt32Array:
	var vus := PackedInt32Array()
	vus.resize(largeur * hauteur)
	vus.fill(0)
	var meilleure: Array[int] = []
	for y in hauteur:
		for x in largeur:
			var depart := y * largeur + x
			if sol[depart] == 0 or vus[depart] == 1:
				continue
			var composante: Array[int] = []
			var file: Array[int] = [depart]
			vus[depart] = 1
			while not file.is_empty():
				var courant: int = file.pop_front()
				composante.append(courant)
				var cx := courant % largeur
				var cy := courant / largeur
				for delta in PAS_CARDINAUX:
					var nx := cx + delta.x
					var ny := cy + delta.y
					if nx < 0 or ny < 0 or nx >= largeur or ny >= hauteur:
						continue
					var voisin := ny * largeur + nx
					if sol[voisin] == 1 and vus[voisin] == 0:
						vus[voisin] = 1
						file.append(voisin)
			if composante.size() > meilleure.size():
				meilleure = composante
	var propre := _grille_vide(largeur, hauteur)
	for indice in meilleure:
		propre[indice] = 1
	return propre


static func _compter_les_sols(sol: PackedInt32Array, largeur: int, hauteur: int) -> int:
	var total := 0
	for y in hauteur:
		for x in largeur:
			if sol[y * largeur + x] == 1:
				total += 1
	return total


## Transforme la grille de sol en grille de CODES : murs, sol, SORTIE sur la case d'arrivée,
## ESCALIER_BAS sur la case la plus lointaine (parcours en largeur depuis l'arrivée).
static func _finir(sol: PackedInt32Array, largeur: int, hauteur: int, graine: int) -> Dictionary:
	# 1. L'arrivée : la première case de sol (en lecture) qui a au moins une voisine praticable, avec
	#    le premier sens ouvert dans l'ordre Est, Sud, Nord, Ouest (la même table que `PAS_CARDINAUX`).
	var ordre_des_sens: Array[int] = [1, 2, 0, 3]
	var arrivee := Vector2i(-1, -1)
	var direction := 1
	for y in range(1, hauteur - 1):
		for x in range(1, largeur - 1):
			if sol[y * largeur + x] == 0:
				continue
			for sens in ordre_des_sens:
				var suivante := Vector2i(x, y) + PAS_CARDINAUX[sens]
				if suivante.x >= 0 and suivante.y >= 0 and suivante.x < largeur and suivante.y < hauteur \
						and sol[suivante.y * largeur + suivante.x] == 1:
					arrivee = Vector2i(x, y)
					direction = sens
					break
			if arrivee.x >= 0:
				break
		if arrivee.x >= 0:
			break
	if arrivee.x < 0:
		# Repli : une case de sol toute seule (une carte d'une seule case ne sert à rien, mais elle se lit).
		for y in hauteur:
			for x in largeur:
				if sol[y * largeur + x] == 1:
					arrivee = Vector2i(x, y)
					break
			if arrivee.x >= 0:
				break
	if arrivee.x < 0:
		return {}
	# 2. La case la plus lointaine : parcours en largeur depuis l'arrivée, on garde la dernière atteinte
	#    au plus grand nombre de pas (à égalité, la première rencontrée reste : c'est reproductible).
	var distances := PackedInt32Array()
	distances.resize(largeur * hauteur)
	distances.fill(-1)
	var depart := arrivee.y * largeur + arrivee.x
	distances[depart] = 0
	var file: Array[int] = [depart]
	var plus_loin := arrivee
	while not file.is_empty():
		var courant: int = file.pop_front()
		var cx := courant % largeur
		var cy := courant / largeur
		if distances[courant] > distances[plus_loin.y * largeur + plus_loin.x]:
			plus_loin = Vector2i(cx, cy)
		for delta in PAS_CARDINAUX:
			var nx := cx + delta.x
			var ny := cy + delta.y
			if nx < 0 or ny < 0 or nx >= largeur or ny >= hauteur:
				continue
			var voisin := ny * largeur + nx
			if sol[voisin] == 1 and distances[voisin] < 0:
				distances[voisin] = distances[courant] + 1
				file.append(voisin)
	# 3. Les lignes de codes, au format de DonjonEtage : un code par case, deux espaces entre eux.
	var lignes: Array[String] = []
	for y in hauteur:
		var jetons := PackedStringArray()
		for x in largeur:
			var code := CodesDonjon.MUR
			if sol[y * largeur + x] == 1:
				code = CodesDonjon.SOL
			if Vector2i(x, y) == arrivee:
				code = CodesDonjon.SORTIE
			elif Vector2i(x, y) == plus_loin:
				code = CodesDonjon.ESCALIER_BAS
			if plus_loin == arrivee:
				# Une seule case de sol : la sortie primes, pas d'escalier sur la même case.
				code = CodesDonjon.SORTIE if Vector2i(x, y) == arrivee else code
			jetons.append(code)
		lignes.append("  ".join(jetons))
	return {
		"grille": lignes,
		"arrivee": arrivee,
		"direction": direction,
		"graine": graine,
	}


## ==============================================================================
## LES PETITES MAINS DU DESSIN
## ==============================================================================

static func _creuser(sol: PackedInt32Array, largeur: int, hauteur: int, x: int, y: int) -> void:
	if x < 0 or y < 0 or x >= largeur or y >= hauteur:
		return
	sol[y * largeur + x] = 1


static func _creuser_rectangle(sol: PackedInt32Array, largeur: int, salle: Rect2i) -> void:
	for y in range(salle.position.y, salle.position.y + salle.size.y):
		for x in range(salle.position.x, salle.position.x + salle.size.x):
			sol[y * largeur + x] = 1


static func _creuser_segment(sol: PackedInt32Array, largeur: int, de: Vector2i, vers: Vector2i) -> void:
	var x0 := mini(de.x, vers.x)
	var x1 := maxi(de.x, vers.x)
	var y0 := mini(de.y, vers.y)
	var y1 := maxi(de.y, vers.y)
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			sol[y * largeur + x] = 1


## Relie deux points par un couloir en L (un segment horizontal puis un vertical, ou l'inverse), tiré au
## sort : deux cartes de même graine prennent le même chemin.
static func _relier(
	sol: PackedInt32Array, largeur: int, hauteur: int, de: Vector2i, vers: Vector2i,
	hasard: RandomNumberGenerator
) -> void:
	if hasard.randi_range(0, 1) == 0:
		_creuser_segment(sol, largeur, de, Vector2i(vers.x, de.y))
		_creuser_segment(sol, largeur, Vector2i(vers.x, de.y), vers)
	else:
		_creuser_segment(sol, largeur, de, Vector2i(de.x, vers.y))
		_creuser_segment(sol, largeur, Vector2i(de.x, vers.y), vers)


static func _centre(salle: Rect2i) -> Vector2i:
	return salle.position + salle.size / 2
