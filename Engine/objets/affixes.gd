class_name Affixes
extends RefCounted

## Catalogue des préfixes et suffixes, et générateur d'objets enrichis.
##
## Le catalogue est le dossier : chaque affixe est une `FicheAffixe` déposée dans `dossier`, l'identifiant
## étant le nom du fichier.
##
## Pas de cache, et c'est voulu : la liste est relue à chaque appel, sinon elle deviendrait fausse dès qu'un
## test change de dossier — comme `DefinitionsRegions`.
##
## Rien dans le jeu n'appelle ce fichier aujourd'hui : c'est une PRÉPARATION. Un butin n'aura qu'à appeler
## `enrichir()`.

const DOSSIER_AFFIXES: String = "res://Resources/Affixes"

## Le dossier réellement lu. Modifiable, comme `DefinitionsRegions.dossier_regions` et
## `GameState.dossier_sauvegardes` : un test fabrique ainsi ses propres affixes dans un dossier à lui.
static var dossier: String = DOSSIER_AFFIXES


## ==============================================================================
## LE CATALOGUE
## ==============================================================================

## Tous les affixes du dossier, par ordre d'identifiant — l'identifiant est unique, lui.
static func get_tous() -> Array[FicheAffixe]:
	var affixes: Array[FicheAffixe] = []
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		# On ignore ce qui n'est pas un affixe, sans erreur : le dossier peut contenir une sauvegarde égarée
		# ou un essai. Une affectation typée lèverait une erreur d'exécution et emporterait toute la liste.
		var charge := load(chemin)
		if charge is FicheAffixe:
			affixes.append(charge)
	affixes.sort_custom(func(a, b): return a.id < b.id)
	return affixes


## Les préfixes du dossier : ceux qui se posent DEVANT le nom (voir GameConstants.TypeAffixe).
static func get_prefixes() -> Array[FicheAffixe]:
	return _de_type(GameConstants.TypeAffixe.PREFIXE)


## Les suffixes du dossier : ceux qui se posent DERRIÈRE le nom.
static func get_suffixes() -> Array[FicheAffixe]:
	return _de_type(GameConstants.TypeAffixe.SUFFIXE)


static func _de_type(type: GameConstants.TypeAffixe) -> Array[FicheAffixe]:
	var liste: Array[FicheAffixe] = []
	for affixe in get_tous():
		if affixe.type == type:
			liste.append(affixe)
	return liste


## Les candidats pour un objet : ceux qui peuvent tomber sur lui — son type d'objet, son niveau et son poids
## (voir `FicheAffixe.peut_tomber_sur`, le seul filtre) — et dont la rareté ne dépasse pas le plafond.
##
## Le plafond relie les affixes aux tables de butin : une table « commune » passe COMMUN, une « légendaire »
## passe LEGENDAIRE (le défaut, qui ne filtre rien).
static func get_candidats(
	item: FicheItem,
	niveau: int = 0,
	rarete_max: GameConstants.Rarete = GameConstants.Rarete.LEGENDAIRE
) -> Array[FicheAffixe]:
	var candidats: Array[FicheAffixe] = []
	for affixe in get_tous():
		if affixe.rarete > rarete_max:
			continue
		if not affixe.peut_tomber_sur(item, niveau):
			continue
		candidats.append(affixe)
	return candidats


## ==============================================================================
## FABRIQUER UN OBJET ENRICHI
## ==============================================================================

## Enrichit un objet : rend un EXEMPLAIRE À LUI, portant jusqu'à `GameConstants.AFFIXES_MAX_PAR_OBJET`
## affixes — un préfixe et un suffixe, jamais deux fois le même côté.
##
## L'objet reçu n'est jamais modifié : la copie se fait dans `enrichir_avec_journal`, à un seul endroit, sinon
## enrichir l'épée du catalogue la changerait pour tout le jeu.
##
## `combien` est une expression de dés (« 1d1 », « 1d3 »), et un 0 rend l'objet tel quel. `rarete_max` se lit
## comme la rareté de la table de butin qui appelle.
static func enrichir(
	item: FicheItem,
	niveau: int = 0,
	rarete_max: GameConstants.Rarete = GameConstants.Rarete.LEGENDAIRE,
	combien: String = "1d1"
) -> FicheItem:
	return enrichir_avec_journal(item, niveau, rarete_max, combien).get("item", null) as FicheItem


## La même chose, avec son journal : `{ "item": FicheItem, "affixes": Array[FicheAffixe],
## "logs": Array[String] }`.
##
## C'est ici que la copie se fait : `duplicate(true)`, une copie PROFONDE, pour que les listes de
## l'exemplaire — ses capacités, ses pouvoirs — ne soient pas partagées avec la fiche du catalogue.
static func enrichir_avec_journal(
	item: FicheItem,
	niveau: int = 0,
	rarete_max: GameConstants.Rarete = GameConstants.Rarete.LEGENDAIRE,
	combien: String = "1d1"
) -> Dictionary:
	if item == null:
		return {
			"item": null,
			"affixes": [] as Array[FicheAffixe],
			"logs": [Traduction.texte("OBJET_ENRICHIR_AUCUN_TEXT")],
		}

	var journal: Array[String] = []
	var exemplaire := item.duplicate(true) as FicheItem
	var poses: Array[FicheAffixe] = []
	var a_poser := mini(maxi(0, DiceUtils.get_value(combien)), GameConstants.AFFIXES_MAX_PAR_OBJET)

	while poses.size() < a_poser:
		var candidats := _candidats_libres(exemplaire, niveau, rarete_max, poses)
		if candidats.is_empty():
			break
		var affixe := _tirer(candidats)
		if affixe == null:
			break
		_poser(exemplaire, affixe, journal)
		poses.append(affixe)

	# Le nom se compose après le reste, et dans l'ordre des côtés : les préfixes d'abord, puis les suffixes.
	# Jamais dans l'ordre du hasard — sinon un objet à deux affixes ne s'appellerait pas toujours pareil.
	var nom := item.nom
	for affixe in poses:
		if affixe.type == GameConstants.TypeAffixe.PREFIXE:
			nom = affixe.nommer(nom)
	for affixe in poses:
		if affixe.type == GameConstants.TypeAffixe.SUFFIXE:
			nom = affixe.nommer(nom)
	exemplaire.nom = nom
	if not poses.is_empty():
		journal.append(Traduction.texte("AFFIXE_ENRICHIR_AVEC_JOURNAL_TEXT") % nom)

	return { "item": exemplaire, "affixes": poses, "logs": journal }


## Les candidats qui RESTENT une fois ceux déjà posés écartés.
##
## Deux règles : le même affixe ne tombe jamais deux fois sur un objet, et un objet ne porte jamais deux fois
## le même CÔTÉ — un préfixe, un suffixe.
static func _candidats_libres(
	item: FicheItem,
	niveau: int,
	rarete_max: GameConstants.Rarete,
	poses: Array[FicheAffixe]
) -> Array[FicheAffixe]:
	var libres: Array[FicheAffixe] = []
	for candidat in get_candidats(item, niveau, rarete_max):
		var pris := false
		for pose in poses:
			if pose.id == candidat.id or pose.type == candidat.type:
				pris = true
				break
		if not pris:
			libres.append(candidat)
	return libres


## Le tirage : par `FicheRencontre.tirer_entree_ponderee`, la règle du hasard du projet.
##
## Les candidats arrivés ici ont tous un poids STRICTEMENT POSITIF (`peut_tomber_sur` écarte les 0) : c'est
## voulu, car ce tirage-là remonte un poids nul à 1.
static func _tirer(candidats: Array[FicheAffixe]) -> FicheAffixe:
	if candidats.is_empty():
		return null
	var entrees: Array[Dictionary] = []
	for candidat in candidats:
		entrees.append({ "affixe": candidat, "poids": candidat.poids })
	return FicheRencontre.tirer_entree_ponderee(entrees).get("affixe", null) as FicheAffixe


## Applique les modificateurs d'un affixe à l'EXEMPLAIRE — jamais à la fiche — et l'écrit au journal.
##
## Une faute de donnée se dit : un « champ » qui n'existe pas sur l'objet est signalé (`push_error`) et la
## modification est sautée. Un champ DICTIONNAIRE se reconnaît à sa « cle » (`bonus_resistances`,
## `bonus_reductions`) ; un champ simple doit porter un entier ou un décimal.
static func _poser(item: FicheItem, affixe: FicheAffixe, journal: Array[String]) -> void:
	for modificateur in affixe.modificateurs:
		var champ := str(modificateur.get("champ", ""))
		if champ.is_empty():
			continue
		var valeur := DiceUtils.get_value(str(modificateur.get("valeur", "0")))
		# La « cle » garde son type, elle ne passe pas par `str()` : les résistances d'un objet sont indexées
		# par un ÉNUMÉRÉ (GameConstants.TypeDegats — on lit « 6: 50 » dans un .tres, soit 50 % contre le feu).
		# La convertir écrirait un dictionnaire que le moteur ne relirait jamais.
		var cle: Variant = modificateur.get("cle", "")

		if not str(cle).is_empty():
			if not _a_le_champ(item, champ):
				_signaler_l_erreur(affixe, item, champ)
				continue
			var dico: Dictionary = item.get(champ)
			dico[cle] = int(dico.get(cle, 0)) + valeur
			item.set(champ, dico)
			journal.append("%s : %s[%s] %s" % [affixe.nom, champ, cle, GameConstants.formater_modificateur(valeur)])
			continue

		if not _a_le_champ(item, champ):
			_signaler_l_erreur(affixe, item, champ)
			continue
		var avant: Variant = item.get(champ)
		if avant is int:
			item.set(champ, int(avant) + valeur)
		elif avant is float:
			item.set(champ, float(avant) + float(valeur))
		else:
			_signaler_l_erreur(affixe, item, champ)
			continue
		journal.append("%s : %s %s" % [affixe.nom, champ, GameConstants.formater_modificateur(valeur)])


## Un champ mal orthographié dans un .tres ne doit pas passer inaperçu : c'est une faute de DONNÉE. Le message
## dit où regarder — l'affixe, l'objet et le champ.
static func _signaler_l_erreur(affixe: FicheAffixe, item: FicheItem, champ: String) -> void:
	push_error(
		"Affixe « %s » : l'objet « %s » n'a pas de champ « %s »." % [affixe.id, item.id, champ]
	)


## L'objet porte-t-il ce champ ? On interroge sa liste de propriétés : seule façon de le savoir sans
## déclencher l'avertissement que `get()` laisse quand le nom n'existe pas.
static func _a_le_champ(item: FicheItem, champ: String) -> bool:
	for propriete in item.get_property_list():
		if str(propriete.get("name", "")) == champ:
			return true
	return false
