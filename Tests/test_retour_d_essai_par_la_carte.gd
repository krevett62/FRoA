extends Node
## L'ALLER-RETOUR D'UN ESSAI DE CARTE : ce qu'on règle dans les rangées revient-il après le combat ?
##
## ⭐⭐⭐ POURQUOI CET ESSAI EXISTE (22 déc. 2026). La suite de l'arène (`test_arene_preparee`) éprouve
## l'ATELIER — les fiches préparées à la main — mais elle est AVEUGLE au chemin que l'auteur emprunte tous
## les jours : **une carte choisie** + des rangées réglées + un LANCEMENT + un RETOUR. C'est ce chemin-là qui
## a perdu ses réglages, et aucune suite ne le couvrait : un vert sur l'atelier ne dit rien de lui.
##
## ⚠️⚠️ UN TEST VERT N'EST PAS UNE PREUVE QU'UN CHEMIN MARCHE — celui-ci existe pour que le chemin soit
## REGARDÉ. Il mesure les quatre choses que l'auteur règle et qui doivent revenir :
##   1. la CARTE choisie ;
##   2. la FICHE de la rangée ;
##   3. la QUANTITÉ ;
##   4. le NIVEAU (c'est lui qui voyage dans la fiche préparée, voir combat_debug._rencontre_choisie).
##
## ⚠️ Le retour est simulé comme l'écran le vit : l'arène est LIBÉRÉE (c'est ce qui écrit la mémoire, dans
## `_exit_tree`), puis une arène NEUVE est instanciée — exactement ce que fait un changement de scène.
##
## ⚠️⚠️ ÉCRITURES REDIRIGÉES : un essai d'arène sait enregistrer une partie (c'est le défaut corrigé le
## 22 déc.), donc tout ce qui pourrait écrire part dans un dossier de test.

const CHEMIN_ARENE := "res://Scenes/Debug/combat_debug.tscn"


## LA FICHE TERRAIN d'essai : une fiche du catalogue qui porte une scène peinte, trouvée par sa PRÉSENCE (jamais par
## son nom : l'auteur range et renomme ses fiches comme il veut).
func _une_fiche_avec_scene() -> String:
	for terrain in TerrainsDeCombat.get_tous():
		if terrain != null and terrain.scene_peinte != null and not terrain.resource_path.is_empty():
			return terrain.resource_path
	return ""

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


func _rediriger_les_ecritures() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


## L'arène. `oublier` part de zéro : on entre dans l'écran comme au premier jour.
func _arene(oublier: bool) -> Control:
	if oublier:
		(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	var ecran: Control = (load(CHEMIN_ARENE) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


## Ce que la rangée 0 porte à l'écran, en clair : le chemin choisi et ses trois nombres.
func _rangee(ecran: Control) -> Array:
	if ecran._choix_monstre.is_empty():
		return ["", 0, 0]
	var liste: OptionButton = ecran._choix_monstre[0]
	var chemin := "" if liste.selected <= 0 else str(liste.get_item_metadata(liste.selected))
	return [chemin, int(ecran._quantites[0].value), int(ecran._niveaux_monstre[0].value)]


## ==============================================================================
## L'ALLER-RETOUR
## ==============================================================================

func test_les_rangees_reviennent_apres_un_essai_de_carte() -> void:
	_debut("aller-retour d'un essai de carte")
	_rediriger_les_ecritures()
	GameState.equipe_active = null

	# ---------- 1. ON RÈGLE, COMME L'AUTEUR ----------
	# ⚠️⚠️ LA FICHE TERRAIN SE CHOISIT PAR LE WIDGET, PAS PAR `_poser_le_terrain` : c'est CE chemin qui perdait les
	# rangées. La porte silencieuse, elle, n'a jamais échoué — et une suite qui la prend reste donc aveugle. Ici,
	# la reprise rebâtit l'écran, ce qui touche les sélecteurs et ÉCRIT la mémoire : c'est ce croisement-là qui
	# vidait les choix (voir combat_debug._reprise_a_faire).
	var chemin_terrain := _une_fiche_avec_scene()
	_verifier(not chemin_terrain.is_empty(),
		"le catalogue des terrains doit offrir au moins une fiche à scène peinte")
	var avant: Control = _arene(true)
	var indice := -1
	for i in range(avant._choix_terrain.item_count):
		if str(avant._choix_terrain.get_item_metadata(i)) == chemin_terrain:
			indice = i
	_verifier(indice >= 0, "la fiche terrain %s devrait être dans la liste du sélecteur" % chemin_terrain)
	avant._choix_terrain.selected = indice
	avant.call("_sur_terrain_change", indice)
	avant._terrain_a_preter = true
	avant.call("_preter_le_terrain")
	_verifier(not avant._terrain_choisi.is_empty(), "la fiche terrain aurait dû se poser dans le sélecteur")
	if avant._choix_joueur[0].item_count > 1:
		avant._choix_joueur[0].selected = 1
	if avant._choix_monstre[0].item_count > 1:
		avant._choix_monstre[0].selected = 1
	avant._quantites[0].value = 3
	avant._niveaux_monstre[0].value = 7
	var regle: Array = _rangee(avant)
	# ⚠️ Capturé AVANT la libération : interroger un nœud libéré est une référence morte.
	var rangees: int = avant._choix_monstre.size()
	_verifier(not str(regle[0]).is_empty(), "une fiche d'ennemi aurait dû être choisie")

	# ---------- 2. ON LANCE (c'est ce qui met la partie de côté et arme le retour) ----------
	var parti: bool = avant.call("preparer_l_essai")
	_verifier(parti, "l'essai aurait dû partir : un héros et une carte sont choisis")
	# ⭐⭐⭐ LA VÉRIFICATION QUI MANQUAIT, ET QUI VAUDRAIT À ELLE SEULE LE BUG DU 22 DÉC. : au moment du
	# lancement, la mémoire doit DÉJÀ porter ce que l'écran montre. Elle portait `["", "", ""]` — et le
	# retour n'avait alors plus rien à reposer, quelle que soit la qualité du reste.
	var script := load("res://Scenes/Debug/combat_debug.gd") as GDScript
	var memorise_au_lancement: Array = (script._memoire as Dictionary).get("monstres", [])
	_verifier(not memorise_au_lancement.is_empty() and not str(memorise_au_lancement[0]).is_empty(),
		"au lancement, la mémoire doit déjà porter la fiche de la rangée 0 (elle disait \"\")")
	_egal(GameState.slot_actuel, GameState.SLOT_AUCUN,
		"un essai met la partie de côté : plus aucun slot à écrire")

	# ---------- 3. LE DÉPART (l'arène est libérée : c'est là que la mémoire s'écrit) ----------
	avant.free()
	var memoire: Dictionary = (load("res://Scenes/Debug/combat_debug.gd") as GDScript)._memoire
	_verifier(not memoire.is_empty(), "la mémoire de l'arène aurait dû être écrite au départ")
	var memorise: Array = memoire.get("monstres", [])
	_egal(memorise.size(), rangees, "la mémoire doit retenir une fiche par rangée")

	# ---------- 4. LE RETOUR (une arène neuve, sans oublier les choix : c'est tout le sujet) ----------
	var apres: Control = _arene(false)
	_egal(apres._terrain_choisi, chemin_terrain, "la FICHE TERRAIN choisie doit revenir")
	var retrouve: Array = _rangee(apres)
	_egal(str(retrouve[0]), str(regle[0]), "la FICHE de la rangée 0 doit revenir")
	_egal(int(retrouve[1]), 3, "la QUANTITÉ de la rangée 0 doit revenir")
	_egal(int(retrouve[2]), 7, "le NIVEAU de la rangée 0 doit revenir")

	# ⚠️ Et la rangée doit porter la fiche de la CARTE, pas un vestige d'ailleurs : c'est la règle de
	# l'auteur (la carte est la base, les rangées la surchargent) — on la vérifie par le chemin mémorisé.
	_verifier(str(memorise[0]) == str(retrouve[0]),
		"la fiche revenue doit être celle que la mémoire portait (%s / %s)" % [memorise[0], retrouve[0]])

	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	apres.free()
	_fin("aller-retour d'un essai de carte")
