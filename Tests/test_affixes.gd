extends Node

## ⭐⭐⭐ LES PRÉFIXES ET SUFFIXES D'OBJET (demande de l'auteur, 12 déc. 2026 : « un système de génération de
## suffixes et préfixes permettant de créer des objets avec des propriétés aléatoires »).
##
## ⚠️⚠️ CE FICHIER FABRIQUE SON PROPRE CATALOGUE (voir `Affixes.dossier`, redirectible comme celui des
## régions) : il n'a besoin d'aucun affixe du jeu, et il n'en modifie aucun. Il reste donc valable même si
## l'auteur réécrit tous ceux de `res://Resources/Affixes`.

const DOSSIER_DU_TEST: String = "user://sauvegardes_test/affixes_du_test"
## Le niveau que réclame « du Vent », l'affixe du test qui porte un niveau minimum.
const NIVEAU_DU_VENT: int = 5

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_ecrire_le_catalogue()
	Affixes.dossier = DOSSIER_DU_TEST
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	Affixes.dossier = Affixes.DOSSIER_AFFIXES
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


func _objet(nom: String, type: GameConstants.TypeItem) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom.to_lower().replace(" ", "_")
	item.nom = nom
	item.type = type
	return item


func _ids(affixes: Array[FicheAffixe]) -> PackedStringArray:
	var ids := PackedStringArray()
	for affixe in affixes:
		ids.append(affixe.id)
	return ids


## ==============================================================================
## LE CATALOGUE DU TEST
## ==============================================================================

## Six affixes à nous, écrits par le MOTEUR (donc relus exactement comme il les relit) :
##   • trois pour les ARMES — dont un de rareté RARE qui demande un niveau, et un de poids 0 (jamais tiré) ;
##   • un pour les ARMURES, RARE ;
##   • un pour les CONSOMMABLES, SEUL de son type : c'est lui qui rend une génération DÉTERMINISTE.
func _ecrire_le_catalogue() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_DU_TEST)
	var arme := [GameConstants.TypeItem.ARME]
	var armure := [GameConstants.TypeItem.ARMURE]
	var consommable := [GameConstants.TypeItem.CONSOMMABLE]

	_ecrire({
		"id": "tranchante", "nom": "Tranchante", "type": GameConstants.TypeAffixe.PREFIXE,
		"rarete": GameConstants.RareteAffixe.COMMUN, "poids": 10, "cibles": arme,
		"mods": [{ "champ": "bonus_degats", "valeur": "1d3" }],
	})
	_ecrire({
		"id": "des_anciens", "nom": "des Anciens", "type": GameConstants.TypeAffixe.SUFFIXE,
		"rarete": GameConstants.RareteAffixe.COMMUN, "poids": 10, "cibles": arme,
		"mods": [{ "champ": "bonus_chance", "valeur": "1d2" }],
	})
	_ecrire({
		"id": "du_vent", "nom": "du Vent", "type": GameConstants.TypeAffixe.SUFFIXE,
		"rarete": GameConstants.RareteAffixe.RARE, "poids": 10, "niveau": NIVEAU_DU_VENT, "cibles": arme,
		"mods": [{ "champ": "speed_factor", "valeur": "2" }],
	})
	_ecrire({
		"id": "lourde", "nom": "Lourde", "type": GameConstants.TypeAffixe.PREFIXE,
		"rarete": GameConstants.RareteAffixe.COMMUN, "poids": 0, "cibles": arme,
		"mods": [{ "champ": "bonus_degats", "valeur": "1d6" }],
	})
	_ecrire({
		"id": "de_garde", "nom": "de Garde", "type": GameConstants.TypeAffixe.PREFIXE,
		"rarete": GameConstants.RareteAffixe.RARE, "poids": 10, "cibles": armure,
		"mods": [{ "champ": "bonus_classe_armure", "valeur": "1d2" }],
	})
	_ecrire({
		"id": "rafraichissante", "nom": "Rafraîchissante", "type": GameConstants.TypeAffixe.PREFIXE,
		"rarete": GameConstants.RareteAffixe.COMMUN, "poids": 10, "cibles": consommable,
		"mods": [{ "champ": "valeur_or", "valeur": "1d10" }],
	})


func _ecrire(exemple: Dictionary) -> void:
	var affixe := FicheAffixe.new()
	affixe.id = exemple["id"]
	affixe.nom = exemple["nom"]
	affixe.type = exemple["type"]
	affixe.rarete = exemple.get("rarete", GameConstants.RareteAffixe.COMMUN)
	affixe.poids = int(exemple.get("poids", 10))
	affixe.niveau_minimum = int(exemple.get("niveau", 0))
	for cible in exemple.get("cibles", []):
		affixe.s_applique_a.append(cible)
	for mod in exemple.get("mods", []):
		affixe.modificateurs.append(mod)
	var err := ResourceSaver.save(affixe, "%s/%s.tres" % [DOSSIER_DU_TEST, affixe.id])
	if err != OK:
		echecs.append("L'affixe « %s » n'a pas pu être écrit (erreur %s)" % [affixe.id, err])


## ==============================================================================
## 1. LE CATALOGUE, ET LE CÔTÉ DU NOM
## ==============================================================================

func test_le_catalogue_et_le_cote_du_nom() -> void:
	_debut("Le catalogue se lit dans le dossier, et chaque affixe sait de quel côté il se pose")

	_egal(Affixes.get_tous().size(), 6, "Les six affixes du dossier sont lus")
	_egal(Affixes.get_prefixes().size(), 4, "Quatre se posent devant le nom")
	_egal(Affixes.get_suffixes().size(), 2, "Deux se posent derrière")

	# ⭐ LE CÔTÉ DU NOM EST DIT PAR LA FICHE, et `nommer()` est le seul endroit qui l'applique.
	var tranchante: FicheAffixe = null
	var du_vent: FicheAffixe = null
	for affixe in Affixes.get_tous():
		if affixe.id == "tranchante":
			tranchante = affixe
		if affixe.id == "du_vent":
			du_vent = affixe
	_verifier(tranchante != null and du_vent != null, "Les deux affixes éprouvés sont dans le catalogue")
	if tranchante != null:
		_egal(tranchante.nommer("Épée longue"), "Tranchante Épée longue", "Un préfixe passe DEVANT le nom")
	if du_vent != null:
		_egal(du_vent.nommer("Épée longue"), "Épée longue du Vent", "Un suffixe passe DERRIÈRE")

	_fin("Le catalogue se lit dans le dossier, et chaque affixe sait de quel côté il se pose")


## ==============================================================================
## 2. LES FILTRES : TYPE, RARETÉ, NIVEAU, POIDS
## ==============================================================================

func test_les_filtres_d_un_affixe() -> void:
	_debut("Les filtres d'un affixe : le type d'objet, la rareté, le niveau, et le poids")

	var epee := _objet("Épée longue", GameConstants.TypeItem.ARME)
	var cotte := _objet("Cotte de mailles", GameConstants.TypeItem.ARMURE)

	# ⚠️ LE POIDS 0 EST UN « JAMAIS » : « Lourde » ne sort pas, même quand tout le reste lui convient.
	var sur_epee := _ids(Affixes.get_candidats(epee))
	_verifier(sur_epee.has("tranchante"), "Un affixe d'arme tombe sur une arme")
	_verifier(not sur_epee.has("lourde"), "…mais celui dont le poids est 0 ne tombe jamais")
	_verifier(not sur_epee.has("de_garde"), "…et celui d'armure ne tombe pas sur une arme")

	# ⭐ LA RARETÉ EST UN PLAFOND — c'est elle qui relie les affixes aux tables de butin de l'auteur.
	_verifier(
		not _ids(Affixes.get_candidats(epee, 0, GameConstants.RareteAffixe.COMMUN)).has("du_vent"),
		"Un objet commun ne reçoit pas d'affixe rare"
	)
	# ⭐ ET LE NIVEAU FILTRE AUSSI : le même affixe, à la bonne rareté, demande encore son niveau.
	_verifier(
		not _ids(Affixes.get_candidats(epee, 0, GameConstants.RareteAffixe.RARE)).has("du_vent"),
		"…ni un affixe qui demande un niveau supérieur"
	)
	_verifier(
		_ids(Affixes.get_candidats(epee, NIVEAU_DU_VENT, GameConstants.RareteAffixe.RARE)).has("du_vent"),
		"À son niveau, et à sa rareté, il tombe"
	)

	# ⭐ LE TYPE : l'affixe d'armure tombe sur une armure, quand la rareté le permet — et un commun ne suffit pas.
	_verifier(_ids(Affixes.get_candidats(cotte)).has("de_garde"), "L'affixe d'armure tombe sur une armure")
	_verifier(
		Affixes.get_candidats(cotte, 0, GameConstants.RareteAffixe.COMMUN).is_empty(),
		"…et aucun affixe commun ne lui convient"
	)

	_fin("Les filtres d'un affixe : le type d'objet, la rareté, le niveau, et le poids")


## ==============================================================================
## 3. LA GÉNÉRATION : LE NOM, LES PROPRIÉTÉS, ET LA FICHE LAISSÉE INTACTE
## ==============================================================================

func test_la_generation_et_le_nom() -> void:
	_debut("La génération : le nom, les propriétés, et la fiche du catalogue laissée intacte")

	# ⭐ UN OBJET DONT UN SEUL AFFIXE PEUT TOMBER : la génération devient déterministe, et l'on peut affirmer
	# un nom exact — c'est ainsi que ce test montre la composition.
	var potion := _objet("Potion de soin", GameConstants.TypeItem.CONSOMMABLE)
	potion.valeur_or = 50
	var resultat := Affixes.enrichir_avec_journal(potion, 0)
	var enrichie: FicheItem = resultat["item"]
	_egal(resultat["affixes"].size(), 1, "Le seul affixe possible a été posé")
	_egal(enrichie.nom, "Rafraîchissante Potion de soin", "…et son préfixe a donné le nom attendu")
	_verifier(resultat["logs"].size() > 0, "Le journal raconte ce qu'il a fait")

	# ⭐ LA PROPRIÉTÉ EST ALÉATOIRE, et sa BORNE vient de l'expression écrite : « 1d10 » sur une valeur de 50.
	_verifier(
		enrichie.valeur_or >= 51 and enrichie.valeur_or <= 60,
		"Le d10 de l'affixe s'ajoute à la valeur (obtenu : %d)" % enrichie.valeur_or
	)

	# ⚠️⚠️ LA FICHE DU CATALOGUE N'A PAS BOUGÉ — ni son nom, ni sa valeur. C'est la promesse la plus importante
	# de ce fichier : sans elle, enrichir une épée la changerait pour tout le jeu, monstres et sauvegardes compris.
	_egal(potion.nom, "Potion de soin", "L'objet reçu n'a pas été renommé")
	_egal(potion.valeur_or, 50, "…ni enrichi de quoi que ce soit")
	_verifier(enrichie != potion, "L'exemplaire est bien une COPIE")

	# ⭐ DEMANDER PLUS D'AFFIXES QU'IL N'Y A DE CÔTÉS N'EN POSE PAS PLUS : un préfixe et un suffixe au plus,
	# jamais deux fois le même affixe, et jamais deux du même bord. On l'éprouve cinquante fois.
	var epee := _objet("Épée longue", GameConstants.TypeItem.ARME)
	# ⭐ « COMBIEN » EST RESPECTÉ : à 1, un seul affixe est posé, même quand plusieurs lui conviennent.
	var une_seule := Affixes.enrichir_avec_journal(epee, NIVEAU_DU_VENT, GameConstants.RareteAffixe.RARE, "1")
	_egal(une_seule["affixes"].size(), 1, "Avec « combien » à 1, un seul affixe est posé")
	var deja_deux := false
	for _essai in range(50):
		var essence := Affixes.enrichir_avec_journal(epee, NIVEAU_DU_VENT, GameConstants.RareteAffixe.RARE, "5")
		var exemplaire: FicheItem = essence["item"]
		var poses: Array = essence["affixes"]
		# ⚠️ ON N'AFFIRME PAS ICI « au plus GameConstants.AFFIXES_MAX_PAR_OBJET » : avec la règle d'un affixe
		# PAR CÔTÉ — éprouvée juste en dessous — la limite de deux est déjà atteinte, et l'assertion ne
		# pourrait JAMAIS échouer. Le plafond reste dans le générateur comme SECOND garde-fou.
		if poses.size() == 2:
			deja_deux = true
		var cotes := {}
		var vus := {}
		for affixe in poses:
			cotes[affixe.type] = int(cotes.get(affixe.type, 0)) + 1
			_verifier(not vus.has(affixe.id), "L'affixe « %s » n'est posé qu'une fois" % affixe.id)
			vus[affixe.id] = true
		for cote in cotes:
			_egal(int(cotes[cote]), 1, "Un seul affixe de chaque côté du nom")
		_verifier(
			exemplaire.nom.contains("Épée longue"),
			"Le nom de base reste dans le nom enrichi (« %s »)" % exemplaire.nom
		)
	_verifier(deja_deux, "Une des générations a posé un préfixe ET un suffixe")
	_egal(epee.nom, "Épée longue", "…et l'épée du catalogue est toujours intacte")

	_fin("La génération : le nom, les propriétés, et la fiche du catalogue laissée intacte")


## ==============================================================================
## 4. QUAND IL N'Y A RIEN À POSER
## ==============================================================================

func test_quand_il_n_y_a_rien_a_poser() -> void:
	_debut("Un objet sans affixe possible reste tel quel")

	# Un objet dont le type n'intéresse aucun affixe du catalogue.
	var caillou := _objet("Caillou", GameConstants.TypeItem.MISC)
	var resultat := Affixes.enrichir_avec_journal(caillou, 0)
	_egal(resultat["affixes"].size(), 0, "Aucun affixe ne lui convient : rien n'est posé")
	_egal(resultat["item"].nom, "Caillou", "…et son nom ne bouge pas")

	# ⭐ « COMBIEN » À 0 : l'objet est rendu tel quel, sans même chercher — c'est ainsi qu'une table de butin
	# garde ses objets ordinaires au milieu des autres.
	var potion := _objet("Potion de soin", GameConstants.TypeItem.CONSOMMABLE)
	var ordinaire := Affixes.enrichir(potion, 0, GameConstants.RareteAffixe.LEGENDAIRE, "0")
	_egal(ordinaire.nom, "Potion de soin", "Avec « combien » à 0, l'objet reste ordinaire")

	# ⚠️ ET UN OBJET NUL NE FAIT RIEN TOMBER : le générateur rend null, et le dit au journal.
	var vide := Affixes.enrichir_avec_journal(null, 0)
	_egal(vide["item"], null, "Sans objet, il n'y a rien à enrichir")
	_egal(vide["logs"].size(), 1, "…et le journal le dit")

	_fin("Un objet sans affixe possible reste tel quel")


## ==============================================================================
## 5. LE CATALOGUE DU JEU SE LIT SANS ERREUR
## ==============================================================================

func test_le_catalogue_du_jeu_se_lit() -> void:
	_debut("Le catalogue du jeu (res://Resources/Affixes) se relit sans erreur")

	# ⚠️ ON N'AFFIRME RIEN SUR SON CONTENU : l'auteur écrit ses affixes comme il l'entend, les remplace, en
	# ajoute. On vérifie seulement que ce qu'il dépose est LU — c'est le MÉCANISME, pas ses données.
	Affixes.dossier = Affixes.DOSSIER_AFFIXES
	var tous := Affixes.get_tous()
	var mal_formes := 0
	for affixe in tous:
		if affixe.id.is_empty() or affixe.nom.is_empty():
			mal_formes += 1
	print("  (catalogue du jeu : %d affixe(s), %d sans identifiant ni nom)" % [tous.size(), mal_formes])
	_egal(mal_formes, 0, "Chaque affixe du jeu porte un identifiant et un nom")

	_fin("Le catalogue du jeu (res://Resources/Affixes) se relit sans erreur")
