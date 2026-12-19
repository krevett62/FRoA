extends Node
## ⭐⭐⭐ L'EFFET D'INVOCATION (21 déc. 2026 — demande de l'auteur : « j'aimerais rajouter "Invocation" à l'énum.
## Celui-ci lirait un champ Dictionary ["formule" -> ficheEntite] […] on tire une clé au hasard du dictionnaire et
## on fait apparaître "formule" ficheEntite (ex "1d3" kobold) »).
##
## CE QUE CES ESSAIS PROTÈGENT : le TIRAGE (une clé au hasard), la QUANTITÉ (celle de la formule de la clé tirée),
## et la PORTE — c'est l'écran qui fait naître, et il dit non quand il n'y a plus de place. Les conditions de
## l'auteur (deux emplacements dans le couloir, une case libre sur la grille) viennent donc du TERRAIN, et ces
## essais en montent un : ils ne dépendent ni du couloir ni de la grille.
##
## ⚠️ AUCUNE DONNÉE DU CATALOGUE N'EST RECOPIÉE : les créatures sont montées ici (une fiche et son nom), et le
## dictionnaire de l'effet est écrit à la main. C'est la règle du projet, et elle vaut aussi pour les invocations.
##
## ⚠️ CE QU'ILS NE PROUVENT PAS : le branchement des deux écrans (le couloir appelle la règle dans
## `lancer_et_annoncer`, la grille dans `_lancer_sur`) — cela se lit dans les écrans.

var echecs: Array[String] = []


## ==============================================================================
## UN ÉCRAN D'ESSAI : LA PORTE, ET RIEN D'AUTRE
## ==============================================================================

## Le strict nécessaire de ce que `IaSpecifiques.resoudre_une_invocation` demande à un écran : une porte qui pose
## une créature, et qui rend null quand il n'y a plus de place — exactement `faire_naitre_pres_de` du couloir (deux
## places) et de la grille (une case libre). `places` est le terrain qu'on décide.
class EcranDEssai extends Node:
	var nes: Array[String] = []
	var places: int = 2
	## ⭐⭐ CE QUE LA PORTE A REÇU (21 déc. 2026) : la capacité et les cases visées partent AVEC l'appel — c'est la
	## grille qui s'en sert, pour poser la créature à portée de la CAPACITÉ au lieu des 2-3 cases des patrons.
	var recu: Array[Dictionary] = []

	func faire_naitre_pres_de(lanceur: FicheEntite, modele: FicheEntite, capacite: FicheCapacite = null,
			cases: Array[Vector2i] = [] as Array[Vector2i]) -> FicheEntite:
		recu.append({
			"lanceur": lanceur.nom if lanceur != null else "",
			"capacite": capacite.nom if capacite != null else "",
			"cases": cases,
		})
		if nes.size() >= places:
			return null
		nes.append(modele.nom)
		return modele


## ==============================================================================
## OUTILS DE TEST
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


## ==============================================================================
## LE MATÉRIEL D'ESSAI
## ==============================================================================

func _creature(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche


func _invocation(paires: Dictionary) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.INVOCATION
	effet.invocations = paires
	return effet


func _lanceur() -> FicheEntite:
	return _creature("Invocateur")


## ==============================================================================
## 1. LA QUANTITÉ VIENT DE LA FORMULE DE LA CLÉ
## ==============================================================================

func test_la_formule_de_la_cle_dit_combien_arrivent() -> void:
	_debut("Une clé « 1d3 » fait naître de une à trois créatures")

	var effet := _invocation({"1d3": _creature("Kobold")})
	var au_plus_petit := 99
	var au_plus_grand := 0
	var phrases: Array[String] = []
	for i in range(40):
		var ecran := EcranDEssai.new()
		ecran.places = 9
		for phrase in IaSpecifiques.resoudre_une_invocation(ecran, _lanceur(), effet):
			if not phrases.has(phrase):
				phrases.append(phrase)
		au_plus_petit = mini(au_plus_petit, ecran.nes.size())
		au_plus_grand = maxi(au_plus_grand, ecran.nes.size())

	print("  sur 40 invocations : de %d à %d créatures" % [au_plus_petit, au_plus_grand])
	_verifier(au_plus_petit >= 1, "Une formule « 1d3 » fait toujours au moins une créature")
	_verifier(au_plus_grand <= 3, "…et jamais plus de trois")
	_verifier(au_plus_grand > 1, "…et elle varie : le dé est bien tiré (mesuré au plus %d)" % au_plus_grand)
	_verifier(not phrases.is_empty(), "L'invocation se raconte")
	for phrase in phrases:
		_verifier(phrase.contains("Kobold"), "La phrase nomme la créature (« %s »)" % phrase)

	_fin("Une clé « 1d3 » fait naître de une à trois créatures")


## ==============================================================================
## 2. LA PORTE DE L'ÉCRAN DÉCIDE — C'EST LE TERRAIN
## ==============================================================================

func test_sans_place_l_invocation_ne_pose_rien() -> void:
	_debut("Sans place libre, rien ne naît et rien ne se dit")

	var effet := _invocation({"1d3": _creature("Kobold")})
	var plein := EcranDEssai.new()
	plein.places = 0
	_egal(IaSpecifiques.resoudre_une_invocation(plein, _lanceur(), effet).size(), 0,
		"Un écran sans place ne rend aucune phrase")
	_egal(plein.nes.size(), 0, "…et n'a posé personne")

	# ⭐⭐ LA CONDITION DU COULOIR, MESURÉE : deux places, donc une invocation de trois s'arrête à deux plutôt que
	# d'échouer — c'est la retenue du classeur, dont les invocations ratées ne coûtaient rien.
	var couloir := EcranDEssai.new()
	couloir.places = 2
	var trop := _invocation({"5": _creature("Kobold")})
	var phrases := IaSpecifiques.resoudre_une_invocation(couloir, _lanceur(), trop)
	print("  cinq kobolds demandés dans deux places : %s" % str(phrases))
	_egal(couloir.nes.size(), 2, "Le couloir n'en accueille que deux")
	_egal(phrases.size(), 1, "…et le journal ne dit qu'une chose")

	_fin("Sans place libre, rien ne naît et rien ne se dit")


## ==============================================================================
## 3. UNE CLÉ AU HASARD PARMI PLUSIEURS
## ==============================================================================

func test_une_cle_au_hasard_parmi_plusieurs() -> void:
	_debut("À deux clés, les deux créatures finissent par venir")

	var effet := _invocation({"1": _creature("Kobold"), "2d4": _creature("Chef Kobold")})
	var kobolds := 0
	var chefs := 0
	for i in range(40):
		var ecran := EcranDEssai.new()
		ecran.places = 99
		IaSpecifiques.resoudre_une_invocation(ecran, _lanceur(), effet)
		for nom in ecran.nes:
			if nom == "Kobold":
				kobolds += 1
			elif nom == "Chef Kobold":
				chefs += 1

	print("  sur 40 invocations : %d kobolds, %d chefs" % [kobolds, chefs])
	_verifier(kobolds > 0 and chefs > 0, "Les deux clés sortent (c'est le tirage au hasard)")

	_fin("À deux clés, les deux créatures finissent par venir")


## ==============================================================================
## 4. RIEN À INVOQUER N'EST PAS UNE ERREUR
## ==============================================================================

func test_un_dictionnaire_vide_ne_fait_rien() -> void:
	_debut("Un dictionnaire vide ne tire aucun dé et ne dit rien")

	var vide := _invocation({})
	var ecran := EcranDEssai.new()
	ecran.places = 9
	_egal(IaSpecifiques.resoudre_une_invocation(ecran, _lanceur(), vide).size(), 0,
		"Un dictionnaire vide ne rend aucune phrase")
	_egal(ecran.nes.size(), 0, "…et ne fait naître personne")

	_fin("Un dictionnaire vide ne tire aucun dé et ne dit rien")


## ==============================================================================
## 5. L'IA SAIT QUOI EN FAIRE
## ==============================================================================

func test_l_ia_prend_une_invocation_pour_un_renfort() -> void:
	_debut("Une invocation est un renfort, et pas une attaque")

	var cap := FicheCapacite.new()
	cap.nom = "Invocation d'essai"
	cap.effets.append(_invocation({"1d3": _creature("Kobold")}))
	var regles := ReglesD20.new()

	# ⭐⭐⭐ SANS CES LIGNES, L'IA NE LA LANCERAIT JAMAIS : une invocation ne s'en prend à personne, ne soigne pas et
	# ne hausse aucune statistique — elle n'entrerait dans aucun des trois tiroirs de l'IA et resterait au fond de
	# la poche. C'est la priorité des RENFORTS qui s'en charge (voir ReglesCombat.est_renfort).
	_verifier(regles.est_renfort(cap), "L'invocation compte comme un renfort")
	_verifier(regles.est_bienveillant(cap), "…elle est bienveillante")
	_verifier(not regles.est_hostile(cap), "…et elle n'est pas une attaque")

	_fin("Une invocation est un renfort, et pas une attaque")


## ==============================================================================
## 6. LA CAPACITÉ PART AVEC L'APPEL — C'EST SA PORTÉE QUI DÉCIDE, SUR LA GRILLE
## ==============================================================================

func test_la_capacite_et_les_cases_partent_avec_l_appel() -> void:
	_debut("La porte reçoit la capacité qui invoque et les cases visées")

	var effet := _invocation({"1": _creature("Kobold")})
	var cap := FicheCapacite.new()
	cap.nom = "Invocation d'essai"
	cap.range_squares = 5
	var ecran := EcranDEssai.new()
	ecran.places = 9
	var cases: Array[Vector2i] = [Vector2i(4, 2)]
	IaSpecifiques.resoudre_une_invocation(ecran, _lanceur(), effet, cap, cases)

	print("  ce que la porte a reçu : %s" % str(ecran.recu))
	_egal(ecran.recu.size(), 1, "La porte a été appelée une fois")
	_egal(str(ecran.recu[0]["capacite"]), "Invocation d'essai", "La CAPACITÉ arrive avec l'appel")
	_egal(ecran.recu[0]["cases"], cases, "…et les cases visées aussi")
	_egal(ReglesTactiques.portee_effective_d_une_capacite(cap), 5,
		"La portée de la capacité se lit en cases (range_squares)")
	var bande := FicheCapacite.new()
	bande.portee = GameConstants.Distance.LONG
	_egal(ReglesTactiques.portee_effective_d_une_capacite(bande), 3,
		"…et la bande du combat classique sert de repli quand la fiche ne chiffre rien")

	# ⭐⭐ UN PATRON, LUI, N'EN SAIT RIEN : sans capacité, la porte ne reçoit ni portée ni case — c'est la règle du
	# classeur (deux places, 2-3 cases) qui s'applique, et rien ne change pour les invocations de patrons.
	var sans := EcranDEssai.new()
	sans.places = 9
	IaSpecifiques.resoudre_une_invocation(sans, _lanceur(), effet)
	_egal(str(sans.recu[0]["capacite"]), "", "Sans capacité, la porte n'en reçoit aucune")
	_egal(sans.recu[0]["cases"].size(), 0, "…ni aucune case visée")

	_fin("La porte reçoit la capacité qui invoque et les cases visées")


## ==============================================================================
## 7. LA NAISSANCE DUPLIQUÉE — LA RÈGLE D'UN COMBATTANT QUI ENTRE EN SCÈNE
## ==============================================================================

func test_un_allie_nait_duplique() -> void:
	_debut("Une créature née est un duplicata, jamais la fiche du catalogue")

	var modele := _creature("Kobold")
	var bete := GroupeEnnemis.instance_de(modele)

	# ⭐⭐⭐ C'EST LA RÈGLE QUI PROTÈGE LA PARTIE ET LE CATALOGUE : `equipe_joueurs` EST la sauvegarde, et les fiches
	# des `.tres` servent toutes les rencontres. Un allié invoqué naît donc dupliqué, avec ses PV à lui.
	_verifier(bete != null, "La copie existe")
	_verifier(bete != modele, "Ce n'est PAS la fiche reçue : c'est une copie")
	_egal(bete.nom, "Kobold", "Elle porte le nom de son espèce")
	_egal(str(bete.modele_source), "Kobold", "…et l'identité de son espèce, que `duplicate()` ne recopie pas")
	_verifier(GroupeEnnemis.instance_de(null) == null, "Un modèle absent ne fait naître personne")

	_fin("Une créature née est un duplicata, jamais la fiche du catalogue")
