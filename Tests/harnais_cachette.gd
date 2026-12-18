extends Node

## ⭐⭐⭐ HARNAIS DE LA CACHETTE (8 déc. 2026) — pour VOIR « Se cacher » marcher, tout de suite.
##
## ⚠️ POURQUOI CE FICHIER EXISTE : le banc d'essai (`Scenes/Debug/combat_debug.tscn`) est un écran de
## PRÉPARATION, et les items de ses menus vivent dans des POPUPS — qu'aucun outil ne peut viser par
## leur texte. Ce harnais court-circuite la préparation : il monte le combat LUI-MÊME, avec un voleur
## et deux monstres, donc l'écran de combat s'ouvre immédiatement.
##
## ⚠️⚠️ « SE CACHER » N'EST PLUS UN BOUTON DE LA COLONNE (18 déc. 2026, demande de l'auteur) : l'action a
## déménagé dans le menu « Compétences & Aptitudes », et c'est CE bouton-là qu'on clique — il porte son mot, donc
## un outil le vise par son texte comme avant. Le geste est donc le même, un cran plus bas.
##
## Ce qu'on vient y vérifier : le clic commande l'ordre, le jet se joue à la RÉSOLUTION, le journal
## l'écrit, et une attaque ensuite DÉCOUVRE le personnage (voir Discretion et combat.gd).
##
## ⚠️ RIEN N'EST SAUVEGARDÉ : les trois chemins d'écriture sont détournés avant tout le reste, et le
## combat est initialisé directement (`initialiser_combat`), jamais par `GameState.lancer_combat`.

const FICHE_DE_ESSAI := "res://Resources/Characters/Roster_d20/thief1.tres"


func _ready() -> void:
	# 1. Les écritures sont détournées : cet essai ne doit jamais toucher la partie de l'auteur.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"

	# 2. L'équipe et la rencontre, comme la partie les prépare (voir combat_debug.preparer_l_essai).
	var voleur := _le_voleur()
	# ⭐⭐⭐ LE TÉMOIN : un second héros, VISIBLE. C'est lui que les gobelins doivent choisir — jamais
	# Thief1 tant qu'il est caché (règle de l'auteur : « il est IGNORÉ dans le choix des cibles de
	# l'IA »). Sans ce témoin, l'essai ne prouverait qu'une chose : que l'IA attend quand il n'y a
	# personne à voir.
	var temoin := _le_temoin()
	var monstres := _deux_monstres()
	var equipe := GameState.creer_equipe("Essai de la cachette")
	for fiche in [voleur, temoin]:
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	GameState.rencontre_en_cours = monstres

	# 3. Le combat, monté ici même. `attaque_surprise_enabled = false` : on veut la phase de
	#    planification tout de suite, pas une embuscade.
	var combat: Node = load(GameConstants.BATTLE_SCREEN).instantiate()
	add_child(combat)
	combat.initialiser_combat([voleur, temoin] as Array[FicheEntite], monstres, false)
	print("[HARNAIS] Cachez Thief1, puis laissez les gobelins jouer : ils doivent frapper %s." % temoin.nom)


## Le voleur du roster (il a une classe, donc des statistiques vraies) — et à défaut, un personnage
## fabriqué, pour que le harnais ne dépende d'aucun fichier de données.
func _le_voleur() -> FicheEntite:
	var fiche: FicheEntite = load(FICHE_DE_ESSAI) if ResourceLoader.exists(FICHE_DE_ESSAI) else null
	if fiche == null:
		fiche = FicheEntite.new()
		fiche.nom = "Voleur"
	fiche.pv_max = maxi(fiche.pv_max, 30)
	fiche.pv_actuels = fiche.pv_max
	fiche.attaque_sournoise = "5"
	# ⭐⭐⭐ SON APTITUDE (18 déc. 2026) : « se cacher » ne se donne plus à tout le monde — c'est une aptitude du
	# CATALOGUE, que la CLASSE accorde (le Voleur, au niveau 1). ⚠️ Une fiche de roster écrite AVANT ce rattachement
	# ne la porte pas dans son grimoire : on la lui apprend ici, exactement comme le fait la naissance
	# (voir FicheEntite, « LES CAPACITÉS DU NIVEAU 1 »). Et si le catalogue ne la connaît pas, on le DIT : un menu
	# vide sans explication ferait croire que le harnais est cassé.
	if fiche.apprendre_capacite("se_cacher") == null:
		print("[HARNAIS] ⚠️ l'aptitude « se_cacher » est introuvable au catalogue : le menu ne la proposera pas.")
	return fiche


## Le TÉMOIN : un héros ordinaire, visible, qui sert de cible aux gobelins pendant que Thief1 est
## dans l'ombre. Il vient du roster quand il existe, sinon il est fabriqué.
func _le_temoin() -> FicheEntite:
	var fiche: FicheEntite = load("res://Resources/Characters/Roster_d20/fighter1.tres") \
		if ResourceLoader.exists("res://Resources/Characters/Roster_d20/fighter1.tres") else null
	if fiche == null:
		fiche = FicheEntite.new()
		fiche.nom = "Témoin"
	fiche.pv_max = maxi(fiche.pv_max, 30)
	fiche.pv_actuels = fiche.pv_max
	return fiche


## Deux monstres de rencontre, fabriqués sur place : le combat n'a besoin que d'une fiche vivante,
## d'une distance et d'une quantité.
func _deux_monstres() -> Array[Dictionary]:
	var rencontre: Array[Dictionary] = []
	for i in range(2):
		var monstre := FicheEntite.new()
		monstre.nom = "Gobelin %d" % (i + 1)
		monstre.pv_max = 12
		monstre.pv_actuels = 12
		monstre.classe_armure = 12
		monstre.sagesse = 1
		monstre.dexterite = 12
		# ⚠️ LA DISTANCE EST BORNÉE : `GroupeEnnemis.get_texte_distance` n'a que quatre libellés (0 à 3),
		# et une distance de 4 y levait une erreur hors bornes. On reste dans 1..3.
		rencontre.append({ "fiche": monstre, "quantite": 1, "distance": 1 + i })
	return rencontre
