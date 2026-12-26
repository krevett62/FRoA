extends Node

## LE CATALOGUE DES POUVOIRS IMPORTÉS (ceux du classeur d'origine, système d100).
##
## `Docs/VBA/pouvoirs_vers_tres.gd` lit la feuille « Power data » et écrit un `FicheCapacite`
## par pouvoir dans `res://Resources/Powers/`. Ce fichier ne juge PAS l'équilibrage ni le
## contenu — c'est un catalogue de données, son auteur peut en retirer ou en corriger autant
## qu'il veut. Il vérifie ce qui doit rester vrai quoi qu'il arrive :
##
##   - chaque fichier se charge, a un nom, un identifiant unique, ses paramètres d100 ;
##   - les statistiques nommées sont du vocabulaire du moteur (caractéristique, dérivée du
##     d100, ou vide pour « aucun apport ») ;
##   - les éléments appartiennent à la liste du d100 ;
##   - les états visés (infligé ou soigné) existent au catalogue de `Engine/fiches/statuts.gd`.

var echecs: Array[String] = []

## L'outil d'import : c'est lui qui sait où le catalogue est rangé.
const OUTIL_POUVOIRS := preload("res://Docs/VBA/pouvoirs_vers_tres.gd")


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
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


## Tous les .tres du catalogue des pouvoirs, SOUS-DOSSIERS COMPRIS : le rangement par système
## (d100_ps4, d20_custom) ne doit jamais casser un test.
func _fichiers() -> PackedStringArray:
	var liste := PackedStringArray()
	_parcourir(OUTIL_POUVOIRS.DOSSIER_SORTIE, liste)
	return liste


func _parcourir(dossier: String, liste: PackedStringArray) -> void:
	for nom_fichier in DirAccess.get_files_at(dossier):
		if nom_fichier.ends_with(".tres"):
			liste.append("%s/%s" % [dossier, nom_fichier])
	for sous_dossier in DirAccess.get_directories_at(dossier):
		_parcourir("%s/%s" % [dossier, sous_dossier], liste)


## Le chemin d'un pouvoir, où qu'il soit rangé.
func _chemin(nom_fichier: String) -> String:
	return OUTIL_POUVOIRS.trouver("%s.tres" % nom_fichier)


## ⭐ LE POUVOIR, S'IL EST ENCORE LÀ. ⚠️ `_chemin` rend une chaîne VIDE quand le pouvoir a quitté le
## catalogue — l'auteur en retire, c'est son droit (« c'est un catalogue de données », voir l'en-tête) — et
## charger ce chemin vide faisait échouer la face du décodage sur un « Resource file not found: res:// » qui
## ne disait ni quel pouvoir ni pourquoi. Un pouvoir absent n'est pas une faute : on rend `null`, et qui le
## lit s'abstient — la même règle que le `file_exists` de test_les_options_du_classeur_sont_decodees.
func _charger(nom_fichier: String) -> FicheCapacite:
	var chemin := _chemin(nom_fichier)
	if chemin.is_empty():
		print("  (le pouvoir %s a été retiré du catalogue : non vérifié)" % nom_fichier)
		return null
	return load(chemin)


## Les statistiques qu'un pouvoir a le droit de nommer.
##
## ⚠️ « aucun » EST DU VOCABULAIRE DU MOTEUR pour une statistique : le classeur l'écrit quand un pouvoir
## n'attaque ni ne se défend avec une caractéristique (mesuré sur « Acid breath », stat_attaque = « aucun »),
## et `FicheEntite.get_stat_totale("aucun")` rend alors 0 sans broncher. Le test ne connaissait que la forme
## VIDE (« aucun apport ») ; il accepte maintenant les deux, qui disent la même chose.
func _stats_connues() -> Array:
	var liste: Array = ["", "aucun"]
	for cle in GameConstants.CARACTERISTIQUES:
		liste.append(cle)
	for cle in GameConstants.STATS_DERIVEES_D100:
		liste.append(cle)
	# Les noms de défense qui ne sont pas des caractéristiques (le d20 les utilise)
	liste.append("classe_armure")
	liste.append("mr")
	return liste


## Un élément est connu s'il est de la liste du d100, ou s'il en est du dehors : « aucun »
## (le pouvoir ne porte pas d'élément) et « arme » (c'est l'arme qui fournit ses dés) sont
## deux valeurs du moteur qui ne sont pas des éléments au sens de la résistance.
func _element_connu(element: GameConstants.TypeDegats, elements: Array[GameConstants.TypeDegats]) -> bool:
	return element in elements or element == GameConstants.TypeDegats.AUCUN \
		or element == GameConstants.TypeDegats.ARME


## ==============================================================================
## 1. LE CATALOGUE SE CHARGE
## ==============================================================================

func test_le_catalogue_se_charge() -> void:
	_debut("Tout le catalogue des pouvoirs se charge")

	var fichiers := _fichiers()
	_verifier(
		fichiers.size() >= 50,
		"Le dossier Resources/Powers porte le catalogue (trouvé %d fichier(s))" % fichiers.size()
	)

	var identifiants := {}
	var avec_bloc := 0
	var sans_bloc := 0
	for chemin in fichiers:
		var pouvoir: FicheCapacite = load(chemin)
		_verifier(pouvoir != null, "%s se charge" % chemin)
		if pouvoir == null:
			continue

		_verifier(not pouvoir.nom.strip_edges().is_empty(), "%s a un nom" % chemin)
		_verifier(
			pouvoir.systeme == GameConstants.SystemeRegles.D100,
			"%s appartient au système d100" % pouvoir.nom
		)
		_verifier(
			chemin.get_file().get_basename() == pouvoir.id,
			"%s : le fichier porte son identifiant (%s)" % [pouvoir.nom, pouvoir.id]
		)
		_verifier(not identifiants.has(pouvoir.id), "L'identifiant « %s » est unique" % pouvoir.id)
		identifiants[pouvoir.id] = true

		# ⭐⭐⭐ LE BLOC D100 EST **FACULTATIF**, ET C'EST LE MOTEUR QUI LE DIT (24 déc. 2026, réponse de
		# l'auteur : « les 3 pouvoirs “Pulse” n'ont pas de paramètre d100 et c'est NORMAL, ce sont des attaques
		# de base d'arme, juste présentes pour donner une zone “cône” à l'attaque »).
		#
		# ⚠️⚠️ L'ESSAI DEMANDAIT AUPARAVANT QUE *CHAQUE* POUVOIR PORTE SON BLOC : c'était une photo de plus,
		# et fausse. Toutes les lectures du moteur sont GARDÉES (`cap.parametres_d100 != null` — voir
		# ActionsDeCombat, ReglesD100), donc un pouvoir sans bloc est simplement un pouvoir dont les champs
		# suffisent. Ce qu'un essai doit vérifier, c'est que le moteur SAIT lire les DEUX cas.
		if pouvoir.parametres_d100 != null:
			avec_bloc += 1
		else:
			sans_bloc += 1
			# ⭐⭐⭐⭐ SANS BLOC D100, L'ÉTAT NE PEUT VENIR QUE DES EFFETS (5 janv. 2027) : le champ d'état de la
			# fiche, qui servait de secours, a été retiré. On interroge donc la DONNÉE du pouvoir — les états que
			# ses effets portent — et l'on vérifie que le moteur n'en invente aucun.
			var portes := PackedStringArray()
			for effet in pouvoir.get_effets_pour(true):
				if effet != null:
					portes.append_array(effet.les_etats_infliges())
			var reponse := ActionsDeCombat._statut_pose_par(pouvoir)
			_verifier(
				reponse.is_empty() or portes.has(reponse),
				"%s : sans bloc d100, l'état posé doit venir d'un effet du pouvoir (« %s »)" % [pouvoir.nom, reponse]
			)

	print("  %d pouvoir(s) chargé(s) : %d avec leur bloc d100, %d sans (attaques d'arme à zone)" % [
		identifiants.size(), avec_bloc, sans_bloc
	])
	_fin("Tout le catalogue des pouvoirs se charge")


## ==============================================================================
## 2. LES VALEURS SONT DU VOCABULAIRE DU MOTEUR
## ==============================================================================

func test_les_valeurs_sont_connues() -> void:
	_debut("Les pouvoirs ne nomment que des statistiques, éléments et états connus")

	var stats := _stats_connues()
	var elements := GameConstants.get_types_du_systeme(GameConstants.SystemeRegles.D100)
	var etats := Statuts.get_ids()

	for chemin in _fichiers():
		var pouvoir: FicheCapacite = load(chemin)
		if pouvoir == null or pouvoir.parametres_d100 == null:
			continue
		var params: ParametresD100 = pouvoir.parametres_d100

		for couple in [
			["stat_attaque", params.stat_attaque], ["stat_defense", params.stat_defense],
			["stat_degats", params.stat_degats], ["stat_defense_degats", params.stat_defense_degats]
		]:
			_verifier(
				couple[1] in stats,
				"%s : %s nomme « %s », qui n'est pas une statistique du moteur" % [pouvoir.nom, couple[0], couple[1]]
			)

		_verifier(
			_element_connu(params.element, elements),
			"%s : l'élément de dégâts n'est pas de la liste du d100" % pouvoir.nom
		)
		_verifier(
			_element_connu(params.element_touche, elements),
			"%s : l'élément du jet de touche n'est pas de la liste du d100" % pouvoir.nom
		)
		_verifier(
			is_finite(params.facteur_touche) and is_finite(params.facteur_degats)
			and is_finite(params.variance_degats),
			"%s : facteurs et variance sont des nombres" % pouvoir.nom
		)

		# Les états : ceux qu'on inflige comme ceux qu'on soigne viennent du catalogue. ⭐⭐⭐ L'ÉTAT D'UN POUVOIR DU
		# CLASSEUR VIT DANS SON GROUPE (`statut_principal`) depuis le 5 janv. 2027 — le champ d'état de la fiche,
		# qui le doublait, a été retiré.
		var principal := Statuts.id_de_l_effet_du_classeur(params.statut_principal)
		if not principal.is_empty():
			_verifier(
				principal in etats,
				"%s inflige « %s », qui n'est pas au catalogue" % [pouvoir.nom, principal]
			)
		# ⭐⭐⭐⭐⭐ LES SENTINELLES NE SONT PAS DES ÉTATS (5 janv. 2027) : ce qu'un remède lève s'écrit maintenant
		# dans `statuts_leves` sur son EFFET, et « * » ou « all-status_alive » y disent « tout » — c'est le
		# vocabulaire du MOTEUR (voir FicheCapacite.TOUS_LES_STATUTS), pas des identifiants du catalogue
		# d'états. On les écarte donc de ce contrôle, comme les mots du moteur sont écartés des champs d'état
		# (voir TestMenusDesEtats).
		for soigne in pouvoir.get_statuts_soignes():
			if soigne == FicheCapacite.TOUS_LES_STATUTS \
					or soigne == FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS:
				continue
			_verifier(
				soigne in etats,
				"%s soigne « %s », qui n'est pas au catalogue" % [pouvoir.nom, soigne]
			)

		for effet in pouvoir.effets:
			_verifier(effet != null, "%s : un effet vide traîne" % pouvoir.nom)

	_fin("Les pouvoirs ne nomment que des statistiques, éléments et états connus")


## ==============================================================================
## 4. LES OPTIONS DU CLASSEUR SONT DÉCODÉES
## ==============================================================================

## Le classeur cachait dans SA colonne « OptBit » les deux choses qu'aucune autre colonne ne
## disait : sur QUI le pouvoir tombe, et QUAND il est proposé. L'auteur du moteur d'origine a
## nommé ses 18 bits. Ce test tient les décodages qui se vérifient sur des pouvoirs connus —
## c'est le contrat entre la feuille et la ressource, le contenu restant libre d'être trié.
func test_les_options_du_classeur_sont_decodees() -> void:
	_debut("Les bits d'options du classeur deviennent des champs du moteur")

	# Pouvoir du catalogue → ce que ses bits d'options doivent donner dans le moteur.
	var attendus := {
		"melee_attack": {"cible": GameConstants.Target.ENEMY, "categorie": "Don",
			"critique": true, "sur_touche": true},
		"fire_attack": {"cible": GameConstants.Target.ENEMY, "critique": true},
		"acid_breath": {"cible": GameConstants.Target.ENEMY, "cost": GameConstants.AbilityCost.DAILY},
		"zan": {"cible": GameConstants.Target.ENEMY_GROUP, "cost": GameConstants.AbilityCost.MP,
			"categorie": "Sort"},
		"res": {"cible": GameConstants.Target.ALLY, "camp": true, "touche_toujours": true,
			"critique": false},
		"sar": {"cible": GameConstants.Target.ALL_ALLY},
		"bad_smell": {"cible": GameConstants.Target.ALL_ENEMY, "secondaire": true},
		"rever": {"morts": true},
		"monomate": {"usages_limites": true},
		"breath_attack": {"demi_degats": true},
		"poison_damage": {"touche_toujours": true, "cible": GameConstants.Target.SELF},
	}

	for nom_fichier in attendus:
		var chemin := "res://Resources/Powers/%s.tres" % nom_fichier
		if not FileAccess.file_exists(chemin):
			print("  (le pouvoir %s a été retiré du catalogue : décodage non vérifié)" % nom_fichier)
			continue
		var pouvoir: FicheCapacite = load(chemin)
		var attendu: Dictionary = attendus[nom_fichier]
		var params: ParametresD100 = pouvoir.parametres_d100

		if attendu.has("cible"):
			_egal(pouvoir.cible, attendu["cible"], "%s vise la bonne cible" % pouvoir.nom)
		if attendu.has("cost"):
			_egal(pouvoir.cost, attendu["cost"], "%s a le bon coût" % pouvoir.nom)
		if attendu.has("categorie"):
			_egal(pouvoir.categorie, attendu["categorie"], "%s a la bonne catégorie" % pouvoir.nom)
		if attendu.has("camp"):
			_verifier(pouvoir.sort_de_camp, "%s se lance au camp" % pouvoir.nom)
		if attendu.has("critique"):
			_egal(params.autorise_critique, attendu["critique"], "%s : critique" % pouvoir.nom)
		if attendu.has("touche_toujours"):
			_verifier(params.touche_toujours, "%s touche toujours" % pouvoir.nom)
		if attendu.has("demi_degats"):
			_verifier(params.demi_degats_si_effleure, "%s fait demi-dégâts si effleuré" % pouvoir.nom)
		if attendu.has("morts"):
			_verifier(params.affecte_les_morts, "%s peut viser un mort" % pouvoir.nom)
		if attendu.has("usages_limites"):
			_verifier(params.usages_limites, "%s a un stock limité" % pouvoir.nom)
		if attendu.has("secondaire"):
			_verifier(params.secondaire, "%s est marqué secondaire" % pouvoir.nom)
		if attendu.has("sur_touche"):
			_verifier(params.sur_touche, "%s s'applique en touchant" % pouvoir.nom)

	# Le masque entier est conservé, même une fois décodé : rien ne doit se perdre.
	var melee: FicheCapacite = _charger("melee_attack")
	if melee != null:
		_egal(melee.parametres_d100.bits_options, 49665, "Le masque du classeur est gardé tel quel")

	# Les deux téléportations portent leur destination (« Hinas » sort, « Ryuka » ramène).
	var hinas: FicheCapacite = _charger("hinas")
	if hinas != null:
		_egal(hinas.teleportation, GameConstants.Teleportation.ENTREE_DONJON, "Hinas sort du donjon")
	var ryuka: FicheCapacite = _charger("ryuka")
	if ryuka != null:
		_egal(ryuka.teleportation, GameConstants.Teleportation.SITE_CONNU, "Ryuka rejoint un lieu connu")

	# « Seals » ferme la magie : l'état qu'il pose est celui-là, et il sait le faire.
	var seals: FicheCapacite = _charger("seals")
	if seals != null:
		_egal(seals.get_etat_pose(), "sealed", "Seals pose le sceau")
		var sceau := Statuts.get_statut("sealed")
		_verifier(sceau != null, "Le sceau est au catalogue des états")
		if sceau != null:
			_verifier(sceau.bloque_magie, "…et il ferme la magie")

	# Tout pouvoir a un poids d'IA exploitable et un masque cohérent avec ses options.
	for chemin in _fichiers():
		var pouvoir: FicheCapacite = load(chemin)
		if pouvoir == null or pouvoir.parametres_d100 == null:
			continue
		_verifier(pouvoir.poids_ia >= 1, "%s a un poids d'IA positif" % pouvoir.nom)
		var params: ParametresD100 = pouvoir.parametres_d100
		_egal(
			params.bits_options & 512 != 0, params.autorise_critique,
			"%s : le bit de critique et le champ disent la même chose" % pouvoir.nom
		)

	_fin("Les bits d'options du classeur deviennent des champs du moteur")


## ==============================================================================
## 5. UN SCEAU FERME LA MAGIE
## ==============================================================================

func test_un_sceau_ferme_la_magie() -> void:
	_debut("Un personnage scellé ne peut plus lancer ses sorts, mais frappe encore")

	var perso := FicheEntite.new()
	perso.nom = "Hahn"
	perso.mp_max = 30
	perso.mp_actuels = 30

	var sort := FicheCapacite.new()
	sort.nom = "Foi"
	sort.cost = GameConstants.AbilityCost.MP
	sort.cout_mana = 3

	var coup := FicheCapacite.new()
	coup.nom = "Attaque"
	coup.cost = GameConstants.AbilityCost.ATWILL

	_verifier(perso.peut_lancer(sort), "Sans sceau, le sort part")
	_verifier(perso.peut_lancer(coup), "…et le coup aussi")
	_verifier(not perso.est_empeche_de_magie(), "Rien ne ferme la magie au départ")

	perso.appliquer_statut("sealed")
	_verifier(perso.est_empeche_de_magie(), "Le sceau ferme la magie")
	_verifier(not perso.peut_lancer(sort), "Le sort payant ne part plus")
	_verifier(perso.peut_lancer(coup), "Un coup gratuit passe encore")
	_verifier(perso.mp_actuels == 30, "…et rien n'a été déduit")

	perso.retirer_statut("sealed")
	_verifier(perso.peut_lancer(sort), "Délivré du sceau, le sort repart")

	_fin("Un personnage scellé ne peut plus lancer ses sorts, mais frappe encore")


## ==============================================================================
## 6. LES EFFETS SUIVENT L'ISSUE DU COUP
## ==============================================================================

## Une capacité peut déclarer des effets qui ne partent qu'en cas de coup réussi ou raté. C'est
## le point de lecture unique (`get_effets_pour`) que le combat consulte quand il a un jet de
## touche — le d100 en fait toujours un, un sort du d20 jamais.
func test_les_effets_suivent_l_issue_du_coup() -> void:
	_debut("Les effets de touche et de raté suivent l'issue du jet")

	var cap := FicheCapacite.new()
	cap.nom = "Lame venimeuse"

	var toujours := EffetCapacite.new()
	toujours.type = GameConstants.Effect.HEAL
	cap.effets.append(toujours)

	var sur_touche := EffetCapacite.new()
	sur_touche.type = GameConstants.Effect.DAMAGE
	cap.effets_hit.append(sur_touche)

	var sur_rate := EffetCapacite.new()
	sur_rate.type = GameConstants.Effect.CURSE
	cap.effets_miss.append(sur_rate)

	var porte := cap.get_effets_pour(true)
	_egal(porte.size(), 2, "Un coup qui porte applique les effets de base et ceux de touche")
	_verifier(porte.has(toujours) and porte.has(sur_touche), "…et pas ceux de raté")

	var rate := cap.get_effets_pour(false)
	_egal(rate.size(), 2, "Un coup raté applique les effets de base et ceux de raté")
	_verifier(rate.has(toujours) and rate.has(sur_rate), "…et pas ceux de touche")

	# Une capacité sans effets de touche ni de raté se comporte exactement comme avant.
	var simple := FicheCapacite.new()
	simple.effets.append(toujours)
	_egal(simple.get_effets_pour(true).size(), 1, "Sans effet de touche, rien ne change")
	_egal(simple.get_effets_pour(false).size(), 1, "…ni sur un coup raté")

	# Le résultat des règles est ce qui décide, et il sait le dire lui-même.
	var resultat := ResultatAttaque.new()
	resultat.issue = ResultatAttaque.Issue.RATE
	_verifier(not resultat.a_touche(), "Un résultat raté ne dit pas « touché »")
	resultat.issue = ResultatAttaque.Issue.CRITIQUE
	_verifier(resultat.a_touche(), "Un critique, si")

	# Et le classeur : « SecElem » est l'élément du SECOND JET du pouvoir, pas celui de son effet.
	# « Holyword » a pour élément de dégâts « Holy » et pour second élément « Destroy » : c'est la
	# résistance à la DESTRUCTION qui module son second jet — sa mort subite — et rien d'autre.
	var chemin := _chemin("holyword")
	_verifier(FileAccess.file_exists(chemin), "Le pouvoir Holyword est au catalogue")
	if FileAccess.file_exists(chemin):
		var pouvoir: FicheCapacite = load(chemin)
		_egal(pouvoir.parametres_d100.element_effet, GameConstants.TypeDegats.DESTRUCTION,
			"Le second élément du classeur est celui de son second jet")
		_egal(pouvoir.parametres_d100.secondaire, true, "…et le pouvoir annonce ce second jet")
		_verifier(pouvoir.effets.size() > 0, "Le pouvoir porte son effet")
		if pouvoir.effets.size() > 0:
			_egal(pouvoir.effets[0].type, GameConstants.Effect.EXECUTION,
				"…la mort subite, que le moteur ne traduit plus en « 9999 dégâts »")
			_egal(pouvoir.effets[0].secondaire, true, "…et c'est bien un effet SECONDAIRE")

	_fin("Les effets de touche et de raté suivent l'issue du jet")

func test_les_pouvoirs_se_lancent() -> void:
	_debut("Les règles du d100 savent résoudre tout le catalogue")

	# On résout chaque pouvoir du catalogue pour de vrai, sans effet de bord.
	var regles := ReglesD100.new()
	var attaquant := FicheEntite.new()
	attaquant.nom = "Ragnar"
	attaquant.pv_max = 100
	attaquant.pv_actuels = 100
	attaquant.force = 15
	attaquant.intelligence = 12
	attaquant.bonus_attaque = 40
	var cible := FicheEntite.new()
	cible.nom = "Gobelin"
	cible.pv_max = 50
	cible.pv_actuels = 50
	cible.constitution = 8

	var resolus := 0
	for chemin in _fichiers():
		var pouvoir: FicheCapacite = load(chemin)
		if pouvoir == null:
			continue
		seed(12345)
		var resultat := regles.resoudre_capacite(attaquant, cible, pouvoir)
		_verifier(resultat != null, "%s se résout" % pouvoir.nom)
		if resultat == null:
			continue
		resolus += 1
		_verifier(
			resultat.degats >= 0 and resultat.soins >= 0,
			"%s : les dégâts et les soins ne sont jamais négatifs" % pouvoir.nom
		)
		# Résoudre n'écrit RIEN : c'est le contrat de la couche de règles.
		_verifier(
			cible.pv_actuels == 50 and attaquant.pv_actuels == 100,
			"%s : la résolution ne touche pas aux fiches" % pouvoir.nom
		)

	print("  %d pouvoir(s) résolu(s)" % resolus)
	_verifier(resolus >= 50, "Le catalogue a bien été passé en revue (%d résolus)" % resolus)
	_fin("Les règles du d100 savent résoudre tout le catalogue")


## ⭐⭐⭐ LA COLONNE 22 DU CLASSEUR (« EffType ») DEVIENT UN MEMBRE D'ENUM — la demande de l'auteur du
## 16 déc. 2026 : « mets les EffType en enum plutôt qu'en string pure, comme ça je les place
## manuellement dans les pouvoirs qui le demandent (et si plus tard on veut rajouter un effet on
## agrandit l'enum, ça fait plus propre qu'une string qui est sujette aux erreurs de frappe) ».
##
## ⚠️ La table de correspondance vit dans l'importeur, mais RIEN N'EST IMPORTÉ : elle ne sert qu'à lire
## sa colonne le jour où il le demanderait, et tout mot que le VBA ne nommait pas devient `AUCUN` — chez
## lui, tout ce que son `Select Case secondary` ignorait retombait sur une simple phrase.
##
## ⚠️ LA CONTRE-ÉPREUVE, CE SONT LES DEUX RÉVEILS : la feuille donne à MoonDew et SolDew la MÊME ligne,
## alors que l'un ne lève que « dead » et l'autre tout (« SolDew soigne tout statut, MoonDew ne soigne
## que « dead » », l'auteur). Un « lève tout » posé à la volée les aurait confondus.
##
## ⚠️ Les lignes du classeur sont montées ICI, à la main : aucun fichier du catalogue n'est ouvert.
func test_la_colonne_efftype_du_classeur_devient_un_membre_d_enum() -> void:
	_debut("La colonne « EffType » : chaque mot du VBA a son membre d'enum, et les deux réveils gardent leur règle")
	var table: Dictionary = (load("res://Docs/VBA/pouvoirs_vers_tres.gd") as GDScript).EFFETS_DU_CLASSEUR
	var attendus := {
		"Death": GameConstants.EffetDuClasseur.MORT,
		"Poison": GameConstants.EffetDuClasseur.POISON,
		"Disease": GameConstants.EffetDuClasseur.MALADIE,
		"Paralysis": GameConstants.EffetDuClasseur.PARALYSIE,
		"Sleep": GameConstants.EffetDuClasseur.SOMMEIL,
		"Seals": GameConstants.EffetDuClasseur.SCEAUX,
		"Cure status": GameConstants.EffetDuClasseur.SOIGNER_TOUT,
	}
	for mot: String in attendus:
		_egal(table.get(mot, -1), attendus[mot], "« %s » a son membre d'enum" % mot)

	# ⭐⭐⭐⭐⭐ LA LEVÉE VIT SUR L'EFFET DEPUIS LE 5 JANV. 2027 : la fiche n'a plus de liste ni de drapeau à
	# elle. On la lit donc par la même porte que le moteur (`get_statuts_soignes`), et l'état des deux
	# réveils se demande au classeur — jamais recopié ici.
	var reveils: Dictionary = (load("res://Docs/VBA/pouvoirs_vers_tres.gd") as GDScript).STATUTS_DES_REVEILS
	var lune := _une_ligne_du_classeur("moondew", "Cure status")
	_verifier(not lune.get_statuts_soignes().has(FicheCapacite.TOUS_LES_STATUTS),
		"MoonDew, lui, ne lève PAS tout")
	_egal(
		lune.get_statuts_soignes(), PackedStringArray([str(reveils.get("moondew", ""))]),
		"…il ne lève que l'état que le classeur lui prête"
	)

	var soleil := _une_ligne_du_classeur("soldew", "Cure status")
	_verifier(soleil.get_statuts_soignes().has(FicheCapacite.TOUS_LES_STATUTS),
		"SolDew lève tout, comme le classeur le dit de lui")

	var araignee := _une_ligne_du_classeur("araignee", "Poison")
	_egal(
		araignee.get_etat_pose(), "poison",
		"Un EffType qui NOMME un état le fait poser par le GROUPE du d100, là où le moteur le lit"
	)

	_fin("La colonne « EffType » : chaque mot du VBA a son membre d'enum, et les deux réveils gardent leur règle")


## Une ligne du classeur telle que l'importeur la reçoit, réduite à ce que cette question regarde.
func _une_ligne_du_classeur(identifiant: String, efftype: String) -> FicheCapacite:
	var fiche := FicheCapacite.new()
	fiche.id = identifiant
	fiche.nom = identifiant
	var ligne := {
		"Type": "Boost",
		"Target": "HP",
		"EffType": efftype,
		"DamElem": "Healing",
		"SecElem": "Healing",
		"HitElem": "None",
	}
	# ⚠️⚠️ TOUT POUVOIR DU CLASSEUR PORTE SON GROUPE d100, ET LA LIGNE D'ESSAI DOIT FAIRE PAREIL (5 janv. 2027) :
	# c'est là que `_enrichir_effets` range désormais l'état d'un EffType, puisque le champ d'état de la fiche a
	# été retiré. Une VRAIE ligne en a toujours un — `_creer_pouvoir` le pose juste avant d'appeler — et sans lui
	# l'essai mesurerait un pouvoir qui n'existe pas.
	fiche.parametres_d100 = ParametresD100.new()
	(load("res://Docs/VBA/pouvoirs_vers_tres.gd") as GDScript)._enrichir_effets(
		fiche, ligne, GameConstants.TypeDegats.SOIN, PackedStringArray(), {}
	)
	return fiche
