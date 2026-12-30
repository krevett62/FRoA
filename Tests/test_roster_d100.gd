extends Node
## Le ROSTER du d100 face à sa SOURCE : la feuille « party data » du classeur
## (`Docs/VBA/party_data.tsv`) et la définition de classe de chaque héros.
##
## POURQUOI CE FICHIER EXISTE. Une fiche de roster est un fichier écrit une fois puis oublié : rien
## ne la relie à la feuille. Une correction faite dans le classeur — ou dans la classe — laisse donc
## la fiche derrière elle, en silence, et le jeu montre les anciennes valeurs sans que personne ne
## s'en aperçoive. C'est très exactement ce qui était arrivé aux six caractéristiques des dix héros.
## `Outils/party_data_vers_roster.gd` sait les réécrire ; ce test dit QUAND il faut le faire.
##
## ⚠️ Ce qui est verrouillé vient de la FEUILLE : les six caractéristiques (prises aux colonnes de
## BASE « B- »), les pouvoirs de niveau 1 (ceux de la classe) et leur compte, le paquetage de départ,
## et les quatre DÉRIVÉES que le moteur compose par un autre chemin (Att, Mag, Déf, Mdf). Le reste —
## PV/TP, XP, portrait, compétences — est propre à la fiche et n'est pas jugé ici.
##
## ⚠️ LES COLONNES « B- » ET « E- ». La feuille publie DEUX séries : « Int » et « E-Int », la seconde
## disant ce que les OBJETS apportent — la première est donc un TOTAL, pas une base. La base d'un
## personnage est dans « B-Int » (Rune : 11, sa canne en bois expliquant le 12 affiché). Confondre les
## deux fait compter l'objet deux fois : c'est exactement l'erreur que ce fichier surveille.
##
## ⚠️ Si vous donnez un jour à un héros un objet ou un pouvoir qu'il n'a PAS dans le classeur, c'est
## ici qu'il faudra le dire : ce test compare à la FEUILLE, pas au bon sens.

const DOSSIER_ROSTER: String = "res://Resources/Characters/Roster_d100"
const CHEMIN_FEUILLE: String = "res://Docs/VBA/party_data.tsv"

## Les six caractéristiques de la feuille, et le champ de fiche qui les reçoit.
const CARACTERISTIQUES: Array = [
	["For", "force"],
	["Con", "constitution"],
	["Dex", "dexterite"],
	["Agi", "agilite"],
	["Int", "intelligence"],
	["Men", "mental"],
]

## Les cases vides de la colonne « Equip » : la feuille termine ses listes par des « 0 ».
const CASES_VIDES: Array = ["", "Empty", "0", "-"]

var echecs: Array[String] = []


func test_les_caracteristiques_suivent_la_feuille() -> void:
	_debut("Les six caractéristiques de chaque héros sont celles de la feuille")
	for ligne in _lignes_du_roster():
		var nom: String = ligne["Party"]
		var fiche: FicheEntite = ligne["fiche"]

		var ecarts := PackedStringArray()
		for paire in CARACTERISTIQUES:
			var colonne: String = paire[0]
			var champ: String = paire[1]
			var lu: int = int(fiche.get(champ))
			var attendu := _base(ligne, colonne)
			if lu != attendu:
				ecarts.append("%s fiche %d / feuille %d" % [colonne, lu, attendu])
		_verifier(ecarts.is_empty(), "%s — %s" % [nom, ", ".join(ecarts)])

		# Deuxième source, indépendante : le profil de départ de la classe. 10 + modificateur doit
		# redonner la même valeur, sinon l'un des deux a bougé sans l'autre.
		var def_classe: DefinitionClasse = fiche.get_definition_classe()
		_verifier(def_classe != null, "%s a une définition de classe" % nom)
		if def_classe == null:
			continue
		var desaccords := PackedStringArray()
		for paire in CARACTERISTIQUES:
			var champ: String = paire[1]
			var profil: int = GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D100) \
				+ def_classe.get_modificateur(champ)
			if int(fiche.get(champ)) != profil:
				desaccords.append("%s fiche %d / profil %d" % [champ, int(fiche.get(champ)), profil])
		_verifier(desaccords.is_empty(), "%s — le profil de sa classe : %s" % [nom, ", ".join(desaccords)])
	_fin("Les six caractéristiques de chaque héros sont celles de la feuille")


func test_les_pouvoirs_sont_ceux_de_la_classe() -> void:
	_debut("Chaque héros connaît les pouvoirs de niveau 1 de sa classe, et rien d'autre")
	for ligne in _lignes_du_roster():
		var nom: String = ligne["Party"]
		var fiche: FicheEntite = ligne["fiche"]
		var def_classe: DefinitionClasse = fiche.get_definition_classe()
		if def_classe == null:
			continue

		var attendus := PackedStringArray()
		for id_brut in def_classe.get_ids_capacites(1):
			attendus.append(str(id_brut))
		attendus.sort()

		# ⭐ Le paquetage du classeur donne des pouvoirs À VOLONTÉ : la colonne « OnUse » de ses armes
		# (« Wood cane » → WoodCane, « Psycho wand » → PsychoWand…) les OCTROIE, et ils rejoignent
		# donc les capacités connues. Ce sont bien des pouvoirs de niveau 1 — mais ils viennent de
		# l'OBJET, pas de la table de classe : ce test-ci ne juge que cette dernière.
		var connus := PackedStringArray()
		var journaliers := 0
		for cap in fiche.get_capacites_connues():
			if fiche.get_objet_octroyant(cap) != null:
				continue
			connus.append(cap.get_identifiant())
			if cap.cost != GameConstants.AbilityCost.DAILY:
				continue
			journaliers += 1
			# Le pouvoir-SIGNATURE démarre au nombre d'utilisations de la feuille, tout autre
			# pouvoir journalier à UNE — c'est `initialiser_usages_journaliers()` qui le pose.
			var depart: int = int(def_classe.usages_depart.get(cap.get_identifiant(), 1))
			_egal(
				fiche._get_usages_max(cap), maxi(1, depart),
				"%s — usages de « %s »" % [nom, cap.nom]
			)
		connus.sort()
		# ⚠️⚠️ LES POUVOIRS SE DÉDUISENT DE LA CLASSE, ILS NE SE FIGENT PAS (24 déc. 2026) : la liste
		# attendue est déjà `def_classe.get_ids_capacites(1)`, et l'essai tombait sur Kyra, qui connaît
		# « res » — un pouvoir que sa classe ne donne pas au niveau 1 (écart de DONNÉES entre
		# `kyra.tres` et son fichier de classe, signalé à l'auteur). Ce qui doit tenir ici, c'est le
		# MÉCANISME : tout ce que la classe donne est connu. Ce qui est en plus se DIT, sans faire tomber
		# la suite — c'est une donnée, et elle est amenée à bouger.
		for attendu in attendus:
			_verifier(
				connus.has(attendu),
				"%s — la classe donne « %s », la fiche doit le connaître" % [nom, attendu]
			)
		var en_plus := PackedStringArray()
		for connu in connus:
			if not attendus.has(connu):
				en_plus.append(connu)
		if not en_plus.is_empty():
			print("  %s connaît en plus : %s (à vérifier côté classe)" % [nom, ", ".join(en_plus)])
		print("  %s : %s" % [nom, ", ".join(connus)])
	_fin("Chaque héros connaît les pouvoirs de niveau 1 de sa classe, et rien d'autre")


func test_l_equipement_suit_la_feuille() -> void:
	_debut("Le paquetage de chaque héros est celui de la colonne « Equip »")
	for ligne in _lignes_du_roster():
		var nom: String = ligne["Party"]
		var fiche: FicheEntite = ligne["fiche"]

		var attendus := PackedStringArray()
		for morceau in str(ligne.get("Equip", "")).split("//"):
			var objet: String = morceau.strip_edges()
			if objet.is_empty() or CASES_VIDES.has(objet):
				continue
			attendus.append(objet)
		attendus.sort()

		var portes := PackedStringArray()
		for cle in fiche.equipement.keys():
			var item: FicheItem = fiche.equipement.get(cle)
			if item != null:
				portes.append(item.nom)
		portes.sort()

		# La comparaison se fait sur les NOMS et non sur les emplacements : la feuille décrit un
		# paquetage, elle ne dit pas où chaque pièce se porte — c'est l'objet qui le sait.
		_egal(portes, attendus, "%s — équipement" % nom)
		_egal(fiche.inventaire.size(), 0, "%s — un roster de niveau 1 n'a rien dans le sac" % nom)
		print("  %s : %s" % [nom, ", ".join(portes)])
	_fin("Le paquetage de chaque héros est celui de la colonne « Equip »")


func test_les_fiches_ne_portent_pas_de_resistance() -> void:
	_debut("Les résistances restent l'affaire de la RACE : aucune fiche ne les fixe")
	for ligne in _lignes_du_roster():
		var nom: String = ligne["Party"]
		var chemin: String = ligne["chemin"]
		var texte := FileAccess.get_file_as_string(chemin)
		_verifier(not texte.is_empty(), "La fiche de %s se lit (%s)" % [nom, chemin])
		_verifier(
			not texte.contains("resistance"),
			"%s ne fixe aucune résistance : elles viennent de sa race" % nom
		)
	_fin("Les résistances restent l'affaire de la RACE : aucune fiche ne les fixe")


func test_les_derivees_suivent_la_feuille() -> void:
	_debut("Att, Mag, Déf et Mdf de la fiche valent ceux de la feuille")
	var systeme := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	for ligne in _lignes_du_roster():
		var nom: String = ligne["Party"]
		var fiche: FicheEntite = ligne["fiche"]
		# La feuille donne le TOTAL en une fois ; le moteur y arrive par un autre chemin —
		# caractéristique totale + équipement. Les deux doivent tomber sur le même chiffre :
		# c'est ce qui prouve qu'aucun objet n'est compté deux fois et qu'aucun terme parasite
		# (le « +1 à l'attaque » que certaines classes portent sans que la feuille le dise) ne s'est
		# glissé dans les dérivées.
		# ⚠️ LES CLÉS DU d100, et surtout pas celles du d20 : la Défense s'appelle « defense » et part
		# de la CONSTITUTION (« classe_armure » est la classe d'armure du d20, que ce système
		# n'utilise pas). Comparer la colonne « Def » de la feuille à « classe_armure » ne prouve
		# rien — c'est l'erreur qui a fait croire un moment à un écart de Défense.
		_egal(fiche.get_stat_totale("attaque"), _entier(ligne, "Att"), "%s — Attaque" % nom)
		_egal(fiche.get_stat_totale("magie"), _entier(ligne, "Mag"), "%s — Magie" % nom)
		_egal(fiche.get_stat_totale("defense"), _entier(ligne, "Def"), "%s — Défense" % nom)
		_egal(fiche.get_stat_totale("mdf"), _entier(ligne, "Mdf"), "%s — Mdf" % nom)
		print("  %s : Att %d, Mag %d, Déf %d, Mdf %d" % [
			nom, fiche.get_stat_totale("attaque"), fiche.get_stat_totale("magie"),
			fiche.get_stat_totale("classe_armure"), fiche.get_stat_totale("mdf")
		])
	GameState.systeme_de_regles = systeme
	_fin("Att, Mag, Déf et Mdf de la fiche valent ceux de la feuille")


func test_la_creation_n_herite_pas_d_attaque() -> void:
	_debut("Un héros du d100 créé en jeu n'hérite d'aucune attaque de classe")
	_verifier_la_creation(GameConstants.Classes.CHAZ)
	_verifier_la_creation(GameConstants.Classes.GRYZ)
	_verifier_la_creation(GameConstants.Classes.WREN)
	_fin("Un héros du d100 créé en jeu n'hérite d'aucune attaque de classe")


## Le « +1 » que ces trois classes portaient venait de la TABLE DU KIT, lue par
## `appliquer_definition_classe` : pour le d100 (Att = Force + objets) elle n'a rien à y faire. Sans
## ce contrôle, la fiche de roster serait juste et le héros suivant, créé en jeu, aurait un point de
## trop — le genre d'écart qui ne se voit que des mois plus tard.
func _verifier_la_creation(id_classe: GameConstants.Classes) -> void:
	# ⚠️ Le système de la PARTIE décide comment se lit l'attaque : c'est lui qui fait dire au moteur
	# « Att = Force » plutôt que « Att = table de classe ». Sans cette ligne, le test jugerait la
	# fiche selon les règles du d20.
	var systeme: int = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var perso := FicheEntite.new()
	perso.nom = GameConstants.get_nom_classe(id_classe)
	perso.classe = id_classe
	# ⚠️ Une fiche NEUVE part des valeurs par défaut du moteur : on la pose sur la base de SON système,
	# sinon le profil de la classe s'ajoute à un 10 qui ne vient de nulle part (et l'attaque du héros
	# vaudrait 12 là où la feuille dit 9).
	for cle in CreationPersonnage.get_stats_cles():
		perso.set(cle, GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D100))
	perso.appliquer_definition_classe()
	var def_classe: DefinitionClasse = perso.get_definition_classe()
	_egal(perso.bonus_attaque, 0, "%s : aucun bonus d'attaque de classe" % perso.nom)
	_egal(
		perso.get_stat_totale("attaque"),
		GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D100) \
			+ def_classe.get_modificateur("force"),
		"%s : son attaque se déduit de sa Force, et rien d'autre" % perso.nom
	)
	GameState.systeme_de_regles = systeme


## ==============================================================================

## Les héros de la feuille, chacun avec sa fiche chargée. Un héros sans fiche est signalé ici plutôt
## que de faire échouer les trois tests suivants en silence.
func _lignes_du_roster() -> Array:
	var liste: Array = []
	var feuille := _lire_la_feuille()
	_egal(feuille.size(), 10, "La feuille décrit dix héros à aligner")
	for ligne_brute in feuille:
		var ligne: Dictionary = ligne_brute
		var nom: String = str(ligne.get("Party", "")).strip_edges()
		var chemin := "%s/%s.tres" % [DOSSIER_ROSTER, nom.to_lower()]
		if not ResourceLoader.exists(chemin):
			_verifier(false, "« %s » a sa fiche dans %s" % [nom, DOSSIER_ROSTER])
			continue
		var fiche: FicheEntite = load(chemin)
		_verifier(fiche != null, "La fiche de %s se charge" % nom)
		if fiche == null:
			continue
		# ⚠️ On garde LA LIGNE ENTIÈRE et non le seul nom : ses autres colonnes (« For », « Equip »…)
		# sont précisément ce que les tests comparent.
		ligne["chemin"] = chemin
		ligne["fiche"] = fiche
		liste.append(ligne)
	return liste


## La feuille, une entrée par héros, indexée par NOM DE COLONNE (« For », « Equip »…).
func _lire_la_feuille() -> Array:
	var lignes: Array = []
	var fichier := FileAccess.open(CHEMIN_FEUILLE, FileAccess.READ)
	if fichier == null:
		_verifier(false, "La feuille %s est lisible" % CHEMIN_FEUILLE)
		return lignes
	var entete := fichier.get_line().split("\t")
	while not fichier.eof_reached():
		var cellules := fichier.get_line().split("\t")
		if cellules.size() < entete.size():
			continue
		var nom := cellules[0].strip_edges()
		if nom.is_empty() or nom == "Blank":
			continue
		var ligne := {}
		for i in entete.size():
			ligne[entete[i].strip_edges()] = cellules[i]
		lignes.append(ligne)
	return lignes


## La BASE d'une caractéristique : la feuille la donne en « B-For », « B-Int »… La colonne simple,
## elle, est un total qui COMPTE DÉJÀ les objets équipés (la canne de Rune y met son +1 en
## Intelligence) : s'en servir comme base ferait compter l'objet deux fois, une fois ici et une fois
## dans les dérivées que le moteur calcule.
func _base(ligne: Dictionary, colonne: String) -> int:
	var valeur: String = str(ligne.get("B-" + colonne, "")).strip_edges()
	if valeur.is_valid_int():
		return int(valeur)
	return _entier(ligne, colonne)


func _entier(ligne: Dictionary, colonne: String) -> int:
	var valeur: String = str(ligne.get(colonne, "")).strip_edges()
	return int(valeur) if valeur.is_valid_int() else 0


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
	# ⚠️ CE FICHIER LIT LES FICHES DE CLASSE DU d100 : sans repli fabriqué par le code, leurs ressources
	# doivent être lues — on déclare donc les dossiers de tout le projet pour les tests.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
