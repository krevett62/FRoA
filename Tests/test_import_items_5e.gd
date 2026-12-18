extends Node
## L'IMPORT DES OBJETS DU COMPENDIUM D&D 5e VERS LE SYSTÈME d20.
##
## `Outils/items_5e_vers_tres.gd` lit `Docs/XML/DD5_Item.xml` et écrit un `FicheItem` par objet
## dans `res://Resources/Items/d20_custom/`. Ce fichier surveille les deux moitiés :
##
##  • les CONVERSIONS, sur des extraits du compendium écrits ici — c'est là que vivent les pièges
##    (un code de type qu'on croirait numéroté comme `SlotType`, une propriété d'arme que le
##    moteur ne connaît pas, un modificateur écrit en toutes lettres, un prix en pièces de
##    cuivre), et un test qui n'interroge que le disque ne les verrait jamais ;
##  • les FICHES ÉCRITES, sur trois objets relevés un à un — la dague, la cotte de mailles et la
##    potion de soins — puis sur tout le manifeste, pour que rien d'absurde ne s'écrive en masse.
##
## ⚠️ Le test ne fait qu'écrire dans le dossier de sortie l'import relancé ailleurs : il LIT les
## ressources, il ne les fabrique pas.

var echecs: Array[String] = []

const OUTIL := preload("res://Outils/items_5e_vers_tres.gd")
const DOSSIER := "res://Resources/Items/d20_custom"
## ⚠️⚠️ LES FICHES DE 5e VIVENT DANS DEUX DOSSIERS, ET C'EST L'AUTEUR QUI LES RÉPARTIT : l'import écrit dans
## `d20_custom`, et tout objet RETOUCHÉ À LA MAIN — un trésor dont on a vérifié la valeur, un équipement dont
## on a éprouvé la mécanique — part dans `d20_edited` pour survivre à un ré-import. Un test qui ne lit qu'un
## dossier ne voit plus que la moitié du catalogue et croit à un import raté (même règle, écrite en toutes
## lettres, que test_gabarit_monstres, test_capacites_hors_regles et test_menu_camp).
const DOSSIERS: Array[String] = [
	"res://Resources/Items/d20_custom",
	"res://Resources/Items/d20_edited",
]
const DOSSIER_POUVOIRS := "res://Resources/Powers/d20_custom"
const MANIFESTE := "res://Docs/XML/items_5e_importes.txt"
## Les armes que le compendium déclare SANS dégâts : un filet retient sa cible, il ne la blesse
## pas — c'est le même cas que le filet des monstres, dont les dégâts valent « 0 ». Nommées une par
## une, pour que toute AUTRE arme à « 0 » fasse bien échouer le test.
const ARMES_SANS_DEGATS := ["net_of_warning"]
## ⭐⭐ LES CATÉGORIES DE CAPACITÉ QUI APPARTIENNENT À UN PERSONNAGE, PAS À UN OBJET : une aptitude, un don,
## une compétence, un sort. Celles-là peuvent vivre dans le dossier des pouvoirs sans qu'aucune fiche d'objet
## ne les référence — c'est le cas de « se_cacher », l'aptitude que réclame le patron de cachette du combat.
const CATEGORIES_DE_PERSONNAGE: Array[String] = ["Aptitude", "Don", "Compétence", "Sort"]


## ==============================================================================
## 1. LES TYPES DU COMPENDIUM
## ==============================================================================

func test_les_types_du_compendium() -> void:
	_debut("Chaque code de type de 5e a son type ET son emplacement")
	# ⚠️ LE PIÈGE : les deux listes comptent des entrées, mais elles ne se ressemblent PAS. Le
	# classeur range 1 = arme, 2 = bouclier, 3 = armure là où `SlotType` dit 1 = MAIN_D,
	# 2 = MAIN_G, 3 = DEUX_MAINS. Une correspondance « même indice » rangerait donc les armures
	# dans les mains. Ces deux codes sont vérifiés nommément pour cette raison.
	_egal(OUTIL._type_du_code("HA"), GameConstants.TypeItem.ARMURE, "HA est une armure")
	_egal(OUTIL._emplacement_du_code("HA"), GameConstants.SlotType.TORSE, "…et va sur le torse")
	_egal(OUTIL._type_du_code("S"), GameConstants.TypeItem.BOUCLIER, "S est un bouclier")
	_egal(OUTIL._emplacement_du_code("S"), GameConstants.SlotType.MAIN_G, "…et va en main gauche")
	_egal(OUTIL._type_du_code("M"), GameConstants.TypeItem.ARME, "M est une arme de mêlée")
	_egal(OUTIL._emplacement_du_code("M"), GameConstants.SlotType.MAIN_D, "…en main droite")
	_egal(OUTIL._type_du_code("$"), GameConstants.TypeItem.TRESOR, "$ est un trésor")
	_egal(OUTIL._emplacement_du_code("$"), GameConstants.SlotType.AUCUN, "…qui ne s'équipe pas")
	_egal(OUTIL._type_du_code("P"), GameConstants.TypeItem.CONSOMMABLE, "P est un consommable")
	_egal(OUTIL._type_du_code("RG"), GameConstants.TypeItem.ACCESSOIRE, "RG est un accessoire")
	_egal(OUTIL._emplacement_du_code("RG"), GameConstants.SlotType.ANNEAU_G, "…un anneau")

	# Les seize codes du compendium sont tous connus : aucun objet ne tombe dans « type inconnu ».
	var codes := ["M", "W", "G", "MA", "$", "HA", "R", "LA", "P", "RG", "A", "WD", "SC", "ST", "RD", "S"]
	_egal(codes.size(), 16, "Seize codes ont été relevés dans le compendium")
	for code in codes:
		_verifier(OUTIL.TYPES_5E.has(code), "Le code « %s » est connu de l'import" % code)
	_egal(OUTIL.TYPES_5E.size(), 16, "…et l'import n'en connaît pas d'autre")
	_fin("Chaque code de type de 5e a son type ET son emplacement")


## ==============================================================================
## 2. LE PRIX
## ==============================================================================

func test_le_prix_en_pieces_d_or() -> void:
	_debut("Un prix écrit en pièces devient un nombre de pièces d'or")
	_egal(OUTIL._valeur_or("2gp"), 2, "2 pièces d'or font 2")
	_egal(OUTIL._valeur_or("75gp"), 75, "75 pièces d'or font 75")
	_egal(OUTIL._valeur_or("1pp"), 10, "Une pièce de platine vaut dix pièces d'or")
	_egal(OUTIL._valeur_or(""), 0, "Sans prix, l'objet n'en a pas (la boutique l'ignore)")
	# ⚠️ Sans `<value>`, c'est la RARETÉ qui donne le prix : sans elle, les 856 objets merveilleux
	# du compendium resteraient invisibles chez le marchand (un objet à 0 po n'est pas vendable).
	_egal(OUTIL._valeur_or("", "Common"), 100, "Un objet commun vaut 100 po")
	_egal(OUTIL._valeur_or("", "Uncommon"), 500, "Un peu commun vaut 500 po")
	_egal(OUTIL._valeur_or("", "Rare"), 5000, "Un rare vaut 5 000 po")
	_egal(OUTIL._valeur_or("", "Very Rare"), 50000, "Un très rare vaut 50 000 po")
	_egal(OUTIL._valeur_or("", "Legendary"), 500000, "Un légendaire vaut 500 000 po")
	_egal(OUTIL._valeur_or("", "Artifact"), 0, "Un artefact n'a pas de prix")
	_egal(OUTIL._valeur_or("", "n'importe quoi"), 0, "Une rareté inconnue n'invente pas de prix")
	_egal(OUTIL._valeur_or("75gp", "Rare"), 75, "Le prix écrit l'emporte sur la rareté")
	# ⚠️ `valeur_or` est un ENTIER : un objet qui vaut moins d'une pièce d'or vaut 1 po, jamais 0 —
	# un prix à 0 veut dire « sans prix », et l'objet disparaîtrait de la boutique.
	_egal(OUTIL._valeur_or("4sp"), 1, "4 pièces d'argent valent 1 pièce d'or (jamais 0)")
	_egal(OUTIL._valeur_or("5cp"), 1, "5 pièces de cuivre aussi")
	_egal(OUTIL._valeur_or("1ep"), 1, "Une pièce d'électrum aussi")
	_egal(OUTIL._valeur_or("0.2cp"), 1, "Un cinquième de cuivre aussi")
	_fin("Un prix écrit en pièces devient un nombre de pièces d'or")


## ==============================================================================
## 3. LES DÉGÂTS ET LES PROPRIÉTÉS
## ==============================================================================

func test_les_degats_et_les_proprietes() -> void:
	_debut("Les lettres de dégâts et les propriétés d'arme sont traduites")
	_egal(OUTIL.TYPES_DEGATS["S"], GameConstants.TypeDegats.TRANCHANT, "S est le tranchant")
	_egal(OUTIL.TYPES_DEGATS["P"], GameConstants.TypeDegats.PERFORANT, "P est le perforant")
	_egal(OUTIL.TYPES_DEGATS["B"], GameConstants.TypeDegats.CONTONDANT, "B est le contondant")
	_egal(OUTIL.TYPES_DEGATS.size(), 3, "Le compendium n'en écrit pas d'autre")

	# Le moteur connaît la finesse, la versatilité et — depuis la main secondaire du d20 — la
	# LÉGÈRETÉ : les autres codes sont nommés au rapport plutôt que perdus en silence.
	_egal(OUTIL.PROPRIETES_5E["F"], GameConstants.ProprieteArme.FINESSE, "F est la finesse")
	_egal(OUTIL.PROPRIETES_5E["V"], GameConstants.ProprieteArme.VERSATILE, "V est la versatilité")
	# ⭐ « L » a désormais un champ : la main gauche du d20 n'accepte qu'une arme LÉGÈRE (voir
	# FicheItem.peut_aller_dans). Sans cette correspondance, le catalogue n'aurait aucune arme légère
	# et le combat à deux armes resterait vide — la source, elle, porte bien le code.
	_egal(OUTIL.PROPRIETES_5E["L"], GameConstants.ProprieteArme.LEGERE, "L est la légèreté")
	_verifier(not OUTIL.PROPRIETES_SANS_CHAMP.has("L"), "…et il n'est donc plus recensé comme sans champ")
	for code in ["2H", "H", "T", "A", "R", "LD", "S"]:
		_verifier(not OUTIL.PROPRIETES_5E.has(code), "« %s » n'a pas de champ dans le moteur" % code)
		_verifier(OUTIL.PROPRIETES_SANS_CHAMP.has(code), "…mais il est nommé pour le rapport")

	# Le contrôle de formule : c'est l'ÉCRITURE qu'on juge, pas ce que l'évaluateur en dit.
	_verifier(OUTIL._est_une_formule("1d8"), "« 1d8 » est une formule")
	_verifier(OUTIL._est_une_formule("2d4+2"), "« 2d4+2 » aussi")
	_verifier(OUTIL._est_une_formule("0"), "« 0 » aussi (une arme sans dé en d100)")
	_verifier(not OUTIL._est_une_formule("(1d4+1)+(1d4+1)"), "Les dés composés d'un bâton, non")
	_verifier(not OUTIL._est_une_formule("ld6+l"), "Une coquille, non")
	_fin("Les lettres de dégâts et les propriétés d'arme sont traduites")


## ==============================================================================
## 4. LES MODIFICATEURS MAGIQUES
## ==============================================================================

func test_les_modificateurs_magiques() -> void:
	_debut("Un modificateur écrit en toutes lettres trouve son champ")
	var avis: PackedStringArray = []
	var bilans := {}

	# Le bonus d'ATTAQUE a un champ ; le bonus de DÉGÂTS n'en a pas et revient à l'appelant, qui
	# l'ajoute à la formule de l'arme (« une épée +1 frappe 1d8+1 »).
	var epee := FicheItem.new()
	var degats: int = OUTIL._modificateurs(epee, "<modifier category=\"bonus\">melee attacks +1</modifier>"
		+ "<modifier category=\"bonus\">melee damage +2</modifier>", "Épée +1", avis, bilans)
	_egal(epee.bonus_attaque, 1, "Le bonus d'attaque va dans son champ")
	_egal(degats, 2, "…et le bonus de dégâts revient à l'appelant")

	var armure := FicheItem.new()
	OUTIL._modificateurs(armure, "<modifier category=\"bonus\">AC +1</modifier>", "Armure +1", avis, bilans)
	_egal(armure.bonus_classe_armure, 1, "Un bonus de CA va dans la classe d'armure")

	# Un modificateur qui vise une CARACTÉRISTIQUE trouve son champ : les six existent, et le
	# Charisme de 5e s'appelle la Chance (la même case que partout ailleurs).
	var ceinture := FicheItem.new()
	OUTIL._modificateurs(ceinture, "<modifier category=\"bonus\">constitution +2</modifier>",
		"Ceinture", avis, bilans)
	_egal(ceinture.bonus_constitution, 2, "« constitution +2 » va dans le bonus de Constitution")
	var diademe := FicheItem.new()
	OUTIL._modificateurs(diademe, "<modifier category=\"bonus\">charisma +1</modifier>",
		"Diadème", avis, bilans)
	_egal(diademe.bonus_chance, 1, "Le Charisme de 5e est la Chance du moteur")

	# Un bonus aux SORTS n'a pas de champ sur un objet : recensé, jamais deviné.
	var grimoire := FicheItem.new()
	OUTIL._modificateurs(grimoire, "<modifier category=\"bonus\">spell attacks +2</modifier>",
		"Grimoire +2", avis, bilans)
	_egal(grimoire.bonus_attaque, 0, "Un bonus aux sorts ne devient pas un bonus d'attaque")
	_verifier(bilans.has("modificateur de sort"), "…il est recensé pour le rapport")
	_fin("Un modificateur écrit en toutes lettres trouve son champ")


## ==============================================================================
## 5. TROIS OBJETS RELEVÉS UN À UN
## ==============================================================================

func test_les_objets_releves() -> void:
	_debut("La dague, la cotte de mailles et la potion de soins, relevées à la main")

	var dague := _charger("dagger")
	if dague == null:
		return
	_egal(dague.nom, "Dagger", "Le nom est celui du compendium")
	_egal(dague.type, GameConstants.TypeItem.ARME, "C'est une arme")
	_egal(dague.emplacement, GameConstants.SlotType.MAIN_D, "Elle se tient en main droite")
	_egal(dague.effet_value, "1d4", "Un d4 de dégâts")
	_egal(dague.effet_type, GameConstants.TypeDegats.PERFORANT, "Perforants")
	_egal(dague.valeur_or, 2, "2 pièces d'or")
	_egal(dague.poids, 0.45, "1 livre = 0,45 kg (le jeu compte en kilos)")
	# F = finesse, L = légère, T = lancée : les deux premières ont un champ — la dague est l'arme
	# légère type, celle qui va dans la main gauche du d20 —, la troisième non.
	_verifier(dague.proprietes.has(GameConstants.ProprieteArme.FINESSE), "Elle est de finesse")
	_verifier(dague.proprietes.has(GameConstants.ProprieteArme.LEGERE), "…et légère : elle va dans la main gauche")
	_egal(dague.proprietes.size(), 2, "…et ce sont ses deux propriétés connues du moteur")
	# ⭐⭐⭐ LES DEUX PORTÉES SONT SÉPARÉES (règle de l'auteur, 19 déc. 2026) : `portee` est la BANDE du combat
	# classique — 1 = corps à corps, 2 = allonge, 3 = à distance — et une arme de JET reste une arme de corps
	# à corps : la dague se tient en main, elle ne se tire pas. C'est `range_squares` qui chiffre le jet en
	# cases — 20 pieds = 4 cases (5 pieds par case, et la PREMIÈRE des deux distances du compendium, celle
	# qui porte sans malus).
	_egal(dague.portee, 1, "Une arme de jet est une arme de corps à corps")
	_egal(dague.range_squares, 4, "…et son jet porte à 4 cases (20 pieds)")
	_verifier(not dague.description.is_empty(), "Elle a sa description")
	_verifier(not dague.description.contains("Source:"), "…sans la ligne de source du compendium")

	# ⭐⭐ ET UNE ARME QUI SE TIRE est de la bande des armes à distance (3), chiffrée en cases par sa première
	# distance (l'arc long : 150 pieds = 30 cases). Elle porte la propriété DISTANCE — la SEULE donnée que le
	# moteur croie pour séparer ce qui se tire de ce qui se frappe — sans quoi un arc, tenu à deux mains,
	# touchait la majoration de dégâts d'une arme de mêlée.
	var arc := _charger("longbow")
	if arc != null:
		_egal(arc.portee, 3, "L'arc long se tire : bande des armes à distance")
		_egal(arc.range_squares, 30, "150 pieds = 30 cases (la première distance)")
		_verifier(arc.possede_propriete(GameConstants.ProprieteArme.DISTANCE), "…et il porte la propriété DISTANCE")
		_verifier(not arc.est_de_melange(), "…donc il n'est pas une arme de mêlée")

	var cotte := _charger("chain_mail")
	if cotte == null:
		return
	_egal(cotte.type, GameConstants.TypeItem.ARMURE, "La cotte de mailles est une armure")
	_egal(cotte.emplacement, GameConstants.SlotType.TORSE, "Elle va sur le torse")
	# ⚠️ 5e donne la CA FINALE (16) ; le moteur ADDITIONNE le bonus à 10 + Dextérité : on écrit
	# donc l'écart, sinon une cotte de mailles donnerait une CA de 26.
	_egal(cotte.bonus_classe_armure, 6, "CA 16 en 5e → +6 pour le moteur")
	_egal(cotte.stats_requirements[0], 13, "Force 13 minimum pour la porter")
	_egal(cotte.valeur_or, 75, "75 pièces d'or")
	_egal(cotte.poids, 25.0, "55 livres = 25 kg")

	var potion := _charger("potion_of_healing")
	if potion == null:
		return
	_egal(potion.type, GameConstants.TypeItem.CONSOMMABLE, "La potion se consomme")
	_egal(potion.emplacement, GameConstants.SlotType.AUCUN, "…et ne s'équipe pas")
	_egal(potion.effet_value, "2d4+2", "Elle rend 2d4+2 points de vie")
	# ⚠️ Le compendium ne lui donne AUCUN `<value>` : c'est sa RARETÉ qui lui donne son prix. Sans
	# cette règle, les 856 objets merveilleux sans prix resteraient invisibles chez le marchand
	# (un objet à 0 po est ignoré de la boutique).
	_egal(potion.valeur_or, 100, "Sans prix écrit, c'est la rareté (commune) qui fait le prix")
	# ⭐ L'OBJET PORTE SON EFFET : la potion a désormais un POUVOIR, fabriqué par l'import en lisant
	# sa phrase (« You regain 2d4 + 2 hit points when you drink this potion »). Sans lui, elle ne
	# serait qu'un prix et une description : ni le combat ni le camp ne pourraient s'en servir.
	_egal(potion.capacite_utilisation.size(), 1, "La potion de soins a un pouvoir d'usage")
	if potion.capacite_utilisation.size() == 1:
		var pouvoir: FicheCapacite = potion.capacite_utilisation[0]
		_egal(pouvoir.nom, "Potion of Healing", "…qui porte le nom de l'objet")
		_egal(pouvoir.cost, GameConstants.AbilityCost.ATWILL, "…ne coûte rien à qui la boit")
		_verifier(pouvoir.sort_de_camp, "…et se boit AUSSI au camp")
		_egal(pouvoir.cible, GameConstants.Target.ALLY, "…sur un allié, comme les objets du classeur d100")
		_egal(pouvoir.effets.size(), 1, "Un seul effet")
		if pouvoir.effets.size() == 1:
			_egal(pouvoir.effets[0].type, GameConstants.Effect.HEAL, "C'est un soin")
			_egal(pouvoir.effets[0].cible_stat, GameConstants.EffectTarget.HP, "…sur les points de vie")
			_egal(pouvoir.effets[0].formule, "2d4+2", "…de 2d4+2, la formule de sa PHRASE")
	_verifier(
		FileAccess.file_exists("%s/%s.tres" % [DOSSIER_POUVOIRS, potion.id]),
		"Le pouvoir vit dans son propre fichier, comme ceux du classeur d100"
	)
	_fin("La dague, la cotte de mailles et la potion de soins, relevées à la main")


## ==============================================================================
## 6. TOUT LE MANIFESTE
## ==============================================================================

func test_tout_le_manifeste_est_sain() -> void:
	_debut("Toutes les fiches écrites tiennent debout")
	var identifiants := PackedStringArray()
	for ligne in FileAccess.get_file_as_string(MANIFESTE).split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			identifiants.append(propre)
	_verifier(identifiants.size() >= 1000, "Le manifeste porte le catalogue (%d)" % identifiants.size())

	var lus := 0
	var sans_texte := 0
	for identifiant in identifiants:
		var objet := _charger(identifiant)
		if objet == null:
			continue
		lus += 1
		_egal(objet.id, identifiant, "%s : l'identifiant est celui du fichier" % identifiant)
		_verifier(not objet.nom.is_empty(), "%s : un nom" % identifiant)
		# Le compendium ne décrit pas tout (une perche, une couverture, des dés à jouer) : un texte
		# vide est un état LÉGITIME, compté ici. Ce qui ne doit JAMAIS arriver, en revanche, c'est
		# d'y laisser les lignes de service du fichier ou une balise mal lue.
		if objet.description.is_empty():
			sans_texte += 1
		_verifier(not objet.description.contains("Source:"), "%s : sans ligne de source" % identifiant)
		_verifier(not objet.description.contains("<text"), "%s : sans balise restée dans le texte" % identifiant)
		_verifier(objet.valeur_or >= 0, "%s : un prix qui n'est pas négatif" % identifiant)
		_verifier(OUTIL._est_une_formule(objet.effet_value), "%s : une formule lisible" % identifiant)
		# Une arme, une armure et un bouclier disent TOUJOURS où ils vont. Un ACCESSOIRE, non : un
		# objet merveilleux qui ne se porte pas (un sac sans fond, une cruche) reste en sac, et
		# c'est juste. Le reste (consommable, trésor, divers, munition) ne s'équipe pas.
		var se_porte: bool = objet.type in [GameConstants.TypeItem.ARME, GameConstants.TypeItem.ARMURE,
			GameConstants.TypeItem.BOUCLIER]
		if se_porte:
			_verifier(objet.emplacement != GameConstants.SlotType.AUCUN,
				"%s : une arme, une armure ou un bouclier se porte" % identifiant)
		elif objet.type != GameConstants.TypeItem.ACCESSOIRE:
			_egal(objet.emplacement, GameConstants.SlotType.AUCUN,
				"%s : ce qui ne s'équipe pas n'a pas d'emplacement" % identifiant)
		# Une arme doit faire des dégâts — sauf celles dont le compendium dit explicitement le
		# contraire (le filet).
		if objet.type == GameConstants.TypeItem.ARME:
			if identifiant in ARMES_SANS_DEGATS:
				_egal(objet.effet_value, "0", "%s : un filet ne fait pas de dégâts" % identifiant)
			else:
				_verifier(objet.effet_value != "0", "%s : une arme qui fait des dégâts" % identifiant)
	_verifier(lus >= 1000, "Toutes les fiches du manifeste se chargent (%d lues)" % lus)
	print("  %d fiche(s) lue(s), %d sans texte" % [lus, sans_texte])
	_verifier(sans_texte < 100, "Peu d'objets n'ont aucun texte (%d)" % sans_texte)

	# ⭐ LE DOSSIER EST ENTIÈREMENT À L'IMPORT : chaque .tres qui s'y trouve est au manifeste. C'est
	# ainsi qu'une fiche ORPHELINE se verrait — un brouillon de test oublié là, une fiche écrite à la
	# main : l'import ne recense que ce qu'il écrit, donc rien d'autre ne la signalerait. Un fichier
	# déposé là À DESSEIN s'ajoute au manifeste, ou vit dans un autre dossier.
	var dossier := DirAccess.open(DOSSIER)
	var orphelins := PackedStringArray()
	if dossier != null:
		dossier.list_dir_begin()
		var fichier := dossier.get_next()
		while fichier != "":
			if fichier.ends_with(".tres") and not identifiants.has(fichier.get_basename()):
				orphelins.append(fichier)
			fichier = dossier.get_next()
		dossier.list_dir_end()
	_egal(orphelins.size(), 0, "Aucune fiche hors manifeste dans le dossier (%s)" % orphelins)

	# ⭐ ET LEURS POUVOIRS : chaque `.tres` du dossier des pouvoirs doit exister pour quelqu'un — c'est-à-dire
	# être RÉELLEMENT RÉFÉRENCÉ. ⚠️⚠️ ON REGARDE QUI LE PORTE, PAS COMMENT IL S'APPELLE : un pouvoir ne porte
	# pas toujours le nom de son objet (le feu grégeois est porté par « alchemist_s_fire_flask », la riposte de
	# pointes par « spiked_armor »), et certains ne sont pas des pouvoirs d'objet du tout — « se_cacher » est
	# l'APTITUDE que réclame le patron de cachette, et elle vit dans le même dossier parce que le catalogue des
	# capacités balaie tout `Resources/Powers`. Chercher par nom faisait donc échouer quatre fois pour rien.
	var portes := _pouvoirs_references_par_un_objet()
	var pouvoirs := 0
	var orphelins_pouvoirs := PackedStringArray()
	var dossier_pouvoirs := DirAccess.open(DOSSIER_POUVOIRS)
	if dossier_pouvoirs != null:
		dossier_pouvoirs.list_dir_begin()
		var fichier_pouvoir := dossier_pouvoirs.get_next()
		while fichier_pouvoir != "":
			if fichier_pouvoir.ends_with(".tres"):
				pouvoirs += 1
				var identifiant_pouvoir := fichier_pouvoir.get_basename()
				var chemin_pouvoir := "%s/%s.tres" % [DOSSIER_POUVOIRS, identifiant_pouvoir]
				if not portes.has(chemin_pouvoir) and not _est_une_capacite_de_personnage(identifiant_pouvoir):
					orphelins_pouvoirs.append(fichier_pouvoir)
			fichier_pouvoir = dossier_pouvoirs.get_next()
		dossier_pouvoirs.list_dir_end()
	_verifier(pouvoirs > 0, "L'import a bien fabriqué des pouvoirs d'usage (%d)" % pouvoirs)
	_egal(orphelins_pouvoirs.size(), 0, "Aucun pouvoir orphelin (%s)" % orphelins_pouvoirs)
	_fin("Toutes les fiches écrites tiennent debout")


## ==============================================================================

## ⭐⭐ LES POUVOIRS PORTÉS PAR UN OBJET, des deux dossiers : le chemin de chacun, relevé dans les lignes
## `[ext_resource … path="…"]` des fiches. On lit le TEXTE plutôt que de charger 1 200 ressources — c'est le
## même renseignement que `resource_path` sur la capacité chargée, pour une fraction du temps.
func _pouvoirs_references_par_un_objet() -> Dictionary:
	var portes: Dictionary = {}
	for dossier in DOSSIERS:
		for chemin in GameConstants.fichiers_de(dossier):
			for ligne in FileAccess.get_file_as_string(chemin).split("\n"):
				if not ligne.begins_with("[ext_resource") or not ligne.contains("/Powers/"):
					continue
				var debut := ligne.find("path=\"")
				if debut >= 0:
					portes[ligne.substr(debut + 6).split("\"")[0]] = true
	return portes


## Vrai si cet identifiant est une capacité de PERSONNAGE (voir CATEGORIES_DE_PERSONNAGE) : celle-là
## n'appartient à aucun objet, et son fichier peut donc vivre là sans être porté par une fiche d'objet.
func _est_une_capacite_de_personnage(identifiant: String) -> bool:
	var capacite := CatalogueCapacites.get_capacite(identifiant)
	return capacite != null and capacite.categorie in CATEGORIES_DE_PERSONNAGE


func _charger(identifiant: String) -> FicheItem:
	for dossier in DOSSIERS:
		var chemin := "%s/%s.tres" % [dossier, identifiant]
		if not FileAccess.file_exists(chemin):
			continue
		var objet: FicheItem = load(chemin)
		if objet == null:
			_verifier(false, "Fiche illisible : %s" % chemin)
			return null
		return objet
	_verifier(false, "Fiche absente des deux dossiers : %s" % identifiant)
	return null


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
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
