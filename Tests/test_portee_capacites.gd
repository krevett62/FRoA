extends Node

## LA PORTÉE D'UNE CAPACITÉ (`FicheCapacite.portee`) : jusqu'à quelle LIGNE de combat elle atteint.
##
## « il nous manque aussi il me semble la "portée" d'une capacité (close, medium, long → défaut sur
## long pour les capacités) » (l'auteur). La règle est déjà écrite dans les commentaires de
## GameConstants.Distance : CLOSE = mêlée, MEDIUM = lance ou dague de jet, LONG = arc et magie.
##
## ⚠️ La portée appartient à la CAPACITÉ, jamais à son porteur : une boule de feu garde la sienne que
## ce soit un magicien ou un pit fiend qui la lance. Ce qui change de porteur à porteur, c'est ce
## qu'elle COÛTE (voir FicheEntite.cout_capacites et Tests/test_couts_capacites.gd).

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


## Toutes les capacités d'un dossier, sous-dossiers compris.
func _capacites_du_dossier(racine: String) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	var a_visiter: Array[String] = [racine]
	while not a_visiter.is_empty():
		var ici: String = a_visiter.pop_back()
		var acces := DirAccess.open(ici)
		if acces == null:
			continue
		for fichier in acces.get_files():
			if not fichier.ends_with(".tres"):
				continue
			var ressource: Resource = load("%s/%s" % [ici, fichier])
			if ressource is FicheCapacite:
				liste.append(ressource)
		for sous_dossier in acces.get_directories():
			a_visiter.append("%s/%s" % [ici, sous_dossier])
	return liste


## ==============================================================================
## 1. LA PORTÉE PAR DÉFAUT
## ==============================================================================

func test_la_portee_par_defaut_est_longue() -> void:
	var nom := "Une capacité neuve porte loin (le défaut est LONG)"
	_debut(nom)

	var cap := FicheCapacite.new()
	_egal(cap.portee, GameConstants.Distance.LONG, "LONG est la portée par défaut")
	# Et c'est bien la portée de la MAGIE : elle doit atteindre la ligne la plus lointaine sans rien
	# déclarer — sinon chaque sort du catalogue devrait répéter sa portée.
	for distance in [GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM,
			GameConstants.Distance.LONG]:
		_verifier(cap.atteint(distance), "Une capacité par défaut atteint la ligne %s" % str(distance))

	_fin(nom)


## ==============================================================================
## 2. LA PORTÉE LIMITE LES LIGNES ATTEIGNABLES
## ==============================================================================

## La table complète, en une fois : trois portées × trois lignes. C'est le cœur de la règle, et le
## combat s'y fie des DEUX côtés (le joueur qui vise un groupe, le monstre qui choisit un pouvoir).
func test_la_portee_limite_les_lignes_atteignables() -> void:
	var nom := "Une capacité n'atteint que les lignes que sa portée couvre"
	_debut(nom)

	var attendu := {
		GameConstants.Distance.CLOSE: [true, false, false],
		GameConstants.Distance.MEDIUM: [true, true, false],
		GameConstants.Distance.LONG: [true, true, true],
	}
	var lignes: Array[GameConstants.Distance] = [
		GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM, GameConstants.Distance.LONG,
	]
	for portee in [GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM,
			GameConstants.Distance.LONG]:
		var cap := FicheCapacite.new()
		cap.nom = "Portée %s" % str(portee)
		cap.portee = portee
		for i in range(lignes.size()):
			_egal(cap.atteint(lignes[i]), attendu[portee][i],
				"Portée %s → ligne %s" % [str(portee), str(lignes[i])])

	_fin(nom)


## ==============================================================================
## 3. LE CATALOGUE DÉCLARE UNE PORTÉE CONNUE
## ==============================================================================

## Un `portee` à 0 (ressource écrite à la main, ou champ oublié dans un import) donnerait un pouvoir
## qui n'atteint RIEN : le pire des silences, puisque rien ne planterait. On l'interdit ici.
func test_le_catalogue_declare_une_portee_valide() -> void:
	var nom := "Tout le catalogue des pouvoirs déclare une portée connue"
	_debut(nom)

	var capacites := _capacites_du_dossier("res://Resources/Powers")
	_verifier(capacites.size() >= 50, "Le catalogue est là (%d pouvoir(s))" % capacites.size())
	var connues := GameConstants.Distance.values()
	for cap in capacites:
		_verifier(connues.has(int(cap.portee)),
			"%s déclare une portée connue (obtenu %d)" % [cap.get_identifiant(), int(cap.portee)])

	_fin(nom)
