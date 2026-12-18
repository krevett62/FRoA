extends Node

## LES POUVOIRS DU CLASSEUR ET LE PLATEAU TACTIQUE — LE CONTRÔLE DE FORME, écrit le 18 déc. 2026.
##
## ⚠️⚠️ CE TEST NE RECOPIE AUCUNE DONNÉE : il ne connaît ni un nom de pouvoir, ni une portée, ni une
## forme. Il ouvre le dossier, lit ce que chaque fiche déclare, et vérifie les invariants du SYSTÈME —
## ceux qui tiennent quel que soit le pouvoir, et qui attrapent les oublis d'une main humaine :
##
##   • une FORME sans TAILLE n'est rien : une ligne, un cône, un mur, un éclat ou un burst dont le
##     côté vaut zéro ne couvre qu'une case par accident (le moteur retombe sur une case — c'est une
##     règle de secours, pas une intention) ;
##   • ⭐ UN SOUTIEN GARDE LA CIBLE PAR DÉFAUT DU PLATEAU : `cible_plateau` vaut ENEMY par défaut, et
##     c'est juste pour une attaque — mais un pouvoir qui vise un ALLIÉ ou SOI-MÊME et qui laisse
##     ENEMY ne pourra JAMAIS se lancer sur le plateau (il ne trouvera personne, ou prendra un ennemi).
##     C'est l'erreur la plus facile à commettre en réglant un pouvoir de soutien à la main ;
##   • les nombres restent dans leur domaine : une portée et une taille ne sont jamais négatives, et
##     une cible de plateau appartient à l'énuméré.
##
## ⚠️ Le dossier peut disparaître ou se vider : la vérification se saute alors au lieu de tomber
## (règle des tests du projet : ils ne dépendent pas d'une ressource de contenu).

const DOSSIER := "res://Resources/Powers/d100_ps4"
const CLASSEUR := "res://Docs/VBA/power_data.tsv"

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


## Les fiches du dossier, avec le TEXTE qui les porte (pour savoir ce qui est ÉCRIT, et pas seulement
## ce que la lecture rend : un champ resté au défaut ne dit rien).
func _les_fiches() -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	var dossier := DirAccess.open(DOSSIER)
	if dossier == null:
		return sortie
	for f in dossier.get_files():
		if not f.ends_with(".tres"):
			continue
		var chemin := "%s/%s" % [DOSSIER, f]
		var pouvoir: FicheCapacite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		sortie.append({ "fichier": f, "pouvoir": pouvoir, "texte": FileAccess.get_file_as_string(chemin) })
	return sortie


## ⚠️ LES POUVOIRS QUI APPARTIENNENT À UN OBJET (Dimate, WoodCane…), LUS dans le classeur et JAMAIS
## recopiés : leur description le dit. ⭐ L'auteur les règle SÉPARÉMENT — chacun recopie les paramètres
## d'un pouvoir modèle (« monomate = res », « guardrod = sar », « psychowand = canceling »…) — donc ce
## n'est pas ici qu'on les juge : cet invariant ne parle que des pouvoirs du catalogue de sorts.
## Si le classeur n'est pas là, on ne saute personne (mieux vaut un faux rouge qu'un vrai silence).
func _les_pouvoirs_d_objets() -> Dictionary:
	var sortie := {}
	var texte := FileAccess.get_file_as_string(CLASSEUR)
	if texte.is_empty():
		return sortie
	var lignes := texte.split("\n")
	var colonnes := lignes[0].split("\t")
	var i_nom := colonnes.find("Power")
	var i_aide := colonnes.find("Tooltip")
	if i_nom < 0 or i_aide < 0:
		return sortie
	for i in range(1, lignes.size()):
		var champs := lignes[i].split("\t")
		var dernier := maxi(i_nom, i_aide)
		if champs.size() <= dernier:
			continue
		if str(champs[i_aide]).to_lower().contains("item"):
			sortie[str(champs[i_nom]).to_lower()] = true
	return sortie


## ==============================================================================
## 1. TOUTES LES FICHES SE CHARGENT, ET LEURS NOMBRES ONT UN SENS
## ==============================================================================

func test_les_pouvoirs_du_classeur_se_chargent() -> void:
	_debut("Les pouvoirs du classeur se chargent")

	var fiches := _les_fiches()
	_verifier(not fiches.is_empty(), "le dossier des pouvoirs du classeur n'est pas vide")
	var identifiants := {}
	for entree: Dictionary in fiches:
		var f := str(entree["fichier"])
		var c: FicheCapacite = entree["pouvoir"]
		_verifier(c != null, "« %s » se charge comme FicheCapacite" % f)
		if c == null:
			continue
		_verifier(c.id.strip_edges() == f.get_basename(), "« %s » porte son identifiant (%s)" % [f, c.id])
		_verifier(not identifiants.has(c.id), "l'identifiant « %s » est unique" % c.id)
		identifiants[c.id] = true
		_verifier(c.range_squares >= 0, "« %s » : une portée n'est jamais négative (%d)" % [c.id, c.range_squares])
		_verifier(c.taille_de_zone >= 0, "« %s » : une taille de zone n'est jamais négative (%d)" % [c.id, c.taille_de_zone])
	print("  %d pouvoir(s)" % fiches.size())
	_fin("Les pouvoirs du classeur se chargent")


## ==============================================================================
## 2. UNE FORME SANS TAILLE N'EST RIEN
## ==============================================================================

func test_une_forme_de_zone_a_toujours_une_taille() -> void:
	_debut("Une forme de zone a toujours une taille")

	var fautives: Array[String] = []
	for entree: Dictionary in _les_fiches():
		var c: FicheCapacite = entree["pouvoir"]
		if c == null:
			continue
		if c.forme_de_zone != GameConstants.FormeDeZone.SINGLE and c.taille_de_zone < 1:
			fautives.append("%s (%s 0)" % [c.id, GameConstants.FormeDeZone.keys()[int(c.forme_de_zone)]])
	_verifier(fautives.is_empty(), "toute forme de zone annonce son côté : %s" % ", ".join(fautives))
	_fin("Une forme de zone a toujours une taille")


## ==============================================================================
## 3. UN SOUTIEN NE GARDE PAS LA CIBLE PAR DÉFAUT
## ==============================================================================

func test_un_soutien_vise_son_camp_sur_le_plateau() -> void:
	_debut("Un soutien vise son camp sur le plateau")

	var fautifs: Array[String] = []
	var soutiens := 0
	var objets := _les_pouvoirs_d_objets()
	var ecartes := 0
	for entree: Dictionary in _les_fiches():
		var c: FicheCapacite = entree["pouvoir"]
		if c == null:
			continue
		var pour_un_allie := c.cible in [
			GameConstants.Target.ALLY, GameConstants.Target.ALL_ALLY, GameConstants.Target.SELF]
		if not pour_un_allie:
			continue
		if objets.has(c.id):
			ecartes += 1        # un pouvoir d'objet n'a pas à être réglé pour le plateau
			continue
		soutiens += 1
		# ⚠️ On ne juge que les fiches qui PARLENT du plateau : celles qui n'ont jamais été réglées
		# gardent le défaut, et c'est justement ce que ce test attrape.
		if c.cible_plateau == GameConstants.Target.ENEMY:
			fautifs.append("%s (cible %s)" % [c.id, GameConstants.Target.keys()[int(c.cible)]])
	_verifier(soutiens > 0, "le dossier porte des pouvoirs de soutien")
	_verifier(fautifs.is_empty(), "un soutien ne vise pas son propre camp par défaut : %s" % ", ".join(fautifs))
	print("  %d pouvoir(s) de soutien, %d pouvoir(s) d'objet écarté(s)" % [soutiens, ecartes])
	_fin("Un soutien vise son camp sur le plateau")
