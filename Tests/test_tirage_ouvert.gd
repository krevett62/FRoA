extends Node

## ⭐⭐⭐ UN TIRAGE LAISSE TOUJOURS AU MOINS UNE CLASSE OUVERTE (demande de l'auteur, 12 déc. 2026 : « en
## méthode roll il est possible de ne pas avoir les prérequis pour aucune classe — [relancer] afin d'avoir
## toujours au minimum une classe accessible »).
##
## ⚠️⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE ICI : les exigences sont LUES dans les fiches de classe, les
## races dans les leurs, et la borne des relances dans GameConstants. L'auteur peut ajouter une classe,
## déplacer un seuil ou régler sa borne sans que ce fichier mente.

## ⚠️⚠️ LE FICHIER D'OPTIONS EST REDIRIGÉ : la MÉTHODE et la PUISSANCE de création sont des réglages du
## JOUEUR, et ils passent avant ce que la configuration du jeu annonce (voir Engine/jeu/options.gd). Le
## fichier est en plus EFFACÉ au départ : un reliquat d'un essai précédent ferait dire au moteur autre chose
## que ce que ce test croit lui avoir demandé.
const CHEMIN_OPTIONS_DU_TEST: String = "user://sauvegardes_test/options_tirage_ouvert.cfg"

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	DirAccess.make_dir_recursive_absolute("user://sauvegardes_test")
	var dossier := DirAccess.open("user://sauvegardes_test")
	if dossier != null and dossier.file_exists("options_tirage_ouvert.cfg"):
		dossier.remove("options_tirage_ouvert.cfg")
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	Options.chemin = Options.CHEMIN_DEFAUT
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
## LA RÈGLE, LUE DANS LE CATALOGUE
## ==============================================================================

## Y a-t-il, dans TOUT le catalogue — toutes les classes jouables, toutes les races jouables, avec les
## modificateurs des unes et des autres — un couple que ces caractéristiques ouvrent ?
func _une_classe_s_ouvre(stats: Dictionary) -> bool:
	for def_race in CreationPersonnage.get_races_jouables():
		for def_classe in CreationPersonnage.get_classes_jouables():
			if CreationPersonnage.est_classe_ouverte(def_race.id, def_classe.id, stats):
				return true
	return false


## La plus basse ou la plus haute exigence du catalogue, LUE dans les fiches — jamais écrite ici.
func _exigence(la_plus_basse: bool) -> int:
	var valeur := 0
	for def_classe in CreationPersonnage.get_classes_jouables():
		for cle in def_classe.exigences:
			var seuil := int(def_classe.exigences[cle])
			if valeur == 0:
				valeur = seuil
			elif la_plus_basse and seuil < valeur:
				valeur = seuil
			elif not la_plus_basse and seuil > valeur:
				valeur = seuil
	return valeur


## ⚠️ Le contrôle du plancher n'a de sens que si CHAQUE classe exige quelque chose : une classe sans exigence
## s'ouvre à n'importe quoi, et « aucune classe ne s'ouvre » serait alors faux par construction.
func _toutes_les_classes_exigent_quelque_chose() -> bool:
	for def_classe in CreationPersonnage.get_classes_jouables():
		if def_classe.exigences.is_empty():
			return false
	return true


func _stats(valeur: int) -> Dictionary:
	var stats := {}
	for cle in CreationPersonnage.get_stats_cles():
		stats[cle] = valeur
	return stats


## ==============================================================================
## 1. UN TIRAGE OUVRE TOUJOURS UNE CLASSE
## ==============================================================================

func test_le_tirage_ouvre_toujours_une_classe() -> void:
	_debut("Un tirage ouvre toujours au moins une classe")

	# ⭐ On se place dans le cas de l'auteur : la partie TIRE ses caractéristiques.
	var config := ConfigurationPartie.get_active()
	var methode_avant := config.methode_caracteristiques
	var jet_avant := config.jet_caracteristiques
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.TIRAGE
	# ⭐⭐ LE JET LE PLUS RUDE QUE LE JEU PROPOSE, lu dans ses constantes (jamais un chiffre écrit ici) : c'est
	# celui qui fait apparaître le problème de l'auteur — un tirage qui n'ouvre aucune classe — et donc le
	# seul qui éprouve vraiment la relance. Avec un jet généreux, ce test passerait même sans elle.
	config.jet_caracteristiques = GameConstants.TIRAGE_NORMAL

	_verifier(
		GameConstants.TIRAGES_MAX_POUR_UNE_CLASSE > 1,
		"La borne des relances laisse au moins un second essai (elle vaut %d)" % GameConstants.TIRAGES_MAX_POUR_UNE_CLASSE
	)

	# ⚠️ LE CONTRÔLE QUI EMPÊCHE CE TEST DE SE MENTIR : la règle doit pouvoir dire NON. On descend les
	# caractéristiques jusqu'à trouver une valeur qui n'ouvre plus rien — et on affirme l'avoir trouvée.
	# ⚠️ AUCUNE MARGE N'EST SUPPOSÉE : les modificateurs des fiches (une race qui donne +2 en Constitution, une
	# classe qui porte son profil) font qu'une valeur brute PLUS BASSE que le seuil peut encore l'atteindre.
	# C'est exactement ce qui a fait échouer ce contrôle le jour où il annonçait « plancher - 1 ».
	if _toutes_les_classes_exigent_quelque_chose():
		var valeur_morte := 0
		var valeur := _exigence(true)
		while valeur > 0:
			if not _une_classe_s_ouvre(_stats(valeur)):
				valeur_morte = valeur
				break
			valeur -= 1
		_verifier(
			valeur_morte > 0,
			"La règle sait dire non (%d partout n'ouvre déjà plus rien)" % valeur_morte
		)
		if valeur_morte > 0:
			print("  (plus rien ne s'ouvre sous %d partout)" % (valeur_morte + 1))
	else:
		print("  (une classe n'exige rien : elle s'ouvre à tout, le contrôle du plancher est sans objet)")

	# ⭐ TÉMOIN DE LA RELANCE : on compte les tirages BRUTS qui n'ouvriraient rien. Si le jet du jeu est si
	# généreux qu'aucun ne se ferme, ce test ne prouve pas grand-chose — autant le dire que le laisser croire.
	var bruts_fermes := 0
	for essai in range(200):
		if not _une_classe_s_ouvre(CreationPersonnage._rouler_tirage().stats):
			bruts_fermes += 1
	print("  (%d tirages bruts sur 200 n'ouvriraient rien : voilà le travail de la relance)" % bruts_fermes)

	# LE SUJET : cent tirages, et CHACUN ouvre quelque chose.
	for essai in range(100):
		var tirage := CreationPersonnage.rouler_caracteristiques()
		_verifier(
			_une_classe_s_ouvre(tirage.stats),
			"Le tirage n°%d ouvre une classe (%s)" % [essai + 1, str(tirage.stats)]
		)

	config.methode_caracteristiques = methode_avant
	config.jet_caracteristiques = jet_avant
	_fin("Un tirage ouvre toujours au moins une classe")


## ==============================================================================
## 2. LA BORNE : UN TIRAGE IMPOSSIBLE REND LA MAIN
## ==============================================================================

func test_un_tirage_impossible_rend_la_main() -> void:
	_debut("Un tirage que rien ne peut satisfaire rend la main")

	# ⚠️ Ce test n'a de sens que si CHAQUE classe exige quelque chose : sinon un tirage de 1 partout ouvre la
	# classe sans exigence, et il n'y a rien d'impossible à éprouver.
	if not _toutes_les_classes_exigent_quelque_chose():
		print("  (une classe n'exige rien : un tirage de 1 partout l'ouvre, le cas impossible n'existe pas)")
		_fin("Un tirage que rien ne peut satisfaire rend la main")
		return

	# Un jet de « 1 » : toutes les caractéristiques à 1, et aucune classe du catalogue ne peut s'ouvrir avec ça
	# (elles exigent toutes davantage — lu juste au-dessus). La boucle doit donc épuiser sa borne PUIS rendre
	# la main : c'est ce qu'éprouve ce test, et s'il tournait sans fin le lanceur finirait par le tuer.
	var config := ConfigurationPartie.get_active()
	var methode_avant := config.methode_caracteristiques
	var jet_avant := config.jet_caracteristiques
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.TIRAGE
	config.jet_caracteristiques = "1"

	var tirage := CreationPersonnage.rouler_caracteristiques()

	for cle in CreationPersonnage.get_stats_cles():
		_egal(int(tirage.stats[cle]), 1, "Le tirage de 1 donne 1 en %s" % cle)
	_verifier(
		not _une_classe_s_ouvre(tirage.stats),
		"…et il n'ouvre aucune classe, comme le catalogue le dit"
	)

	config.methode_caracteristiques = methode_avant
	config.jet_caracteristiques = jet_avant
	_fin("Un tirage que rien ne peut satisfaire rend la main")
