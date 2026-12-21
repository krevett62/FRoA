extends Node

## ⭐⭐⭐ LES UNITÉS DU MODE STRATÉGIQUE (21 déc. 2026) : un modèle + un niveau + une graine + un équipement, et la
## montée qui va avec.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI, ET C'EST LE CŒUR :
##   1. LE MODÈLE N'EST JAMAIS TOUCHÉ — la règle de l'auteur : « les ressources ne sont modifiables que hors-jeu,
##      jamais par le jeu ». C'est l'essai le plus important du fichier ;
##   2. une unité de niveau 10 est PLUS HAUTE qu'une unité de niveau 1, et sa fiche est une copie ;
##   3. une graine fixée donne DEUX FOIS la même unité, et une montée muette donne exactement les mêmes gains qu'une
##      montée ordinaire (le silence ne change que le silence) ;
##   4. l'équipement atterrit dans l'emplacement que l'OBJET déclare ;
##   5. le nœud d'unité se range dans son groupe et rend son unité à l'entrée en scène.
##
## ⚠️ ET IL DÉDUIT PLUTÔT QU'IL NE RECOPIE : la classe vient du CATALOGUE, trouvée par sa seule propriété (son
## système), et les valeurs attendues sont recalculées ici — aucun chiffre du jeu n'est écrit en dur.

var echecs: Array[String] = []


## ⚠️⚠️ AUCUNE ÉCRITURE DANS LES FICHIERS DE L'AUTEUR (convention du projet) : une montée de niveau traverse les
## quêtes, et tout ce petit monde écrit dans `user://` quand la partie se sauvegarde.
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


## UNE CLASSE DU d100 DU CATALOGUE, trouvée par sa seule propriété — celle du jeu de l'auteur, pas un nom écrit ici.
func _une_classe_du_catalogue() -> DefinitionClasse:
	for def_classe in CreationPersonnage.get_classes_jouables():
		if def_classe.systeme == GameConstants.SystemeRegles.D100:
			return def_classe
	return null


## ==============================================================================
## 1. LE MODÈLE N'EST JAMAIS TOUCHÉ (l'essai le plus important)
## ==============================================================================

func test_le_modele_du_disque_n_est_jamais_modifie() -> void:
	_debut("le modèle n'est jamais modifié")
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai ignoré)")
		return

	# Un MODÈLE de niveau 1, comme celui d'un dossier d'unités.
	var modele := UniteStrategique.depuis_classe(def_classe, 1)
	_verifier(modele != null, "Un modèle se fabrique depuis une classe")
	var niveau_du_modele := modele.level
	var pv_du_modele := modele.pv_max
	var caractere_du_modele := modele.get_stat_base("force")

	# On en tire une unité de niveau 8.
	var unite := UniteStrategique.fabriquer(modele, 8)
	_verifier(unite != null, "Une unité se fabrique depuis le modèle")
	_verifier(unite != modele, "…et c'est une COPIE, pas le modèle lui-même")
	_egal(modele.level, niveau_du_modele, "Le modèle garde son niveau")
	_egal(modele.pv_max, pv_du_modele, "…et ses PV : le disque n'a pas bougé")
	_egal(modele.get_stat_base("force"), caractere_du_modele, "…ni ses caractéristiques")
	_fin("le modèle n'est jamais modifié")


## ==============================================================================
## 2. LE NIVEAU MONTE BIEN (et sur une copie)
## ==============================================================================

func test_une_unite_de_niveau_dix_est_plus_haute() -> void:
	_debut("une unité de niveau 10 est plus haute")
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai ignoré)")
		return
	var petite := UniteStrategique.depuis_classe(def_classe, 1, 4242)
	var grande := UniteStrategique.depuis_classe(def_classe, 10, 4242)
	_egal(petite.level, 1, "L'unité demandée au niveau 1 reste au niveau 1")
	_egal(grande.level, 10, "Celle demandée au niveau 10 y arrive")
	_verifier(grande.pv_max > petite.pv_max, "Elle a plus de PV (%d contre %d)"
		% [grande.pv_max, petite.pv_max])
	_fin("une unité de niveau 10 est plus haute")


## ==============================================================================
## 3. LA GRAINE, ET LE SILENCE
## ==============================================================================

func test_la_graine_donne_deux_fois_la_meme_unite() -> void:
	_debut("la graine donne deux fois la même unité")
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai ignoré)")
		return
	var premiere := UniteStrategique.depuis_classe(def_classe, 6, 20261221)
	var seconde := UniteStrategique.depuis_classe(def_classe, 6, 20261221)
	_verifier(premiere != seconde, "Les deux unités sont deux objets distincts")
	_egal(seconde.level, premiere.level, "…au même niveau")
	_egal(seconde.pv_max, premiere.pv_max, "…avec les mêmes PV")
	# ⚠️ LA LISTE SE DEMANDE AU SYSTÈME (21 déc. 2026) : elle est le fait du jeu SRPG, pas d'un mode de combat.
	for cle in GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.SRPG):
		_egal(seconde.get_stat_base(cle), premiere.get_stat_base(cle),
			"…et la même %s : une graine fixée rend l'unité reproductible" % cle)
	_fin("la graine donne deux fois la même unité")


## ⚠️ Le drapeau `muet` ne change QUE le silence : les caractéristiques et les réserves gagnées sont identiques.
func test_une_montee_muette_gagne_autant() -> void:
	_debut("une montée muette gagne autant")
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai ignoré)")
		return
	var bruyante := UniteStrategique.depuis_classe(def_classe, 1, 99)
	var muette := UniteStrategique.depuis_classe(def_classe, 1, 99)
	seed(1234)
	bruyante.appliquer_le_niveau_de_depart(5)
	seed(1234)
	muette.appliquer_le_niveau_de_depart(5, true)
	_egal(muette.level, bruyante.level, "Les deux montent au même niveau")
	_egal(muette.pv_max, bruyante.pv_max, "…et gagnent les mêmes PV")
	# ⚠️ Même correction que le premier essai : la liste appartient au SYSTÈME (21 déc. 2026).
	for cle in GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.SRPG):
		_egal(muette.get_stat_base(cle), bruyante.get_stat_base(cle),
			"…et la même %s : le silence ne change que le silence" % cle)
	_fin("une montée muette gagne autant")


## ==============================================================================
## 4. L'ÉQUIPEMENT
## ==============================================================================

func test_l_equipement_va_dans_son_emplacement() -> void:
	_debut("l'équipement va dans son emplacement")
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai ignoré)")
		return
	# ⚠️ L'essai monte SON objet, avec les deux champs du mode (aucune donnée du catalogue n'est recopiée).
	var arme := FicheItem.new()
	arme.nom = "ArmeTémoin"
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.bonus_toucher = 5
	var unite := UniteStrategique.depuis_classe(def_classe, 3, 7, [arme] as Array[FicheItem])
	var porte: FicheItem = unite.equipement.get(GameConstants.SlotType.MAIN_D)
	_verifier(porte != null, "L'arme est portée dans l'emplacement qu'elle déclare")
	_egal(porte.bonus_toucher if porte != null else -1, 5, "…et c'est bien elle")
	_fin("l'équipement va dans son emplacement")


## ==============================================================================
## 5. LE NŒUD D'UNITÉ (celui qu'on glisse dans une carte)
## ==============================================================================

func test_le_noeud_se_range_et_rend_son_unite() -> void:
	_debut("le nœud se range et rend son unité")
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai ignoré)")
		return
	var modele := UniteStrategique.depuis_classe(def_classe, 1)
	var noeud := UniteStrategique.new()
	noeud.modele = modele
	noeud.niveau = 4
	noeud.graine_aleatoire = false
	noeud.graine = 31415
	add_child(noeud)
	await get_tree().process_frame
	_verifier(noeud.is_in_group(UniteStrategique.GROUPE), "Le nœud se range dans le groupe des unités")
	var unite := noeud.unite()
	_verifier(unite != null, "…et il rend son unité")
	_egal(unite.level, 4, "…montée au niveau demandé")
	_verifier(noeud.unite() == unite, "Le même nœud ne fabrique qu'une fois : deux appels rendent LA même unité")
	noeud.queue_free()
	_fin("le nœud se range et rend son unité")


## ==============================================================================
## 6. LE RAMASSEUR (comment une carte livre ses unités au combat)
## ==============================================================================

## ⭐⭐ L'ORDRE DE L'ARBRE EST L'ORDRE DE LA CARTE : c'est ce que la fonction promet, et ce qu'un déploiement attend.
func test_le_ramasseur_suit_l_ordre_de_l_arbre() -> void:
	_debut("le ramasseur suit l'ordre de l'arbre")
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai ignoré)")
		return
	var modele := UniteStrategique.depuis_classe(def_classe, 1)

	# Une « carte » : un conteneur, un décor au milieu, et deux unités — posées DANS CET ORDRE.
	var carte := Node.new()
	var premiere := UniteStrategique.new()
	premiere.modele = modele
	premiere.niveau = 2
	var decor := Node2D.new()
	var seconde := UniteStrategique.new()
	seconde.modele = modele
	seconde.niveau = 3
	carte.add_child(premiere)
	carte.add_child(decor)
	carte.add_child(seconde)
	add_child(carte)

	var unites := UniteStrategique.recueillir(carte)
	_egal(unites.size(), 2, "Le ramasseur trouve les deux unités, et RIEN du décor")
	_verifier(unites[0] == premiere.unite(), "La première posée est la première rendue")
	_verifier(unites[1] == seconde.unite(), "…et la seconde suit")
	_egal(unites[0].level, 2, "Chacune garde son niveau")
	_egal(unites[1].level, 3, "…chacune le sien")

	# ⚠️ Et il ne ramasse QUE sous la racine qu'on lui donne : une autre carte ne voit rien de celle-ci.
	var autre := Node.new()
	add_child(autre)
	_egal(UniteStrategique.recueillir(autre).size(), 0, "Une racine sans unité en rend zéro")
	_egal(UniteStrategique.recueillir(null).size(), 0, "Et une racine absente ne fait pas planter")
	autre.queue_free()
	carte.queue_free()
	_fin("le ramasseur suit l'ordre de l'arbre")
