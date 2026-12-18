extends Node
## LA PRÉSENCE TERRIBLE DES DRAGONS — le patron `SC_FrightfulPresence` (voir Engine/combat/ia_specifiques.gd).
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
## ⚠️ ET DEUX VÉRITÉS DE DONNÉES, qui tiennent le patron debout : toute fiche qui porte le patron DOIT
## porter le pouvoir qu'il cherche (sinon il se tairait), et toute morsure dont la prose annonce un
## supplément élémentaire (« plus 7 (2d6) fire damage ») DOIT le porter dans un SECOND effet.
##
## ⚠️ AUCUNE DONNÉE N'EST RECOPIÉE ICI : le nom du patron, celui du pouvoir, le poids et les dés sont LUS
## dans le catalogue et dans la prose des fiches — jamais écrits. Le jour où l'auteur règle sa donnée,
## cette suite suit toute seule ; le jour où il touche à l'équilibrage, elle ne dit rien.

const DOSSIERS_DES_MONSTRES: Array[String] = [
	"res://Resources/Monsters/d20_edited",
	"res://Resources/Monsters/d20_custom",
]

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


## LE NOM DU PATRON, LU CHEZ LES DRAGONS : c'est le `script_ia` d'une fiche qui porte AUSSI le pouvoir. On
## ne l'écrit donc pas ici — et le jour où l'auteur le renomme, ce test le suit.
func _nom_du_patron() -> String:
	for fiche in _fiches():
		var script := fiche.script_ia.strip_edges()
		if not script.is_empty() and _capacite(fiche, "Frightful Presence") != null:
			return script
	return ""


## ⭐⭐⭐ UN DRAGON DE LABORATOIRE, MONTÉ ICI : la fiche, son pouvoir et son patron. ⚠️ Le pouvoir est
## FABRIQUÉ, pas emprunté au bestiaire — l'auteur réorganise ses données comme il veut, ce test ne bouge
## pas. Seul le NOM du patron et celui du pouvoir viennent du catalogue (voir `_nom_du_patron`).
func _dragon_de_laboratoire(nom_du_patron: String) -> FicheEntite:
	var capacite := FicheCapacite.new()
	capacite.nom = "Frightful Presence"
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
		_egal(ecran.lancements[0]["pouvoir"], "Frightful Presence", "…c'est bien elle")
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
		var presence := _capacite(fiche, "Frightful Presence")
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


func test_les_morsures_a_supplement_ont_deux_effets() -> void:
	_debut("Un dragon adulte ou ancien dont la morsure annonce un supplément le porte en SECOND effet")

	# ⚠️ LA PROSE EST LA SEULE SOURCE : on ne liste ni les dragons, ni les éléments, ni les dés. Tout ce
	# qu'on lit ici vient de la description de la morsure et de ses effets.
	#
	# ⚠️ ET LE CHAMP EST CELUI DE LA DEMANDE : les dragons ADULTES et ANCIENS (les mots de l'auteur,
	# « adult et ancient »). Les autres créatures dont le compendium écrit aussi « plus … damage » — les
	# wyrmlings, les jeunes dragons, les neogi, l'ettercap… — gardent leur morsure d'un seul effet : elles
	# ne sont PAS dans le champ de ce patron, et ce test ne juge donc pas leur donnée.
	var motif := RegEx.new()
	motif.compile("plus\\s+(\\d+)\\s+\\((\\d+d\\d+)\\)\\s+([a-z]+)\\s+damage", true)
	var elements := {}
	elements["fire"] = GameConstants.TypeDegats.FEU
	elements["cold"] = GameConstants.TypeDegats.FROID
	elements["acid"] = GameConstants.TypeDegats.ACIDE
	elements["lightning"] = GameConstants.TypeDegats.ELECTRICITE
	elements["poison"] = GameConstants.TypeDegats.POISON

	var supplementaires := 0
	for fiche in _fiches():
		if not _est_un_dragon_adulte_ou_ancien(fiche):
			continue
		var morsure := _capacite(fiche, "Bite")
		if morsure == null:
			continue
		var trouve := motif.search(morsure.description)
		if trouve == null:
			# Un dragon dont la morsure n'annonce aucun supplément (les métalliques, en 5e) n'a qu'un
			# effet, et c'est juste : rien à vérifier.
			continue
		supplementaires += 1
		var des := trouve.get_string(2)
		var element := trouve.get_string(3).to_lower()
		_verifier(elements.has(element),
			"« %s » : l'élément « %s » de sa prose est un type de dégâts connu" % [fiche.nom, element])
		if not elements.has(element):
			continue

		var effets := morsure.get_effets_pour(true)
		# ⭐⭐ DEUX EFFETS, ET DANS CET ORDRE : les dégâts de base d'abord, le supplément ensuite — c'est
		# l'ordre de la phrase du compendium (« 2d10 + 8 piercing damage PLUS 2d6 fire damage »).
		_egal(effets.size(), 2, "« %s » : sa morsure porte deux effets" % fiche.nom)
		if effets.size() != 2:
			continue
		var dernier: EffetCapacite = effets[1]
		_egal(dernier.type_degats, elements[element],
			"« %s » : le second effet est du type annoncé par sa prose (%s)" % [fiche.nom, element])
		_egal(dernier.formule, des,
			"« %s » : …avec les dés annoncés par sa prose (%s)" % [fiche.nom, des])
		# ⚠️ LE SUPPLÉMENT EST LE DERNIER TERME, et c'est ainsi qu'on l'y reconnaît : le retirer est ce qui
		# sépare les deux effets. On ne demande donc PAS que les dés du supplément disparaissent de la
		# formule de base — une morsure ancienne écrit « 2d10 + 9 … plus 2d10 », et ses deux « 2d10 » sont
		# bien deux jets différents.
		var premier: EffetCapacite = effets[0]
		_verifier(not premier.formule.ends_with("+" + des),
			"« %s » : les dégâts de base ne portent plus le supplément en dernier terme (« %s »)" % [
				fiche.nom, premier.formule])

	_verifier(supplementaires > 0,
		"au moins un dragon adulte ou ancien annonce un supplément (%d trouvé(s))" % supplementaires)

	_fin("Un dragon adulte ou ancien dont la morsure annonce un supplément le porte en SECOND effet")


## ⭐ UN DRAGON ADULTE OU ANCIEN, LU DANS SON NOM — les mots de la demande de l'auteur (« adult et ancient »),
## et rien d'autre : c'est la donnée qui parle, jamais une liste de fichiers.
func _est_un_dragon_adulte_ou_ancien(fiche: FicheEntite) -> bool:
	var nom := fiche.nom.to_lower()
	return nom.contains("adult") or nom.contains("ancient")


## ==============================================================================
## 3. LES VRAIS DRAGONS, UN PAR UN
## ==============================================================================

## ⭐⭐⭐ LE DERNIER MOT : ce n'est pas le dragon de laboratoire qui combattra, c'est celui du bestiaire. On
## les prend donc TOUS — cherchés par leur patron, jamais par un nom de fichier — et on les fait jouer deux
## tours à travers le patron, dans un faux écran.
##
## ⚠️ ET ON LES DUPLIQUE (c'est `GroupeEnnemis` qui s'en charge, comme dans test_patrons_du_classeur) : un
## test qui poserait ses drapeaux sur la fiche du catalogue abîmerait la donnée pour les suites suivantes.
func test_chaque_dragon_du_bestiaire_joue_sa_presence_au_premier_tour() -> void:
	_debut("Chaque dragon du bestiaire lance sa présence au premier tour, puis se tait")

	var nom_du_patron := _nom_du_patron()
	_verifier(not nom_du_patron.is_empty(), "le bestiaire porte le patron")
	if nom_du_patron.is_empty():
		_fin("Chaque dragon du bestiaire lance sa présence au premier tour, puis se tait")
		return

	var dragons := 0
	for fiche in _fiches():
		if fiche.script_ia.strip_edges() != nom_du_patron:
			continue
		dragons += 1
		var ecran := _ecran(2)
		var groupe := GroupeEnnemis.new(0, fiche, 1, GameConstants.Distance.CLOSE)
		ecran.groupes_ennemis = [groupe] as Array[GroupeEnnemis]
		var dragon: FicheEntite = groupe.membres[0]

		# --- LE PREMIER TOUR : la présence part, le tour reste à l'IA normale ---
		_egal(await IaSpecifiques.a_joue(ecran, dragon), false,
			"« %s » : son premier tour laisse l'IA normale jouer (attaque ou souffle)" % fiche.nom)
		_egal(ecran.lancements.size(), 1,
			"« %s » : …après avoir lancé sa présence terrifiante" % fiche.nom)
		_egal(dragon.script_1, true, "« %s » : …et posé le drapeau n°1" % fiche.nom)

		# --- LE SECOND TOUR : elle se tait, et le tour est encore à l'IA normale ---
		_egal(await IaSpecifiques.a_joue(ecran, dragon), false,
			"« %s » : son second tour rend la main" % fiche.nom)
		_egal(ecran.lancements.size(), 1,
			"« %s » : …et ne rejoue pas sa présence" % fiche.nom)
		ecran.free()

	_verifier(dragons > 0, "le bestiaire porte au moins un dragon à patron (%d trouvé(s))" % dragons)

	_fin("Chaque dragon du bestiaire lance sa présence au premier tour, puis se tait")
