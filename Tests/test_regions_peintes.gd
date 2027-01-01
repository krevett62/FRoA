extends Node

## ⭐⭐⭐ LES RÉGIONS PEINTES ET LES DÉCORS DE COMBAT DE LA CARTE (8 jan. 2027).
##
## Deux mécanismes, et rien de figé :
##   1. une région BORNÉE qui déclare des biomes les peint sur TOUTE sa grille, et tous ses lieux et ses portes
##      se tiennent sur des cases franchissables qui communiquent entre elles (on doit toujours pouvoir voyager
##      d'un lieu à l'autre : un site posé sur la mer ou coupé du monde est une carte cassée) ;
##   2. un combat qui éclate sur la carte de région prend le décor du TERRAIN de la case où se tient l'équipe
##      pour le moment du jour (jour ou nuit), sinon les fonds génériques de la région, sinon rien (l'écran est
##      alors photographié). Voir Worldmap._fonds_de_combat_de_la_case.
##
## ⚠️ AUCUNE DONNÉE N'EST RECOPIÉE : les régions viennent du catalogue (`DefinitionsRegions.get_tous`), les
## terrains des essais sont montés en code. Les régions pas encore peintes (biomes vides) ne sont pas un échec :
## elles n'ont simplement rien à vérifier ici.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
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


## ==============================================================================
## 1. LES RÉGIONS PEINTES
## ==============================================================================

## Toute région bornée qui déclare des biomes doit être peinte sur chacune de ses cases ; chaque biome est un
## `FicheTypeDeTerrain` ; et tous ses lieux et ses portes sont dans la grille, sur des cases franchissables, et
## joignables les uns aux autres.
func test_les_regions_bornees_peintes_couvrent_leur_grille_et_relient_leurs_lieux() -> void:
	_debut("Chaque région bornée et peinte couvre sa grille et relie tous ses lieux")

	var regions_peintes := 0
	for region in DefinitionsRegions.get_tous():
		if region == null or not region.est_bornee() or region.biomes.is_empty():
			continue
		regions_peintes += 1
		var nom := region.id
		for biome in region.biomes:
			_verifier(biome is FicheTypeDeTerrain, "%s : chaque biome déclaré est un terrain" % nom)

		# 1. LA GRILLE ENTIÈRE EST PEINTE : aucune case ne retombe sur le coût neutre ou la couleur par défaut.
		var cases_peintes := 0
		for rangee in range(region.hauteur_grille):
			for colonne in range(region.largeur_grille):
				if region.get_biome(Vector2i(colonne, rangee)) != null:
					cases_peintes += 1
		_egal(cases_peintes, region.largeur_grille * region.hauteur_grille,
			"%s : les %d cases de la grille portent un terrain peint" % [nom, region.largeur_grille * region.hauteur_grille])

		# 1 bis. QUAND ELLE DÉCLARE UNE CARTE PEINTE : son dessin de tuiles couvre lui aussi toute la grille.
		if region.carte_peinte != null:
			var couches := CarteRegionale.extraire_les_couches(region.carte_peinte)
			_verifier(not couches.is_empty(), "%s : sa carte peinte porte au moins une couche de tuiles" % nom)
			for rangee in range(region.hauteur_grille):
				for colonne in range(region.largeur_grille):
					var peinte := false
					for couche in couches:
						if couche.get_cell_source_id(Vector2i(colonne, rangee)) != -1:
							peinte = true
					_verifier(peinte, "%s : la case (%d, %d) du dessin peint est peinte" % [nom, colonne, rangee])
			for couche in couches:
				couche.free()

		# 2. LIEUX ET PORTES : dans la grille, sur une case franchissable, et tous joignables entre eux.
		var points: Array[Vector2i] = []
		for site in region.get_sites():
			if site != null:
				points.append(site.case_carte)
		for liaison in region.liaisons:
			if liaison != null:
				points.append(liaison.case_depart)
		for point in points:
			_verifier(region.est_dans_la_grille(point), "%s : la case %s est dans la grille" % [nom, str(point)])
			_verifier(region.est_franchissable(point),
				"%s : la case %s d'un lieu ou d'une porte est franchissable" % [nom, str(point)])
		for i in range(points.size()):
			for j in range(i + 1, points.size()):
				_verifier(Voyage.est_joignable(region, points[i], points[j]),
					"%s : on peut marcher de %s à %s" % [nom, str(points[i]), str(points[j])])

	_verifier(regions_peintes > 0, "Au moins une région du jeu est peinte")
	_fin("Chaque région bornée et peinte couvre sa grille et relie tous ses lieux")


## ==============================================================================
## 2. LES DÉCORS DE COMBAT DE LA CARTE
## ==============================================================================

## `Worldmap._fonds_de_combat_de_la_case` : le décor du terrain de la case (jour ou nuit), sinon ceux, génériques,
## de la région, sinon liste vide. On éprouve le mécanisme sur une petite région montée en code.
func test_les_decors_de_combat_suivent_le_terrain_et_le_moment() -> void:
	_debut("Les décors de combat de la carte suivent le terrain et le moment du jour")

	var decor_jour := GradientTexture2D.new()
	var decor_nuit := GradientTexture2D.new()
	var decor_region := GradientTexture2D.new()

	var avec_decors := FicheTypeDeTerrain.new()
	avec_decors.id = "essai_avec_decors"
	var liste_jour: Array[Texture2D] = [decor_jour]
	var liste_nuit: Array[Texture2D] = [decor_nuit]
	avec_decors.fonds_combat_jour = liste_jour
	avec_decors.fonds_combat_nuit = liste_nuit
	var sans_decors := FicheTypeDeTerrain.new()
	sans_decors.id = "essai_sans_decors"

	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.largeur_grille = 2
	region.hauteur_grille = 1
	region.biomes = [avec_decors, sans_decors] as Array[FicheTypeDeTerrain]
	region.biomes_cases = {Vector2i(0, 0): 0, Vector2i(1, 0): 1}
	region.backgrounds_combat = [decor_region] as Array[Texture2D]

	GameState.region = region
	GameState.equipe_active = null
	GameState.temps = TempsJeu.new(1, 12.0)
	var lieu := FicheSite.new()
	lieu.case_carte = Vector2i(0, 0)
	GameState.site_actuel = lieu

	# La carte seule, sans sa scène : la règle vit dans la méthode et ne lit aucune commande.
	var carte := (load("res://Scenes/World/worldmap.gd") as Script).new() as Control
	carte.set("region", region)

	var fonds: Variant = carte.call("_fonds_de_combat_de_la_case")
	_verifier(fonds is Array and fonds.size() == 1, "Le jour sur un terrain qui déclare un décor : un fond")
	_egal(fonds[0] if fonds.size() > 0 else null, decor_jour, "…et c'est son décor de JOUR")

	GameState.temps = TempsJeu.new(1, 23.0)
	fonds = carte.call("_fonds_de_combat_de_la_case")
	_verifier(fonds is Array and fonds.size() == 1, "La nuit : un fond")
	_egal(fonds[0] if fonds.size() > 0 else null, decor_nuit, "…et c'est son décor de NUIT")

	# Un terrain sans décor laisse les fonds GÉNÉRIQUES de la région parler.
	lieu.case_carte = Vector2i(1, 0)
	GameState.site_actuel = lieu
	fonds = carte.call("_fonds_de_combat_de_la_case")
	_verifier(fonds is Array and fonds.size() == 1, "Un terrain sans décor : la région répond")
	_egal(fonds[0] if fonds.size() > 0 else null, decor_region, "…avec son fond générique")

	# Ni le terrain ni la région : aucune image imposée (l'appelant photographie l'écran).
	region.backgrounds_combat = [] as Array[Texture2D]
	fonds = carte.call("_fonds_de_combat_de_la_case")
	_verifier(fonds is Array and fonds.is_empty(),
		"Sans décor de terrain ni de région : liste vide (la capture de l'écran sert de repli)")

	carte.free()
	GameState.region = null
	GameState.site_actuel = null
	SocleDuProjet.rendre()
	_fin("Les décors de combat de la carte suivent le terrain et le moment du jour")


## ==============================================================================
## 3. LA CARTE PEINTE : UN DESSIN DE TUILES, DES ZONES DE TERRAIN QUI NE DESSINENT RIEN
## ==============================================================================

## ⭐⭐⭐ LA CARTE PEINTE (8 jan. 2027, demande de l'auteur : « comme pour le mode stratégique, peindre une carte
## et peindre dessus des zones de typeTerrain qui ne dessinent rien, elles sont juste là pour représenter les
## caractéristiques du terrain ») :
##   • les `TileMapLayer` de la scène sont le DESSIN, détachés de la scène et rendus dans le repère de sa racine ;
##   • les `ZoneDeTerrain` sont la DONNÉE du terrain : `FicheRegion.get_biome` les lit (coût, franchise, décors
##     de combat), et une scène sans AUCUNE zone laisse la grille interne (`biomes_cases`) répondre ;
##   • l'échelle des tuiles les fait tomber pile sur la grille hexagonale de la région (`GrilleHexagonale`).
## ⚠️ La scène d'essai est montée ICI, avec le VRAI TileSet hexagone du projet mais des terrains d'essai : aucune
## donnée de l'auteur n'est recopiée.
func test_une_carte_peinte_donne_son_dessin_et_ses_terrains() -> void:
	_debut("Une carte peinte donne son dessin et ses terrains")

	var tileset: TileSet = load("res://Assets/Textures/Tilesets/Hex/overworld_hex_tileset.tres")
	_verifier(tileset != null and tileset.tile_shape == TileSet.TILE_SHAPE_HEXAGON,
		"Le TileSet hexagone du projet est bien hexagonal")
	var source: int = tileset.get_source_id(0)
	var cote := Vector2(tileset.tile_size)

	var plaine := FicheTypeDeTerrain.new()
	plaine.id = "essai_plaine"
	plaine.cout_heures = 1.0
	var marais := FicheTypeDeTerrain.new()
	marais.id = "essai_marais"
	marais.cout_heures = 2.5
	var eau := FicheTypeDeTerrain.new()
	eau.id = "essai_eau"
	eau.cout_heures = 0.0 # infranchissable en hexcrawl

	# LA SCÈNE, comme l'auteur la peint : une couche de tuiles et des zones posées sur le coin de leurs cases.
	var racine := Node2D.new()
	var couche := TileMapLayer.new()
	couche.name = "Carte"
	couche.tile_set = tileset
	racine.add_child(couche)
	couche.owner = racine
	couche.set_cell(Vector2i(0, 0), source, Vector2i(0, 0))
	couche.set_cell(Vector2i(3, 0), source, Vector2i(1, 0))

	var zone_marais := ZoneDeTerrain.new()
	zone_marais.taille_en_cases = Vector2i(1, 2)
	zone_marais.type_de_terrain = marais
	zone_marais.position = couche.map_to_local(Vector2i(1, 0)) - cote * 0.5
	racine.add_child(zone_marais)
	zone_marais.owner = racine

	# Une seconde zone posée PAR-DESSUS la première : la dernière rencontrée gagne, case par case.
	var zone_eau := ZoneDeTerrain.new()
	zone_eau.taille_en_cases = Vector2i(1, 1)
	zone_eau.type_de_terrain = eau
	zone_eau.position = couche.map_to_local(Vector2i(1, 1)) - cote * 0.5
	racine.add_child(zone_eau)
	zone_eau.owner = racine

	# Une zone SANS TYPE : elle ne peint rien du tout — ni terrain, ni effacement de celui d'en dessous.
	var pas_finie := ZoneDeTerrain.new()
	pas_finie.taille_en_cases = Vector2i(1, 1)
	pas_finie.position = couche.map_to_local(Vector2i(0, 0)) - cote * 0.5
	racine.add_child(pas_finie)
	pas_finie.owner = racine

	var peinte := PackedScene.new()
	_egal(peinte.pack(racine), OK, "La carte peinte d'essai s'emballe en scène")
	var lue := CarteRegionale.lire_les_terrains(peinte)
	_egal(lue.size(), 2, "Les zones peintes rendent deux cases de terrain (la case sans type ne compte pas)")
	_egal(lue.get(Vector2i(1, 0), null), marais, "…le marais à sa case")
	_egal(lue.get(Vector2i(1, 1), null), eau, "…et l'eau par-dessus, là où les deux zones se recouvrent")
	_verifier(not lue.has(Vector2i(0, 0)), "Une zone sans type ne peint aucune case")

	# LES TERRAINS DE LA RÉGION viennent des zones peintes dès qu'il y en a, et de la grille interne sinon.
	var region := FicheRegion.new()
	region.id = "region_peinte_d_essai"
	region.largeur_grille = 4
	region.hauteur_grille = 1
	region.biomes = [plaine] as Array[FicheTypeDeTerrain]
	var grille_interne := {}
	for x in range(region.largeur_grille):
		grille_interne[Vector2i(x, 0)] = 0
	region.biomes_cases = grille_interne
	_egal(region.get_biome(Vector2i(0, 0)), plaine, "Sans carte peinte, la grille interne répond")
	region.carte_peinte = peinte
	_egal(region.get_biome(Vector2i(1, 0)), marais, "Avec une carte peinte, ce sont ses zones qui répondent")
	_egal(region.get_biome(Vector2i(1, 1)), eau, "…même hors de la ligne peinte de la grille interne")
	_egal(region.get_biome(Vector2i(0, 0)), null, "Une case que les zones ne couvrent pas n'a pas de terrain")
	_egal(region.cout_de_case(Vector2i(1, 0)), marais.cout_heures, "…et le coût vient du terrain de la zone")
	_verifier(not region.est_franchissable(Vector2i(1, 1)), "Une zone de terrain infranchissable ferme la case")
	_egal(region.cout_de_case(Vector2i(0, 0)), region.cout_heures_par_case,
		"Une case sans terrain garde le coût neutre de la région")

	# LE DESSIN : les calques de tuiles sortent de la scène, détachés et vivants, sans ses zones.
	var couches := CarteRegionale.extraire_les_couches(peinte)
	_egal(couches.size(), 1, "La scène rend une couche de tuiles, et rien d'autre")
	if couches.size() == 1:
		_verifier(couches[0].get_parent() == null, "La couche rendue est détachée de sa scène")
		_verifier(couches[0].get_cell_source_id(Vector2i(0, 0)) != -1, "…et garde ses tuiles peintes")
		_verifier(couches[0].get_cell_source_id(Vector2i(3, 0)) != -1, "…jusqu'à la dernière")
		couches[0].free()

	# UNE SCÈNE SANS AUCUNE ZONE laisse la grille interne répondre : on peut peindre le dessin d'abord, les zones
	# ensuite — ou jamais.
	var racine_nue := Node2D.new()
	var couche_nue := TileMapLayer.new()
	couche_nue.tile_set = tileset
	racine_nue.add_child(couche_nue)
	couche_nue.owner = racine_nue
	var peinte_nue := PackedScene.new()
	peinte_nue.pack(racine_nue)
	region.carte_peinte = peinte_nue
	_egal(region.get_biome(Vector2i(2, 0)), plaine,
		"Une carte peinte sans aucune zone laisse la grille interne répondre")

	# L'ÉCHELLE : une tuile peinte, mise à l'échelle, tombe pile sur le centre de l'hexagone de la grille.
	var echelle := CarteRegionale.echelle_des_tuiles(region, cote)
	for case_visee in [Vector2i(0, 0), Vector2i(3, 1), Vector2i(19, 11)]:
		var peinte_au_centre: Vector2 = couche.map_to_local(case_visee) * echelle
		var grille_au_centre: Vector2 = GrilleHexagonale.centre_en_pixels(case_visee, region.taille_hex)
		_verifier(peinte_au_centre.is_equal_approx(grille_au_centre),
			"La case %s peinte tombe sur l'hexagone de la grille (%s vs %s)"
			% [str(case_visee), str(peinte_au_centre), str(grille_au_centre)])

	# Aucune carte, aucune couche, aucun terrain : le pont se tait sans erreur.
	_verifier(CarteRegionale.lire_les_terrains(null).is_empty(), "Sans scène, aucun terrain peint")
	_verifier(CarteRegionale.extraire_les_couches(null).is_empty(), "Sans scène, aucune couche")

	racine_nue.free()
	racine.free()
	_fin("Une carte peinte donne son dessin et ses terrains")
