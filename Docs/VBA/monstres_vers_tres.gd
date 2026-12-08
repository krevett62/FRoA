extends RefCounted

## IMPORT DES MONSTRES DU CLASSEUR (d100).
##
## Lit `Docs/VBA/monster_data.tsv` (feuille « Monster data ») et écrit un `FicheEntite` par
## monstre dans `res://Resources/Monsters/`. Relançable, comme l'import des pouvoirs.
##
## ⚠️ PROTECTION DES MONSTRES ÉCRITS À LA MAIN : l'outil note les fichiers qu'il a écrits dans
## `Docs/VBA/monstres_importes.txt` et n'écrase QUE ceux-là. Un monstre du projet qui porterait
## le même identifiant qu'une ligne du classeur est signalé et laissé intact.
##
## Toutes les fiches écrites portent `systeme = D100` : c'est le catalogue du classeur.
##
## COLONNES RETENUES
##   Enemy                             → nom + identifiant (slug), SANS le préfixe « PS4- »
##                                       (il marque les monstres pas encore retouchés, il est
##                                       retiré du nom comme du fichier)
##   XP                                → xp_donnee (l'XP que le monstre rapporte, la seule lue)
##   For Con Dex Agi Int Men           → les six caractéristiques de base
##   Att Mag Def Mdf                   → les quatre dérivées, en ÉCART avec leur source
##                                       (le moteur calcule « source + bonus »)
##   HPmax TPmax                       → pv_max / mp_max, réserves pleines
##   Gold                              → goldvalue
##   les 24 noms d'éléments            → resistances (le classeur donne un MULTIPLICATEUR,
##                                       le moteur un POURCENTAGE : voir _resistance)
##   Powers / Daily / Limited / Encounter → capacites_innées, et le nombre d'usages par monstre
##                                       pour ces trois dernières (voir _usages)
##   Picture                           → sprite, dans Assets/Sprites/Monsters/PSIV, ET le gabarit : le classeur ne porte pas de taille
##                                       (sa colonne « SpriteSize » vaut 0 partout), c'est l'IMAGE
##                                       qui la donne, voir _gabarit_du_sprite
##   Drop                              → **L'OR SEULEMENT** (son premier champ). La ligne complète
##                                       — « or//chance//tirages//table » — était faite pour les
##                                       tirages SUR TABLE : le jeu n'en prend que l'or, et cet or
##                                       tombe à CHAQUE victoire (la drop chance ne le concerne pas)
##   GameDrop                          → **LE TRÉSOR DU JEU** : « chance//objet ». C'est une seule
##                                       chance pour UN seul objet, et c'est la seule « drop chance »
##                                       du jeu (voir decouper_le_game_drop)
##   BasicAttack                       → l'attaque de base du monstre (voir _attaque_de_base) : le
##                                       pouvoir est attaché à la fiche, à volonté, et déclaré comme
##                                       attaque de base PAR ELLE (le même « Attack » sert
##                                       soixante-neuf monstres, le marquer sur sa ressource en
##                                       ferait l'attaque de base de tous)
##   AI-bit                            → ai_bit : la chance de lancer un POUVOIR plutôt que ses
##                                       attaques (0 = jamais, 100 = dès qu'il y en a un, 50 = le
##                                       défaut du moteur). ⚠️ Une case vide GARDE 50, et les
##                                       corrections déclarées (voir AI_BIT_CORRIGE) ont le dernier
##                                       mot — le rapport dit alors ce que la feuille contenait.
##   Script                            → script_ia : le NOM du patron d'IA que la créature porte
##                                       (« SC_Zio », « SC_Juza »…), tel quel. Vide chez presque tous ;
##                                       il est lu au tour du monstre par Engine/ia_specifiques.gd.
##
## COLONNES IGNORÉES (recensées dans le rapport, jamais devinées) : B-*, E-*, M-* (le bonus,
## l'équipement et le modifié — l'auteur du classeur a dit de les ignorer : les stats des
## monstres sont « point », l'équipement des monstres n'existe pas, et le modifié est ce que
## les buffs de combat recalculent), Niv, Move, Race, Class, Equip, Inventory, Feats, Skills,
## EncounterMax, DailyMax, EncMin/EncMax/EncRate/EncState, SpriteSize,
## Nul/None/Status/Immune/MiscStatus, Notes/Tooltip/CombatNotes.

const CHEMIN_TSV := "res://Docs/VBA/monster_data.tsv"
## Le catalogue se range par SYSTÈME (d100_ps4, d20_custom) : l'outil écrit toujours dans la
## même case, et retrouve pouvoirs et monstres où qu'ils soient rangés.
const DOSSIER_SORTIE := "res://Resources/Monsters/d100_ps4"
const FICHIER_MANIFESTE := "res://Docs/VBA/monstres_importes.txt"
const DOSSIER_SPRITES := "res://Assets/Sprites/Monsters/PSIV"
## Le catalogue d'objets du projet, par NOM : c'est là que se résout l'objet nommé par la colonne
## « GameDrop ». Tous les systèmes y sont (d100_ps4, d20_custom), et l'outil descend les
## sous-dossiers : un objet rangé ailleurs est trouvé quand même.
const DOSSIER_OBJETS := "res://Resources/Items"


## ==============================================================================
## LE TRÉSOR D'UN MONSTRE (la colonne « Drop »)
## ==============================================================================

## ⭐ DÉCOUPER LA LIGNE « DROP » DU CLASSEUR. Sa colonne « Drop » empile QUATRE valeurs dans un seul
## texte, séparées par « // » — c'est la ligne des **tirages SUR TABLE**, autour du jeu de rôle :
##
##     « 3d10+5//2//1//ConsumableA »
##        or     chance tirages table
##
## ⚠️ LE JEU N'EN PREND QUE L'**OR** (le premier champ), et il tombe à CHAQUE victoire : la « drop
## chance » du jeu ne le concerne pas, elle est dans « GameDrop » (voir decouper_le_game_drop). Les
## trois autres champs sont gardés ici pour mémoire — ils décrivent ce que le moteur n'importe pas.
##
## ⚠️ Renvoie TOUJOURS les quatre clés, même sur une cellule vide ou bancale : une ligne illisible
## doit se voir dans le rapport d'import, pas faire tomber l'import.
static func decouper_le_tresor(cellule: String) -> Dictionary:
	var morceaux := cellule.split("//")
	var or_texte := str(morceaux[0]).strip_edges() if morceaux.size() > 0 else ""
	var chance := 0
	if morceaux.size() > 1 and str(morceaux[1]).strip_edges().is_valid_int():
		chance = str(morceaux[1]).strip_edges().to_int()
	var tirages := str(morceaux[2]).strip_edges() if morceaux.size() > 2 else ""
	var table := str(morceaux[3]).strip_edges() if morceaux.size() > 3 else ""
	return {
		"or": or_texte,
		"chance": clampi(chance, 0, 100),
		"tirages": tirages if not tirages.is_empty() else "1d1",
		"table": table,
	}


## ⭐ DÉCOUPER LA COLONNE « GAMEDROP » DU CLASSEUR : « chance//objet ». C'est LE TRÉSOR DU JEU, et
## rien d'autre n'en décide :
##
##     « 100//Monomate »     « 3//Antidote »     « 0// »  (la plupart : rien du tout)
##
##   • `chance` : la chance, EN POUR CENT, qu'il laisse cet objet ;
##   • `objet`  : le nom de l'objet, que _trouver_objet résout en fiche du catalogue.
##
## ⚠️ Une seule chance, pour UN seul objet : le jeu ne tire pas de table (le classeur, lui, en
## avait pour les parties sur table). Renvoie toujours les deux clés, même sur une cellule vide.
static func decouper_le_game_drop(cellule: String) -> Dictionary:
	var morceaux := cellule.split("//")
	var chance := 0
	if morceaux.size() > 0 and str(morceaux[0]).strip_edges().is_valid_int():
		chance = str(morceaux[0]).strip_edges().to_int()
	var objet := ""
	if morceaux.size() > 1:
		objet = str(morceaux[1]).strip_edges()
	return {
		"chance": clampi(chance, 0, 100),
		"objet": objet,
	}


## Tous les objets du projet, rangés par NOM en minuscules (chargés une fois par import).
static var _objets_par_nom: Dictionary = {}


## Un objet du catalogue par son nom, ou null. Le nom du classeur peut avoir une casse différente.
static func _trouver_objet(nom: String) -> FicheItem:
	if _objets_par_nom.is_empty():
		_recenser_les_objets(DOSSIER_OBJETS)
	return _objets_par_nom.get(nom.strip_edges().to_lower(), null)


static func _recenser_les_objets(dossier: String) -> void:
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		var fiche: FicheItem = load(chemin)
		if fiche != null and not fiche.nom.is_empty():
			_objets_par_nom[fiche.nom.to_lower()] = fiche
	for sous_dossier in DirAccess.get_directories_at(dossier):
		_recenser_les_objets("%s/%s" % [dossier, sous_dossier])

## Les noms d'éléments et le slug viennent de l'import des pouvoirs : une seule table.
const OUTIL_POUVOIRS := preload("res://Docs/VBA/pouvoirs_vers_tres.gd")

## ⭐ LES CORRECTIONS DE LA SOURCE, monstre par monstre (nom en minuscules → valeur) : le classeur se
## trompe parfois, et une correction faite à la main dans le `.tres` serait effacée par le prochain
## import — l'outil possède ses fichiers (voir le manifeste). Ce qui doit tenir vit donc ICI, à côté
## de la colonne qu'il corrige. C'est le même principe que les « coquilles » de noms de
## rencontres_vers_tres.gd.
##
## ⚠️ À vider quand la feuille aura été corrigée : cette table FORCE la valeur, elle ne la devine pas
## — et le rapport d'import dit toujours ce que la feuille contenait.
const AI_BIT_CORRIGE := {
	# La feuille donne 0 à ce patron : ses trois pouvoirs (Burstroc, Phonon, FlareShot) ne sortiraient
	# donc JAMAIS. L'auteur a confirmé que c'est une erreur de saisie, pas un choix.
	"dark force i": 50,
}

## L'index des pouvoirs du catalogue (forme simplifiée du nom → chemin), construit une fois.
static var _index: Dictionary = {}


## Importe toute la feuille. Renvoie un compte rendu :
## { "ecrits": PackedStringArray, "proteges": PackedStringArray, "notes": PackedStringArray,
##   "erreurs": PackedStringArray, "recenses": Dictionary }
static func importer(apercu: int = 0) -> Dictionary:
	var ecrits := PackedStringArray()
	var proteges := PackedStringArray()
	var notes := PackedStringArray()
	var erreurs := PackedStringArray()
	var recenses := {}

	var texte := FileAccess.get_file_as_string(CHEMIN_TSV)
	if texte.is_empty():
		erreurs.append("Feuille introuvable : %s" % CHEMIN_TSV)
		return _rapport(ecrits, proteges, notes, erreurs, recenses)

	DirAccess.make_dir_recursive_absolute(DOSSIER_SORTIE)
	var connus := _lire_manifeste()
	var lignes := texte.split("\n")
	var entete := lignes[0].split("\t")
	var identifiants := PackedStringArray()

	for i in range(1, lignes.size()):
		var colonnes := lignes[i].split("\t")
		if colonnes.size() < entete.size():
			continue
		var ligne := {}
		for j in range(entete.size()):
			ligne[entete[j]] = colonnes[j].strip_edges()
		if ligne["Enemy"].is_empty():
			continue

		# Le classeur marque d'un préfixe « PS4- » les monstres qu'il reste à retoucher : c'est
		# un repère de travail, pas un nom. On l'enlève du nom ET du fichier, et on range le
		# `ps4_*.tres` qu'un import précédent avait écrit (il devient un doublon).
		var ancien: String = OUTIL_POUVOIRS._slug(ligne["Enemy"])
		ligne["Enemy"] = _sans_prefixe(ligne["Enemy"])
		var identifiant: String = OUTIL_POUVOIRS._slug(ligne["Enemy"])
		if identifiant.is_empty():
			erreurs.append("Nom sans identifiant utilisable : « %s »" % ligne["Enemy"])
			continue

		var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, identifiant]
		if FileAccess.file_exists(chemin) and not connus.has(identifiant):
			proteges.append(identifiant)
			continue

		if ancien != identifiant and connus.has(ancien):
			_retirer_orphelin(ancien, notes, erreurs)
			connus.remove_at(connus.find(ancien))

		var monstre := _fabriquer(ligne, identifiant, notes, erreurs, recenses)
		var resultat := ResourceSaver.save(monstre, chemin)
		if resultat != OK:
			erreurs.append("Échec d'écriture pour %s (%d)" % [ligne["Enemy"], resultat])
			continue

		ecrits.append(identifiant)
		identifiants.append(identifiant)
		if apercu > 0 and ecrits.size() <= apercu:
			notes.append("exemple : %s" % _resume(monstre))

	# Le manifeste garde la trace de ce que l'outil a écrit. Un fichier qu'il ne produit plus et
	# qui n'existe plus a été SUPPRIMÉ À LA MAIN : on l'oublie, sinon il reviendrait au prochain
	# import. Ce qui manque est signalé par les tests et par les rencontres, pas par ce fichier.
	var oublies := PackedStringArray()
	for identifiant in connus:
		if identifiants.has(identifiant):
			continue
		if FileAccess.file_exists("%s/%s.tres" % [DOSSIER_SORTIE, identifiant]):
			identifiants.append(identifiant)
		else:
			oublies.append(identifiant)
	if not oublies.is_empty():
		notes.append("%d monstre(s) supprimé(s) à la main, oubliés du manifeste : %s" % [
			oublies.size(), ", ".join(oublies)
		])
	_ecrire_manifeste(identifiants)
	return _rapport(ecrits, proteges, notes, erreurs, recenses)


## ⭐ LES CORRECTIONS DÉCLARÉES (voir AI_BIT_CORRIGE) : la valeur de la feuille est posée, puis la
## table a le dernier mot. Le rapport dit toujours ce que la feuille contenait, pour qu'on sache
## exactement ce qui a été changé — et qu'on puisse vider la table quand la feuille sera corrigée.
static func _corriger_la_chance(monstre: FicheEntite, brut: String, notes: PackedStringArray) -> void:
	var cle := monstre.nom.to_lower()
	if not AI_BIT_CORRIGE.has(cle):
		return
	monstre.ai_bit = int(AI_BIT_CORRIGE[cle])
	notes.append("AI-bit corrigé : « %s » passe à %d %% (la feuille dit « %s »)" % [
		monstre.nom, monstre.ai_bit, brut
	])


## Fabrique un monstre à partir d'une ligne du classeur.
static func _fabriquer(ligne: Dictionary, identifiant: String, notes: PackedStringArray,
	erreurs: PackedStringArray, recenses: Dictionary) -> FicheEntite:
	var monstre := FicheEntite.new()
	monstre.nom = ligne["Enemy"]
	monstre.classe = GameConstants.Classes.MONSTRE
	monstre.race = GameConstants.Races.MONSTRE
	# ⚠️ Le système S'ÉCRIT : c'est le catalogue du classeur, donc du d100. Sans cette ligne la
	# fiche garde le défaut du champ (d20) et le monstre se présenterait dans le vocabulaire de
	# l'autre jeu — « CA » au lieu de « Déf », six caractéristiques au lieu de dix.
	monstre.systeme = GameConstants.SystemeRegles.D100
	monstre.sprite = _sprite(ligne["Picture"], erreurs)
	monstre.gabarit = _gabarit_du_sprite(ligne["Picture"])

	# Les six caractéristiques de base, telles quelles.
	monstre.force = _entier(ligne["For"])
	monstre.constitution = _entier(ligne["Con"])
	monstre.dexterite = _entier(ligne["Dex"])
	monstre.agilite = _entier(ligne["Agi"])
	monstre.intelligence = _entier(ligne["Int"])
	monstre.mental = _entier(ligne["Men"])

	# Les quatre dérivées : le moteur les CALCULE (source + bonus), donc on écrit le bonus —
	# c'est exactement ce que le classeur appelle la colonne « B-* », d'où le contrôle croisé.
	monstre.bonus_attaque = _entier(ligne["Att"]) - monstre.force
	monstre.bonus_magie = _entier(ligne["Mag"]) - monstre.intelligence
	monstre.bonus_classe_armure = _entier(ligne["Def"]) - monstre.constitution
	monstre.bonus_mdf = _entier(ligne["Mdf"]) - monstre.mental
	_controler(notes, ligne, "B-Att", "Att", "For", _entier(ligne["Att"]) - monstre.force)
	_controler(notes, ligne, "B-Mag", "Mag", "Int", _entier(ligne["Mag"]) - monstre.intelligence)
	_controler(notes, ligne, "B-Def", "Def", "Con", _entier(ligne["Def"]) - monstre.constitution)
	_controler(notes, ligne, "B-Mdf", "Mdf", "Men", _entier(ligne["Mdf"]) - monstre.mental)

	# Les réserves : pleines au départ, comme un monstre qui entre en scène.
	monstre.pv_max = maxi(1, _entier(ligne["HPmax"]))
	monstre.pv_actuels = monstre.pv_max
	monstre.mp_max = maxi(0, _entier(ligne["TPmax"]))
	monstre.mp_actuels = monstre.mp_max

	# Ce que le monstre rapporte et ce qu'il cache.
	var recompense := _entier(ligne["XP"])
	monstre.xp_donnee = recompense
	monstre.goldvalue = ligne["Gold"] if not ligne["Gold"].is_empty() else "0"
	# ⭐ LE TRÉSOR : la ligne « or//chance//tirages//table » se découpe, et ce qu'elle nomme devient
	# de vraies fiches. L'or de la ligne est celui du TRÉSOR — c'est lui que le moteur tire (voir
	# FicheEntite.tirer_butin), donc il prend le pas sur la colonne « Gold » quand il dit quelque
	# chose : au classeur, cette colonne vaut « 0 » partout.
	# 1. L'OR : le premier champ de la ligne « Drop ». Il tombe à CHAQUE victoire.
	var tresor := decouper_le_tresor(ligne["Drop"])
	if not str(tresor["or"]).is_empty():
		monstre.goldvalue = str(tresor["or"])

	# 2. L'OBJET : la colonne « GameDrop » — une seule chance, pour UN seul objet. C'est elle, la
	# « drop chance » du jeu. Elle entre dans la TABLE du monstre comme UNE entrée pondérée (poids 1) :
	# c'est la même mécanique qu'un monstre d20, qui peut en déclarer plusieurs avec leurs poids.
	var game_drop := decouper_le_game_drop(ligne["GameDrop"])
	monstre.chance_de_tresor = int(game_drop["chance"])
	monstre.tirages_de_tresor = "1"
	monstre.table_de_tresor = [] as Array[Dictionary]
	var nom_objet := str(game_drop["objet"])
	if not nom_objet.is_empty():
		var objet := _trouver_objet(nom_objet)
		if objet != null:
			monstre.table_de_tresor = [{ "item": objet, "poids": 1, "qte": "1" }] as Array[Dictionary]
		else:
			notes.append("GameDrop : l'objet « %s » est introuvable au catalogue" % nom_objet)

	# ⭐ LA CHANCE DE LANCER UN POUVOIR (« AI-bit », en pourcentage) : c'est le tempérament de la
	# créature au combat, et le classeur le règle monstre par monstre (0, 30, 50, 70, 100…). Voir
	# FicheEntite.ai_bit pour la règle, et combat.gd pour le jet lui-même.
	# ⚠️ Une case VIDE garde le défaut du moteur (50) au lieu de rendre le monstre muet : le classeur,
	# lui, lit 0 dans une case vide — un oubli de saisie ferait donc taire un monstre à jamais. On le
	# dit dans le rapport plutôt que de le subir.
	if ligne["AI-bit"].strip_edges().is_empty():
		notes.append("AI-bit vide : « %s » garde les 50 %% du moteur" % monstre.nom)
	else:
		monstre.ai_bit = clampi(_entier(ligne["AI-bit"]), 0, 100)
	_corriger_la_chance(monstre, ligne["AI-bit"], notes)

	# ⭐ L'IA SPÉCIFIQUE : le classeur nomme un patron (« SC_Zio », « SC_Juza »…) que son moteur
	# appelle au tour du monstre, AVANT l'IA par défaut. On garde le NOM tel quel : c'est lui qui
	# décide, côté moteur, quel patron joue (voir Engine/ia_specifiques.gd). Les monstres sans script
	# n'ont rien ici, donc rien ne change pour eux.
	monstre.script_ia = ligne["Script"].strip_edges()
	if not monstre.script_ia.is_empty():
		_recenser(recenses, "patrons d'IA", monstre.script_ia)

	# Les 24 résistances du classeur, dans l'ordre de la feuille.
	for nom_element in OUTIL_POUVOIRS.ELEMENTS:
		if not ligne.has(nom_element) or nom_element == "None" or nom_element == "Weapon":
			continue
		var type_degat: GameConstants.TypeDegats = OUTIL_POUVOIRS.ELEMENTS[nom_element]
		monstre.resistances[type_degat] = _resistance(ligne[nom_element])
		_recenser(recenses, "résistances", ligne[nom_element])

	# Les pouvoirs : ceux de « Powers », puis ceux de « Daily »/« Limited »/« Encounter », qui
	# portent en plus le nombre d'usages propre à CE monstre (« pouvoir//usages//pouvoir//… »).
	for nom_pouvoir in _liste(ligne["Powers"]):
		_ajouter_pouvoir(monstre, nom_pouvoir, 0, erreurs)
	for nom_colonne in ["Daily", "Limited", "Encounter"]:
		if ligne[nom_colonne].is_empty():
			continue
		for couple in _couples(ligne[nom_colonne], notes, monstre.nom, nom_colonne):
			_ajouter_pouvoir(monstre, couple[0], couple[1], erreurs, MECANIQUES.get(nom_colonne, -1))
		_recenser(recenses, nom_colonne, ligne[nom_colonne])

	# ⭐ L'ATTAQUE DE BASE : le classeur la donne à part (« BasicAttack »), et elle n'est presque
	# jamais déjà dans les colonnes de pouvoirs — 106 monstres sur 159 la remplissent, 3 seulement la
	# portent ailleurs. C'est ELLE qui fait frapper le monstre, à la place de l'attaque par défaut de
	# sa fiche, et c'est elle aussi qui porte son vrai profil du classeur (les paramètres du pouvoir :
	# un « Poison attack » n'est pas une attaque neutre).
	_attaque_de_base(monstre, ligne["BasicAttack"], erreurs)

	# Colonnes sans champ dans le moteur : recensées pour le rapport.
	for nom_colonne in ["Niv", "Move", "Race", "Skills",
			"SpriteSize", "GameDrop", "EncounterMax", "DailyMax", "EncMin", "EncMax",
			"EncRate", "EncState", "Class", "Equip", "Inventory", "Feats"]:
		if ligne.has(nom_colonne) and not ligne[nom_colonne].is_empty():
			_recenser(recenses, nom_colonne, ligne[nom_colonne])

	return monstre


## ==============================================================================
## LES LISTES DU CLASSEUR
## ==============================================================================

## « Foi//Wat//Zan// » → les noms non vides.
static func _liste(valeur: String) -> PackedStringArray:
	var liste := PackedStringArray()
	for morceau in valeur.split("//"):
		if not morceau.strip_edges().is_empty():
			liste.append(morceau.strip_edges())
	return liste


## « Acid breath//3//Poison//1// » → les couples (pouvoir, usages). Un pouvoir sans nombre
## garde 0 : c'est la capacité qui décidera de son nombre d'usages.
static func _couples(valeur: String, notes: PackedStringArray, monstre: String,
	colonne: String) -> Array:
	var couples := []
	var morceaux := _liste(valeur)
	var i := 0
	while i < morceaux.size():
		var nom := morceaux[i]
		var usages := 0
		if i + 1 < morceaux.size():
			var suivant := morceaux[i + 1]
			if suivant.is_valid_int():
				usages = int(suivant)
				i += 1
			else:
				notes.append("%s : « %s » dans %s sans nombre d'usages" % [monstre, nom, colonne])
		else:
			notes.append("%s : « %s » dans %s sans nombre d'usages" % [monstre, nom, colonne])
		couples.append([nom, usages])
		i += 1
	return couples


## La MÉCANIQUE qu'une colonne du classeur impose à un pouvoir : « Daily » = journalier,
## « Encounter » = par rencontre. « Limited » n'est PAS mappé : le classeur ne dit pas s'il s'agit
## d'un compteur de rencontre ou de jour, et le pouvoir garde alors ce que sa propre fiche déclare.
const MECANIQUES := {
	"Daily": GameConstants.AbilityCost.DAILY,
	"Encounter": GameConstants.AbilityCost.ENCOUNTER,
}


## Ajoute un pouvoir du catalogue au monstre, et retient ce que CE MONSTRE lui impose : le nombre
## d'usages s'il en a un, et la mécanique quand la colonne du classeur en annonce une.
##
## ⚠️ Ce qui est retenu appartient à la fiche, JAMAIS au pouvoir : le même « Acid breath » se lance à
## volonté pour un monstre et une fois par jour pour un autre. C'est ce qui évite une ressource par
## usage d'un même pouvoir (voir FicheEntite.usages_max_capacites et cout_capacites).
##
## Rend la capacité trouvée — les colonnes qui doivent dire autre chose d'elle (l'attaque de base,
## voir _attaque_de_base) ont besoin de son identifiant — ou null si le catalogue ne la connaît pas.
static func _ajouter_pouvoir(monstre: FicheEntite, nom: String, usages: int,
	erreurs: PackedStringArray, mecanique: int = -1) -> FicheCapacite:
	var chemin: String = OUTIL_POUVOIRS.trouver("%s.tres" % OUTIL_POUVOIRS._slug(nom))
	if chemin.is_empty():
		# Le classeur n'écrit pas toujours un pouvoir comme la feuille des pouvoirs :
		# « War cry » y est « WarCry ». On retombe sur une comparaison sans casse, espaces ni
		# ponctuation avant de renoncer.
		chemin = str(_index_pouvoirs().get(_cle(nom), ""))
		if chemin.is_empty():
			erreurs.append("%s : pouvoir introuvable « %s »" % [monstre.nom, nom])
			return null
	var capacite: FicheCapacite = load(chemin)
	if capacite == null:
		erreurs.append("%s : pouvoir illisible « %s » (%s)" % [monstre.nom, nom, chemin])
		return null
	if not monstre.capacites_innées.has(capacite):
		monstre.capacites_innées.append(capacite)
	if usages > 0:
		# Le nombre d'usages du classeur appartient au MONSTRE, pas au pouvoir : il est écrit
		# sur la fiche (voir FicheEntite.usages_max_capacites), le pouvoir étant partagé.
		monstre.usages_max_capacites[capacite.get_identifiant()] = usages
	if mecanique >= 0:
		# Même raison pour la MÉCANIQUE : la colonne du classeur dit comment CE monstre lance le
		# pouvoir, alors que la ressource du pouvoir est partagée par tout le catalogue.
		monstre.cout_capacites[capacite.get_identifiant()] = mecanique
	return capacite


## La colonne « BasicAttack » : le pouvoir dont le monstre frappe. Il lui est attaché À VOLONTÉ (un
## coup ordinaire, qui ne s'use pas), et c'est la FICHE qui le déclare attaque de base — jamais la
## ressource du pouvoir, partagée par tout le catalogue (voir FicheEntite.attaque_de_base_capacites).
static func _attaque_de_base(monstre: FicheEntite, valeur: String, erreurs: PackedStringArray) -> void:
	for nom_attaque in _liste(valeur):
		var capacite := _ajouter_pouvoir(monstre, nom_attaque, 0, erreurs,
			GameConstants.AbilityCost.ATWILL)
		if capacite != null:
			monstre.attaque_de_base_capacites[capacite.get_identifiant()] = true


## L'index des pouvoirs du catalogue, par forme simplifiée du nom. Parcours RÉCURSIF : les
## catégories sont rangées en sous-dossiers par système (d100_ps4, d20_custom).
static func _index_pouvoirs() -> Dictionary:
	if not _index.is_empty():
		return _index
	_indexer("res://Resources/Powers")
	return _index


static func _indexer(dossier: String) -> void:
	for nom_fichier in DirAccess.get_files_at(dossier):
		if nom_fichier.ends_with(".tres"):
			_index[_cle(nom_fichier.get_basename())] = "%s/%s" % [dossier, nom_fichier]
	for sous_dossier in DirAccess.get_directories_at(dossier):
		_indexer("%s/%s" % [dossier, sous_dossier])


## Deux noms de pouvoir se ressemblent s'ils ne diffèrent que par la casse, les espaces, les
## soulignés ou la ponctuation.
static func _cle(nom: String) -> String:
	return nom.to_lower().replace(" ", "").replace("_", "").replace("-", "").replace("'", "")


## ==============================================================================
## OUTILS
## ==============================================================================

## Le classeur donne un MULTIPLICATEUR de dégâts (1 = normal, 1,25 = vulnérable, 0 = insensible),
## le moteur un POURCENTAGE de résistance (0 = normal, −25 = vulnérable, +100 = insensible) :
## c'est le même axe, retourné et multiplié par cent.
##
## ⚠️ Les MORTS-VIVANTS du classeur portent un multiplicateur NÉGATIF sur les soins (−1) : les
## soins devaient les BLESSER. Le moteur, lui, ramène le facteur à zéro au-delà de 100 %
## (voir ReglesD100._facteur) : l'effet devient « les soins ne les touchent pas ». La valeur
## d'origine est conservée telle quelle (200) pour que la décision reste visible.
static func _resistance(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if not propre.is_valid_float():
		return 0
	return roundi((1.0 - float(propre)) * 100.0)


## L'image du monstre : la cellule du classeur porte un chemin Windows complet, seul le nom du
## fichier compte (« …\PSIV\Xanafalgue.png » → Assets/Sprites/Monsters/PSIV/Xanafalgue.png).
##
## ⚠️ Le nom est repris TEL QU'IL EST ÉCRIT SUR LE DISQUE. Le classeur écrit « Zol Slug.png »
## quand le fichier s'appelle « Zol slug.png » : Windows s'en moque, une plateforme sensible à la
## casse (Linux, Android, web) non — une référence à la mauvaise casse casse à l'export.
static func _sprite(chemin: String, erreurs: PackedStringArray) -> Texture2D:
	var propre := chemin.strip_edges().replace("\\", "/")
	if propre.is_empty():
		return null
	var fichier := _fichier_exact(DOSSIER_SPRITES, "%s.png" % propre.get_file().get_basename())
	if fichier.is_empty():
		erreurs.append("sprite introuvable : %s" % propre.get_file())
		return null
	return load(fichier)


## Le nom réel d'un fichier dans un dossier, sans égard pour la casse écrite par le classeur.
## Rend "" s'il n'existe pas — c'est ce qui distingue « mal orthographié » de « absent ».
static func _fichier_exact(dossier: String, nom: String) -> String:
	if not DirAccess.dir_exists_absolute(dossier):
		return ""
	var fichiers := DirAccess.get_files_at(dossier)
	if fichiers.has(nom):
		return "%s/%s" % [dossier, nom]
	for entree in fichiers:
		if entree.to_lower() == nom.to_lower():
			return "%s/%s" % [dossier, entree]
	return ""


## Le GABARIT de D&D d'un monstre, déduit de son sprite.
##
## Le classeur ne porte aucune taille : sa colonne « SpriteSize » vaut 0 pour les 156 monstres. Mais
## dans le dossier PSIV les images sont découpées au plus juste autour de la créature — la taille du
## FICHIER est donc celle de la créature. On lit la PLUS GRANDE des deux dimensions et la table de
## l'auteur (GameConstants.get_gabarit_pour_dimension) en tire le gabarit : 54 px un humain, 80 px
## « Large », au-delà de 100 px « Gargantuesque ». Un sprite introuvable laisse le défaut (Moyenne),
## comme le fait déjà _sprite pour le visuel.
##
## ⚠️ Les sprites du projet sont les versions MODERNISÉES, à l'échelle ×3 de l'original : on divise
## donc la dimension lue par GameConstants.FACTEUR_MODERNISATION avant de la passer au barème. Sans
## cela, chaque monstre gagnerait deux crans de gabarit au premier import.
static func _gabarit_du_sprite(chemin: String) -> GameConstants.Gabarit:
	var propre := chemin.strip_edges().replace("\\", "/")
	if propre.is_empty():
		return GameConstants.Gabarit.MOYENNE
	var fichier := _fichier_exact(DOSSIER_SPRITES, "%s.png" % propre.get_file().get_basename())
	if fichier.is_empty():
		return GameConstants.Gabarit.MOYENNE
	var image: Texture2D = load(fichier)
	if image == null:
		return GameConstants.Gabarit.MOYENNE
	var lue := float(maxi(image.get_width(), image.get_height()))
	var dimension := int(lue / float(GameConstants.FACTEUR_MODERNISATION))
	return GameConstants.get_gabarit_pour_dimension(dimension)


static func _entier(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_valid_int():
		return int(propre)
	if propre.is_valid_float():
		return int(float(propre))
	return 0


## Contrôle croisé : le classeur écrit l'écart entre la dérivée et sa source dans ses colonnes
## « B-* ». Si les deux ne disent pas la même chose, c'est la donnée qu'il faut regarder.
static func _controler(notes: PackedStringArray, ligne: Dictionary, colonne_ecart: String,
	colonne_totale: String, colonne_source: String, calcule: int) -> void:
	if not ligne.has(colonne_ecart) or ligne[colonne_ecart].is_empty():
		return
	if _entier(ligne[colonne_ecart]) != calcule:
		notes.append("« %s » : %s (%s − %s = %d) diffère de la colonne %s (%s)" % [
			ligne["Enemy"], colonne_totale, ligne[colonne_totale], ligne[colonne_source],
			calcule, colonne_ecart, ligne[colonne_ecart]
		])


static func _recenser(recenses: Dictionary, colonne: String, valeur: String) -> void:
	if valeur.is_empty():
		return
	if not recenses.has(colonne):
		recenses[colonne] = {}
	var vus: Dictionary = recenses[colonne]
	vus[valeur] = true


static func _resume(monstre: FicheEntite) -> String:
	return "nom=%s, PV=%d, TP=%d, Att=%d (For %d +%d), résistances %d, pouvoirs %d, sprite=%s" % [
		monstre.nom, monstre.pv_max, monstre.mp_max, monstre.get_stat_totale("attaque"),
		monstre.force, monstre.bonus_attaque, monstre.resistances.size(),
		monstre.capacites_innées.size(), "oui" if monstre.sprite != null else "non"
	]


## Le préfixe que le classeur met devant les monstres qu'il reste à retoucher (voir le LISEZMOI).
const PREFIXE_A_RETOUCHER: String = "ps4"


## Enlève le préfixe « PS4- » / « ps4_ » d'un nom du classeur : c'est un repère de travail de
## l'auteur, pas un nom de monstre. Un nom qui n'est QUE le préfixe est laissé tel quel.
static func _sans_prefixe(nom: String) -> String:
	var propre := nom.strip_edges()
	if not propre.to_lower().begins_with(PREFIXE_A_RETOUCHER):
		return propre
	var reste := propre.substr(PREFIXE_A_RETOUCHER.length())
	reste = reste.trim_prefix("-").trim_prefix("_").trim_prefix(" ")
	reste = reste.strip_edges()
	return reste if not reste.is_empty() else propre


## Le fichier préfixé écrit par un import précédent n'est plus produit : on le retire du disque.
## Le manifeste dit qu'il est à nous, donc ce n'est pas un fichier écrit à la main.
static func _retirer_orphelin(ancien: String, notes: PackedStringArray,
	erreurs: PackedStringArray) -> void:
	var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, ancien]
	if not FileAccess.file_exists(chemin):
		return
	var resultat := DirAccess.remove_absolute(chemin)
	if resultat == OK:
		notes.append("renommé sans le préfixe : %s.tres" % ancien)
	else:
		erreurs.append("Ancien fichier préfixé non retiré : %s (%d)" % [chemin, resultat])


## ==============================================================================
## LE MANIFESTE (ce que l'outil a le droit de réécrire)
## ==============================================================================

static func _lire_manifeste() -> PackedStringArray:
	var connus := PackedStringArray()
	if not FileAccess.file_exists(FICHIER_MANIFESTE):
		return connus
	for ligne in FileAccess.get_file_as_string(FICHIER_MANIFESTE).split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			connus.append(propre)
	return connus


static func _ecrire_manifeste(identifiants: PackedStringArray) -> void:
	var fichier := FileAccess.open(FICHIER_MANIFESTE, FileAccess.WRITE)
	if fichier == null:
		return
	fichier.store_string("\n".join(identifiants) + "\n")
	fichier.close()


static func _rapport(ecrits: PackedStringArray, proteges: PackedStringArray,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	return {
		"ecrits": ecrits, "proteges": proteges, "notes": notes,
		"erreurs": erreurs, "recenses": recenses
	}
