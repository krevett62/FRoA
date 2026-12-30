extends Node

## LA TRADUCTION DES TEXTES — LE MÉCANISME, PAS LES TRADUCTIONS.
##
## Ce qui est éprouvé ici : un texte passé par `Traduction` change quand la langue change, et revient à sa
## source française quand elle n'a rien à dire ; les textes des fiches passent par la même porte ; les
## catalogues de `Languages/` portent bien ce que le jeu sait lire.
##
## ⚠️ AUCUN TEXTE DU JEU N'EST RECOPIÉ ICI. Les traductions d'essai sont inventées et posées EN MÉMOIRE pour la
## durée de l'essai (`_traduire`) : changer un libellé, un nom de monstre ou une formule du journal ne fait
## donc pas tomber ce fichier. Ce qui est lu du projet l'est par ses constantes
## (`JournalDeCombat.MOT_DU_JET`), ses fonctions (`Traduction.cle_de_donnee`) et ses fichiers.
##
## ⚠️ LA LANGUE EST GLOBALE, COMME LE SYSTÈME DE RÈGLES : chaque essai la rend au français, et `_debut` la
## repose avant de commencer — un essai interrompu ne laisse pas les suivants en anglais.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	# ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE SONT REDIRIGÉS : ce fichier écrit dans les options (Options.chemin).
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	Traduction.choisir(Traduction.LANGUE_SOURCE)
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


## Pose une traduction d'essai pour une langue, en mémoire : rien n'est écrit, rien n'est importé.
## Rend la langue pour que l'appelant la remette au français (c'est `_fin` qui s'en assure).
func _traduire(langue: String, messages: Dictionary) -> String:
	var traduction := Translation.new()
	traduction.locale = langue
	for source in messages:
		traduction.add_message(str(source), str(messages[source]))
	TranslationServer.add_translation(traduction)
	return langue


## ==============================================================================
## 1. UN TEXTE PASSE PAR LA LANGUE, ET RETOMBE SUR SA SOURCE
## ==============================================================================

func test_un_texte_suit_la_langue_et_retombe_sur_la_source() -> void:
	_debut("Un texte suit la langue, et retombe sur sa source quand elle ne dit rien")

	# ⚠️ UNE CLÉ INVENTÉE POUR L'ESSAI : elle n'appartient à aucun catalogue du projet.
	var source := "phrase d'essai qui n'existe nulle part"
	_egal(Traduction.texte(source), source, "En français, le texte est la source elle-même")

	_traduire("en", { source: "a test sentence that exists nowhere" })
	Traduction.choisir("en")
	_egal(
		Traduction.texte(source), "a test sentence that exists nowhere",
		"En anglais, le texte traduit remplace la source"
	)
	_egal(
		Traduction.texte("une autre phrase sans traduction"), "une autre phrase sans traduction",
		"Sans traduction pour cette clé, le texte français reste"
	)
	_egal(Traduction.texte(""), "", "Un texte vide reste vide")

	Traduction.choisir(Traduction.LANGUE_SOURCE)
	_egal(Traduction.texte(source), source, "Revenu en français, le texte est de nouveau la source")

	_fin("Un texte suit la langue, et retombe sur sa source quand elle ne dit rien")


## ==============================================================================
## 1 bis. EN FRANÇAIS AUSSI, LA COLONNE `fr` DU CATALOGUE RÉÉCRIT LE TEXTE D'ORIGINE
## ==============================================================================

## La colonne `fr` est le texte français que le jeu affiche : une ligne dont le `fr` a été réécrit dans
## `Languages/…csv` remplace la source (le texte du script, de la scène ou du `.tres`). On éprouve les deux
## chemins, celui des écrans (`texte`) et celui des fiches (`texte_de`) — avec des clés INVENTÉES pour
## l'essai, posées en mémoire comme les autres traductions.
func test_le_francais_se_reecrit_dans_le_catalogue() -> void:
	_debut("En français, une ligne réécrite du catalogue remplace le texte d'origine")

	var source := "phrase d'essai que le catalogue réécrit"
	_egal(Traduction.texte(source), source, "Sans ligne dans le catalogue, le français reste la source")
	_traduire("fr", { source: "la version réécrite dans le catalogue" })
	_egal(
		Traduction.texte(source), "la version réécrite dans le catalogue",
		"En français, la colonne fr réécrite est lue comme une traduction"
	)

	# Un texte de fiche : la clé (`objet/<id>/nom`) ne bouge pas quand le texte change, donc c'est bien la
	# ligne du catalogue qui tranche entre le `.tres` et ce qu'on lit en jeu.
	var fiche := FicheItem.new()
	fiche.id = "objet_d_essai_du_catalogue"
	fiche.nom = "nom source d'essai"
	var cle := Traduction.cle_de_donnee(fiche, "nom")
	_verifier(not cle.is_empty(), "La fiche d'essai a une clé de traduction (%s)" % cle)
	_egal(
		fiche.get_nom_affiche(), "nom source d'essai",
		"Sans ligne dans le catalogue, le nom de la fiche reste celui du défaut"
	)
	_traduire("fr", { cle: "nom réécrit dans le catalogue" })
	_egal(
		fiche.get_nom_affiche(), "nom réécrit dans le catalogue",
		"En français, la ligne fr du catalogue remplace le nom de la fiche"
	)

	Traduction.choisir(Traduction.LANGUE_SOURCE)
	_fin("En français, une ligne réécrite du catalogue remplace le texte d'origine")


## ==============================================================================
## 1 ter. LE TEXTE SURVIT À UN SERVEUR SANS LES TRADUCTIONS DU PROJET (ÉDITEUR GODOT)
## ==============================================================================

## Le journal de l'éditeur Godot s'était rempli d'une rafale de « String formatting error: not all arguments
## converted during string formatting. » : là-bas, les `.translation` du projet ne répondent pas à la langue
## du serveur, `texte(cle)` rendait la clé — ses `%s` avaient disparu — et `texte(cle) % valeurs` levait.
## On éprouve ici le mécanisme sans recopier aucun texte : serveur vidé, le français du catalogue revient
## quand même ; et `texte_formate` ne lève jamais sur un modèle qui n'attend pas ses valeurs.
func test_le_texte_survit_a_un_serveur_sans_les_catalogues() -> void:
	_debut("Un serveur de traductions sans les catalogues du projet rend quand même le français")

	var cle := ""
	var attendu := ""
	for nom in ExtraireLesTextes.FICHIERS_D_INTERFACE:
		var chemin := "%s/%s" % [Traduction.DOSSIER, str(nom)]
		if not FileAccess.file_exists(chemin):
			continue
		var fichier := FileAccess.open(chemin, FileAccess.READ)
		if fichier == null:
			continue
		var colonne := fichier.get_csv_line().find(Traduction.LANGUE_SOURCE)
		while colonne >= 0 and not fichier.eof_reached():
			var champs := fichier.get_csv_line()
			if champs.size() > colonne and not champs[0].is_empty() and not champs[colonne].is_empty():
				var texte_du_csv := champs[colonne]
				# Un texte à UN SEUL `%s` : c'est la forme que les écrans formatent avec `% valeur`.
				if texte_du_csv.count("%s") == 1 and not texte_du_csv.contains("%%") \
						and texte_du_csv.count("%") == 1:
					cle = champs[0]
					attendu = texte_du_csv
					break
		if not cle.is_empty():
			break
	_verifier(not cle.is_empty(), "Un catalogue d'interface porte une clé dont le texte porte un %s")
	if cle.is_empty():
		_fin("Un serveur de traductions sans les catalogues du projet rend quand même le français")
		return

	# ⚠️ LE SERVEUR EST VIDÉ POUR L'ESSAI, PUIS RESTAURÉ PLUS BAS : c'est le contexte de l'éditeur Godot, où
	# les `.translation` du projet ne répondent pas à la langue du serveur.
	TranslationServer.clear()
	Traduction._chargees = true
	var rendu := Traduction.texte(cle)
	_egal(rendu, attendu, "Sans traduction au serveur, le français du catalogue remplace la clé")
	_verifier(rendu != cle, "La clé n'est pas rendue telle quelle")
	# Le texte du secours porte encore son `%s` : l'appelant peut poser sa valeur sans lever.
	_egal(
		Traduction.texte(cle) % "X", attendu.replace("%s", "X"),
		"Le texte rendu par le secours garde son spécificateur, que l'appelant remplit"
	)
	_egal(
		Traduction.texte_formate("CLE_D_ESSAI_%s_et_%s", ["un"]), "CLE_D_ESSAI_%s_et_%s",
		"Un modèle qui n'attend pas le nombre de valeurs revient tel quel, sans lever"
	)
	_egal(
		Traduction.texte_formate("CLE_D_ESSAI_%s", ["un"]), "CLE_D_ESSAI_un",
		"Un modèle qui attend ses valeurs les reçoit"
	)

	# Les catalogues du projet reviennent au serveur pour les essais suivants.
	Traduction._chargees = false
	Traduction.langues()
	Traduction.choisir(Traduction.LANGUE_SOURCE)
	_verifier(
		not Traduction.texte(cle).is_empty() and Traduction.texte(cle) != cle,
		"Après restauration, la clé se traduit de nouveau par le serveur"
	)
	_fin("Un serveur de traductions sans les catalogues du projet rend quand même le français")


## Les valeurs se posent APRÈS la traduction : une langue qui retourne sa phrase (`%2$s ... %1$s`) doit
## pouvoir le faire — sinon « X attaque Y » deviendrait « Y attaque X » chez elle.
func test_les_valeurs_se_posent_apres_la_traduction() -> void:
	_debut("Les valeurs d'un texte traduit se posent après la traduction")

	var source := "%s avant %s"
	_traduire("en", { source: "%2$s BEFORE %1$s" })
	Traduction.choisir("en")
	_egal(
		Traduction.texte_formate(source, ["un", "deux"]), "deux BEFORE un",
		"Le traducteur choisit l'ordre de ses valeurs"
	)
	Traduction.choisir(Traduction.LANGUE_SOURCE)
	_egal(
		Traduction.texte_formate(source, ["un", "deux"]), "un avant deux",
		"…et en français, l'ordre de la source revient"
	)

	_fin("Les valeurs d'un texte traduit se posent après la traduction")


## ==============================================================================
## 2. LE JOURNAL DE COMBAT PASSE PAR LA LANGUE
## ==============================================================================

## Le journal est le texte le plus lu d'un combat : c'est lui qui doit suivre la langue. On éprouve le mot du
## dé, qui est une CONSTANTE du projet (`JournalDeCombat.MOT_DU_JET`) : si l'auteur change sa phrase, l'essai
## ne change pas avec elle.
func test_le_journal_de_combat_suit_la_langue() -> void:
	_debut("Une ligne du journal de combat suit la langue")

	var resultat := ResultatAttaque.new()
	resultat.issue = ResultatAttaque.Issue.TOUCHE
	resultat.degats = 5
	resultat.jet = 12
	resultat.attaque = 15
	resultat.defense = 12
	resultat.valide = true

	# Le mot du dé est une CLÉ sémantique portée par le catalogue : on lit son texte français par le
	# même chemin que le jeu, et l'essai anglais pose sa traduction sur CETTE clé.
	var cle_du_mot := JournalDeCombat.MOT_DU_JET
	var mot_francais := String(TranslationServer.translate(cle_du_mot))
	var ligne_fr := JournalDeCombat.ligne_attaque("Alpha", "Beta", resultat, "")
	_verifier(not mot_francais.is_empty() and not mot_francais.contains("_"),
		"En français, la clé du mot du dé a un texte lisible : « %s »" % mot_francais)
	_verifier(ligne_fr.contains(mot_francais), "En français, la ligne dit son mot du dé : « %s »" % ligne_fr)

	_traduire("en", { cle_du_mot: "ZZROLL" })
	Traduction.choisir("en")
	var ligne_en := JournalDeCombat.ligne_attaque("Alpha", "Beta", resultat, "")
	_verifier(ligne_en.contains("ZZROLL"), "En anglais, le journal écrit la traduction : « %s »" % ligne_en)
	_verifier(
		not ligne_en.contains(mot_francais),
		"…et n'écrit plus le mot français : « %s »" % ligne_en
	)

	Traduction.choisir(Traduction.LANGUE_SOURCE)
	_egal(
		JournalDeCombat.ligne_attaque("Alpha", "Beta", resultat, ""), ligne_fr,
		"Revenu en français, la ligne est exactement celle du départ"
	)

	_fin("Une ligne du journal de combat suit la langue")


## ==============================================================================
## 3. LES TEXTES DES FICHES PASSENT PAR LA LANGUE
## ==============================================================================

## Un objet du catalogue, lu sur le disque — jamais nommé en dur : le premier `.tres` d'objet qui porte un nom
## et une description fait l'affaire. On éprouve que le NOM lu par les écrans (`get_nom_affiche`) et la
## DESCRIPTION (`get_description_affichee`) passent par la langue, ainsi que sur une COPIE possédée — c'est
## elle que le joueur promène dans son sac, et elle a perdu son chemin de fichier.
func test_les_textes_des_objets_suivent_la_langue() -> void:
	_debut("Le nom et la description d'un objet suivent la langue, copie comprise")

	var modele: FicheItem = null
	for chemin in _tres_de("res://Resources/Items"):
		var fiche := load(chemin) as FicheItem
		if fiche != null and not fiche.nom.is_empty() and not fiche.description.is_empty() \
				and not fiche.id.is_empty():
			modele = fiche
			break
	if modele == null:
		_verifier(false, "Aucune fiche d'objet lisible dans res://Resources/Items")
		_fin("Le nom et la description d'un objet suivent la langue, copie comprise")
		return

	var cle_du_nom := Traduction.cle_de_donnee(modele, "nom")
	var cle_de_la_description := Traduction.cle_de_donnee(modele, "description")
	_verifier(not cle_du_nom.is_empty(), "Un objet du catalogue a une clé de traduction (%s)" % cle_du_nom)

	var copie: FicheItem = modele.creer_copie()
	_egal(
		Traduction.cle_de_donnee(copie, "nom"), cle_du_nom,
		"La copie possédée porte la MÊME clé que son modèle (son `id`, pas son chemin de fichier)"
	)

	_egal(modele.get_nom_affiche(), modele.nom, "En français, le nom affiché est celui de la fiche")
	_egal(
		copie.get_description_affichee(), modele.description,
		"En français, la description affichée est celle de la fiche"
	)

	_traduire("en", { cle_du_nom: "NOM TRADUIT", cle_de_la_description: "DESCRIPTION TRADUITE" })
	Traduction.choisir("en")
	_egal(modele.get_nom_affiche(), "NOM TRADUIT", "En anglais, le nom affiché est la traduction")
	_egal(copie.get_nom_affiche(), "NOM TRADUIT", "…et la copie possédée dit la même chose")
	_egal(
		copie.get_description_affichee(), "DESCRIPTION TRADUITE",
		"En anglais, la description affichée est la traduction"
	)

	Traduction.choisir(Traduction.LANGUE_SOURCE)
	_egal(modele.get_nom_affiche(), modele.nom, "Revenu en français, la fiche redit son nom")

	_fin("Le nom et la description d'un objet suivent la langue, copie comprise")


## ==============================================================================
## 3 bis. UNE FICHE D'UN AUTRE SYSTÈME PORTE LE SUFFIXE DE SON DOSSIER
## ==============================================================================

## Deux systèmes rangent des fiches de MÊME identifiant dans deux dossiers (`d100_ps4`, `d20_wizardry`) : sans
## suffixe, elles se disputeraient la même clé. On lit pour cela la PREMIÈRE fiche du dossier — jamais nommée
## en dur — et on éprouve que sa copie possédée, qui a perdu son chemin de fichier, porte la même clé.
func test_les_fiches_d_un_autre_systeme_prennent_le_suffixe_de_leur_dossier() -> void:
	_debut("Une fiche du classeur d100 prend le suffixe de son dossier, copie comprise")

	var modele: FicheItem = null
	for chemin in _tres_de("res://Resources/Items/d100_ps4"):
		var fiche := load(chemin) as FicheItem
		if fiche != null and not fiche.id.is_empty():
			modele = fiche
			break
	if modele == null:
		_fin("Une fiche du classeur d100 prend le suffixe de son dossier, copie comprise")
		return

	var cle := Traduction.cle_de_donnee(modele, "nom")
	_verifier(
		cle.contains(modele.id + Traduction.SUFFIXE_PS4),
		"La clé de la fiche porte le suffixe de son dossier (%s)" % cle
	)
	_egal(
		Traduction.cle_de_donnee(modele.creer_copie(), "nom"), cle,
		"La copie possédée garde la clé de son modèle, suffixe compris"
	)
	_egal(
		Traduction.suffixe_du_chemin("res://Resources/Items/d20_custom/exemple.tres"), "",
		"Une fiche du d20 garde sa clé nue"
	)

	_fin("Une fiche du classeur d100 prend le suffixe de son dossier, copie comprise")


## ==============================================================================
## 4. LES CATALOGUES PORTENT CE QUE LE JEU SAIT LIRE
## ==============================================================================

## Les catalogues thématiques de `Languages/` : ceux que le jeu regarde vraiment, et leur LISTE vient de
## l'outil qui les écrit (`ExtraireLesTextes.FICHIERS_…`) — jamais recopiée ici. On y cherche un texte de
## SCÈNE (lu dans le `.tscn`, jamais recopié ici) et la clé d'un OBJET du catalogue — donc ce que
## `Outils/extraire_les_textes.gd` a produit, relu par le même chemin que le jeu.
func test_les_catalogues_portent_les_textes_du_projet() -> void:
	_debut("Les catalogues thématiques de Languages/ portent un texte de scène et un texte de fiche")

	var textes_d_interface := _toutes_les_cles(ExtraireLesTextes.FICHIERS_D_INTERFACE)
	var cles_de_donnees := _toutes_les_cles(ExtraireLesTextes.FICHIERS_DE_DONNEES)
	_verifier(not textes_d_interface.is_empty(), "Un catalogue d'interface porte des textes")
	_verifier(not cles_de_donnees.is_empty(), "Un catalogue de données porte des clés")

	# Un texte de scène : le premier `text` non vide de la première scène du menu. C'est désormais une CLÉ
	# SÉMANTIQUE lue dans le fichier ; le texte français vit dans la colonne `fr` du catalogue.
	var cle_de_scene := _premier_texte_de_scene("res://Scenes/Menu")
	if not cle_de_scene.is_empty():
		_verifier(
			textes_d_interface.has(cle_de_scene),
			"La clé d'un texte de scène est dans un catalogue d'interface : « %s »" % cle_de_scene
		)
		# ⚠️ C'EST LA CLÉ QUE GODOT LIT TOUT SEUL : un `Control` dont le `text` vaut cette clé se traduit sans
		# une ligne de code (auto-traduction). On éprouve donc que le serveur de traductions rend le français
		# du catalogue pour cette clé.
		var rendu := String(TranslationServer.translate(cle_de_scene))
		_verifier(
			not rendu.is_empty() and rendu != cle_de_scene,
			"Godot rend le texte français du catalogue pour la clé de scène : « %s »" % rendu
		)

	# Une clé de fiche : celle d'un objet réel du catalogue, calculée par le jeu.
	for chemin in _tres_de("res://Resources/Items"):
		var fiche := load(chemin) as FicheItem
		if fiche == null or fiche.nom.is_empty():
			continue
		var cle := Traduction.cle_de_donnee(fiche, "nom")
		_verifier(cles_de_donnees.has(cle), "Un catalogue de données porte la clé du nom d'un objet : %s" % cle)
		break

	_fin("Les catalogues thématiques de Languages/ portent un texte de scène et un texte de fiche")


## ==============================================================================
## 4 bis. CHAQUE THÈME A SON FICHIER, ET UNE CLÉ N'EST QUE DANS UN SEUL
## ==============================================================================

## L'éclatement des catalogues par thème ne vaut que si chaque clé n'a qu'un domicile : deux fichiers qui
## porteraient la même clé se disputeraient sa traduction (selon l'ordre de chargement) et le traducteur ne
## saurait plus lequel corriger. On lit la liste des thèmes dans l'extracteur, jamais recopiée ici, et on
## éprouve que chaque fichier existe et qu'aucune clé n'apparaît deux fois.
func test_chaque_theme_a_son_fichier_et_aucune_cle_n_est_en_double() -> void:
	_debut("Chaque thème de Languages/ a son fichier, et aucune clé n'est en double")

	for genre in [ExtraireLesTextes.FICHIERS_D_INTERFACE, ExtraireLesTextes.FICHIERS_DE_DONNEES]:
		var noms: Array = genre
		var vues := {}
		for nom in noms:
			var chemin := "%s/%s" % [Traduction.DOSSIER, str(nom)]
			_verifier(FileAccess.file_exists(chemin), "Le fichier du thème existe : %s" % str(nom))
			for cle in _cles_du_catalogue(chemin):
				if vues.has(cle):
					_verifier(
						false,
						"La clé « %s » est dans deux fichiers : %s et %s" % [
							str(cle).replace("\n", " ").substr(0, 40), str(vues[cle]), str(nom),
						]
					)
				vues[cle] = nom

	_fin("Chaque thème de Languages/ a son fichier, et aucune clé n'est en double")


## ==============================================================================
## 5. LA LANGUE SE CHOISIT, SE RANGE, ET SE REND
## ==============================================================================

func test_la_langue_se_range_dans_les_options() -> void:
	_debut("La langue choisie se range dans les options, et un code inconnu retombe sur la source")

	Options.set_langue("en")
	_egal(Options.get_langue(), "en", "La langue écrite se relit")
	# ⚠️ « en » n'a pas de catalogue ICI : le démarrage ne doit donc pas laisser le jeu dans une langue que
	# personne ne parle — il retombe sur la source.
	Traduction.appliquer_la_langue_des_options()
	_egal(
		Traduction.langue(), Traduction.LANGUE_SOURCE,
		"Un code sans catalogue laisse le jeu dans sa langue source"
	)

	Options.set_langue("")
	Traduction.appliquer_la_langue_des_options()
	_egal(Traduction.langue(), Traduction.LANGUE_SOURCE, "Un code vide laisse le jeu dans sa langue source")

	# Les langues proposées : la source, toujours, et chaque code doublé d'un nom lisible.
	var langues := Traduction.langues()
	_verifier(langues.has(Traduction.LANGUE_SOURCE), "La langue source est toujours proposée")
	_verifier(
		Traduction.nom_de_langue(Traduction.LANGUE_SOURCE) != Traduction.LANGUE_SOURCE,
		"La langue source a un nom lisible dans la liste des options"
	)
	_egal(Traduction.nom_de_langue("xx"), "xx", "Une langue sans nom connu se nomme par son code")

	_fin("La langue choisie se range dans les options, et un code inconnu retombe sur la source")


## ⚠️⚠️ LE SOCLE REND AUSSI LA LANGUE : c'est lui qui empêche un essai interrompu de laisser les suivants en
## anglais (voir Tests/socle_du_projet.gd).
func test_le_socle_rend_la_langue() -> void:
	_debut("Le socle du projet rend la langue du jeu")

	Traduction.choisir("en")
	_egal(Traduction.langue(), "en", "La langue a bien changé")
	SocleDuProjet.rendre()
	_egal(Traduction.langue(), Traduction.LANGUE_SOURCE, "Le socle du projet rend la langue source")

	_fin("Le socle du projet rend la langue du jeu")


## ==============================================================================
## LES LECTURES DE FICHIERS
## ==============================================================================

## Les clés de tous les catalogues thématiques d'un genre (voir `ExtraireLesTextes.FICHIERS_…`), réunies dans
## un dictionnaire pour la recherche.
func _toutes_les_cles(noms: Array[String]) -> Dictionary:
	var cles := {}
	for nom in noms:
		cles.merge(_cles_du_catalogue("%s/%s" % [Traduction.DOSSIER, nom]))
	return cles


## Les clés d'un catalogue CSV, dans un dictionnaire pour la recherche.
func _cles_du_catalogue(chemin: String) -> Dictionary:
	var cles := {}
	if not FileAccess.file_exists(chemin):
		return cles
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	if fichier == null:
		return cles
	fichier.get_csv_line()
	while not fichier.eof_reached():
		var champs := fichier.get_csv_line()
		if not champs.is_empty() and not champs[0].is_empty():
			cles[champs[0]] = true
	fichier.close()
	return cles


## Les `.tres` d'un dossier, triés.
func _tres_de(dossier: String) -> Array[String]:
	var trouves: Array[String] = []
	var acces := DirAccess.open(dossier)
	if acces == null:
		return trouves
	for sous_dossier in acces.get_directories():
		trouves.append_array(_tres_de("%s/%s" % [dossier, sous_dossier]))
	for fichier in acces.get_files():
		if fichier.get_extension() == "tres":
			trouves.append("%s/%s" % [dossier, fichier])
	trouves.sort()
	return trouves


## Le premier `text` lisible d'une scène du dossier : c'est la forme sous laquelle un texte d'écran vit dans un
## `.tscn`, et la clé que Godot demandera tout seul.
func _premier_texte_de_scene(dossier: String) -> String:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return ""
	var fichiers := acces.get_files()
	fichiers.sort()
	for fichier in fichiers:
		if fichier.get_extension() != "tscn":
			continue
		# Un texte SIMPLE : une seule ligne, sans guillemet ni échappement — c'est exactement ce que
		# l'extracteur range tel quel dans le catalogue.
		var motif := RegEx.new()
		motif.compile("(?m)^text = \"([^\"]{4,60})\"$")
		for trouve in motif.search_all(FileAccess.get_file_as_string("%s/%s" % [dossier, fichier])):
			var texte := trouve.get_string(1)
			if not texte.contains("\n"):
				return texte
	return ""
