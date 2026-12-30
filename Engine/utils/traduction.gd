class_name Traduction
extends RefCounted

## LE POINT UNIQUE DE LA TRADUCTION DES TEXTES AFFICHÉS.
##
## Deux sortes de textes, deux façons de les demander :
##   • les textes du MOTEUR ET DES ÉCRANS — `texte(cle)` et `texte_formate(cle, valeurs)` : la CLÉ est une clé
##     SÉMANTIQUE (`OPTION_MAXPV_TEXT`, `TEMPLE_PRIX_TIP`, `COMMON_FERMER_TEXT`…), ce qui laisse aussi Godot
##     traduire seul le `text` d'un `Control` d'une scène (auto-traduction, sans une ligne de code) ; le texte
##     français de chaque clé vit dans la colonne `fr` des catalogues `interface-…csv` ;
##   • les textes des RESSOURCES — `texte_de(ressource, champ, defaut)` : la clé est `famille/identifiant/champ`,
##     tirée par `cle_de_donnee` (`objet/epee_longue/nom`), la famille venant de `FAMILLES`.
##
## Où vivent les traductions : `Languages/*.csv`, une colonne `keys` en tête, la colonne `fr` (le texte
## français, tenu par `Outils/extraire_les_textes.gd`) puis une colonne par langue traduite. Godot importe
## chaque CSV en `.translation` juste à côté, un par colonne de langue ; ce module les charge TOUS au premier
## appel, sans liste à tenir dans project.godot : ajouter une colonne de langue suffit à l'offrir au joueur.
##
## Le français est la LANGUE SOURCE : pour les données, le texte d'origine est dans le `.tres` ; pour
## l'interface, il vit dans la colonne `fr` du catalogue sous sa clé sémantique. En français aussi cette
## colonne `fr` est lue comme les autres langues — la réécrire change le texte affiché en jeu. Sans ligne
## (ou sans `.translation` importé), `texte` rend la clé telle quelle et `texte_de` le défaut du `.tres` :
## le jeu reste jouable sans aucun fichier de langue.

## Le code de la langue dans laquelle le jeu est écrit.
const LANGUE_SOURCE: String = "fr"
## Le suffixe des identifiants de créature du bestiaire Wizardry (`creature/skeleton_wiz/nom`) : leur nom de
## fichier est le même que celui du bestiaire du d20, et une clé n'a qu'un texte par langue.
const SUFFIXE_WIZARDRY: String = "_wiz"
## Le suffixe des identifiants de fiches du classeur d100 (`objet/dagger_ps4/nom`) : le même `id` y désigne
## un autre objet que dans le d20, et une clé n'a qu'un texte par langue.
const SUFFIXE_PS4: String = "_ps4"
## Le suffixe de clé que le DOSSIER d'une fiche impose : la clé nue est celle du d20, les systèmes rangés à
## côté (`d20_wizardry`, `d100_ps4`) prennent le leur. Le chemin décide, jamais l'`id` — le même `id` vit
## dans les deux systèmes.
const SUFFIXES_DE_DOSSIER: Dictionary = {
	"/d20_wizardry/": SUFFIXE_WIZARDRY,
	"/d100_ps4/": SUFFIXE_PS4,
}
## Le dossier des catalogues : les `.csv` y sont déposés, Godot en tire les `.translation`.
const DOSSIER: String = "res://Languages"

## Le nom de chaque langue tel qu'il se lit dans SA langue — un joueur anglophone cherche « English », pas
## « Anglais ». Une langue absente de cette table se nomme par son code.
const NOMS_DE_LANGUE: Dictionary = {
	"fr": "Français",
	"en": "English",
	"es": "Español",
	"de": "Deutsch",
	"it": "Italiano",
	"pt": "Português",
	"pt_BR": "Português do Brasil",
	"nl": "Nederlands",
	"pl": "Polski",
	"ru": "Русский",
	"ja": "日本語",
	"ko": "한국어",
	"zh_CN": "简体中文",
	"tr": "Türkçe",
	"uk": "Українська",
}

## La famille de traduction de chaque sorte de fiche : le premier morceau des clés du catalogue de données
## (`objet/epee_longue/nom`). Une fiche absente de cette table n'est pas traduite — ses textes restent ceux du
## `.tres`. Le nom à gauche est le `class_name` du script de la fiche.
const FAMILLES: Dictionary = {
	"DefinitionBackground": "background",
	"DefinitionClasse": "classe",
	"DefinitionRace": "race",
	"DefinitionSousClasse": "sous_classe",
	"DonjonEtage": "etage",
	"EvenementVoyage": "evenement",
	"FicheAffixe": "affixe",
	"FicheArtisanat": "artisanat",
	"FicheBoutique": "boutique",
	"FicheCapacite": "capacite",
	"FicheCompetence": "competence",
	"FicheEntite": "creature",
	"FicheItem": "objet",
	"FichePiege": "piege",
	"FichePlaceable": "placeable",
	"FicheQuete": "quete",
	"FicheRegion": "region",
	"FicheRessource": "ressource",
	"FicheSacrement": "sacrement",
	"FicheSite": "site",
	"FicheTresor": "tresor",
	"LiaisonRegion": "liaison",
	"PalierCharge": "charge",
	"PalierFatigue": "fatigue",
	"QualiteRepos": "repos",
	"Statut": "etat",
}

static var _chargees: bool = false
static var _langues: Array[String] = []


## ==============================================================================
## LES TEXTES DU MOTEUR ET DES ÉCRANS
## ==============================================================================

## Le texte traduit d'une clé d'interface. En français aussi la colonne `fr` du catalogue est consultée ;
## si la clé est absente (ou la colonne vide), la clé elle-même revient telle quelle.
static func texte(source: String) -> String:
	if source.is_empty():
		return source
	_assurer_le_chargement()
	var traduit := String(TranslationServer.translate(source))
	return traduit if not traduit.is_empty() else source


## Le même texte, ses valeurs posées APRÈS la traduction : `texte_formate("%s attaque %s", [a, b])`. Une
## phrase traduite garde donc la liberté de placer ses `%s` comme sa langue l'exige (`%2$s attaque %1$s`).
static func texte_formate(source: String, valeurs: Array) -> String:
	return texte(source) % valeurs


## ==============================================================================
## LES TEXTES DES RESSOURCES
## ==============================================================================

## La clé de traduction d'un champ d'une ressource : sa famille, son identifiant, le champ.
##     un `.tres` d'objet dont l'`id` est `epee_longue` + `nom` → `objet/epee_longue/nom`
##     une créature dont le modèle est `Resources/Monsters/d20_custom/gobelin.tres` + `nom` → `creature/gobelin/nom`
## Vide pour une fiche qui n'est ni d'une famille connue ni identifiable (une fiche montée en code n'a rien à
## traduire : elle garde son texte).
static func cle_de_donnee(ressource: Resource, champ: String) -> String:
	var famille := famille_de(ressource)
	var identifiant := identifiant_de(ressource)
	if famille.is_empty() or identifiant.is_empty():
		return ""
	return "%s/%s/%s" % [famille, identifiant, champ]


## La famille de traduction d'une ressource (`objet`, `creature`, `etat`…), tirée de la table `FAMILLES`.
## Vide : cette fiche n'est pas traduite, ses textes restent ceux du `.tres`.
static func famille_de(ressource: Resource) -> String:
	if ressource == null:
		return ""
	var script := ressource.get_script() as Script
	if script == null:
		return ""
	var nom := String(script.get_global_name())
	if nom.is_empty():
		nom = script.resource_path.get_file().get_basename()
	return str(FAMILLES.get(nom, ""))


## L'identifiant d'une fiche dans le catalogue. SON `id` d'abord (celui que portent les objets, les sorts, les
## pouvoirs, les états, les classes…) ; sinon le nom du fichier de son MODÈLE — `modele_source` pour une
## créature, qui le garde sur ses copies, `resource_path` pour un `.tres` chargé tel quel. Les copies d'un
## objet perdent leur `resource_path` : c'est donc l'`id` qui répond d'une copie comme du modèle, et la clé ne
## change pas d'un exemplaire à l'autre. Le système d'où vient la fiche s'ajoute en SUFFIXE quand son dossier
## en impose un (voir `SUFFIXES_DE_DOSSIER`).
static func identifiant_de(ressource: Resource) -> String:
	if ressource == null:
		return ""
	var id := _texte_du_champ(ressource, "id")
	var modele := _texte_du_champ(ressource, "modele_source")
	var chemin := modele if not modele.is_empty() else ressource.resource_path
	var identifiant := id if not id.is_empty() else chemin.get_file().get_basename()
	if identifiant.is_empty():
		return ""
	# Le chemin de la fiche dit son système ; une copie possédée n'en a plus, elle porte donc le suffixe qu'elle
	# a reçu à sa naissance (voir FicheItem.creer_copie).
	if not chemin.is_empty():
		return identifiant + suffixe_du_chemin(chemin)
	return identifiant + _texte_du_champ(ressource, "suffixe_de_cle")


## Le suffixe que le dossier d'une fiche impose à sa clé : `_wiz` pour le bestiaire de `d20_wizardry`, `_ps4`
## pour le classeur du d100. Vide pour les fiches du d20, qui gardent la clé nue.
static func suffixe_du_chemin(chemin: String) -> String:
	for dossier in SUFFIXES_DE_DOSSIER:
		if chemin.contains(str(dossier)):
			return str(SUFFIXES_DE_DOSSIER[dossier])
	return ""


## La valeur d'un champ texte d'une ressource, vide s'il n'existe pas — `get()` rend `null` pour un champ que
## la fiche ne porte pas (toutes n'ont pas d'`id`).
static func _texte_du_champ(ressource: Resource, champ: String) -> String:
	var valeur: Variant = ressource.get(champ)
	if valeur == null:
		return ""
	return str(valeur).strip_edges()


## Le texte traduit d'un champ de ressource. `defaut` est le texte du `.tres` : il répond pour toute clé
## absente du catalogue (ou dont la colonne française est vide) — une fiche pas encore traduite ne perd donc
## jamais son texte. En français, une ligne dont le `fr` a été réécrit dans le catalogue remplace ce défaut.
static func texte_de(ressource: Resource, champ: String, defaut: String) -> String:
	if defaut.is_empty():
		return defaut
	var cle := cle_de_donnee(ressource, champ)
	if cle.is_empty():
		return defaut
	_assurer_le_chargement()
	var traduit := String(TranslationServer.translate(cle))
	return traduit if not traduit.is_empty() and traduit != cle else defaut


## ==============================================================================
## LA LANGUE DU JEU
## ==============================================================================

## La langue courante, son code (`fr`, `en`…).
static func langue() -> String:
	return TranslationServer.get_locale()


## Change la langue du jeu : elle s'applique tout de suite, les `Control` des scènes se retraduisent seuls.
## Ne touche PAS aux options — c'est à l'écran qui offre le choix d'enregistrer le sien (voir
## `Scenes/Menu/options_screen.gd`).
static func choisir(code: String) -> void:
	TranslationServer.set_locale(code if not code.is_empty() else LANGUE_SOURCE)


## Applique la langue rangée dans les options — le geste du démarrage (voir `GameState._ready`). Un code vide,
## retiré ou inconnu (catalogue supprimé depuis) laisse le jeu dans sa langue source.
static func appliquer_la_langue_des_options() -> void:
	var code := Options.get_langue()
	if code.is_empty() or not langues().has(code):
		code = LANGUE_SOURCE
	TranslationServer.set_locale(code)


## Les langues qu'on peut choisir : la langue source d'abord, puis chaque langue dont un catalogue porte au
## moins un texte. Un tableau de codes (`fr`, `en`…).
static func langues() -> Array[String]:
	_assurer_le_chargement()
	return _langues.duplicate()


## Le nom d'une langue dans SA langue (« Français », « English ») ; à défaut, son code.
static func nom_de_langue(code: String) -> String:
	return str(NOMS_DE_LANGUE.get(code, code))


## Charge les catalogues de `Languages/` une fois pour toutes : un `.translation` par langue et par CSV, que
## Godot fabrique à côté du CSV (`interface-ville.en.translation`). La langue d'un fichier est lue dans SON
## NOM — le suffixe qui précède `.translation` — et non dans son contenu : un `.translation` importé est
## compressé (`OptimizedTranslation`) et ne sait pas énumérer ses messages.
##
## Ceux de la langue source sont chargés COMME LES AUTRES : leur colonne `fr` peut réécrire un texte d'origine
## (voir l'en-tête du module). Un texte absent d'eux retombe sur sa source.
static func _assurer_le_chargement() -> void:
	if _chargees:
		return
	_chargees = true
	_langues = [LANGUE_SOURCE]
	var dossier := DirAccess.open(DOSSIER)
	if dossier == null:
		return
	# Un `.translation` exporté peut être accompagné de son `.remap` : c'est le même fichier, une fois.
	var noms: Array[String] = []
	for fichier in dossier.get_files():
		if fichier.ends_with(".translation") or fichier.ends_with(".translation.remap"):
			var propre := fichier.trim_suffix(".remap")
			if not noms.has(propre):
				noms.append(propre)
	noms.sort()
	for nom in noms:
		var locale := nom.get_basename().get_extension()
		if locale.is_empty():
			continue
		var chemin := "%s/%s" % [DOSSIER, nom]
		if not ResourceLoader.exists(chemin):
			continue
		var traduction := load(chemin) as Translation
		if traduction == null:
			continue
		TranslationServer.add_translation(traduction)
		if not _langues.has(locale):
			_langues.append(locale)
