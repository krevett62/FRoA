extends Node
## CANARI TEMPORAIRE — il doit ÉCHOUER.
##
## Il vérifie que le lanceur de tests exécute bien le corps d'une fonction de test qui contient un
## `await` : si ce fichier est rapporté comme VERT, mes tests d'IA spécifiques passeraient sans
## s'exécuter, et il faut les écrire sans `await`. À supprimer dès la réponse obtenue.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"

func test_le_corps_asynchrone_s_execute_bien() -> void:
	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	var bete := FicheEntite.new()
	bete.nom = "Bête"
	var resultat: bool = await IaSpecifiques.a_joue(combat, bete)
	print("  canari : a_joue a rendu %s (faux est normal, le test doit échouer juste après)" % resultat)
	assert(resultat == true, "CANARI : ce test DOIT échouer — sinon le corps async ne s'exécute pas")
	combat.free()
