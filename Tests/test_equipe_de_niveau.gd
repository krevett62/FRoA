extends Node

## ⭐⭐⭐ L'ÉQUIPE D'UN NIVEAU (21 déc. 2026, demande de l'auteur) : la ZONE DE DÉPLOIEMENT (les cases où le joueur pose
## ses unités au début du combat) et les SLOTS (combien il peut en jouer).
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI, ET C'EST LE CŒUR :
##   1. LE NOMBRE DE SLOTS VIENT DU NOMBRE DE NŒUDS — jamais d'un champ à tenir à jour : deux nœuds, deux places ;
##   2. la zone rend les cases que le déploiement attend, dans L'ORDRE DE LECTURE (celui dans lequel les unités s'y
##      posent), et sa taille se compte en cases, pas en pixels ;
##   3. un niveau SANS zone ne dit rien du tout — liste vide, le moteur retombe sur ses bandes, et un niveau sans
##      zone reste jouable ;
##   4. un slot VIDE compte mais ne joue personne, et un modèle posé après coup est bien pris en compte.
##
## ⚠️ AUCUNE DONNÉE DU JEU N'EST RECOPIÉE : les cases attendues sont CALCULÉES ici, à partir de la position et de la
## taille que l'essai a lui-même posées. La carte de l'auteur n'est lue que pour ce qui ne dépend pas de son dessin —
## elle porte une équipe, et la zone qu'elle déclare compte bien ses propres cases — jamais pour ses cases à elle.

var echecs: Array[String] = []


## ⚠️⚠️ AUCUNE ÉCRITURE DANS LES FICHIERS DE L'AUTEUR (convention du projet) : une unité fabriquée traverse la montée
## de niveau, et tout ce petit monde écrit dans `user://` quand une partie se sauvegarde.
func _rediriger_les_ecritures() -> void:
	DirAccess.make_dir_recursive_absolute("user://test_tmp")
	GameState.dossier_sauvegardes = "user://test_tmp/sauvegardes"
	GameState.slot_actuel = 8
	DirAccess.make_dir_recursive_absolute(GameState.dossier_sauvegardes)
	Options.chemin = "user://test_tmp/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://test_tmp/regions"


func _debut(nom_test: String) -> void:
	_rediriger_les_ecritures()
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
		echecs.append("%s (attendu %s, obtenu %s)" % [message, str(attendu), str(valeur)])


## UNE ÉQUIPE MONTÉE À LA MAIN : son nœud, sa zone (au pixel près, ce qu'un clic ne sait pas faire) et autant de
## slots qu'on en demande. Aucune ressource du disque n'est touchée.
func _une_equipe(taille_de_la_zone: Vector2i, nombre_de_slots: int, coin: Vector2 = Vector2.ZERO) -> EquipeDeNiveau:
	var equipe := EquipeDeNiveau.new()
	if taille_de_la_zone != Vector2i.ZERO:
		var zone := ZoneDeDeploiement.new()
		zone.taille_en_cases = taille_de_la_zone
		zone.position = coin
		equipe.add_child(zone)
	for i in range(nombre_de_slots):
		var slot := UniteStrategique.new()
		slot.name = "Slot%d" % (i + 1)
		equipe.add_child(slot)
	add_child(equipe)
	return equipe


## ==============================================================================
## 1. LA ZONE : SES CASES, ET LEUR ORDRE
## ==============================================================================

func test_la_zone_donne_ses_cases_dans_l_ordre_de_lecture() -> void:
	_debut("la zone donne ses cases dans l'ordre de lecture")

	var cote := ZoneDeDeploiement.TAILLE_DE_CASE_PAR_DEFAUT
	var largeur := 3
	var hauteur := 2
	var coin := Vector2(cote) * Vector2(4, 5)
	var equipe := _une_equipe(Vector2i(largeur, hauteur), 0, coin)

	var cases := equipe.cases_de_deploiement()
	_egal(cases.size(), largeur * hauteur, "La zone compte ses cases en CASES, pas en pixels")

	# ⚠️ L'ORDRE ATTENDU EST CONSTRUIT ICI, avec les mêmes bornes : toute la première rangée, puis la suivante. C'est
	# celui qu'un déploiement suit (la première unité sur la première case).
	var attendues: Array[Vector2i] = []
	for y in range(5, 5 + hauteur):
		for x in range(4, 4 + largeur):
			attendues.append(Vector2i(x, y))
	_egal(cases, attendues, "Les cases sont celles de la zone, de haut en bas et de gauche à droite")

	# ⚠️ ET ELLE EST FORGIVANTE SUR L'ALIGNEMENT : à trois pixels de travers, elle prend la même case plutôt que de se
	# vider. Une zone qui se vide au moindre déplacement ne sert à rien.
	equipe.zone().position = coin + Vector2(3, 3)
	_egal(
		equipe.cases_de_deploiement(),
		attendues,
		"Une zone décalée de trois pixels garde ses cases"
	)
	equipe.queue_free()
	_fin("la zone donne ses cases dans l'ordre de lecture")


## ==============================================================================
## 2. LES SLOTS : LE NOMBRE DE NŒUDS, RIEN D'AUTRE
## ==============================================================================

func test_le_nombre_de_slots_est_le_nombre_de_noeuds() -> void:
	_debut("le nombre de slots est le nombre de nœuds")

	var aucune := _une_equipe(Vector2i(2, 2), 0)
	_egal(aucune.nombre_de_slots(), 0, "Une équipe sans nœud n'accorde aucune place")

	var une := _une_equipe(Vector2i(2, 2), 1)
	_egal(une.nombre_de_slots(), 1, "Un nœud, une place")
	_egal(une.unites_remplies().size(), 0, "Un slot vide compte mais ne joue personne")

	une.add_child(UniteStrategique.new())
	_egal(une.nombre_de_slots(), 2, "Le compte suit les nœuds : aucun champ à tenir à jour")

	# ⭐ UN SLOT QUI PORTE QUELQU'UN : une unité prêtée par le niveau, déjà là au premier tour.
	var modele := FicheEntite.new()
	modele.nom = "Prêtée"
	une.slots()[0].modele = modele
	_egal(une.unites_remplies().size(), 1, "Un slot rempli prête son unité")
	_egal(une.unites_remplies()[0].nom, "Prêtée", "…et c'est bien la sienne")
	_egal(une.nombre_de_slots(), 2, "Il n'a pas changé le nombre de places : il comptait déjà")

	une.queue_free()
	aucune.queue_free()
	_fin("le nombre de slots est le nombre de nœuds")


## ==============================================================================
## 3. SANS ZONE, LE NIVEAU NE DIT RIEN
## ==============================================================================

func test_un_niveau_sans_zone_ne_dit_rien() -> void:
	_debut("un niveau sans zone ne dit rien")

	var equipe := _une_equipe(Vector2i.ZERO, 1)
	_egal(equipe.zone(), null, "Aucune zone déclarée")
	_egal(
		equipe.cases_de_deploiement().size(),
		0,
		"Aucune case imposée : le moteur déploiera par bandes, comme il l'a toujours fait"
	)
	equipe.queue_free()
	_fin("un niveau sans zone ne dit rien")


## ==============================================================================
## 4. LA CARTE DE L'AUTEUR SE LIT PAR CES CLASSES (et sans rien lui imposer)
## ==============================================================================

func test_la_carte_du_projet_livre_une_equipe() -> void:
	_debut("la carte du projet livre une équipe")

	var chemin := "res://Scenes/Maps/Strategiques/Niveau_1.tscn"
	if not ResourceLoader.exists(chemin):
		print("(la carte de l'auteur n'existe pas — essai ignoré)")
		return

	var carte := (load(chemin) as PackedScene).instantiate()
	add_child(carte)
	var equipe := _trouver_equipe(carte)
	_verifier(equipe != null, "La carte porte une équipe (EquipeDeNiveau)")

	if equipe != null:
		var zone := equipe.zone()
		_verifier(zone != null, "…et une zone de déploiement")
		if zone != null:
			var cases := equipe.cases_de_deploiement()
			# ⚠️ On vérifie le MÉCANISME, jamais le dessin de l'auteur : sa zone compte EXACTEMENT les cases qu'elle
			# annonce, et aucune ne revient deux fois. Sa taille, elle, lui appartient.
			_egal(
				cases.size(),
				zone.taille_en_cases.x * zone.taille_en_cases.y,
				"La zone de la carte compte bien ses propres cases (%dx%d)"
					% [zone.taille_en_cases.x, zone.taille_en_cases.y]
			)
			var uniques := {}
			for case in cases:
				uniques[case] = true
			_egal(uniques.size(), cases.size(), "…et aucune case n'y revient deux fois")
		print("(équipe de la carte : %d case(s) de déploiement, %d slot(s))"
			% [equipe.cases_de_deploiement().size(), equipe.nombre_de_slots()])

	carte.queue_free()
	_fin("la carte du projet livre une équipe")


## L'équipe d'une carte, où qu'elle soit rangée sous la racine — on cherche par le TYPE, jamais par le nom.
func _trouver_equipe(noeud: Node) -> EquipeDeNiveau:
	if noeud is EquipeDeNiveau:
		return noeud
	for enfant in noeud.get_children():
		var trouvee := _trouver_equipe(enfant)
		if trouvee != null:
			return trouvee
	return null
