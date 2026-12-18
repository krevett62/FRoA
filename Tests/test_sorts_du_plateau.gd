extends Node

## LES SORTS ET LE PLATEAU — LE CIBLAGE DES SORTS BIENVEILLANTS, écrit le 18 déc. 2026.
##
## ⚠️⚠️ CE TEST NE RECOPIE AUCUNE DONNÉE : il n'ouvre pas une seule fiche à la main. Il parcourt les
## dossiers de sorts, demande aux RÈGLES DU PROJET ce qui est bienveillant, et vérifie un invariant du
## SYSTÈME — celui qui a coûté un bug à l'auteur :
##
##   « Cacodaemon : “Healing Word”, “Heroism”, “Mass Healing Word” ne peuvent pas partir d'ici »
##
##   • `cible_plateau` VAUT ENEMY PAR DÉFAUT, et c'est juste pour une attaque. Un sort qui SOIGNE, qui
##     RENFORCE ou qui PROTÈGE, et dont le ciblage classique est un allié ou soi-même, garde ce défaut
##     s'il ne dit rien : sur le plateau il cherchera un ennemi, n'en trouvera pas, et ne partira JAMAIS.
##     Vingt-cinq sorts du catalogue étaient dans ce cas — dont les trois du Cacodaemon.
##
## ⭐ La règle est simple : SUR LE PLATEAU, UN SORT BIENVEILLANT VISE LE MÊME CAMP QUE DANS LE COULOIR —
## sa `cible_plateau` vaut sa `cible`. C'est ce que ce test exige, et rien de plus : il ne dit pas
## quelles valeurs sont bien réglées, il dit qu'un camp ne se perd pas en changeant d'écran.
##
## ⚠️ Le dossier peut disparaître ou se vider : la vérification se saute alors au lieu de tomber (règle
## des tests du projet : ils ne dépendent pas d'une ressource de contenu).

const DOSSIERS := ["res://Resources/Spells/d20_edited", "res://Resources/Spells/d20_custom"]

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


## Les sorts des dossiers, avec leur chemin (pour nommer ce qui cloche).
func _les_sorts() -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	for dossier in DOSSIERS:
		var acces := DirAccess.open(dossier)
		if acces == null:
			continue
		for f in acces.get_files():
			if not f.ends_with(".tres"):
				continue
			var chemin := "%s/%s" % [dossier, f]
			var sort: FicheCapacite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
			if sort != null:
				sortie.append({ "chemin": chemin, "sort": sort })
	return sortie


func test_un_sort_bienveillant_vise_son_camp_sur_le_plateau() -> void:
	_debut("Un sort bienveillant vise son camp sur le plateau")

	var regles: ReglesCombat = GameState.get_regles()
	var noms_cibles: PackedStringArray = GameConstants.Target.keys()
	var fautifs: Array[String] = []
	var bienveillants := 0
	for entree: Dictionary in _les_sorts():
		var sort: FicheCapacite = entree["sort"]
		var pour_son_camp := sort.cible in [
			GameConstants.Target.ALLY, GameConstants.Target.ALL_ALLY, GameConstants.Target.SELF]
		if not pour_son_camp:
			continue
		if not regles.est_bienveillant(sort):
			continue
		bienveillants += 1
		if sort.cible_plateau != sort.cible:
			fautifs.append("%s : %s dans le couloir, %s sur le plateau" % [sort.id,
				noms_cibles[int(sort.cible)], noms_cibles[int(sort.cible_plateau)]])
	_verifier(bienveillants > 0, "les dossiers portent des sorts bienveillants")
	_verifier(fautifs.is_empty(), "un sort qui soigne garde son camp en changeant d'écran : %s"
		% ", ".join(fautifs))
	print("  %d sort(s) bienveillant(s) pour son camp" % bienveillants)
	_fin("Un sort bienveillant vise son camp sur le plateau")


func test_les_sorts_du_plateau_se_chargent() -> void:
	_debut("Les sorts du plateau se chargent")

	var total := 0
	for entree: Dictionary in _les_sorts():
		var sort: FicheCapacite = entree["sort"]
		total += 1
		_verifier(sort.id.strip_edges() != "", "« %s » porte son identifiant" % entree["chemin"])
		_verifier(sort.range_squares >= 0 and sort.taille_de_zone >= 0,
			"« %s » : ni portée ni taille négatives" % sort.id)
	_verifier(total > 0, "les dossiers de sorts ne sont pas vides")
	print("  %d sort(s)" % total)
	_fin("Les sorts du plateau se chargent")
