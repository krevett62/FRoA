extends Node

## ⭐⭐⭐⭐⭐ LES MENUS DES PETITES LISTES D'IDENTIFIANTS (25 déc. 2026 — demande de l'auteur, après que je lui ai expliqué
## ce que sa question de la veille visait vraiment : « ce ne sont pas des listes encodées, ce sont soit une ressource que
## l'on crée directement à l'intérieur de la ressource mère […] ou un lien direct vers fiche capacité/sort »).
##
## ⚠️⚠️ LA DISTINCTION EST TOUT LE FICHIER : un champ peut porter
##   • UNE RESSOURCE (un lien vers une fiche, ou une sous-ressource écrite dans la fiche mère) — c'est le cas des listes de
##     capacités et de l'inventaire, et F10 les montre en LIGNES ; l'essai qui éprouve leur libellé vit dans
##     `Tests/test_editeur_de_donnees.gd` ;
##   • UN IDENTIFIANT ÉCRIT À LA MAIN (« athletisme », « force ») — et c'est CEUX-LÀ que le menu aide ;
##   • un DICTIONNAIRE (les choix par niveau) ou une liste de choix qui n'a rien à voir avec ce fichier.
## L'auteur a retenu les deux premières formes ; les GRANDES listes d'identifiants (409 sorts, 219 pouvoirs) sont, elles,
## remises à plus tard — il a son idée sur le sujet (« on peut en rediscuter après si tu veux j'ai peut être une idée pour
## lister et filtrer selon le système »).
##
## ⚠️⚠️ AUCUN IDENTIFIANT N'EST ÉCRIT EN DUR ICI : les attendus se LISENT dans leur catalogue (`GameConstants` pour les
## compétences et les caractéristiques, `CatalogueCapacites` pour les dons). Un mot ajouté, une compétence renommée, un don
## déposé dans le catalogue : ces essais suivent tout seuls, et ne tombent jamais parce que la donnée a bougé.
##
## ⚠️ AUCUNE PARTIE N'EST SAUVEGARDÉE, AUCUN `.tres` N'EST ÉCRIT : les fiches sont fabriquées en mémoire, et c'est le
## FORMULAIRE de l'éditeur qui est monté pour vérifier le geste (cocher une case range l'identifiant).

var echecs: Array[String] = []


## ==============================================================================
## 1. LES COMPÉTENCES D'UNE CLASSE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE CHAMP QUI SERT VRAIMENT AUJOURD'HUI : `DefinitionClasse.competences_de_classe` est le seul des trois que les
## fiches du projet remplissent (quatorze d'entre elles — mesuré), et les identifiants s'y écrivaient à la main, dans
## l'inspecteur comme dans F10. Ils ont maintenant un menu, et le premier venu de ce menu est exactement celui du catalogue.
func test_les_competences_de_classe_proposent_le_catalogue() -> void:
	var titre := "Une classe choisit ses compétences dans le catalogue, plus à la main"
	_debut(titre)
	var classe := DefinitionClasse.new()
	_verifier(_est_outil(classe), "⭐⭐ DefinitionClasse est `@tool` (sans quoi l'inspecteur n'appelle rien)")
	var attendu := GameConstants.get_ids_des_competences()
	_verifier(attendu.size() >= 2, "⭐ Le catalogue des compétences porte des entrées (%d)" % attendu.size())
	_egal(
		_vocabulaire_propose(classe, "competences_de_classe"), attendu,
		"⭐⭐⭐ Le champ propose les identifiants du catalogue, dans leur ordre"
	)
	_egal(
		_doublons(_vocabulaire_propose(classe, "competences_de_classe")), [] as Array[String],
		"…et une seule fois chacune (un alias ne se propose pas deux fois)"
	)
	# ⭐⭐⭐ ET LE MENU SERT VRAIMENT, PAR LE GESTE DE L'ÉDITEUR : une case à cocher par compétence, et elle range
	# L'IDENTIFIANT — jamais le nom lisible, qui ne serait résolu par personne.
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(classe)
	var controle: Variant = formulaire.controles().get("competences_de_classe", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ L'éditeur de données montre des cases à cocher, et non un champ de texte")
	if controle is VBoxContainer:
		var cases: Array[CheckBox] = []
		for enfant in (controle as VBoxContainer).get_children():
			if enfant is CheckBox:
				cases.append(enfant as CheckBox)
		_egal(cases.size(), attendu.size(), "Une case par compétence du catalogue")
		if not cases.is_empty():
			cases[0].button_pressed = true
			_egal(classe.competences_de_classe.size(), 1, "Cocher range une compétence…")
			if classe.competences_de_classe.size() == 1:
				_egal(
					str(classe.competences_de_classe[0]), attendu[0],
					"…et c'est bien l'identifiant du catalogue, pas son nom affiché"
				)
			cases[0].button_pressed = false
			_egal(classe.competences_de_classe.size(), 0, "Décocher la retire de la classe")
	formulaire.free()
	_fin(titre)


## ==============================================================================
## 2. LES CARACTÉRISTIQUES QU'UNE RACE N'A PAS
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE MENU SUIT LE SYSTÈME DE LA RACE, et c'est tout l'intérêt : les deux systèmes du projet n'ont pas les mêmes
## caractéristiques, et c'est le SYSTÈME qui le dit partout ailleurs (`FicheEntite._ouvrir_un_choix` demande exactement la
## même liste pour les points à répartir d'une montée de niveau). Un menu écrit une fois pour toutes proposerait donc au
## cyborg du d100 des mots que son système ne connaît pas.
func test_la_race_choisit_ses_caracteristiques_manquantes() -> void:
	var titre := "Une race dit ses caractéristiques manquantes dans la liste de SON système"
	_debut(titre)
	_verifier(
		GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.D20)
			!= GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.D100),
		"⭐⭐ Les deux systèmes n'ont pas les mêmes caractéristiques (sans quoi ce menu ne prouverait rien)"
	)
	for systeme in [GameConstants.SystemeRegles.D20, GameConstants.SystemeRegles.D100]:
		# ⚠️ UNE FICHE NEUVE À CHAQUE TOUR : le menu se relit sur une instance DÉJÀ réglée, jamais sur une liste que
		# Godot aurait gardée d'une lecture à l'autre.
		var race := DefinitionRace.new()
		race.systeme = systeme
		if not _est_outil(race):
			_verifier(false, "⭐⭐ DefinitionRace est `@tool` (sans quoi l'inspecteur n'appelle rien)")
			continue
		var attendu := GameConstants.get_stats_du_systeme(systeme)
		_verifier(not attendu.is_empty(), "⭐ Le système %s a ses caractéristiques (%d)" % [str(systeme), attendu.size()])
		_egal(
			_vocabulaire_propose(race, "sans_caracteristiques"), attendu,
			"⭐⭐⭐ La liste proposée est celle du système %s" % str(systeme)
		)
	_fin(titre)


## ==============================================================================
## 3. LES DONS QU'UNE CLASSE PROPOSE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE MENU DES DONS SE LIT SUR LE CATALOGUE DES CAPACITÉS, ET SUR RIEN D'AUTRE : c'est LE POOL que la montée de
## niveau emploie quand la classe ne dit rien (`FicheEntite.get_candidats_choix`). ⚠️ L'essai le vérifie en recalculant ce
## pool — donc il passe aussi bien aujourd'hui (le catalogue ne porte aucun don) que le jour où l'auteur en ajoute.
##
## ⚠️⚠️ LE PIÈGE QU'IL GARDE, ET QUI EST RÉEL : les « signes de chance » de d20 sont des dons de catégorie « Don », mais ils
## sont rangés dans `Resources/Feats`, un dossier que ce catalogue NE FOUILLE PAS (mesuré le 25 déc. 2026 : il ne fouille
## que `Resources/Powers`). Les proposer ici écrirait des identifiants que la montée de niveau ne saurait pas résoudre —
## c'est le genre d'aide qui doit rester branchée sur ce que le JEU lit.
func test_le_menu_des_dons_suit_le_catalogue() -> void:
	var titre := "Le menu des dons propose ce que le catalogue des capacités connaît, et rien d'autre"
	_debut(titre)
	var classe := DefinitionClasse.new()
	var attendu: Array[String] = []
	for capacite in CatalogueCapacites.get_par_categorie("Don", int(classe.systeme)):
		attendu.append(capacite.id)
	var proposes := _vocabulaire_propose(classe, "dons_disponibles")
	_egal(proposes, attendu, "⭐⭐⭐ Le champ propose les identifiants des dons du catalogue de son système")
	if attendu.is_empty():
		print("    (le catalogue des capacités ne porte aucun don aujourd'hui : le champ reste donc un texte libre)")
	for signe in SignesDeChance.get_les_signes():
		if attendu.has(signe.id):
			continue
		_verifier(
			not proposes.has(signe.id),
			"⚠️ Le signe de chance « %s » n'est pas proposé comme don : le jeu ne le résoudrait pas" % signe.id
		)
	_fin(titre)


## ==============================================================================
## LES OUTILS DES ESSAIS
## ==============================================================================

## LA FICHE EST-ELLE `@tool` ? C'est LA condition pour que l'inspecteur voie son menu : le moteur ne construit pas
## d'instance d'un script qui ne l'est pas, donc il n'appelle jamais son `_validate_property`. ⚠️ On lit la première
## ligne du script, et c'est le seul contrôle qu'un essai puisse faire de ce qui se passe dans l'éditeur.
func _est_outil(fiche: Object) -> bool:
	var script: Script = fiche.get_script()
	if script == null:
		return false
	return str(script.source_code).begins_with("@tool")


## LES MOTS QU'UN CHAMP À MENU PROPOSE, lus sur la fiche elle-même : son `hint_string` porte « 4/2:athletisme,perception »
## (le type des éléments, puis les mots). ⚠️ C'est ce que l'auteur voit dans son menu, donc ce que l'essai éprouve.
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


## LES MOTS PROPOSÉS PLUS D'UNE FOIS : deux cases pour un même mot se contrediraient à l'écran (l'une cochée, l'autre non)
## alors qu'elles écrivent la même valeur.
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
