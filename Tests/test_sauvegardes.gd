extends Node

## Tests du système de sauvegarde multi-slots (GameState).
## Les fichiers de test vont dans user://sauvegardes_test : les vraies
## sauvegardes du joueur ne sont jamais touchées.

const DOSSIER_TEST := "user://sauvegardes_test"

var etat: Node = null
var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)
	_nettoyer_dossier()


func _fin(nom_test: String) -> void:
	_nettoyer_dossier()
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


# Récupère GameState (autoload, sinon une instance neuve) et isole son dossier
func _etat_jeu() -> Node:
	if etat != null:
		return etat

	var arbre := Engine.get_main_loop() as SceneTree
	if arbre != null and arbre.root != null:
		etat = arbre.root.get_node_or_null("GameState")
	if etat == null:
		etat = load("res://Engine/jeu/game_state.gd").new()

	etat.dossier_sauvegardes = DOSSIER_TEST
	Options.chemin = DOSSIER_TEST + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	return etat


func _nettoyer_dossier() -> void:
	if not DirAccess.dir_exists_absolute(DOSSIER_TEST):
		return
	for nom in DirAccess.get_files_at(DOSSIER_TEST):
		DirAccess.remove_absolute("%s/%s" % [DOSSIER_TEST, nom])
	DirAccess.remove_absolute(DOSSIER_TEST)


## ==============================================================================
## TESTS
## ==============================================================================

func test_nouvelle_partie_cree_le_slot() -> void:
	_debut("nouvelle partie")
	var jeu := _etat_jeu()

	_verifier(jeu.nouvelle_partie(3, "Ma campagne"), "nouvelle_partie(3) doit réussir")
	_verifier(jeu.sauvegarde_existe(3), "le fichier du slot 3 doit exister")
	_verifier(not jeu.sauvegarde_existe(4), "le slot 4 doit rester vide")
	_egal(jeu.slot_actuel, 3, "slot actif")
	_egal(jeu.nom_sauvegarde_actuelle, "Ma campagne", "nom de la sauvegarde")
	_verifier(jeu.guilde_personnages.size() > 0, "la nouvelle partie a une guilde de départ")
	# Bornes des slots (un slot invalide est refusé par nouveau/renommer/supprimer)
	_verifier(jeu.slot_valide(1), "le slot 1 est valide")
	_verifier(jeu.slot_valide(jeu.NB_SLOTS), "le dernier slot est valide")
	_verifier(not jeu.slot_valide(0) and not jeu.slot_valide(jeu.NB_SLOTS + 1), "les slots hors bornes sont refusés")

	_fin("nouvelle partie")


func test_sauvegarder_et_recharger() -> void:
	_debut("sauvegarder puis recharger")
	var jeu := _etat_jeu()

	jeu.nouvelle_partie(2, "Test")
	jeu.gold = 1234
	var nb_persos: int = jeu.guilde_personnages.size()
	_verifier(nb_persos > 0, "guilde non vide")
	_verifier(jeu.sauvegarder_partie(), "sauvegarde sans argument (slot en cours)")

	# On casse l'état en mémoire, puis on recharge depuis le disque
	jeu.gold = 0
	jeu.guilde_personnages.clear()
	jeu.slot_actuel = 0
	_verifier(jeu.charger_partie(2), "chargement du slot 2")
	_egal(jeu.gold, 1234, "or restauré")
	_egal(jeu.guilde_personnages.size(), nb_persos, "guilde restaurée")
	_egal(jeu.slot_actuel, 2, "slot actif après chargement")
	_egal(jeu.nom_sauvegarde_actuelle, "Test", "nom restauré")

	_fin("sauvegarder puis recharger")


func test_charger_un_slot_vide_echoue() -> void:
	_debut("chargement d'un slot vide")
	var jeu := _etat_jeu()

	_verifier(not jeu.charger_partie(5), "charger un slot vide doit échouer")

	_fin("chargement d'un slot vide")


func test_liste_des_slots() -> void:
	_debut("liste des slots")
	var jeu := _etat_jeu()

	var liste: Array[Dictionary] = jeu.lister_sauvegardes()
	_egal(liste.size(), jeu.NB_SLOTS, "nombre de slots listés")
	_verifier(not liste[0].existe, "le slot 1 est vide au départ")

	jeu.nouvelle_partie(1, "Alpha")
	jeu.nouvelle_partie(7, "Bravo")
	liste = jeu.lister_sauvegardes()

	_verifier(liste[0].existe, "le slot 1 est occupé")
	_egal(liste[0].nom, "Alpha", "nom du slot 1")
	_verifier(not liste[1].existe, "le slot 2 est vide")
	_egal(liste[6].nom, "Bravo", "nom du slot 7")
	_verifier(int(liste[6].date) > 0, "le slot 7 a un horodatage")
	_verifier(not String(liste[6].date_texte).is_empty(), "le slot 7 a une date lisible")
	_egal(liste[6].personnages, jeu.guilde_personnages.size(), "résumé : nombre de personnages")
	_egal(liste[6].or, jeu.gold, "résumé : or")

	_fin("liste des slots")


func test_slot_le_plus_recent() -> void:
	_debut("slot le plus récent")
	var jeu := _etat_jeu()

	_egal(jeu.trouver_slot_le_plus_recent(), 0, "aucun slot au départ")

	jeu.nouvelle_partie(4, "Plus ancien")
	jeu.nouvelle_partie(2, "Plus récent")
	_egal(jeu.trouver_slot_le_plus_recent(), 2, "le slot 2 est le plus récent")

	_fin("slot le plus récent")


## ⭐⭐⭐ LE GESTE COMMUN AU HUB ET AU TEMPLE quand on les ouvre sans partie chargée (depuis l'éditeur, par
## exemple) : reprendre la sauvegarde la plus RÉCENTE, et s'il n'y en a aucune, partir de la guilde initiale.
## Les deux écrans l'écrivaient chacun de son côté, aux mêmes lignes — il vit maintenant dans GameState.
func test_ouvrir_un_ecran_a_froid_reprend_la_partie() -> void:
	_debut("un écran ouvert à froid reprend la partie")
	var jeu := _etat_jeu()

	# Aucune sauvegarde du tout : on repart de la guilde initiale (c'est le cas de l'éditeur, où rien
	# n'est chargé — la guilde serait vide sans ça).
	_egal(jeu.trouver_slot_le_plus_recent(), 0, "aucune sauvegarde à reprendre")
	jeu.guilde_personnages.clear()
	jeu.slot_actuel = 0
	jeu.reprendre_ou_creer_la_partie()
	_verifier(not jeu.guilde_personnages.is_empty(), "sans sauvegarde, on repart de la guilde initiale")

	# Une sauvegarde existe : c'est LA PLUS RÉCENTE qui est reprise, jamais la première venue.
	jeu.nouvelle_partie(4, "Plus ancien")
	jeu.nouvelle_partie(2, "Plus récent")
	jeu.slot_actuel = 0
	jeu.nom_sauvegarde_actuelle = "perdu"
	jeu.reprendre_ou_creer_la_partie()
	_egal(jeu.slot_actuel, 2, "c'est le slot le PLUS RÉCENT qui est repris")
	_egal(jeu.nom_sauvegarde_actuelle, "Plus récent", "…et c'est bien sa partie, pas l'autre")

	_fin("un écran ouvert à froid reprend la partie")


func test_renommer_une_sauvegarde() -> void:
	_debut("renommer")
	var jeu := _etat_jeu()

	jeu.nouvelle_partie(5, "Avant")
	_verifier(jeu.renommer_sauvegarde(5, "  Après  "), "renommage du slot 5")
	_egal(jeu.lister_sauvegardes()[4].nom, "Après", "nom nettoyé des espaces")
	_egal(jeu.nom_sauvegarde_actuelle, "Après", "nom en mémoire mis à jour")

	_verifier(jeu.renommer_sauvegarde(5, "   "), "renommage avec un nom vide")
	_egal(jeu.lister_sauvegardes()[4].nom, "Partie 5", "nom par défaut si vide")

	_verifier(not jeu.renommer_sauvegarde(6, "Rien"), "renommer un slot vide échoue")
	_verifier(not jeu.renommer_sauvegarde(99, "Hors limites"), "slot hors limites échoue")

	_fin("renommer")


func test_copier_une_sauvegarde() -> void:
	_debut("copie d'un slot")
	var jeu := _etat_jeu()

	jeu.nouvelle_partie(1, "Originale")
	jeu.gold = 777
	jeu.sauvegarder_partie()

	_verifier(jeu.copier_sauvegarde(1, 5), "copie du slot 1 vers le slot 5")
	_verifier(jeu.sauvegarde_existe(5), "le slot 5 existe après la copie")
	_egal(jeu.lister_sauvegardes()[4].nom, "Originale (copie)", "nom de la copie")
	_egal(jeu.lister_sauvegardes()[4].or, 777, "or repris dans la copie")
	_egal(jeu.lister_sauvegardes()[0].nom, "Originale", "la source garde son nom")

	# Copie vers un slot déjà occupé : la destination est écrasée
	jeu.nouvelle_partie(6, "À écraser")
	_verifier(jeu.copier_sauvegarde(1, 6), "copie sur un slot occupé")
	_egal(jeu.lister_sauvegardes()[5].nom, "Originale (copie)", "le slot 6 a bien été écrasé")
	_egal(jeu.lister_sauvegardes()[5].or, 777, "le slot 6 contient les données copiées")

	# Source vide : la copie échoue sans rien créer
	_verifier(not jeu.copier_sauvegarde(8, 9), "copier depuis un slot vide échoue")
	var liste: Array[Dictionary] = jeu.lister_sauvegardes()
	_verifier(not liste[8].existe, "aucun fichier créé par une copie refusée")

	_fin("copie d'un slot")


func test_supprimer_une_sauvegarde() -> void:
	_debut("supprimer")
	var jeu := _etat_jeu()

	jeu.nouvelle_partie(1, "À supprimer")
	jeu.nouvelle_partie(2, "À garder")

	_verifier(jeu.supprimer_sauvegarde(1), "suppression du slot 1")
	_verifier(not jeu.sauvegarde_existe(1), "le slot 1 n'existe plus")
	_verifier(jeu.sauvegarde_existe(2), "le slot 2 est intact")
	_verifier(not jeu.supprimer_sauvegarde(1), "supprimer un slot déjà vide échoue")
	_verifier(not jeu.supprimer_sauvegarde(0), "un slot invalide échoue")

	# Supprimer le slot de la partie en cours libère le slot actif
	_egal(jeu.slot_actuel, 2, "slot actif avant suppression")
	_verifier(jeu.supprimer_sauvegarde(2), "suppression du slot actif")
	_egal(jeu.slot_actuel, 0, "plus de slot actif après suppression")
	_verifier(jeu.nom_sauvegarde_actuelle.is_empty(), "nom oublié après suppression")

	_fin("supprimer")


func test_ecraser_un_slot() -> void:
	_debut("écraser un slot")
	var jeu := _etat_jeu()

	jeu.nouvelle_partie(3, "Première")
	_verifier(jeu.nouvelle_partie(3, "Seconde"), "on peut écraser un slot occupé")
	_egal(jeu.lister_sauvegardes()[2].nom, "Seconde", "le slot 3 porte le nouveau nom")

	var nb_occupees := 0
	for infos in jeu.lister_sauvegardes():
		if infos.existe:
			nb_occupees += 1
	_egal(nb_occupees, 1, "une seule sauvegarde après écrasement")

	_fin("écraser un slot")


func test_sauvegarde_sans_slot_actif() -> void:
	_debut("sauvegarde sans slot actif")
	var jeu := _etat_jeu()

	jeu.slot_actuel = 0
	jeu.nom_sauvegarde_actuelle = ""
	_verifier(jeu.sauvegarder_partie(), "sauvegarde de secours sans slot actif")
	_egal(jeu.slot_actuel, 1, "repli sur le slot 1")
	_verifier(jeu.sauvegarde_existe(1), "le fichier du slot 1 existe")

	_fin("sauvegarde sans slot actif")
