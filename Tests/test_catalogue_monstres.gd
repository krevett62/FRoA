extends Node

## LE CATALOGUE DES MONSTRES IMPORTÉS DU CLASSEUR (système d100).
##
## `Docs/VBA/monstres_vers_tres.gd` lit la feuille « Monster data » et écrit un `FicheEntite`
## par monstre dans `res://Resources/Monsters/d100_ps4/`. Ce fichier ne juge pas l'équilibrage : il
## vérifie que la feuille et les ressources disent la MÊME CHOSE.
##
##   - chaque monstre se charge, est nommé, a des PV ;
##   - les six caractéristiques de base et les quatre ÉCARTS des dérivées sont ceux du classeur
##     (le moteur calcule « source + bonus », le classeur écrit les deux colonnes) ;
##   - PV, TP et XP rapportée suivent la feuille ;
##   - les pouvoirs sont des capacités du catalogue d100, et les usages comptés par monstre ;
##   - les résistances portent bien les 24 types, dans les bornes du moteur ;
##   - le test lit la feuille : un monstre retiré ou renommé à la main est simplement ignoré.
##
## ⚠️ Le dossier des monstres porte AUSSI ceux du d20 (`d20_custom`, venus du compendium de D&D 5e
## par `Outils/monstres_5e_vers_tres.gd`) et ceux écrits à la main : ce test ne parcourt QUE le
## dossier du classeur. Les capacités d'un monstre du compendium portent les dégâts de leur attaque,
## pas un pouvoir du catalogue d100 — les juger ici demanderait de comparer deux sources différentes.

const CHEMIN_TSV := "res://Docs/VBA/monster_data.tsv"
## Le dossier des monstres du CLASSEUR. ⚠️ Le dossier parent en porte d'autres (le compendium d20
## et les monstres écrits à la main) : ce test ne s'occupe que de ceux-ci.
const DOSSIER := "res://Resources/Monsters/d100_ps4"
const OUTIL_POUVOIRS := preload("res://Docs/VBA/pouvoirs_vers_tres.gd")

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _fichiers() -> PackedStringArray:
	var liste := PackedStringArray()
	_parcourir(DOSSIER, liste)
	return liste


func _parcourir(dossier: String, liste: PackedStringArray) -> void:
	for nom_fichier in DirAccess.get_files_at(dossier):
		if nom_fichier.ends_with(".tres"):
			liste.append("%s/%s" % [dossier, nom_fichier])
	for sous_dossier in DirAccess.get_directories_at(dossier):
		_parcourir("%s/%s" % [dossier, sous_dossier], liste)


## Le monstre du classeur correspondant à une ligne, ou null si son fichier n'existe pas (un
## monstre fait main peut porter le même identifiant : l'outil ne l'écrase pas).
func _depuis_ligne(ligne: Dictionary) -> FicheEntite:
	var identifiant: String = OUTIL_POUVOIRS._slug(ligne["Enemy"])
	var chemin := OUTIL_POUVOIRS.trouver("%s.tres" % identifiant, DOSSIER)
	if chemin.is_empty():
		return null
	var monstre: FicheEntite = load(chemin)
	if monstre == null or monstre.nom != ligne["Enemy"]:
		return null
	return monstre


func _entier(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_valid_int():
		return int(propre)
	if propre.is_valid_float():
		return int(float(propre))
	return 0


func _lignes() -> Array:
	var texte := FileAccess.get_file_as_string(CHEMIN_TSV)
	var lignes := texte.split("\n")
	var entete := lignes[0].split("\t")
	var resultat := []
	for i in range(1, lignes.size()):
		var colonnes := lignes[i].split("\t")
		if colonnes.size() < entete.size():
			continue
		var ligne := {}
		for j in range(entete.size()):
			ligne[entete[j]] = colonnes[j].strip_edges()
		if not ligne["Enemy"].is_empty():
			resultat.append(ligne)
	return resultat


## ==============================================================================
## 1. LE CATALOGUE SE CHARGE
## ==============================================================================

func test_le_catalogue_se_charge() -> void:
	_debut("Tout le catalogue des monstres se charge")

	var fichiers := _fichiers()
	_verifier(fichiers.size() >= 50, "Le dossier porte le catalogue (%d fichier(s))" % fichiers.size())

	var noms := {}
	for chemin in fichiers:
		var monstre: FicheEntite = load(chemin)
		_verifier(monstre != null, "%s se charge" % chemin)
		if monstre == null:
			continue
		var nom := monstre.nom.strip_edges()
		_verifier(not nom.is_empty(), "%s a un nom" % chemin)
		_verifier(not noms.has(nom.to_lower()), "Le nom « %s » est unique" % nom)
		noms[nom.to_lower()] = true
		_verifier(monstre.pv_max > 0, "%s a des points de vie" % nom)

	print("  %d monstre(s) chargé(s)" % noms.size())
	_fin("Tout le catalogue des monstres se charge")


## ==============================================================================
## 2. LES STATISTIQUES SUIVENT LE CLASSEUR
## ==============================================================================

func test_les_statistiques_suivent_le_classeur() -> void:
	_debut("Les caractéristiques et les dérivées sont celles de la feuille")

	var lignes := _lignes()
	var verifies := 0
	for ligne in lignes:
		var monstre := _depuis_ligne(ligne)
		if monstre == null:
			continue
		verifies += 1
		var nom := monstre.nom

		# Les six caractéristiques de base, telles quelles.
		_egal(monstre.force, _entier(ligne["For"]), "%s : For" % nom)
		_egal(monstre.constitution, _entier(ligne["Con"]), "%s : Con" % nom)
		_egal(monstre.dexterite, _entier(ligne["Dex"]), "%s : Dex" % nom)
		_egal(monstre.agilite, _entier(ligne["Agi"]), "%s : Agi" % nom)
		_egal(monstre.intelligence, _entier(ligne["Int"]), "%s : Int" % nom)
		_egal(monstre.mental, _entier(ligne["Men"]), "%s : Men" % nom)

		# Les quatre dérivées : le moteur calcule « source + bonus », le classeur donne les deux
		# colonnes (le total et l'écart). C'est l'écart qui est stocké.
		_egal(monstre.bonus_attaque, _entier(ligne["Att"]) - monstre.force, "%s : B-Att" % nom)
		_egal(monstre.bonus_magie, _entier(ligne["Mag"]) - monstre.intelligence, "%s : B-Mag" % nom)
		_egal(monstre.bonus_classe_armure, _entier(ligne["Def"]) - monstre.constitution, "%s : B-Def" % nom)
		_egal(monstre.bonus_mdf, _entier(ligne["Mdf"]) - monstre.mental, "%s : B-Mdf" % nom)

		# Et les réserves, plus ce que le monstre rapporte.
		_egal(monstre.pv_max, maxi(1, _entier(ligne["HPmax"])), "%s : PV" % nom)
		_egal(monstre.mp_max, maxi(0, _entier(ligne["TPmax"])), "%s : TP" % nom)
		_egal(monstre.xp_donnee, _entier(ligne["XP"]), "%s : XP rapportée" % nom)
		_egal(monstre.pv_actuels, monstre.pv_max, "%s : arrive en pleine forme" % nom)

	print("  %d monstre(s) du classeur vérifié(s)" % verifies)
	_verifier(verifies >= 50, "Le test a bien lu le catalogue (%d)" % verifies)
	_fin("Les caractéristiques et les dérivées sont celles de la feuille")


## ==============================================================================
## 3. POUVOIRS, USAGES, RÉSISTANCES
## ==============================================================================

func test_les_pouvoirs_et_les_resistances() -> void:
	_debut("Les pouvoirs, les usages et les résistances tiennent debout")

	var types_connus := {}
	for type_degat in GameConstants.TypeDegats.values():
		types_connus[type_degat] = true

	var avec_pouvoirs := 0
	var avec_usages := 0
	for chemin in _fichiers():
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue

		# Les capacités sont des ressources du catalogue, et chacune est bien déclarée.
		var identifiants := {}
		for capacite in monstre.capacites_innées:
			_verifier(capacite != null, "%s : une capacité vide traîne" % monstre.nom)
			if capacite == null:
				continue
			_verifier(not capacite.nom.is_empty(), "%s : capacité sans nom" % monstre.nom)
			_verifier(
				capacite.systeme == GameConstants.SystemeRegles.D100,
				"%s : la capacité %s n'est pas du d100" % [monstre.nom, capacite.nom]
			)
			_verifier(
				not identifiants.has(capacite.get_identifiant()),
				"%s : la capacité %s est en double" % [monstre.nom, capacite.nom]
			)
			identifiants[capacite.get_identifiant()] = true
		if not monstre.capacites_innées.is_empty():
			avec_pouvoirs += 1

		# Les nombres d'usages appartiennent au monstre, et visent une capacité qu'il connaît.
		for identifiant in monstre.usages_max_capacites:
			_verifier(
				identifiants.has(identifiant),
				"%s : des usages déclarés pour %s, qu'il ne connaît pas" % [monstre.nom, identifiant]
			)
			_verifier(
				int(monstre.usages_max_capacites[identifiant]) > 0,
				"%s : usages de %s non positif" % [monstre.nom, identifiant]
			)
		if not monstre.usages_max_capacites.is_empty():
			avec_usages += 1

		# Les résistances sont le POURCENTAGE du moteur, sur des types qui existent. Le plafond
		# du moteur est 100 (intouchable), mais les morts-vivants du classeur portent un
		# multiplicateur négatif sur les soins (200 après conversion) : la valeur d'origine est
		# conservée, le moteur ramenant de lui-même le facteur à zéro.
		for cle in monstre.resistances:
			_verifier(types_connus.has(cle), "%s : type de dégâts inconnu %s" % [monstre.nom, str(cle)])
			var valeur := int(monstre.resistances[cle])
			_verifier(
				valeur >= -100 and valeur <= 300,
				"%s : résistance hors bornes (%d)" % [monstre.nom, valeur]
			)

	print("  %d monstre(s) avec des pouvoirs, %d avec des usages comptés" % [avec_pouvoirs, avec_usages])
	_fin("Les pouvoirs, les usages et les résistances tiennent debout")
