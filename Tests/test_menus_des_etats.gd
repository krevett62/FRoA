extends Node

## ⭐⭐⭐⭐⭐ LES MENUS DES ÉTATS (25 déc. 2026 — question de l'auteur, devant son inspecteur : « Dans les effets à voir il
## y a encore plusieurs listes qui peuvent passer en @tool je pense, tu devrais les examiner en particulier et vérifier
## comment le type agit »).
##
## CE QU'IL FAUT GARDER : QUATORZE CHAMPS portent un IDENTIFIANT D'ÉTAT du catalogue (« poison », « sleep », « fear »…), et
## AUCUN ne le fait plus à la main. Ils se répartissent en DEUX familles, et c'est la distinction qui compte :
##   • LES IDENTIFIANTS D'ÉTATS, qui proposent `Statuts.get_ids_des_fichiers()` — les états ÉCRITS, et RIEN QUE les états
##     (jamais un type de dégâts : c'est le vocabulaire des `types` qui porte les deux moitiés, et il ne doit pas être
##     confondu avec celui-ci) ;
##   • LES CATÉGORIES DE LEVÉE, qui proposent `Statuts.get_categories_de_levee()` — les mots que le CODE connaît déjà
##     (« boost », « curse »…) PUIS ceux que l'auteur a posés sur ses états (`Statut.categorie`).
##
## ⚠️⚠️ L'ESSAI ÉPROUVE LE MÉCANISME, JAMAIS LA DONNÉE : il ne dit pas COMBIEN d'états le catalogue porte, ni comment
## l'auteur les équilibre — il dit que chaque champ propose ce que le catalogue lui donne, et qu'il est branché pour que
## l'INSPECTEUR le voie. C'est pour cette dernière raison qu'il lit aussi la première ligne du script : sans `@tool`,
## l'inspecteur ne construit pas d'instance et n'appelle jamais `_validate_property` (mesuré par l'auteur).
##
## ⚠️ ET IL NE JUGE PAS « LE CATALOGUE VIVANT » : d'autres essais FABRIQUENT des états (`fabrique_ronge`…) qui restent
## dans le catalogue du processus sans qu'aucun `.tres` ne les porte (voir `Tests/test_statuts.gd`). La comparaison se
## fait donc sur `get_ids_des_fichiers()` — les états ÉCRITS, les seuls qu'un menu doive proposer.
##
## ⚠️ AUCUN IDENTIFIANT N'EST ÉCRIT EN DUR ICI : les témoins se prennent dans le catalogue, et les mots du code dans
## leur constante. Un état renommé, une catégorie ajoutée : cet essai suit tout seul.

var echecs: Array[String] = []


## ==============================================================================
## 1. LES CHAMPS D'IDENTIFIANT D'ÉTAT — CE QUE L'INSPECTEUR PROPOSE
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'ACCORD À TENIR : les quatorze champs annoncent LA MÊME LISTE, celle des états ÉCRITS du catalogue. ⚠️ C'est ce
## que l'auteur voit dans son menu, et donc ce que cet essai éprouve, champ par champ — un champ qui oublie un état veut
## dire qu'une fiche a perdu son `_validate_property` ou son `@tool`.
func test_les_champs_d_etat_proposent_le_catalogue() -> void:
	_debut("Les champs qui portent un état proposent exactement les états ÉCRITS du catalogue")
	var attendu: Array[String] = []
	for id in Statuts.get_ids_des_fichiers():
		attendu.append(str(id))
	_verifier(not attendu.is_empty(), "⭐ Le catalogue écrit porte des états (%d)" % attendu.size())
	for champ in _champs_d_etat():
		var fiche: Object = champ[0]
		var nom: String = champ[1]
		var ou := _nom_du_champ(fiche, nom)
		_verifier(_est_outil(fiche), "⭐⭐ %s est porté par une fiche `@tool` (sans quoi l'inspecteur n'appelle rien)" % ou)
		_egal(
			_vocabulaire_propose(fiche, nom), attendu,
			"⭐⭐⭐ %s propose exactement les états du catalogue, dans leur ordre" % ou
		)
	_fin("Les champs qui portent un état proposent exactement les états ÉCRITS du catalogue")


## ==============================================================================
## 2. LES DEUX CHAMPS DE CATÉGORIE DE LEVÉE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LES LEVÉES PARLENT UN AUTRE VOCABULAIRE, ET IL EST FAIT DE DEUX MOITIÉS : les catégories que le CODE connaît
## (`GameConstants.get_categories_connues`) PUIS celles que les ÉTATS portent (`Statut.categorie` — « maladie »,
## « type_a »…). ⚠️ C'est ce qui fait qu'un mot neuf posé sur un état apparaît tout seul dans le menu d'une levée, et
## c'est mesuré ici : les deux champs lisent la MÊME porte, et la liste contient bien les deux moitiés.
func test_les_deux_champs_de_levee_partagent_le_meme_vocabulaire() -> void:
	_debut("Les levées et la catégorie d'un état proposent le même vocabulaire, en deux moitiés")
	var attendu := Statuts.get_categories_de_levee()
	# 1. LA PREMIÈRE MOITIÉ VIENT DU CODE : chaque catégorie connue de `GameConstants` est proposée.
	for mot in GameConstants.get_categories_connues():
		_verifier(attendu.has(str(mot)), "⭐ La catégorie du code « %s » est proposée" % str(mot))
	# 2. LA SECONDE VIENT DES ÉTATS ÉCRITS : chacune de leurs catégories est proposée, une seule fois.
	for id in Statuts.get_ids_des_fichiers():
		var statut: Statut = Statuts.get_statut(str(id))
		if statut == null:
			continue
		var categorie: String = statut.categorie.strip_edges()
		if categorie.is_empty():
			continue
		_verifier(attendu.has(categorie), "⭐⭐ La catégorie « %s » de l'état « %s » est proposée" % [categorie, str(id)])
	_verifier(
		_doublons(attendu).is_empty(),
		"⚠️ Aucun mot n'est proposé deux fois : %s" % str(_doublons(attendu))
	)
	# 3. ET LES DEUX CHAMPS L'ANNONCENT PAREIL : la levée d'un effet, et la catégorie d'un état.
	for champ in [[EffetCapacite.new(), "categories_dispel"], [Statut.new(), "categorie"]]:
		var fiche: Object = champ[0]
		var nom: String = champ[1]
		var ou := _nom_du_champ(fiche, nom)
		_verifier(_est_outil(fiche), "⭐⭐ %s est porté par une fiche `@tool`" % ou)
		_egal(
			_vocabulaire_propose(fiche, nom), attendu,
			"⭐⭐⭐ %s propose le vocabulaire des levées, dans l'ordre" % ou
		)
	_fin("Les levées et la catégorie d'un état proposent le même vocabulaire, en deux moitiés")


## ==============================================================================
## 3. UN MENU EST UNE AIDE, PAS UN VERROU
## ==============================================================================

## ⚠️⚠️ LA RÈGLE DE TOUT LE PROJET : la valeur rangée reste une CHAÎNE, et rien ne refuse un mot que le menu ne propose
## pas — c'est ce qui permet de taper un état nouveau avant de le déposer au catalogue, ou de garder la trace d'un état
## renommé. On le mesure sur les fiches elles-mêmes, jamais sur les données de l'auteur.
func test_un_mot_hors_menu_reste_permis() -> void:
	var titre := "Un état hors du catalogue se range quand même, et le moteur le lit tel quel"
	_debut(titre)
	var fiche := EffetCapacite.new()
	var inconnu := "etat_qui_n_existe_pas"
	# ⭐⭐⭐⭐⭐ LE CHAMP D'ÉTAT D'UN EFFET EST UNE LISTE (5 janv. 2027) : son ancien singulier `statut_inflige`
	# a été RETIRÉ, et la valeur hors catalogue se range dans `statuts_infliges` — relue par sa porte unique,
	# `les_etats_infliges`, qui la rend telle quelle (nettoyée, sans la juger).
	fiche.statuts_infliges = PackedStringArray([inconnu])
	_egal(
		fiche.les_etats_infliges(), PackedStringArray([inconnu]),
		"⭐⭐ Un état hors catalogue se range tel quel"
	)
	_verifier(
		not Statuts.get_ids_des_fichiers().has(inconnu),
		"…et il n'est PAS dans le catalogue : le menu ne l'aurait donc pas proposé"
	)
	# ⚠️ ET « poison » EST DEUX CHOSES, SANS JAMAIS SE CONFONDRE : c'est un type de dégâts ET un état. Le vocabulaire des
	# `types` porte les deux (`Statuts.get_vocabulaire_des_types_d_effet`), celui des ÉTATS ne porte que les états — c'est
	# exactement la séparation que l'auteur a demandée pour les types d'un effet.
	var etats := Statuts.get_ids_des_fichiers()
	var types_du_moteur := GameConstants.TYPES_D_EFFET
	_verifier(
		not etats.is_empty() and not types_du_moteur.is_empty(),
		"⭐ Les deux vocabulaires existent (états %d, mots du moteur %d)" % [etats.size(), types_du_moteur.size()]
	)
	for mot in types_du_moteur:
		if etats.has(mot):
			continue
		_verifier(
			not _vocabulaire_propose(EffetCapacite.new(), "statuts_infliges").has(mot),
			"⚠️ Le mot de moteur « %s » n'est PAS proposé par un champ d'état" % mot
		)
	_fin(titre)


## ==============================================================================
## LES OUTILS DE CET ESSAI
## ==============================================================================

## LES CHAMPS QUI PORTENT UN IDENTIFIANT D'ÉTAT, avec la fiche qui les porte. ⭐ C'est la SEULE liste que cet essai tienne :
## un champ s'ajoute ici, et il est éprouvé comme les autres (même catalogue, même ordre, fiche `@tool`).
## ⭐⭐⭐⭐⭐ ET LES TROIS CHAMPS D'ÉTAT DE LA CAPACITÉ ONT DISPARU (5 janv. 2027) au profit de ses EFFETS : ce qu'une
## capacité pose (`statuts_infliges`), lève (`statuts_leves`) ou protège (`statuts_immunises`) se lit désormais sur
## ses effets, et c'est eux que cet essai éprouve.
func _champs_d_etat() -> Array:
	return [
		[EffetCapacite.new(), "statuts_infliges"],
		[EffetCapacite.new(), "statuts_leves"],
		[EffetCapacite.new(), "statuts_immunises"],
		[FicheItem.new(), "statut_inflige"],
		[FicheItem.new(), "statut_porte"],
		[FicheEntite.new(), "statut_inflige"],
		[FicheEntite.new(), "statuts_immunises"],
		[FicheEntite.new(), "statuts_au_depart"],
		[DefinitionRace.new(), "statuts_immunises"],
		# ⚠️ La fiche du PIÈGE n'a plus de champ d'état : ses états vivent sur ses EFFETS (`EffetCapacite.statuts_infliges`).
		# ⚠️ La fiche d'ÉVÉNEMENT DE VOYAGE non plus (harmonisée avec les pièges) : ses états vivent sur ses EFFETS.
		# ⚠️ La fiche de PLACEABLE non plus : l'ancien `statut_utilisation` a disparu, l'état d'un usage vit
		# sur l'effet qui le pose (`EffetCapacite.statuts_infliges`).
	]


## LA FICHE EST-ELLE `@tool` ? C'est LA condition pour que l'inspecteur voie son menu : le moteur ne construit pas
## d'instance d'un script qui ne l'est pas, donc il n'appelle jamais son `_validate_property`. ⚠️ On lit la première
## ligne du script, et c'est le seul contrôle qu'un essai puisse faire de ce qui se passe dans l'éditeur.
func _est_outil(fiche: Object) -> bool:
	var script: Script = fiche.get_script()
	if script == null:
		return false
	return str(script.source_code).begins_with("@tool")


## Le nom lisible d'un champ d'essai (« effet_capacite.gd.statuts_infliges ») : dans un rapport, c'est ce qui dit OÙ
## regarder.
func _nom_du_champ(fiche: Object, champ: String) -> String:
	# ⚠️ `get_script()` REND UN Variant : le type s'écrit donc à la main, sans quoi l'avertissement d'inférence
	# (traité en erreur dans ce projet) arrête l'analyse du fichier.
	var script: Script = fiche.get_script()
	var fichier := "?"
	if script != null:
		fichier = str(script.resource_path).get_file()
	return "%s.%s" % [fichier, champ]


## LES MOTS QU'UN CHAMP À MENU PROPOSE, lus sur la fiche elle-même : son `hint_string` porte « 4/2:poison,sleep » pour un
## tableau ou un `PackedStringArray` (le type des éléments, puis les mots), et « poison,sleep » pour une chaîne. ⚠️ C'est
## ce que l'auteur voit dans son menu, donc ce que l'essai éprouve.
func _vocabulaire_propose(fiche: Object, champ: String) -> Array[String]:
	var mots: Array[String] = []
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) != champ:
			continue
		var indice := str(propriete["hint_string"])
		var deux_points := indice.find(":")
		if deux_points >= 0:
			indice = indice.substr(deux_points + 1)
		for mot in indice.split(",", false):
			mots.append(mot)
		return mots
	return mots


## LES MOTS PROPOSÉS PLUS D'UNE FOIS — deux cases pour un même mot se contrediraient à l'écran (« l'une cochée, l'autre
## non ») alors qu'elles écrivent la même valeur.
func _doublons(mots: Array) -> Array[String]:
	var comptes: Dictionary = {}
	for mot in mots:
		comptes[mot] = int(comptes.get(mot, 0)) + 1
	var doubles: Array[String] = []
	for mot in comptes.keys():
		if int(comptes[mot]) > 1:
			doubles.append(str(mot))
	return doubles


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
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET : un fichier qui pose un autre système et se fait interrompre par une
	# assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	echecs.clear()
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])
