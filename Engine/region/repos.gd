class_name Repos

## Le repos : quelles qualités existent, ce qu'elles coûtent et ce qu'elles rendent.
## LES SEUILS SONT ICI ; les prix et les ratios sont dans `GameConstants` (PRIX_AUBERGE_*, REPOS_*).
##
## L'auberge (Scenes/Hub/inn_screen.gd) et le camp du donjon (Scenes/Dungeon/menu_camp.gd) ne font
## que présenter ces qualités et appeler reposer() : aucune règle de jeu n'est écrite dans un écran.
## Comme CreationPersonnage.entrainer(), reposer() ne touche pas à l'or : il renvoie ce qu'il faut
## payer, et c'est l'appelant qui débite GameState.

## Chance (sur 100) qu'un camp de fortune soit interrompu par une rencontre.
const CHANCE_RENCONTRE_CAMP: int = 25

## Ce que la NUIT change au risque d'un camp : le camp de fortune voit sa chance de rencontre multipliée
## par ce facteur entre le crépuscule et l'aube (voir `GameState.get_facteur_risque_nuit` et
## `menu_camp.get_chance_rencontre`). La règle vit ici, avec le reste du repos : elle ne dépend pas de la
## région où l'on campe (le multiplicateur de nuit des RÉGIONS ne concerne plus que les événements de route,
## qui ont maintenant leur propre chance de nuit en pour cent — voir FicheRegion).
const FACTEUR_RISQUE_NUIT: float = 2.0


## ==============================================================================
## LE RÉGLAGE DE LA PARTIE
## ==============================================================================

## Comment le repos rend les PV et les MP (voir GameConstants.RestTypeValues) : un JET augmenté du
## modificateur de Constitution, ou une PART de ce qui manque. Question posée ici seulement.
##
## La réponse vient de ConfigurationPartie.repos_type (choix du fichier de configuration du jeu) ;
## `GameConstants.REPOS_BASE_TYPE` n'est que le point de départ du code.
static func get_type_de_repos() -> GameConstants.RestTypeValues:
	return ConfigurationPartie.get_active().repos_type


## ==============================================================================
## LES QUALITÉS D'HÉBERGEMENT (du moins cher au plus cher)
## ==============================================================================

## Tout ce qui se règle vient de `constants.gd` : les prix (PRIX_AUBERGE_*), ce que la nuit rend aux
## réserves (REPOS_*_PV_ROLL, REPOS_*_PV_PERCENT — mêmes valeurs pour les PV et les MP), le niveau des
## emplacements rendus (REPOS_*_SLOTS_MAX) et la part de fatigue effacée (REPOS_RATIO_*).
## Seul endroit qui relie ces réglages aux qualités. Le ratio SP n'a pas de constante : il est écrit ici.
static func get_qualites() -> Array[QualiteRepos]:
	var ecurie := _creer(
		"ecurie", Traduction.texte("REPOS_QUALITES_TEXT_ECURIE"), GameConstants.PRIX_AUBERGE_ECURIE,
		Traduction.texte("REPOS_QUALITES_TEXT_BOTTE_PAILLE")
	)
	ecurie.pv_roll = GameConstants.REPOS_ECURIE_PV_ROLL
	ecurie.pv_percent = GameConstants.REPOS_ECURIE_PV_PERCENT
	ecurie.ratio_sp = GameConstants.REPOS_RATIO_ECURIE
	ecurie.slots_max = GameConstants.REPOS_ECURIE_SLOTS_MAX
	ecurie.rend_usages = true
	ecurie.ratio_fatigue = GameConstants.REPOS_RATIO_ECURIE # on dort, même sur la paille

	var dortoir := _creer(
		"dortoir", Traduction.texte("REPOS_QUALITES_TEXT_DORTOIR_COMMUN"), GameConstants.PRIX_AUBERGE_DORTOIR,
		Traduction.texte("REPOS_QUALITES_TEXT_LIT_SALLE")
	)
	dortoir.pv_roll = GameConstants.REPOS_DORTOIR_PV_ROLL
	dortoir.pv_percent = GameConstants.REPOS_DORTOIR_PV_PERCENT
	dortoir.ratio_sp = GameConstants.REPOS_RATIO_DORTOIR
	dortoir.slots_max = GameConstants.REPOS_DORTOIR_SLOTS_MAX
	dortoir.rend_usages = true
	dortoir.ratio_fatigue = GameConstants.REPOS_RATIO_DORTOIR

	var chambre := _creer(
		"chambre", Traduction.texte("REPOS_QUALITES_TEXT_CHAMBRE_PRIVEE"), GameConstants.PRIX_AUBERGE_CHAMBRE,
		Traduction.texte("REPOS_QUALITES_TEXT_CHAMBRE_VRAI")
	)
	chambre.pv_roll = GameConstants.REPOS_CHAMBRE_PV_ROLL
	chambre.pv_percent = GameConstants.REPOS_CHAMBRE_PV_PERCENT
	chambre.ratio_sp = GameConstants.REPOS_RATIO_CHAMBRE
	chambre.slots_max = GameConstants.REPOS_CHAMBRE_SLOTS_MAX
	chambre.rend_usages = true
	chambre.ratio_fatigue = GameConstants.REPOS_RATIO_CHAMBRE

	var suite := _creer(
		"suite", Traduction.texte("REPOS_QUALITES_TEXT_SUITE_SEIGNEURIALE"), GameConstants.PRIX_AUBERGE_SUITE,
		Traduction.texte("REPOS_QUALITES_TEXT_BELLE_CHAMBRE")
	)
	suite.pv_roll = GameConstants.REPOS_SUITE_PV_ROLL
	suite.pv_percent = GameConstants.REPOS_SUITE_PV_PERCENT
	suite.ratio_sp = GameConstants.REPOS_RATIO_SUITE
	suite.slots_max = GameConstants.REPOS_SUITE_SLOTS_MAX
	suite.rend_usages = true
	suite.ratio_fatigue = GameConstants.REPOS_RATIO_SUITE
	# La suite ne relève pas les tombes : le repos ne soigne ni les états ni la mort. Le chirurgien de
	# sa description soigne des blessures (des PV), il ne ressuscite pas.

	return [ecurie, dortoir, chambre, suite]


static func _creer(id: String, nom: String, prix: int, description: String) -> QualiteRepos:
	var qualite := QualiteRepos.new()
	qualite.id = id
	qualite.nom = nom
	qualite.prix_par_personnage = prix
	qualite.description = description
	return qualite


## Une qualité par son identifiant, ou null (dernier recours : la moins chère)
static func get_qualite(id: String) -> QualiteRepos:
	for qualite in get_qualites():
		if qualite.id == id:
			return qualite
	return null


## ==============================================================================
## CE QUE ÇA COÛTE
## ==============================================================================

## Prix demandé à UNE personne. `majoration` est le supplément d'un lieu isolé
## (voir FicheSite.majoration_prix_auberge : 1.5 = 50 % plus cher).
static func prix_par_personnage(qualite: QualiteRepos, majoration: float = 1.0) -> int:
	if qualite == null:
		return 0
	return maxi(0, roundi(qualite.prix_par_personnage * majoration))


## Coût d'une nuit : le prix par personne multiplié par le nombre d'hôtes.
## Tout le monde dort, on ne paie pas « juste les blessés ».
static func cout_total(qualite: QualiteRepos, nb_personnages: int, majoration: float = 1.0) -> int:
	if qualite == null or nb_personnages <= 0:
		return 0
	return prix_par_personnage(qualite, majoration) * nb_personnages


static func peut_payer(qualite: QualiteRepos, nb_personnages: int, or_disponible: int, majoration: float = 1.0) -> bool:
	return or_disponible >= cout_total(qualite, nb_personnages, majoration)


## Le coût, prêt à afficher : « Gratuit », « 5 po », « 5 po × 4 = 20 po »
static func get_texte_cout(qualite: QualiteRepos, nb_personnages: int, majoration: float = 1.0) -> String:
	if qualite == null:
		return ""
	var par_personne := prix_par_personnage(qualite, majoration)
	if par_personne <= 0:
		return Traduction.texte("REPOS_TEXTE_COUT_TEXT_GRATUIT")
	if nb_personnages <= 1:
		return Traduction.texte("REPOS_TEXTE_COUT_TEXT_NB_PERSONNAGES") % par_personne
	return Traduction.texte("REPOS_TEXTE_COUT_TEXT_PO") % [
		par_personne, nb_personnages, cout_total(qualite, nb_personnages, majoration)
	]


## Aucune des deux réserves secondaires ne s'annonce dans une partie en d20 : ses sorts passent par des
## EMPLACEMENTS, ses réserves sont les PV, les emplacements et les usages.
##
## C'est le SYSTÈME DE LA PARTIE qui répond, comme pour le nom des réserves (voir
## GameConstants.get_nom_reserve_magie), et non la donnée : une classe du d20 peut porter une table
## `mana` héritée du classeur sans que le jeu s'en serve (le Clerc en porte une).
##
## En d100, la question se pose À LA DONNÉE : ce sont les CLASSES que la partie propose qui répondent —
## leur table (`mana`, `sp`), leur dé (`de_mp`, `de_sp`) ou leur valeur fixe de départ (`tp_depart`,
## `sp_depart`), filtrées par le dossier du jeu (voir DefinitionClasse.a_des_mp).
static func _annonce_les_reserves_secondaires() -> bool:
	return GameState.systeme_de_regles != GameConstants.SystemeRegles.D20


## La partie annonce-t-elle une réserve magique (« MP » en d20, « TP » en d100) ?
static func a_une_reserve_magie() -> bool:
	if not _annonce_les_reserves_secondaires():
		return false
	for def_classe in DefinitionsPersonnage.get_classes_du_systeme():
		if def_classe.a_des_mp() or def_classe.tp_depart > 0:
			return true
	return false


## …et la SECONDE réserve, le SP (voir GameConstants.get_nom_reserve_sp), sur la même règle.
static func a_une_reserve_sp() -> bool:
	if not _annonce_les_reserves_secondaires():
		return false
	for def_classe in DefinitionsPersonnage.get_classes_du_systeme():
		if def_classe.a_des_sp() or def_classe.sp_depart > 0:
			return true
	return false


## Ce que la qualité rend, en une ligne : « PV et MP 1d8 + CON, SP 50 %, fatigue 50 %, emplacements
## jusqu'au niveau 7, usages limités ». Lu par l'auberge et le camp, écrit DANS LE MODE DE LA PARTIE :
## un jet s'annonce « 1d8 + CON », une part « 50 % » (voir Repos.get_type_de_repos).
##
## Ne promet ni la fin des états, ni un héros relevé (affaire du temple), et n'annonce que les réserves
## de la partie (voir a_une_reserve_magie / a_une_reserve_sp).
static func get_texte_services(qualite: QualiteRepos) -> String:
	if qualite == null:
		return ""

	# Le mot des PV : « PV » seul, ou « PV et MP » selon ce que la partie porte. Le même mot pour les
	# trois façons de rendre une réserve (tout, un jet, une part).
	var mot_pv := "PV"
	if a_une_reserve_magie():
		mot_pv = Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_UNE_RESERVE_MAGIE") % GameConstants.get_nom_reserve_magie()

	var parties := PackedStringArray()
	if qualite.rend_tout:
		parties.append(Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_MAXIMUM") % mot_pv)
	elif get_type_de_repos() == GameConstants.RestTypeValues.ROLL:
		# « 0 » veut dire « rien » : un jet nul n'a rien à annoncer.
		if not qualite.pv_roll.is_empty() and qualite.pv_roll != "0":
			parties.append(Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_CON") % [mot_pv, qualite.pv_roll])
	elif qualite.pv_percent > 0.0:
		parties.append("%s %s" % [mot_pv, _pourcentage(qualite.pv_percent)])
	if qualite.ratio_sp > 0.0 and a_une_reserve_sp():
		parties.append("%s %s" % [
			GameConstants.get_nom_reserve_sp(), _pourcentage(qualite.ratio_sp)
		])
	if qualite.slots_max != 0:
		parties.append(
			Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_EMPLACEMENTS_SORTS") if qualite.slots_max < 0
			else Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_EMPLACEMENTS_JUSQU") % qualite.slots_max
		)
	if qualite.rend_usages:
		parties.append(Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_USAGES_LIMITES"))
	# La fatigue seulement là où elle existe : le d100 l'ignore (voir Fatigue.est_geree). C'est ce qui
	# laisse l'écurie dire quelque chose, elle dont tout le service est la fatigue.
	if qualite.ratio_fatigue > 0.0 and Fatigue.est_geree():
		parties.append(Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_GEREE") % _pourcentage(qualite.ratio_fatigue))

	if parties.is_empty():
		return Traduction.texte("REPOS_TEXTE_SERVICES_TEXT_RIEN")
	return ", ".join(parties)


static func _pourcentage(ratio: float) -> String:
	return "%d %%" % roundi(ratio * 100.0)


## ==============================================================================
## LE REPOS LUI-MÊME
## ==============================================================================

## Couche la troupe : rend à chaque membre ce que la qualité promet.
## Renvoie { "succes": bool, "message": String, "cout": int, "logs": Array[String] }.
## L'or n'est PAS débité ici : le « cout » annoncé est à retirer par l'appelant.
static func reposer(qualite: QualiteRepos, membres: Array[FicheEntite], or_disponible: int = 0, majoration: float = 1.0) -> Dictionary:
	var resultat := {
		"succes": false,
		"message": "",
		"cout": 0,
		"logs": [] as Array[String],
	}

	if qualite == null:
		resultat.message = Traduction.texte("REPOS_REPOSER_TEXT_QUALITE_REPOS")
		return resultat

	if membres.is_empty():
		resultat.message = Traduction.texte("REPOS_REPOSER_TEXT_EMPTY")
		return resultat

	var cout := cout_total(qualite, membres.size(), majoration)
	resultat.cout = cout
	if or_disponible < cout:
		resultat.message = Traduction.texte("REPOS_REPOSER_TEXT_OR_DISPONIBLE") % [
			cout - or_disponible, qualite.nom.to_lower()
		]
		return resultat

	var logs: Array[String] = []
	for perso in membres:
		if perso != null:
			logs.append_array(perso.se_reposer_selon(qualite))

	resultat.succes = true
	resultat.logs = logs
	resultat.message = Traduction.texte("REPOS_REPOSER_TEXT_PO_PERSONNE") % [qualite.nom, cout, membres.size()]
	return resultat


## Le prix d'un camp en ressources de camp : UNE par membre vivant. Un mort ne compte pas (il ne dort
## ni ne mange).
static func cout_en_ressources(membres: Array[FicheEntite]) -> int:
	var vivants := 0
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants += 1
	return vivants


## Peut-on camper ? Même convention que les autres règles :
## { "succes": bool, "cout": int, "message": String }.
## C'est L'ÉCRAN qui retire les ressources annoncées ici (voir menu_camp.gd) : la règle ne touche pas à
## la partie, comme pour l'or d'une auberge.
static func peut_camper(membres: Array[FicheEntite], ressources_disponibles: int) -> Dictionary:
	if membres.is_empty():
		return { "succes": false, "cout": 0, "message": Traduction.texte("REPOS_PEUT_CAMPER_TEXT_EMPTY") }
	var cout := cout_en_ressources(membres)
	if ressources_disponibles < cout:
		return {
			"succes": false,
			"cout": cout,
			"message": Traduction.texte("REPOS_PEUT_CAMPER_TEXT_FAUT_RESSOURCE") % [
				cout, cout, cout - ressources_disponibles
			],
		}
	return { "succes": true, "cout": cout, "message": "" }


## Campement dans le donjon : repos de fortune, risque d'être surpris, et il FAUT des ressources de camp,
## une par membre vivant (voir peut_camper). Renvoie le résultat de reposer(), plus :
##   cout_ressources : int   — ce que l'appelant doit retirer des réserves
##   rencontre       : bool  — une rencontre s'annonce
static func camper(membres: Array[FicheEntite], chance_rencontre: int = CHANCE_RENCONTRE_CAMP,
		ressources_disponibles: int = 0) -> Dictionary:
	var permis := peut_camper(membres, ressources_disponibles)
	if not permis.succes:
		return {
			"succes": false,
			"message": permis.message,
			"cout": permis.cout,
			"cout_ressources": 0,
			"logs": [] as Array[String],
		}
	var resultat := reposer(QualiteRepos.camp(), membres, 0)
	resultat["cout_ressources"] = permis.cout
	if resultat.succes:
		resultat["rencontre"] = DiceUtils.random_int(1, 100) <= chance_rencontre
	return resultat
