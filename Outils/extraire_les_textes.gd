extends RefCounted
class_name ExtraireLesTextes

## ==============================================================================
## EXTRAIRE LES TEXTES À TRADUIRE DANS LES DEUX CATALOGUES DE `Languages/`
## ==============================================================================
##
## POURQUOI CET OUTIL. Un catalogue de traduction ne se remplit pas à la main quand la source bouge : les
## fiches `.tres` changent, un écran gagne un libellé. Cet outil relit la source du jeu et tient les deux
## catalogues à jour — il n'écrit JAMAIS de traduction, il écrit la SOURCE à traduire.
##
## CE QU'IL FAIT
##   • `Languages/donnees.csv` — les textes des `.tres` de toutes les familles que le jeu sait traduire (voir
##     `Traduction.FAMILLES`) : une ligne par (fiche, champ), la clé que le jeu calculera lui-même
##     (`Traduction.cle_de_donnee`) et le texte français en face ;
##   • `Languages/interface.csv` — les textes du moteur : le `text`, `placeholder_text` et `tooltip_text` des
##     scènes, et les chaînes littérales des scripts qui ressemblent à une phrase (voir
##     `_ressemble_a_une_phrase`). La clé EST le texte français, comme dans le code.
##
## COMMENT IL EST RELANÇABLE
##   • il n'ajoute que les clés ABSENTES du catalogue ;
##   • il rafraîchit la colonne `fr` (la source) pour tous les textes, et RIEN d'autre : une colonne de langue
##     traduite (`en`, `es`…) est recopiée telle quelle, ligne pour ligne ;
##   • il ne retire jamais une ligne : une clé qui n'existe plus dans le code ne gêne personne, et une
##     traduction déjà faite n'est jamais perdue ;
##   • l'ordre des lignes suit la clé, l'ordre des colonnes suit le fichier : deux exécutions de suite donnent
##     le même fichier.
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
const FICHIER_DONNEES: String = "donnees.csv"
const FICHIER_INTERFACE: String = "interface.csv"
## La colonne des clés : Godot la reconnaît, c'est elle qui nomme la traduction.
const COLONNE_CLE: String = "keys"
## La colonne du texte français, la source. Elle n'est jamais lue par le jeu (le français vient du `.tres` et
## du code) : elle est là pour celui qui traduit.
const COLONNE_SOURCE: String = "fr"
## Les champs d'une fiche qui portent un texte lu par le joueur. Tout le reste d'un `.tres` est une RÈGLE
## (formule, identifiant, code d'élément) et ne se traduit pas.
const CHAMPS_DE_TEXTE: Array[String] = [
	"nom", "nom_affiche", "nom_inconnu", "nom_non_identifie",
	"description", "description_non_identifiee", "description_cachee",
]
## Les propriétés d'un nœud de scène qui portent un texte lu.
const PROPRIETES_D_ECRAN: Array[String] = ["text", "placeholder_text", "tooltip_text"]
## Les dossiers de scripts dont on extrait les chaînes : le moteur et les écrans, jamais les essais.
const DOSSIERS_DE_SCRIPTS: Array[String] = ["res://Engine", "res://Scenes"]


## ==============================================================================
## LE GESTE
## ==============================================================================

## Relit la source et réécrit les deux catalogues. Rend un rapport `{ donnees, interface, doublons, erreurs }` :
## `donnees` et `interface` comptent `{ ajoutees, rafraichies, total }` ; `doublons` liste les clés que deux
## fiches se disputent avec des textes DIFFÉRENTS (la première rencontrée gagne, l'autre est signalée).
static func ecrire() -> Dictionary:
	var rapport := {
		"donnees": { "ajoutees": 0, "rafraichies": 0, "total": 0 },
		"interface": { "ajoutees": 0, "rafraichies": 0, "total": 0 },
		"doublons": [] as Array[String],
		"erreurs": [] as Array[String],
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))

	var donnees := _lire_le_catalogue("%s/%s" % [DOSSIER, FICHIER_DONNEES], rapport)
	_collecter_les_donnees(donnees, rapport)
	_ecrire_le_catalogue("%s/%s" % [DOSSIER, FICHIER_DONNEES], donnees, rapport, "donnees")

	var interface := _lire_le_catalogue("%s/%s" % [DOSSIER, FICHIER_INTERFACE], rapport)
	_collecter_les_scenes(interface, rapport)
	_collecter_les_scripts(interface, rapport)
	_ecrire_le_catalogue("%s/%s" % [DOSSIER, FICHIER_INTERFACE], interface, rapport, "interface")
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
	var doublons: Array = rapport.get("doublons", [])
	if not doublons.is_empty():
		lignes.append("Doublons (même clé, textes différents) : %d" % doublons.size())
		for doublon in doublons.slice(0, 20):
			lignes.append("  · %s" % str(doublon))
	var erreurs: Array = rapport.get("erreurs", [])
	if not erreurs.is_empty():
		lignes.append("Erreurs : %d" % erreurs.size())
		for erreur in erreurs.slice(0, 20):
			lignes.append("  ! %s" % str(erreur))
	return "\n".join(lignes)


## ==============================================================================
## LES DEUX FAMILLES DE TEXTES
## ==============================================================================

## Les textes des fiches : on charge chaque `.tres` du catalogue, et pour chaque champ de texte qui porte
## quelque chose, on range la ligne (clé, source).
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
			if not _noter(catalogue, cle, texte, rapport):
				rapport["doublons"].append("%s : « %s » (%s)" % [cle, texte.substr(0, 40), chemin])


## Les textes des scènes : le `text` d'un `Label`, d'un `Button`, d'un `RichTextLabel`, les consignes et les
## infobulles. Godot les traduit tout seul (auto-traduction) dès que la clé est dans un catalogue : il n'y a
## donc rien à changer dans le code d'un écran pour qu'il suive la langue.
static func _collecter_les_scenes(catalogue: Dictionary, rapport: Dictionary) -> void:
	var motif := RegEx.new()
	motif.compile("(?m)^(?:%s) = \"((?:[^\"\\\\]|\\\\.)*)\"" % "|".join(PROPRIETES_D_ECRAN))
	for chemin in _fichiers_de("res://Scenes", "tscn"):
		var contenu := FileAccess.get_file_as_string(chemin)
		if contenu.is_empty():
			rapport["erreurs"].append("Scène illisible : %s" % chemin)
			continue
		for trouve in motif.search_all(contenu):
			# Le texte est gardé TEL QUEL, espaces compris : c'est exactement ce que le jeu cherchera.
			var texte := _des_echapper(trouve.get_string(1))
			if _est_un_texte_de_scene(texte):
				_noter(catalogue, texte, texte, rapport)


## Les textes des scripts : les chaînes littérales qui ressemblent à une phrase. Leurs COMMENTAIRES sont
## sautés — un commentaire se lit dans le code, jamais dans le jeu.
static func _collecter_les_scripts(catalogue: Dictionary, rapport: Dictionary) -> void:
	for dossier in DOSSIERS_DE_SCRIPTS:
		for chemin in _fichiers_de(dossier, "gd"):
			var source := FileAccess.get_file_as_string(chemin)
			if source.is_empty():
				rapport["erreurs"].append("Script illisible : %s" % chemin)
				continue
			for texte in _chaines_du_code(source):
				if _ressemble_a_une_phrase(texte):
					_noter(catalogue, texte, texte, rapport)


## Une ligne de plus dans le catalogue. Rend `false` quand la clé existe DÉJÀ avec un autre texte : la
## première rencontrée reste, l'appelant signale le doublon.
static func _noter(catalogue: Dictionary, cle: String, source: String, _rapport: Dictionary) -> bool:
	var lignes: Dictionary = catalogue["lignes"]
	if lignes.has(cle):
		var ligne: Dictionary = lignes[cle]
		var ancienne := str(ligne.get(COLONNE_SOURCE, ""))
		if not ancienne.is_empty() and ancienne != source:
			return false
		if ancienne != source:
			catalogue["changees"] = int(catalogue["changees"]) + 1
		ligne[COLONNE_SOURCE] = source
		return true
	var nouvelle := { COLONNE_CLE: cle, COLONNE_SOURCE: source }
	for entete in (catalogue["entetes"] as Array):
		if not nouvelle.has(entete):
			nouvelle[entete] = ""
	lignes[cle] = nouvelle
	catalogue["ajoutees"] = int(catalogue["ajoutees"]) + 1
	return true


## ==============================================================================
## LA LECTURE ET L'ÉCRITURE D'UN CATALOGUE
## ==============================================================================

## Un catalogue en mémoire : ses en-têtes (dans l'ordre du fichier), ses lignes par clé.
static func _lire_le_catalogue(chemin: String, rapport: Dictionary) -> Dictionary:
	var catalogue := {
		"entetes": [COLONNE_CLE, COLONNE_SOURCE] as Array,
		"lignes": {},
		"chemin": chemin,
		"ajoutees": 0,
		"changees": 0,
	}
	if not FileAccess.file_exists(chemin):
		return catalogue
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	if fichier == null:
		rapport["erreurs"].append("Catalogue illisible : %s" % chemin)
		return catalogue
	var entetes := Array(fichier.get_csv_line())
	if entetes.is_empty() or str(entetes[0]) != COLONNE_CLE:
		rapport["erreurs"].append("%s : la première colonne doit s'appeler « %s »" % [chemin, COLONNE_CLE])
		fichier.close()
		return catalogue
	for manquante in [COLONNE_CLE, COLONNE_SOURCE]:
		if not entetes.has(manquante):
			entetes.append(manquante)
	catalogue["entetes"] = entetes
	while not fichier.eof_reached():
		var champs := fichier.get_csv_line()
		if champs.is_empty() or champs[0].is_empty():
			continue
		var ligne := {}
		for i in entetes.size():
			ligne[str(entetes[i])] = str(champs[i]) if i < champs.size() else ""
		(catalogue["lignes"] as Dictionary)[str(champs[0])] = ligne
	fichier.close()
	return catalogue


static func _ecrire_le_catalogue(chemin: String, catalogue: Dictionary, rapport: Dictionary, famille: String) -> void:
	var entetes: Array = catalogue["entetes"]
	var lignes: Dictionary = catalogue["lignes"]
	var cles: Array = lignes.keys()
	cles.sort()
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	if fichier == null:
		rapport["erreurs"].append("Impossible d'écrire %s" % chemin)
		return
	fichier.store_csv_line(PackedStringArray(entetes.map(func(entete: Variant) -> String: return str(entete))))
	for cle in cles:
		var ligne: Dictionary = lignes[cle]
		var champs := PackedStringArray()
		for entete in entetes:
			champs.append(str(ligne.get(str(entete), "")))
		fichier.store_csv_line(champs)
	fichier.close()
	var compte: Dictionary = rapport[famille]
	compte["total"] = cles.size()
	compte["ajoutees"] = int(catalogue["ajoutees"])
	compte["rafraichies"] = int(catalogue["changees"])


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
