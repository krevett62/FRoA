extends RefCounted

## IMPORT DES OBJETS DU COMPENDIUM D&D 5e (d20).
##
## Lit `Docs/XML/DD5_Item.xml` (1 249 objets) et écrit un `FicheItem` par objet dans
## `res://Resources/Items/d20_custom/`. Même architecture que l'import des monstres 5e
## (`Outils/monstres_5e_vers_tres.gd`) : manifeste, protection de ce qui a été écrit à la main,
## rapport `{ecrits, proteges, notes, erreurs, recenses}`, relançable.
##
## LE TYPE DE 5e EST UN CODE (`<type>M</type>`) : il donne à la fois le `TypeItem` et le
## `SlotType` du moteur (voir TYPES_5E). ⚠️ Compter les entrées ne prouve rien : ces codes n'ont
## ni la numérotation du classeur ni celle de `SlotType` (qui commence à AUCUN=0), et une
## correspondance « même indice » rangerait les armures dans les mains. La légende est écrite ici.
##
## LES DÉGÂTS : `<dmg1>` est le dé de l'arme, `<dmg2>` celui à deux mains (5e), `<dmgType>` la
## lettre du type (S/P/B). ⚠️ La propriété VERSATILE du moteur n'est PAS la même règle que celle de
## 5e : ici elle donne +50 % au modificateur de dégâts à deux mains, elle ne change pas le dé. Le
## dé de `<dmg2>` est donc mis dans la DESCRIPTION, pas dans un champ.
##
## LA CA DES ARMURES : 5e donne la CA FINALE (16 pour une cotte de mailles), le moteur additionne
## le bonus de l'objet à 10 + Dextérité. On écrit donc `ac − 10` pour une armure (et `ac` tel quel
## pour un bouclier, qui EST un bonus). ⚠️ Conséquence assumée et recensée : 5e ignore la Dextérité
## sur une armure lourde et la plafonne à +2 sur une moyenne — le moteur, lui, l'additionne
## toujours.
##
## CE QUI N'A PAS DE CHAMP DANS LE MOTEUR est RECENSÉ, jamais perdu en silence : la rareté, le
## drapeau `magic`, le désavantage de furtivité, les charges (écrites en prose dans le compendium),
## l'accordage, et les codes de propriété d'arme qui n'existent pas encore (voir
## PROPRIETES_SANS_CHAMP).

const CHEMIN_XML := "res://Docs/XML/DD5_Item.xml"
const DOSSIER_SORTIE := "res://Resources/Items/d20_custom"
## ⭐ OÙ VIVENT LES POUVOIRS DES OBJETS : le même rangement que le classeur d100, dont chaque objet
## à pouvoir d'usage référence un fichier `FicheCapacite` à part (`Resources/Powers/d100_ps4`).
const DOSSIER_POUVOIRS := "res://Resources/Powers/d20_custom"
const FICHIER_MANIFESTE := "res://Docs/XML/items_5e_importes.txt"
const FICHIER_MANIFESTE_POUVOIRS := "res://Docs/XML/pouvoirs_items_5e_importes.txt"

## Le code de `<type>` de 5e → [le TypeItem du moteur, son SlotType].
const TYPES_5E := {
	"M": [GameConstants.TypeItem.ARME, GameConstants.SlotType.MAIN_D],
	"R": [GameConstants.TypeItem.ARME, GameConstants.SlotType.MAIN_D],
	"ST": [GameConstants.TypeItem.ARME, GameConstants.SlotType.MAIN_D],
	"A": [GameConstants.TypeItem.MISC, GameConstants.SlotType.AUCUN],
	"LA": [GameConstants.TypeItem.ARMURE, GameConstants.SlotType.TORSE],
	"MA": [GameConstants.TypeItem.ARMURE, GameConstants.SlotType.TORSE],
	"HA": [GameConstants.TypeItem.ARMURE, GameConstants.SlotType.TORSE],
	"S": [GameConstants.TypeItem.BOUCLIER, GameConstants.SlotType.MAIN_G],
	"W": [GameConstants.TypeItem.ACCESSOIRE, GameConstants.SlotType.AUCUN],
	"RG": [GameConstants.TypeItem.ACCESSOIRE, GameConstants.SlotType.ANNEAU_G],
	"WD": [GameConstants.TypeItem.ACCESSOIRE, GameConstants.SlotType.MAIN_G],
	"RD": [GameConstants.TypeItem.ACCESSOIRE, GameConstants.SlotType.MAIN_G],
	"P": [GameConstants.TypeItem.CONSOMMABLE, GameConstants.SlotType.AUCUN],
	"SC": [GameConstants.TypeItem.CONSOMMABLE, GameConstants.SlotType.AUCUN],
	"G": [GameConstants.TypeItem.MISC, GameConstants.SlotType.AUCUN],
	"$": [GameConstants.TypeItem.TRESOR, GameConstants.SlotType.AUCUN]
}

## Les codes d'armure de corps : ce sont eux dont la CA se lit « ac − 10 ».
const ARMURES_DE_CORPS := ["LA", "MA", "HA"]

## ⭐ LES POIDS DU COMPENDIUM SONT EN LIVRES, LE JEU COMPTE EN KILOS : `FicheItem.poids` s'affiche
## « kg » (voir popup_fiche_perso) et l'encombrement s'en servira. La conversion se fait ICI, à
## l'import, et nulle part ailleurs — ⚠️ sans elle, chaque réimport remettrait des livres dans un jeu
## qui affiche des kilos (les fiches déjà écrites ont été converties à la main en attendant).
const LIVRES_EN_KG := 1.0 / 2.2


## Le poids d'un objet en KILOS, depuis les livres du compendium. Arrondi au centième : c'est la
## précision dont une fiche a besoin, et elle rend les réimports strictement reproductibles.
static func _poids_en_kg(livres: float) -> float:
	return roundf(maxf(0.0, livres) * LIVRES_EN_KG * 100.0) / 100.0

## Les codes de `<property>` que le moteur SAIT dire (GameConstants.ProprieteArme).
const PROPRIETES_5E := {
	"F": GameConstants.ProprieteArme.FINESSE,
	"V": GameConstants.ProprieteArme.VERSATILE,
	# ⭐ « L » = LIGHT : la seule arme à une main qu'on puisse porter en MAIN SECONDAIRE au d20
	# (voir FicheItem.peut_aller_dans). Sans cette ligne, le catalogue n'aurait AUCUNE arme légère et
	# le combat à deux armes resterait vide — la source 5e, elle, porte bien le code.
	"L": GameConstants.ProprieteArme.LEGERE
}

## Les modificateurs qui visent une CARACTÉRISTIQUE (« constitution +2 ») : 5e nomme les six
## siennes, le moteur a les siennes — et son CHARISME s'appelle la CHANCE (c'est la même case,
## comme à l'import des monstres). Les autres modificateurs en toutes lettres (un bonus aux jets de
## sauvegarde, au bonus de maîtrise, à la Sagesse passive) n'ont pas de champ : recensés.
const CARACTERISTIQUES_5E := {
	"strength": "bonus_force",
	"dexterity": "bonus_dexterite",
	"constitution": "bonus_constitution",
	"intelligence": "bonus_intelligence",
	"wisdom": "bonus_sagesse",
	"charisma": "bonus_chance"
}

## Où se PORTE un objet merveilleux (« W », 232 objets) : le compendium ne le dit nulle part, mais
## le nom, lui, le dit — une amulette au cou, des bottes aux pieds, une cape sur les épaules.
## ⚠️ Le mot est cherché ENTIER : « Ring » ne doit pas se déclencher dans « Springing ».
## Un objet sans mot reconnu reste « en sac » (AUCUN), et c'est juste : un sac sans fond ou une
## cruche d'alchimie ne se portent pas.
const SLOTS_PAR_NOM := {
	"amulet": GameConstants.SlotType.AMULETTE,
	"necklace": GameConstants.SlotType.AMULETTE,
	"periapt": GameConstants.SlotType.AMULETTE,
	"medallion": GameConstants.SlotType.AMULETTE,
	"talisman": GameConstants.SlotType.AMULETTE,
	"scarab": GameConstants.SlotType.AMULETTE,
	"cloak": GameConstants.SlotType.EPAULES,
	"cape": GameConstants.SlotType.EPAULES,
	"mantle": GameConstants.SlotType.EPAULES,
	"boots": GameConstants.SlotType.PIEDS,
	"slippers": GameConstants.SlotType.PIEDS,
	"horseshoes": GameConstants.SlotType.PIEDS,
	"belt": GameConstants.SlotType.TAILLE,
	"girdle": GameConstants.SlotType.TAILLE,
	"gloves": GameConstants.SlotType.MAINS,
	"gauntlets": GameConstants.SlotType.MAINS,
	"bracers": GameConstants.SlotType.BRAS,
	"helm": GameConstants.SlotType.TETE,
	"hat": GameConstants.SlotType.TETE,
	"headband": GameConstants.SlotType.TETE,
	"circlet": GameConstants.SlotType.TETE,
	"goggles": GameConstants.SlotType.TETE,
	"mask": GameConstants.SlotType.TETE,
	"robe": GameConstants.SlotType.TORSE,
	"vestments": GameConstants.SlotType.TORSE,
	"armor": GameConstants.SlotType.TORSE,
	"ring": GameConstants.SlotType.ANNEAU_G
}

## Les codes que le moteur n'a PAS encore : nommés pour le rapport, jamais perdus en silence.
## ⚠️ « L » (légère) n'y est plus : le moteur la connaît depuis qu'elle décide de la MAIN SECONDAIRE
## (voir PROPRIETES_5E et FicheItem.peut_aller_dans).
const PROPRIETES_SANS_CHAMP := {
	"2H": "à deux mains",
	"H": "lourde",
	"T": "lancée",
	"A": "munition",
	"R": "allonge",
	"LD": "rechargement",
	"S": "spéciale"
}

## Les lettres de `<dmgType>` → les types du moteur.
const TYPES_DEGATS := {
	"S": GameConstants.TypeDegats.TRANCHANT,
	"P": GameConstants.TypeDegats.PERFORANT,
	"B": GameConstants.TypeDegats.CONTONDANT
}

## Les raretés qui ne se vendent pas et ne se jettent pas : un artefact n'est pas du butin.
const RARETES_HORS_COMMERCE := ["Artifact"]

## Un dé de dégâts de secours pour une arme dont le compendium ne donne aucun `<dmg1>` (8 cas).
const DEGATS_PAR_DEFAUT := "1d4"


## Importe tout le compendium. Renvoie un compte rendu :
## { "ecrits": PackedStringArray, "proteges": PackedStringArray, "notes": PackedStringArray,
##   "erreurs": PackedStringArray, "recenses": Dictionary }
static func importer() -> Dictionary:
	var ecrits := PackedStringArray()
	var proteges := PackedStringArray()
	var notes := PackedStringArray()
	var erreurs := PackedStringArray()
	var recenses := {}

	var texte := FileAccess.get_file_as_string(CHEMIN_XML)
	if texte.is_empty():
		erreurs.append("Compendium introuvable : %s" % CHEMIN_XML)
		return _rapport(ecrits, proteges, notes, erreurs, recenses)

	DirAccess.make_dir_recursive_absolute(DOSSIER_SORTIE)
	DirAccess.make_dir_recursive_absolute(DOSSIER_POUVOIRS)
	var connus := _lire_manifeste()
	var pouvoirs_connus := _lire_manifeste(FICHIER_MANIFESTE_POUVOIRS)
	var pouvoirs_ecrits := PackedStringArray()

	for corps in _tous(texte, "item"):
		var nom := _champ(corps, "name")
		if nom.is_empty():
			erreurs.append("Un bloc <item> sans nom est ignoré")
			continue
		var identifiant := _slug(nom)
		var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, identifiant]
		# ⚠️ Un fichier présent mais absent du manifeste a été écrit À LA MAIN (ou tient lieu de
		# brouillon) : on n'y touche pas. Supprimer le fichier suffit à laisser l'import le réécrire.
		if FileAccess.file_exists(chemin) and not connus.has(identifiant):
			proteges.append(identifiant)
			continue

		var objet := _fabriquer(corps, nom, identifiant, notes, erreurs, recenses)
		# ⭐ L'OBJET PORTE SON EFFET : son pouvoir d'usage est fabriqué ici et écrit À CÔTÉ de lui
		# (`Resources/Powers/d20_custom`), comme le classeur d100 range les siens dans
		# `Resources/Powers/d100_ps4` — chaque objet de là-bas référence un `FicheCapacite` à part.
		# Un objet sans pouvoir reste un prix et une description : ni le combat ni le camp n'en
		# font rien (voir FicheEntite.get_utilisations_disponibles).
		var chemin_pouvoir := "%s/%s.tres" % [DOSSIER_POUVOIRS, identifiant]
		var pouvoir := _pouvoir_du_texte(corps, nom, identifiant, notes, recenses)
		if pouvoir != null:
			if FileAccess.file_exists(chemin_pouvoir) and not pouvoirs_connus.has(identifiant):
				notes.append("%s : pouvoir écrit à la main, conservé tel quel" % nom)
			else:
				var ecrit := ResourceSaver.save(pouvoir, chemin_pouvoir)
				if ecrit != OK:
					erreurs.append("Échec d'écriture du pouvoir de %s (%d)" % [nom, ecrit])
					pouvoir = null
				else:
					pouvoirs_ecrits.append(identifiant)
			# ⚠️ On relie le pouvoir RELU du disque : il porte alors son chemin, et l'objet le
			# référence en `ExtResource` au lieu de le recopier dans son propre fichier.
			var range: FicheCapacite = load(chemin_pouvoir)
			if range != null:
				objet.capacite_utilisation.append(range)
			else:
				erreurs.append("Pouvoir illisible pour %s : %s" % [nom, chemin_pouvoir])

		var resultat := ResourceSaver.save(objet, chemin)
		if resultat != OK:
			erreurs.append("Échec d'écriture pour %s (%d)" % [nom, resultat])
			continue
		ecrits.append(identifiant)

	_ecrire_manifeste(_manifeste_complet(ecrits, connus))
	_ecrire_manifeste(
		_manifeste_complet(pouvoirs_ecrits, pouvoirs_connus, DOSSIER_POUVOIRS),
		FICHIER_MANIFESTE_POUVOIRS
	)
	return _rapport(ecrits, proteges, notes, erreurs, recenses)


## ==============================================================================
## FABRICATION D'UN OBJET
## ==============================================================================

## Le TypeItem d'un code de 5e. Un code inconnu tombe dans MISC, et l'import le signale.
static func _type_du_code(code: String) -> GameConstants.TypeItem:
	if not TYPES_5E.has(code):
		return GameConstants.TypeItem.MISC
	return TYPES_5E[code][0] as GameConstants.TypeItem


## Où se porte un objet merveilleux, d'après son NOM (voir SLOTS_PAR_NOM). AUCUN si aucun mot
## n'est reconnu, ou si le nom est vide : l'objet reste alors « en sac ».
static func _slot_du_nom(nom: String) -> GameConstants.SlotType:
	var minuscules := nom.to_lower()
	for mot in SLOTS_PAR_NOM:
		var motif := RegEx.new()
		motif.compile("(^|[^a-z])%s([^a-z]|$)" % mot)
		if motif.search(minuscules) != null:
			return SLOTS_PAR_NOM[mot] as GameConstants.SlotType
	return GameConstants.SlotType.AUCUN


## Le SlotType d'un code de 5e. ⚠️ Une arme « 2H » change d'emplacement APRÈS coup, dans
## _fabriquer : c'est sa propriété qui le dit (voir PROPRIETES_SANS_CHAMP).
static func _emplacement_du_code(code: String) -> GameConstants.SlotType:
	if not TYPES_5E.has(code):
		return GameConstants.SlotType.AUCUN
	return TYPES_5E[code][1] as GameConstants.SlotType

static func _fabriquer(corps: String, nom: String, identifiant: String,
		notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> FicheItem:
	var objet := FicheItem.new()
	objet.id = identifiant
	objet.nom = nom

	# --- Le type et l'emplacement ---------------------------------------------
	var code := _champ(corps, "type")
	objet.type = _type_du_code(code)
	objet.emplacement = _emplacement_du_code(code)
	if not TYPES_5E.has(code):
		erreurs.append("%s : type inconnu « %s »" % [nom, code])
		_recenser(recenses, "type inconnu", code)

	# --- Le prix, le poids, le texte -------------------------------------------
	var prix := _champ(corps, "value")
	var rarete := _champ(corps, "rarity")
	objet.valeur_or = _valeur_or(prix, rarete)
	if prix.is_empty():
		if objet.valeur_or > 0:
			_recenser(recenses, "prix de la table de rareté", rarete)
		else:
			_recenser(recenses, "sans prix dans le compendium", nom)
	else:
		_recenser(recenses, "prix donné", prix)
	objet.poids = _poids_en_kg(float(_champ(corps, "weight")))
	objet.description = _texte(corps)
	if objet.type == GameConstants.TypeItem.CONSOMMABLE and objet.description.is_empty():
		notes.append("%s : consommable sans texte" % nom)

	# --- La rareté (aucun champ : recensée, et les artefacts sortent du commerce) ---
	if not rarete.is_empty():
		_recenser(recenses, "rareté", rarete)
		if rarete in RARETES_HORS_COMMERCE:
			objet.droppable = false
			objet.sellable = false
	if not _champ(corps, "magic").is_empty():
		_recenser(recenses, "objet magique", _champ(corps, "magic"))
	if not _champ(corps, "stealth").is_empty():
		_recenser(recenses, "désavantage de furtivité", nom)

	# --- Les armes -------------------------------------------------------------
	var degats := _champ(corps, "dmg1")
	var degats_deux_mains := _champ(corps, "dmg2")
	if objet.type == GameConstants.TypeItem.ARME:
		if degats.is_empty():
			objet.effet_value = DEGATS_PAR_DEFAUT
			notes.append("%s : aucune arme ne donne de dé, « %s » écrit" % [nom, DEGATS_PAR_DEFAUT])
		else:
			objet.effet_value = degats
		var lettre := _champ(corps, "dmgType")
		if TYPES_DEGATS.has(lettre):
			objet.effet_type = TYPES_DEGATS[lettre] as GameConstants.TypeDegats
		else:
			# Le défaut du champ est le tranchant : on le DIT au rapport plutôt que de le taire.
			_recenser(recenses, "arme sans type de dégâts", nom)
	elif not degats.is_empty():
		# Un dé hors d'une arme (une arme rangée en accessoire, par exemple) : recensé.
		_recenser(recenses, "dé de dégâts hors d'une arme", nom)
	if not degats_deux_mains.is_empty():
		# ⚠️ La règle VERSATILE du moteur n'est pas celle de 5e : le dé à deux mains est écrit
		# dans la description, où l'auteur le lira, au lieu d'un champ qui n'existe pas.
		objet.description += ("\n\n" if not objet.description.is_empty() else "") \
			+ "À deux mains : %s." % degats_deux_mains

	# --- La portée -------------------------------------------------------------
	var portee_xml := _champ(corps, "range")
	if not portee_xml.is_empty():
		objet.portee = 2
		_recenser(recenses, "arme à distance", portee_xml)

	# --- Les propriétés d'arme -------------------------------------------------
	for morceau in _champ(corps, "property").split(","):
		var propriete := morceau.strip_edges()
		if propriete.is_empty():
			continue
		if PROPRIETES_5E.has(propriete):
			var connue: GameConstants.ProprieteArme = PROPRIETES_5E[propriete]
			if not objet.proprietes.has(connue):
				objet.proprietes.append(connue)
		else:
			_recenser(recenses, "propriété sans champ", propriete)
			if PROPRIETES_SANS_CHAMP.has(propriete):
				notes.append("%s : propriété « %s » (%s) sans champ dans le moteur"
					% [nom, propriete, PROPRIETES_SANS_CHAMP[propriete]])
			else:
				notes.append("%s : propriété inconnue « %s »" % [nom, propriete])
			# « 2H » est la seule que l'emplacement sait dire : une arme à deux mains n'occupe pas
			# la main droite. On l'écrit donc, sans en faire une propriété.
			if propriete == "2H" and objet.type == GameConstants.TypeItem.ARME:
				objet.emplacement = GameConstants.SlotType.DEUX_MAINS

	# --- Où se porte un objet merveilleux --------------------------------------
	# Le compendium ne le dit pas ; le nom, si. Sans mot reconnu, l'objet reste « en sac ».
	if code == "W":
		var slot := _slot_du_nom(nom)
		if slot != GameConstants.SlotType.AUCUN:
			objet.emplacement = slot
			_recenser(recenses, "emplacement déduit du nom", nom)

	# --- L'armure --------------------------------------------------------------
	var ca := _champ(corps, "ac")
	if not ca.is_empty():
		var valeur_ca := int(float(ca))
		if code == "S":
			objet.bonus_classe_armure = valeur_ca
		elif code in ARMURES_DE_CORPS:
			objet.bonus_classe_armure = valeur_ca - 10
		else:
			_recenser(recenses, "CA hors d'une armure", nom)
			objet.bonus_classe_armure = valeur_ca
	var force_minimum := _champ(corps, "strength")
	if not force_minimum.is_empty():
		objet.stats_requirements[0] = int(float(force_minimum))
		_recenser(recenses, "force minimum", force_minimum)

	# --- Les modificateurs magiques (« ranged attacks +1 », « AC +1 »…) ---------
	# Le bonus de DÉGÂTS n'a pas de champ : il s'ajoute à la FORMULE de l'arme, comme en 5e («
	# une épée +1 frappe 1d8+1 »). Sur un objet qui n'est pas une arme, il est recensé.
	var degats_magiques := _modificateurs(objet, corps, nom, notes, recenses)
	if degats_magiques != 0 and objet.type == GameConstants.TypeItem.ARME:
		objet.effet_value += ("+" if degats_magiques > 0 else "") + str(degats_magiques)
	elif degats_magiques != 0:
		_recenser(recenses, "bonus de dégâts hors d'une arme", str(degats_magiques))
		notes.append("%s : bonus de dégâts %d sans champ (l'objet n'est pas une arme)"
			% [nom, degats_magiques])

	# --- Les dés d'effet (potions, parchemins, objets à charges) ----------------
	if objet.type != GameConstants.TypeItem.ARME:
		objet.effet_value = _effet_du_texte(corps, nom, notes, recenses)

	# --- Le contrôle final : un effet écrit doit être une formule PLAUSIBLE ------
	if not _est_une_formule(objet.effet_value):
		notes.append("%s : effet « %s » illisible, « 0 » écrit" % [nom, objet.effet_value])
		_recenser(recenses, "effet illisible", objet.effet_value)
		objet.effet_value = "0"
	return objet


## Les `<modifier category="bonus">` du compendium, écrits en toutes lettres (« ranged attacks
## +1 », « melee damage +2 », « AC +1 »…) : ce qui a un champ y va, le reste est recensé.
## Renvoie le bonus de DÉGÂTS, qui n'a pas de champ et s'ajoute à la formule de l'arme.
static func _modificateurs(objet: FicheItem, corps: String, nom: String,
		notes: PackedStringArray, recenses: Dictionary) -> int:
	var motif := RegEx.new()
	motif.compile("(?s)<modifier[^>]*>(.*?)</modifier>")
	var nombre_final := RegEx.new()
	nombre_final.compile("([+-]\\d+)\\s*$")
	var degats := 0
	for trouve in motif.search_all(corps):
		var texte := trouve.get_string(1).strip_edges()
		var fin := nombre_final.search(texte)
		if fin == null:
			_recenser(recenses, "modificateur sans nombre", texte)
			notes.append("%s : modificateur « %s » sans nombre" % [nom, texte])
			continue
		var valeur := int(fin.get_string(1))
		var sujet := texte.substr(0, fin.get_start()).strip_edges().to_lower()
		if sujet.contains("spell"):
			# Un bonus aux sorts n'a pas de champ sur un OBJET.
			_recenser(recenses, "modificateur de sort", texte)
			notes.append("%s : modificateur « %s » sans champ sur un objet" % [nom, texte])
		elif sujet.contains("attack"):
			objet.bonus_attaque += valeur
		elif sujet.contains("damage"):
			degats += valeur
		elif sujet == "ac" or sujet.ends_with(" ac") or sujet.contains("armor class"):
			objet.bonus_classe_armure += valeur
		elif CARACTERISTIQUES_5E.has(sujet):
			# set() par le NOM du champ : les six bonus sont des entiers, la table les nomme.
			var champ: String = CARACTERISTIQUES_5E[sujet]
			objet.set(champ, int(objet.get(champ)) + valeur)
		else:
			_recenser(recenses, "modificateur sans champ", texte)
			notes.append("%s : modificateur « %s » sans champ" % [nom, texte])
	return degats


## Le dé d'effet d'un objet qui n'est pas une arme : le premier `<roll>` qui est une VRAIE formule
## (une potion de soins dit « 2d4+2 »). Les formules composées du compendium — les charges d'un
## bâton s'écrivent « (1d4+1)+(1d4+1)… » — ne sont pas des formules que le moteur sait lancer :
## elles sont recensées et laissées dans le texte.
static func _effet_du_texte(corps: String, nom: String, notes: PackedStringArray,
		recenses: Dictionary) -> String:
	for formule in _tous(corps, "roll"):
		var propre := formule.strip_edges()
		if _est_une_formule(propre) and propre.contains("d"):
			return propre
		if not propre.is_empty():
			_recenser(recenses, "dé hors d'une formule simple", propre)
			notes.append("%s : dé « %s » laissé au texte" % [nom, propre])
	return "0"


## ⭐ L'OBJET PORTE SON EFFET : le pouvoir d'usage d'un consommable, LU DANS SON TEXTE.
##
## Le compendium de 5e n'écrit pas ses effets dans un champ : il les RACONTE (« You regain 2d4 + 2 hit
## points when you drink this potion »). L'import ne devine donc que les familles que le moteur sait
## réellement jouer, et tout le reste part au RAPPORT, jamais perdu en silence
## (« effet de 5e non traduit »).
##
## ⚠️ C'est exactement le rôle de la colonne « OnUse » du classeur d100 : un objet sans pouvoir n'est
## qu'un prix et une description, et ni le combat ni le camp ne peuvent s'en servir (voir
## FicheEntite.get_utilisations_disponibles).
##
## ⚠️ Seuls les CONSOMMABLES en reçoivent un : un objet qu'on PORTE et qui « rend des PV » les rend en
## permanence, ce qui est une capacité OCTROYÉE (`capacites_octroyees`), pas un usage. Le classeur
## fait la même différence (voir Docs/VBA/items_vers_tres.gd).
static func _pouvoir_du_texte(corps: String, nom: String, identifiant: String,
		notes: PackedStringArray, recenses: Dictionary) -> FicheCapacite:
	if _type_du_code(_champ(corps, "type")) != GameConstants.TypeItem.CONSOMMABLE:
		return null
	var texte := _texte(corps)

	# 1. LE SOIN : « You regain 2d4 + 2 hit points ». ⚠️ La formule est prise DANS LA PHRASE et non
	#    dans le `<roll>` du fichier : celui d'une potion de croissance est sa DURÉE (« 1d4 hours »).
	var soin := RegEx.new()
	soin.compile("(?:regains?|restores?)\\s+([0-9dD][0-9dD+\\- ]*?)\\s+hit points")
	var trouve := soin.search(texte)
	if trouve != null:
		var formule := trouve.get_string(1).strip_edges().replace(" ", "")
		if _est_une_formule(formule):
			return _pouvoir_simple(nom, identifiant, GameConstants.Effect.HEAL,
				GameConstants.EffectTarget.HP, formule, 1, _duree_du_texte(texte))

	# 2. LES PV TEMPORAIRES : « you gain 10 temporary hit points that last for 1 hour » — un emprunt,
	#    avec sa durée quand le texte la donne (voir FicheEntite.appliquer_effet_hors_combat).
	var temporaires := RegEx.new()
	temporaires.compile("gain[s]?\\s+(\\d+)\\s+temporary hit points")
	var trouve_temp := temporaires.search(texte)
	if trouve_temp != null:
		notes.append("%s : PV temporaires « %s »" % [nom, trouve_temp.get_string(1)])
		return _pouvoir_simple(nom, identifiant, GameConstants.Effect.HEAL,
			GameConstants.EffectTarget.PV_TEMPORAIRES, trouve_temp.get_string(1), 1,
			_duree_du_texte(texte))

	# 3. LE RESTE : recensé, jamais perdu en silence. Les potions exotiques et les parchemins de 5e
	#    décrivent un SORT (« the effect of the enlarge/reduce spell », « cast the spell ») : il
	#    faudra les LIER à une capacité du catalogue, ce qu'aucun champ ne fait encore. Un remède qui
	#    guérit plusieurs états n'a pas non plus de champ (`statut_soigne` n'en porte qu'un).
	_recenser(recenses, "parchemin sans sort lié" if _champ(corps, "type") == "SC"
		else "effet de 5e non traduit", nom)
	return null


## Un pouvoir d'usage bâti sur UN SEUL effet. La cible est un allié : on tend une potion à un
## compagnon comme on la boit — c'est la cible que le classeur donne à ses propres objets
## (`FicheCapacite.cible`, voir l'Antidote et le Monomate du d100).
##
## ⭐ `sort_de_camp` : un remède s'utilise au camp comme en combat, c'est la définition du drapeau
## (« se lance AUSSI au camp », voir FicheCapacite.est_utilisable_au_camp).
static func _pouvoir_simple(nom: String, identifiant: String, type: GameConstants.Effect,
		cible_stat: GameConstants.EffectTarget, formule: String, duree: int = 0,
		duree_type: GameConstants.EffectDuration = GameConstants.EffectDuration.INSTANT) -> FicheCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible_stat
	effet.formule = formule
	effet.duree_tours = duree
	effet.duree_type = duree_type

	var effets: Array[EffetCapacite] = [effet]
	var pouvoir := FicheCapacite.new()
	pouvoir.id = identifiant
	pouvoir.nom = nom
	pouvoir.description = "Pouvoir d'usage de « %s » (importé du compendium de D&D 5e)." % nom
	pouvoir.type = GameConstants.TypeCapacite.ACTIF
	pouvoir.cost = GameConstants.AbilityCost.ATWILL
	pouvoir.cible = GameConstants.Target.ALLY
	pouvoir.sort_de_camp = true
	pouvoir.effets = effets
	return pouvoir


## La durée qu'un texte annonce (« for 1 hour », « for 1d4 hours ») : seule l'unité compte, car le
## moteur n'a pas de décompte en heures — un effet annoncé en heures tient toute la sortie
## (FicheEntite.DUREE_LONGUE_HORS_COMBAT, et la même règle dans appliquer_effet_hors_combat).
static func _duree_du_texte(texte: String) -> GameConstants.EffectDuration:
	var motif := RegEx.new()
	motif.compile("for\\s+\\S+\\s+hour")
	return GameConstants.EffectDuration.HOURS if motif.search(texte) != null \
		else GameConstants.EffectDuration.INSTANT


## ==============================================================================
## LECTURE DU COMPENDIUM
## ==============================================================================

## Le contenu d'une balise (la première). Vide si la balise est absente ou auto-fermée.
## ⚠️ Le motif REFUSE le caractère « / » dans la balise ouvrante : le compendium sépare ses
## paragraphes par des `<text />` auto-fermées, et un motif plus large les prendrait pour des
## ouvertures — chaque paragraphe commencerait alors par « <text> » et le texte du paragraphe
## suivant serait avalé.
static func _champ(corps: String, balise: String) -> String:
	var motif := RegEx.new()
	motif.compile("(?s)<%s[^>/]*>(.*?)</%s>" % [balise, balise])
	var trouve := motif.search(corps)
	return "" if trouve == null else trouve.get_string(1).strip_edges()


## Toutes les balises d'un même nom, dans l'ordre du fichier. Même règle que _champ pour les
## balises auto-fermées.
static func _tous(corps: String, balise: String) -> PackedStringArray:
	var motif := RegEx.new()
	motif.compile("(?s)<%s[^>/]*>(.*?)</%s>" % [balise, balise])
	var trouves := PackedStringArray()
	for trouve in motif.search_all(corps):
		trouves.append(trouve.get_string(1).strip_edges())
	return trouves


## Les paragraphes de texte d'un objet, sans les répétitions ni les lignes de service du
## compendium (« Source: Player's Handbook, page 145 », « Rarity: Uncommon »).
static func _texte(corps: String) -> String:
	var paragraphes := PackedStringArray()
	for morceau in _tous(corps, "text"):
		var propre := morceau.strip_edges()
		if propre.is_empty() or propre.begins_with("Source:") or propre.begins_with("Rarity:"):
			continue
		if not paragraphes.has(propre):
			paragraphes.append(propre)
	return "\n\n".join(paragraphes)


## Le prix d'un objet magique que le compendium laisse SANS `<value>` : la table de rareté de 5e.
## ⚠️ Ce sont des prix de TABLE, pas des prix mesurés — l'auteur les ajustera. Ils existent parce
## qu'un objet à 0 po est ignoré de la boutique : sans eux, les 856 objets merveilleux du
## compendium (dont la quasi-totalité des objets magiques) ne pourraient jamais s'acheter ni se
## vendre. Les 72 objets sans valeur ET sans rareté restent sans prix, et c'est recensé.
const PRIX_PAR_RARETE := {
	"common": 100,
	"uncommon": 500,
	"rare": 5000,
	"very rare": 50000,
	"legendary": 500000,
}


## Le prix, en PIÈCES D'OR entières. Le compendium écrit « 2gp », « 4sp », « 5cp », « 1pp ».
## ⚠️ `valeur_or` est un entier : un objet qui vaut moins d'une pièce d'or vaut 1 po, car un prix
## à 0 veut dire « sans prix » — et la boutique ignore alors l'objet, ce qui le ferait disparaître
## du jeu au lieu d'être un peu trop cher.
##
## Sans `<value>`, c'est la RARETÉ qui donne le prix (voir PRIX_PAR_RARETE) ; sans l'un ni l'autre,
## l'objet n'a pas de prix.
static func _valeur_or(prix: String, rarete: String = "") -> int:
	var propre := prix.strip_edges().to_lower()
	if propre.is_empty():
		return int(PRIX_PAR_RARETE.get(rarete.strip_edges().to_lower(), 0))
	var nombre := propre
	var unite := ""
	for suffixe in ["pp", "ep", "gp", "sp", "cp"]:
		if propre.ends_with(suffixe):
			unite = suffixe
			nombre = propre.trim_suffix(suffixe)
			break
	var quantite := float(nombre.replace(",", ""))
	if unite.is_empty():
		return maxi(0, roundi(quantite))
	var en_or := quantite
	match unite:
		"pp": en_or = quantite * 10.0
		"ep": en_or = quantite * 0.5
		"sp": en_or = quantite * 0.1
		"cp": en_or = quantite * 0.01
	return maxi(1, roundi(en_or))


## Une formule de dés PLAUSIBLE : des chiffres, des « d », des signes, des espaces, et au moins
## un chiffre. ⚠️ On ne demande PAS à l'évaluateur de trancher : il accepte en silence ce qu'il ne
## comprend pas et rend un nombre. ⚠️ Les PARENTHÈSES sont refusées : le compendium écrit les
## charges d'un bâton « (1d4+1)+(1d4+1)… », que l'évaluateur du moteur ne sait pas additionner —
## une telle formule ne ferait rien du tout, en silence.
static func _est_une_formule(texte: String) -> bool:
	var propre := texte.strip_edges()
	if propre.is_empty():
		return false
	var motif := RegEx.new()
	motif.compile("^[-+0-9d ]+$")
	if motif.search(propre) == null:
		return false
	motif.compile("[0-9]")
	return motif.search(propre) != null


## ==============================================================================
## LE MANIFESTE ET LES OUTILS
## ==============================================================================

## L'identifiant d'un objet : son nom en minuscules, la ponctuation remplacée par un souligné.
## Même règle que l'import des monstres 5e, pour que les deux catalogues se lisent pareil.
static func _slug(nom: String) -> String:
	var propre := nom.strip_edges().to_lower()
	var sortie := ""
	for i in propre.length():
		var c := propre.substr(i, 1)
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			sortie += c
		elif c == " " or c == "-" or c == "'" or c == "," or c == "/" or c == "(" or c == ")":
			sortie += "_"
	while sortie.contains("__"):
		sortie = sortie.replace("__", "_")
	return sortie.trim_prefix("_").trim_suffix("_")


static func _lire_manifeste(chemin: String = FICHIER_MANIFESTE) -> PackedStringArray:
	var connus := PackedStringArray()
	if not FileAccess.file_exists(chemin):
		return connus
	for ligne in FileAccess.get_file_as_string(chemin).split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			connus.append(propre)
	return connus


## Le manifeste après un import : ce qui vient d'être écrit, plus ce qui existe encore sur le
## disque. Une fiche supprimée à la main est donc OUBLIÉE, et l'import ne la ressuscite pas.
## `dossier` : celui des fiches décrites par ce manifeste (les objets, ou leurs pouvoirs).
static func _manifeste_complet(ecrits: PackedStringArray, connus: PackedStringArray,
		dossier: String = DOSSIER_SORTIE) -> PackedStringArray:
	var complet := PackedStringArray()
	for identifiant in connus:
		if identifiant in ecrits:
			continue
		if FileAccess.file_exists("%s/%s.tres" % [dossier, identifiant]):
			complet.append(identifiant)
	for identifiant in ecrits:
		if not complet.has(identifiant):
			complet.append(identifiant)
	return complet


static func _ecrire_manifeste(identifiants: PackedStringArray, chemin: String = FICHIER_MANIFESTE) -> void:
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	if fichier == null:
		return
	fichier.store_string("\n".join(identifiants) + "\n")
	fichier.close()


static func _recenser(recenses: Dictionary, colonne: String, valeur: String) -> void:
	if valeur.is_empty():
		return
	if not recenses.has(colonne):
		recenses[colonne] = {}
	var vus: Dictionary = recenses[colonne]
	vus[valeur] = true


static func _rapport(ecrits: PackedStringArray, proteges: PackedStringArray,
		notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	return {
		"ecrits": ecrits, "proteges": proteges, "notes": notes,
		"erreurs": erreurs, "recenses": recenses
	}
