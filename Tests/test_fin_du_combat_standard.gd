extends Node

## ⭐⭐⭐ LE FILET QUI MANQUAIT À L'ÉCRAN STANDARD (14 déc. 2026).
##
## `combat.gd` termine ses combats depuis toujours, mais AUCUN essai ne regardait ce qu'il écrit au joueur :
## on savait qu'il n'explosait pas, jamais ce qu'il annonçait. C'est gênant en soi, et bloquant pour la suite :
## son calcul des gains (expérience, butin du lieu, dépouilles, or) doit déménager dans FinDeCombat, la même
## règle qui sert déjà l'écran tactique — et déplacer des lignes de texte visible sans filet serait un
## refactoring à l'aveugle.
##
## Ces essais sont donc écrits AVANT le déplacement : ils décrivent ce que l'écran dit aujourd'hui, et ils
## devront dire la même chose après. C'est tout leur intérêt.
##
## ⚠️ L'écran est monté NU, comme le fait test_la_defaite_renvoie_a_l_arene : (load(...) as GDScript).new(),
## sans arbre de scène. La fin d'un combat ne construit que des nœuds d'interface, ce qui marche très bien sur
## un nœud orphelin. Rien n'est sauvé.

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


func _un_ennemi(nom: String, xp: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.xp_donnee = xp
	return fiche


func _un_heros(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	return fiche


## Un écran de combat monté nu, avec un groupe d'adversaires déjà posé dedans.
## ⚠️⚠️ LE GROUPE FABRIQUE SES CRÉATURES EN DUPLIQUANT LE MODÈLE (voir GroupeEnnemis._init) : ce sont des
## COPIES, et c'est bien leur expérience que l'écran additionne. L'attendu d'un essai se lit donc sur le
## groupe, jamais sur le modèle qu'on lui a donné — deux créatures valent le double d'une.
func _un_ecran_avec(modele: FicheEntite, quantite: int) -> Node:
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	ecran.groupes_ennemis.append(
		GroupeEnnemis.new(0, modele, quantite, GameConstants.Distance.CLOSE)
	)
	return ecran


## L'expérience totale que vaut ce qui est RÉELLEMENT sur le terrain : la seule source d'attendu acceptable,
## puisque les créatures sont des copies.
func _xp_du_terrain(ecran: Node) -> int:
	var total := 0
	for groupe in ecran.groupes_ennemis:
		for membre in groupe.membres:
			total += membre.xp_donnee
	return total


## Tous les textes d'un panneau, mis bout à bout : c'est ce que le joueur lit.
func _les_textes(panneau: Node) -> String:
	var textes := ""
	for noeud in panneau.find_children("*", "Label", true, false):
		textes += (noeud as Label).text + "\n"
	return textes


## ==============================================================================
## 1. CE QUE L'ÉCRAN DIT APRÈS UNE VICTOIRE
## ==============================================================================

func test_une_victoire_annonce_l_experience_gagnee() -> void:
	_debut("Après une victoire, l'écran standard annonce l'expérience gagnée")

	var table_d_avant: Resource = GameState.table_donjon_active
	var drapeau_d_avant: bool = GameState.dernier_combat_gagne
	GameState.table_donjon_active = null

	var ecran := _un_ecran_avec(_un_ennemi("Gobelin", 10), 2)
	# ⚠️⚠️ DEUX SURVIVANTS, ET C'EST ESSENTIEL : avec un seul, « diviser par le nombre de survivants » et
	# « ne pas diviser du tout » donnent le MÊME chiffre — une mutation qui oublie la division ne ferait donc
	# pas rougir cet essai, et il ne prouverait rien. C'est la première version de cet essai qui était aveugle.
	var survivants: Array[FicheEntite] = [_un_heros("Alys"), _un_heros("Bran")]
	# ⚠️ L'ATTENDU EST DÉDUIT DU TERRAIN, jamais recopié : le total de ce que valent ces créatures, divisé
	# entre les survivants. Le jour où la formule change, cet essai suit tout seul.
	var attendu := maxi(1, floori(float(_xp_du_terrain(ecran)) / survivants.size()))

	ecran._afficher_ecran_fin_combat(true, survivants)

	var panneau := ecran.get_child(ecran.get_child_count() - 1) as Control
	_verifier(panneau != null, "L'écran a monté son panneau de fin")
	var textes := _les_textes(panneau)
	_verifier(textes.contains("VICTOIRE"), "…qui annonce la victoire")
	_verifier(textes.contains("Expérience gagnée"), "…et parle de l'expérience gagnée")
	# ⚠️ L'ÉCRAN RESPIRE APRÈS L'EXPÉRIENCE : une ligne vide, et elle seule. C'est de la mise en page, donc
	# c'est l'écran qui la pose (le rapport, lui, ne connaît que ses phrases) — mais elle fait partie de ce que
	# le joueur voit, et un déplacement de calcul n'a pas le droit de l'emporter avec lui.
	_verifier(textes.contains("chacun\n\n"), "…et garde sa ligne vide après l'expérience")
	_verifier(
		textes.contains(str(attendu)),
		"…avec le chiffre que valent les adversaires (%d) — texte lu : %s" % [
			attendu, textes.strip_edges().replace("\n", " | ")
		]
	)

	ecran.free()
	GameState.table_donjon_active = table_d_avant
	GameState.dernier_combat_gagne = drapeau_d_avant
	_fin("Après une victoire, l'écran standard annonce l'expérience gagnée")


## ==============================================================================
## 2. LA VICTOIRE OUVRE LE BUTIN DU LIEU
## ==============================================================================

func test_une_victoire_ouvre_le_butin_du_lieu() -> void:
	_debut("Une victoire ouvre le butin du lieu")

	var table_d_avant: Resource = GameState.table_donjon_active
	var drapeau_d_avant: bool = GameState.dernier_combat_gagne
	GameState.table_donjon_active = null
	GameState.dernier_combat_gagne = false

	var ecran := _un_ecran_avec(_un_ennemi("Gobelin", 10), 1)
	ecran._afficher_ecran_fin_combat(true, [_un_heros("Alys")] as Array[FicheEntite])

	_verifier(GameState.dernier_combat_gagne, "Le drapeau du butin est levé par la victoire")

	ecran.free()
	GameState.table_donjon_active = table_d_avant
	GameState.dernier_combat_gagne = drapeau_d_avant
	_fin("Une victoire ouvre le butin du lieu")
