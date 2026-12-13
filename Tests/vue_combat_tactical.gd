extends Control

## ⭐⭐⭐ VOIR LE COMBAT TACTIQUE SANS AVOIR À JOUER UN COMBAT (13 déc. 2026).
##
## Un harnais, comme ceux du reste du projet : il fabrique une partie — une troupe, un lieu qui déclare son
## terrain, une rencontre — installe tout cela dans `GameState`, et pose l'écran par-dessus. C'est la seule
## façon de regarder une scène qui attend des clics sans traverser un donjon.
##
## ⚠️ IL NE RECOPIE AUCUNE DONNÉE DE L'AUTEUR : il prend des portraits et des monstres DANS LEURS DOSSIERS,
## les premiers venus, dans un ordre fixe. L'auteur réorganise son bestiaire tant qu'il veut, ce harnais
## continue de montrer quelque chose.
## ⚠️ RIEN N'EST SAUVEGARDÉ : tout ce qu'il écrit dans `GameState` vit le temps du processus.

const DOSSIER_MONSTRES: String = "res://Resources/Monsters/d20_custom"
const DOSSIER_PORTRAITS: String = "res://Assets/Portraits/PSIV"
## Le terrain d'exemple déposé avec le chantier (voir Resources/TerrainsCombat) : il montre la chaîne
## complète — le LIEU déclare un terrain, le terrain donne sa grille.
const TERRAIN_DE_L_ESSAI: String = "salle_aux_piliers"
const COMBAT_TACTICAL: String = "res://Scenes/Battle/Tactical/combat_tactical.tscn"

## Ce qu'on met sur le plateau : de quoi voir les trois bandes de déploiement (CLOSE, MEDIUM, LONG).
const PORTRAITS_DE_LA_TROUPE: int = 4
const GROUPES_DE_LA_RENCONTRE: int = 3
const PAR_GROUPE: int = 2

## ⭐ La graine de l'essai : les dés de l'initiative et des attaques sont de VRAIS jets (c'est le jeu), et
## sans graine deux essais ne montreraient pas la même chose. Avec elle, une capture se refait à l'identique
## et l'on peut cliquer au bon moment.
const GRAINE_DE_L_ESSAI: int = 20261213


func _ready() -> void:
	seed(GRAINE_DE_L_ESSAI)
	_preparer_la_partie()
	var ecran := (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	add_child(ecran)


func _preparer_la_partie() -> void:
	var equipe := PartyData.new()
	equipe.nom_equipe = "L'essai du plateau"
	equipe.membres = _une_troupe()
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_tactique"
	etage.nom_affiche = "L'essai du plateau"
	etage.terrain_combat = TERRAIN_DE_L_ESSAI
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	GameState.rencontre_en_cours = _une_rencontre()


func _une_troupe() -> Array[FicheEntite]:
	var membres: Array[FicheEntite] = []
	var portraits := FileUtils.get_files_in_dir(DOSSIER_PORTRAITS, ["png"])
	for i in range(mini(PORTRAITS_DE_LA_TROUPE, portraits.size())):
		var heros := FicheEntite.new()
		heros.nom = "Héros %s" % char(65 + i)
		heros.icon = load(portraits[i])
		# Des PV de départ lisibles : le harnais n'a pas de classe ni de niveau à lire, et il ne teste rien.
		heros.pv_max = 24
		heros.pv_actuels = 24
		membres.append(heros)
	return membres


## ⭐ LES TROIS BANDES : un groupe au contact (CLOSE), un au milieu (MEDIUM), un au loin (LONG) — c'est ainsi
## qu'on voit si le déploiement fait bien ce que l'auteur a demandé.
func _une_rencontre() -> Array[Dictionary]:
	var chemins := FileUtils.get_files_in_dir(DOSSIER_MONSTRES, ["tres"])
	var distances: Array[int] = [
		GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM, GameConstants.Distance.LONG
	]
	var rencontres: Array[Dictionary] = []
	for i in range(mini(GROUPES_DE_LA_RENCONTRE, chemins.size())):
		var monstre = load(chemins[i])
		if monstre is FicheEntite:
			rencontres.append({ "fiche": monstre, "quantite": PAR_GROUPE, "distance": distances[i] })
	return rencontres
