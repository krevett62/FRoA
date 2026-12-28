extends Node
## LES DIX-NEUF PATRONS DU CLASSEUR, ÉPROUVÉS VIVANTS (voir Engine/patrons/ia_specifiques.gd).
##
## ⚠️ POURQUOI UNE SUITE À PART, ET PAS test_ia_specifiques.gd : là-bas, tout ce qui passe par le journal
## est hors de portée — le vrai `Combat` attend que le JOUEUR valide la ligne, et un test n'a pas de
## joueur. Or presque tous les patrons commencent par `await dire(...)` : sans un faux combat, on ne peut
## éprouver aucun d'eux. Ici, on en monte un : le Node ci-dessous offre EXACTEMENT les portes que
## `ia_specifiques.gd` a le droit d'appeler, et rien de plus. Si un patron se met un jour à appeler une
## porte qui n'existe pas, cette suite le dit tout de suite — c'est le second service qu'elle rend.
##
## ⚠️ CE QU'ON N'ÉPROUVE PAS ICI : les dégâts, les jets, l'équilibrage. Les portes se contentent
## d'ENREGISTRER ce qu'on leur demande (quel pouvoir, combien de cibles). Ce qu'on éprouve, c'est le
## MÉCANISME du patron : qui il vise, quand il se déclenche, ce qu'il pose sur le plateau, et ce qu'il
## laisse derrière lui.
##
## ⚠️ AUCUNE DONNÉE N'EST RECOPIÉE ICI. Les couples de fusions, les créatures invoquées et les formes
## suivantes sont LUS dans le code du patron (voir `_table_du_code`), et les créatures elles-mêmes sont
## cherchées dans le bestiaire PAR LEUR PROPRIÉTÉ (`script_ia`), jamais par le nom d'un fichier. Le jour
## où l'auteur ajoute une fusion ou change une forme, cette suite suit toute seule — et le jour où il
## touche à un équilibrage, elle ne dit rien, parce qu'elle ne juge aucun chiffre.

## ⚠️ LE FICHIER A DÉMÉNAGÉ LE 23 DÉC. 2026 : les patrons spécifiques (IA, événements, capacités) vivent
## désormais tous ENSEMBLE dans `Engine/patrons/` — c'est là qu'on écrit un comportement particulier (demande de
## l'auteur : « au moins je sais où aller si je dois écrire un truc spécifique »).
const CHEMIN_DES_PATRONS := "res://Engine/patrons/ia_specifiques.gd"
const DOSSIER_D100 := "res://Resources/Monsters/d100_ps4"

var echecs: Array[String] = []


## ==============================================================================
## LE FAUX COMBAT — les portes, en enregistreur
## ==============================================================================

class CombatDeLaboratoire extends Node:
	var journal: Array[String] = []
	var pouvoirs: Array[Dictionary] = []
	var equipe_joueurs: Array[FicheEntite] = []
	var groupes_ennemis: Array[GroupeEnnemis] = []

	## LES YEUX D'UN PATRON : le champ de bataille et la troupe du joueur, SOUS LE NOM QUE LE COULOIR LEUR DONNE
	## (voir `IaSpecifiques.les_monstres_vivants`, qui passe par ces portes au lieu de lire un champ).
	func les_groupes_ennemis() -> Array[GroupeEnnemis]:
		return groupes_ennemis

	func les_joueurs_du_combat() -> Array[FicheEntite]:
		return equipe_joueurs

	## LES PORTES DE PLACEMENT (17 déc. 2026), écrites COMME LE COULOIR LES ÉCRIT : « la place 1 ou 2 derrière
	## l'invocateur », le terrain pour lequel les patrons du classeur ont été écrits.
	##
	## ⚠️ CE N'EST PAS ICI QUE LA RÈGLE EST VÉRIFIÉE : le faux combat ne fait que fournir à l'essai un terrain qui
	## répond comme le couloir, et c'est `Combat.faire_naitre_pres_de` — le vrai — qui est éprouvé directement par
	## `Tests/test_ia_specifiques.gd`. Recopier la règle ici ne la prouve pas, ça la met en scène.
	func faire_naitre_pres_de(monstre: FicheEntite, modele: FicheEntite) -> FicheEntite:
		var groupe := IaSpecifiques.le_groupe_de(self, monstre)
		if groupe == null or modele == null:
			return null
		for place in [1, 2]:
			if place >= groupe.membres.size() or not groupe.membres[place].est_vivant():
				return groupe.accueillir(modele, place)
		return null

	func remplacer_par(monstre: FicheEntite, modele: FicheEntite) -> FicheEntite:
		var groupe := IaSpecifiques.le_groupe_de(self, monstre)
		if groupe == null or modele == null:
			return null
		var index := groupe.membres.find(monstre)
		return null if index < 0 else groupe.remplacer(index, modele)

	func les_deux_peuvent_fusionner(_premier: FicheEntite, _second: FicheEntite) -> bool:
		return true

	func enlever_du_champ(_monstre: FicheEntite) -> void:
		pass

	## La porte du journal, celle qui bloque un vrai combat en attendant le clic du joueur.
	func dire(texte: String) -> void:
		journal.append(texte)

	## L'application d'un pouvoir : on retient son nom et le nombre de cibles visées.
	func lancer_et_annoncer(_lanceur: FicheEntite, pouvoir: FicheCapacite, cibles: Array) -> void:
		pouvoirs.append({"pouvoir": pouvoir.nom, "cibles": cibles.size()})

	## Le tirage de cible de l'IA : ici, la première vivante de l'équipe, sans pondération.
	## ⚠️⚠️ LA CATÉGORIE DE LA SOURCE (7 janv. 2027, `GameConstants.Rarete`) PUIS SA MATIÈRE (10 janv. 2027,
	## `GameConstants.Matiere`) ARRIVENT AUSSI, et cette porte doit les RECEVOIR même si elle ne s'en sert pas : un
	## patron qui appelle `IaSpecifiques.cible_du_groupe` les passe, et une porte qui les oublie ferait une erreur au
	## lieu d'un tirage. Ce faux combat ne JUGE pas les résistances non plus — la vraie règle est éprouvée dans
	## `IaDeMonstre.cible_ponderee_dans`, `Tests/test_categories_de_niveau.gd` et
	## `Tests/test_materiaux_des_armes.gd`.
	func choisir_cible_equipe_ponderee(membres: Array, _element: int = 0, _categorie: int = 0, _matiere: int = 0) -> FicheEntite:
		for membre in membres:
			if membre != null and membre.est_vivant():
				return membre
		return null

	func rafraichir_l_affichage() -> void:
		pass

	## Le dernier pouvoir lancé, ou un dictionnaire vide.
	func dernier_pouvoir() -> Dictionary:
		return {} if pouvoirs.is_empty() else pouvoirs[pouvoirs.size() - 1]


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


## Un combat de laboratoire, avec un héros vivant dedans (les patrons ont besoin de cibles).
func _combat() -> CombatDeLaboratoire:
	var combat := CombatDeLaboratoire.new()
	var heros := FicheEntite.new()
	heros.nom = "Héros"
	heros.pv_max = 30
	heros.pv_actuels = 30
	combat.equipe_joueurs = [heros] as Array[FicheEntite]
	return combat


## Une bande de laboratoire : les modèles sont dupliqués par `GroupeEnnemis`, donc le bestiaire n'est
## jamais abîmé par un test.
func _bande(combat: CombatDeLaboratoire, modeles: Array) -> GroupeEnnemis:
	var groupe := GroupeEnnemis.new(0, modeles[0], 1, GameConstants.Distance.CLOSE)
	for i in range(1, modeles.size()):
		groupe.accueillir(modeles[i])
	combat.groupes_ennemis = [groupe] as Array[GroupeEnnemis]
	return groupe


## TOUTES les fiches du bestiaire du classeur, lues SUR LE DISQUE (aucun nom de fichier écrit ici).
func _fiches_du_bestiaire() -> Array[FicheEntite]:
	var fiches: Array[FicheEntite] = []
	for chemin in FileUtils.get_files_in_dir(DOSSIER_D100, ["tres"]):
		var fiche: FicheEntite = load(chemin)
		if fiche != null:
			fiches.append(fiche)
	return fiches


## La fiche du bestiaire qui porte ce patron, ou null. ⭐ ON CHERCHE PAR LA PROPRIÉTÉ, jamais par le nom
## du fichier : c'est la règle du projet, et c'est ce qui laisse l'auteur renommer ou déplacer ses .tres.
func _fiche_au_script(script_ia: String) -> FicheEntite:
	for fiche in _fiches_du_bestiaire():
		if fiche.script_ia.strip_edges() == script_ia:
			return fiche
	return null


## LA TABLE D'UN PATRON, LUE DANS LE CODE — les arguments des appels `await _fusion(...)`,
## `_invoquer_...(...)`, `_prendre_une_nouvelle_forme(...)`, avec les groupes capturés par la regex.
##
## ⚠️ On lit le SOURCE plutôt que d'écrire les couples ici : un test qui recopie les données du jeu doit
## être retouché chaque fois que l'auteur en ajoute une, et c'est exactement ce qu'on ne veut pas.
func _table_du_code(motif: String) -> Array[PackedStringArray]:
	var source := FileAccess.get_file_as_string(CHEMIN_DES_PATRONS)
	var re := RegEx.new()
	re.compile(motif)
	var trouves: Array[PackedStringArray] = []
	for resultat in re.search_all(source):
		var groupe := PackedStringArray()
		for i in range(resultat.get_group_count() + 1):
			groupe.append(resultat.get_string(i))
		trouves.append(groupe)
	return trouves


## ==============================================================================
## 1. LE LECTEUR DE CRÉATURES
## ==============================================================================

func test_le_lecteur_de_creatures_ignore_la_casse() -> void:
	_debut("Le lecteur trouve une créature par son nom, quelle que soit la casse")

	var reference := IaSpecifiques._monstre("Meta Slug")
	_verifier(reference != null, "le bestiaire porte bien « Meta Slug »")
	if reference != null:
		# ⭐ On ne compare qu'à ce que le bestiaire donne : aucun nom en dur, aucune fiche nommée.
		var minuscules := IaSpecifiques._monstre(reference.nom.to_lower())
		_verifier(minuscules != null, "…et on la retrouve écrite en minuscules")
		if minuscules != null:
			_egal(minuscules.nom, reference.nom, "c'est bien la même créature")
		var entouree := IaSpecifiques._monstre("  " + reference.nom.to_upper() + " ")
		_verifier(entouree != null, "…et entourée d'espaces, en majuscules")

	_egal(IaSpecifiques._monstre("Créature Qui N'Existe Pas"), null,
		"un nom absent rend null (avec un avertissement, pas un écran rouge)")

	_fin("Le lecteur trouve une créature par son nom, quelle que soit la casse")


# ==============================================================================
# 2. AUCUN PATRON ORPHELIN
# ==============================================================================

func test_aucune_fiche_ne_porte_un_patron_orphelin() -> void:
	_debut("Chaque patron porté par une fiche du bestiaire est écrit dans le carrefour")

	var source := FileAccess.get_file_as_string(CHEMIN_DES_PATRONS)
	var connus: Array[String] = []
	for ligne in source.split("\n"):
		var nue := ligne.strip_edges()
		if nue.begins_with("\"SC_") and nue.ends_with("\":"):
			connus.append(nue.substr(1, nue.length() - 3))
	_verifier(not connus.is_empty(), "le carrefour déclare au moins un patron")

	var orphelins: Array[String] = []
	var portes := 0
	for fiche in _fiches_du_bestiaire():
		var script_ia := fiche.script_ia.strip_edges()
		if script_ia.is_empty():
			continue
		portes += 1
		if not connus.has(script_ia):
			orphelins.append("%s (%s)" % [fiche.nom, script_ia])

	_verifier(portes > 0, "le bestiaire porte au moins une créature à patron")
	_egal(orphelins, [] as Array[String],
		"aucune fiche ne porte un patron que le carrefour ne connaît pas")

	_fin("Chaque patron porté par une fiche du bestiaire est écrit dans le carrefour")


# ==============================================================================
# 3. LES FUSIONS
# ==============================================================================

func test_chaque_fusion_du_code_consomme_ses_deux_parents() -> void:
	_debut("Chaque fusion écrite dans le code trouve son couple sur le champ de bataille")

	var fusions := _table_du_code("await _fusion\\(combat, monstre, \"([^\"]+)\", \"([^\"]+)\"\\)")
	_verifier(not fusions.is_empty(), "le code porte au moins une fusion")

	for fusion in fusions:
		var script_du_pendant: String = fusion[1]
		var nom_de_la_forme: String = fusion[2]
		var pendant := _fiche_au_script(script_du_pendant)
		_verifier(pendant != null,
			"le bestiaire porte le pendant « %s » de la fusion vers « %s »" % [
				script_du_pendant, nom_de_la_forme])
		if pendant == null:
			continue

		# ⚠️ Le code ne dit QUE le script du pendant : le lanceur, on le cherche — c'est celui des
		# créatures du bestiaire que cette fusion renomme vraiment.
		var lanceur_trouve := false
		for candidat in _fiches_du_bestiaire():
			if candidat.script_ia.strip_edges().is_empty():
				continue
			var combat := _combat()
			var groupe := _bande(combat, [candidat, pendant])
			var premier: FicheEntite = groupe.membres[0]
			var second: FicheEntite = groupe.membres[1]
			if await IaSpecifiques.a_joue(combat, premier):
				var forme: FicheEntite = groupe.membres[0]
				if forme.nom == nom_de_la_forme:
					lanceur_trouve = true
					# ⚠️ Les deux parents restent sur le carreau, et sans rien rapporter : c'est ce qui
					# empêche une fusion de payer deux fois (leur xp plus celle de la forme obtenue).
					_verifier(not premier.est_vivant(),
						"le premier parent meurt dans la fusion vers « %s »" % nom_de_la_forme)
					_verifier(not second.est_vivant(),
						"le second parent meurt dans la fusion vers « %s »" % nom_de_la_forme)
					_egal(premier.xp_donnee, 0,
						"le premier parent ne rapporte rien (« %s »)" % nom_de_la_forme)
					_egal(second.xp_donnee, 0,
						"le second parent ne rapporte rien (« %s »)" % nom_de_la_forme)
					# ⭐ La forme obtenue prend la place du PREMIER des deux, vivante et entière.
					_verifier(forme.est_vivant(),
						"la forme « %s » est vivante" % nom_de_la_forme)
					_egal(forme.pv_actuels, forme.get_pv_max_totale(),
						"la forme « %s » arrive à ses PV pleins" % nom_de_la_forme)
			combat.free()
			if lanceur_trouve:
				break
		_verifier(lanceur_trouve,
			"un monstre du bestiaire déclenche la fusion vers « %s »" % nom_de_la_forme)

	_fin("Chaque fusion écrite dans le code trouve son couple sur le champ de bataille")


func test_une_fusion_ne_part_pas_s_ils_sont_plus_de_deux() -> void:
	_debut("Une fusion attend qu'il ne reste que deux vivants")

	var fusions := _table_du_code("await _fusion\\(combat, monstre, \"([^\"]+)\", \"([^\"]+)\"\\)")
	_verifier(not fusions.is_empty(), "le code porte au moins une fusion")
	if fusions.is_empty():
		_fin("Une fusion attend qu'il ne reste que deux vivants")
		return

	var pendant := _fiche_au_script(fusions[0][1])
	_verifier(pendant != null, "le bestiaire porte le pendant de la première fusion")
	if pendant == null:
		_fin("Une fusion attend qu'il ne reste que deux vivants")
		return

	# Le même couple, mais avec un TROISIÈME vivant à côté : la fusion ne doit pas partir.
	var lanceur := await _fiche_du_lanceur_de_la_fusion(fusions[0][2], pendant)
	_verifier(lanceur != null, "le bestiaire porte le lanceur de cette fusion")
	if lanceur == null:
		_fin("Une fusion attend qu'il ne reste que deux vivants")
		return

	var combat := _combat()
	var groupe := _bande(combat, [lanceur, pendant, _fiche_sans_ce_script(lanceur.script_ia)])
	_egal(await IaSpecifiques.a_joue(combat, groupe.membres[0]), false,
		"à trois vivants, le patron rend la main à l'IA normale")
	_egal(groupe.membres[0].nom, lanceur.nom, "…et personne n'a fusionné")
	combat.free()

	_fin("Une fusion attend qu'il ne reste que deux vivants")


## Le lanceur d'une fusion, cherché par l'effet (voir le commentaire du test) : c'est la boucle de
## `test_chaque_fusion_du_code_consomme_ses_deux_parents`, isolée pour être réutilisée.
func _fiche_du_lanceur_de_la_fusion(nom_de_la_forme: String, pendant: FicheEntite) -> FicheEntite:
	var sauvegarde := echecs.duplicate()
	for candidat in _fiches_du_bestiaire():
		if candidat.script_ia.strip_edges().is_empty():
			continue
		var combat := _combat()
		var groupe := _bande(combat, [candidat, pendant])
		if await IaSpecifiques.a_joue(combat, groupe.membres[0]) \
				and groupe.membres[0].nom == nom_de_la_forme:
			combat.free()
			echecs = sauvegarde
			return candidat
		combat.free()
	echecs = sauvegarde
	return null


# ==============================================================================
# 4. LES INVOCATIONS
# ==============================================================================

func test_chaque_creature_invoquee_existe_au_catalogue() -> void:
	_debut("Toute créature qu'un patron fait naître existe vraiment au catalogue")

	var noms: Array[String] = []
	for motif in [
		"_invoquer_par_hasard\\(combat, monstre, \"([^\"]+)\",",
		"_invoquer_sans_hasard\\(combat, monstre, \"([^\"]+)\",",
	]:
		for ligne in _table_du_code(motif):
			if not noms.has(ligne[1]):
				noms.append(ligne[1])
	_verifier(not noms.is_empty(), "le code porte au moins une invocation")

	# ⚠️ Un patron dont la créature est introuvable ne fait RIEN : il rend la main sans le dire au
	# joueur. C'est le pire des silences, et c'est celui que ce test interdit.
	for nom in noms:
		_verifier(IaSpecifiques._monstre(nom) != null,
			"la créature invoquée « %s » existe au catalogue" % nom)

	_fin("Toute créature qu'un patron fait naître existe vraiment au catalogue")


func test_une_invocation_nait_derriere_son_invocateur() -> void:
	_debut("Une invocation pose sa créature derrière l'invocateur, et seule la première invoque")

	var noms := _noms_des_creatures_invoquees()
	_verifier(not noms.is_empty(), "le code porte au moins une invocation")
	for nom in noms:
		var invocateur := await _fiche_qui_fait_naitre(nom)
		_verifier(invocateur != null,
			"un monstre du bestiaire fait naître « %s »" % nom)
		if invocateur == null:
			continue

		# ⭐ Elle naît DERRIÈRE lui : la bande grandit d'un membre, et c'est bien la créature annoncée.
		var combat := _combat()
		var groupe := _bande(combat, [invocateur])
		var neuf := false
		for essai in 40:
			if await IaSpecifiques.a_joue(combat, groupe.membres[0]):
				neuf = true
				break
		_verifier(neuf, "« %s » finit par naître (sur 40 tours)" % nom)
		if neuf:
			_egal(groupe.membres.size(), 2, "la bande grandit d'un membre en accueillant « %s »" % nom)
			if groupe.membres.size() > 1:
				_egal(groupe.membres[1].nom, nom,
					"c'est bien « %s » qui arrive, et pas autre chose" % nom)
				_verifier(groupe.membres[1].est_vivant(),
					"« %s » arrive vivante" % nom)
				_egal(groupe.membres[1].pv_actuels, groupe.membres[1].get_pv_max_totale(),
					"« %s » arrive à ses PV pleins" % nom)
		combat.free()

		# ⚠️ ET SEULE LA PREMIÈRE CRÉATURE DE L'ORDRE INVOQUE : placée derrière un camarade, elle doit
		# laisser le plateau tranquille — sinon la bande se remplirait toute seule, tour après tour.
		var autre := _fiche_sans_ce_script(invocateur.script_ia)
		if autre != null:
			var combat2 := _combat()
			var groupe2 := _bande(combat2, [autre, invocateur])
			var taille := groupe2.membres.size()
			for essai in 20:
				await IaSpecifiques.a_joue(combat2, groupe2.membres[1])
			_egal(groupe2.membres.size(), taille,
				"« %s » n'invoque pas quand elle n'est pas la première de l'ordre" % nom)
			combat2.free()

	_fin("Une invocation pose sa créature derrière l'invocateur, et seule la première invoque")


## Les noms des créatures que le code fait naître (les deux portes d'invocation).
func _noms_des_creatures_invoquees() -> Array[String]:
	var noms: Array[String] = []
	for motif in [
		"_invoquer_par_hasard\\(combat, monstre, \"([^\"]+)\",",
		"_invoquer_sans_hasard\\(combat, monstre, \"([^\"]+)\",",
	]:
		for ligne in _table_du_code(motif):
			if not noms.has(ligne[1]):
				noms.append(ligne[1])
	return noms


## Un monstre du bestiaire qui fait naître cette créature — cherché par l'effet, pas par un nom de fichier.
func _fiche_qui_fait_naitre(nom: String) -> FicheEntite:
	for candidat in _fiches_du_bestiaire():
		if candidat.script_ia.strip_edges().is_empty():
			continue
		var combat := _combat()
		var groupe := _bande(combat, [candidat])
		var reussi := false
		for essai in 40:
			if await IaSpecifiques.a_joue(combat, groupe.membres[0]):
				reussi = true
				break
		var nee := groupe.membres.size() > 1 and groupe.membres[1].nom == nom
		combat.free()
		if reussi and nee:
			return candidat
	return null


## Une fiche du bestiaire qui ne porte pas ce patron (pour occuper la première place d'une bande).
func _fiche_sans_ce_script(script_ia: String) -> FicheEntite:
	for fiche in _fiches_du_bestiaire():
		if fiche.script_ia.strip_edges() != script_ia:
			return fiche
	return null


# ==============================================================================
# 5. LES MÉTAMORPHOSES
# ==============================================================================

func test_chaque_forme_suivante_du_code_existe_au_catalogue() -> void:
	_debut("Toute forme suivante écrite dans le code existe au catalogue")

	var formes := _table_du_code("await _prendre_une_nouvelle_forme\\(combat, monstre, \"([^\"]+)\"\\)")
	_verifier(not formes.is_empty(), "le code porte au moins une métamorphose")
	for forme in formes:
		_verifier(IaSpecifiques._monstre(forme[1]) != null,
			"la forme suivante « %s » existe au catalogue" % forme[1])

	_fin("Toute forme suivante écrite dans le code existe au catalogue")


func test_une_metamorphose_change_de_forme_sous_le_seuil_seulement() -> void:
	_debut("Une métamorphose attend d'être au plus bas, et prend la place de la bête")

	var formes := _table_du_code("await _prendre_une_nouvelle_forme\\(combat, monstre, \"([^\"]+)\"\\)")
	_verifier(not formes.is_empty(), "le code porte au moins une métamorphose")

	for forme in formes:
		var nom_de_la_forme: String = forme[1]
		var metamorphoseur := await _fiche_qui_prend_la_forme(nom_de_la_forme)
		_verifier(metamorphoseur != null,
			"un monstre du bestiaire prend la forme « %s »" % nom_de_la_forme)
		if metamorphoseur == null:
			continue

		# ⚠️ À ses PV pleins, elle ne bouge pas d'un pouce : le seuil du patron est une donnée du code,
		# et ce test ne le chiffre pas — il vérifie seulement qu'à pleine vie il ne se passe rien, et
		# qu'au plus bas il se passe quelque chose.
		var combat_plein := _combat()
		var bande_pleine := _bande(combat_plein, [metamorphoseur])
		var bete_pleine: FicheEntite = bande_pleine.membres[0]
		var avant := bete_pleine.nom
		await IaSpecifiques.a_joue(combat_plein, bete_pleine)
		_egal(bande_pleine.membres[0].nom, avant,
			"à ses PV pleins, elle ne prend pas la forme « %s »" % nom_de_la_forme)
		# ⭐ LE `Call ApplyStatus(i, STATE_PLOT)` DU CLASSEUR est passé AVANT le regard sur les PV : la bête
		# doit donc porter l'Intrigue même quand il n'y a rien à transformer, et c'est ce qui la protège d'un
		# coup surpuissant pendant la manche où elle n'a pas encore joué.
		_egal(bande_pleine.membres[0].a_le_statut("plot"), true,
			"le patron a reposé l'état d'Intrigue, avant même de regarder ses PV")
		combat_plein.free()

		var combat_bas := _combat()
		var bande_basse := _bande(combat_bas, [metamorphoseur])
		var bete_basse: FicheEntite = bande_basse.membres[0]
		bete_basse.pv_actuels = 1
		_egal(await IaSpecifiques.a_joue(combat_bas, bete_basse), true,
			"au plus bas de ses PV, elle prend la forme « %s »" % nom_de_la_forme)
		# ⭐ Elle se transforme SUR PLACE : la bande garde sa taille, et la nouvelle forme est là, vivante.
		_egal(bande_basse.membres.size(), 1,
			"la forme « %s » reste dans la même bande" % nom_de_la_forme)
		_egal(bande_basse.membres[0].nom, nom_de_la_forme,
			"c'est bien « %s » qui se tient là" % nom_de_la_forme)
		_verifier(bande_basse.membres[0].est_vivant(),
			"la forme « %s » est vivante" % nom_de_la_forme)
		_egal(bande_basse.membres[0].pv_actuels, bande_basse.membres[0].get_pv_max_totale(),
			"la forme « %s » arrive à ses PV pleins" % nom_de_la_forme)
		combat_bas.free()

	_fin("Une métamorphose attend d'être au plus bas, et prend la place de la bête")


## Le monstre du bestiaire qui, au plus bas, prend cette forme — cherché par l'effet.
func _fiche_qui_prend_la_forme(nom_de_la_forme: String) -> FicheEntite:
	for candidat in _fiches_du_bestiaire():
		if candidat.script_ia.strip_edges().is_empty():
			continue
		var combat := _combat()
		var groupe := _bande(combat, [candidat])
		var bete: FicheEntite = groupe.membres[0]
		bete.pv_actuels = 1
		var change := await IaSpecifiques.a_joue(combat, bete)
		var nom := groupe.membres[0].nom
		combat.free()
		if change and nom == nom_de_la_forme:
			return candidat
	return null


func test_le_dernier_ver_ne_se_transforme_qu_une_fois_seul() -> void:
	_debut("La bête qui devient un ver attend d'être la dernière vivante de la rencontre")

	var metamorphoseur := await _fiche_qui_prend_la_forme("Sand Worm")
	_verifier(metamorphoseur != null, "un monstre du bestiaire devient un ver des sables")
	if metamorphoseur == null:
		_fin("La bête qui devient un ver attend d'être la dernière vivante de la rencontre")
		return

	var nom_d_origine := metamorphoseur.nom

	# Avec un camarade vivant à ses côtés : rien ne se passe.
	var autre := _fiche_sans_ce_script(metamorphoseur.script_ia)
	var combat := _combat()
	var groupe := _bande(combat, [metamorphoseur, autre])
	_egal(await IaSpecifiques.a_joue(combat, groupe.membres[0]), false,
		"avec un camarade vivant, elle reste « %s »" % nom_d_origine)
	combat.free()

	# Seule : elle devient un ver, vivant, à ses PV pleins.
	var combat_seul := _combat()
	var groupe_seul := _bande(combat_seul, [metamorphoseur])
	_egal(await IaSpecifiques.a_joue(combat_seul, groupe_seul.membres[0]), true,
		"seule vivante, elle se transforme")
	var ver: FicheEntite = groupe_seul.membres[0]
	_egal(ver.nom, "Sand Worm", "elle est devenue un ver des sables")
	_verifier(ver.est_vivant(), "…et le ver est vivant")
	_egal(ver.pv_actuels, ver.get_pv_max_totale(), "…à ses PV pleins")
	combat_seul.free()

	_fin("La bête qui devient un ver attend d'être la dernière vivante de la rencontre")
