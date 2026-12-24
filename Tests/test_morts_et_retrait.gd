extends Node

## DEUX RÈGLES DEMANDÉES LE MÊME JOUR, ET ELLES N'ONT RIEN À VOIR ENSEMBLE — sinon qu'elles décident toutes
## les deux de la place d'un membre dans son équipe :
##
##  1. ON NE RENVOIE PERSONNE À LA GUILDE DEPUIS UN DONJON (auteur : « En exploration on ne doit pas pouvoir
##     retirer un membre de l'équipe sinon ce serait une faciliter pour le renvoyer en ville en étant en
##     plein donjon... on doit pouvoir faire ça uniquement à la taverne ») ;
##  2. UN MORT PASSE EN DERNIÈRE LIGNE (auteur : « quand une équipe se retrouve avec un mort, il doit se
##     retrouver immédiatement en dernière position dans l'équipe pour la gestion de l'IA (vu que la
##     position influence les chances d'attaque...) »).
##
## Ce que ce fichier mesure, pour chacune : la RÈGLE du moteur, ce que le menu en montre, et l'effet réel —
## c'est-à-dire, pour la première, où le geste passe ou ne passe pas, et pour la seconde, l'ordre du tableau
## que le combat utilise vraiment.
##
## ⚠️ GameState bien ISOLÉ (user://sauvegardes_test) : les écrans sauvegardent, un test ne doit pas écraser
## une partie.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️⚠️ MÊME RÈGLE POUR LES DOSSIERS DE DÉFINITIONS (24 déc. 2026) : d'autres suites pointent les dossiers
	# du projet sur un dossier à elles (voir test_animations_du_combat) et, interrompues par une assertion, ne
	# les rendent JAMAIS. Mesuré : plus aucune région (`get_region_par_defaut()` rend null) et le catalogue
	# retombe sur les 16 classes du moteur au lieu des 5 du jeu, races comprises. On repart donc du socle du
	# ⚠️ LE SOCLE DU PROJET EN UN APPEL (voir Tests/socle_du_projet.gd) : la configuration que le jeu charge
	# lui-même (`GameState.CONFIGURATION_DEFAUT`), ses dossiers de classes et de races, la région du CATALOGUE.
	SocleDuProjet.rendre()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _isoler() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test morts et retrait"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


## Une équipe de `combien` membres, montée ici : les tests n'écrivent JAMAIS dans les fiches du projet.
func _une_equipe(combien: int = 2) -> PartyData:
	var equipe := GameState.creer_equipe("Les Éclaireurs")
	var modele: FicheEntite = load("res://Resources/Characters/Roster_d20/fighter1.tres")
	for i in range(combien):
		var fiche: FicheEntite = modele.duplicate()
		fiche.nom = "Héros %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


## Le rang de l'article qui porte ce geste — le menu range tout dans ses métadonnées, voir
## GestionEquipe.remplir_menu. Rend -1 s'il n'y est pas.
func _rang_du_geste(menu: PopupMenu, geste: String) -> int:
	for index in range(menu.item_count):
		var donnees: Variant = menu.get_item_metadata(index)
		if donnees is Dictionary and str((donnees as Dictionary).get("geste", "")) == geste:
			return index
	return -1


## ==============================================================================
## 1. LE RETRAIT : SEULEMENT À LA TAVERNE
## ==============================================================================

func test_le_retrait_seulement_a_la_taverne() -> void:
	_debut("On ne renvoie personne à la guilde depuis un donjon")
	_isoler()

	var equipe := _une_equipe(2)
	var perso: FicheEntite = equipe.membres[0]

	# --- 1. EN VILLE (donc à l'auberge) : le geste est permis. ---
	GameState.definir_site_equipe(equipe, DefinitionsSites.get_site("cendregarde"))
	_verifier(GameState.equipe_est_a_l_auberge(equipe), "En ville, l'équipe est à l'auberge")
	_verifier(
		GameState.raison_de_ne_pas_retirer(perso, equipe).is_empty(),
		"…donc on peut renvoyer un membre à la guilde"
	)

	# --- 2. DANS UN DONJON : refusé — et le MENU le dit, avec la raison au survol. ---
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.teleporter_equipe(equipe, donjon)
	_verifier(equipe.dans_donjon, "L'équipe est bien descendue")
	var refus := GameState.raison_de_ne_pas_retirer(perso, equipe)
	_verifier(not refus.is_empty(), "Sous terre, c'est refusé : « %s »" % refus)

	var menu := PopupMenu.new()
	add_child(menu)
	GestionEquipe.remplir_menu(menu, equipe, perso)
	var rang := _rang_du_geste(menu, GestionEquipe.GESTE_RETIRER)
	_verifier(rang >= 0, "Le menu propose bien un article « Retirer »")
	if rang >= 0:
		_verifier(menu.is_item_disabled(rang), "…grisé : on ne renvoie personne depuis un donjon")
		_verifier(
			menu.get_item_text(rang).contains("taverne"),
			"…et il dit où c'est possible : « %s »" % menu.get_item_text(rang)
		)
		_verifier(
			menu.get_item_tooltip(rang).contains("taverne"),
			"…avec la phrase entière au survol : « %s »" % menu.get_item_tooltip(rang)
		)

	# ⭐⭐ ET LE GESTE LUI-MÊME EST REFUSÉ, appelé directement : c'est la règle du MOTEUR, pas celle du menu.
	# Avant, seul l'écran la portait — un appel sans passer par lui ne se voyait rien refuser.
	var phrase := GestionEquipe.appliquer({"geste": GestionEquipe.GESTE_RETIRER}, equipe, perso)
	_verifier(
		not phrase.is_empty() and phrase.contains("taverne"),
		"Le geste direct est refusé aussi : « %s »" % phrase
	)
	_verifier(perso in equipe.membres, "…et le membre n'a pas quitté l'équipe")

	# --- 3. GARÉE SUR LE TERRAIN : pareil — une équipe d'exploration n'est pas à l'auberge. ---
	GameState.parker_equipe(equipe)
	_verifier(
		not GameState.raison_de_ne_pas_retirer(perso, equipe).is_empty(),
		"Garée sur le terrain, c'est refusé aussi"
	)
	menu.queue_free()

	# --- 4. ET RENTRÉE EN VILLE, LE GESTE PASSE VRAIMENT. ---
	GameState.reprendre_equipe(equipe)
	GameState.teleporter_equipe(equipe, DefinitionsSites.get_site("cendregarde"))
	var phrase_ok := GestionEquipe.appliquer({"geste": GestionEquipe.GESTE_RETIRER}, equipe, perso)
	_verifier(
		phrase_ok.contains("retourne à la guilde"),
		"Rentré en ville, le renvoi se fait : « %s »" % phrase_ok
	)
	_verifier(not (perso in equipe.membres), "…et le membre a quitté l'équipe")
	_verifier(GameState.personnage_est_a_l_auberge(perso), "…il est à la guilde, comme il se doit")

	_fin("On ne renvoie personne à la guilde depuis un donjon")


## ==============================================================================
## 2. UN MORT PASSE EN DERNIÈRE LIGNE
## ==============================================================================

## ⭐⭐⭐ La règle n'est pas appelée par le test : elle part TOUTE SEULE de la mort. `subir_degats` mène à
## `FicheEntite.tomber_si_mort`, le seul endroit où la mort s'inscrit dans une fiche — donc tout ce qui tue
## (un coup, un piège, un poison, une caractéristique à zéro) la déclenche, et c'est cela qu'on mesure.
func test_un_mort_passe_en_derniere_ligne() -> void:
	_debut("Un mort descend en dernière ligne, et les vivants gardent leur ordre")
	_isoler()

	var equipe := _une_equipe(4)
	var premier: FicheEntite = equipe.membres[0]
	var second: FicheEntite = equipe.membres[1]
	var troisieme: FicheEntite = equipe.membres[2]
	var quatrieme: FicheEntite = equipe.membres[3]

	_verifier(
		not GameState.mettre_les_morts_en_dernier(equipe),
		"Tout le monde debout : il n'y a rien à ranger"
	)

	# --- LE PREMIER TOMBE : il part en queue, et les trois autres remontent d'un cran. ---
	premier.subir_degats(premier.pv_actuels)
	_verifier(not premier.est_vivant(), "Le premier héros est tombé")
	_egal(equipe.membres.size(), 4, "Le mort RESTE dans l'équipe (on ne le supprime pas)")
	_egal(equipe.membres[3], premier, "…mais il est passé en dernière ligne, tout de suite")
	_egal(equipe.membres[0], second, "…et le second a pris la tête")
	_egal(equipe.membres[1], troisieme, "…le troisième monte d'un cran")
	_egal(equipe.membres[2], quatrieme, "…et le quatrième aussi")

	# --- UN SECOND MORT : LA SEULE CHOSE QUI COMPTE EST QUE TOUS LES VIVANTS RESTENT DEVANT TOUS LES MORTS. ---
	# ⚠️ L'ordre ENTRE les morts n'est pas une promesse, et il n'a aucun effet : un mort ne pèse rien dans le
	# ciblage. C'est le rang des VIVANTS qui décide de qui attire les coups — donc c'est lui qu'on vérifie.
	quatrieme.subir_degats(quatrieme.pv_actuels)
	_verifier(not quatrieme.est_vivant() and not premier.est_vivant(), "Les deux héros sont tombés")
	_egal(equipe.membres[0], second, "Le premier vivant reste en tête")
	_egal(equipe.membres[1], troisieme, "…et le second vivant suit, sans avoir bougé")
	_verifier(
		not equipe.membres[2].est_vivant() and not equipe.membres[3].est_vivant(),
		"…et les deux dernières places sont celles des morts"
	)

	_verifier(
		not GameState.mettre_les_morts_en_dernier(equipe),
		"Rappeler la règle ne bouge plus rien : elle est stable"
	)

	# ⭐⭐ CE QUE ÇA CHANGE, MESURÉ LÀ OÙ ÇA COMPTE : le poids d'un vivant est `MAX_EQUIPES - son index`. Avec
	# les morts rangés à la queue, le premier vivant est pesé comme un PREMIER — sans quoi un corps en tête
	# lui aurait volé son rang (c'est exactement ce que l'auteur a vu).
	var poids_de_tete: int = GameConstants.MAX_EQUIPES - equipe.membres.find(second)
	_verifier(
		equipe.membres.find(second) == 0 and poids_de_tete == GameConstants.MAX_EQUIPES,
		"Le premier vivant porte bien le poids de la tête (%d)" % poids_de_tete
	)

	# ⭐ ET UN MONSTRE QUI TOMBE NE DÉCLENCHE RIEN DU TOUT : il n'appartient à aucune équipe, et c'est le cas
	# de très loin le plus fréquent — chaque créature tuée passe par le même `tomber_si_mort`.
	var monstre := FicheEntite.new()
	monstre.nom = "Une créature"
	monstre.pv_actuels = 3
	monstre.subir_degats(5)
	_verifier(not monstre.est_vivant(), "Le monstre tombe sans rien casser")

	_fin("Un mort descend en dernière ligne, et les vivants gardent leur ordre")


## ==============================================================================
## 3. L'ORDRE EST CELUI DU TABLEAU, PAS UNE COPIE
## ==============================================================================

## ⭐⭐ Pourquoi la règle écrit DANS le tableau de l'équipe plutôt que d'en construire un neuf :
## `Combat.initialiser_combat` reçoit `GameState.equipe_active.membres` PAR RÉFÉRENCE et le cible ensuite
## (`choisir_cible_equipe_ponderee`). Un tableau neuf laisserait le combat sur l'ancien ordre — le mort
## continuerait de voler le rang du premier vivant pour le reste de la rencontre.
func test_le_combat_voit_le_nouvel_ordre() -> void:
	_debut("Le tableau réordonné est celui-là même que le combat tient")
	_isoler()

	var equipe := _une_equipe(3)
	var pris_par_le_combat: Array[FicheEntite] = equipe.membres
	var premier: FicheEntite = equipe.membres[0]
	premier.subir_degats(premier.pv_actuels)

	_egal(
		pris_par_le_combat[2],
		premier,
		"Le tableau que le combat avait pris par référence voit le mort en queue"
	)
	_egal(pris_par_le_combat.size(), 3, "…et garde tout le monde : un mort ne se retire pas d'une rencontre")
	_egal(
		equipe.membres.find(premier),
		pris_par_le_combat.find(premier),
		"Les deux références désignent bien le même tableau, à la même place"
	)

	_fin("Le tableau réordonné est celui-là même que le combat tient")


## ==============================================================================
## 4. POSER UN ÉTAT RÉSERVÉ AUX MORTS SUR UN VIVANT LE FAIT TOMBER
## ==============================================================================

## ⭐⭐⭐ RETOUR DE L'AUTEUR (17 déc. 2026) : « mon guerrier2 a subi mort et paralysie cependant il avait encore
## ses pv … l'état paralysie n'apparait pas mais prend bien effet au début de son tour, comme s'il n'était pas
## mort ». Le catalogue dit pourtant, par `Statut.reserve_aux_morts`, que « Mort » et « Cendres » sont ceux
## « qu'un VIVANT ne peut pas porter » : une créature vivante ne peut donc pas les RECEVOIR, et le seul sens
## d'une telle demande est qu'elle tombe.
##
## ⚠️ Ce test lit le CATALOGUE (`Statuts.get_reserves_aux_morts`) : il ne nomme aucun état en dur, et suivra
## donc l'auteur s'il en ajoute un autre un jour.
func test_poser_un_etat_reserve_aux_morts_fait_tomber() -> void:
	_debut("Poser un état réservé aux morts sur un vivant le fait tomber")
	_isoler()

	var reserves := Statuts.get_reserves_aux_morts()
	_verifier(not reserves.is_empty(), "Le catalogue déclare au moins un état réservé aux morts")
	if reserves.is_empty():
		_fin("Poser un état réservé aux morts sur un vivant le fait tomber")
		return
	var mort: Statut = reserves[0]

	# 1. SUR UN VIVANT : il TOMBE, et par le chemin de tout le monde.
	var vivant := FicheEntite.new()
	vivant.nom = "Un vivant de test"
	vivant.pv_max = 40
	vivant.pv_actuels = 30
	_verifier(vivant.est_vivant(), "Il est debout, avec des PV, avant la demande")
	vivant.appliquer_statut(mort.id, -1, "une morsure", null, true, 0, false)
	_verifier(not vivant.est_vivant(), "La demande de « %s » le fait tomber" % mort.nom)
	_egal(vivant.pv_actuels, 0, "…ses PV tombent à zéro")
	# ⚠️ LA MORT S'ÉCRIT À UN SEUL ENDROIT (`tomber_si_mort`), et c'est LUI qui dit quel état un corps porte :
	# un vivant frappé par « Cendres » meurt, et c'est « Mort » qu'il porte — l'état de la chute. Ce qu'on
	# vérifie, c'est donc ce que le CATALOGUE réserve aux morts, et non le nom de la demande.
	var porte_un_etat_de_mort := false
	for reserve in Statuts.get_reserves_aux_morts():
		if reserve != null and vivant.a_le_statut(reserve.id):
			porte_un_etat_de_mort = true
	_verifier(porte_un_etat_de_mort, "…et il porte un état que le catalogue réserve aux morts")

	# ⭐ ET LE MIROIR, DANS LA MÊME PASSE : un soin qui le relève efface l'état de mort — une fiche ne porte
	# pas un état que ses PV contredisent (voir FicheEntite.revenir_si_releve).
	vivant.rendre_pv(10)
	_verifier(vivant.est_vivant(), "Un soin le relève")
	var encore_un_etat_de_mort := false
	for reserve in Statuts.get_reserves_aux_morts():
		if reserve != null and vivant.a_le_statut(reserve.id):
			encore_un_etat_de_mort = true
	_verifier(not encore_un_etat_de_mort, "…et l'état de mort s'efface aussitôt")

	# 2. SUR UN CORPS : l'état se pose simplement — c'est ce que fait le temple quand il parle d'un corps,
	# et une créature déjà tombée n'a rien à tomber.
	var corps := FicheEntite.new()
	corps.nom = "Un corps"
	corps.pv_actuels = 0
	corps.appliquer_statut(mort.id)
	_verifier(corps.a_le_statut(mort.id), "Sur un corps, l'état se pose sans rien casser")

	_fin("Poser un état réservé aux morts sur un vivant le fait tomber")


## ⭐⭐⭐ MOURIR EMPORTE CE QUE LA BATAILLE AVAIT POSÉ (17 déc. 2026 — retour de l'auteur : « un personnage mort est
## censé perdre tous ses boosts/malus qui sont temporaires » ; sa fiche montrait encore SAN/BAR/BLE/SHI).
##
## ⚠️⚠️ DEUX FORMES, UNE SEULE RÈGLE : l'état du CATALOGUE, et le RENFORT qu'un pouvoir a posé — un BOOST sans
## identifiant d'état, qui est la forme de TOUS les renforts du classeur (voir ParametresD100.effet_du_classeur).
## Avant ce jour, seule la première était retirée : le renfort restait sur le corps, et remontait avec lui.
##
## ⚠️⚠️ C'EST UNE DÉCISION QUI REVIENT SUR LE CLASSEUR, et elle est assumée : le VBA ne remet à zéro que son masque
## d'états et garde ses colonnes de renforts. L'essai garde donc les DEUX faces — debout, le renfort COMPTE, et
## c'est précisément ce que la mort lui retire.
##
## ⚠️ L'ÉTAT DU CATALOGUE EST CHERCHÉ PAR SA PROPRIÉTÉ (`Statuts`), jamais nommé en dur : l'auteur ajoute et
## renomme ses états comme il veut.
func test_mourir_emporte_les_renforts_de_la_bataille() -> void:
	_debut("Mourir emporte les renforts de la bataille, quelle que soit leur forme")
	_isoler()

	var heros := FicheEntite.new()
	heros.nom = "Un héros de test"
	heros.pv_max = 30
	heros.pv_actuels = 30
	var force_de_base := heros.get_stat_totale("force")

	# LE RENFORT, tel que le pose un pouvoir du classeur : un BOOST, sans identifiant d'état.
	var renfort := EffetCapacite.new()
	renfort.type = GameConstants.Effect.BOOST
	renfort.cible_stat = GameConstants.EffectTarget.FOR
	renfort.formule = "5"
	renfort.duree_type = GameConstants.EffectDuration.PERMANENT
	heros.poser_un_effet_durable("Un renfort de l'essai", renfort, 5)
	_egal(
		heros.get_stat_totale("force"), force_de_base + 5,
		"DEBOUT, le renfort compte : c'est exactement ce que la mort doit lui retirer"
	)

	# ET UN ÉTAT DU CATALOGUE, pour que les deux formes soient jugées ensemble.
	var un_etat: Statut = null
	for statut in Statuts.get_tous():
		if statut != null and not statut.reserve_aux_morts:
			un_etat = statut
			break
	_verifier(un_etat != null, "Le catalogue a un état ordinaire à poser (sinon l'essai ne prouve rien)")
	if un_etat != null:
		heros.appliquer_statut(un_etat.id, 3)
	_verifier(
		heros.etats_actifs.size() >= 2,
		"La fiche porte les deux formes avant la chute (obtenu : %d entrée(s))" % heros.etats_actifs.size()
	)

	# LA CHUTE.
	heros.subir_degats(heros.pv_actuels + 100)
	_verifier(not heros.est_vivant(), "Le héros est tombé")
	_egal(
		heros.get_stat_totale("force"), force_de_base,
		"…et son renfort ne le suit pas : sa Force est revenue à son total de base"
	)
	_egal(
		heros.get_statuts_actifs().size(), 1,
		"Le corps ne porte plus qu'un seul état (obtenu : %s)" % str(heros.get_statuts_actifs())
	)
	var porte_la_mort := false
	for reserve in Statuts.get_reserves_aux_morts():
		if reserve != null and heros.a_le_statut(reserve.id):
			porte_la_mort = true
	_verifier(porte_la_mort, "…et c'est celui que le catalogue réserve aux morts")
	_egal(heros.etats_actifs.size(), 1, "Aucun renfort ne traîne dans les entrées non plus")

	_fin("Mourir emporte les renforts de la bataille, quelle que soit leur forme")
