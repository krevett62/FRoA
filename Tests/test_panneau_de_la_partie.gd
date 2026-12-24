extends Node

## LE PANNEAU DE LA PARTIE — LA BOURSE ET L'ÉQUIPE ACTIVE, SUR LA CARTE DU MONDE.
##
## ⭐⭐⭐ Demande de l'auteur (24 déc. 2026) : « ajouter le panneau des ressources du groupe sur la worldmap quand
## l'équipe est en exploration », puis, devant le premier jet : « je veux le même panneau qui est déjà affiché au
## townhub ». Le panneau du hub s'est donc déplacé EN RÈGLE dans `GameState` — la bourse et l'équipe active —, et
## ce qui est mesuré ici est ce partage : les DEUX écrans lisent les mêmes deux phrases, aucun n'écrit la sienne.
##
## ⚠️ AUCUN TEXTE N'EST RECOPIÉ : l'essai compare ce que l'écran AFFICHE à ce que `GameState` RÉPOND. Changer la
## phrase du jeu une fois la change partout — et cet essai ne tombe pas.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# Le projet entier est rendu à son état de référence (système, dossiers, fenêtres, partie SANS ÉQUIPE) : la
	# carte doit être regardée dans un état connu, et sans équipe c'est justement son premier cas (voir
	# Tests/socle_du_projet.gd).
	SocleDuProjet.rendre()
	# ⚠️⚠️ LES DEUX CHEMINS D'ÉCRITURE SONT REDIRIGÉS AVANT TOUT : la carte ne doit jamais toucher aux sauvegardes
	# de l'auteur (voir la règle du projet — dossier de test et slot 8).
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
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
	var equipe := GameState.creer_equipe("Les Essais")
	for i in range(membres):
		var fiche := FicheEntite.new()
		fiche.nom = "Témoin %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


## ==============================================================================
## 1. LA PHRASE DE L'ÉQUIPE ACTIVE VIT DANS GameState
## ==============================================================================

func test_la_phrase_de_l_equipe_active_est_partagee() -> void:
	_debut("La phrase de l'équipe active vient de GameState : le hub et la carte ne l'écrivent pas chacun")

	# ⭐ VIDE SANS ÉQUIPE, ET C'EST VOULU : le hub, poste de commandement, écrit alors son propre cas
	# (« Aucune équipe active sélectionnée ») ; la carte, elle, cache son panneau. Un lecteur qui inventerait sa
	# phrase « personne » obligerait chaque écran à en découdre avec lui.
	_egal(GameState.get_texte_equipe_active(), "", "Sans équipe active, la phrase est vide")

	var equipe := _equipe_d_essai(2)
	var phrase := GameState.get_texte_equipe_active()
	_verifier(phrase.contains(equipe.nom_equipe), "Avec une équipe, elle la NOMME (« %s »)" % phrase)
	_verifier(
		phrase.contains(str(equipe.membres.size())),
		"…et dit son nombre de membres, LU sur l'équipe (%d)" % equipe.membres.size()
	)

	_fin("La phrase de l'équipe active vient de GameState : le hub et la carte ne l'écrivent pas chacun")


## ==============================================================================
## 2. LA CARTE MONTRE LE PANNEAU — ET LE CACHE SANS ÉQUIPE
## ==============================================================================

func test_la_carte_montre_le_panneau_de_la_partie() -> void:
	_debut("La carte du monde affiche le panneau de la partie, et le cache quand il n'y a personne à nourrir")

	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate() as Control
	add_child(carte)

	var panneau := carte.find_child("PanneauRessources", true, false) as PanelContainer
	_verifier(panneau != null, "La carte porte un panneau de la partie (« PanneauRessources »)")
	if panneau == null:
		carte.free()
		_fin("La carte du monde affiche le panneau de la partie, et le cache quand il n'y a personne à nourrir")
		return

	# ── SANS ÉQUIPE : rien à montrer, personne à nourrir (la même garde que les boutons de voyage) ──
	_verifier(not panneau.visible, "Sans équipe active, le panneau reste caché")

	# ── AVEC UNE ÉQUIPE : l'écran rejoue son rafraîchissement, et dit CE QUE GameState RÉPOND ──
	var equipe := _equipe_d_essai(2)
	carte.call("_rafraichir_les_commandes")

	var ligne_or := panneau.find_child("LabelGold", true, false) as Label
	var ligne_equipe := panneau.find_child("LabelEquipeActive", true, false) as Label
	_verifier(ligne_or != null, "…et sa ligne de bourse (« LabelGold »)")
	_verifier(ligne_equipe != null, "…et sa ligne d'équipe active (« LabelEquipeActive »)")
	_verifier(panneau.visible, "Avec une équipe, le panneau s'affiche")

	if ligne_or != null:
		_egal(ligne_or.text, GameState.get_texte_bourse(), "La bourse affichée est la phrase partagée")
	if ligne_equipe != null:
		_egal(
			ligne_equipe.text, GameState.get_texte_equipe_active(),
			"…et l'équipe active affichée est la sienne aussi"
		)
		_verifier(
			ligne_equipe.text.contains(equipe.nom_equipe),
			"…ce qui nomme bien l'équipe en cours (« %s »)" % ligne_equipe.text
		)

	remove_child(carte)
	carte.free()
	_fin("La carte du monde affiche le panneau de la partie, et le cache quand il n'y a personne à nourrir")
