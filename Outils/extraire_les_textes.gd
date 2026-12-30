extends RefCounted
class_name ExtraireLesTextes

## ==============================================================================
## EXTRAIRE LES TEXTES À TRADUIRE DANS LES CATALOGUES DE `Languages/`
## ==============================================================================
##
## POURQUOI CET OUTIL. Un catalogue de traduction ne se remplit pas à la main quand la source bouge : les
## fiches `.tres` changent, un écran gagne un libellé. Cet outil relit la source du jeu et tient les
## catalogues à jour — il n'écrit JAMAIS de traduction, il écrit la SOURCE à traduire.
##
## LES CATALOGUES SONT ÉCLATÉS PAR THÈME. Un seul gros fichier était illisible quand on cherche un texte :
## `Languages/` porte désormais plusieurs CSV plus petits, un par thème (voir `FICHIERS_DE_DONNEES` et
## `FICHIERS_D_INTERFACE`). Godot importe chaque CSV en `<nom>.<langue>.translation`, et `Traduction` charge
## TOUS les `.translation` du dossier : le jeu ne sait pas — et n'a pas à savoir — dans quel fichier une clé
## est rangée. Une clé ne vit que dans UN seul fichier.
##
## CE QU'IL FAIT
##   • `data-…csv` — les textes des `.tres` de toutes les familles que le jeu sait traduire (voir
##     `Traduction.FAMILLES`) : une ligne par (fiche, champ), la clé que le jeu calculera lui-même
##     (`Traduction.cle_de_donnee`) et le texte français en face. La FAMILLE de la fiche choisit son fichier
##     (`FICHIER_PAR_FAMILLE_DE_DONNEES`), et pour les deux familles qui vont d'un côté ou de l'autre selon
##     la fiche (`capacite`, `creature`) c'est le DOSSIER de la fiche qui tranche (voir `fichier_de_donnee`) ;
##   • `interface-…csv` — les textes du moteur, rangés sous des CLÉS SÉMANTIQUES (`OPTION_[CONCEPT]_TEXT`,
##     `TEMPLE_[ID]_TIP`, `COMMON_FERMER_TEXT`…). Le code et les scènes portent la clé (`Traduction.texte("…")`
##     ou `text = "…"`), et la colonne `fr` porte le texte français que le jeu affiche. L'outil ne fabrique
##     plus de clé depuis une phrase française : il RELIT les clés réellement demandées par les scènes et
##     les scripts, vérifie qu'elles ont une ligne et un texte français, et réécrit les catalogues triés.
##     Le thème de chaque ligne vient de son domicile actuel (une nouvelle clé va dans `interface-divers.csv`
##     tant que personne ne l'a rangée ; `THEMES_D_INTERFACE` reste la table de référence des thèmes).
##
## COMMENT IL EST RELANÇABLE
##   • il n'ajoute que les clés ABSENTES des catalogues, avec la source dans la colonne `fr` ;
##   • ⚠️ LA COLONNE `fr` EST LE TEXTE FRANÇAIS QUE LE JEU AFFICHE (voir `Traduction`). Une ligne dont le `fr`
##     a été RÉÉCRIT dans le catalogue n'est JAMAIS écrasée : le texte du catalogue reste, et la source qui
##     dit autre chose est comptée dans les « textes réécrits » du rapport. Pour reprendre le texte de la
##     source, vider la cellule `fr` (ou supprimer la ligne) et relancer l'outil ;
##   • une colonne de langue traduite (`en`, `es`…) est recopiée telle quelle, ligne pour ligne ;
##   • il ne retire jamais une ligne : une clé qui n'existe plus dans le code ne gêne personne, et une
##     traduction déjà faite n'est jamais perdue. Une ligne qu'aucune source ne réclame garde le fichier où
##     elle a été relue ;
##   • les colonnes de langue sont l'union de celles de tous les fichiers : ajouter `en` à un seul CSV le fait
##     apparaître (vide) dans les autres au passage suivant, sans rien perdre ;
##   • l'ordre des lignes suit la clé, l'ordre des colonnes suit le fichier : deux exécutions de suite donnent
##     les mêmes fichiers.
##
## CE QU'IL NE PEUT PAS VOIR, et qu'il faut savoir avant de le croire complet :
##   • un texte COUPÉ sur deux littéraux (`"a" + "b"`) donne deux lignes, une par morceau ;
##   • un texte FABRIQUÉ (`"%s %s" % [...]`) n'est extrait que le jour où il passe par `Traduction.texte_formate`,
##     avec sa chaîne de format telle quelle : c'est au code de la porter ;
##   • une fiche ABSENTE de `Traduction.FAMILLES` n'est pas un texte traduisible : elle est ignorée.
##
## COMMENT LE LANCER (par `execute_script`) :
##     var outil := load("res://Outils/extraire_les_textes.gd")
##     print(outil.resume(outil.ecrire()))
##
## ==============================================================================

## Le dossier des catalogues, celui que lit `Traduction`.
const DOSSIER: String = "res://Languages"
## La colonne des clés : Godot la reconnaît, c'est elle qui nomme la traduction.
const COLONNE_CLE: String = "keys"
## La colonne du texte français affiché. Pour les données, la source est la fiche `.tres` et le catalogue
## garde ce qu'on y a réécrit ; pour l'interface, c'est le texte français de chaque clé sémantique.
const COLONNE_SOURCE: String = "fr"
## La clé INTERNE qui retient le fichier d'une ligne en mémoire. Jamais écrite dans le CSV (`_ecrire_les_catalogues`
## n'écrit que les en-têtes du catalogue).
const CLE_DU_FICHIER: String = "_fichier"
## La clé INTERNE qui retient la FICHE (ou la scène, ou le script) qui a produit une ligne : deux sources
## différentes pour la même clé sont un vrai doublon ; la même source dont le texte a bougé est un texte
## réécrit dans le catalogue. Jamais écrite dans le CSV.
const CLE_D_ORIGINE: String = "_origine"

## ==============================================================================
## LES FICHIERS THÉMATIQUES ET LEUR ROUTAGE
## ==============================================================================

## Les catalogues de DONNÉES, un par thème. L'ordre de cette liste n'est pas la priorité des clés (une famille
## n'appartient qu'à un fichier) mais il fixe l'ordre d'écriture et de lecture.
const FICHIERS_DE_DONNEES: Array[String] = [
	"data-items.csv",
	"data-monsters.csv",
	"data-spells.csv",
	"data-quests.csv",
	"data-characters.csv",
	"data-sites.csv",
	"data-misc.csv",
]
## Le fichier des données qui ne relèvent d'aucun autre thème.
const FICHIER_DE_DONNEES_DEFAUT: String = "data-misc.csv"
## Le fichier de chaque FAMILLE de données (le premier morceau des clés, voir `Traduction.FAMILLES`) :
##   • items : objets, affixes d'objet, recettes d'artisanat et trésors ;
##   • monsters : créatures du bestiaire (les personnages du roster partent dans `data-characters.csv`, voir
##     `fichier_de_donnee`) ;
##   • spells : sorts (`Spells`) et pouvoirs (`Powers`) — les dons (`Feats`) vont dans `data-characters.csv` ;
##   • quests : quêtes et événements de voyage (majeurs et route calme) ;
##   • characters : classes, sous-classes, races, backgrounds, dons et personnages du roster ;
##   • sites : lieux, boutiques, régions, liaisons entre régions et étages de donjon ;
##   • misc : états, pièges, placeables, paliers de charge et de fatigue, qualités de repos, et tout le reste.
const FICHIER_PAR_FAMILLE_DE_DONNEES: Dictionary = {
	"objet": "data-items.csv",
	"affixe": "data-items.csv",
	"artisanat": "data-items.csv",
	"tresor": "data-items.csv",
	"creature": "data-monsters.csv",
	"capacite": "data-spells.csv",
	"quete": "data-quests.csv",
	"evenement": "data-quests.csv",
	"classe": "data-characters.csv",
	"competence": "data-characters.csv",
	"sous_classe": "data-characters.csv",
	"race": "data-characters.csv",
	"background": "data-characters.csv",
	"site": "data-sites.csv",
	"sacrement": "data-sites.csv",
	"boutique": "data-sites.csv",
	"region": "data-sites.csv",
	"liaison": "data-sites.csv",
	"etage": "data-sites.csv",
	"etat": "data-misc.csv",
	"ressource": "data-misc.csv",
	"piege": "data-misc.csv",
	"placeable": "data-misc.csv",
	"charge": "data-misc.csv",
	"fatigue": "data-misc.csv",
	"repos": "data-misc.csv",
}
## Les deux familles dont le fichier dépend de la FICHE (son dossier dans `Resources/`), pas de la famille
## seule : la clé ne porte pas le dossier, mais l'appelant connaît le chemin de la fiche qu'il collecte.
const FAMILLE_CAPACITE: String = "capacite"
const FAMILLE_CREATURE: String = "creature"
## Les dossiers qui envoient une capacité ou une créature dans `data-characters.csv`.
const DOSSIER_DES_DONS: String = "/Feats/"
const DOSSIER_DES_PERSONNAGES: String = "/Characters/"

## Les catalogues d'INTERFACE, un par thème. L'ORDRE EST LA PRIORITÉ : un texte présent dans deux thèmes va
## dans le premier, et `interface-divers.csv` (le fourre-tout) est toujours en dernier.
const FICHIERS_D_INTERFACE: Array[String] = [
	"interface-options.csv",
	"interface-ville.csv",
	"interface-exploration.csv",
	"interface-journal.csv",
	"interface-divers.csv",
]
## Le fichier des textes d'interface qui n'entrent dans aucun thème (ou qu'aucune source ne porte plus).
const FICHIER_D_INTERFACE_DEFAUT: String = "interface-divers.csv"
## Le thème de chaque texte d'interface, par les FICHIERS qui les portent (chemins relatifs à `res://`) :
##   • options : le menu principal, l'écran d'options, les sauvegardes, la configuration et la création de
##     personnage (tout ce qui se fait HORS de la partie) ;
##   • journal : le journal des quêtes et le catalogue des quêtes (`Engine/quetes/`) ;
##   • ville : le hub et tous ses écrans (auberge, marché, taverne, temple, entraînement, contrats, fiches),
##     les panneaux d'équipe partagés (`Scenes/Commun/`, sauf le journal), l'artisanat et les services de la
##     région (boutique, marché, repos, temple, points d'intérêt) ;
##   • exploration : le donjon, la carte du monde, les combats (écrans et moteur), les événements de voyage,
##     le voyage, les patrons de monstres et la carte stratégique ;
##   • divers : ce qui reste — les libellés des fiches et de l'inspecteur (`Engine/fiches/`), les constantes
##     affichées (`Engine/utils/constants.gd`), les écrans d'édition et de debug, les messages des règles et
##     de l'état de la partie, les textes morts. C'est aussi là que tombe toute source absente de cette table.
const THEMES_D_INTERFACE: Array[Dictionary] = [
	{
		"fichier": "interface-options.csv",
		"origines": [
			"Scenes/Menu/",
			"Engine/jeu/options.gd",
			"Engine/jeu/touches.gd",
			"Engine/jeu/configuration_partie.gd",
			"Engine/jeu/creation_personnage.gd",
		],
	},
	{
		"fichier": "interface-journal.csv",
		"origines": [
			"Scenes/Commun/journal_des_quetes.gd",
			"Engine/quetes/",
		],
	},
	{
		"fichier": "interface-ville.csv",
		"origines": [
			"Scenes/Hub/",
			"Scenes/Commun/",
			"Engine/artisanat/",
			"Engine/region/boutique.gd",
			"Engine/region/marche.gd",
			"Engine/region/repos.gd",
			"Engine/region/services_du_temple.gd",
			"Engine/region/point_interet.gd",
		],
	},
	{
		"fichier": "interface-exploration.csv",
		"origines": [
			"Scenes/Dungeon/",
			"Scenes/World/",
			"Scenes/Battle/",
			"Engine/combat/",
			"Engine/patrons/",
			"Engine/tactique/",
			"Engine/region/voyage.gd",
			"Engine/region/evenement_voyage.gd",
		],
	},
]

## Les champs d'une fiche qui portent un texte lu par le joueur. Tout le reste d'un `.tres` est une RÈGLE
## (formule, identifiant, code d'élément) et ne se traduit pas.
const CHAMPS_DE_TEXTE: Array[String] = [
	"nom", "nom_affiche", "nom_inconnu", "nom_non_identifie",
	"description", "description_non_identifiee", "description_cachee", "refus",
	"nom_court", "usages",
	# Le récit d'une fiche (événements de voyage, quêtes) : même règle, la clé est `<famille>/<id>/texte`.
	"texte", "resume",
]
## Les propriétés d'un nœud de scène qui portent un texte lu.
const PROPRIETES_D_ECRAN: Array[String] = ["text", "placeholder_text", "tooltip_text"]
## Les dossiers de scripts dont on extrait les chaînes : le moteur et les écrans, jamais les essais.
const DOSSIERS_DE_SCRIPTS: Array[String] = ["res://Engine", "res://Scenes"]


## ==============================================================================
## LE GESTE
## ==============================================================================

## Relit la source et réécrit tous les catalogues thématiques. Rend un rapport
## `{ donnees, interface, fichiers, doublons, reecrits, erreurs }` : `donnees` et `interface` comptent
## `{ ajoutees, rafraichies, total }`, `fichiers` le nombre de lignes de chaque CSV, `doublons` liste les clés
## que deux fiches se disputent avec des textes DIFFÉRENTS (la première rencontrée gagne, l'autre est signalée),
## `reecrits` les clés dont la colonne `fr` du catalogue diffère de la source (le catalogue reste maître).
static func ecrire() -> Dictionary:
	var rapport := {
		"donnees": { "ajoutees": 0, "rafraichies": 0, "total": 0 },
		"interface": { "ajoutees": 0, "rafraichies": 0, "total": 0 },
		"fichiers": {},
		"doublons": [] as Array[String],
		"reecrits": {},
		"erreurs": [] as Array[String],
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))

	var donnees := _lire_les_catalogues(FICHIERS_DE_DONNEES, rapport)
	_collecter_les_donnees(donnees, rapport)
	_ecrire_les_catalogues(FICHIERS_DE_DONNEES, FICHIER_DE_DONNEES_DEFAUT, donnees, rapport, "donnees")

	var interface := _lire_les_catalogues(FICHIERS_D_INTERFACE, rapport)
	_verifier_l_interface(interface, rapport)
	_ecrire_les_catalogues(FICHIERS_D_INTERFACE, FICHIER_D_INTERFACE_DEFAUT, interface, rapport, "interface")
	return rapport


## Le rapport en quelques lignes, pour le journal de celui qui lance l'outil.
static func resume(rapport: Dictionary) -> String:
	var lignes := PackedStringArray()
	for famille in ["donnees", "interface"]:
		var compte: Dictionary = rapport.get(famille, {})
		lignes.append("%s : %d lignes (%d ajoutées, %d sources rafraîchies)" % [
			famille, int(compte.get("total", 0)), int(compte.get("ajoutees", 0)),
			int(compte.get("rafraichies", 0)),
		])
	var fichiers: Dictionary = rapport.get("fichiers", {})
	var noms := fichiers.keys()
	noms.sort()
	for nom in noms:
		lignes.append("  · %s : %d lignes" % [str(nom), int(fichiers[nom])])
	var doublons: Array = rapport.get("doublons", [])
	if not doublons.is_empty():
		lignes.append("Doublons (même clé, textes différents) : %d" % doublons.size())
		for doublon in doublons.slice(0, 20):
			lignes.append("  · %s" % str(doublon))
	var reecrits: Dictionary = rapport.get("reecrits", {})
	if not reecrits.is_empty():
		lignes.append("Textes réécrits dans le catalogue (la colonne fr diffère de la source, elle est gardée) : %d" % reecrits.size())
		var cles_reecrites := reecrits.keys()
		cles_reecrites.sort()
		for cle in cles_reecrites.slice(0, 20):
			lignes.append("  · %s" % str(cle))
	var erreurs: Array = rapport.get("erreurs", [])
	if not erreurs.is_empty():
		lignes.append("Erreurs : %d" % erreurs.size())
		for erreur in erreurs.slice(0, 20):
			lignes.append("  ! %s" % str(erreur))
	return "\n".join(lignes)


## ==============================================================================
## LE ROUTAGE : DANS QUEL FICHIER THÉMATIQUE VA UNE CLÉ
## ==============================================================================

## Le fichier de données d'une clé (`objet/epee_longue/nom`), sachant le CHEMIN de la fiche d'où elle vient
## (vide si on ne le connaît pas : une clé relue d'un catalogue garde alors le fichier de sa famille).
##   • une capacité rangée dans `Resources/Feats/` est un DON → `data-characters.csv` ;
##   • une créature rangée dans `Resources/Characters/` est un PERSONNAGE → `data-characters.csv` ;
##   • tout le reste suit `FICHIER_PAR_FAMILLE_DE_DONNEES`, et la famille inconnue tombe dans `data-misc.csv`.
static func fichier_de_donnee(cle: String, chemin_source: String = "") -> String:
	var famille := cle.get_slice("/", 0)
	if famille == FAMILLE_CAPACITE and chemin_source.contains(DOSSIER_DES_DONS):
		return "data-characters.csv"
	if famille == FAMILLE_CREATURE and chemin_source.contains(DOSSIER_DES_PERSONNAGES):
		return "data-characters.csv"
	return str(FICHIER_PAR_FAMILLE_DE_DONNEES.get(famille, FICHIER_DE_DONNEES_DEFAUT))


## Le fichier d'interface d'un texte, selon la scène ou le script qui le porte (chemin `res://…`). Le premier
## thème de `THEMES_D_INTERFACE` dont une origine préfixe le chemin l'emporte ; sinon `interface-divers.csv`.
static func fichier_d_interface(chemin_source: String) -> String:
	var chemin := chemin_source.trim_prefix("res://")
	for theme in THEMES_D_INTERFACE:
		var entree: Dictionary = theme
		for origine in (entree["origines"] as Array):
			if chemin.begins_with(str(origine)):
				return str(entree["fichier"])
	return FICHIER_D_INTERFACE_DEFAUT


## Le rang d'un fichier dans la liste de son genre : c'est lui qui départage un texte partagé par plusieurs
## thèmes (le plus petit rang gagne, `divers` ferme la liste). Un fichier inconnu passe après tous les autres.
static func _rang_du_fichier(catalogue: Dictionary, nom: String) -> int:
	var fichiers: Array = catalogue["fichiers"]
	var rang := fichiers.find(nom)
	return rang if rang >= 0 else fichiers.size()


## ==============================================================================
## LES DEUX FAMILLES DE TEXTES
## ==============================================================================

## Les textes des fiches : on charge chaque `.tres` du catalogue, et pour chaque champ de texte qui porte
## quelque chose, on range la ligne (clé, source) dans le fichier de données de sa fiche.
static func _collecter_les_donnees(catalogue: Dictionary, rapport: Dictionary) -> void:
	for chemin in _fichiers_de("res://Resources", "tres"):
		var fiche := load(chemin) as Resource
		if fiche == null:
			continue
		if Traduction.famille_de(fiche).is_empty():
			continue
		var champs := _noms_des_proprietes(fiche)
		for champ in CHAMPS_DE_TEXTE:
			if not champs.has(champ):
				continue
			var texte := str(fiche.get(champ)).strip_edges()
			if texte.is_empty():
				continue
			var cle := Traduction.cle_de_donnee(fiche, champ)
			if cle.is_empty():
				continue
			var fichier := fichier_de_donnee(cle, chemin)
			if not _noter(catalogue, cle, texte, fichier, rapport, chemin):
				rapport["doublons"].append("%s : « %s » (%s)" % [cle, texte.substr(0, 40), chemin])


## Vérifie ce que les scènes et les scripts DEMANDENT aux catalogues d'interface :
##   • chaque libellé de scène (`text`, `placeholder_text`, `tooltip_text`) est une clé sémantique et
##     possède une ligne avec un texte français ;
##   • chaque clé littérale passée à `Traduction.texte` ou `Traduction.texte_formate` a sa ligne ;
##   • aucune ligne n'a une colonne `fr` vide.
## L'outil n'ajoute aucune clé d'interface : une clé nouvelle s'écrit dans le code et dans le catalogue par
## celui qui ajoute le libellé (le thème se choisit dans `THEMES_D_INTERFACE`).
static func _verifier_l_interface(catalogue: Dictionary, rapport: Dictionary) -> void:
	var lignes: Dictionary = catalogue["lignes"]
	for cle in lignes:
		var ligne: Dictionary = lignes[cle]
		if str(ligne.get(COLONNE_SOURCE, "")).is_empty():
			rapport["erreurs"].append("Ligne d'interface sans texte français : %s" % str(cle))
	# 1. les libellés des scènes
	var motif_scene := RegEx.new()
	motif_scene.compile("(?m)^(?:%s) = \"((?:[^\"\\\\]|\\\\.)*)\"" % "|".join(PROPRIETES_D_ECRAN))
	for chemin in _fichiers_de("res://Scenes", "tscn"):
		var contenu := FileAccess.get_file_as_string(chemin)
		if contenu.is_empty():
			rapport["erreurs"].append("Scène illisible : %s" % chemin)
			continue
		for trouve in motif_scene.search_all(contenu):
			var texte := _des_echapper(trouve.get_string(1))
			if texte.strip_edges().is_empty():
				continue
			if _est_une_cle_d_interface(texte):
				if not lignes.has(texte):
					rapport["erreurs"].append("Clé de scène absente du catalogue : %s (%s)" % [texte, chemin])
			elif chemin.ends_with("Scenes/Battle/combat.tscn") and ["MEDIUM", "CLOSE", "LONG"].has(texte):
				continue # libellés de portée techniques, remplacés à l'exécution
			elif _est_un_texte_de_scene(texte):
				rapport["erreurs"].append("Libellé de scène encore en français au lieu d'une clé : « %s » (%s)" % [texte.substr(0, 50), chemin])
	# 2. les clés littérales demandées par le code
	var motif_appel := RegEx.new()
	motif_appel.compile("Traduction\\.(?:texte|texte_formate)\\(\\s*\"([A-Z][A-Z0-9_]+)\"")
	for dossier in DOSSIERS_DE_SCRIPTS:
		for chemin in _fichiers_de(dossier, "gd"):
			var source := FileAccess.get_file_as_string(chemin)
			if source.is_empty():
				rapport["erreurs"].append("Script illisible : %s" % chemin)
				continue
			for trouve in motif_appel.search_all(source):
				var cle := trouve.get_string(1)
				if not lignes.has(cle):
					rapport["erreurs"].append("Clé de code absente du catalogue : %s (%s)" % [cle, chemin])


## Une clé sémantique d'interface : majuscules ASCII, chiffres et soulignés, au moins un souligné.
static func _est_une_cle_d_interface(texte: String) -> bool:
	if texte.length() < 4 or not texte.contains("_"):
		return false
	for i in texte.length():
		var c := texte[i]
		if c == "_" or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"):
			continue
		return false
	return true


## Une ligne de plus dans le catalogue. Rend `false` pour un VRAI doublon : deux FICHES différentes (ou deux
## scènes) qui donnent la même clé avec des textes différents — la première rencontrée reste, l'appelant
## signale l'autre. Quand c'est la MÊME fiche dont le texte a bougé, ce n'est pas un doublon : la colonne `fr`
## du catalogue (le texte que le jeu affiche) garde son texte, et la source qui dit autre chose est seulement
## comptée dans `reecrits`. Une colonne `fr` vide est remplie avec la source.
## Le FICHIER d'une ligne déjà présente ne change que vers un thème plus prioritaire (voir `_rang_du_fichier`) :
## un texte partagé par une scène de ville et un écran de combat reste ainsi dans son thème le plus fort, et
## une clé morte garde le fichier où elle a été relue.
static func _noter(
	catalogue: Dictionary, cle: String, source: String, fichier_destination: String, rapport: Dictionary,
	origine: String = ""
) -> bool:
	var lignes: Dictionary = catalogue["lignes"]
	if lignes.has(cle):
		var ligne: Dictionary = lignes[cle]
		var ancienne := str(ligne.get(COLONNE_SOURCE, ""))
		var origine_premiere := str(ligne.get(CLE_D_ORIGINE, ""))
		if ancienne.is_empty():
			catalogue["changees"] = int(catalogue["changees"]) + 1
			ligne[COLONNE_SOURCE] = source
		elif ancienne != source:
			if not origine_premiere.is_empty() and not origine.is_empty() and origine_premiere != origine:
				return false
			(rapport["reecrits"] as Dictionary)[cle] = true
		if origine_premiere.is_empty() and not origine.is_empty():
			ligne[CLE_D_ORIGINE] = origine
		var fichier_actuel := str(ligne.get(CLE_DU_FICHIER, ""))
		if fichier_actuel.is_empty() \
				or _rang_du_fichier(catalogue, fichier_destination) < _rang_du_fichier(catalogue, fichier_actuel):
			ligne[CLE_DU_FICHIER] = fichier_destination
		return true
	var nouvelle := { COLONNE_CLE: cle, COLONNE_SOURCE: source, CLE_DU_FICHIER: fichier_destination }
	if not origine.is_empty():
		nouvelle[CLE_D_ORIGINE] = origine
	for entete in (catalogue["entetes"] as Array):
		if not nouvelle.has(entete):
			nouvelle[entete] = ""
	lignes[cle] = nouvelle
	catalogue["ajoutees"] = int(catalogue["ajoutees"]) + 1
	return true


## ==============================================================================
## LA LECTURE ET L'ÉCRITURE DES CATALOGUES
## ==============================================================================

## Lit tous les fichiers thématiques d'un genre et les réunit en UN catalogue en mémoire : les colonnes sont
## l'union des leurs (`keys`, `fr` d'abord, puis les langues dans l'ordre où elles apparaissent). Chaque ligne
## retient son fichier d'origine (`CLE_DU_FICHIER`) pour le réécrire au bon endroit.
static func _lire_les_catalogues(fichiers: Array[String], rapport: Dictionary) -> Dictionary:
	var catalogue := {
		"entetes": [COLONNE_CLE, COLONNE_SOURCE] as Array,
		"lignes": {},
		"fichiers": fichiers,
		"ajoutees": 0,
		"changees": 0,
	}
	for nom in fichiers:
		_lire_un_catalogue("%s/%s" % [DOSSIER, nom], nom, catalogue, rapport)
	return catalogue


## Un fichier CSV de plus dans le catalogue en mémoire. Un fichier absent n'est pas une erreur : c'est un
## thème qui n'a pas encore de ligne. Une clé présente dans deux fichiers est signalée et gardée une seule
## fois (la première rencontrée).
static func _lire_un_catalogue(chemin: String, nom_fichier: String, catalogue: Dictionary, rapport: Dictionary) -> void:
	if not FileAccess.file_exists(chemin):
		return
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	if fichier == null:
		rapport["erreurs"].append("Catalogue illisible : %s" % chemin)
		return
	var entetes := Array(fichier.get_csv_line())
	if entetes.is_empty() or str(entetes[0]) != COLONNE_CLE:
		rapport["erreurs"].append("%s : la première colonne doit s'appeler « %s »" % [chemin, COLONNE_CLE])
		fichier.close()
		return
	var entetes_du_catalogue: Array = catalogue["entetes"]
	for entete in entetes:
		if not entetes_du_catalogue.has(str(entete)):
			entetes_du_catalogue.append(str(entete))
	for manquante in [COLONNE_CLE, COLONNE_SOURCE]:
		if not entetes_du_catalogue.has(manquante):
			entetes_du_catalogue.append(manquante)
	var lignes: Dictionary = catalogue["lignes"]
	while not fichier.eof_reached():
		var champs := fichier.get_csv_line()
		if champs.is_empty() or champs[0].is_empty():
			continue
		var cle := str(champs[0])
		if lignes.has(cle):
			rapport["erreurs"].append("Clé en double dans %s : « %s »" % [nom_fichier, cle.substr(0, 40)])
			continue
		var ligne := { CLE_DU_FICHIER: nom_fichier }
		for i in entetes.size():
			ligne[str(entetes[i])] = str(champs[i]) if i < champs.size() else ""
		lignes[cle] = ligne
	fichier.close()


## Réécrit TOUS les fichiers thématiques d'un genre : chaque ligne dans son fichier (ou dans le fourre-tout du
## genre si elle n'en a pas), les clés triées, les colonnes du catalogue pour en-tête. Chaque fichier est écrit
## même vide (son en-tête seul) pour que le thème existe et que Godot l'importe.
static func _ecrire_les_catalogues(fichiers: Array[String], fichier_defaut: String, catalogue: Dictionary, rapport: Dictionary, famille: String) -> void:
	var entetes: Array = catalogue["entetes"]
	var lignes: Dictionary = catalogue["lignes"]
	var par_fichier := {}
	for nom in fichiers:
		var cles_vides: Array[String] = []
		par_fichier[nom] = cles_vides
	for cle in lignes:
		var ligne: Dictionary = lignes[cle]
		var nom := str(ligne.get(CLE_DU_FICHIER, ""))
		if not par_fichier.has(nom):
			nom = fichier_defaut
		(par_fichier[nom] as Array[String]).append(str(cle))
	var compte: Dictionary = rapport[famille]
	compte["total"] = lignes.size()
	compte["ajoutees"] = int(catalogue["ajoutees"])
	compte["rafraichies"] = int(catalogue["changees"])
	var comptes_des_fichiers: Dictionary = rapport["fichiers"]
	for nom in fichiers:
		var cles: Array[String] = par_fichier[nom]
		cles.sort()
		var chemin := "%s/%s" % [DOSSIER, nom]
		var fichier := FileAccess.open(chemin, FileAccess.WRITE)
		if fichier == null:
			rapport["erreurs"].append("Impossible d'écrire %s" % chemin)
			continue
		fichier.store_csv_line(PackedStringArray(entetes.map(func(entete: Variant) -> String: return str(entete))))
		for cle in cles:
			var ligne: Dictionary = lignes[cle]
			var champs := PackedStringArray()
			for entete in entetes:
				champs.append(str(ligne.get(str(entete), "")))
			fichier.store_csv_line(champs)
		fichier.close()
		comptes_des_fichiers[nom] = cles.size()


## ==============================================================================
## LES PETITS OUTILS DE LECTURE
## ==============================================================================

## Tous les fichiers d'une extension sous un dossier, triés — l'ordre ne dépend donc pas du disque.
static func _fichiers_de(dossier: String, extension: String) -> Array[String]:
	var trouves: Array[String] = []
	_parcourir(dossier, extension, trouves)
	trouves.sort()
	return trouves


static func _parcourir(dossier: String, extension: String, trouves: Array[String]) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	for sous_dossier in acces.get_directories():
		_parcourir("%s/%s" % [dossier, sous_dossier], extension, trouves)
	for fichier in acces.get_files():
		if fichier.get_extension().to_lower() == extension:
			trouves.append("%s/%s" % [dossier, fichier])


## Les noms des propriétés STOCKÉES d'une ressource : `get()` rend `null` pour un champ absent, et un champ
## hérité ne doit pas être confondu avec un champ de la fiche.
static func _noms_des_proprietes(ressource: Resource) -> PackedStringArray:
	var noms := PackedStringArray()
	for propriete in ressource.get_property_list():
		noms.append(str(propriete.get("name", "")))
	return noms


## Le contenu d'un champ CSV tel que l'a écrit Godot dans une scène : les échappements `\"`, `\n` et `\\`.
static func _des_echapper(texte: String) -> String:
	return texte.replace("\\n", "\n").replace("\\t", "\t").replace("\\\"", "\"").replace("\\\\", "\\")


## Une chaîne qui se lit : au moins trois lettres, dont un mot de deux lettres ou plus (ce qui écarte les
## formats nus comme `%d %s`), et soit un espace soit un accent. Écarte aussi les chemins et les clés
## techniques (`mode_sauvegarde`).
##
static func _ressemble_a_une_phrase(texte: String) -> bool:
	if texte.length() < 3:
		return false
	if texte.contains("://") or texte.contains("/"):
		return false
	var lettres := 0
	var accent := false
	var mot := 0
	var plus_long_mot := 0
	for i in texte.length():
		var c := texte[i]
		if c == " " or c == "\n":
			mot = 0
			continue
		if c.to_lower() != c.to_upper():
			lettres += 1
			mot += 1
			plus_long_mot = maxi(plus_long_mot, mot)
			if c.unicode_at(0) > 127:
				accent = true
		else:
			mot = 0
	if lettres < 3 or plus_long_mot < 2:
		return false
	return texte.contains(" ") or accent or texte.ends_with(".") or texte.ends_with("!") \
		or texte.ends_with("?") or texte.ends_with("…")


## Le texte d'une SCÈNE (`text = "Retour"`) est TOUJOURS un texte lu : la règle y est donc large, un mot seul
## y compris. Ce qui n'en est pas un — un tiret, un numéro, un symbole — n'a simplement pas de lettre.
static func _est_un_texte_de_scene(texte: String) -> bool:
	if texte.strip_edges().is_empty():
		return false
	for i in texte.length():
		if texte[i].to_lower() != texte[i].to_upper():
			return true
	return false


## Les chaînes littérales d'un script, COMMENTAIRES EXCLUS. Le lecteur suit l'état du code caractère par
## caractère : dans une chaîne il ne voit ni commentaire ni fin de ligne, hors d'une chaîne il saute `#`.
## Les chaînes triples (`"""`) sont lues comme des chaînes simples, ce qui suffit à ne pas se tromper ensuite.
##
## Deux littéraux collés par un `+` (« une phrase coupée en deux lignes ») sont recollés : pour le jeu, c'est
## UN texte, et c'est cette chaîne-là que `Traduction.texte` recevra.
static func _chaines_du_code(source: String) -> Array[String]:
	var chaines: Array[String] = []
	var i := 0
	var longueur := source.length()
	while i < longueur:
		var c := source[i]
		if c == "#":
			while i < longueur and source[i] != "\n":
				i += 1
			continue
		if c == "\"" or c == "'":
			var morceau := ""
			while true:
				var lu := _lire_une_chaine(source, i)
				morceau += str(lu["texte"])
				i = int(lu["fin"])
				var suite := _sauter_les_blancs(source, i)
				if suite >= longueur or source[suite] != "+":
					break
				suite = _sauter_les_blancs(source, suite + 1)
				if suite >= longueur or source[suite] != c:
					break
				i = suite
			chaines.append(_des_echapper(morceau))
			continue
		i += 1
	return chaines


## Lit le littéral qui commence à `debut` (un guillemet simple ou triple) et rend son contenu et sa fin.
static func _lire_une_chaine(source: String, debut: int) -> Dictionary:
	var guillemet := source[debut]
	var triple := source.substr(debut, 3) == guillemet.repeat(3)
	var fermeture := guillemet.repeat(3) if triple else guillemet
	var i := debut + fermeture.length()
	var longueur := source.length()
	var morceau := ""
	while i < longueur:
		if source.substr(i, fermeture.length()) == fermeture:
			i += fermeture.length()
			break
		if source[i] == "\\" and i + 1 < longueur:
			morceau += source.substr(i, 2)
			i += 2
			continue
		morceau += source[i]
		i += 1
	return { "texte": morceau, "fin": i }


## Avance jusqu'au premier caractère qui n'est ni un blanc, ni une fin de ligne, ni une continuation `\`.
static func _sauter_les_blancs(source: String, depuis: int) -> int:
	var i := depuis
	while i < source.length() and source[i] in [" ", "\t", "\n", "\r", "\\"]:
		i += 1
	return i
