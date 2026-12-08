extends Node

## LA BOURSE D'ÉQUIPE : sa porte et ses deux gestes (prendre, déposer).
##
## ⭐ La porte demande DEUX choses, et pas une : un lieu qui a une auberge
## (`FicheSite.a_un_service("auberge")`) ET une équipe qui y est vraiment — c'est-à-dire rentrée en
## ville (voir GameState.equipe_active_est_en_ville). Le hub, lui, EST une ville : c'est donc l'ÉQUIPE
## qu'on interroge, pas l'écran affiché. Demande de l'auteur : « les personnages d'une équipe en
## exploration ne peuvent pas bénéficier des options de la ville (coffre, auberge, temple) ».
## ⭐ La réserve est celle du marchand (`GameState.inventaire_guilde`) : ce qui y ENTRE est une copie
## propre (voir `GameState.ajouter_item_guilde`), ce qui en SORT est l'objet lui-même.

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


## Un GameState neutre qui n'écrit pas dans les sauvegardes du joueur (la bourse sauvegarde à
## chaque geste : un test ne doit pas écraser une vraie partie).
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test bourse"


func _rendre_les_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.site_actuel = null


func _une_fiche() -> PopupFichePerso:
	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	return fiche


func _un_personnage(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	return perso


## Une équipe ACTIVE dont le lieu est Cendregarde, le personnage dedans : c'est l'état d'une équipe
## RENTRÉE EN VILLE, celui que la bourse demande depuis peu (voir
## GameState.equipe_active_est_en_ville). C'est la seule façon d'ouvrir la porte.
func _une_equipe_en_ville(perso: FicheEntite) -> PartyData:
	var equipe := GameState.creer_equipe("Les Rentrés")
	GameState.guilde_personnages.append(perso)
	GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, DefinitionsSites.get_site("cendregarde"))
	return equipe


func _un_objet(nom: String, valeur: int = 10) -> FicheItem:
	var item := FicheItem.new()
	item.nom = nom
	item.valeur_or = valeur
	item.poids = 1.5
	return item


## Le bouton d'une ligne de la fenêtre de la bourse. Les lignes sont construites à la volée (voir
## `PopupFichePerso._ajouter_ligne_bourse`) : on les retrouve par le nom qu'elles affichent.
func _bouton_de_la_ligne(fiche: PopupFichePerso, nom: String) -> Button:
	var liste := fiche.find_child("ListeBourseEquipe", true, false) as VBoxContainer
	if liste == null:
		return null
	for enfant in liste.get_children():
		if not enfant is HBoxContainer:
			continue
		var ligne := enfant as HBoxContainer
		var etiquette := ligne.get_child(0) as Label
		if etiquette == null or not etiquette.text.contains(nom):
			continue
		return ligne.get_child(1) as Button
	return null


## ==============================================================================
## 1. LA PORTE EST CELLE DU LIEU
## ==============================================================================

func test_la_porte_est_celle_du_lieu() -> void:
	_debut("La bourse d'équipe demande une équipe EN VILLE")
	_isoler_sauvegardes()

	var fiche := _une_fiche()
	var perso := _un_personnage("Guerrier")
	var equipe := _une_equipe_en_ville(perso)
	# ⭐⭐⭐ L'AUTORISATION DE L'ÉCRAN (demande de l'auteur, 8 déc. 2026) : c'est LA TAVERNE qui ouvre la
	# bourse, et elle le dit à son popup. Sans cette ligne, la fiche reste fermée à la bourse, même à
	# l'auberge de Cendregarde avec l'équipe en ville — c'est justement le défaut signalé, et il est
	# éprouvé plus bas (voir « depuis la carte »).
	fiche.bourse_autorisee = true

	# L'AUBERGE de Cendregarde, avec une équipe qui y est : on y touche.
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	fiche.ouvrir(perso)
	_verifier(fiche._a_acces_a_la_bourse(), "L'auberge de Cendregarde ouvre la bourse")
	_verifier(
		fiche._bouton_bourse != null and fiche._bouton_bourse.visible,
		"Le bouton est visible à l'auberge"
	)

	# ⭐⭐ LA MÊME AUBERGE, MAIS L'ÉQUIPE SUR LE TERRAIN : la porte se ferme. Elle n'est plus « en
	# ville » — son lieu est le donjon — et c'est l'ÉQUIPE qu'on interroge, pas le lieu affiché.
	GameState.definir_site_equipe(equipe, DefinitionsSites.get_site("cryptes_cendregarde"))
	equipe.dans_donjon = true
	fiche.rafraichir()
	_verifier(
		not fiche._a_acces_a_la_bourse(),
		"Sur le terrain, l'auberge de la ville ne lui ouvre plus la bourse"
	)
	_verifier(
		fiche._bouton_bourse != null and not fiche._bouton_bourse.visible,
		"…et son bouton disparaît"
	)

	# Rentrée en ville, elle la retrouve : c'est le geste d'« entrer dans la ville ».
	GameState.definir_site_equipe(equipe, DefinitionsSites.get_site("cendregarde"))
	equipe.dans_donjon = false
	fiche.rafraichir()
	_verifier(fiche._a_acces_a_la_bourse(), "Rentrée en ville, la bourse lui est rendue")

	# Un lieu SANS auberge (une fiche de site toute nue) : porte close, bouton caché.
	GameState.site_actuel = FicheSite.new()
	fiche.rafraichir()
	_verifier(not fiche._a_acces_a_la_bourse(), "Un lieu sans auberge ferme la bourse")
	_verifier(
		fiche._bouton_bourse != null and not fiche._bouton_bourse.visible,
		"Et son bouton disparaît (il ne reste pas grisé)"
	)

	# En exploration, il n'y a aucun lieu : rien à proposer.
	GameState.site_actuel = null
	fiche.rafraichir()
	_verifier(not fiche._a_acces_a_la_bourse(), "Sans lieu, pas de bourse")

	remove_child(fiche)
	fiche.free()
	_rendre_les_sauvegardes()
	_fin("La bourse d'équipe n'existe qu'à l'auberge")


## ==============================================================================
## 1bis. LE DÉFAUT DE LA CARTE
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT SIGNALÉ PAR L'AUTEUR (8 déc. 2026 : « le bouton bourse d'équipe est accessible même sur
## la carte. Il ne doit être accessible qu'à la taverne ! »).
##
## ⚠️⚠️ CE TEST EXISTE PARCE QUE LES CONDITIONS DU LIEU NE SUFFISENT PAS, et c'est tout le sujet : sur la
## carte, l'équipe qui vient de quitter la ville y est ENCORE (elle n'est ni dans un donjon, ni rentrée
## autre part), et `GameState.site_actuel` est encore celui de la ville. Les deux conditions passaient
## donc en pleine route, et le bouton s'affichait.
## ⇒ Ce qui distingue la taverne de la carte, c'est UNIQUEMENT l'écran qui ouvre la fiche : la taverne
## autorise (`popup_fiche.bourse_autorisee = true`), la carte non.
##
## ⚠️ Ce test est SÉPARÉ (et non ajouté à celui du dessus) : il monte son propre état de partie, et il
## n'a donc rien à emprunter ni à rendre à ses voisins.
func test_le_defaut_de_la_carte() -> void:
	_debut("La carte n'ouvre pas la bourse, la taverne si")

	_isoler_sauvegardes()

	var fiche := _une_fiche()
	var perso := _un_personnage("Guerrier")
	var equipe := _une_equipe_en_ville(perso)

	# ⚠️ L'ÉTAT EXACT DE LA CARTE : l'équipe est en ville, son site est celui de la ville, elle a une
	# auberge — tout ce que la règle du LIEU demande. Seule l'autorisation de l'écran manque.
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.definir_site_equipe(equipe, GameState.site_actuel)
	equipe.dans_donjon = false
	fiche.ouvrir(perso)

	_verifier(
		false == fiche.bourse_autorisee,
		"Une fiche fraîche n'autorise RIEN : c'est à l'écran de le dire"
	)
	_verifier(
		not fiche._a_acces_a_la_bourse(),
		"Depuis la carte, la bourse reste fermée — même à Cendregarde, même en ville"
	)
	_verifier(
		fiche._bouton_bourse != null and not fiche._bouton_bourse.visible,
		"…et le bouton bourse d'équipe n'apparaît pas"
	)

	# ⭐⭐ LA MÊME SITUATION, MAIS AUTORISÉE : c'est la taverne. La porte s'ouvre — la différence ne tient
	# qu'à l'écran, ce qui est exactement ce que l'auteur a demandé.
	fiche.bourse_autorisee = true
	fiche.rafraichir()
	_verifier(
		fiche._a_acces_a_la_bourse(),
		"La taverne, elle, ouvre la bourse dans la même situation"
	)
	_verifier(
		fiche._bouton_bourse != null and fiche._bouton_bourse.visible,
		"…et son bouton apparaît"
	)

	remove_child(fiche)
	fiche.free()
	_rendre_les_sauvegardes()
	_fin("La carte n'ouvre pas la bourse, la taverne si")


## ==============================================================================
## 2. UN COMBAT N'EST PAS UNE AUBERGE
## ==============================================================================

func test_pas_de_bourse_pendant_un_combat() -> void:
	_debut("La bourse ferme pendant un combat")
	_isoler_sauvegardes()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var fiche := _une_fiche()
	var perso := _un_personnage("Guerrier")
	perso.inventaire.append(_un_objet("Dague"))
	GameState.ajouter_item_guilde(_un_objet("Perle noire", 100))

	# La fiche du portrait, en combat : on regarde, on ne fouille pas la réserve de la guilde.
	fiche.ouvrir(perso, true)
	_verifier(not fiche._a_acces_a_la_bourse(), "En lecture seule, pas de bourse")
	_verifier(
		fiche._bouton_bourse != null and not fiche._bouton_bourse.visible,
		"Le bouton est caché en lecture seule"
	)

	# La fiche du tour de combat : le matériel, et rien d'autre.
	fiche.ouvrir(perso, false, true)
	_verifier(not fiche._a_acces_a_la_bourse(), "Le tour de combat ne touche pas à la bourse")
	_verifier(
		fiche._bouton_bourse != null and not fiche._bouton_bourse.visible,
		"Le bouton est caché pendant le tour de combat"
	)

	remove_child(fiche)
	fiche.free()
	_rendre_les_sauvegardes()
	_fin("La bourse ferme pendant un combat")


## ==============================================================================
## 3. LES DEUX GESTES
## ==============================================================================

func test_prendre_et_deposer() -> void:
	_debut("Déposer et reprendre, sans rien perdre")
	_isoler_sauvegardes()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var fiche := _une_fiche()
	var perso := _un_personnage("Guerrier")
	var hache := _un_objet("Hache de guerre", 30)
	var perle := _un_objet("Perle noire", 100)
	perso.inventaire.append(hache)
	GameState.ajouter_item_guilde(perle)
	fiche.ouvrir(perso)

	# LE GESTE DU JOUEUR : ouvrir la fenêtre. ⚠️ Les deux listes ne se remplissent QU'À ce
	# moment-là (voir PopupFichePerso._ouvrir_bourse_d_equipe) : sans cet appui, il n'y a rien à
	# lire — c'est justement ce que ce test vient de rappeler.
	_verifier(fiche._bouton_bourse != null, "La fiche a un bouton de bourse")
	fiche._bouton_bourse.pressed.emit()

	# PRENDRE : l'objet quitte la réserve et entre dans le sac — le même objet, pas une copie.
	var bouton_perle := _bouton_de_la_ligne(fiche, "Perle noire")
	_verifier(bouton_perle != null, "La réserve est proposée au joueur")
	if bouton_perle == null:
		remove_child(fiche)
		fiche.free()
		_rendre_les_sauvegardes()
		_fin("Déposer et reprendre, sans rien perdre")
		return
	_verifier(str(bouton_perle.text) == "Prendre", "Le geste de la réserve s'appelle « Prendre »")
	bouton_perle.pressed.emit()

	_egal(perso.inventaire.size(), 2, "Le sac a gagné l'objet pris")
	_egal(GameState.inventaire_guilde.size(), 0, "La réserve l'a cédé")
	# ⚠️ La réserve garde ses PROPRES COPIES (voir GameState.ajouter_item_guilde) : ce qui revient
	# au sac est l'objet de la réserve, pas l'instance déposée plus tôt. Ce qui compte, c'est
	# l'objet — son nom et sa valeur.
	_verifier(not perso.inventaire.has(perle), "La réserve ne prête pas ses instances : elle a sa copie")
	_egal(perso.inventaire[1].nom, "Perle noire", "C'est bien la perle qui est arrivée au sac")
	_egal(perso.inventaire[1].valeur_or, 100, "Avec sa valeur")

	# DÉPOSER : il quitte le sac et entre dans la réserve — une COPIE propre.
	var bouton_hache := _bouton_de_la_ligne(fiche, "Hache de guerre")
	_verifier(bouton_hache != null, "Le sac est proposé au dépôt")
	if bouton_hache != null:
		_verifier(str(bouton_hache.text) == "Déposer", "Le geste du sac s'appelle « Déposer »")
		bouton_hache.pressed.emit()

	_egal(perso.inventaire.size(), 1, "Le sac s'est vidé de la hache")
	_egal(GameState.inventaire_guilde.size(), 1, "La réserve l'a reçue")
	_verifier(not GameState.inventaire_guilde.has(hache), "La réserve ne partage pas l'instance du sac")
	if GameState.inventaire_guilde.size() == 1:
		_egal(GameState.inventaire_guilde[0].nom, "Hache de guerre", "C'est bien la même hache")
		_egal(GameState.inventaire_guilde[0].valeur_or, 30, "Avec sa valeur")

	# Et les deux listes se sont remises à jour : la perle est au sac (à déposer), la hache non.
	var perle_au_sac := _bouton_de_la_ligne(fiche, "Perle noire")
	var hache_en_reserve := _bouton_de_la_ligne(fiche, "Hache de guerre")
	_verifier(perle_au_sac != null, "La perle est maintenant proposée au dépôt")
	_verifier(hache_en_reserve != null, "La hache est maintenant proposée à la prise")
	if perle_au_sac != null:
		_egal(str(perle_au_sac.text), "Déposer", "La perle se dépose (elle est au sac)")
	if hache_en_reserve != null:
		_egal(str(hache_en_reserve.text), "Prendre", "La hache se reprend (elle est à la réserve)")

	remove_child(fiche)
	fiche.free()
	_rendre_les_sauvegardes()
	_fin("Déposer et reprendre, sans rien perdre")
