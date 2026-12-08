extends RefCounted

## IMPORT DES RENCONTRES DU CLASSEUR (d100).
##
## Lit `Docs/VBA/encounter_data.tsv` (feuille « Encounter data », extraite par
## `xlsm_vers_tsv.gd`) et écrit UNE table de rencontres (`TableDonjon`) dans
## `res://Resources/Encounters/d100_ps4/` : ses `rencontres_possibles` portent les rencontres
## PRÉ-FABRIQUÉES du classeur, et `groupes_monstres = "1d1"` — on tire UNE rencontre, elle
## contient déjà ses créatures.
##
## ⚠️ LES DEUX FAÇONS DE FAIRE UNE RENCONTRE COHABITENT (voir TableDonjon) :
##   1. LA TABLE DE MONSTRES : des entrées et `groupes_monstres` = le nombre de tirages, qui
##      COMPOSE la rencontre — c'est ce que font les tables écrites à la main ;
##   2. LES GROUPES PRÉ-FABRIQUÉS (ce classeur) : chaque entrée est un groupe complet avec sa
##      PLAGE DE NIVEAUX, et on en tire UNE, filtrée par le niveau
##      (`TableDonjon.tirer_rencontre(niveau)`).
##
## COLONNES
##   Encounter            → nom de la rencontre (gardé dans l'entrée)
##   Niv                  → « niveau », le niveau global de la rencontre
##   Name1..Name6         → les monstres, retrouvés dans Resources/Monsters (tous sous-dossiers)
##   Num1..Num6           → leur NOMBRE : un entier ou une expression de dés (« 1d3 »). On garde
##                          les deux bornes (« min »/« max ») : c'est ce que le moteur tire.
##   distance1..6         → la DISTANCE du groupe en combat (1 mêlée, 2 moyenne, 3 longue).
##                          ⚠️ Colonne À AJOUTER au classeur : sans elle, c'est la distance
##                          préférée du monstre qui s'applique (FicheEntite.distance).
##   MinLvl / MaxLvl      → la plage de niveaux qui rend la rencontre tirable
##   RandomVal            → le POIDS du tirage entre rencontres possibles
##   Type / Script        → du VBA : recensés, jamais devinés
##
## Le résultat est UN SEUL fichier : c'est une table, pas un catalogue d'objets. Le relancer
## RÉÉCRIT ce fichier (il appartient à l'outil) ; dupliquez-le pour le retoucher à la main.

const CHEMIN_TSV := "res://Docs/VBA/encounter_data.tsv"
const DOSSIER_SORTIE := "res://Resources/Encounters/d100_ps4"
const FICHIER_SORTIE := "rencontres_classeur.tres"
const NB_EMPLACEMENTS := 6

const OUTIL_POUVOIRS := preload("res://Docs/VBA/pouvoirs_vers_tres.gd")


## Importe toute la feuille. Renvoie un compte rendu :
## { "entrees": Array[Dictionary], "notes": ..., "erreurs": ..., "recenses": ... }
static func importer(apercu: int = 0) -> Dictionary:
	var entrees: Array[Dictionary] = []
	var notes := PackedStringArray()
	var erreurs := PackedStringArray()
	var recenses := {}

	var texte := FileAccess.get_file_as_string(CHEMIN_TSV)
	if texte.is_empty():
		erreurs.append("Feuille introuvable : %s" % CHEMIN_TSV)
		return _rapport(entrees, notes, erreurs, recenses)

	var lignes := texte.split("\n")
	var entete := lignes[0].split("\t")
	var sans_distance := false
	for i in range(1, lignes.size()):
		var colonnes := lignes[i].split("\t")
		if colonnes.size() < entete.size():
			continue
		var ligne := {}
		for j in range(entete.size()):
			ligne[entete[j]] = colonnes[j].strip_edges()
		if str(ligne.get("Encounter", "")).is_empty():
			continue
		if not ligne.has("distance1"):
			sans_distance = true
		var entree := _fabriquer(ligne, notes, erreurs, recenses)
		if not entree.is_empty():
			entrees.append(entree)

	var table := TableDonjon.new()
	table.rencontres_possibles = entrees
	# UNE rencontre : le classeur donne déjà des groupes complets.
	table.groupes_monstres = "1d1"
	DirAccess.make_dir_recursive_absolute(DOSSIER_SORTIE)
	var chemin := "%s/%s" % [DOSSIER_SORTIE, FICHIER_SORTIE]
	var resultat := ResourceSaver.save(table, chemin)
	if resultat != OK:
		erreurs.append("Échec d'écriture de la table (%d)" % resultat)
	elif apercu > 0:
		for entree in entrees.slice(0, apercu):
			notes.append("exemple : %s" % _resume(entree))
	if sans_distance:
		recenses["distance1..6"] = { "la colonne n'existe pas encore" : true }
	return _rapport(entrees, notes, erreurs, recenses)


## Une entrée de `rencontres_possibles` : une rencontre du classeur, prête à être tirée.
static func _fabriquer(ligne: Dictionary, notes: PackedStringArray,
	erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	var groupes: Array[Dictionary] = []
	for emplacement in range(1, NB_EMPLACEMENTS + 1):
		var nom_monstre := str(ligne.get("Name%d" % emplacement, "")).strip_edges()
		if nom_monstre.is_empty():
			continue
		var fiche := _monstre(nom_monstre, erreurs)
		if fiche == null:
			continue
		var bornes := _bornes(str(ligne.get("Num%d" % emplacement, "")))
		groupes.append({
			"fiche": fiche,
			"min": bornes.x,
			"max": bornes.y,
			"distance": _distance(ligne, emplacement, fiche)
		})
	if groupes.is_empty():
		return {}

	# Ce que le VBA gardait pour sa génération aléatoire : recensé, jamais deviné.
	for colonne in ["Type", "Script"]:
		var valeur := str(ligne.get(colonne, ""))
		if not valeur.is_empty():
			_recenser(recenses, colonne, valeur)

	return {
		"nom": str(ligne["Encounter"]),
		"niveau": maxi(1, _entier(str(ligne.get("Niv", "1")))),
		"minlvl": _entier(str(ligne.get("MinLvl", "0"))),
		"maxlvl": _entier(str(ligne.get("MaxLvl", "0"))),
		"poids": maxi(1, _entier(str(ligne.get("RandomVal", "1")))),
		"groupes": groupes
	}


## ==============================================================================
## OUTILS
## ==============================================================================

## Coquilles du classeur : le nom tel qu'il est écrit dans la feuille des rencontres → le nom du
## monstre à chercher. La correction est ici, visible, plutôt que devinée à chaque import.
## « Tarentella » n'existe pas dans la feuille des monstres : c'est Tarantella.
const COQUILLES := {"tarentella": "Tarantella"}


## Le nom peut arriver avec ou sans le préfixe « PS4- » du classeur (celui des monstres pas
## encore retouchés) : l'import des monstres l'enlève, on essaie donc le nom tel quel puis préfixé.
static func _monstre(nom: String, erreurs: PackedStringArray) -> FicheEntite:
	var corrige: String = COQUILLES.get(nom.to_lower(), nom)
	var slug: String = OUTIL_POUVOIRS._slug(corrige)
	for candidat in [slug, "ps4_%s" % slug]:
		var chemin := OUTIL_POUVOIRS.trouver("%s.tres" % candidat, "res://Resources/Monsters")
		if not chemin.is_empty():
			return load(chemin)
	erreurs.append("monstre introuvable : « %s » (essayé aussi « ps4_%s »)" % [corrige, slug])
	return null


## « 3 » → 3 et 3 ; « 1d3 » → 1 et 3 : le moteur tire entre les deux bornes.
static func _bornes(valeur: String) -> Vector2i:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_empty():
		return Vector2i(1, 1)
	if propre.is_valid_int():
		var fixe := maxi(1, int(propre))
		return Vector2i(fixe, fixe)
	var borne_min := maxi(1, int(DiceUtils.get_value(propre, false)))
	var borne_max := maxi(1, int(DiceUtils.get_value(propre, true)))
	return Vector2i(borne_min, maxi(borne_min, borne_max))


## La distance du groupe : la colonne « distanceN » du classeur si elle existe, sinon la
## préférence du monstre (FicheEntite.distance).
static func _distance(ligne: Dictionary, emplacement: int, fiche: FicheEntite) -> int:
	var brut := str(ligne.get("distance%d" % emplacement, "")).strip_edges()
	if brut.is_empty():
		return fiche.distance
	return clampi(_entier(brut), GameConstants.Distance.CLOSE, GameConstants.Distance.LONG)


static func _entier(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_valid_int():
		return int(propre)
	if propre.is_valid_float():
		return int(float(propre))
	return 0


static func _recenser(recenses: Dictionary, colonne: String, valeur: String) -> void:
	if valeur.is_empty():
		return
	if not recenses.has(colonne):
		recenses[colonne] = {}
	var vus: Dictionary = recenses[colonne]
	vus[valeur] = true


static func _resume(entree: Dictionary) -> String:
	var morceaux := PackedStringArray()
	for groupe in entree["groupes"]:
		var fiche: FicheEntite = groupe["fiche"]
		morceaux.append("%s ×%d-%d (dist %d)" % [fiche.nom, groupe["min"], groupe["max"], groupe["distance"]])
	return "%s [niv %d, %d-%d, poids %d] : %s" % [
		entree["nom"], entree["niveau"], entree["minlvl"], entree["maxlvl"],
		entree["poids"], " + ".join(morceaux)
	]


static func _rapport(entrees: Array[Dictionary], notes: PackedStringArray,
	erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	return { "entrees": entrees, "notes": notes, "erreurs": erreurs, "recenses": recenses }
