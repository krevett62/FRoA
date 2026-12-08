extends Node

## LE FOND D'UN COMBAT : trois sources, dans l'ordre.
##
## 1. la capture faite par la scène d'où l'on vient (le couloir du donjon, la carte du monde) ;
## 2. les fonds déclarés par le niveau en cours (FicheNiveau.battle_backgrounds) ;
## 3. la réserve générale de Scenes/Battle.
##
## Le choix vit dans `Combat.choisir_fond()` : les tests l'appellent directement, sans lancer
## la scène de combat.

const CombatScene := preload("res://Scenes/Battle/combat.gd")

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


## Un état neutre : on ne doit pas laisser de fond traîner derrière soi
func _nettoyer() -> void:
	GameState.fond_combat_texture = null
	GameState.fonds_combat_niveau = []


func _image(couleur: Color) -> ImageTexture:
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(couleur)
	return ImageTexture.create_from_image(image)


## ==============================================================================
## 1. LA CAPTURE GAGNE TOUJOURS
## ==============================================================================

func test_la_capture_gagne() -> void:
	_debut("Le décor capturé passe avant tout")

	_nettoyer()
	var capture := _image(Color.RED)
	var fonds_niveau: Array[Texture2D] = [_image(Color.BLUE)]
	GameState.fond_combat_texture = capture
	GameState.fonds_combat_niveau = fonds_niveau

	_egal(CombatScene.choisir_fond(), capture, "C'est la capture du couloir (ou de la carte) qui sert")

	# Sans capture, c'est le niveau qui parle
	GameState.fond_combat_texture = null
	var choisi := CombatScene.choisir_fond()
	_verifier(
		choisi == fonds_niveau[0],
		"La capture retirée, on retombe sur le fond du niveau"
	)

	_nettoyer()
	_fin("Le décor capturé passe avant tout")


## ==============================================================================
## 2. LES FONDS DU NIVEAU
## ==============================================================================

func test_les_fonds_du_niveau() -> void:
	_debut("Un niveau peut imposer ses fonds de combat")

	_nettoyer()
	var premier := _image(Color.GREEN)
	var second := _image(Color.YELLOW)
	var fonds_niveau: Array[Texture2D] = [premier, second]
	GameState.fonds_combat_niveau = fonds_niveau

	var vus := {}
	for i in range(40):
		var choisi := CombatScene.choisir_fond()
		_verifier(
			choisi == premier or choisi == second,
			"Le fond vient bien de la liste du niveau"
		)
		vus[choisi] = true
	_verifier(vus.size() >= 1, "Le tirage rend un des fonds du niveau (%d distincts vus)" % vus.size())

	_nettoyer()
	_fin("Un niveau peut imposer ses fonds de combat")


## ==============================================================================
## 3. LA RÉSERVE GÉNÉRALE (ET LE NETTOYAGE)
## ==============================================================================

func test_la_reserve_generale() -> void:
	_debut("Sans capture ni fond de niveau, la réserve générale prend le relais")

	_nettoyer()
	_verifier(not CombatScene.BACKGROUNDS.is_empty(), "La réserve de Scenes/Battle n'est pas vide")

	var choisi := CombatScene.choisir_fond()
	_verifier(choisi is Texture2D, "Un fond de la réserve est chargé")
	_verifier(
		GameState.fond_combat_texture != choisi,
		"…et ce n'est pas une capture, puisqu'il n'y en a pas"
	)

	# Les fonds sont ceux du dossier Battle/ : aucun chemin ne doit être cassé
	for chemin in CombatScene.BACKGROUNDS:
		var texte: String = chemin
		_verifier(ResourceLoader.exists(texte), "Le fond %s existe" % texte)

	# Reinitialiser_partie() doit remettre les deux à zéro : pas de fuite d'un combat à l'autre
	GameState.fonds_combat_niveau = [_image(Color.BLACK)]
	GameState.reinitialiser_partie()
	_egal(GameState.fond_combat_texture, null, "La partie neuve n'a plus de capture")
	_egal(GameState.fonds_combat_niveau.size(), 0, "…ni de fonds de niveau")

	_fin("Sans capture ni fond de niveau, la réserve générale prend le relais")
