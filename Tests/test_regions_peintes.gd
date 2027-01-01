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
