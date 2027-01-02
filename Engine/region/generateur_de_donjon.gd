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

## LES PARAMÈTRES PROPRES À CHAQUE ALGORITHME, dans l'ordre où le dialogue « Générer » les montre :
## `cle` (nom dans le dictionnaire passé à `generer`), `nom` et `aide` (clés du CSV), `min`, `max`, `defaut`.
## Chaque valeur est un entier borné — les pourcentages sont écrits en %. Les valeurs par défaut reproduisent
## exactement la génération d'avant ces réglages : une graine et une grille sans paramètres donnent la même carte.
const PARAMETRES: Dictionary = {
	Algorithme.SALLES_ET_COULOIRS: [
		{
			"cle": "salles", "nom": "GENERATEUR_DONJON_PARAM_SALLES_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_SALLES_AIDE_TEXT",
			"min": 0, "max": 20, "defaut": 0,
		},
		{
			"cle": "taille_salles", "nom": "GENERATEUR_DONJON_PARAM_TAILLE_SALLES_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_TAILLE_SALLES_AIDE_TEXT",
			"min": 50, "max": 150, "defaut": 100,
		},
		{
			"cle": "boucles", "nom": "GENERATEUR_DONJON_PARAM_BOUCLES_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_BOUCLES_AIDE_TEXT",
			"min": 0, "max": 300, "defaut": 100,
		},
	],
	Algorithme.SUBDIVISION_RECURSIVE: [
		{
			"cle": "feuille_minimale", "nom": "GENERATEUR_DONJON_PARAM_FEUILLE_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_FEUILLE_AIDE_TEXT",
			"min": 4, "max": 12, "defaut": 5,
		},
		{
			"cle": "marge_salles", "nom": "GENERATEUR_DONJON_PARAM_MARGE_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_MARGE_AIDE_TEXT",
			"min": 1, "max": 3, "defaut": 1,
		},
		{
			"cle": "boucles", "nom": "GENERATEUR_DONJON_PARAM_BOUCLES_BSP_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_BOUCLES_BSP_AIDE_TEXT",
			"min": 0, "max": 200, "defaut": 0,
		},
	],
	Algorithme.MARCHE_ALEATOIRE: [
		{
			"cle": "couverture", "nom": "GENERATEUR_DONJON_PARAM_COUVERTURE_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_COUVERTURE_AIDE_TEXT",
			"min": 10, "max": 80, "defaut": 45,
		},
		{
			"cle": "continuite", "nom": "GENERATEUR_DONJON_PARAM_CONTINUITE_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_CONTINUITE_AIDE_TEXT",
			"min": 0, "max": 100, "defaut": 55,
		},
		{
			"cle": "largeur_couloir", "nom": "GENERATEUR_DONJON_PARAM_LARGEUR_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_LARGEUR_AIDE_TEXT",
			"min": 1, "max": 3, "defaut": 1,
		},
	],
	Algorithme.AUTOMATE_CELLULAIRE: [
		{
			"cle": "densite_initiale", "nom": "GENERATEUR_DONJON_PARAM_DENSITE_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_DENSITE_AIDE_TEXT",
			"min": 25, "max": 70, "defaut": 45,
		},
		{
			"cle": "passes", "nom": "GENERATEUR_DONJON_PARAM_PASSES_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_PASSES_AIDE_TEXT",
			"min": 1, "max": 10, "defaut": 5,
		},
		{
			"cle": "seuil_murs", "nom": "GENERATEUR_DONJON_PARAM_SEUIL_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_SEUIL_AIDE_TEXT",
			"min": 4, "max": 5, "defaut": 4,
		},
	],
	Algorithme.BRUIT_ET_SEUIL: [
		{
			"cle": "couverture", "nom": "GENERATEUR_DONJON_PARAM_COUVERTURE_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_COUVERTURE_AIDE_TEXT",
			"min": 20, "max": 70, "defaut": 45,
		},
		{
			"cle": "frequence", "nom": "GENERATEUR_DONJON_PARAM_FREQUENCE_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_FREQUENCE_AIDE_TEXT",
			"min": 50, "max": 200, "defaut": 100,
		},
		{
			"cle": "octaves", "nom": "GENERATEUR_DONJON_PARAM_OCTAVES_TEXT",
			"aide": "GENERATEUR_DONJON_PARAM_OCTAVES_AIDE_TEXT",
			"min": 1, "max": 6, "defaut": 3,
		},
	],
}

## Les paramètres d'un algorithme, dans l'ordre du dialogue (une COPIE de la table : un appelant ne
## salit pas `PARAMETRES`). Un algorithme inconnu retombe sur ceux de « Salles et couloirs », comme `_semer`.
static func parametres_de(algorithme: int) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var source: Variant = PARAMETRES.get(algorithme, PARAMETRES[Algorithme.SALLES_ET_COULOIRS])
	for definition in (source as Array):
		liste.append((definition as Dictionary).duplicate())
	return liste


## Les valeurs par défaut d'un algorithme, telles que le dialogue les pose et que `generer` les lit.
static func parametres_par_defaut(algorithme: int) -> Dictionary:
	var reglages: Dictionary = {}
	for definition in parametres_de(algorithme):
		reglages[str(definition["cle"])] = int(definition["defaut"])
	return reglages


## Les réglages effectivement utilisés : chaque clé connue de l'algorithme est lue dans `parametres` (nombre
## entier ou flottant, arrondi) puis bornée à ses `min`/`max` ; une clé absente ou d'un autre type garde son
## défaut. Une clé inconnue est ignorée — un `.tres` ou un ancien appel peut porter un nom disparu.
static func normaliser_les_parametres(algorithme: int, parametres: Dictionary = {}) -> Dictionary:
	var reglages: Dictionary = {}
	for definition in parametres_de(algorithme):
		var cle := str(definition["cle"])
		var valeur := int(definition["defaut"])
		if parametres.has(cle):
			var fournie: Variant = parametres[cle]
			if fournie is int or fournie is float:
				valeur = int(round(float(fournie)))
		reglages[cle] = clampi(valeur, int(definition["min"]), int(definition["max"]))
	return reglages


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
##
## `parametres` (facultatif) : les réglages propres à l'algorithme (`GenerateurDeDonjon.PARAMETRES` /
## `parametres_par_defaut`). Absent ou vide, chaque réglage prend son défaut — la même graine redonne donc
## exactement la carte d'avant les réglages. Les valeurs sont bornées par `normaliser_les_parametres`.
## Un dictionnaire VIDE signale une carte impossible (grille sans aucune case de sol).
static func generer(
		algorithme: int, largeur: int, hauteur: int, graine: int = 0, parametres: Dictionary = {}
	) -> Dictionary:
	var l := clampi(largeur, LARGEUR_MINIMALE, LARGEUR_MAXIMALE)
	var h := clampi(hauteur, HAUTEUR_MINIMALE, HAUTEUR_MAXIMALE)
	var reglages := normaliser_les_parametres(algorithme, parametres)
	var graine_reelle: int = graine if graine > 0 else randi()
	var minimum := maxi(6, int(float(l * h) * PART_DE_SOL_MINIMALE))
	for essai in TENTATIVES:
		var hasard := RandomNumberGenerator.new()
		# Une graine dérivée par essai : la même graine redonne toujours la même carte.
		hasard.seed = graine_reelle + essai * 7919
		var sol := _semer(algorithme, l, h, hasard, reglages)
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

static func _semer(
		algorithme: int, largeur: int, hauteur: int, hasard: RandomNumberGenerator, reglages: Dictionary
	) -> PackedInt32Array:
	match algorithme:
		Algorithme.SUBDIVISION_RECURSIVE:
			return _subdivision_recursive(largeur, hauteur, hasard, reglages)
		Algorithme.MARCHE_ALEATOIRE:
			return _marche_aleatoire(largeur, hauteur, hasard, reglages)
		Algorithme.AUTOMATE_CELLULAIRE:
			return _automate_cellulaire(largeur, hauteur, hasard, reglages)
		Algorithme.BRUIT_ET_SEUIL:
			return _bruit_et_seuil(largeur, hauteur, hasard, reglages)
		_:
			return _salles_et_couloirs(largeur, hauteur, hasard, reglages)


static func _grille_vide(largeur: int, hauteur: int) -> PackedInt32Array:
	var sol := PackedInt32Array()
	sol.resize(largeur * hauteur)
	sol.fill(0)
	return sol


## --- Salles et couloirs -------------------------------------------------------------------------
static func _salles_et_couloirs(
		largeur: int, hauteur: int, hasard: RandomNumberGenerator, reglages: Dictionary
	) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var salles: Array[Rect2i] = []
	var souhaitees := int(reglages["salles"])
	if souhaitees <= 0:
		souhaitees = clampi((largeur * hauteur) / 60, 3, 14)
	else:
		souhaitees = maxi(1, souhaitees)
	var facteur_taille := float(reglages["taille_salles"]) / 100.0
	var largeur_max := clampi(
		int(round(float(maxi(3, mini(7, largeur - 4))) * facteur_taille)), 3, largeur - 2
	)
	var hauteur_max := clampi(
		int(round(float(maxi(3, mini(6, hauteur - 4))) * facteur_taille)), 3, hauteur - 2
	)
	for essai in souhaitees * 60:
		if salles.size() >= souhaitees:
			break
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
	# Et des boucles entre salles non voisines : moins d'impasse, plus de carrefours. 100 % = l'ancien
	# tiers des salles (même tirage qu'avant les réglages) ; 0 % = aucune boucle.
	var boucles := 0
	var part_boucles := int(reglages["boucles"])
	if part_boucles > 0 and salles.size() >= 3:
		boucles = maxi(1, int(float(salles.size()) * float(part_boucles) / 300.0))
		boucles = mini(boucles, salles.size() * 2)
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
static func _subdivision_recursive(
		largeur: int, hauteur: int, hasard: RandomNumberGenerator, reglages: Dictionary
	) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var salles := _subdiviser(
		sol, largeur, hauteur, Rect2i(1, 1, largeur - 2, hauteur - 2), hasard,
		int(reglages["feuille_minimale"]), int(reglages["marge_salles"])
	)
	# Des boucles EN PLUS de l'arbre : 0 % par défaut, ce qui laisse la carte d'origine intacte.
	var part_boucles := int(reglages["boucles"])
	if part_boucles > 0 and salles.size() >= 2:
		var boucles := mini(
			maxi(1, int(float(salles.size()) * float(part_boucles) / 100.0)), salles.size() * 2
		)
		for i in boucles:
			var a := hasard.randi_range(0, salles.size() - 1)
			var b := hasard.randi_range(0, salles.size() - 1)
			if a == b:
				continue
			_relier(sol, largeur, hauteur, _centre(salles[a]), _centre(salles[b]), hasard)
	return sol


## Coupe `zone` en deux jusqu'à des feuilles de `feuille_minimale` au moins, peint une salle dans chaque
## feuille (rétrécie de `marge` cases de chaque côté), et relie une salle de chaque moitié à la sœur.
## Rend les salles peintes sous cette zone.
static func _subdiviser(
		sol: PackedInt32Array, largeur: int, hauteur: int, zone: Rect2i, hasard: RandomNumberGenerator,
		feuille_minimale: int, marge: int
	) -> Array[Rect2i]:
	var peut_couper_en_x := zone.size.x >= 2 * feuille_minimale
	var peut_couper_en_y := zone.size.y >= 2 * feuille_minimale
	if not peut_couper_en_x and not peut_couper_en_y:
		var retrait := mini(
			marge, maxi(1, int(float(mini(zone.size.x, zone.size.y) - 2) / 2.0))
		)
		var salle := zone.grow(-retrait)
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
		var coupe := hasard.randi_range(feuille_minimale, zone.size.x - feuille_minimale)
		zone_a = Rect2i(zone.position, Vector2i(coupe, zone.size.y))
		zone_b = Rect2i(zone.position + Vector2i(coupe, 0), Vector2i(zone.size.x - coupe, zone.size.y))
	else:
		var coupe := hasard.randi_range(feuille_minimale, zone.size.y - feuille_minimale)
		zone_a = Rect2i(zone.position, Vector2i(zone.size.x, coupe))
		zone_b = Rect2i(zone.position + Vector2i(0, coupe), Vector2i(zone.size.x, zone.size.y - coupe))
	var salles_a := _subdiviser(sol, largeur, hauteur, zone_a, hasard, feuille_minimale, marge)
	var salles_b := _subdiviser(sol, largeur, hauteur, zone_b, hasard, feuille_minimale, marge)
	if not salles_a.is_empty() and not salles_b.is_empty():
		var salle_a: Rect2i = salles_a[hasard.randi_range(0, salles_a.size() - 1)]
		var salle_b: Rect2i = salles_b[hasard.randi_range(0, salles_b.size() - 1)]
		_relier(sol, largeur, hauteur, _centre(salle_a), _centre(salle_b), hasard)
	var toutes: Array[Rect2i] = []
	toutes.append_array(salles_a)
	toutes.append_array(salles_b)
	return toutes


## --- Marche aléatoire (tunnel) -------------------------------------------------------------------
static func _marche_aleatoire(
		largeur: int, hauteur: int, hasard: RandomNumberGenerator, reglages: Dictionary
	) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var position := Vector2i(
		hasard.randi_range(1, largeur - 2),
		hasard.randi_range(1, hauteur - 2)
	)
	var cible := maxi(
		6, int(float(largeur * hauteur) * (float(reglages["couverture"]) / 100.0))
	)
	var continuite := float(reglages["continuite"]) / 100.0
	var epaisseur := int(reglages["largeur_couloir"])
	var dernier := Vector2i.ZERO
	var creusees := 0
	for pas in largeur * hauteur * 30:
		creusees += _creuser_tunnel(sol, largeur, hauteur, position, epaisseur)
		if creusees >= cible:
			break
		var direction: Vector2i
		if dernier != Vector2i.ZERO and hasard.randf() < continuite:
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
static func _automate_cellulaire(
		largeur: int, hauteur: int, hasard: RandomNumberGenerator, reglages: Dictionary
	) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var densite := float(reglages["densite_initiale"]) / 100.0
	for y in range(1, hauteur - 1):
		for x in range(1, largeur - 1):
			if hasard.randf() < densite:
				sol[y * largeur + x] = 1
	# Règle 4-5 : une case a du sol si elle a au plus `seuil_murs` voisines-murs parmi ses 8 voisines (les
	# bords comptent comme des murs). Cinq passes par défaut suffisent à lisser les amas.
	var passes := int(reglages["passes"])
	var seuil := int(reglages["seuil_murs"])
	for passe in passes:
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
				suivant[y * largeur + x] = 1 if murs <= seuil else 0
		sol = suivant
	return sol


## --- Bruit + seuil (grottes arrondies) -----------------------------------------------------------
static func _bruit_et_seuil(
		largeur: int, hauteur: int, hasard: RandomNumberGenerator, reglages: Dictionary
	) -> PackedInt32Array:
	var sol := _grille_vide(largeur, hauteur)
	var bruit := FastNoiseLite.new()
	bruit.seed = int(hasard.seed % 2147483647)
	bruit.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bruit.frequency = 2.5 / float(mini(largeur, hauteur)) * (float(reglages["frequence"]) / 100.0)
	bruit.fractal_type = FastNoiseLite.FRACTAL_FBM
	bruit.fractal_octaves = int(reglages["octaves"])
	var valeurs: Array[Dictionary] = []
	for y in range(1, hauteur - 1):
		for x in range(1, largeur - 1):
			valeurs.append({"valeur": bruit.get_noise_2d(float(x), float(y)), "x": x, "y": y})
	valeurs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["valeur"]) > float(b["valeur"])
	)
	var nombre := maxi(
		1, int(float(valeurs.size()) * (float(reglages["couverture"]) / 100.0))
	)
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


## Creuse un bloc de `epaisseur` cases autour de `position`, borné DANS la bordure (jamais de percement du
## mur extérieur) et rend le nombre de cases nouvellement creusées. 1 = la case seule ; 2 = carré 2 × 2
## étendu vers le bas et la droite ; 3 = carré 3 × 3 centré.
static func _creuser_tunnel(
	sol: PackedInt32Array, largeur: int, hauteur: int, position: Vector2i, epaisseur: int
) -> int:
	var nouveau := 0
	var debut := -int(floor(float(epaisseur - 1) / 2.0))
	for dy in range(debut, debut + epaisseur):
		for dx in range(debut, debut + epaisseur):
			var x := clampi(position.x + dx, 1, largeur - 2)
			var y := clampi(position.y + dy, 1, hauteur - 2)
			var indice := y * largeur + x
			if sol[indice] == 0:
				sol[indice] = 1
				nouveau += 1
	return nouveau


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
