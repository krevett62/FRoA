extends Node

## LE BOUTON D'ACTION DE LA CARTE DU MONDE — UN SEUL BOUTON POUR DEUX GESTES.
##
## ⭐⭐⭐ Demande de l'auteur (24 déc. 2026) : « les boutons "voyager/continuer la route" et "entrer dans…" pourraient
## être un seul et même bouton : lieu cliqué et l'équipe est sur ce lieu "entrer dans…", lieu cliqué et l'équipe n'y
## est pas "voyager vers…" et voilà (ça épure et ça fait encore gagner un bouton). Rien de cliqué/sélectionné, bouton
## grisé "aucun lieu sélectionné" ? »
##
## Ce qui est mesuré ici, c'est ce MÉCANISME, et rien d'autre : il n'y a plus deux boutons, et ce qu'un seul dit
## dépend d'UNE chose — où se tient l'équipe par rapport à ce qui est visé.
##
## ⚠️ AUCUN NOM DE LIEU N'EST RECOPIÉ : le lieu de départ et son voisin viennent de `DefinitionsSites`, et les
## phrases comparées se construisent avec le NOM DE LA FICHE. Changer les lieux du jeu ne fait pas tomber cet essai.
##
## ⚠️ ET ON N'ESSAIE PAS DE CLIQUER « ENTRER » : ce geste-là change d'écran (le hub, le donjon), et un essai qui
## quitte sa scène ne mesure plus rien. Le clic est donc éprouvé du côté de la MARCHE, où il ne fait que mettre en
## route ; l'entrée, elle, est éprouvée partout où elle se fait sans quitter l'écran (voir test_entrees_donjon,
## test_points_d_interet, test_equipes_et_lieux).

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# Le projet entier est rendu à son état de référence (système, dossiers, fenêtres, partie SANS ÉQUIPE) : la
	# carte se regarde dans un état connu, et sans équipe c'est justement son premier cas (voir
	# Tests/socle_du_projet.gd).
	SocleDuProjet.rendre()
	# ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE SONT REDIRIGÉS AVANT TOUT : mettre en route une équipe écrit la partie (voir
	# la règle du projet — dossier de test et slot 8, options, régions).
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"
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


## UNE ÉQUIPE DE L'ESSAI, montée en code : des fiches neuves, jamais celles du roster de l'auteur.
func _equipe_d_essai(membres: int = 2) -> PartyData:
	var equipe: PartyData = GameState.creer_equipe("Les Témoins")
	for i in range(membres):
		var fiche := FicheEntite.new()
		fiche.nom = "Témoin %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


func _carte() -> Control:
	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate() as Control
	add_child(carte)
	return carte


func _bouton(carte: Node) -> Button:
	return carte.find_child("BtnAction", true, false) as Button


## Les commandes de la colonne, par leur nom — c'est là que se voit « un seul bouton ».
func _boutons_de_la_colonne(carte: Node) -> Array[String]:
	var noms: Array[String] = []
	var colonne := carte.find_child("Colonne", true, false)
	if colonne == null:
		return noms
	for enfant in colonne.get_children():
		if enfant is Button:
			noms.append(String(enfant.name))
	return noms


## ==============================================================================
## 1. IL N'Y EN A PLUS QU'UN
## ==============================================================================

func test_un_seul_bouton_remplace_les_deux() -> void:
	_debut("La carte n'a plus qu'un bouton : les deux anciens ont fusionné")

	var carte := _carte()
	var bouton := _bouton(carte)
	_verifier(bouton != null, "La carte porte UN bouton d'action (« BtnAction »)")
	_verifier(carte.find_child("BtnVoyager", true, false) == null, "…et plus le bouton de voyage")
	_verifier(carte.find_child("BtnEntrer", true, false) == null, "…ni celui d'entrée : ils ont fusionné")

	var boutons := _boutons_de_la_colonne(carte)
	_verifier(boutons.has("BtnAction"), "Le bouton habite la colonne des commandes (%s)" % str(boutons))
	_egal(boutons.count("BtnAction"), 1, "…et il n'y en a qu'un seul")

	remove_child(carte)
	carte.free()
	_fin("La carte n'a plus qu'un bouton : les deux anciens ont fusionné")


## ==============================================================================
## 2. CE QU'IL DIT DÉPEND D'UNE SEULE CHOSE : OÙ EST L'ÉQUIPE
## ==============================================================================

func test_le_libelle_dit_ou_est_l_equipe() -> void:
	_debut("Le bouton dit « Entrer dans … » sur le lieu, « Voyager vers … » ailleurs, et se tait quand il n'y a rien")

	var depart := DefinitionsSites.get_site_de_depart()
	var voisins := DefinitionsSites.get_voisins(depart) if depart != null else [] as Array[FicheSite]
	_verifier(depart != null and not voisins.is_empty(), "Le lieu de départ a au moins un voisin à viser")
	if depart == null or voisins.is_empty():
		_fin("Le bouton dit « Entrer dans … » sur le lieu, « Voyager vers … » ailleurs, et se tait quand il n'y a rien")
		return
	var ailleurs: FicheSite = voisins[0]

	var carte := _carte()
	var bouton := _bouton(carte)
	if bouton == null:
		_fin("Le bouton dit « Entrer dans … » sur le lieu, « Voyager vers … » ailleurs, et se tait quand il n'y a rien")
		return

	# ── RIEN DE CHOISI, ET PERSONNE SOUS LES PIEDS : le seul cas où il n'y a vraiment rien à faire. On le pose
	# exprès — c'est l'état d'une équipe sur une PORTE, ou d'une carte sans personne (voir GameState.site_actuel).
	GameState.site_actuel = null
	carte.call("_rafraichir")
	_egal(
		bouton.text, "Aucun lieu sélectionné",
		"Rien de choisi et personne sous les pieds : le bouton grisé dit « Aucun lieu sélectionné »"
	)
	_verifier(bouton.disabled, "…et il est fermé, comme l'a demandé l'auteur")

	# ── RIEN DE CHOISI, L'ÉQUIPE SE TIENT SUR UN LIEU : c'est CE lieu qu'il propose d'ouvrir ──
	_equipe_d_essai()
	GameState.site_actuel = depart
	carte.call("_rafraichir")
	_egal(carte.get("site_selectionne"), null, "Rien n'est choisi sur la carte")
	_egal(
		bouton.text, "Entrer dans %s" % depart.nom,
		"Debout sur le lieu, le bouton propose d'y entrer — c'est la cible que l'auteur vise tous les jours"
	)
	_verifier(not bouton.disabled, "…et il est ouvert quand il y a une équipe pour entrer")

	# ── L'ÉQUIPE EST AILLEURS QUE CE QUI EST CHOISI : on propose la route ──
	carte.call("_on_marqueur_presse", ailleurs)
	_egal(
		bouton.text, "Voyager vers %s" % ailleurs.nom,
		"Un lieu choisi où l'équipe n'est pas : le bouton propose d'y voyager"
	)
	_verifier(not bouton.disabled, "…et il est ouvert, le lieu étant relié au sien")

	remove_child(carte)
	carte.free()
	_fin("Le bouton dit « Entrer dans … » sur le lieu, « Voyager vers … » ailleurs, et se tait quand il n'y a rien")


## ==============================================================================
## 3. LE CLIC PASSE BIEN PAR LE MÊME AIGUILLAGE
## ==============================================================================

func test_le_clic_met_en_route_le_lieu_choisi() -> void:
	_debut("Cliquer le bouton unique met en route vers le lieu choisi (le geste passe par l'aiguillage)")

	var depart := DefinitionsSites.get_site_de_depart()
	var voisins := DefinitionsSites.get_voisins(depart) if depart != null else [] as Array[FicheSite]
	if depart == null or voisins.is_empty():
		_fin("Cliquer le bouton unique met en route vers le lieu choisi (le geste passe par l'aiguillage)")
		return
	var ailleurs: FicheSite = voisins[0]

	var carte := _carte()
	var bouton := _bouton(carte)
	var equipe := _equipe_d_essai()
	GameState.site_actuel = depart
	carte.call("_rafraichir")
	if bouton == null:
		_fin("Cliquer le bouton unique met en route vers le lieu choisi (le geste passe par l'aiguillage)")
		return

	carte.call("_on_marqueur_presse", ailleurs)
	# ⭐⭐ LE VRAI CLIC, pas l'appel direct : c'est la CONNEXION du bouton qu'on veut voir marcher (voir
	# worldmap._ready et _on_bouton_action_presse).
	bouton.pressed.emit()

	# ⚠️ UNE ÉTAPE À LA FOIS, DONC DEUX ISSUES HONNÊTES : l'équipe est repartie (en chemin), ou déjà arrivée si la
	# route ne tenait qu'en une étape. Les deux disent que le clic a bien pris le chemin de la MARCHE.
	var reparti := equipe.est_en_chemin()
	var arrive := GameState.site_actuel != null and GameState.site_actuel == ailleurs
	_verifier(
		reparti or arrive,
		"Le clic met en route (en chemin : %s, arrivé à %s : %s)" % [
			reparti, ailleurs.nom, arrive
		]
	)

	remove_child(carte)
	carte.free()
	_fin("Cliquer le bouton unique met en route vers le lieu choisi (le geste passe par l'aiguillage)")
