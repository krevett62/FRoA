extends Node

## LA DISPOSITION DES MONSTRES SUR LE FOND DU COMBAT (voir Engine/disposition_combat.gd).
##
## Ce que ce test défend, ce sont les règles énoncées par l'auteur, pas des pixels :
##   • le slot 0 est le plus PROCHE et le slot 4 le plus lointain ;
##   • une créature ne quitte jamais sa bande de distance (un groupe CLOSE reste au contact) ;
##   • les pieds touchent le sol de leur profondeur (personne ne flotte dans le décor) ;
##   • deux créatures ne se recouvrent jamais, et personne ne passe sous le panneau des actions ;
##   • au fond, une créature est plus petite qu'au premier plan — la perspective vaut pour toutes ;
##   • quand une ligne s'éclaircit, les survivants avancent (la disposition est recalculée).
##
## Les tailles de sprite sont celles du projet : les originaux PSIV multipliés par trois.

const ECRAN := Vector2(1920, 1080)
## Un humain PSIV (38x54) modernisé ×3, un petit (22x47) ×3, un boss (320x168) ×3.
const HUMAIN := Vector2(114, 162)
const BESTIOLE := Vector2(66, 141)
const COLOSSE := Vector2(960, 504)
## Les deux créatures du cas signalé par l'auteur : un centaure et un sorcier de l'arène.
const CENTAURE := Vector2(190, 280)
const SORCIER := Vector2(180, 240)
## Le panneau des actions, tel qu'il occupe l'écran dans la scène (ancre à droite, 425 × 540).
const PANNEAU := Rect2(1495, 0, 425, 540)

var echecs: Array[String] = []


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


func _proche(valeur: float, attendu: float, tolerance: float, message: String) -> void:
	if absf(valeur - attendu) > tolerance:
		echecs.append("%s (attendu : %.1f ± %.1f, obtenu : %.1f)" % [message, attendu, tolerance, valeur])


func _distances(liste: Array) -> Array[GameConstants.Distance]:
	var sortie: Array[GameConstants.Distance] = []
	for d in liste:
		sortie.append(d)
	return sortie


func _tailles(liste: Array) -> Array[Vector2]:
	var sortie: Array[Vector2] = []
	for t in liste:
		sortie.append(t)
	return sortie


## Les rectangles des SPRITES (sans l'étiquette) d'une disposition.
func _sprites(places: Array[Dictionary]) -> Array[Rect2]:
	var sortie: Array[Rect2] = []
	for place in places:
		sortie.append(place["rect_sprite"])
	return sortie


## ==============================================================================
## LA DISTANCE SE LIT
## ==============================================================================

func test_la_distance_se_lit_a_l_ecran() -> void:
	var nom := "La distance se lit à l'écran"
	_debut(nom)
	# Le cas que l'auteur a signalé : des créatures au contact et d'autres à distance moyenne.
	# Sans facteur de distance, la ligne moyenne sortait à 82 % du contact — illisible.
	var distances := _distances([GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM])
	var places := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(), distances, _tailles([HUMAIN, HUMAIN]), ECRAN)
	var contact := (places[0]["rect_sprite"] as Rect2).size.y
	var moyenne := (places[1]["rect_sprite"] as Rect2).size.y
	var rapport := moyenne / maxf(1.0, contact)
	_verifier(rapport < 0.7,
		"La ligne moyenne doit être nettement plus petite (%.0f %% du contact)" % (rapport * 100.0))
	_verifier(rapport > 0.35,
		"…mais pas au point de devenir illisible (%.0f %% du contact)" % (rapport * 100.0))
	# Et la ligne lointaine doit suivre, toujours vers le plus petit.
	var trois := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(),
		_distances([GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM, GameConstants.Distance.LONG]),
		_tailles([HUMAIN, HUMAIN, HUMAIN]), ECRAN)
	var h_contact := (trois[0]["rect_sprite"] as Rect2).size.y
	var h_moyenne := (trois[1]["rect_sprite"] as Rect2).size.y
	var h_loin := (trois[2]["rect_sprite"] as Rect2).size.y
	_verifier(h_contact > h_moyenne and h_moyenne > h_loin,
		"Contact (%.0f) > moyenne (%.0f) > lointaine (%.0f)" % [h_contact, h_moyenne, h_loin])
	_fin(nom)


## Le cas EXACT signalé par l'auteur : trois centaures au contact, deux sorciers à distance moyenne.
## « Le centaure de droite se trouve loin derrière, et les deux sorciers semblent sur la même ligne. »
##
## Deux causes, deux règles défendues ici :
##   • une aile de V ne recule que d'un PEU (RECUL_MAX_DU_PROFIL) : la ligne du contact reste une
##     ligne, elle ne rejoint pas la suivante en profondeur ni en taille ;
##   • toutes les lignes partagent la grille du contact, mais chacune des lignes du FOND pose ses
##     membres dans le plus grand TROU resté libre entre les sprites déjà posés (voir
##     _place_la_plus_libre) : elle tombe donc entre eux, jamais dessous. Les cinq colonnes alternent
##     contact / moyenne / contact / moyenne / contact, et deux rangs ne se confondent plus.
func test_deux_lignes_ne_se_superposent_pas() -> void:
	var nom := "Deux lignes de distance différente ne se superposent pas"
	_debut(nom)
	var noms := {
		GameConstants.Distance.CLOSE: "contact",
		GameConstants.Distance.MEDIUM: "moyenne",
	}
	var distances := _distances([
		GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE,
		GameConstants.Distance.MEDIUM, GameConstants.Distance.MEDIUM])
	var tailles := _tailles([CENTAURE, CENTAURE, CENTAURE, SORCIER, SORCIER])
	for zone in [ZoneDePoseCombat.creer_exterieur(), ZoneDePoseCombat.creer_couloir()]:
		var places := DispositionCombat.calculer(zone, distances, tailles, ECRAN,
			DispositionCombat.ECHELLE_REFERENCE, PANNEAU)
		# 1. De gauche à droite, les colonnes ALTERNENT les deux lignes.
		var par_x: Array = []
		for place in places:
			var rect: Rect2 = place["rect_sprite"]
			par_x.append([rect.get_center().x, place["index_groupe"]])
		par_x.sort_custom(func(a, b): return a[0] < b[0])
		for k in range(par_x.size()):
			var index: int = par_x[k][1]
			var attendu: GameConstants.Distance = GameConstants.Distance.CLOSE if k % 2 == 0 \
				else GameConstants.Distance.MEDIUM
			_egal(distances[index], attendu, "La colonne %d (x=%.0f) doit être la ligne « %s »"
				% [k, par_x[k][0], noms.get(attendu, "?")])
		# 2. Aucun membre d'une ligne n'est enseveli sous la précédente. La tolérance laisse la place
		#    au chevauchement naturel d'un rang sur l'autre (mesuré : 33 % en extérieur, 46 % dans un
		#    couloir) — mais pas à un empilement, qui valait 100 % avant cette règle.
		var pire := 0.0
		for i in range(places.size()):
			for j in range(i + 1, places.size()):
				var di: int = places[i]["index_groupe"]
				var dj: int = places[j]["index_groupe"]
				if distances[di] == distances[dj]:
					continue
				var a: Rect2 = places[i]["rect_sprite"]
				var b: Rect2 = places[j]["rect_sprite"]
				var recouvre := maxf(0.0, minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x))
				if recouvre > 0.0:
					pire = maxf(pire, recouvre / minf(a.size.x, b.size.x))
		_verifier(pire <= 0.6, "Deux lignes se recouvrent de %.0f %% du plus petit" % (pire * 100.0))
		# 3. La ligne du contact reste une LIGNE : ses trois paires de pieds se suivent de près.
		var pieds_contact: Array[float] = []
		var hauteur_contact := 0.0
		var hauteur_moyenne := 0.0
		for place in places:
			var rect: Rect2 = place["rect_sprite"]
			if distances[place["index_groupe"]] == GameConstants.Distance.CLOSE:
				pieds_contact.append(rect.end.y)
				hauteur_contact = maxf(hauteur_contact, rect.size.y)
			else:
				hauteur_moyenne = maxf(hauteur_moyenne, rect.size.y)
		var ecart: float = pieds_contact.max() - pieds_contact.min()
		_verifier(ecart <= ECRAN.y * 0.05,
			"Les pieds du contact s'étalent sur %.0f px (un V n'est pas un rang en arrière)" % ecart)
		# 4. Et la ligne moyenne reste nettement plus petite : c'est elle qui porte la distance, la
		#    profondeur d'un plateau étant presque plate. 70 % est le plafond de lisibilité déjà
		#    défendu plus haut — dans un couloir le contact est bridé par ses colonnes, donc son
		#    rapport se resserre (mesuré : 48 % en extérieur, 60 % dans un couloir, 82 % avant règle).
		var rapport := hauteur_moyenne / maxf(1.0, hauteur_contact)
		_verifier(rapport <= 0.70,
			"La ligne moyenne fait %.0f %% du contact (attendu : au plus 70 %%)" % (rapport * 100.0))
	_fin(nom)


## Trois lignes de front : le contact, une ligne moyenne, une ligne lointaine.
##
## Chaque ligne profonde prend un INTERVALLE DIFFÉRENT de la ligne de contact. Sinon les deux lignes
## profondes partagent la même abscisse, et celle du fond passe exactement sous celle du milieu : on ne
## peut plus la viser. C'est le défaut que l'auteur a vu entre un centaure « distance moyenne » et un
## chaossorcerer « long » — son étiquette dépassait encore, mais son sprite était sous le centaure.
func test_trois_lignes_ne_se_superposent_pas() -> void:
	var nom := "Trois lignes de front : trois abscisses différentes"
	_debut(nom)
	var distances := _distances([
		GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE,
		GameConstants.Distance.MEDIUM, GameConstants.Distance.LONG])
	var tailles := _tailles([CENTAURE, CENTAURE, CENTAURE, SORCIER, SORCIER])
	for zone in [ZoneDePoseCombat.creer_exterieur(), ZoneDePoseCombat.creer_couloir()]:
		var places := DispositionCombat.calculer(zone, distances, tailles, ECRAN,
			DispositionCombat.ECHELLE_REFERENCE, PANNEAU)
		var moyenne := Rect2()
		var lointaine := Rect2()
		for place in places:
			var rect: Rect2 = place["rect_sprite"]
			if distances[place["index_groupe"]] == GameConstants.Distance.MEDIUM:
				moyenne = rect
			elif distances[place["index_groupe"]] == GameConstants.Distance.LONG:
				lointaine = rect
		var ecart := absf(moyenne.get_center().x - lointaine.get_center().x)
		_verifier(ecart >= moyenne.size.x * 0.6,
			"La ligne lointaine est dégagée de la ligne moyenne (%.0f px d'écart pour %.0f px de large)"
				% [ecart, moyenne.size.x])
		var recouvre := maxf(0.0,
			minf(moyenne.end.x, lointaine.end.x) - maxf(moyenne.position.x, lointaine.position.x))
		var part := recouvre / maxf(1.0, minf(moyenne.size.x, lointaine.size.x))
		_verifier(part <= 0.5,
			"…et elle reste cliquable (%.0f %% du plus petit est recouvert)" % (part * 100.0))
	_fin(nom)


## Le cas de la capture de l'auteur : deux centaures au contact, deux à distance moyenne, un long.
##
## La ligne moyenne a AUTANT de membres que le contact : il ne restait alors aucun intervalle libre
## pour elle, et ses deux membres se posaient PILE sur les centaures — 100 % de leur largeur masquée,
## invisibles et impossibles à viser. « On ne les voit presque pas, ils sont cachés derrière les
## centaures de premier plan. » Une ligne du fond prend maintenant la place la plus LIBRE de ce qui
## reste, dans l'espace que sa propre profondeur lui laisse.
func test_autant_de_membres_que_le_contact() -> void:
	var nom := "Une ligne du fond aussi fournie que le contact reste dégagée"
	_debut(nom)
	var distances := _distances([
		GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE,
		GameConstants.Distance.MEDIUM, GameConstants.Distance.MEDIUM,
		GameConstants.Distance.LONG])
	var tailles := _tailles([CENTAURE, CENTAURE, CENTAURE, CENTAURE, CENTAURE])
	for zone in [ZoneDePoseCombat.creer_exterieur(), ZoneDePoseCombat.creer_couloir()]:
		var places := DispositionCombat.calculer(zone, distances, tailles, ECRAN,
			DispositionCombat.ECHELLE_REFERENCE, PANNEAU)
		_egal(places.size(), 5, "Cinq groupes, cinq places")
		for i in range(places.size()):
			for j in range(places.size()):
				if i == j:
					continue
				var da: int = int(distances[int(places[i]["index_groupe"])])
				var db: int = int(distances[int(places[j]["index_groupe"])])
				# Entre deux MEMBRES D'UNE MÊME ligne, le chevauchement est normal (ils sont côte à
				# côte) ; on ne juge que la plus LOINTAINE de deux lignes différentes — c'est elle
				# qui disparaît derrière l'autre.
				if da == db or float(places[i]["profondeur"]) <= float(places[j]["profondeur"]):
					continue
				var devant: Rect2 = places[i]["rect_sprite"]
				var derriere: Rect2 = places[j]["rect_sprite"]
				var recouvre := maxf(0.0,
					minf(devant.end.x, derriere.end.x) - maxf(devant.position.x, derriere.position.x))
				var part := recouvre / maxf(1.0, derriere.size.x)
				_verifier(part < 0.9, "Une créature du fond (x=%.0f) est ensevelie à %.0f %% sous celle du premier plan (x=%.0f)"
					% [derriere.get_center().x, part * 100.0, devant.get_center().x])
	_fin(nom)


## ==============================================================================
## LA RÈGLE DES SLOTS : 0 = LE PLUS PROCHE
## ==============================================================================

func test_le_slot_zero_est_le_plus_proche() -> void:
	var nom := "Le slot 0 est le plus proche, le dernier est le plus lointain"
	_debut(nom)
	# Volontairement dans le désordre : le plus LOINTAIN est donné en premier.
	var places := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(),
		_distances([GameConstants.Distance.LONG, GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM]),
		_tailles([HUMAIN, HUMAIN, HUMAIN]),
		ECRAN)
	_egal(places.size(), 3, "Trois groupes, trois places")
	for i in range(places.size() - 1):
		var ici: float = places[i]["profondeur"]
		var apres: float = places[i + 1]["profondeur"]
		_verifier(ici <= apres, "La place %d (%.2f) doit être plus proche que la %d (%.2f)"
			% [i, ici, i + 1, apres])
	_egal(places[0]["index_groupe"], 1, "Le groupe CLOSE (rang 1 de la liste) prend le slot 0")
	_egal(places[2]["index_groupe"], 0, "Le groupe LONG (rang 0 de la liste) prend le dernier slot")
	_fin(nom)


func test_une_creature_seule_se_tient_au_milieu() -> void:
	var nom := "Une créature seule se tient au milieu, au premier plan"
	_debut(nom)
	var zone := ZoneDePoseCombat.creer_couloir()
	var places := DispositionCombat.calculer(
		zone,
		_distances([GameConstants.Distance.CLOSE]),
		_tailles([HUMAIN]),
		ECRAN)
	_egal(places.size(), 1, "Un groupe, une place")
	var rect := places[0]["rect_sprite"] as Rect2
	_proche(rect.get_center().x, ECRAN.x * 0.5, 2.0, "La créature est centrée en largeur")
	# La taille est celle du FICHIER à la perspective près, et la silhouette n'est jamais déformée :
	# c'est le rapport largeur/hauteur du sprite qui commande, pas la boîte de l'emplacement.
	_proche(rect.size.x / rect.size.y, HUMAIN.x / HUMAIN.y, 0.01,
		"La silhouette garde les proportions de son sprite")
	var libre := zone.hauteur_pour_profondeur(places[0]["profondeur"]) * ECRAN.y
	_verifier(rect.size.y <= libre + 1.0,
		"Elle tient dans l'espace libre de sa profondeur (%.0f px pour %.0f px)" % [rect.size.y, libre])
	_verifier(rect.size.y >= libre * 0.2,
		"Elle occupe vraiment la scène (%.0f px pour %.0f px libres)" % [rect.size.y, libre])
	_fin(nom)


func test_la_perspective_decroit_avec_la_profondeur() -> void:
	var nom := "La taille suit la ligne de sol : le couloir par sa projection 3D, l'extérieur par sa table"
	_debut(nom)
	# ⭐⭐⭐ COULOIR : la TAILLE ET LA LIGNE viennent de la MÊME projection 3D. Dans la vue, une hauteur
	# projetée est proportionnelle à 1/d, c'est-à-dire au plan de sol (y_sol − 0.5) : le rapport de taille
	# entre deux rangs est donc exactement celui de leurs lignes de sol. Ligne et taille ne peuvent plus
	# se contredire (une créature minuscule au milieu du sol, ou une grande au fond).
	var couloir := ZoneDePoseCombat.creer_couloir()
	var exterieur := ZoneDePoseCombat.creer_exterieur()
	var y_proche := float(couloir.pour_profondeur(0.0)["y_sol"]) - 0.5
	var precedente := couloir.echelle_pour_profondeur(0.0)
	for i in range(11):
		var t := float(i) / 10.0
		var actuelle: float = couloir.echelle_pour_profondeur(t)
		var y_ici := float(couloir.pour_profondeur(t)["y_sol"]) - 0.5
		_proche(actuelle, y_ici / y_proche, 0.0001,
			"À la profondeur %.1f, l'échelle du couloir est celle de sa ligne de sol" % t)
		if i > 0:
			_verifier(actuelle < precedente,
				"L'échelle du couloir décroît (profondeur %.1f : %.3f après %.3f)" % [t, actuelle, precedente])
		precedente = actuelle
	# ⭐⭐ EXTÉRIEUR : sa table du dessin décroît aussi, elle ne dépend que de la profondeur.
	var avant := exterieur.echelle_pour_profondeur(0.0)
	for i in range(1, 11):
		var t := float(i) / 10.0
		var valeur: float = exterieur.echelle_pour_profondeur(t)
		_verifier(valeur < avant,
			"L'échelle de l'extérieur décroît (profondeur %.1f : %.3f après %.3f)" % [t, valeur, avant])
		avant = valeur
	# En revanche la LARGEUR, elle, dépend du terrain : un plateau n'a pas de murs.
	_verifier(exterieur.largeur_pour_profondeur(0.5) > couloir.largeur_pour_profondeur(0.5) * 1.5,
		"En extérieur, la place reste large au fond (%.2f contre %.2f)"
			% [exterieur.largeur_pour_profondeur(0.5), couloir.largeur_pour_profondeur(0.5)])
	_fin(nom)


## ==============================================================================
## LA BANDE DE DISTANCE ET LA PERSPECTIVE
## ==============================================================================

func test_chaque_distance_reste_dans_sa_bande() -> void:
	var nom := "Une créature ne quitte jamais la bande de sa distance"
	_debut(nom)
	# Les bandes de DispositionCombat, redites ici : c'est le contrat, pas un détail d'implémentation.
	var bornes := {
		GameConstants.Distance.CLOSE: Vector2(0.0, 0.16),
		GameConstants.Distance.MEDIUM: Vector2(0.34, 0.56),
		GameConstants.Distance.LONG: Vector2(0.67, 1.0),
	}
	var distances := _distances([
		GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE,
		GameConstants.Distance.MEDIUM, GameConstants.Distance.MEDIUM,
		GameConstants.Distance.LONG, GameConstants.Distance.LONG,
	])
	var places := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(), distances,
		_tailles([HUMAIN, HUMAIN, HUMAIN, HUMAIN, HUMAIN, HUMAIN, HUMAIN]), ECRAN)
	_egal(places.size(), 7,
		"Les sept groupes reçoivent une place (le plafond de cinq est celui de FicheRencontre)")
	for place in places:
		var index: int = place["index_groupe"]
		var bande: Vector2 = bornes[distances[index]]
		var t: float = place["profondeur"]
		_verifier(t >= bande.x - 0.001 and t <= bande.y + 0.001,
			"Le groupe %d (%s) est à la profondeur %.3f, hors de sa bande %.2f-%.2f"
				% [index, GameConstants.Distance.keys()[int(distances[index]) - 1], t, bande.x, bande.y])
	_fin(nom)


func test_le_plus_lointain_est_plus_petit() -> void:
	var nom := "Au fond, une créature est plus petite qu'au premier plan"
	_debut(nom)
	var places := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(),
		_distances([GameConstants.Distance.CLOSE, GameConstants.Distance.LONG]),
		_tailles([HUMAIN, HUMAIN]),
		ECRAN)
	var proche := places[0]["rect_sprite"] as Rect2
	var loin := places[1]["rect_sprite"] as Rect2
	_verifier(loin.size.y < proche.size.y,
		"Le lointain (%.0f px) doit être plus petit que le proche (%.0f px)" % [loin.size.y, proche.size.y])
	_fin(nom)


func test_un_grand_sprite_donne_une_grande_creature() -> void:
	var nom := "Un grand sprite donne une grande créature, et le même pour tous les gabarits"
	_debut(nom)
	var places := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(),
		_distances([GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE]),
		_tailles([BESTIOLE, HUMAIN]),
		ECRAN)
	var petite := places[0]["rect_sprite"] as Rect2
	var moyenne := places[1]["rect_sprite"] as Rect2
	_verifier(moyenne.size.y > petite.size.y,
		"L'humain (%.0f px) doit dépasser la bestiole (%.0f px)" % [moyenne.size.y, petite.size.y])
	_fin(nom)


func test_les_pieds_touchent_le_sol_de_leur_profondeur() -> void:
	var nom := "Les pieds touchent le sol de leur profondeur : personne ne flotte"
	_debut(nom)
	var zone := ZoneDePoseCombat.creer_couloir()
	var places := DispositionCombat.calculer(
		zone,
		_distances([GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM, GameConstants.Distance.LONG]),
		_tailles([HUMAIN, HUMAIN, HUMAIN]),
		ECRAN)
	for place in places:
		var t: float = place["profondeur"]
		var sol: float = float(zone.pour_profondeur(t)["y_sol"]) * ECRAN.y
		var rect := place["rect_sprite"] as Rect2
		_proche(rect.end.y, sol, 1.0,
			"À la profondeur %.2f, le sol est à %.0f px et les pieds à %.0f px" % [t, sol, rect.end.y])
	_fin(nom)


func test_un_colosse_seul_recule() -> void:
	var nom := "Un colosse seul recule au lieu de remplir tout l'écran"
	_debut(nom)
	var zone := ZoneDePoseCombat.creer_couloir()
	var distances := _distances([GameConstants.Distance.CLOSE])
	var ordinaire := DispositionCombat.calculer(zone, distances, _tailles([HUMAIN]), ECRAN)
	var colosse := DispositionCombat.calculer(zone, distances, _tailles([COLOSSE]), ECRAN,
		1.0, Rect2(), 30.0, [GameConstants.Gabarit.GIGANTESQUE])
	var t_ordinaire: float = ordinaire[0]["profondeur"]
	var t_colosse: float = colosse[0]["profondeur"]
	_verifier(t_colosse > t_ordinaire,
		"Le colosse recule (profondeur %.2f contre %.2f)" % [t_colosse, t_ordinaire])
	var rect := colosse[0]["rect_sprite"] as Rect2
	_verifier(rect.size.y < ECRAN.y * 0.55,
		"Le colosse tient dans la scène (%.0f px de haut sur %.0f)" % [rect.size.y, ECRAN.y])
	_fin(nom)


## ==============================================================================
## PERSONNE NE SE RECOUVRE, PERSONNE NE PASSE SOUS L'INTERFACE
## ==============================================================================

func test_aucune_creature_n_en_recouvre_une_autre() -> void:
	var nom := "Deux créatures d'une même ligne ne se recouvrent jamais"
	_debut(nom)
	var distances := _distances([
		GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE,
		GameConstants.Distance.LONG, GameConstants.Distance.LONG,
	])
	var places := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(), distances,
		_tailles([HUMAIN, BESTIOLE, HUMAIN, HUMAIN, BESTIOLE]), ECRAN)
	var rects := _sprites(places)
	_egal(places.size(), 5, "Cinq groupes, cinq places")
	for i in range(rects.size()):
		for j in range(i + 1, rects.size()):
			var meme_ligne: bool = distances[places[i]["index_groupe"]] == distances[places[j]["index_groupe"]]
			var inter := rects[i].intersection(rects[j])
			var aire := inter.size.x * inter.size.y
			var plus_petite := minf(rects[i].get_area(), rects[j].get_area())
			if meme_ligne:
				# Sur une même ligne, les colonnes sont disjointes : le recouvrement doit être NUL.
				_verifier(aire <= 0.5,
					"Les places %d et %d sont sur la même ligne et se recouvrent (%s / %s)"
						% [i, j, str(rects[i]), str(rects[j])])
			else:
				# Entre deux lignes, la perspective fait passer la lointaine derrière : c'est une
				# occlusion normale, mais aucune créature ne doit disparaître entièrement.
				_verifier(aire <= plus_petite * 0.4,
					"La place %d est cachée à %.0f %% par la place %d"
						% [i, 100.0 * aire / maxf(1.0, plus_petite), j])
	_fin(nom)


func test_rien_ne_passe_sous_le_panneau_des_actions() -> void:
	var nom := "Aucune créature ne passe sous le panneau des actions"
	_debut(nom)
	var places := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_couloir(),
		_distances([GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE]),
		_tailles([HUMAIN, HUMAIN]),
		ECRAN, DispositionCombat.ECHELLE_REFERENCE, PANNEAU)
	for place in places:
		var rect := place["rect"] as Rect2
		_verifier(not rect.intersects(PANNEAU),
			"Une créature empiète sur le panneau (%s contre %s)" % [str(rect), str(PANNEAU)])
		_verifier(rect.position.x >= 0.0 and rect.end.x <= ECRAN.x,
			"Elle est restée dans l'écran (%s)" % str(rect))
	_fin(nom)


func test_les_morts_font_avancer_les_survivants() -> void:
	var nom := "Quand une ligne s'éclaircit, les survivants avancent"
	_debut(nom)
	var zone := ZoneDePoseCombat.creer_couloir()
	var avant := DispositionCombat.calculer(
		zone,
		_distances([GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE, GameConstants.Distance.LONG]),
		_tailles([HUMAIN, HUMAIN, HUMAIN]), ECRAN)
	# Le groupe lointain est mort : il disparaît de la liste, rien d'autre ne change.
	var apres := DispositionCombat.calculer(
		zone,
		_distances([GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE]),
		_tailles([HUMAIN, HUMAIN]), ECRAN)
	var moyenne_avant := 0.0
	for place in avant:
		moyenne_avant += float(place["profondeur"])
	moyenne_avant /= float(avant.size())
	var moyenne_apres := 0.0
	for place in apres:
		moyenne_apres += float(place["profondeur"])
	moyenne_apres /= float(apres.size())
	_verifier(moyenne_apres < moyenne_avant,
		"Les survivants doivent avancer (%.3f avant, %.3f après)" % [moyenne_avant, moyenne_apres])
	_fin(nom)


## ==============================================================================
## EXTÉRIEUR : TOUTE LA LARGEUR, MAIS PAS LE CIEL
## ==============================================================================

func test_en_exterieur_les_creatures_s_etalent() -> void:
	var nom := "En extérieur, une ligne s'étale sur toute la largeur (et personne ne monte au ciel)"
	_debut(nom)
	# Une seule ligne de trois créatures : c'est elle qui montre la largeur disponible.
	var distances := _distances([
		GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE, GameConstants.Distance.CLOSE,
	])
	var tailles := _tailles([HUMAIN, HUMAIN, HUMAIN])
	var couloir := DispositionCombat.calculer(ZoneDePoseCombat.creer_couloir(), distances, tailles, ECRAN)
	var exterieur := DispositionCombat.calculer(ZoneDePoseCombat.creer_exterieur(), distances, tailles, ECRAN)
	var serre := _ecart(couloir)
	var large := _ecart(exterieur)
	_verifier(large > serre * 1.5,
		"L'extérieur doit s'étaler bien plus que le couloir (%.0f px contre %.0f px)" % [large, serre])
	# La règle de l'auteur : les slots lointains ne doivent pas finir dans le fond du décor.
	var distances_melange := _distances([GameConstants.Distance.CLOSE, GameConstants.Distance.LONG])
	var melange := DispositionCombat.calculer(
		ZoneDePoseCombat.creer_exterieur(), distances_melange, _tailles([HUMAIN, HUMAIN]), ECRAN)
	var zone := ZoneDePoseCombat.creer_exterieur()
	for place in melange:
		var t: float = place["profondeur"]
		var plafond: float = float(zone.pour_profondeur(t)["y_plafond"]) * ECRAN.y
		var rect := place["rect_sprite"] as Rect2
		_verifier(rect.position.y >= plafond - 1.0,
			"À la profondeur %.2f, le haut autorisé est %.0f px et le sprite monte à %.0f px"
				% [t, plafond, rect.position.y])
	_fin(nom)


## L'écart horizontal entre la créature la plus à gauche et la plus à droite.
func _ecart(places: Array[Dictionary]) -> float:
	if places.is_empty():
		return 0.0
	var gauche := INF
	var droite := -INF
	for place in places:
		var rect := place["rect_sprite"] as Rect2
		gauche = minf(gauche, rect.position.x)
		droite = maxf(droite, rect.end.x)
	return droite - gauche
