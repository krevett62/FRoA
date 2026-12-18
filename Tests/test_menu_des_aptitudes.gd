extends Node

## ⭐⭐⭐ LE MENU « COMPÉTENCES & APTITUDES » DES DEUX ÉCRANS DE COMBAT (18 déc. 2026).
##
## Ce que l'auteur a demandé, mot pour mot : « le menu de combat devrait être : Attaque, Sorts & Capacités, Compétences
## & Aptitudes, Objets, Equiper, Retour, Fuite », avec « Se cacher » DEDANS — et « les deux écrans doivent offrir les
## mêmes actions, dans le même ordre ».
##
## ⚠️⚠️ CE QUE CET ESSAI VÉRIFIE, ET POURQUOI IL LE VÉRIFIE AINSI :
##   • les deux écrans listent la MÊME chose, au MÊME endroit — c'est la règle d'harmonie, et elle ne se voit que sur
##     les deux à la fois ;
##   • « Se cacher » a quitté la colonne SANS quitter l'écran : le bouton est encore là (il porte le mot et l'icône de
##     l'action), il est seulement invisible, et c'est SON gestionnaire que l'entrée du menu appelle. ⚠️ Sans cette
##     vérification, on pourrait « déplacer » l'action en la cassant sans que rien ne le dise ;
##   • le contenu du menu vient de la RÈGLE PARTAGÉE (`ActionsDeCombat.aptitudes_possibles`) et non d'une liste tenue
##     par chaque écran : c'est ce qui garantira qu'ils ne divergeront pas le jour où les aptitudes de classe
##     arriveront.
##
## ⚠️ AUCUNE VALEUR DU JEU N'EST RECOPIÉE ici : les mots sont lus sur les boutons, et le contenu sur la règle.

const COMBAT_CLASSIQUE: String = "res://Scenes/Battle/combat.tscn"
const COMBAT_TACTIQUE: String = "res://Scenes/Battle/Tactical/combat_tactical.tscn"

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


## ==============================================================================
## LA RÈGLE PARTAGÉE
## ==============================================================================

## ⭐⭐ CE QUE LE MENU CONTIENT SE DÉCIDE À UN SEUL ENDROIT. ⚠️ On éprouve la règle elle-même, sur un combattant monté
## par l'essai : c'est la règle du projet — un essai monte ses objets, il ne lit pas le catalogue de l'auteur.
func test_la_regle_dit_ce_que_le_menu_contient() -> void:
	var nom := "La règle des aptitudes rend ce que la CLASSE a donné, et rien d'autre"
	_debut(nom)

	# ⚠️⚠️ ON MONTE SES PROPRES APTITUDES (règle du projet : un essai ne lit pas le catalogue de l'auteur) : celle-ci
	# porte la CATÉGORIE qui décide de tout, et le patron que le moteur connaît.
	var heros := FicheEntite.new()
	heros.nom = "Sondeur de l'essai"
	_egal(
		ActionsDeCombat.aptitudes_possibles(heros).size(), 0,
		"Un combattant SANS aptitude n'en propose aucune : se cacher ne se donne plus à tout le monde"
	)

	var cachette := _une_aptitude("Se cacher", PatronsDeCapacite.PATRON_CACHETTE)
	heros.capacites_innées.append(cachette)

	var aptitudes: Array[Dictionary] = ActionsDeCombat.aptitudes_possibles(heros)
	_egal(aptitudes.size(), 1, "Avec son aptitude, il en propose UNE : celle qu'il porte")
	if aptitudes.size() == 1:
		_egal(
			str(aptitudes[0]["type"]), ActionsDeCombat.APTITUDES,
			"…rangée sous la famille des aptitudes, pas sous celle des capacités"
		)
		_verifier(aptitudes[0]["capacite"] == cachette, "…et c'est bien elle, la fiche qu'on a montée")
		_verifier(
			bool(aptitudes[0]["utilisable"]),
			"…et elle est utilisable (une aptitude gratuite ne coûte aucune ressource)"
		)

	# ⭐⭐ ET ELLE NE SE PROPOSE PAS AUSSI COMME SORT : c'est tout l'intérêt de la catégorie.
	_egal(
		heros.get_capacites_a_proposer_en_combat().size(), 0,
		"Une aptitude n'entre jamais dans la liste des sorts : elle a son propre menu"
	)

	# ⭐⭐⭐ LE CARREFOUR DES PATRONS : celui du moteur est reconnu, un autre est refusé franchement.
	_egal(
		PatronsDeCapacite.type_d_ordre(cachette), ActionsDeCombat.CACHETTE,
		"Le patron « se cacher » produit l'ordre de cachette"
	)
	var inconnue := _une_aptitude("Aptitude de l'essai", "patron_qui_n_existe_pas")
	_verifier(not PatronsDeCapacite.est_reconnue(inconnue), "Un patron que le moteur n'écrit pas n'est pas reconnu")
	_egal(
		PatronsDeCapacite.type_d_ordre(inconnue), "",
		"…et il ne produit AUCUN ordre, plutôt qu'un ordre faux que l'écran jouerait"
	)
	_egal(PatronsDeCapacite.type_d_ordre(null), "", "Sans aptitude, aucun ordre non plus")

	# ⚠️⚠️ ET LE PATRON N'A AUCUN EFFET SUR UN SORT (question de l'auteur, 18 déc. 2026 : « est-ce que script_aptitude
	# s'exécute aussi pour les autres définitions, notamment sort ? »). ⭐ C'EST LA CATÉGORIE QUI DÉCIDE, PAS LE NOM DU
	# PATRON : un « Sort » qui porterait `se_cacher` reste un sort — il se lance comme tel, il n'entre pas dans le menu
	# des aptitudes, et le carrefour refuse de lui prêter un ordre de cachette.
	var sort_travesti := _une_aptitude("Sort de l'essai", PatronsDeCapacite.PATRON_CACHETTE)
	sort_travesti.categorie = "Sort"
	heros.grimoire_sorts.append(sort_travesti)
	_verifier(not sort_travesti.est_une_aptitude(), "Un « Sort » n'est pas une aptitude, même avec un patron écrit")
	_egal(
		PatronsDeCapacite.type_d_ordre(sort_travesti), "",
		"…et le carrefour ne lui prête aucun ordre : un patron ne joue que pour une VRAIE aptitude"
	)
	_egal(
		ActionsDeCombat.aptitudes_possibles(heros).size(), 1,
		"…le menu des aptitudes ne le liste pas non plus (il n'y a toujours que « Se cacher »)"
	)
	_verifier(
		heros.get_capacites_a_proposer_en_combat().has(sort_travesti),
		"…alors qu'il reste bien dans la liste des SORTS, où il se lancera normalement"
	)

	_fin(nom)


## ==============================================================================
## LE COMBAT CLASSIQUE
## ==============================================================================

## Le bouton, sa place, et l'entrée du menu. ⚠️ On lit les mots SUR LES BOUTONS (l'écran les porte, la règle n'en
## connaît aucun) : c'est le partage du projet, et il n'y a donc jamais deux façons de nommer la même action.
func test_le_combat_classique_a_son_menu() -> void:
	var nom := "Combat classique : « Compétences & Aptitudes » entre les sorts et les objets, et « Se cacher » dedans"
	_debut(nom)

	var equipe_d_avant: PartyData = GameState.equipe_active
	var rencontre_d_avant: Array[Dictionary] = GameState.rencontre_en_cours
	var etage_d_avant: DonjonEtage = GameState.etage_combat
	var surprise_d_avant: bool = GameState.attaque_surprise_enabled

	var equipe := PartyData.new()
	var membres: Array[FicheEntite] = [_un_heros("Alys")]
	equipe.membres = membres
	GameState.equipe_active = equipe
	GameState.rencontre_en_cours = [
		{ "fiche": _un_ennemi("Gobelin de l'essai"), "quantite": 1, "distance": GameConstants.Distance.CLOSE }
	] as Array[Dictionary]
	GameState.etage_combat = null
	GameState.attaque_surprise_enabled = false

	var ecran: Node = (load(COMBAT_CLASSIQUE) as PackedScene).instantiate()
	add_child(ecran)

	var menu_commandes: Node = ecran.find_child("MenuCommandes", true, false)
	var btn_magie := ecran.find_child("BtnMagie", true, false) as Button
	var btn_aptitudes := ecran.find_child("BtnAptitudes", true, false) as Button
	var btn_objets := ecran.find_child("BtnObjet", true, false) as Button
	var btn_cacher := ecran.find_child("BtnCacher", true, false) as Button

	_verifier(btn_aptitudes != null, "Le bouton « Compétences & Aptitudes » existe")
	_verifier(menu_commandes != null and btn_magie != null and btn_objets != null, "Les boutons voisins existent")

	# ⭐ LA PLACE : entre les sorts et les objets — c'est l'harmonie demandée, et elle se lit sur l'ordre réel.
	if menu_commandes != null and btn_aptitudes != null and btn_magie != null and btn_objets != null:
		var rang_aptitudes := btn_aptitudes.get_index()
		_verifier(
			btn_magie.get_index() < rang_aptitudes and rang_aptitudes < btn_objets.get_index(),
			"…et il se pose ENTRE « Sorts & Capacités » et « Objets » (rangs %d / %d / %d)"
				% [btn_magie.get_index(), rang_aptitudes, btn_objets.get_index()]
		)

	# ⚠️⚠️ « SE CACHER » A QUITTÉ LA COLONNE, PAS L'ÉCRAN : le bouton est là, invisible, et il porte toujours son MOT.
	if btn_cacher != null:
		_verifier(not btn_cacher.visible, "Le bouton « Se cacher » n'occupe plus la colonne des commandes")
		_verifier(not btn_cacher.text.is_empty(), "…mais il garde son mot : c'est lui qui nomme l'action")
		_verifier(not btn_cacher.disabled, "…et il n'est pas éteint : son gestionnaire doit répondre à l'entrée du menu")
	else:
		_verifier(false, "Le bouton « Se cacher » existe toujours (il ne doit pas être supprimé)")

	# ⭐⭐⭐ L'ICÔNE A CHANGÉ DE PORTEUR (18 déc. 2026, décision de l'auteur : « utilise l'icône pour la catégorie du
	# coup, en renommant l'icône de façon appropriée ») : c'est LA CATÉGORIE qui l'a, l'action cachée ne l'a plus.
	if btn_aptitudes != null:
		_verifier(btn_aptitudes.icon != null, "Le bouton de la catégorie porte une icône")
	if btn_cacher != null:
		_verifier(btn_cacher.icon == null, "…et « Se cacher » n'a plus la sienne : son image est devenue celle du menu")

	# ⚠️⚠️ ET LES ENTRÉES DU SOUS-MENU N'EN PORTENT AUCUNE AUJOURD'HUI : le champ existe (`FicheCapacite.icon`, ajouté à
	# la demande de l'auteur), le catalogue est vide — « se cacher s'affichera comme les sorts et capacités pour le
	# moment sans icônes ». ⭐ L'essai fige ce partage-là, pour qu'on voie tout de suite le jour où une fiche en portera une.
	if ecran.menu_aptitudes != null and ecran.menu_aptitudes.item_count > 0:
		_verifier(
			ecran.menu_aptitudes.get_item_icon(0) == null,
			"L'entrée du menu s'affiche comme un sort : sans icône tant que sa fiche n'en porte pas"
		)

	# LE CONTENU DU MENU, lu sur la règle partagée et écrit par l'écran.
	var entrees: Array = ecran._remplir_le_menu_des_aptitudes(membres[0])
	_egal(entrees.size(), ActionsDeCombat.aptitudes_possibles(membres[0]).size(), "Le menu liste ce que la règle donne")
	_egal(entrees.size(), 1, "…et c'est bien l'aptitude du héros qui s'y trouve")
	if not entrees.is_empty():
		var capacite: FicheCapacite = entrees[0]["capacite"]
		_verifier(
			ecran._libelle_d_une_aptitude(entrees[0], membres[0]).contains(capacite.nom),
			"L'entrée porte le nom de SA FICHE (c'est le catalogue qui nomme l'action, depuis qu'elle en vient)"
		)

	remove_child(ecran)
	ecran.free()

	GameState.equipe_active = equipe_d_avant
	GameState.rencontre_en_cours = rencontre_d_avant
	GameState.etage_combat = etage_d_avant
	GameState.attaque_surprise_enabled = surprise_d_avant
	_fin(nom)


## ==============================================================================
## LE PLATEAU TACTIQUE
## ==============================================================================

## ⭐⭐ MÊME CHOSE, MÊME ORDRE — c'est ce qui fait que les deux écrans se lisent comme UN jeu et non comme deux.
func test_le_plateau_tactique_a_le_meme_menu() -> void:
	var nom := "Plateau tactique : le même bouton, à la même place, et « Se cacher » dedans"
	_debut(nom)

	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux de l'essai du menu"
	var membres: Array[FicheEntite] = [_un_heros_tactique("Alpha"), _un_heros_tactique("Beta")]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_menu_des_aptitudes"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]
	GameState.rencontre_en_cours = [
		{ "fiche": _un_ennemi("Griffu de l'essai"), "quantite": 1, "distance": GameConstants.Distance.CLOSE }
	] as Array[Dictionary]

	var ecran: Variant = (load(COMBAT_TACTIQUE) as PackedScene).instantiate()
	ecran.graine_du_deploiement = 20261218
	add_child(ecran)

	_verifier(ecran.bouton_aptitudes != null, "Le bouton « Compétences & Aptitudes » existe sur le plateau")
	_verifier(
		ecran.bouton_pouvoirs != null and ecran.bouton_objet != null,
		"Les boutons voisins existent : sans eux, la place ne veut rien dire"
	)
	if ecran.bouton_aptitudes != null and ecran.bouton_pouvoirs != null and ecran.bouton_objet != null:
		_verifier(
			ecran.bouton_pouvoirs.get_index() < ecran.bouton_aptitudes.get_index()
				and ecran.bouton_aptitudes.get_index() < ecran.bouton_objet.get_index(),
			"…et il se pose ENTRE les sorts et les objets, comme celui du combat classique"
		)

	# ⚠️ LA CACHETTE EST TOUJOURS LÀ ELLE AUSSI, invisible et porteuse de son mot.
	if ecran.bouton_cacher != null:
		_verifier(not ecran.bouton_cacher.visible, "Le bouton « Se cacher » n'occupe plus la colonne")
		_verifier(not ecran.bouton_cacher.tooltip_text.is_empty(), "…mais il garde son mot, en infobulle")
	else:
		_verifier(false, "Le bouton « Se cacher » existe toujours sur le plateau")

	# ⭐⭐⭐ LA MÊME RÈGLE D'ICÔNE QUE LE COMBAT CLASSIQUE : la catégorie porte l'image, l'action dans le menu n'en a pas.
	if ecran.bouton_aptitudes != null:
		_verifier(ecran.bouton_aptitudes.icon != null, "Le bouton de la catégorie porte une icône, ici aussi")
	if ecran.bouton_cacher != null:
		_verifier(ecran.bouton_cacher.icon == null, "…et « Se cacher » n'a plus la sienne")

	# ⭐ LE MÊME CONTENU QUE LE COMBAT CLASSIQUE, parce qu'il vient de la même règle : le mot aussi est le même.
	ecran.unite_active = membres[0]
	var entrees: Array = ecran._remplir_le_menu_des_aptitudes().duplicate()
	_egal(entrees.size(), ActionsDeCombat.aptitudes_possibles(membres[0]).size(), "Le menu liste ce que la règle donne")
	_egal(entrees.size(), 1, "…et c'est bien l'aptitude du héros qui s'y trouve")
	if not entrees.is_empty():
		var capacite: FicheCapacite = entrees[0]["capacite"]
		_verifier(
			ecran._libelle_du_pouvoir(entrees[0]).contains(capacite.nom),
			"L'entrée porte le nom de SA FICHE, comme dans le combat classique"
		)

	ecran.queue_free()
	GameState.equipe_active = null
	GameState.rencontre_en_cours = [] as Array[Dictionary]
	GameState.etage_combat = null
	_fin(nom)


## ==============================================================================
## LES COMBATTANTS DE L'ESSAI
## ==============================================================================

## ⭐⭐⭐ UNE APTITUDE MONTÉE PAR L'ESSAI (18 déc. 2026) : une capacité du catalogue comme les autres, sauf sa
## CATÉGORIE — c'est elle, et elle seule, qui la range dans le menu « Compétences & Aptitudes ». Le patron, lui, dit
## ce que le moteur en fait (vide = aucun, un simple mot dans le menu).
func _une_aptitude(nom: String, patron: String) -> FicheCapacite:
	var aptitude := FicheCapacite.new()
	aptitude.id = "aptitude_de_l_essai"
	aptitude.nom = nom
	aptitude.categorie = FicheCapacite.CATEGORIE_APTITUDE
	aptitude.type = GameConstants.TypeCapacite.ACTIF
	aptitude.cost = GameConstants.AbilityCost.ATWILL
	aptitude.patron = patron
	return aptitude


func _un_heros(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	fiche.portee = 1
	# ⭐ Nos héros SAVENT se cacher : sans cela, le menu des aptitudes serait vide et les essais d'écran ne
	# vérifieraient que des listes vides (c'est le piège que ces essais-là doivent éviter).
	fiche.capacites_innées.append(_une_aptitude("Se cacher", PatronsDeCapacite.PATRON_CACHETTE))
	return fiche


func _un_heros_tactique(nom: String) -> FicheEntite:
	return _un_heros(nom)


func _un_ennemi(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 12
	fiche.pv_actuels = 12
	fiche.portee = 1
	return fiche
