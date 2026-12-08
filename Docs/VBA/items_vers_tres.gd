## ==============================================================================
## IMPORT DES OBJETS DU CLASSEUR (feuille « Item data »)
## ==============================================================================
##
## Lit `Docs/VBA/item_data.tsv` (extrait de CampaignPS4.xlsm par `xlsm_vers_tsv.gd`) et écrit un
## `FicheItem` par objet dans `res://Resources/Items/d100_ps4/`. Relançable à volonté : l'import
## est idempotent et n'écrit QUE dans son dossier (les objets écrits à la main vivent ailleurs).
##
## COLONNES RETENUES
##   Item                            → nom + identifiant (slug)
##   Slot                            → emplacement : la feuille a EXACTEMENT les quinze
##                                     emplacements de GameConstants.SlotType, dans l'ordre
##   Price                           → valeur_or
##   Niv                             → stats_requirements[6], le niveau minimum d'usage
##   For Con Dex Agi Int Men         → bonus_force / constitution / dexterite / agilite /
##                                     intelligence / mental
##   Att Mag Def Mdf                 → bonus_attaque / magie / classe_armure / mdf
##   les 24 noms d'éléments          → bonus_resistances (le classeur donne un MULTIPLICATEUR,
##                                     le moteur un POURCENTAGE : voir _resistance). Seul ce qui
##                                     n'est pas « normal » est écrit, pour garder la fiche lisible
##   Element                         → effet_type : le type de dégâts de l'arme
##   BitField                        → bit 1 : arme à DEUX MAINS (l'emplacement, que « Slot » ne dit
##                                     pas) ; bit 2 : arme MULTITARGET, qui frappe tout un groupe
##                                     (voir FicheItem.attaque_le_groupe)
##   (portée)                        → une décision du MOTEUR, pas du classeur : les armes qu'on
##                                     lance ou qu'on pointe atteignent la 3e ligne, tout le reste
##                                     est de contact (voir PORTEE_DISTANCE)
##   OnUse                           → capacite_utilisation (le pouvoir lancé quand on s'en sert)
##   OnHit                           → capacites_sur_touche (le pouvoir qui part quand ça touche)
##   Charges                         → charges_max
##   Notes / Tooltip                 → description
##
## COLONNES SANS CHAMP DANS LE MOTEUR (recensées, jamais devinées)
##   Restriction        un masque de bits : la légende n'est pas connue, donc l'objet reste
##                      utilisable par toutes les classes (à confirmer, comme le fut OptBit)
##   BitField (bit 1)   n'est PAS ignoré : c'est lui qui donne l'emplacement « deux mains » d'une
##                      arme, que la colonne « Slot » ne dit pas (voir _emplacement)
##   DropMin/DropMax/DropRate/DropState, MinLvl/MaxLvl   ils décrivent QUAND l'objet tombe :
##                      c'est l'affaire d'une table de butin, pas d'un objet
##   ⚠️ La feuille ne donne AUCUN dé de dégâts : le d100 calcule par Att contre Def, donc
##   `effet_value` reste « 0 » au lieu de mentir avec le 1d6 par défaut.

const CHEMIN_TSV := "res://Docs/VBA/item_data.tsv"
const DOSSIER_SORTIE := "res://Resources/Items/d100_ps4"
const OUTIL_POUVOIRS := preload("res://Docs/VBA/pouvoirs_vers_tres.gd")
## Les définitions de classes : elles donnent l'ordre des dix héros du d100, dont la colonne
## « Restriction » désigne les classes par un bit.
const DEFINITIONS := preload("res://Engine/fiches/definitions_personnage.gd")

## La première ligne du classeur occupe un emplacement libre : ce n'est pas un objet.
const LIGNE_VIDE := "Empty"

## ==============================================================================
## LA LÉGENDE DU CLASSEUR (donnée par son auteur)
## ==============================================================================
##
## « Constants for item slots », écrites noir sur blanc dans la feuille : 0 = ligne libre,
## 1 = arme, 2 = bouclier, 3 = armure, 4 = casque, 5 = cape, 6 = bracelet, 7 = bottes,
## 8 = ceinture, 9 = gants, 10 = jambières, 11 = amulette, 12 = anneau, 13 = munitions,
## 14 = divers, 15 = consommable.
##
## ⚠️ CES NUMÉROS NE SONT PAS CEUX DE GameConstants.SlotType, qui range les trois emplacements de
## main en tête (0 = AUCUN, 1 = MAIN_D, 2 = MAIN_G, 3 = DEUX_MAINS, 4 = TORSE…). Une
## correspondance « même indice » se trompe EN SILENCE : elle pose une armure sur les deux mains
## et un casque sur le torse. Que les deux listes comptent quinze entrées ne prouve rien — c'est
## la table ci-dessous, ou rien.
const SLOTS_DU_CLASSEUR := {
	1: GameConstants.SlotType.MAIN_D,     # ITEM_WEAPON (une arme à deux mains passe en DEUX_MAINS)
	2: GameConstants.SlotType.MAIN_G,     # ITEM_SHIELD
	3: GameConstants.SlotType.TORSE,      # ITEM_ARMOR
	4: GameConstants.SlotType.TETE,       # ITEM_HELM
	5: GameConstants.SlotType.EPAULES,    # ITEM_CLOAK (les capes)
	6: GameConstants.SlotType.BRAS,       # ITEM_BRACER
	7: GameConstants.SlotType.PIEDS,      # ITEM_BOOT
	8: GameConstants.SlotType.TAILLE,     # ITEM_BELT
	9: GameConstants.SlotType.MAINS,      # ITEM_GLOVES
	10: GameConstants.SlotType.JAMBES,    # ITEM_LEGGINGS
	11: GameConstants.SlotType.AMULETTE,  # ITEM_AMULET
	12: GameConstants.SlotType.ANNEAU_G,  # ITEM_RING
	13: GameConstants.SlotType.AUCUN,     # ITEM_AMMO : le moteur n'a pas d'emplacement de munitions
	14: GameConstants.SlotType.AUCUN,     # ITEM_MISC
	15: GameConstants.SlotType.AUCUN,     # ITEM_CONSUMABLE
}

const SLOT_ARME: int = 1
const SLOT_BOUCLIER: int = 2
const SLOT_CONSOMMABLE: int = 15

## Le type d'objet se déduit de l'emplacement du classeur, jamais du nom (la feuille dit
## « ITEM_SHIELD » : inutile de chercher le mot « shield »).
const TYPE_PAR_SLOT := {
	SLOT_ARME: GameConstants.TypeItem.ARME,
	SLOT_BOUCLIER: GameConstants.TypeItem.BOUCLIER,
	3: GameConstants.TypeItem.ARMURE,    # ITEM_ARMOR
	4: GameConstants.TypeItem.ARMURE,    # ITEM_HELM
	5: GameConstants.TypeItem.ARMURE,    # ITEM_CLOAK
	6: GameConstants.TypeItem.ARMURE,    # ITEM_BRACER
	7: GameConstants.TypeItem.ARMURE,    # ITEM_BOOT
	8: GameConstants.TypeItem.ARMURE,    # ITEM_BELT
	9: GameConstants.TypeItem.ARMURE,    # ITEM_GLOVES
	10: GameConstants.TypeItem.ARMURE,   # ITEM_LEGGINGS
	11: GameConstants.TypeItem.ACCESSOIRE, # ITEM_AMULET
	12: GameConstants.TypeItem.ACCESSOIRE, # ITEM_RING
	13: GameConstants.TypeItem.MISC,     # ITEM_AMMO
	14: GameConstants.TypeItem.MISC,     # ITEM_MISC
	SLOT_CONSOMMABLE: GameConstants.TypeItem.CONSOMMABLE,
}

## Les deux bits de « BitField », tels que le VBA les nomme (SpecificFunctions.bas:51-52) : le
## premier dit « deux mains » (la feuille n'a pas d'emplacement pour ça), le second que l'arme
## frappe un GROUPE ENTIER — c'est le W_MULTITARGET dont son ArenaCombat se sert pour proposer
## l'action « Multi attack » à la place d'« Attack » (ArenaCombat.frm:349).
const BIT_DEUX_MAINS: int = 1
const BIT_MULTITARGET: int = 2

## ⚠️ LA PORTÉE EST UNE DÉCISION DU MOTEUR, PAS DU CLASSEUR : le jeu d'origine n'avait aucune notion
## de distance (tout se jouait au même plan), et ni la feuille ni le VBA n'en disent un mot. Ces
## armes sont celles qu'on LANCE ou qu'on POINTE, et elles atteignent la troisième ligne — c'est
## l'auteur du classeur qui l'a demandé, « ce qui porte un nom de fusil » compris :
##   • le boomerang, les sept « slashers » et les trois « pulse » (les armes de GROUPE du bit 2) ;
##   • les armes à feu et les arbalètes, qui ne visent qu'UN ennemi et portent quand même loin.
## Tout le reste — épées, haches, dagues, masses, griffes, cannes, rod, baguettes — est une arme de
## contact, portée 1.
const PORTEE_DISTANCE: int = 3
const FRAGMENTS_A_DISTANCE: PackedStringArray = [
	"boomerang", "slasher", "pulse", "shotgun", "rifle", "launcher", "crossbow",
	"buster", "eraser", "impacter",
]


## ==============================================================================
## L'IMPORT
## ==============================================================================

static func importer(apercu: int = 0) -> Dictionary:
	var ecrits := PackedStringArray()
	var notes := PackedStringArray()
	var erreurs := PackedStringArray()
	var recenses := {}
	var vides := 0

	var texte := FileAccess.get_file_as_string(CHEMIN_TSV)
	if texte.is_empty():
		erreurs.append("Feuille introuvable : %s" % CHEMIN_TSV)
		return _rapport(ecrits, notes, erreurs, recenses)
	DirAccess.make_dir_recursive_absolute(DOSSIER_SORTIE)

	var index_pouvoirs := _index_pouvoirs()
	var lignes := texte.split("\n")
	var entete := lignes[0].split("\t")

	for i in range(1, lignes.size()):
		var colonnes := lignes[i].split("\t")
		if colonnes.size() < entete.size():
			continue
		var ligne := {}
		for j in range(entete.size()):
			ligne[entete[j]] = colonnes[j].strip_edges()
		if ligne["Item"].is_empty() or ligne["Item"] == LIGNE_VIDE:
			vides += 1
			continue

		var identifiant: String = OUTIL_POUVOIRS._slug(ligne["Item"])
		if identifiant.is_empty():
			erreurs.append("Nom sans identifiant utilisable : « %s »" % ligne["Item"])
			continue

		var item := _fabriquer(ligne, identifiant, index_pouvoirs, notes, erreurs, recenses)
		var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, identifiant]
		if ResourceSaver.save(item, chemin) != OK:
			erreurs.append("Échec d'écriture pour « %s »" % ligne["Item"])
			continue
		ecrits.append(identifiant)
		if apercu > 0 and ecrits.size() <= apercu:
			notes.append("exemple : %s" % _resume(item))

	notes.append("lignes sans objet (Item vide ou « %s ») : %d" % [LIGNE_VIDE, vides])
	return _rapport(ecrits, notes, erreurs, recenses)


## Un objet à partir d'une ligne du classeur.
static func _fabriquer(ligne: Dictionary, identifiant: String, index_pouvoirs: Dictionary,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> FicheItem:
	var item := FicheItem.new()
	item.id = identifiant
	item.nom = ligne["Item"]
	item.valeur_or = _entier(ligne["Price"])

	var bits := _entier(ligne["BitField"])
	item.emplacement = _emplacement(ligne["Slot"], bits, ligne["Item"], recenses)
	item.type = _type(ligne["Slot"], item.emplacement)

	# ⚠️ La feuille ne donne AUCUN dé de dégâts : le d100 calcule par Att contre Def. Un « 0 »
	# explicite vaut mieux que le 1d6 par défaut, qui mentirait sur ce que fait l'arme.
	item.effet_value = "0"

	var niveau := _entier(ligne["Niv"])
	if niveau > 0:
		item.stats_requirements = [0, 0, 0, 0, 0, 0, niveau]

	# Les six caractéristiques et les quatre dérivées : l'objet les AJOUTE (bonus).
	item.bonus_force = _entier(ligne["For"])
	item.bonus_constitution = _entier(ligne["Con"])
	item.bonus_dexterite = _entier(ligne["Dex"])
	item.bonus_agilite = _entier(ligne["Agi"])
	item.bonus_intelligence = _entier(ligne["Int"])
	item.bonus_mental = _entier(ligne["Men"])
	item.bonus_attaque = _entier(ligne["Att"])
	item.bonus_magie = _entier(ligne["Mag"])
	item.bonus_classe_armure = _entier(ligne["Def"])
	item.bonus_mdf = _entier(ligne["Mdf"])

	# Les 24 résistances : même axe que les monstres, retourné et multiplié par cent.
	for nom_element in OUTIL_POUVOIRS.ELEMENTS:
		if not ligne.has(nom_element):
			continue
		var valeur := _resistance(ligne[nom_element])
		if valeur != 0:
			var type_degat: GameConstants.TypeDegats = OUTIL_POUVOIRS.ELEMENTS[nom_element]
			item.bonus_resistances[type_degat] = valeur
		_recenser(recenses, "résistances", ligne[nom_element])

	# Le type de dégâts de l'arme, et sa portée si elle se lance.
	var element: String = ligne["Element"].strip_edges()
	if not element.is_empty() and element != "None":
		var type_element: GameConstants.TypeDegats = OUTIL_POUVOIRS.ELEMENTS.get(element, -1)
		if type_element >= 0:
			item.effet_type = type_element
		else:
			_recenser(recenses, "Element (inconnu)", element)
	# ⭐ LE BIT 2 NE DIT PAS « ARME À DISTANCE » — cette lecture était une supposition, et le VBA la
	# dément : c'est le W_MULTITARGET du classeur (SpecificFunctions.bas:52), dont son ArenaCombat se
	# sert pour proposer « Multi attack » au lieu d'« Attack » (ArenaCombat.frm:349). L'arme tombe
	# donc sur tout un GROUPE, et c'est à la fiche de l'objet de le dire.
	#
	# ⚠️ La portée de 2 que ces armes reçoivent est, elle, une décision de GRILLE : le classeur n'a
	# aucune notion de distance (son jeu d'origine n'a pas de lignes). Un boomerang ou un laser se
	# lancent de la seconde ligne, et c'est la portée qu'ils avaient déjà — la retirer demanderait de
	# savoir quoi mettre à la place.
	if (bits & BIT_MULTITARGET) != 0:
		item.attaque_le_groupe = true
	# ⚠️ La PORTÉE, elle, ne se lit PAS dans le bit : les armes à feu visent souvent UNE cible et
	# portent quand même loin. Le classeur n'en dit rien, c'est donc le NOM de l'arme qui la donne
	# (voir PORTEE_DISTANCE) — et le boomerang, qui est multitarget, est de toute façon dans la liste.
	var a_distance := false
	for fragment in FRAGMENTS_A_DISTANCE:
		if item.nom.to_lower().contains(fragment):
			a_distance = true
			break
	item.portee = PORTEE_DISTANCE if a_distance else 1
	if bits != 0:
		_recenser(recenses, "BitField", ligne["BitField"])

	# ⭐ LES POUVOIRS DE LA FEUILLE NE VONT PAS TOUS AU MÊME ENDROIT :
	#   « OnUse » sur un CONSOMMABLE → capacite_utilisation : le pouvoir de la potion, qui s'épuise
	#     en l'utilisant (Monomate, les Dews, Dynamite).
	#   « OnUse » sur tout le reste → capacites_octroyees, À VOLONTÉ : une arme ou une armure
	#     OCTROIE son pouvoir (Tornado dagger, Flame sword, Thunder axe, Psycho wand, Swift helm)
	#     sans s'user. Mesuré dans la feuille : les 22 OnUse sont TOUS à « Charges » = 0, donc -1.
	#   « OnHit » → capacites_sur_touche : celui qui part au coup qui touche.
	for nom_pouvoir in _liste(ligne["OnUse"]):
		var capacite := _capacite(nom_pouvoir, index_pouvoirs, erreurs)
		if capacite == null:
			continue
		if item.type == GameConstants.TypeItem.CONSOMMABLE:
			item.capacite_utilisation.append(capacite)
		else:
			item.capacites_octroyees.append(capacite)
	for nom_pouvoir in _liste(ligne["OnHit"]):
		var capacite := _capacite(nom_pouvoir, index_pouvoirs, erreurs)
		if capacite != null:
			item.capacites_sur_touche.append(capacite)

	item.charges_max = _entier(ligne["Charges"])
	item.detruire_si_vide = item.charges_max > 0
	# ⭐ LES CHARGES DES POUVOIRS OCTROYÉS : la feuille n'a qu'UNE colonne « Charges » (col 43), et
	# elle vaut 0 partout — donc « à volonté », la convention du moteur étant -1. Les trois tableaux
	# sont PARALLÈLES à capacites_octroyees : on les complète jusqu'à sa taille, sans jamais écraser
	# ce qui serait déjà rempli. Seul power_charges reçoit une valeur : la recharge journalière et la
	# casse n'ont AUCUNE colonne dans la feuille, elles se posent à la main sur le .tres.
	var charge := -1 if item.charges_max <= 0 else item.charges_max
	while item.power_charges.size() < item.capacites_octroyees.size():
		item.power_charges.append(charge)
	while item.power_daily_recharge.size() < item.capacites_octroyees.size():
		item.power_daily_recharge.append("")
	while item.power_break_chance_on_use.size() < item.capacites_octroyees.size():
		item.power_break_chance_on_use.append(0)

	# ⚠️ La feuille recopie SOUVENT le même texte dans « Notes » ET dans « Tooltip » (« A thrown
	# weapon » dans les deux colonnes du Boomerang) : sans le `has`, chaque objet portait sa
	# description en double dans le moteur. On ne garde donc le second que s'il dit autre chose.
	var description := PackedStringArray()
	for colonne in ["Notes", "Tooltip"]:
		var texte: String = ligne[colonne].strip_edges()
		if not texte.is_empty() and not description.has(texte):
			description.append(texte)
	item.description = "\n".join(description)

	# La restriction : un objet unique, ou les classes autorisées.
	_appliquer_restriction(item, ligne["Restriction"], recenses, erreurs)

	# Colonnes recensées : elles existent dans la feuille, elles n'ont pas de champ ici.
	for colonne in ["DropMin", "DropMax", "DropRate", "DropState", "MinLvl", "MaxLvl"]:
		_recenser(recenses, colonne, ligne[colonne])
	return item


## ==============================================================================
## OUTILS
## ==============================================================================

## L'emplacement : la table de la légende du classeur, jamais un indice repris tel quel (son ordre
## n'est pas celui de GameConstants.SlotType). Un bit de « deux mains » sur une arme la range dans
## DEUX_MAINS, le seul emplacement que la feuille ne sait pas dire.
static func _emplacement(slot: String, bits: int, nom: String,
	recenses: Dictionary) -> GameConstants.SlotType:
	var numero := _entier(slot)
	if not SLOTS_DU_CLASSEUR.has(numero):
		_recenser(recenses, "Slot (inconnu)", slot)
		return GameConstants.SlotType.AUCUN
	var emplacement: GameConstants.SlotType = SLOTS_DU_CLASSEUR[numero]
	if numero == SLOT_ARME and (bits & BIT_DEUX_MAINS) != 0:
		return GameConstants.SlotType.DEUX_MAINS
	return emplacement


## Le type d'objet, d'après l'emplacement du classeur.
static func _type(slot: String, emplacement: GameConstants.SlotType) -> GameConstants.TypeItem:
	var numero := _entier(slot)
	if TYPE_PAR_SLOT.has(numero):
		return TYPE_PAR_SLOT[numero]
	if emplacement == GameConstants.SlotType.AUCUN:
		return GameConstants.TypeItem.MISC
	return GameConstants.TypeItem.ARMURE if emplacement in [
		GameConstants.SlotType.TORSE, GameConstants.SlotType.TETE,
		GameConstants.SlotType.EPAULES, GameConstants.SlotType.BRAS,
		GameConstants.SlotType.MAINS, GameConstants.SlotType.TAILLE,
		GameConstants.SlotType.JAMBES, GameConstants.SlotType.PIEDS
	] else GameConstants.TypeItem.MISC


## Le bit de l'objet unique : l'objet ne se vend ni ne se jette (Elsydeon, l'épée de Chaz, vaut
## 1025 = ce bit + le sien). Le moteur a déjà les deux champs correspondants.
##
## ⚠️ Il est AU-DESSUS des bits de classe, et non en dessous : c'est la donnée qui l'a dit. Avec
## le bit de poids faible, 58 objets ordinaires (la Dague, l'Épée d'acier, les boucliers de cuir)
## seraient devenus invendables, ce qu'aucun jeu ne fait.
const RESTRICTION_OBJET_UNIQUE: int = 1 << 10

## Les bits de classe (1, 2, 4 … 512) désignent les dix héros du d100, dans l'ordre de leurs
## identifiants — l'ordre du classeur. La colonne n'emploie aucun autre bit.
static func _classes_par_restriction() -> Array[int]:
	var ids: Array[int] = []
	for classe in DEFINITIONS.get_classes_du_systeme(GameConstants.SystemeRegles.D100):
		if classe.pv_depart > 0:
			ids.append(classe.id)
	ids.sort()
	return ids


## Applique la colonne « Restriction » : le bit 1 rend l'objet ni vendable ni jetable, les suivants
## limitent son port aux classes désignées. Un bit qui ne correspond à rien est SIGNALÉ, jamais
## ignoré en silence (c'est ainsi qu'on verra un jour que la légende a changé).
static func _appliquer_restriction(item: FicheItem, valeur: String, recenses: Dictionary,
	erreurs: PackedStringArray) -> void:
	var bits := _entier(valeur)
	if bits <= 0:
		return
	_recenser(recenses, "Restriction", valeur)

	if (bits & RESTRICTION_OBJET_UNIQUE) != 0:
		item.sellable = false
		item.droppable = false

	var ids := _classes_par_restriction()
	var classes: Array[GameConstants.Classes] = []
	var reste := bits & ~RESTRICTION_OBJET_UNIQUE
	for i in range(ids.size()):
		var bit := 1 << i
		if (reste & bit) != 0:
			classes.append(ids[i] as GameConstants.Classes)
			reste &= ~bit
	if not classes.is_empty():
		item.classes_autorisees = classes
	if reste != 0:
		erreurs.append("« %s » : bits de restriction inconnus (%d)" % [item.nom, reste])


## Le classeur donne un MULTIPLICATEUR de dégâts (1 = normal, 1,25 = vulnérable, 0 = insensible),
## le moteur un POURCENTAGE de résistance : même axe, retourné et multiplié par cent.
static func _resistance(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if not propre.is_valid_float():
		return 0
	return roundi((1.0 - float(propre)) * 100.0)


static func _entier(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_valid_int():
		return int(propre)
	if propre.is_valid_float():
		return int(float(propre))
	return 0


## Une cellule qui peut porter plusieurs noms (« A//B », ou le « (hit) » du classeur en plus).
static func _liste(valeur: String) -> PackedStringArray:
	var noms := PackedStringArray()
	for morceau in valeur.replace(",", "//").split("//"):
		var propre := morceau.strip_edges()
		if not propre.is_empty():
			noms.append(propre)
	return noms


## Deux noms de pouvoir se ressemblent s'ils ne diffèrent que par la casse, les espaces ou la
## ponctuation (« WarCry » / « War cry », « ShadowBlade (hit) » / « Shadow blade »).
static func _cle(nom: String) -> String:
	var propre := nom.to_lower()
	for ponctuation in [" ", "_", "-", "'", "(", ")", ".", ":"]:
		propre = propre.replace(ponctuation, "")
	return propre


static func _index_pouvoirs() -> Dictionary:
	var index := {}
	_indexer("res://Resources/Powers", index)
	return index


static func _indexer(dossier: String, index: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(dossier):
		return
	for fichier in DirAccess.get_files_at(dossier):
		if not fichier.ends_with(".tres"):
			continue
		var capacite: FicheCapacite = load("%s/%s" % [dossier, fichier])
		if capacite != null and not capacite.nom.is_empty():
			index[_cle(capacite.nom)] = "%s/%s" % [dossier, fichier]
	for sous_dossier in DirAccess.get_directories_at(dossier):
		_indexer("%s/%s" % [dossier, sous_dossier], index)


## Le pouvoir portant un nom du classeur. ⚠️ Le suffixe « (hit) » fait partie du NOM dans la
## feuille des pouvoirs (« ShadowBlade (hit) » s'appelle comme ça) : on cherche donc le nom entier
## d'abord, puis sans la parenthèse — `_cle()` enlève la ponctuation, ce qui rapproche les deux
## graphies de toute façon.
static func _capacite(nom: String, index: Dictionary, erreurs: PackedStringArray) -> FicheCapacite:
	var candidats := PackedStringArray([_cle(nom)])
	var parenthese := nom.find("(")
	if parenthese > 0:
		candidats.append(_cle(nom.substr(0, parenthese).strip_edges()))
	for candidat in candidats:
		var chemin: String = index.get(candidat, "")
		if not chemin.is_empty():
			return load(chemin)
	erreurs.append("pouvoir introuvable : « %s »" % nom)
	return null


static func _recenser(recenses: Dictionary, colonne: String, valeur: String) -> void:
	if valeur.is_empty():
		return
	if not recenses.has(colonne):
		recenses[colonne] = {}
	var vus: Dictionary = recenses[colonne]
	vus[valeur] = true


static func _resume(item: FicheItem) -> String:
	var morceaux := PackedStringArray()
	for texte in [item.get_bonus_texte(), item.get_degats_texte(), item.get_restrictions_texte()]:
		if not texte.is_empty():
			morceaux.append(texte)
	return "%s [%s, %s, %d po] %s" % [
		item.nom, GameConstants.SlotType.keys()[item.emplacement],
		GameConstants.TypeItem.keys()[item.type], item.valeur_or, " — ".join(morceaux)
	]


static func _rapport(ecrits: PackedStringArray, notes: PackedStringArray,
	erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	var colonnes := PackedStringArray()
	for colonne in recenses:
		var valeurs: Dictionary = recenses[colonne]
		colonnes.append("%s (%d valeur(s))" % [colonne, valeurs.size()])
	return {
		"ecrits": ecrits,
		"notes": notes,
		"erreurs": erreurs,
		"recenses": recenses,
		"colonnes_recensees": colonnes,
	}
