class_name Competences
extends RefCounted

## LE CATALOGUE DES COMPÉTENCES — lu dans le dossier déclaré par la partie
## (`ConfigurationPartie.dossier_competences`, vide = `Resources/Competences/<système>`).
##
## Une partie lit un seul dossier à la fois. Les fiches portent leur `systeme` : les menus d'une classe,
## d'une race ou d'un monstre proposent les compétences de LEUR système, et les écrans de la partie celles
## du système joué. Un dossier nommé mais vide donne un catalogue vide ; un champ vide retombe sur le
## dossier du système de la configuration active.

const DOSSIER: String = "res://Resources/Competences"
const DOSSIER_D20: String = "res://Resources/Competences/d20"
const DOSSIER_D100: String = "res://Resources/Competences/d100"
const DOSSIER_SRPG: String = "res://Resources/Competences/SRPG"
## Le nom de statistique dont la caractéristique porte la compétence : c'est elle que la pénalité d'armure
## suit, et le d20 s'en sert pour le modificateur du test.
const STAT_DE_DEXTERITE: String = "dexterite"
## La caractéristique de repli quand une compétence est inconnue du catalogue du dossier actif.
const CARACTERISTIQUE_PAR_DEFAUT: String = "sagesse"

static var _cache_par_dossier: Dictionary = {}


static func get_dossier_par_defaut(systeme: GameConstants.SystemeRegles) -> String:
	match systeme:
		GameConstants.SystemeRegles.D100:
			return DOSSIER_D100
		GameConstants.SystemeRegles.SRPG:
			return DOSSIER_SRPG
		_:
			return DOSSIER_D20


static func get_dossier() -> String:
	var dossier := ConfigurationPartie.get_active().dossier_competences.strip_edges()
	if not dossier.is_empty():
		return dossier
	return get_dossier_par_defaut(ConfigurationPartie.get_active().systeme_de_regles)


static func vider_le_cache() -> void:
	_cache_par_dossier.clear()


static func _charger() -> Array[FicheCompetence]:
	var dossier := get_dossier()
	if _cache_par_dossier.has(dossier):
		return _cache_par_dossier[dossier]
	var liste: Array[FicheCompetence] = []
	for chemin in GameConstants.fichiers_de(dossier):
		var fiche := load(chemin) as FicheCompetence
		if fiche == null:
			push_warning("Compétence illisible : %s" % chemin)
			continue
		if fiche.id.is_empty():
			push_warning("Compétence sans identifiant : %s" % chemin)
			continue
		liste.append(fiche)
	liste.sort_custom(func(a: FicheCompetence, b: FicheCompetence) -> bool:
		if a.ordre != b.ordre:
			return a.ordre < b.ordre
		return a.id < b.id
	)
	_cache_par_dossier[dossier] = liste
	return liste


## Toutes les compétences du dossier, dans leur ordre d'affichage. `systeme` < 0 : toutes celles du
## dossier ; sinon, uniquement celles qui déclarent ce système.
static func get_toutes(systeme: int = -1) -> Array[FicheCompetence]:
	var liste: Array[FicheCompetence] = []
	for fiche in _charger():
		if systeme >= 0 and int(fiche.systeme) != systeme:
			continue
		liste.append(fiche)
	return liste


## Les identifiants principaux, dans l'ordre du catalogue (ou du système demandé).
static func get_ids(systeme: int = -1) -> Array[String]:
	var ids: Array[String] = []
	for fiche in get_toutes(systeme):
		ids.append(fiche.id)
	return ids


## Les identifiants principaux d'un système : ce que proposent les menus d'une fiche de ce système.
static func get_ids_du_systeme(systeme: int) -> Array[String]:
	return get_ids(systeme)


## L'identifiant qui PORTE la progression : « desamorcage » est le même savoir que « crochetage ». Un nom
## hors catalogue revient tel quel.
static func competence_principale(id_competence: String) -> String:
	if id_competence.is_empty():
		return id_competence
	for fiche in _charger():
		if fiche.id == id_competence:
			return fiche.id
		if fiche.ids.has(id_competence):
			return fiche.id
	return id_competence


## La fiche d'une compétence, par son identifiant principal ou l'un de ses alias (null si inconnue).
static func get_par_id(id_competence: String) -> FicheCompetence:
	if id_competence.is_empty():
		return null
	var principale := competence_principale(id_competence)
	for fiche in _charger():
		if fiche.id == principale:
			return fiche
	return null


static func existe(id_competence: String) -> bool:
	return get_par_id(id_competence) != null


## Le nom lisible d'une compétence ; un identifiant inconnu revient tel quel.
static func get_nom(id_competence: String) -> String:
	var fiche := get_par_id(id_competence)
	return fiche.get_nom_affiche() if fiche != null else id_competence


## L'usage de la compétence, pour l'info-bulle ; vide si inconnue.
static func get_usages(id_competence: String) -> String:
	var fiche := get_par_id(id_competence)
	return fiche.get_usages_affiches() if fiche != null else ""


## Le nom de la caractéristique qui porte la compétence. Un identifiant inconnu retombe sur la Sagesse,
## comme l'ancien catalogue ; une compétence connue ne peut pas rendre un nom vide.
static func get_stat(id_competence: String) -> String:
	var fiche := get_par_id(id_competence)
	if fiche == null:
		return CARACTERISTIQUE_PAR_DEFAUT
	return fiche.caracteristique if not fiche.caracteristique.is_empty() else CARACTERISTIQUE_PAR_DEFAUT


## Cette compétence se joue-t-elle sur la Dextérité ? C'est la question que pose la pénalité d'armure.
static func utilise_la_dexterite(id_competence: String) -> bool:
	return get_stat(id_competence) == STAT_DE_DEXTERITE
