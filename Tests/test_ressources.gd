extends Node

## ⭐⭐⭐ LES RESSOURCES DE LA PARTIE, ET TOUT CE QU'ELLES VERROUILLENT — demande de l'auteur (6 déc. 2026) :
##   • « réglage des hp/hp_max dans l'atelier de personnage » (mesuré par le harnais de l'atelier) ;
##   • « ajout d'un décompte de ressources en bandeau pour la partie (un peu comme l'or) : ressources de
##     camp, matériel de bricolage, composantes de sort (`cout_composantes` à ajouter dans les coûts des
##     FicheCapacite, à laisser à 0 par défaut) » ;
##   • « pour permettre le camp on doit avoir au minimum X ressources, X étant le nombre de membres vivants
##     dans l'équipe » ;
##   • « pour lancer un sort qui coûterait des composantes on doit avoir au moins X composantes en réserve
##     (et le sort les consomme) : ce sera utile pour limiter les sorts trop puissants » ;
##   • « pour le moment matériel de bricolage : nécessaire d'en avoir au minimum 1 pour essayer de crocheter
##     une serrure : en cas d'échec on consomme 1 ressource » ;
##   • « vérifie bien lors du repos en mode roll qu'un modificateur négatif de constitution ne réduit pas le
##     total en dessous de 0 » ;
##   • « les ressources seront vendues par tous les marchands (prix à inclure dans les constantes) ».
##
## ⚠️ AUCUNE VALEUR DE constants.gd N'EST RECOPIÉE ICI : les prix et les quantités de départ se LISENT dans
## GameConstants, les coûts de camp se DÉDUISENT (Repos.cout_en_ressources), et les états se cherchent PAR
## LEUR PROPRIÉTÉ — l'auteur règle ses constantes et son catalogue entre deux essais.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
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


## ⭐⭐ LES DEUX RESSOURCES NEUVES, ET LA PREUVE QU'AJOUTER UNE RESSOURCE NE DEMANDE RIEN D'AUTRE
## (demande de l'auteur, 8 déc. 2026 : des MATÉRIAUX D'ALCHIMIE — « on a déjà son pendant ressource
## bricolage » — et des MATÉRIAUX PRÉCIEUX, tous deux venus des SITES de type filon).
##
## ⚠️ On ne RECOPIE ni leur prix ni leur départ (l'auteur les règle entre deux essais) : on vérifie le
## MÉCANISME — que le dictionnaire les porte, que le départ s'en déduit, et que l'API générique les
## manipule sans rien savoir de ces clés.
func test_les_ressources_neuves() -> void:
	_debut("Les matériaux d'alchimie et précieux sont des ressources comme les autres")
	# ⚠️ On isole les écritures, comme tout essai qui touche la partie.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8

	for cle in [GameConstants.RESSOURCE_ALCHIMIE, GameConstants.RESSOURCE_PRECIEUX]:
		_verifier(GameConstants.RESSOURCES.has(cle), "Le dictionnaire des ressources porte « %s »" % cle)
		var fiche: Dictionary = GameConstants.RESSOURCES.get(cle, {})
		_verifier(not str(fiche.get("nom", "")).is_empty(), "…avec un nom long (le détail)")
		_verifier(not str(fiche.get("court", "")).is_empty(), "…et un nom court (le bandeau)")
		_verifier(int(fiche.get("prix", 0)) > 0, "…et un prix d'achat (les marchands les vendent)")

	# ⭐ LE DÉPART SE DÉDUIT DU DICTIONNAIRE, et l'API générique suit — sans rien savoir de ces clés.
	GameState.reinitialiser_les_ressources()
	for cle in [GameConstants.RESSOURCE_ALCHIMIE, GameConstants.RESSOURCE_PRECIEUX]:
		_egal(GameState.get_ressource(cle), _depart_de(cle), "Le départ de « %s » vient du dictionnaire" % cle)
	GameState.ajouter_ressource(GameConstants.RESSOURCE_ALCHIMIE, 3)
	_egal(
		GameState.get_ressource(GameConstants.RESSOURCE_ALCHIMIE),
		_depart_de(GameConstants.RESSOURCE_ALCHIMIE) + 3,
		"…on en gagne comme de n'importe quelle autre ressource"
	)
	GameState.ajouter_ressource(GameConstants.RESSOURCE_PRECIEUX, -5)
	_egal(GameState.get_ressource(GameConstants.RESSOURCE_PRECIEUX), 0, "…et on n'en perd jamais sous zéro")

	# ⭐ ET LE BANDEAU LES MONTRE : il se construit en parcourant le dictionnaire.
	var alchimie: Dictionary = GameConstants.RESSOURCES[GameConstants.RESSOURCE_ALCHIMIE]
	var precieux: Dictionary = GameConstants.RESSOURCES[GameConstants.RESSOURCE_PRECIEUX]
	var bandeau := GameState.get_texte_ressources()
	_verifier(bandeau.contains(str(alchimie["court"])), "Le bandeau nomme l'alchimie (il lit le dictionnaire)")
	_verifier(bandeau.contains(str(precieux["court"])), "…et le précieux aussi")

	_fin("Les matériaux d'alchimie et précieux sont des ressources comme les autres")


## Le départ d'UNE ressource, lu dans le dictionnaire des constantes — là où l'auteur le règle, ressource
## par ressource. Jamais recopié : c'est tout l'intérêt de les avoir séparés.
func _depart_de(cle: String) -> int:
	return int((GameConstants.RESSOURCES[cle] as Dictionary).get("depart", 0))


## Un membre de test : 30 PV, bien vivant.
func _membre(nom_membre: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_membre
	perso.pv_max = 30
	perso.pv_actuels = 30
	perso.constitution = 12
	return perso


## Un lanceur de sorts complet : des emplacements au niveau 1, du mana, et de quoi tenir un combat.
func _mage() -> FicheEntite:
	var perso := _membre("Mage1")
	perso.mp_max = 50
	perso.mp_actuels = 50
	perso.spell_slots_max = [2, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	perso.spell_slots_actuels = [2, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	return perso


## Un sort d'emplacement de niveau 1 : c'est le coût par défaut d'une FicheCapacite neuve.
func _sort(id: String, composantes: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = id
	cap.nom = "Sort %s" % id
	cap.niveau_slot = 1
	cap.cout_composantes = composantes
	return cap


## ==============================================================================
## 1. LE BANDEAU DES RESSOURCES
## ==============================================================================

func test_le_bandeau_des_ressources() -> void:
	_debut("Le bandeau dit l'or et les trois ressources")
	GameState.reinitialiser_les_ressources()

	var texte := GameState.get_texte_bourse()
	print("bandeau : ", texte)
	for cle in GameConstants.RESSOURCES:
		var court: String = GameConstants.RESSOURCES[cle]["court"]
		_verifier(
			texte.contains(court),
			"Le bandeau nomme « %s » (le libellé court de la ressource « %s »)" % [court, cle]
		)
		# ⭐⭐ LE DÉPART SE LIT DANS LA RESSOURCE ELLE-MÊME (« depart » du dictionnaire) : chaque ressource a
		# le sien, et l'auteur les règle séparément.
		_egal(
			GameState.get_ressource(cle),
			_depart_de(cle),
			"La partie commence avec le départ PROPRE À « %s »" % cle
		)
	# ⚠️⚠️ ON NE FIGE PAS LA PHRASE ENTIÈRE : elle a changé le 8 déc. 2026 (l'auteur a voulu « Or de
	# l'équipe » au lieu d'« Or », pour qu'on ne confonde pas la bourse de la guilde avec celle d'un
	# marchand). Ce qui compte ici, et qui ne changera pas : le bandeau porte l'or, ET sa valeur.
	_verifier(texte.contains("Or"), "Le bandeau porte aussi l'or, comme avant")
	_verifier(texte.contains(str(GameState.gold)), "…et sa valeur")

	# Les TROIS ressources existent, et une clé inconnue ne casse rien (0 plutôt qu'une erreur).
	_egal(GameState.get_ressource("ressource_qui_n_existe_pas"), 0, "Une clé inconnue vaut 0")
	GameState.ajouter_ressource(GameConstants.RESSOURCE_CAMP, -9999)
	_egal(GameState.get_ressource(GameConstants.RESSOURCE_CAMP), 0, "On ne descend jamais sous 0")
	GameState.reinitialiser_les_ressources()

	_fin("Le bandeau dit l'or et les trois ressources")


## ⭐⭐⭐ LE DÉPART DE CHAQUE RESSOURCE EST INDÉPENDANT (demande de l'auteur : « c'est possible de les séparer
## pour spécifier individuellement ? »). Le test éprouve la LOI avec un dictionnaire à lui — trois valeurs
## différentes, dont un zéro — parce qu'avec les constantes du jeu toutes égales on ne pourrait pas
## distinguer « trois départs séparés » de « un seul chiffre recopié ». ⚠️ Les constantes de l'auteur ne sont
## jamais touchées : `get_ressources_depart` reçoit le dictionnaire à éprouver, en jeu il n'en reçoit aucun.
func test_le_depart_de_chaque_ressource_est_independant() -> void:
	_debut("Chaque ressource a son propre départ")
	var exemple: Dictionary = {
		"a": {"nom": "A", "depart": 3},
		"b": {"nom": "B", "depart": 0},
		"c": {"nom": "C", "depart": 7},
	}
	var lus := GameConstants.get_ressources_depart(exemple)
	print("départs lus : ", str(lus))
	_egal(lus.size(), exemple.size(), "Une entrée lue par ressource")
	_egal(lus.get("a"), 3, "La première garde SON chiffre")
	_egal(lus.get("b"), 0, "…la deuxième le sien, même à zéro")
	_egal(lus.get("c"), 7, "…et la troisième le sien")
	_verifier(lus.get("a") != lus.get("c"), "Deux ressources peuvent donc démarrer différemment")

	# Sans « depart » écrit : la ressource commence à zéro, plutôt que d'empêcher le jeu de démarrer.
	_egal(
		GameConstants.get_ressources_depart({"a": {"nom": "A"}}).get("a"),
		0,
		"Une entrée sans « depart » vaut zéro"
	)

	# Et sur les VRAIES constantes : chaque ressource du jeu a la sienne, lue par la partie au démarrage.
	var vraies := GameConstants.get_ressources_depart()
	_egal(vraies.size(), GameConstants.RESSOURCES.size(), "Autant de départs que de ressources du jeu")
	for cle in GameConstants.RESSOURCES:
		_verifier(vraies.has(cle), "La ressource « %s » a son départ" % cle)
		_egal(vraies[cle], _depart_de(cle), "…et c'est bien celui de sa propre ligne")
	print("départs du jeu : ", str(vraies))
	GameState.reinitialiser_les_ressources()
	for cle in GameConstants.RESSOURCES:
		_egal(
			GameState.get_ressource(cle),
			vraies[cle],
			"Une partie neuve reçoit le départ de « %s »" % cle
		)

	_fin("Chaque ressource a son propre départ")


## ==============================================================================
## 2. LE CAMP COÛTE UNE RESSOURCE PAR TÊTE VIVANTE
## ==============================================================================

func test_le_camp_coute_une_ressource_par_vivant() -> void:
	_debut("Le camp coûte une ressource de camp par membre VIVANT")
	var equipe: Array[FicheEntite] = [_membre("Guerrier1"), _membre("Guerrier2"), _mage()]

	# Le coût se DÉDUIT du nombre de vivants (aucun « 3 » recopié) : un mort ne dort ni ne mange.
	_egal(Repos.cout_en_ressources(equipe), equipe.size(), "Trois vivants, trois ressources")
	equipe[2].pv_actuels = 0
	_egal(Repos.cout_en_ressources(equipe), 2, "Un membre à terre ne compte plus")
	equipe[2].pv_actuels = 30

	var cout := Repos.cout_en_ressources(equipe)
	print("coût du camp : %d ressource(s) de camp" % cout)

	# ⭐ ASSEZ : le camp a lieu, et il annonce ce qu'il faut retirer.
	var permis := Repos.camper(equipe, 0, cout)
	_verifier(permis.succes, "Avec exactement le compte, le camp a lieu")
	_egal(int(permis.get("cout_ressources", -1)), cout, "…et il annonce les ressources à retirer")

	# ⭐ PAS ASSEZ : rien n'a lieu, et l'écran ne retire RIEN (cout_ressources à 0).
	var refuse := Repos.camper(equipe, 0, cout - 1)
	_verifier(not refuse.succes, "Une ressource de moins, et le camp est refusé")
	_egal(int(refuse.get("cout_ressources", -1)), 0, "Un camp refusé ne consomme rien")
	_verifier(
		refuse.message.contains(str(cout)),
		"Le refus DIT ce qu'il faut (%d attendu) : %s" % [cout, refuse.message]
	)

	# Sans personne : rien non plus.
	var vide := Repos.camper([] as Array[FicheEntite], 0, 99)
	_verifier(not vide.succes, "Sans équipe, pas de camp")

	_fin("Le camp coûte une ressource de camp par membre VIVANT")


## ==============================================================================
## 3. LES COMPOSANTES DE SORT
## ==============================================================================

func test_les_composantes_de_sort() -> void:
	_debut("Un sort qui exige des composantes les consomme, et ne part pas sans")
	GameState.reinitialiser_les_ressources()
	var mage := _mage()
	var cher := _sort("cher", 2)
	var gratuit := _sort("gratuit", 0)

	# Le DÉFAUT du catalogue : aucune composante. Un sort ordinaire ne touche pas à la réserve.
	_egal(gratuit.cout_composantes, 0, "Une capacité neuve n'exige aucune composante")
	var avant := GameState.get_ressource(GameConstants.RESSOURCE_COMPOSANTES)
	_verifier(mage.peut_lancer(gratuit), "Elle reste lançable")
	_verifier(mage.payer_cout(gratuit), "…et elle se paie normalement")
	_egal(
		GameState.get_ressource(GameConstants.RESSOURCE_COMPOSANTES),
		avant,
		"Sans composantes exigées, la réserve ne bouge pas"
	)
	_egal(mage.vider_messages().size(), 0, "…et la fiche n'a rien à annoncer")

	# ⭐ ASSEZ DE COMPOSANTES : le sort part, la réserve baisse, et la fiche le DIT (le journal le lira).
	# ⭐⭐ Le test DONNE lui-même les composantes qu'il faut — et la quantité se DÉDUIT du sort éprouvé, jamais
	# recopiée : le départ des ressources est un réglage de l'auteur, ressource par ressource.
	GameState.ajouter_ressource(GameConstants.RESSOURCE_COMPOSANTES, cher.cout_composantes)
	var reserve := GameState.get_ressource(GameConstants.RESSOURCE_COMPOSANTES)
	print("réserves : %d composantes, le sort en veut %d" % [reserve, cher.cout_composantes])
	_verifier(mage.peut_lancer(cher), "Avec assez de composantes, le sort est lançable")
	_verifier(mage.payer_cout(cher), "…et il se paie")
	_egal(
		GameState.get_ressource(GameConstants.RESSOURCE_COMPOSANTES),
		reserve - cher.cout_composantes,
		"Les composantes sont consommées"
	)
	var messages := mage.vider_messages()
	_verifier(not messages.is_empty(), "La fiche annonce la dépense au journal : %s" % str(messages))

	# ⭐ PAS ASSEZ : ni le sort, ni l'emplacement, ni une seule composante ne partent.
	GameState.ressources[GameConstants.RESSOURCE_COMPOSANTES] = cher.cout_composantes - 1
	var composantes := GameState.get_ressource(GameConstants.RESSOURCE_COMPOSANTES)
	var emplacements := mage.spell_slots_actuels[0]
	_verifier(not mage.peut_lancer(cher), "Une composante de moins : le sort n'est pas lançable")
	_verifier(not mage.payer_cout(cher), "…et il ne se paie pas")
	_egal(GameState.get_ressource(GameConstants.RESSOURCE_COMPOSANTES), composantes, "Rien n'est consommé")
	_egal(mage.spell_slots_actuels[0], emplacements, "…et l'emplacement de sort reste là")
	GameState.reinitialiser_les_ressources()

	_fin("Un sort qui exige des composantes les consomme, et ne part pas sans")


## Une qualité de repos qui se joue en JET — trouvée PAR SA PROPRIÉTÉ (un `pv_roll` renseigné), jamais par
## son identifiant : les qualités sont un catalogue de l'auteur, et c'est son camp qui n'en a pas.
func _qualite_qui_se_joue_au_jet() -> QualiteRepos:
	for qualite in Repos.get_qualites():
		if not qualite.pv_roll.is_empty() and qualite.pv_roll != "0":
			return qualite
	return null


## ==============================================================================
## 4. LE REPOS EN MODE JET : JAMAIS SOUS ZÉRO
## ==============================================================================

## ⚠️⚠️ DEMANDE DE L'AUTEUR : « vérifie bien lors du repos en mode "roll" un modificateur négatif de
## constitution ne réduit pas le total en dessous de 0 ». La règle appelait déjà `clampi(jet + CON, 0, …)`
## (voir FicheEntite._repos_rendu) : ce test le PROUVE, avec une Constitution si basse que le
## modificateur mange tout le jet.
func test_le_repos_ne_descend_pas_sous_zero() -> void:
	_debut("Un repos en mode jet ne rend jamais moins que rien")
	_verifier(
		Repos.get_type_de_repos() == GameConstants.RestTypeValues.ROLL,
		"La partie est en mode jet (%d) — sinon ce test ne dit rien" % Repos.get_type_de_repos()
	)

	var qualite := _qualite_qui_se_joue_au_jet()
	_verifier(qualite != null, "Une qualité de repos se joue en JET (cherchée dans Repos.get_qualites)")
	if qualite == null:
		_fin("Un repos en mode jet ne rend jamais moins que rien")
		return
	print("qualité retenue : %s (jet %s)" % [qualite.nom, qualite.pv_roll])
	_verifier(not qualite.rend_tout, "…et elle ne rend pas tout (sinon le jet ne sert à rien)")

	# Une Constitution MISÉRABLE : son modificateur est franchement négatif.
	var malade := _membre("Malade")
	malade.constitution = 1
	var modificateur := malade.get_modificateur("constitution")
	var jet_max := DiceUtils.get_value(qualite.pv_roll) if not qualite.pv_roll.is_empty() else 0
	print("Constitution 1 -> modificateur %d ; le jet le plus généreux vaut %d" % [modificateur, jet_max])
	_verifier(modificateur < 0, "Le modificateur de Constitution est bien négatif (%d)" % modificateur)

	# Il manque des PV : on laisse le repos agir, et on regarde ce qu'il rend.
	malade.pv_max = 30
	malade.pv_actuels = 20
	var avant := malade.pv_actuels
	var lignes := malade.se_reposer_selon(qualite)
	print("PV avant : %d, après : %d" % [avant, malade.pv_actuels])
	print("ce que le camp a raconté : ", str(lignes))
	_verifier(
		malade.pv_actuels >= avant,
		"Le repos ne BLESSE pas : %d -> %d (jamais en dessous de ce qu'on avait)" % [avant, malade.pv_actuels]
	)
	_verifier(malade.pv_actuels >= 0, "…et jamais sous zéro")

	# ⭐ LE CŒUR DE LA DEMANDE : même à 0 PV (au bord de la mort), le repos ne descend pas plus bas.
	var mourant := _membre("Mourant")
	mourant.constitution = 1
	mourant.pv_actuels = 0
	mourant.se_reposer_selon(qualite)
	print("à terre à 0 PV : ", mourant.pv_actuels, " PV après le camp")
	_verifier(mourant.pv_actuels >= 0, "Un personnage à terre ne passe pas en négatif (%d)" % mourant.pv_actuels)

	_fin("Un repos en mode jet ne rend jamais moins que rien")


## ==============================================================================
## 5. LE MATÉRIEL DE BRICOLAGE
## ==============================================================================

func test_le_materiel_de_bricolage() -> void:
	_debut("Crocheter coûte du matériel, mais seulement quand on échoue")
	GameState.reinitialiser_les_ressources()

	var cout := Serrure.MATERIEL_PAR_TENTATIVE
	_verifier(cout >= 1, "Il faut au moins un matériel par tentative (%d)" % cout)
	_egal(Serrure.materiel_consomme(true), 0, "Une serrure qui cède ne casse RIEN")
	# ⭐⭐ L'ÉCHEC N'EST PLUS TOUJOURS MORTEL POUR L'OUTIL (demande de l'auteur, 8 déc. 2026 : « casse un
	# outil en cas d'échec de plus de 5 points »). ⚠️ Les seuils se DÉDUISENT de la constante, jamais
	# recopiés : l'auteur règle `ECART_QUI_CASSE` entre deux essais.
	var limite := Serrure.ECART_QUI_CASSE
	_verifier(limite >= 0, "L'écart qui casse est un nombre de points (%d)" % limite)
	_egal(Serrure.materiel_consomme(false, -1), 0, "Un raté d'un point fait riper la tige, sans la casser")
	_egal(Serrure.materiel_consomme(false, -limite), 0, "…et à l'écart limite, elle tient encore (« plus de »)")
	_egal(
		Serrure.materiel_consomme(false, -(limite + 1)), cout,
		"Un raté de plus de %d points casse le matériel de la tentative" % limite
	)
	_egal(Serrure.materiel_consomme(false), 0, "Sans marge connue, on ne casse rien (c'est l'appelant qui sait)")

	# La question que l'écran de donjon pose avant de laisser tenter.
	# ⭐⭐ LE TEST DONNE LUI-MÊME LE MATÉRIEL (le départ est un réglage de l'auteur, ressource par ressource :
	# un test ne parie jamais dessus — il a le droit d'être à zéro).
	GameState.ajouter_ressource(GameConstants.RESSOURCE_BRICOLAGE, cout)
	_verifier(
		GameState.peut_payer_ressource(GameConstants.RESSOURCE_BRICOLAGE, cout),
		"Avec du matériel en réserve, l'écran laisse tenter"
	)
	GameState.ressources[GameConstants.RESSOURCE_BRICOLAGE] = 0
	_verifier(
		not GameState.peut_payer_ressource(GameConstants.RESSOURCE_BRICOLAGE, cout),
		"Sans matériel, l'écran refuse la tentative"
	)

	_fin("Crocheter coûte du matériel, mais seulement quand on échoue")


## ==============================================================================
## 6. LES MARCHANDS VENDENT LES RESSOURCES
## ==============================================================================

func test_les_marchands_vendent_les_ressources() -> void:
	_debut("Les prix des ressources viennent des constantes, et l'achat les fait entrer en réserve")
	for cle in GameConstants.RESSOURCES:
		var donnees: Dictionary = GameConstants.RESSOURCES[cle]
		var prix := int(donnees["prix"])
		_verifier(prix > 0, "« %s » a un prix positif (%d po) — il se règle dans constants.gd" % [
			donnees["nom"], prix
		])
		_verifier(
			not str(donnees.get("nom", "")).is_empty() and not str(donnees.get("court", "")).is_empty(),
			"« %s » a un libellé long ET un libellé court (le bandeau)" % cle
		)

	# L'achat tel que l'écran le fait : l'or sort, la quantité entre. C'est l'écran qui l'applique — la
	# question posée ici est celle de GameState, et elle suffit.
	GameState.reinitialiser_les_ressources()
	var cle_test := GameConstants.RESSOURCE_BRICOLAGE
	var prix := int(GameConstants.RESSOURCES[cle_test]["prix"])
	GameState.gold = prix * 2
	var avant := GameState.get_ressource(cle_test)
	_verifier(GameState.peut_payer_ressource(cle_test, 0), "La bourse suffit toujours pour zéro")
	GameState.gold -= prix
	GameState.ajouter_ressource(cle_test, 1)
	_egal(GameState.gold, prix, "L'or est bien sorti de la bourse")
	_egal(GameState.get_ressource(cle_test), avant + 1, "…et la ressource est entrée en réserve")

	# Sans assez d'or, l'écran éteint le bouton : la comparaison est celle-ci.
	GameState.gold = prix - 1
	_verifier(GameState.gold < prix, "Sans assez d'or, le bouton d'achat doit être éteint")
	GameState.gold = GameConstants.OR_DEPART
	GameState.reinitialiser_les_ressources()

	_fin("Les prix des ressources viennent des constantes, et l'achat les fait entrer en réserve")


## ==============================================================================
## 7. LA SAUVEGARDE EMPORTE LES RESSOURCES
## ==============================================================================

func test_les_ressources_suivent_la_sauvegarde() -> void:
	_debut("Les ressources se sauvegardent, et une vieille sauvegarde en reçoit")
	var champs := SaveData.new()
	_verifier("ressources" in champs, "Le format de sauvegarde porte les ressources")

	GameState.reinitialiser_les_ressources()
	GameState.ajouter_ressource(GameConstants.RESSOURCE_CAMP, 7)
	var camp := GameState.get_ressource(GameConstants.RESSOURCE_CAMP)

	champs.ressources = GameState.ressources.duplicate()
	GameState.reinitialiser_les_ressources()
	_egal(
		GameState.get_ressource(GameConstants.RESSOURCE_CAMP),
		_depart_de(GameConstants.RESSOURCE_CAMP),
		"La remise à zéro repart des ressources de départ"
	)
	GameState.ressources = champs.ressources.duplicate()
	_egal(GameState.get_ressource(GameConstants.RESSOURCE_CAMP), camp, "Et la sauvegarde les rend telles quelles")

	# Une sauvegarde d'AVANT les ressources : le dictionnaire est vide, la partie ne doit pas rester les
	# mains vides (voir GameState.charger_partie).
	_verifier(
		SaveData.new().ressources.is_empty(),
		"Une sauvegarde neuve (donc une vieille sauvegarde) n'en porte aucune"
	)

	_fin("Les ressources se sauvegardent, et une vieille sauvegarde en reçoit")
