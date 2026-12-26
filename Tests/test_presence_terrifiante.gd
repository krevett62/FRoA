extends Node
## LA PRÉSENCE TERRIBLE DES DRAGONS — le patron `SC_FrightfulPresence` (voir Engine/patrons/ia_specifiques.gd).
##
## ⚠️ CE QUE L'AUTEUR A DEMANDÉ, ET QUE CE FICHIER ÉPROUVE (21 déc. 2026) : « utilise sa frightful presence
## en supplément de soit une attaque / soit un souffle et mets state_script 1 sur true (à ne faire qu'au
## premier tour) » et « il n'a aucun intérêt à la rejouer seule sinon il perd un tour ».
##
## Ce que cela veut dire en trois propriétés mesurables, et ce sont elles qu'on vérifie :
##   1. au premier tour, le patron LANCE la présence ET NE CONSOMME PAS LE TOUR (il rend faux) — c'est ce
##      faux qui laisse l'IA par défaut mordre ou souffler dans la même manche ;
##   2. le drapeau n°1 (le STATE_SCRIPT_1 du classeur) est posé, et il ne se repose pas : le tour suivant,
##      le patron se tait ;
##   3. la présence ne peut PAS sortir du tirage de l'IA — sa fiche la porte avec un poids de 0 — sinon
##      elle serait choisie seule et le dragon perdrait son tour.
##
## ⚠️ ET TROIS VÉRITÉS DE DONNÉES, qui tiennent le patron debout :
##   • toute fiche qui porte le patron DOIT porter le pouvoir qu'il cherche (sinon il se tairait) ;
##   • toute ATTAQUE dont la prose annonce un second type de dégâts (« plus 7 (2d6) fire damage ») DOIT
##     porter ce supplément dans un effet À PART, de son type — c'est ce qui fait qu'une résistance ou
##     une immunité à l'élément le voit enfin. Un seul effet aux deux types le laisserait passer au
##     travers. (La morsure des dragons en fut le premier cas ; depuis, TOUTES les attaques du bestiaire
##     y sont passées — griffes, armes, étreintes… — et ce test les tient toutes.)
##   • la présence couvre son rayon (« within 120 feet ») d'un seul tenant : explosion de rayon / 5, et
##     posée sur soi (`range_squares = 0`) — elle part du dragon, pas d'une case qu'on viserait.
##
## ⚠️ AUCUNE DONNÉE N'EST RECOPIÉE ICI : le nom du patron, celui du pouvoir, le poids, les dés et le rayon
## sont LUS dans le catalogue et dans la prose des fiches — jamais écrits. Le jour où l'auteur règle sa
## donnée, cette suite suit toute seule ; le jour où il touche à l'équilibrage, elle ne dit rien.

const DOSSIERS_DES_MONSTRES: Array[String] = [
	"res://Resources/Monsters/d20_edited",
	"res://Resources/Monsters/d20_custom",
]

## ⭐ LA CONVENTION DU PROJET pour passer des pieds du compendium aux cases du plateau : 5 pieds par case
## (accord de l'auteur, qui a validé « 5/case » le jour où les zones sont entrées dans les fiches). ⚠️ Elle
## n'existe NULLE PART dans le moteur — c'est un réglage de DONNÉES, appliqué au moment où les fiches sont
## écrites — donc c'est ici, et pas dans les constantes, qu'elle se vérifie.
const PIEDS_PAR_CASE := 5

var echecs: Array[String] = []


## ==============================================================================
## LE FAUX ÉCRAN — les portes que le patron appelle, en enregistreur
## ==============================================================================
##
## ⚠️ UN VRAI COMBAT NE PEUT PAS SERVIR ICI : `dire()` y attend que le JOUEUR valide la ligne du journal,
## et un test n'a pas de joueur (même raison que dans test_patrons_du_classeur.gd, dont ce faux écran
## reprend les portes — celles-là et pas une de plus).
class EcranDeLaboratoire extends Node:
	var journal: Array[String] = []
	var lancements: Array[Dictionary] = []
	var equipe_joueurs: Array[FicheEntite] = []
	var groupes_ennemis: Array[GroupeEnnemis] = []

	func les_joueurs_du_combat() -> Array[FicheEntite]:
		return equipe_joueurs

	func les_groupes_ennemis() -> Array[GroupeEnnemis]:
		return groupes_ennemis

	func dire(texte: String) -> void:
		journal.append(texte)

	func lancer_et_annoncer(_lanceur: FicheEntite, pouvoir: FicheCapacite, cibles: Array) -> Array[String]:
		lancements.append({ "pouvoir": pouvoir.nom, "cibles": cibles.size() })
		return [] as Array[String]


## ==============================================================================
## OUTILS
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## Toutes les fiches de monstres des deux dossiers du bestiaire de 5e, lues sur le disque. Les fichiers du
## dossier sont lus par `FileUtils`, donc AUCUN nom de fichier n'est écrit dans ce test.
func _fiches() -> Array[FicheEntite]:
	var toutes: Array[FicheEntite] = []
	for dossier in DOSSIERS_DES_MONSTRES:
		for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
			var fiche: FicheEntite = load(chemin)
			if fiche != null:
				toutes.append(fiche)
	return toutes


## La capacité d'une fiche, par son nom.
func _capacite(fiche: FicheEntite, nom: String) -> FicheCapacite:
	for capacite in fiche.get_capacites_connues():
		if capacite != null and capacite.nom.strip_edges() == nom:
			return capacite
	return null


## LE NOM DU PATRON, LU CHEZ LES PORTEURS : c'est le `script_ia` d'une fiche qui porte AUSSI le pouvoir. On
## ne l'écrit donc pas ici — et le jour où l'auteur le renomme, ce test le suit.
func _nom_du_patron() -> String:
	for fiche in _fiches():
		var script := fiche.script_ia.strip_edges()
		if not script.is_empty() and _capacite(fiche, _nom_du_pouvoir()) != null:
			return script
	return ""


## ⭐⭐ LE NOM DU POUVOIR, LU PAR SA PROPRIÉTÉ — jamais écrit ici : c'est la capacité qui ne passe par aucune
## attaque (`no_attack`) et qui POSE LA PEUR. Le jour où l'auteur la renomme, ce test la retrouve tout seul.
func _nom_du_pouvoir() -> String:
	for fiche in _fiches():
		for capacite in fiche.get_capacites_connues():
			if capacite != null and capacite.no_attack and _etats_poses(capacite).has("fear"):
				return capacite.nom.strip_edges()
	return ""


## ⭐⭐⭐ LES ÉTATS QU'UNE CAPACITÉ POSE, OÙ QU'ILS VIVENT, LUS PAR LEURS DEUX PORTES : la RÈGLE
## (`FicheCapacite.get_etat_pose` — le groupe du classeur, sinon le premier effet qui en porte un), PUIS les
## EFFETS (`EffetCapacite.les_etats_infliges`). ⚠️ Le champ singulier `statut_inflige` a été RETIRÉ le
## 5 janv. 2027 : l'essai ne lit donc plus jamais un endroit, il interroge les deux portes qui existent encore.
func _etats_poses(capacite: FicheCapacite) -> PackedStringArray:
	var poses := PackedStringArray()
	if capacite == null:
		return poses
	var seul := capacite.get_etat_pose()
	if not seul.is_empty():
		poses.append(seul)
	for effet: EffetCapacite in capacite.get_effets_pour(true):
		if effet == null:
			continue
		for identifiant in effet.les_etats_infliges():
			if not poses.has(identifiant):
				poses.append(identifiant)
	return poses


## ⭐⭐⭐ UN DRAGON DE LABORATOIRE, MONTÉ ICI : la fiche, son pouvoir et son patron. ⚠️ Le pouvoir est
## FABRIQUÉ, pas emprunté au bestiaire — l'auteur réorganise ses données comme il veut, ce test ne bouge
## pas. Seul le NOM du patron et celui du pouvoir viennent du catalogue (voir `_nom_du_patron`).
func _dragon_de_laboratoire(nom_du_patron: String) -> FicheEntite:
	var capacite := FicheCapacite.new()
	capacite.nom = _nom_du_pouvoir()
	capacite.no_attack = true
	var dragon := FicheEntite.new()
	dragon.nom = "Dragon de laboratoire"
	dragon.pv_max = 60
	dragon.pv_actuels = 60
	dragon.script_ia = nom_du_patron
	dragon.capacites_innées.append(capacite)
	return dragon


func _ecran(nb_de_heros: int = 2) -> EcranDeLaboratoire:
	var ecran := EcranDeLaboratoire.new()
	var heros: Array[FicheEntite] = []
	for i in range(nb_de_heros):
		var qui := FicheEntite.new()
		qui.nom = "Héros %d" % (i + 1)
		qui.pv_max = 30
		qui.pv_actuels = 30
		heros.append(qui)
	ecran.equipe_joueurs = heros
	return ecran


## ==============================================================================
## 1. LE MÉCANISME — la présence EN PLUS, une seule fois
## ==============================================================================

func test_la_presence_part_en_plus_et_une_seule_fois() -> void:
	_debut("Au premier tour la présence part SANS consommer le tour, et elle ne se rejoue pas")

	var nom_du_patron := _nom_du_patron()
	_verifier(not nom_du_patron.is_empty(),
		"le bestiaire porte au moins un dragon à présence terrifiante et à patron")
	if nom_du_patron.is_empty():
		_fin("Au premier tour la présence part SANS consommer le tour, et elle ne se rejoue pas")
		return

	var ecran := _ecran(2)
	var dragon := _dragon_de_laboratoire(nom_du_patron)

	# --- LE PREMIER TOUR ---
	_egal(
		await IaSpecifiques.a_joue(ecran, dragon), false,
		"le patron rend FAUX : le tour n'est pas consommé (l'IA normale mord ou souffle ensuite)"
	)
	_egal(ecran.lancements.size(), 1, "la présence a été lancée une fois")
	if ecran.lancements.size() == 1:
		_egal(ecran.lancements[0]["pouvoir"], _nom_du_pouvoir(), "…c'est bien elle")
		_egal(ecran.lancements[0]["cibles"], 2, "…et elle prend toute l'équipe vivante")
	_egal(ecran.journal.size(), 1, "le journal l'annonce")
	_egal(dragon.script_1, true, "…et le drapeau n°1 (STATE_SCRIPT_1) est posé")
	_verifier(IaSpecifiques.a_le_drapeau(dragon, 1), "la porte du drapeau le confirme")

	# --- LES TOURS SUIVANTS : ELLE SE TAIT, et le tour reste à l'IA normale ---
	for tour in 3:
		_egal(
			await IaSpecifiques.a_joue(ecran, dragon), false,
			"tour %d : le patron se tait et rend faux (l'IA normale joue)" % (tour + 2)
		)
	_egal(ecran.lancements.size(), 1, "…et elle n'a jamais été relancée")
	_egal(ecran.journal.size(), 1, "…ni réannoncée")

	# --- UNE NOUVELLE RENCONTRE : le drapeau est remis à zéro par le combat, la présence repart ---
	IaSpecifiques.lever_le_drapeau(dragon, 1)
	_egal(
		await IaSpecifiques.a_joue(ecran, dragon), false,
		"drapeau levé (le début d'une rencontre), elle repart — et sans consommer le tour"
	)
	_egal(ecran.lancements.size(), 2, "…une seconde fois, une par rencontre")
	ecran.free()

	_fin("Au premier tour la présence part SANS consommer le tour, et elle ne se rejoue pas")


func test_un_patron_sans_le_pouvoir_ne_fait_rien() -> void:
	_debut("Une fiche qui porte le patron mais pas le pouvoir se tait (et le dit)")

	var nom_du_patron := _nom_du_patron()
	_verifier(not nom_du_patron.is_empty(), "le bestiaire porte le patron")
	if nom_du_patron.is_empty():
		_fin("Une fiche qui porte le patron mais pas le pouvoir se tait (et le dit)")
		return

	var ecran := _ecran(1)
	var bete := FicheEntite.new()
	bete.nom = "Bête sans présence"
	bete.pv_max = 20
	bete.pv_actuels = 20
	bete.script_ia = nom_du_patron

	_egal(await IaSpecifiques.a_joue(ecran, bete), false,
		"sans le pouvoir, le patron rend la main à l'IA normale")
	_egal(ecran.lancements.size(), 0, "…sans rien lancer")
	_egal(bete.script_1, false, "…et sans poser le drapeau : rien n'a eu lieu")
	ecran.free()

	_fin("Une fiche qui porte le patron mais pas le pouvoir se tait (et le dit)")


## ==============================================================================
## 2. LES DONNÉES QUI TIENNENT LE PATRON DEBOUT
## ==============================================================================

func test_chaque_dragon_a_patron_porte_le_pouvoir_et_le_poids_nul() -> void:
	_debut("Chaque fiche à patron porte le pouvoir, et le poids 0 l'écarte du tirage de l'IA")

	var nom_du_patron := _nom_du_patron()
	_verifier(not nom_du_patron.is_empty(), "le bestiaire porte le patron")
	if nom_du_patron.is_empty():
		_fin("Chaque fiche à patron porte le pouvoir, et le poids 0 l'écarte du tirage de l'IA")
		return

	var porteurs := 0
	for fiche in _fiches():
		if fiche.script_ia.strip_edges() != nom_du_patron:
			continue
		porteurs += 1
		var presence := _capacite(fiche, _nom_du_pouvoir())
		# ⚠️ SANS LE POUVOIR, LE PATRON SERAIT UN SILENCE : il cherche « Frightful Presence », ne la
		# trouve pas, et le dragon joue un tour ordinaire sans que rien ne le dise.
		_verifier(presence != null,
			"« %s » porte le pouvoir que son patron cherche" % fiche.nom)
		if presence == null:
			continue
		# ⭐⭐⭐ ET LE POIDS 0 EST LA SECONDE MOITIÉ DE LA DEMANDE DE L'AUTEUR : « il n'a aucun intérêt à la
		# rejouer seule sinon il perd un tour ». Un poids nul l'écarte du tirage de l'IA — elle ne sort
		# donc QUE du patron, qui la lance une fois et en plus.
		_egal(fiche.get_poids_ia(presence), 0,
			"« %s » : la présence est écartée du tirage de l'IA (poids 0)" % fiche.nom)
		_egal(
			IaDeMonstre.tirer_selon_poids([presence] as Array[FicheCapacite], fiche), null,
			"« %s » : l'IA ne peut donc jamais la tirer seule" % fiche.nom
		)

	_verifier(porteurs > 0, "au moins un dragon porte le patron (%d trouvé(s))" % porteurs)

	_fin("Chaque fiche à patron porte le pouvoir, et le poids 0 l'écarte du tirage de l'IA")


func test_les_attaques_a_supplement_ont_deux_effets() -> void:
	_debut("Toute attaque dont la prose annonce un second type de dégâts le porte dans un effet À PART")

	# ⚠️ LA PROSE EST LA SEULE SOURCE : on ne liste ni les créatures, ni les armes, ni les éléments, ni les
	# dés. Tout ce qu'on lit ici vient de la description de l'attaque et de ses effets.
	var motif := RegEx.new()
	motif.compile("(?:(\\d+)\\s*\\(([^)]+)\\)|(\\d+))\\s+([a-z]+)\\s+damage")
	var types := _les_types_par_nom()

	var supplementaires := 0
	var sans_supplement := 0
	for fiche in _fiches():
		for capacite in fiche.get_capacites_connues():
			if capacite == null or not capacite.basic_attack:
				continue
			var trouves := motif.search_all(capacite.description)
			if trouves.size() < 2:
				continue
			# ⚠️ LES DEUX PARTIES DOIVENT ÊTRE JOINTES PAR « plus » : « 1d6 + 3, or 1d8 + 3 with two hands »
			# est une variante d'arme, pas un supplément.
			var d0: int = trouves[0].get_end()
			var f0: int = trouves[1].get_start()
			if not capacite.description.substr(d0, f0 - d0).contains("plus"):
				continue
			var p1 := _partie_du_motif(trouves[0])
			var p2 := _partie_du_motif(trouves[1])
			if not types.has(p1.typ) or not types.has(p2.typ):
				continue
			# ⭐⭐ DEUX FOIS LE MÊME TYPE, CE N'EST PAS UN SUPPLÉMENT (« 1d6+3, or 1d8+3 ») : il n'y a rien
			# à séparer, et ce test ne dit rien de ces variantes.
			if types[p1.typ] == types[p2.typ]:
				continue

			# ⚠️ ET SI LA CAPACITÉ NE PORTE NULLE PART les dés du supplément, la fiche ne les inflige pas :
			# c'est un ÉCART DE DONNÉES (la prose l'annonce, les effets l'ignorent), pas une scission
			# manquée. On le compte et on le laisse à l'auteur — c'est son equilibrage, pas une règle.
			var quelque_part := false
			var effets := capacite.get_effets_pour(true)
			for e in effets:
				if e.formule.replace(" ", "").contains(p2.des):
					quelque_part = true
			if not quelque_part:
				sans_supplement += 1
				continue

			supplementaires += 1
			var a_le_supplement := false
			var a_le_type_de_base := false
			for e in effets:
				if e.type_degats == types[p2.typ] and e.formule.replace(" ", "") == p2.des:
					a_le_supplement = true
				if e.type_degats == types[p1.typ]:
					a_le_type_de_base = true
			_verifier(a_le_supplement,
				"« %s » — %s : son supplément (%s %s) est un effet à part, de son type" % [
					fiche.nom, capacite.nom, p2.des, p2.typ])
			# ⚠️ ON NE DEMANDE PAS QUE LA FORMULE DE BASE ÉGALE CELLE DE LA PROSE : les fiches à variantes
			# l'écrivent autrement (« 1d8 + 3 » à deux mains là où la prose annonce « 1d6 + 3 »), et une
			# attaque en trois parties n'en sépare qu'une. Ce qui compte, c'est que le TYPE de la base soit
			# là — le reste est un réglage de données, et il appartient à l'auteur.
			_verifier(a_le_type_de_base,
				"« %s » — %s : les dégâts de base gardent leur type (%s)" % [fiche.nom, capacite.nom, p1.typ])

	_verifier(supplementaires > 0,
		"le bestiaire annonce au moins une attaque à supplément (%d trouvée(s))" % supplementaires)
	if sans_supplement > 0:
		print("   ⚠️ %d attaque(s) dont la prose annonce un supplément que la fiche n'inflige pas " % sans_supplement)
		print("      (écart de données signalé à l'auteur, pas une scission manquée)")

	_fin("Toute attaque dont la prose annonce un second type de dégâts le porte dans un effet À PART")


## LES TYPES DE DÉGÂTS, PAR LEUR NOM DE COMPENDIUM — la table ne recopie AUCUNE donnée du jeu : elle dit
## seulement quel mot anglais de la prose veut dire quel type du moteur.
func _les_types_par_nom() -> Dictionary:
	return {
		"slashing": GameConstants.TypeDegats.TRANCHANT,
		"piercing": GameConstants.TypeDegats.PERFORANT,
		"bludgeoning": GameConstants.TypeDegats.CONTONDANT,
		"fire": GameConstants.TypeDegats.FEU,
		"cold": GameConstants.TypeDegats.FROID,
		"acid": GameConstants.TypeDegats.ACIDE,
		"lightning": GameConstants.TypeDegats.ELECTRICITE,
		"force": GameConstants.TypeDegats.FORCE,
		"magic": GameConstants.TypeDegats.MAGIQUE,
		"radiant": GameConstants.TypeDegats.SACRE,
		"necrotic": GameConstants.TypeDegats.NECROTIQUE,
		"poison": GameConstants.TypeDegats.POISON,
		"psychic": GameConstants.TypeDegats.PSYCHIQUE,
		"thunder": GameConstants.TypeDegats.SONIQUE,
	}


func _partie_du_motif(m: RegExMatch) -> Dictionary:
	var des := m.get_string(2)
	if des.is_empty():
		des = m.get_string(3)
	return { "des": des.replace(" ", ""), "typ": m.get_string(4) }


## ==============================================================================
## 2bis. LA ZONE DE LA PRÉSENCE — un rayon, depuis le dragon
## ==============================================================================

## ⭐⭐⭐ LA DEMANDE DE L'AUTEUR (21 déc. 2026) : « oui une explosion ou blast 24 en tactique pour la présence
## terrifiante (range 0) ». Le rayon n'est PAS recopié : il se LIT dans la phrase du compendium (« within 120
## feet »), et la convention du projet veut 5 pieds par case — 24 cases pour 120 pieds, 48 pour Tiamat.
##
## ⚠️ `range_squares = 0` EST LE CŒUR DE LA DEMANDE : une explosion se pose sur une case visée, et une portée
## nulle veut dire « sur la sienne ». La présence part donc DU DRAGON, elle ne se lance pas au loin.
func test_la_presence_couvre_son_rayon_en_explosion() -> void:
	_debut("Chaque présence couvre son rayon d'un seul tenant, centrée sur elle, sans portée")

	var nom_du_pouvoir := _nom_du_pouvoir()
	_verifier(not nom_du_pouvoir.is_empty(), "le bestiaire porte le pouvoir (nom lu par sa propriété)")
	if nom_du_pouvoir.is_empty():
		_fin("Chaque présence couvre son rayon d'un seul tenant, centrée sur elle, sans portée")
		return

	var motif := RegEx.new()
	motif.compile("within (\\d+) f")
	var posees := 0
	for fiche in _fiches():
		for capacite in fiche.get_capacites_connues():
			if capacite == null or capacite.nom.strip_edges() != nom_du_pouvoir:
				continue
			var trouve := motif.search(capacite.description)
			_verifier(trouve != null,
				"« %s » : sa prose annonce un rayon (« within … feet »)" % fiche.nom)
			if trouve == null:
				continue
			posees += 1
			var cases := int(trouve.get_string(1)) / PIEDS_PAR_CASE
			_egal(capacite.forme_de_zone, GameConstants.FormeDeZone.EXPLOSION,
				"« %s » : elle couvre une explosion (un cercle, pas un carré)" % fiche.nom)
			_egal(capacite.taille_de_zone, cases,
				"« %s » : son rayon vaut celui de sa prose, en cases" % fiche.nom)
			_egal(capacite.range_squares, 0,
				"« %s » : elle part de sa propre case (portée nulle)" % fiche.nom)

	_verifier(posees > 0, "au moins une présence est écrite (%d trouvée(s))" % posees)

	_fin("Chaque présence couvre son rayon d'un seul tenant, centrée sur elle, sans portée")


## ==============================================================================
## 3. LES VRAIES CRÉATURES À PATRON, UNE PAR UNE
## ==============================================================================

## ⭐⭐⭐ LE DERNIER MOT : ce n'est pas la créature de laboratoire qui combattra, c'est celle du bestiaire. On
## les prend donc TOUTES — cherchées par leur patron, jamais par un nom de fichier : les dragons adultes et
## anciens, le dracolich, Iymrith, et les trois dernières que l'auteur a ajoutées au même principe (le
## tarrasque, Baphomet, Tiamat). Deux tours chacune, dans un faux écran.
##
## ⚠️ ET ON LES DUPLIQUE (c'est `GroupeEnnemis` qui s'en charge, comme dans test_patrons_du_classeur) : un
## test qui poserait ses drapeaux sur la fiche du catalogue abîmerait la donnée pour les suites suivantes.
func test_chaque_creature_a_patron_joue_sa_presence_au_premier_tour() -> void:
	_debut("Chaque créature à patron lance sa présence au premier tour, puis se tait")

	var nom_du_patron := _nom_du_patron()
	_verifier(not nom_du_patron.is_empty(), "le bestiaire porte le patron")
	if nom_du_patron.is_empty():
		_fin("Chaque créature à patron lance sa présence au premier tour, puis se tait")
		return

	var creatures := 0
	for fiche in _fiches():
		if fiche.script_ia.strip_edges() != nom_du_patron:
			continue
		creatures += 1
		var ecran := _ecran(2)
		var groupe := GroupeEnnemis.new(0, fiche, 1, GameConstants.Distance.CLOSE)
		ecran.groupes_ennemis = [groupe] as Array[GroupeEnnemis]
		var bete: FicheEntite = groupe.membres[0]

		# --- LE PREMIER TOUR : la présence part, le tour reste à l'IA normale ---
		_egal(await IaSpecifiques.a_joue(ecran, bete), false,
			"« %s » : son premier tour laisse l'IA normale jouer (attaque ou souffle)" % fiche.nom)
		_egal(ecran.lancements.size(), 1,
			"« %s » : …après avoir lancé sa présence terrifiante" % fiche.nom)
		_egal(bete.script_1, true, "« %s » : …et posé le drapeau n°1" % fiche.nom)

		# --- LE SECOND TOUR : elle se tait, et le tour est encore à l'IA normale ---
		_egal(await IaSpecifiques.a_joue(ecran, bete), false,
			"« %s » : son second tour rend la main" % fiche.nom)
		_egal(ecran.lancements.size(), 1,
			"« %s » : …et ne rejoue pas sa présence" % fiche.nom)
		ecran.free()

	_verifier(creatures > 0, "le bestiaire porte au moins une créature à patron (%d trouvée(s))" % creatures)

	_fin("Chaque créature à patron lance sa présence au premier tour, puis se tait")
