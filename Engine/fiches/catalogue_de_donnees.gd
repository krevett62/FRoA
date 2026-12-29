class_name CatalogueDeDonnees
extends RefCounted

## Les familles de données du jeu, et où elles vivent.
##
## Ce fichier ne dit qu'une chose : quelle CLASSE porte quelle FAMILLE, dans quels DOSSIERS, et avec quel SCRIPT
## on en fabrique une neuve. L'écran (`Scenes/Editor/editeur_de_donnees.gd`) ne connaît aucun nom de dossier : il
## lit cette table, et le formulaire est fabriqué à partir de la classe elle-même (`get_property_list()`), donc un
## champ ajouté à une fiche apparaît dans l'éditeur sans toucher une ligne de l'éditeur.
##
## Les dossiers se lisent sur les constantes qui existent déjà (`CatalogueObjets.DOSSIER`,
## `Statuts.DOSSIER_STATUTS`, `DefinitionsSites.DOSSIER_SITES`…) plutôt que d'être recopiés : si l'un bouge,
## l'éditeur suit. Deux familles n'ont pas de constante utilisable ici — `res://Resources/Spells` n'en a aucune, et
## `GameState.DOSSIER_CHARACTERS` appartient à un autoload (sans `class_name`) : leur chemin est écrit ici, et
## c'est le seul endroit du projet qui le porte.
##
## Plusieurs familles peuvent partager une classe (`FicheCapacite` : sorts, pouvoirs ET dons ; `FicheEntite` :
## monstres ET roster) : on range ce qu'on CHERCHE, pas ce que c'est. Le choix d'une référence dans un champ
## propose tous les dossiers de la classe (voir `dossiers_pour`).
##
## `script` sert à fabriquer une fiche neuve (`script.new()`) et à vérifier cette table. Le fichier d'un script
## peut porter un nom différent de sa classe (`DonjonEtage` vit dans `fiche_niveau.gd`) : c'est le NOM GLOBAL qui
## compte, jamais le nom du fichier.

## Les familles, DANS L'ORDRE OÙ ELLES S'AFFICHENT : le contenu de jeu (objets, créatures, sorts, lieux)
## d'abord, la mécanique ensuite, la configuration à la fin.
static func familles() -> Array[Dictionary]:
	return [
		{
			"nom": "Objets",
			"classe": "FicheItem",
			"script": "res://Engine/fiches/fiche_item.gd",
			"dossiers": [CatalogueObjets.DOSSIER],
		},
		{
			"nom": Traduction.texte("Créatures (monstres)"),
			"classe": "FicheEntite",
			"script": "res://Engine/fiches/fiche_entite.gd",
			"dossiers": [IaSpecifiques.DOSSIER_DES_MONSTRES],
		},
		{
			"nom": Traduction.texte("Personnages (roster)"),
			"classe": "FicheEntite",
			"script": "res://Engine/fiches/fiche_entite.gd",
			"dossiers": ["res://Resources/Characters"],
		},
		{
			"nom": "Sorts",
			"classe": "FicheCapacite",
			"script": "res://Engine/fiches/fiche_capacite.gd",
			"dossiers": ["res://Resources/Spells"],
		},
		{
			"nom": "Pouvoirs",
			"classe": "FicheCapacite",
			"script": "res://Engine/fiches/fiche_capacite.gd",
			"dossiers": ["res://Resources/Powers"],
		},
		{
			"nom": Traduction.texte("Dons (signes de chance)"),
			"classe": "FicheCapacite",
			"script": "res://Engine/fiches/fiche_capacite.gd",
			"dossiers": [GameConstants.DOSSIER_SIGNES_DE_CHANCE],
		},
		{
			"nom": Traduction.texte("États (statuts)"),
			"classe": "Statut",
			"script": "res://Engine/fiches/statut.gd",
			"dossiers": [Statuts.DOSSIER_STATUTS],
		},
		{
			"nom": Traduction.texte("Lieux (sites)"),
			"classe": "FicheSite",
			"script": "res://Engine/fiches/fiche_site.gd",
			"dossiers": [DefinitionsSites.DOSSIER_SITES],
		},
		{
			"nom": Traduction.texte("Régions"),
			"classe": "FicheRegion",
			"script": "res://Engine/fiches/fiche_region.gd",
			"dossiers": [DefinitionsRegions.DOSSIER_REGIONS],
		},
		{
			"nom": "Boutiques",
			"classe": "FicheBoutique",
			"script": "res://Engine/fiches/fiche_boutique.gd",
			"dossiers": ["res://Resources/Shops"],
		},
		{
			"nom": "Affixes",
			"classe": "FicheAffixe",
			"script": "res://Engine/fiches/fiche_affixe.gd",
			"dossiers": [Affixes.DOSSIER_AFFIXES],
		},
		{
			"nom": Traduction.texte("Trésors"),
			"classe": "FicheTresor",
			"script": "res://Engine/fiches/fiche_tresor.gd",
			"dossiers": ["res://Resources/Treasures"],
		},
		{
			"nom": Traduction.texte("Événements de voyage"),
			"classe": "EvenementVoyage",
			"script": "res://Engine/region/evenement_voyage.gd",
			"dossiers": ["res://Resources/EvenementsVoyage"],
		},
		{
			"nom": Traduction.texte("Quêtes"),
			"classe": "FicheQuete",
			"script": "res://Engine/quetes/fiche_quete.gd",
			"dossiers": [Quetes.DOSSIER],
		},
		{
			"nom": Traduction.texte("Missions (cartes stratégiques)"),
			"classe": "FicheMission",
			"script": "res://Engine/tactique/fiche_mission.gd",
			"dossiers": ["res://Resources/Missions"],
		},
		{
			"nom": "Classes",
			"classe": "DefinitionClasse",
			"script": "res://Engine/fiches/definition_classe.gd",
			"dossiers": [DefinitionsPersonnage.DOSSIER_CLASSES],
		},
		{
			"nom": "Races",
			"classe": "DefinitionRace",
			"script": "res://Engine/fiches/definition_race.gd",
			"dossiers": [DefinitionsPersonnage.DOSSIER_RACES],
		},
		{
			"nom": Traduction.texte("Étages de donjon"),
			"classe": "DonjonEtage",
			"script": "res://Engine/fiches/fiche_niveau.gd",
			"dossiers": ["res://Resources/Levels"],
		},
		# Les placeables : le mobilier qu'un étage de donjon pose sur ses cases — lus par
		# CaseDonjon.get_placeable, et peints dans map_creator.tscn (table de placeables). Le dossier est
		# celui où l'éditeur de cartes les écrit.
		{
			"nom": Traduction.texte("Placeables (mobilier de donjon)"),
			"classe": "FichePlaceable",
			"script": "res://Engine/fiches/fiche_placeable.gd",
			"dossiers": ["res://Resources/Placeables"],
		},
		# Les matériaux de face : ce que chaque code d'un étage MONTRE (mur tuilé, panneau, surcouche, lueur),
		# lus par DonjonEtage.texture_de_case. C'est l'éditeur de cartes qui les écrit.
		{
			"nom": Traduction.texte("Matériaux (images des codes de donjon)"),
			"classe": "Materiau",
			"script": "res://Engine/fiches/materiau.gd",
			"dossiers": [Materiau.DOSSIER_MATERIAUX],
		},
		{
			"nom": Traduction.texte("Tables de rencontres"),
			"classe": "FicheRencontre",
			"script": "res://Engine/fiches/fiche_rencontre.gd",
			"dossiers": ["res://Resources/Encounters"],
		},
		{
			"nom": Traduction.texte("Effets (briques d'un pouvoir)"),
			"classe": "EffetCapacite",
			"script": "res://Engine/fiches/effet_capacite.gd",
			"dossiers": ["res://Resources/Effects"],
		},
		{
			"nom": Traduction.texte("Types de terrain"),
			"classe": "FicheTypeDeTerrain",
			"script": "res://Engine/tactique/fiche_type_de_terrain.gd",
			"dossiers": [TypesDeTerrain.DOSSIER_TYPES],
		},
		{
			"nom": Traduction.texte("Terrains de combat"),
			"classe": "FicheTerrainCombat",
			"script": "res://Engine/tactique/fiche_terrain_combat.gd",
			"dossiers": [TerrainsDeCombat.DOSSIER_TERRAINS],
		},
		{
			"nom": Traduction.texte("Configuration de partie"),
			"classe": "ConfigurationPartie",
			"script": "res://Engine/jeu/configuration_partie.gd",
			"dossiers": ["res://Resources/Configuration"],
		},
	]


## LA FAMILLE D'UNE CLASSE, la première qui la porte — pour nommer un champ dans une erreur.
static func famille_de_la_classe(classe: String) -> Dictionary:
	for famille in familles():
		if str(famille["classe"]) == classe:
			return famille
	return {}


## TOUS LES DOSSIERS D'UNE CLASSE, familles confondues : c'est ce que propose le choix d'une référence (une
## `FicheCapacite` peut venir des sorts, des pouvoirs ou des dons, et on ne veut pas deviner lequel).
static func dossiers_pour(classe: String) -> Array[String]:
	var dossiers: Array[String] = []
	for famille in familles():
		if str(famille["classe"]) != classe:
			continue
		for dossier in famille["dossiers"]:
			if not dossiers.has(str(dossier)):
				dossiers.append(str(dossier))
	return dossiers


## Le SCRIPT D'UNE CLASSE, pour en fabriquer une neuve (les familles d'une même classe partagent le même script).
static func script_pour(classe: String) -> String:
	var famille := famille_de_la_classe(classe)
	return str(famille.get("script", ""))


## Les deux seules choses qu'on demande à une famille : son NOM (ce qu'on lit) et ses DOSSIERS (où l'on écrit).
## Renommer ou déplacer une ressource n'est PAS proposé : cela casserait les autres ressources.
static func nom(chemin: String) -> String:
	return chemin.get_file().get_basename().capitalize().replace("_", " ")


## Le balayage des dossiers, écrit une fois pour tout le monde (l'écran qui liste et le formulaire qui propose des
## références) : deux copies d'une même marche récursive finiraient par diverger — l'une descendant dans les
## sous-dossiers de règles (« Items/d20_custom »), l'autre l'oubliant.
## On ne CHARGE rien : on ramasse des CHEMINS, ce qui est instantané même sur les 1 400 objets. Une ressource ne
## se charge que le jour où on la regarde.
static func fichiers(dossiers: Array) -> Array[String]:
	var trouves: Array[String] = []
	for dossier in dossiers:
		_ramasser(str(dossier), trouves)
	trouves.sort()
	return trouves


## Les DOSSIERS QUI CONTIENNENT VRAIMENT DES FICHES, sous-dossiers compris : la liste qu'on propose quand on
## fabrique une fiche neuve (les objets vivent dans « Items/SRPG_FE », « Items/d20_custom »…, pas à la racine).
static func dossiers_avec_fichiers(dossiers: Array) -> Array[String]:
	var trouves: Array[String] = []
	for chemin in fichiers(dossiers):
		var dossier := chemin.get_base_dir()
		if not trouves.has(dossier):
			trouves.append(dossier)
	trouves.sort()
	return trouves


static func _ramasser(dossier: String, trouves: Array[String]) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	for fichier in acces.get_files():
		if fichier.ends_with(".tres"):
			trouves.append(dossier.path_join(fichier))
	for sous_dossier in acces.get_directories():
		_ramasser(dossier.path_join(sous_dossier), trouves)
