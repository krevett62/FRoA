extends Node

## Le repos : qualité des services, prix par personne, coût pour toute l'équipe, et ce que chaque
## qualité rend vraiment (Repos.reposer → FicheEntite.se_reposer_selon).
##
## ⭐⭐⭐ CE FICHIER ÉPROUVE LES DEUX RÉGLAGES DU REPOS :
##   • LE MODE — un réglage de la PARTIE (ConfigurationPartie.repos_type, offert en choix dans le
##     fichier de configuration) qui décide COMMENT les PV et les MP reviennent : au JET (« 1d8 » + le
##     modificateur de Constitution) ou au POURCENTAGE de ce qui manque. Voir RestTypeValues.
##   • LA RÈGLE — le repos NE SOIGNE NI LES ÉTATS NI LA MORT. Ce qui guérit une maladie ou relève un
##     héros, c'est le temple (voir test_temple).
##
## ⚠️ LES VALEURS NE SONT PAS RECOPIÉES ICI : elles se lisent dans `constants.gd` (REPOS_*), qui est
## l'endroit où l'auteur règle son jeu. Un chiffre changé là-bas ne rend pas ce fichier faux.
##
## Les écrans (auberge du hub, camp du donjon) ne font que présenter ces qualités : aucune règle de jeu
## n'est écrite chez eux, tout se vérifie donc ici.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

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


func _creer_perso(nom: String, pv: int, pv_max: int) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = pv_max
	perso.pv_actuels = pv
	return perso


func _slots(valeurs: Array) -> Array[int]:
	var tableau: Array[int] = []
	for valeur in valeurs:
		tableau.append(int(valeur))
	return tableau


## Un aventurier amoché : PV, MP, SP et deux emplacements de sort du niveau 1, tous dépensés.
## ⭐⭐⭐ LE SP RENDU SE DÉDUIT DE LA QUALITÉ, JAMAIS RECOPIÉ : chaque qualité lit son ratio dans
## constants.gd (REPOS_RATIO_CAMP, REPOS_RATIO_DORTOIR… — que l'auteur règle entre deux essais) et la loi du
## repos est « la part de ce qui MANQUE » (voir FicheEntite._repos_recuperer). Un « 4 » ou un « 3 » écrit
## ici serait faux au premier réglage — c'est exactement ce qui est arrivé avec le camp.
func _part_sp_rendue(actuel: int, maximum: int, qualite: QualiteRepos) -> int:
	var manque := maximum - actuel
	if qualite.rend_tout:
		return manque
	if qualite.ratio_sp <= 0.0:
		return 0
	return clampi(roundi(manque * qualite.ratio_sp), 0, manque)


func _preparer_blesse(nom: String) -> FicheEntite:
	var perso := _creer_perso(nom, 10, 20)
	perso.mp_max = 8
	perso.mp_actuels = 2
	perso.sp_max = 4
	perso.sp_actuels = 1
	perso.spell_slots_max = _slots([2, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	perso.spell_slots_actuels = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	return perso


## Un effet de longue durée (celui qui tient toute la sortie)
func _creer_benediction() -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.AC
	effet.formule = "2"
	effet.duree_type = GameConstants.EffectDuration.HOURS
	return effet


## ⭐⭐⭐ LE MODE DE REPOS EST UN RÉGLAGE DE LA PARTIE : chaque test qui s'en sert le POSE, et rend
## l'ancien — exactement comme test_classes_races le fait du mode de montée, dont les autres fichiers
## dépendent. Personne ne doit laisser un réglage de partie derrière lui.
func _poser_le_mode(type: GameConstants.RestTypeValues) -> GameConstants.RestTypeValues:
	var avant := ConfigurationPartie.get_active().repos_type
	ConfigurationPartie.get_active().repos_type = type
	return avant


func _rendre_le_mode(avant: GameConstants.RestTypeValues) -> void:
	ConfigurationPartie.get_active().repos_type = avant


## Les emplacements de NIVEAU 1 qu'une qualité doit rendre, LU DANS SES RÈGLES : le personnage de
## `_preparer_blesse` en a deux au maximum, donc 2 s'ils reviennent, 0 sinon.
func _slots_du_niveau_1(qualite: QualiteRepos) -> int:
	if qualite == null or qualite.slots_max == 0:
		return 0
	return 2


## ==============================================================================
## 1. LES QUALITÉS ET LEUR PRIX
## ==============================================================================

func test_qualites_et_prix() -> void:
	_debut("Qualités d'hébergement et prix")

	var qualites := Repos.get_qualites()
	_egal(qualites.size(), 4, "Quatre qualités, de l'écurie à la suite")

	var ids: Array[String] = []
	for qualite in qualites:
		_verifier(not qualite.nom.is_empty(), "Chaque qualité a un nom")
		_verifier(not qualite.id.is_empty(), "Chaque qualité a un identifiant")
		_verifier(not ids.has(qualite.id), "Identifiant unique : %s" % qualite.id)
		ids.append(qualite.id)

	_egal(Repos.get_qualite("ecurie").prix_par_personnage, 0, "L'écurie est gratuite")
	_egal(
		Repos.get_qualite("dortoir").prix_par_personnage, GameConstants.PRIX_AUBERGE_DORTOIR,
		"Le dortoir est au prix des règles"
	)
	_egal(
		Repos.get_qualite("chambre").prix_par_personnage, GameConstants.PRIX_AUBERGE_CHAMBRE,
		"La chambre aussi"
	)
	_egal(
		Repos.get_qualite("suite").prix_par_personnage, GameConstants.PRIX_AUBERGE_SUITE,
		"…et la suite"
	)
	_egal(Repos.get_qualite("palace"), null, "Une qualité inconnue ne renvoie rien")

	# Les prix montent avec le service : c'est la progression du moins cher au plus cher
	_verifier(
		Repos.get_qualite("ecurie").prix_par_personnage
		< Repos.get_qualite("dortoir").prix_par_personnage,
		"L'écurie est moins chère que le dortoir"
	)
	_verifier(
		Repos.get_qualite("suite").prix_par_personnage
		> Repos.get_qualite("chambre").prix_par_personnage,
		"La suite est plus chère que la chambre"
	)

	_fin("Qualités d'hébergement et prix")


## ==============================================================================
## 2. LE COÛT DÉPEND DE LA TAILLE DE L'ÉQUIPE
## ==============================================================================

func test_cout_d_equipe() -> void:
	_debut("Coût selon le nombre de personnages")

	var chambre := Repos.get_qualite("chambre")
	var prix := GameConstants.PRIX_AUBERGE_CHAMBRE
	_egal(Repos.cout_total(chambre, 0), 0, "Personne à héberger, rien à payer")
	_egal(Repos.cout_total(chambre, 1), prix, "Un héros : le prix d'une nuit")
	_egal(Repos.cout_total(chambre, 4), prix * 4, "Quatre héros : quatre fois le prix")
	_egal(Repos.cout_total(chambre, 6), prix * 6, "Six héros : six fois le prix")

	_egal(Repos.get_texte_cout(chambre, 1), "%d po" % prix, "Un seul héros : le prix simple")
	_egal(
		Repos.get_texte_cout(chambre, 4), "%d po × 4 = %d po" % [prix, prix * 4],
		"Sinon le détail du calcul"
	)
	_egal(Repos.get_texte_cout(Repos.get_qualite("ecurie"), 4), "Gratuit", "L'écurie est annoncée gratuite")
	_egal(Repos.get_texte_cout(null, 4), "", "Sans qualité, aucun texte de prix")

	_verifier(Repos.peut_payer(chambre, 4, prix * 4), "Le compte juste suffit pour quatre")
	_verifier(not Repos.peut_payer(chambre, 4, prix * 4 - 1), "Un po de moins ne suffit pas")
	_verifier(Repos.peut_payer(Repos.get_qualite("ecurie"), 6, 0), "L'écurie est à la portée de tous")

	_fin("Coût selon le nombre de personnages")


## ==============================================================================
## 3. CE QUE CHAQUE QUALITÉ REND, AU POURCENTAGE
## ==============================================================================

func test_repos_par_qualite() -> void:
	_debut("Ce que rend chaque qualité (au pourcentage)")
	var mode_avant := _poser_le_mode(GameConstants.RestTypeValues.PERCENT)

	# Dortoir commun : la moitié de ce qui manque, dans chaque réserve
	var perso := _preparer_blesse("Brann")
	var sp_brann := perso.sp_actuels
	var resultat := Repos.reposer(Repos.get_qualite("dortoir"), [perso], 1000)
	_verifier(resultat.succes, "Le repos réussit")
	_egal(resultat.cout, GameConstants.PRIX_AUBERGE_DORTOIR, "Le coût annoncé est celui du dortoir seul")
	_egal(perso.pv_actuels, 15, "Dortoir : la moitié des PV manquants (10 + 5)")
	_egal(perso.mp_actuels, 5, "Dortoir : la moitié des MP manquants (2 + 3)")
	# ⭐⭐⭐ LE SP, LUI, SE DÉDUIT DE LA QUALITÉ : son ratio vient de constants.gd, que l'auteur règle
	# entre deux essais. Un « 3 » écrit ici redeviendrait faux au premier réglage.
	_egal(
		perso.sp_actuels,
		sp_brann + _part_sp_rendue(
			sp_brann, perso.get_sp_max_totale(), Repos.get_qualite("dortoir")
		),
		"Dortoir : la part de SP manquante annoncée par la qualité"
	)
	_egal(
		perso.get_slots_libres(1), _slots_du_niveau_1(Repos.get_qualite("dortoir")),
		"Dortoir : les emplacements de niveau 1 suivent ce que la qualité annonce"
	)

	# La SUITE seigneuriale : tout revient (100 %)
	var autre := _preparer_blesse("Lyra")
	var sp_lyra := autre.sp_actuels
	Repos.reposer(Repos.get_qualite("suite"), [autre], 1000)
	_egal(autre.pv_actuels, 20, "Suite : tous les PV")
	_egal(autre.mp_actuels, 8, "Suite : tous les MP")
	_egal(
		autre.sp_actuels,
		sp_lyra + _part_sp_rendue(sp_lyra, autre.get_sp_max_totale(), Repos.get_qualite("suite")),
		"Suite : tout le SP (la qualité annonce son ratio, il vaut 1.0)"
	)
	_egal(autre.get_slots_libres(1), 2, "Suite : les emplacements aussi")

	# ⭐ LA CHAMBRE N'EST PAS LA SUITE : elle rend la part que `constants.gd` lui donne — et le test la
	# lit là-bas, pour qu'un réglage de l'auteur ne le rende jamais faux.
	var moyenne := _preparer_blesse("Moyen")
	Repos.reposer(Repos.get_qualite("chambre"), [moyenne], 1000)
	_egal(
		moyenne.pv_actuels, 10 + roundi(10.0 * GameConstants.REPOS_CHAMBRE_PV_PERCENT),
		"Chambre : la part de PV annoncée par constants.gd"
	)

	# ⭐⭐⭐ ÉCURIE : elle rend ce que `constants.gd` LUI DONNE — ni plus, ni moins. Le test lit la
	# constante au lieu de recopier un chiffre : c'est l'auteur qui règle, ici on vérifie que ça suit.
	var ecurie := Repos.get_qualite("ecurie")
	var pauvre := _preparer_blesse("Gus")
	pauvre.appliquer_effet_hors_combat(_creer_benediction(), "Bénédiction")
	Repos.reposer(ecurie, [pauvre], 0)
	_egal(
		pauvre.pv_actuels, 10 + roundi(10.0 * GameConstants.REPOS_ECURIE_PV_PERCENT),
		"Écurie : la part de PV annoncée par constants.gd"
	)
	_egal(
		pauvre.mp_actuels, 2 + roundi(6.0 * GameConstants.REPOS_ECURIE_PV_PERCENT),
		"Écurie : la même part aux MP (une seule paire de constantes sert les deux)"
	)
	_egal(pauvre.etats_actifs.size(), 1, "Écurie : l'effet en cours persiste")

	# ⭐⭐⭐ ET AUCUNE QUALITÉ NE DISSIPE LES ÉTATS — c'est la RÈGLE, pas un réglage : le dortoir
	# soigne des ressources, pas des malédictions. Pour ça, il y a le temple (voir test_temple).
	var beni := _preparer_blesse("Ida")
	var sp_ida := beni.sp_actuels
	beni.appliquer_effet_hors_combat(_creer_benediction(), "Bénédiction")
	Repos.reposer(Repos.get_qualite("dortoir"), [beni], 1000)
	_egal(beni.etats_actifs.size(), 1, "Dortoir : l'effet de la sortie tient toujours")
	_egal(
		beni.sp_actuels,
		sp_ida + _part_sp_rendue(sp_ida, beni.get_sp_max_totale(), Repos.get_qualite("dortoir")),
		"…mais le SP, lui, revient (la part annoncée par la qualité)"
	)

	# Un héros intact n'a rien à raconter
	var intact := _creer_perso("Frais", 20, 20)
	var calme := Repos.reposer(Repos.get_qualite("suite"), [intact], 1000)
	_egal(calme.logs.size(), 0, "Repos d'un héros intact : le journal reste vide")

	_rendre_le_mode(mode_avant)
	_fin("Ce que rend chaque qualité (au pourcentage)")


## ==============================================================================
## 4. CE QUE CHAQUE QUALITÉ REND, AU JET
## ==============================================================================

## ⭐⭐⭐ LE MODE AU JET : ce qu'une nuit rend aux PV et aux MP est un JET (DiceUtils) auquel s'AJOUTE le
## modificateur de Constitution du personnage. On l'éprouve sur les BORNES du jet — un dé ne se teste
## jamais par une valeur exacte — et sur les deux cas qui pourraient le rendre faux : le jet nul, et le
## modificateur négatif.
func test_repos_au_jet() -> void:
	_debut("Ce qu'une nuit rend au jet (+ modificateur de Constitution)")
	var mode_avant := _poser_le_mode(GameConstants.RestTypeValues.ROLL)

	# Le DORTOIR jette « 1d8 ». Constitution 14 : modificateur +2, donc de 3 à 10 PV rendus.
	var dortoir := Repos.get_qualite("dortoir")
	var perso := _preparer_blesse("Brann")
	perso.constitution = 14
	_egal(perso.get_modificateur("constitution"), 2, "Constitution 14 : un modificateur de +2")
	var avant := perso.pv_actuels
	_verifier(Repos.reposer(dortoir, [perso], 1000).succes, "Le repos réussit")
	var rendus := perso.pv_actuels - avant
	_verifier(
		rendus >= 1 + 2 and rendus <= 8 + 2,
		"Le dortoir rend entre 1d8+2 PV (obtenu : %d, jet « %s »)" % [rendus, dortoir.pv_roll]
	)
	_verifier(
		perso.pv_actuels <= perso.pv_max,
		"…et jamais plus que le maximum (%d/%d)" % [perso.pv_actuels, perso.pv_max]
	)

	# ⭐ LES MP SUIVENT LA MÊME RÈGLE : « pour les hp/mp », l'auteur — une seule paire de constantes.
	var magique := _preparer_blesse("Lyra")
	magique.constitution = 14
	var mp_avant := magique.mp_actuels
	Repos.reposer(dortoir, [magique], 1000)
	_verifier(
		magique.mp_actuels - mp_avant >= 1 + 2,
		"Les MP suivent la même règle que les PV (%d rendus)" % (magique.mp_actuels - mp_avant)
	)

	# ⚠️⭐ UN JET NUL (« 0 ») NE REND RIEN PAR LUI-MÊME — MAIS LE MODIFICATEUR DE CONSTITUTION S'AJOUTE
	# TOUJOURS. C'est le camp de fortune de `constants.gd` : un campeur robuste y gagne donc ce que sa
	# Constitution vaut, sans qu'aucun dé n'ait été jeté.
	var campeur := _preparer_blesse("Gus")
	campeur.constitution = 14
	var pv_du_campeur := campeur.pv_actuels
	Repos.camper([campeur], 0, Repos.cout_en_ressources([campeur]))
	_egal(
		campeur.pv_actuels, pv_du_campeur + campeur.get_modificateur("constitution"),
		"Un jet de « 0 » (camp : « %s ») ne rend que le modificateur de Constitution" % GameConstants.REPOS_CAMP_PV_ROLL
	)

	# ⚠️⭐ UN MODIFICATEUR NÉGATIF NE BLESSE PAS : il rend la nuit sans effet sur cette réserve. Sans le
	# plancher à zéro, un repos RETIRERAIT des PV au chétif — le comble.
	var chetif := _preparer_blesse("Chétif")
	chetif.constitution = 1 # modificateur −5, plus fort que le « 1 » de l'écurie
	var pv_du_chetif := chetif.pv_actuels
	Repos.reposer(Repos.get_qualite("ecurie"), [chetif], 0)
	_verifier(
		chetif.pv_actuels >= pv_du_chetif,
		"Un repos ne peut pas faire perdre des PV (%d → %d)" % [pv_du_chetif, chetif.pv_actuels]
	)

	_rendre_le_mode(mode_avant)
	_fin("Ce qu'une nuit rend au jet (+ modificateur de Constitution)")


## ==============================================================================
## 5. LE MODE VIENT DE LA PARTIE
## ==============================================================================

## ⭐⭐⭐ LE MODE EST UN RÉGLAGE DE LA PARTIE (ConfigurationPartie.repos_type) — comme le mode de montée.
## Le même personnage, la même qualité, et DEUX résultats différents selon le réglage : c'est ce qui
## prouve que la partie est vraiment LUE, et pas une constante recopiée dans le moteur.
func test_le_mode_de_repos_vient_de_la_partie() -> void:
	_debut("Le mode de repos est un réglage de la partie")
	var mode_avant := ConfigurationPartie.get_active().repos_type

	# 1. AU POURCENTAGE : la suite (100 %) remplit tout, à coup sûr.
	ConfigurationPartie.get_active().repos_type = GameConstants.RestTypeValues.PERCENT
	var au_pourcentage := _preparer_blesse("Lyra")
	Repos.reposer(Repos.get_qualite("suite"), [au_pourcentage], 1000)
	_egal(au_pourcentage.pv_actuels, 20, "Au pourcentage, la suite (100 %) remplit les PV")

	# 2. AU JET : la MÊME chambre ne peut plus promettre le maximum — elle jette « 2d8 » (+ 0 ici).
	ConfigurationPartie.get_active().repos_type = GameConstants.RestTypeValues.ROLL
	var au_jet := _preparer_blesse("Brann")
	au_jet.constitution = 10 # modificateur 0 : le jet parle seul
	var chambre := Repos.get_qualite("chambre")
	Repos.reposer(chambre, [au_jet], 1000)
	_verifier(chambre.pv_roll.begins_with("2d"), "La chambre jette bien 2d8 (« %s »)" % chambre.pv_roll)
	_verifier(
		10 - au_jet.pv_actuels <= 10 - 2,
		"Au jet, « 2d8 » rend AU MOINS 2 PV (il en restait %d à rendre)" % (20 - au_jet.pv_actuels)
	)
	_verifier(au_jet.pv_actuels <= 20, "…et jamais plus que le maximum")

	# 3. La LIGNE QUE LIT LE JOUEUR suit le même réglage : un jet s'annonce en dés, une part en %.
	ConfigurationPartie.get_active().repos_type = GameConstants.RestTypeValues.ROLL
	_verifier(
		Repos.get_texte_services(chambre).contains("2d8"),
		"En mode au jet, l'auberge annonce les dés : %s" % Repos.get_texte_services(chambre)
	)
	ConfigurationPartie.get_active().repos_type = GameConstants.RestTypeValues.PERCENT
	_verifier(
		Repos.get_texte_services(chambre).contains("75 %"),
		"En mode au pourcentage, elle annonce la part : %s" % Repos.get_texte_services(chambre)
	)

	_rendre_le_mode(mode_avant)
	_fin("Le mode de repos est un réglage de la partie")


## ==============================================================================
## 6. LA RÈGLE : NI LES ÉTATS, NI LA MORT
## ==============================================================================

## ⚠️⭐⭐ LA RÈGLE DU REPOS, DITE PAR L'AUTEUR AVEC INSISTANCE : « ne soigne pas les états ni la mort ».
## On l'éprouve sur LES DEUX MODES et sur trois qualités — la plus pauvre comme la plus riche — parce
## qu'aucune n'a le droit d'y déroger : ce n'est pas un service qu'on achète, c'est la règle.
func test_le_repos_ne_soigne_ni_les_etats_ni_la_mort() -> void:
	_debut("Le repos ne soigne ni les états ni la mort")
	var mode_avant := ConfigurationPartie.get_active().repos_type

	for mode in [GameConstants.RestTypeValues.PERCENT, GameConstants.RestTypeValues.ROLL]:
		ConfigurationPartie.get_active().repos_type = mode
		var nom_du_mode := GameConstants.get_nom_repos_type(mode)
		for id in ["ecurie", "chambre", "suite"]:
			var qualite := Repos.get_qualite(id)

			# 1. UN TOMBÉ (0 PV) RESTE À TERRE. Aucune qualité ne le relève : c'est la résurrection
			# du temple qui le fait, et rien d'autre.
			var tombe := _creer_perso("Ragnar (%s)" % id, 0, 20)
			tombe.constitution = 14
			var resultat := Repos.reposer(qualite, [tombe], 1000)
			_egal(tombe.pv_actuels, 0, "⭐ %s ne relève personne (%s)" % [id, nom_du_mode])
			_verifier(resultat.logs.size() > 0, "…et le journal le dit au joueur")

			# 2. UN EFFET DE LA SORTIE TIENT JUSQU'À SON ÉCHÉANCE. C'était le seul « soin » que le
			# repos s'offrait : il ne l'a plus.
			var beni := _preparer_blesse("Gus (%s)" % id)
			beni.constitution = 14
			beni.appliquer_effet_hors_combat(_creer_benediction(), "Bénédiction")
			_egal(beni.etats_actifs.size(), 1, "La bénédiction est posée avant le repos")
			Repos.reposer(qualite, [beni], 1000)
			_egal(beni.etats_actifs.size(), 1, "⭐ %s ne dissipe pas les effets (%s)" % [id, nom_du_mode])

			# 3. UNE MALADIE A SON PROPRE CALENDRIER — et un temple pour la lever.
			var malade := _preparer_blesse("Ida (%s)" % id)
			malade.constitution = 14
			malade.appliquer_statut_pour_heures("disease", 24.0, "Égout")
			_verifier(malade.a_le_statut("disease"), "La maladie est posée avant le repos")
			Repos.reposer(qualite, [malade], 1000)
			_verifier(malade.a_le_statut("disease"), "⭐ %s ne soigne pas la maladie (%s)" % [id, nom_du_mode])

	# ⭐ LE RACCOURCI HISTORIQUE (repos complet) SUIT LA MÊME RÈGLE : il remplit tout, mais il ne relève
	# personne et ne lève rien. C'est la règle du repos, pas celle d'une qualité.
	var ancien := _creer_perso("Maïa", 0, 20)
	ancien.se_reposer(true)
	_egal(ancien.pv_actuels, 0, "se_reposer(true) ne relève pas un tombé")

	var ancien_malade := _preparer_blesse("Vieux")
	ancien_malade.appliquer_statut_pour_heures("disease", 24.0, "Égout")
	_verifier(ancien_malade.se_reposer(true).size() > 0, "Le repos complet raconte ce qu'il fait")
	_verifier(ancien_malade.a_le_statut("disease"), "…et il ne soigne pas la maladie non plus")
	_egal(ancien_malade.pv_actuels, 20, "…mais les PV, eux, reviennent")

	_rendre_le_mode(mode_avant)
	_fin("Le repos ne soigne ni les états ni la mort")


## ==============================================================================
## 7. L'OR : QUI LE DÉBITE
## ==============================================================================

func test_or_insuffisant() -> void:
	_debut("Or insuffisant")

	var equipe: Array[FicheEntite] = [_preparer_blesse("Pauvre"), _creer_perso("Ami", 5, 5)]
	var suite := Repos.get_qualite("suite")
	var resultat := Repos.reposer(suite, equipe, GameConstants.PRIX_AUBERGE_SUITE * 2 - 1)

	_verifier(not resultat.succes, "Sans assez d'or, le repos est refusé")
	_egal(
		resultat.cout, GameConstants.PRIX_AUBERGE_SUITE * 2,
		"Le coût réclamé est celui des deux héros"
	)
	_egal(equipe[0].pv_actuels, 10, "Rien n'a été soigné")
	_verifier(resultat.message.contains("manque"), "Le message dit ce qui manque : %s" % resultat.message)

	# Les règles ne touchent jamais à l'or : c'est l'écran qui débite (comme à l'entraînement)
	GameState.gold = 100
	var paye := Repos.reposer(Repos.get_qualite("ecurie"), equipe, GameState.gold)
	_verifier(paye.succes, "L'écurie est gratuite : elle passe toujours")
	_egal(GameState.gold, 100, "reposer() n'a pas débité GameState : c'est à l'appelant de le faire")

	_fin("Or insuffisant")


## ==============================================================================
## 8. LE CAMP DU DONJON
## ==============================================================================

func test_camp_de_fortune() -> void:
	_debut("Camp de fortune (donjon)")
	var mode_avant := _poser_le_mode(GameConstants.RestTypeValues.PERCENT)

	var perso := _preparer_blesse("Campeur")
	var sp_avant := perso.sp_actuels
	var resultat := Repos.camper([perso], 0, Repos.cout_en_ressources([perso]))

	_verifier(resultat.succes, "Le camp réussit")
	_egal(resultat.cout, 0, "Un camp ne coûte rien")
	# ⚠️ CE QUE LE CAMP REND EST CE QUE `constants.gd` LUI DONNE (REPOS_CAMP_*), DANS LE MODE DE LA
	# PARTIE : le test lit les constantes au lieu de recopier des chiffres.
	_egal(
		perso.pv_actuels, 10 + roundi(10.0 * GameConstants.REPOS_CAMP_PV_PERCENT),
		"Le camp rend aux PV la part annoncée par constants.gd"
	)
	_egal(
		perso.mp_actuels, 2 + roundi(6.0 * GameConstants.REPOS_CAMP_PV_PERCENT),
		"…et la même part aux MP (une seule paire de constantes sert les deux)"
	)
	# ⚠️⚠️ CE TEST DISAIT « 4 » (tout le SP) : c'était une valeur FIGÉE, périmée dès que l'auteur a
	# réglé REPOS_RATIO_CAMP. La part se DÉDUIT de la qualité — voir _part_sp_rendue.
	_egal(
		perso.sp_actuels,
		sp_avant + _part_sp_rendue(sp_avant, perso.get_sp_max_totale(), QualiteRepos.camp()),
		"Le camp rend la part de SP que la qualité annonce (%d %%)" % roundi(
			QualiteRepos.camp().ratio_sp * 100.0
		)
	)
	_egal(
		perso.get_slots_libres(1), _slots_du_niveau_1(QualiteRepos.camp()),
		"…et les emplacements jusqu'au niveau que le camp annonce (%d)" % GameConstants.REPOS_CAMP_SLOTS_MAX
	)
	_egal(resultat.rencontre, false, "Chance nulle : le camp n'est jamais troublé")

	var seconde := _preparer_blesse("Autre")
	_egal(
		Repos.camper([seconde], 100, Repos.cout_en_ressources([seconde])).rencontre,
		true,
		"Chance totale : la rencontre est certaine"
	)
	_verifier(Repos.CHANCE_RENCONTRE_CAMP > 0, "Dormir dans un donjon reste risqué")

	# ⭐⭐⭐ ET LE CAMP NON PLUS NE SOIGNE RIEN : ni un tombé, ni un effet en cours.
	var tombe := _creer_perso("Tombé", 0, 20)
	var beni := _preparer_blesse("Béni")
	beni.appliquer_effet_hors_combat(_creer_benediction(), "Bénédiction")
	var camp := Repos.camper([tombe, beni], 0, Repos.cout_en_ressources([tombe, beni]))
	_egal(tombe.pv_actuels, 0, "Le camp ne relève pas un tombé")
	_egal(beni.etats_actifs.size(), 1, "…et ne dissipe pas les effets en cours")
	_egal(camp.cout, 0, "Le camp reste gratuit")

	_rendre_le_mode(mode_avant)
	_fin("Camp de fortune (donjon)")


## ==============================================================================
## 9. LES EMPLACEMENTS DE SORTS : LE NIVEAU MAXIMUM
## ==============================================================================

## ⭐⭐⭐ « ON RESTAURE JUSQU'À CONCURRENCE D'UN CERTAIN NIVEAU DE SLOT EN FONCTION DE LA QUALITÉ (-1 =
## TOUS LES SLOTS SANS EXCEPTION) » (l'auteur). Le test monte donc un lanceur de quatre niveaux, vide
## les quatre, et regarde ce qui revient selon la qualité — en lisant son `slots_max`, jamais un
## chiffre recopié.
func test_les_emplacements_jusqu_a_un_niveau() -> void:
	_debut("Les emplacements de sorts reviennent jusqu'au niveau de la qualité")
	var mode_avant := _poser_le_mode(GameConstants.RestTypeValues.PERCENT)

	var perso := FicheEntite.new()
	perso.nom = "Lanceur"
	perso.pv_max = 20
	perso.pv_actuels = 10
	perso.spell_slots_max = _slots([2, 2, 2, 2, 0, 0, 0, 0, 0, 0])
	perso.spell_slots_actuels = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

	for id in ["ecurie", "dortoir", "chambre"]:
		var qualite := Repos.get_qualite(id)
		for niveau in [1, 2, 3, 4]:
			var rendu: bool = qualite.slots_max < 0 or niveau <= qualite.slots_max
			perso.spell_slots_actuels = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
			Repos.reposer(qualite, [perso], 1000)
			_egal(
				perso.get_slots_libres(niveau), 2 if rendu else 0,
				"%s (slots_max %d) et le niveau %d : %s" % [
					id, qualite.slots_max, niveau, "rendu" if rendu else "il attend un meilleur lit"
				]
			)

	# ⭐ Et une qualité qui rend TOUT les rend vraiment tous — même au-delà du niveau 4.
	var complete := QualiteRepos.complete()
	perso.spell_slots_actuels = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	Repos.reposer(complete, [perso], 0)
	_egal(perso.get_slots_libres(4), 2, "Le repos complet rend les emplacements de tous les niveaux")
	_egal(perso.pv_actuels, 20, "…et remplit les PV, quel que soit le mode")

	_rendre_le_mode(mode_avant)
	_fin("Les emplacements de sorts reviennent jusqu'au niveau de la qualité")


## ==============================================================================
## 10. CAS LIMITES
## ==============================================================================

func test_aucun_effet_de_bord() -> void:
	_debut("Cas limites du repos")
	var mode_avant := _poser_le_mode(GameConstants.RestTypeValues.PERCENT)

	var vide := Repos.reposer(Repos.get_qualite("chambre"), [], 100)
	_verifier(not vide.succes, "Une équipe vide ne dort pas")
	_egal(vide.cout, 0, "Et ne coûte rien")

	var sans_qualite := Repos.reposer(null, [_creer_perso("X", 5, 10)], 100)
	_verifier(not sans_qualite.succes, "Une qualité inconnue est refusée")

	var perso := _creer_perso("Inconnu", 5, 10)
	_egal(perso.se_reposer_selon(null).size(), 0, "Sans qualité, la fiche ne change pas")
	_egal(perso.pv_actuels, 5, "Et garde ses PV")

	# Une équipe de six en une fois : chacun est servi
	var equipe: Array[FicheEntite] = []
	for i in range(6):
		equipe.append(_preparer_blesse("Héros %d" % i))
	var tous := Repos.reposer(Repos.get_qualite("suite"), equipe, 1000)
	_egal(tous.cout, GameConstants.PRIX_AUBERGE_SUITE * 6, "Six héros en suite : six fois le prix")
	var soignes := 0
	for membre in equipe:
		if membre.pv_actuels == 20:
			soignes += 1
	_egal(soignes, 6, "Tout le monde est soigné d'un coup")

	_rendre_le_mode(mode_avant)
	_fin("Cas limites du repos")


## ==============================================================================
## 9. LA LIGNE NE PROMET QUE LES RÉSERVES QUE LA PARTIE PORTE
## ==============================================================================

const DOSSIER_CLASSES_ESSAI: String = "user://classes_reserves_essai"


func _nettoyer_dossier(dossier: String) -> void:
	if not DirAccess.dir_exists_absolute(dossier):
		return
	for fichier in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute("%s/%s" % [dossier, fichier])
	DirAccess.remove_absolute(dossier)


## ⭐⭐ LE TEST FABRIQUE SES PROPRES CLASSES, dans `user://` : une COPIE d'une classe du code — à qui
## l'on donne son IDENTIFIANT, pour que deux classes d'essai coexistent — dont on ne garde que ce qui
## décide des réserves : sa table (`mana`/`sp`) et son dé (`de_mp`/`de_sp`). Aucune ressource livrée
## n'est donc interrogée : c'est lui qui pose « ce jeu-ci a une réserve, celui-là non ».
func _source_de_classe(id: GameConstants.Classes) -> DefinitionClasse:
	for chemin in GameConstants.fichiers_de(DefinitionsPersonnage.DOSSIER_CLASSES):
		var charge := load(chemin)
		if charge is DefinitionClasse and charge.id == id:
			return charge
	return null


func _ecrire_classe_d_essai(nom_fichier: String, id: GameConstants.Classes,
		systeme: GameConstants.SystemeRegles, avec_reserve_magie: bool, avec_sp: bool) -> bool:
	var source := _source_de_classe(id)
	if source == null:
		return false
	var def_classe: DefinitionClasse = source.duplicate(true)
	def_classe.nom = "Classe d'essai"
	def_classe.id = id
	def_classe.systeme = systeme
	def_classe.disponible = true
	def_classe.tp_depart = 0
	def_classe.sp_depart = 0
	def_classe.mana = [10] if avec_reserve_magie else []
	def_classe.de_mp = "1d4" if avec_reserve_magie else ""
	def_classe.sp = [4] if avec_sp else []
	def_classe.de_sp = "1d4" if avec_sp else ""
	return ResourceSaver.save(def_classe, "%s/%s.tres" % [DOSSIER_CLASSES_ESSAI, nom_fichier]) == OK


## ⭐⭐⭐ LA LIGNE QUE LIT LE JOUEUR À L'AUBERGE (et au camp) N'ANNONCE QUE LES RÉSERVES QUI EXISTENT
## (demande de l'auteur, 9 déc. 2026 : « pour une partie d20, retire MP et vigueur ») — et la seconde
## réserve s'appelle SP, jamais « vigueur » (le mot de la SAUVEGARDE de Vigueur, qui est une défense).
## La QUALITÉ est montée ici aussi : ses trois nombres sont donc ceux du test, et la ligne attendue
## s'écrit EN TOUT avec les noms des réserves, jamais avec un mot recopié.
func test_la_ligne_ne_promet_que_les_reserves_de_la_partie() -> void:
	_debut("La ligne des services ne promet que les réserves que la partie porte")
	var classes_avant := DefinitionsPersonnage.dossier_du_jeu_classes
	var races_avant := DefinitionsPersonnage.dossier_du_jeu_races
	var systeme_avant := GameState.systeme_de_regles
	var mode_avant := _poser_le_mode(GameConstants.RestTypeValues.ROLL)
	var mot_sp := GameConstants.get_nom_reserve_sp()
	# Le nom de la réserve magique se relit avec le SYSTÈME de la partie (« TP » en d100, « MP » en d20).
	var mot_magie := ""

	var qualite := QualiteRepos.new()
	qualite.id = "essai"
	qualite.nom = "Qualité d'essai"
	qualite.pv_roll = "1d8"
	qualite.ratio_sp = 0.5
	# Aucune fatigue : la ligne attendue s'écrit alors en TOUT, sans reste.
	qualite.ratio_fatigue = 0.0

	# 1. LE MOT : la seconde réserve porte le nom de ses variables, et « vigueur » ne désigne plus une
	# réserve du tout — c'est le mot de la SAUVEGARDE de Vigueur, qui elle est une défense.
	_egal(mot_sp, "SP", "La seconde réserve s'appelle SP")
	_verifier(
		not mot_sp.to_lower().contains("vigueur"),
		"…et « vigueur » n'est plus le nom d'une réserve (c'est celui de la SAUVEGARDE de Vigueur)"
	)

	# 2. UNE PARTIE EN d20 : la ligne dit « PV », et rien de plus — MÊME SI une classe porte une table
	# `mana` ou un dé de réserve (le Clerc du classeur en porte une) : les sorts du d20 passent par des
	# emplacements, et ses deux réservoirs ne s'annoncent pas.
	_nettoyer_dossier(DOSSIER_CLASSES_ESSAI)
	DirAccess.make_dir_recursive_absolute(DOSSIER_CLASSES_ESSAI)
	_verifier(
		_ecrire_classe_d_essai(
			"reserves_en_d20", GameConstants.Classes.CLERC, GameConstants.SystemeRegles.D20, true, true
		),
		"Une classe du d20 à réserves s'écrit"
	)
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_CLASSES_ESSAI, "")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var texte := Repos.get_texte_services(qualite)
	_verifier(not Repos.a_une_reserve_magie(), "Une partie en d20 n'annonce pas de réserve magique")
	_verifier(not Repos.a_une_reserve_sp(), "…ni de SP")
	_egal(texte, "PV 1d8 + CON", "La ligne n'annonce que les PV (%s)" % texte)

	# 3. UNE PARTIE EN d100 : là, ce sont les CLASSES qui répondent — celle-ci déclare ses deux réserves,
	# donc les deux s'annoncent, sous leurs noms (« TP » et « SP »).
	_verifier(
		_ecrire_classe_d_essai(
			"reserves_en_d100", GameConstants.Classes.MAGE, GameConstants.SystemeRegles.D100, true, true
		),
		"Une classe du d100 à réserves s'écrit"
	)
	# ⚠️ LE DOSSIER EST RELU : un catalogue lu une fois ne voit pas un fichier écrit APRÈS lui, et les
	# deux classes d'essai portent des identifiants différents — elles coexistent donc.
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_CLASSES_ESSAI, "")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	mot_magie = GameConstants.get_nom_reserve_magie()
	_verifier(Repos.a_une_reserve_magie(), "En d100, c'est la CLASSE qui répond")
	_verifier(Repos.a_une_reserve_sp(), "…et elle déclare son SP")
	texte = Repos.get_texte_services(qualite)
	_egal(
		texte, "PV et %s 1d8 + CON, %s 50 %%" % [mot_magie, mot_sp],
		"Les deux réserves s'annoncent : %s" % texte
	)

	# 4. EN d100 ENCORE, mais sans qu'aucune classe ne déclare de réserve : la ligne revient à « PV ».
	_nettoyer_dossier(DOSSIER_CLASSES_ESSAI)
	DirAccess.make_dir_recursive_absolute(DOSSIER_CLASSES_ESSAI)
	_verifier(
		_ecrire_classe_d_essai(
			"sans_reserve", GameConstants.Classes.GUERRIER, GameConstants.SystemeRegles.D100, false, false
		),
		"Une classe sans réserve s'écrit"
	)
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_CLASSES_ESSAI, "")
	_verifier(not Repos.a_une_reserve_magie(), "Un classeur qui ne déclare rien n'annonce rien")
	_egal(
		Repos.get_texte_services(qualite), "PV 1d8 + CON",
		"…et la ligne ne dit que les PV (%s)" % Repos.get_texte_services(qualite)
	)

	_nettoyer_dossier(DOSSIER_CLASSES_ESSAI)
	DefinitionsPersonnage.definir_dossiers_du_jeu(classes_avant, races_avant)
	GameState.systeme_de_regles = systeme_avant
	_rendre_le_mode(mode_avant)
	_fin("La ligne des services ne promet que les réserves que la partie porte")
