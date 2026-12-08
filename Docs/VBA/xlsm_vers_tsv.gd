extends RefCounted

## Convertit une feuille d'un classeur .xlsm en fichier tabulé (TSV).
##
## Un .xlsm est une archive ZIP de XML : la feuille « Power data » du classeur d'origine
## est donc lisible sans Excel, et sans rien installer. Utilisé depuis Ziva par
## execute_script :
##
##     var outil = load("res://Docs/VBA/xlsm_vers_tsv.gd")
##     print(outil.convertir("res://Docs/VBA/CampaignPS4.xlsm", "Power data",
##                           "res://Docs/VBA/power_data.tsv"))
##
## Les tubes sont préférés aux virgules : les cases de ce classeur contiennent des listes
## séparées par des virgules (« Magic barrier,Reinforce,Deban ») qu'un CSV abîmerait.
## Les formules sont ignorées, seule la valeur calculée est reprise.

const FEUILLES: String = "xl/workbook.xml"
const RELATIONS: String = "xl/_rels/workbook.xml.rels"
const CHAINES: String = "xl/sharedStrings.xml"


## Convertit la feuille demandée et renvoie un compte rendu lisible
static func convertir(xlsm: String, nom_feuille: String, sortie: String, apercu: int = 4) -> String:
	var archive := ZIPReader.new()
	var erreur := archive.open(xlsm)
	if erreur != OK:
		return "Ouverture impossible (%s) : %s" % [xlsm, error_string(erreur)]

	var chemins := _feuilles(archive)
	if not chemins.has(nom_feuille):
		return "Feuille « %s » inconnue. Disponibles : %s" % [nom_feuille, ", ".join(chemins.keys())]

	var partagees := _chaines_partagees(archive)
	var grille := _lire_feuille(archive, chemins[nom_feuille], partagees)
	archive.close()

	var rapport := "%s : %d lignes, %d colonnes → %s" % [
		nom_feuille, grille.lignes, grille.colonnes, sortie
	]
	rapport += _ecrire(grille, sortie)
	rapport += _previsualiser(grille, apercu)
	return rapport


## Convertit la feuille et renvoie directement la grille (utile pour inspecter sans écrire)
static func grille(xlsm: String, nom_feuille: String) -> Dictionary:
	var archive := ZIPReader.new()
	if archive.open(xlsm) != OK:
		return {}
	var chemins := _feuilles(archive)
	if not chemins.has(nom_feuille):
		archive.close()
		return {}
	var grille := _lire_feuille(archive, chemins[nom_feuille], _chaines_partagees(archive))
	archive.close()
	return grille


## { nom de feuille : chemin XML } d'après le classeur et ses relations
static func _feuilles(archive: ZIPReader) -> Dictionary:
	var cibles := {}
	var relations := _analyser(archive.read_file(RELATIONS))
	for relation in _liste(_trouver(relations.get("racine", {}), "Relationship")):
		var type := str(relation.get("Type", ""))
		if type.ends_with("/worksheet"):
			cibles[str(relation.get("Id", ""))] = "xl/" + str(relation.get("Target", ""))

	var resultat := {}
	var classeur := _analyser(archive.read_file(FEUILLES))
	for feuille in _liste(_trouver(classeur.get("racine", {}), "sheet")):
		var identifiant := ""
		for cle in feuille.keys():
			# Le lien vers le fichier de la feuille s'appelle « r:id » dans ce classeur
			var nom := str(cle)
			if nom.ends_with(":id") or nom.ends_with("}id") or nom == "id":
				identifiant = str(feuille[cle])
		resultat[str(feuille.get("name", ""))] = cibles.get(identifiant, "")
	return resultat


## Le texte des cellules est stocké à part, indexé par un numéro
static func _chaines_partagees(archive: ZIPReader) -> PackedStringArray:
	var textes := PackedStringArray()
	if not archive.file_exists(CHAINES):
		return textes

	var analyse := _analyser(archive.read_file(CHAINES))
	for element in _liste(_trouver(analyse.get("racine", {}), "si")):
		textes.append(_texte(element))
	return textes


## Lit une feuille : { "lignes": n, "colonnes": n, "cases": { ligne: { colonne: texte } } }
static func _lire_feuille(archive: ZIPReader, chemin: String, partagees: PackedStringArray) -> Dictionary:
	var analyse := _analyser(archive.read_file(chemin))
	var cases := {}
	var lignes := 0
	var colonnes := 0

	for ligne in analyse.get("lignes", {}):
		var numero := int(ligne.get("r", 0))
		lignes = maxi(lignes, numero)
		var contenu := {}
		for cellule in ligne.get("c", []):
			var indice := _index_colonne(str(cellule.get("r", "")))
			colonnes = maxi(colonnes, indice)
			var type := str(cellule.get("t", ""))
			var brut := _texte(cellule.get("v", {}))
			var valeur := ""
			if type == "s":
				# Un texte est stocké à part : la cellule ne porte que son numéro
				var reference := int(brut) if not brut.is_empty() else -1
				valeur = str(partagees[reference]) if reference >= 0 and reference < partagees.size() else ""
			elif type == "inlineStr":
				valeur = _texte(cellule.get("is", {}))
			else:
				valeur = brut
			contenu[indice] = valeur.replace("\n", " ").replace("\t", " ")
		cases[numero] = contenu

	return { "lignes": lignes, "colonnes": colonnes + 1, "cases": cases }


static func _ecrire(grille: Dictionary, sortie: String) -> String:
	var fichier := FileAccess.open(sortie, FileAccess.WRITE)
	if fichier == null:
		return "\nÉcriture impossible : %s" % error_string(FileAccess.get_open_error())

	var cases: Dictionary = grille.get("cases", {})
	for numero in range(1, int(grille.get("lignes", 0)) + 1):
		var contenu: Dictionary = cases.get(numero, {})
		var morceaux := PackedStringArray()
		for colonne in range(int(grille.get("colonnes", 0))):
			morceaux.append(str(contenu.get(colonne, "")))
		fichier.store_line("\t".join(morceaux))
	fichier.close()
	return ""


static func _previsualiser(grille: Dictionary, combien: int) -> String:
	var cases: Dictionary = grille.get("cases", {})
	var rendu := "\n"
	for numero in range(1, mini(combien, int(grille.get("lignes", 0))) + 1):
		var contenu: Dictionary = cases.get(numero, {})
		var morceaux := PackedStringArray()
		for colonne in range(int(grille.get("colonnes", 0))):
			morceaux.append(str(contenu.get(colonne, "")))
		var ligne := "\t".join(morceaux)
		rendu += "L%d | %s\n" % [numero, ligne.substr(0, 400)]
	return rendu


## « C12 » → 2 (indice de colonne, base 0)
static func _index_colonne(reference: String) -> int:
	var indice := 0
	for i in range(reference.length()):
		var caractere := reference[i]
		if caractere < "A" or caractere > "Z":
			break
		indice = indice * 26 + (character_code(caractere) - 64)
	return indice - 1


static func character_code(caractere: String) -> int:
	return caractere.unicode_at(0)


## Analyse un XML en dictionnaire imbriqué : { "racine": {...}, "lignes": [...] }
## Les attributs deviennent des clés, un texte devient la clé "texte", et les enfants de
## même nom s'accumulent dans un tableau.
static func _analyser(donnees: PackedByteArray) -> Dictionary:
	var analyseur := XMLParser.new()
	analyseur.open_buffer(donnees)

	var racine := {}
	var courant := racine
	var pile: Array[Dictionary] = []
	var dernier: Dictionary = {}

	while analyseur.read() == OK:
		match analyseur.get_node_type():
			XMLParser.NODE_ELEMENT:
				var noeud := { "nom": analyseur.get_node_name() }
				for i in range(analyseur.get_attribute_count()):
					noeud[analyseur.get_attribute_name(i)] = analyseur.get_attribute_value(i)
				var enfants: Variant = courant.get(noeud.nom, [])
				if enfants is Array:
					enfants.append(noeud)
				else:
					enfants = [enfants, noeud]
				courant[noeud.nom] = enfants
				# Une balise auto-fermante (« <sheet .../> ») n'émet PAS de fin d'élément :
				# ne pas l'empiler, sinon tout ce qui suit s'imbriquerait dedans.
				if not analyseur.is_empty():
					pile.append(courant)
					courant = noeud
				dernier = noeud

			XMLParser.NODE_TEXT:
				var texte := analyseur.get_node_data()
				if not texte.strip_edges().is_empty():
					dernier["texte"] = str(dernier.get("texte", "")) + texte

			XMLParser.NODE_ELEMENT_END:
				if not pile.is_empty():
					courant = pile.pop_back()

	var resultat := { "racine": racine }
	# Les lignes sont déjà un tableau sous sheetData : rien à aplatir
	var donnees_feuille: Variant = _premier(_trouver(racine, "sheetData"))
	var lignes: Array = []
	if donnees_feuille is Dictionary:
		lignes = _liste(donnees_feuille.get("row", []))
	resultat["lignes"] = lignes
	return resultat


## Le premier élément d'une liste de nœuds : l'analyseur range toujours les enfants dans un
## tableau, même quand il n'y en a qu'un seul
static func _premier(valeur: Variant) -> Variant:
	if valeur is Array:
		return valeur[0] if valeur.size() > 0 else null
	return valeur


## Cherche une clé où qu'elle soit dans l'arbre (les enfants sont rangés sous leur parent,
## donc « sheet » vit sous « sheets » et « Relationship » sous « Relationships »)
static func _trouver(noeud: Variant, cle: String) -> Variant:
	if noeud is Dictionary:
		if noeud.has(cle):
			return noeud[cle]
		for valeur in noeud.values():
			var trouve: Variant = _trouver(valeur, cle)
			if trouve != null:
				return trouve
	elif noeud is Array:
		for element in noeud:
			var trouve: Variant = _trouver(element, cle)
			if trouve != null:
				return trouve
	return null


## Ramène un résultat de recherche à un tableau, pour pouvoir le parcourir sans se poser
## la question du nombre d'éléments trouvés
static func _liste(valeur: Variant) -> Array:
	if valeur == null:
		return []
	if valeur is Array:
		return valeur
	return [valeur]


## Aplatit un noeud (ou un tableau de noeuds) en tableau, avec une clé unique
static func _aplatir(noeud: Variant, cle: String) -> Array:
	var liste : Array = []
	if noeud is Array:
		for element in noeud:
			liste.append_array(_aplatir(element, cle))
	elif noeud is Dictionary:
		var enfants: Variant = noeud.get(cle, [])
		var resultat: Dictionary = noeud.duplicate()
		resultat[cle] = enfants if enfants is Array else [enfants]
		liste.append(resultat)
	return liste


## Texte complet d'un noeud (concatène tous les <t> enfants, y compris les fragments <r>)
static func _texte(noeud: Variant) -> String:
	if noeud is String:
		return noeud
	if noeud is Array:
		var textes := ""
		for element in noeud:
			textes += _texte(element)
		return textes
	if noeud is Dictionary:
		if noeud.has("texte"):
			return str(noeud["texte"])
		var rendu := ""
		for cle in ["t", "r", "si", "is"]:
			if noeud.has(cle):
				rendu += _texte(noeud[cle])
		return rendu
	return ""
