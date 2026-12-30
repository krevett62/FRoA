extends Node
## ⭐⭐⭐⭐⭐ L'ÉDITEUR DE DONNÉES (24 déc. 2026, demande de l'auteur : « une scène qui permettrait de créer/éditer/
## sauvegarder les ressources utilisées dans le jeu ... une interface plus agréable pour la création/édition de data »).
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UN CONTENU, C'EST LA MÉCANIQUE : que la table des familles désigne de
## vrais fichiers portant la classe annoncée, que le formulaire monte un champ pour ce qu'une fiche contient vraiment, que
## ce qu'on écrit arrive dans la ressource ET dans le fichier, et qu'une fiche neuve sache se créer. Aucun essai ne se
## pose sur une valeur du catalogue : ils lisent la table, la classe et les fichiers, et ne comparent que ce qu'ils ont
## eux-mêmes écrit.
##
## ⚠️⚠️⚠️ ET RIEN D'ICI NE DOIT ÉCRIRE UN OCTET DANS `res://Resources/` — C'EST LA RÈGLE LA PLUS IMPORTANTE DU FICHIER.
## Tout ce qui s'enregistre passe par `user://test_tmp/editeur_de_donnees/`, et l'essai de l'enregistrement va jusqu'à
## comparer le TEXTE d'un fichier du catalogue avant et après, pour prouver qu'il n'a pas bougé.
##
## ⚠️ IL NE SE POSE PAS SUR LES NOMS DES FAMILLES DE LA TABLE (si l'auteur en renomme une, rien ne tombe) : il les
## parcourt toutes et retrouve celle d'une classe en la cherchant.

const CHEMIN_ECRAN: String = "res://Scenes/Editor/editeur_de_donnees.tscn"
const CHEMIN_MENU: String = "res://Scenes/Debug/menu_debug.gd"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/editeur_de_donnees"

var echecs: Array[String] = []


func _init() -> void:
	# ⚠️⚠️ CET ESSAI NE REDIRIGE AUCUN CHEMIN D'ÉCRITURE, ET C'EST MESURÉ (24 déc. 2026) : il n'en a pas besoin — il
	# n'appelle jamais `GameState.sauvegarder_partie`, ne touche ni aux options ni aux régions, et tout ce qu'il écrit va
	# dans `user://test_tmp/editeur_de_donnees/` par un chemin qu'il donne lui-même.
	#
	# ⚠️⚠️⚠️ ET REDIRIGER QUAND MÊME A COÛTÉ QUATRE SUITES : `Options.chemin` et `DefinitionsRegions.dossier_regions` sont
	# des `static var`, donc leur valeur SURVIT à ce fichier et s'applique aux suivants — mesuré le même jour, quatre
	# essais sont tombés (les trois « entrées de donjon », qui ont besoin des VRAIES régions du projet, et une suite de
	# création). La règle du projet est de rediriger AVANT d'écrire, pas de rediriger par précaution : ici, on n'écrit rien.
	pass


## ==============================================================================
## LA TABLE DES FAMILLES
## ==============================================================================

func test_la_table_des_familles_tient_ensemble() -> void:
	_debut("Chaque famille dit une classe, un script et des dossiers qui vont ensemble")
	var familles := CatalogueDeDonnees.familles()
	_verifier(familles.size() >= 10, "⭐⭐ La table propose de quoi travailler (%d familles)" % familles.size())
	var noms: Array[String] = []
	for famille in familles:
		var nom := str(famille.get("nom", ""))
		var classe := str(famille.get("classe", ""))
		var script := str(famille.get("script", ""))
		_verifier(not nom.is_empty(), "⚠️ Une famille sans nom : %s" % str(famille))
		_verifier(not noms.has(nom), "⚠️ Deux familles portent le nom « %s »" % nom)
		noms.append(nom)
		_verifier(not classe.is_empty(), "⚠️ « %s » ne dit pas sa classe" % nom)
		# ⚠️⚠️ LE SCRIPT EST LA VÉRITÉ DE LA CLASSE : c'est lui qui fabrique une fiche neuve, donc s'il ne dit pas la même
		# chose que la table, une fiche neuve naîtrait d'une autre classe que celle annoncée.
		var charge: Script = load(script) as Script
		_verifier(charge != null, "⚠️ « %s » : le script ne se charge pas (%s)" % [nom, script])
		if charge != null:
			_egal(
				charge.get_global_name(), classe,
				"⭐⭐ « %s » dit porter %s, et son script dit" % [nom, classe]
			)
		var dossiers: Array = famille.get("dossiers", [])
		_verifier(not dossiers.is_empty(), "⚠️ « %s » n'a aucun dossier" % nom)
		for dossier in dossiers:
			_verifier(
				str(dossier).begins_with("res://"),
				"⚠️ « %s » : chemin hors du projet (%s)" % [nom, str(dossier)]
			)
			_verifier(
				DirAccess.dir_exists_absolute(str(dossier)),
				"⚠️ « %s » : le dossier n'existe pas (%s)" % [nom, str(dossier)]
			)
	_fin("Chaque famille dit une classe, un script et des dossiers qui vont ensemble")


func test_chaque_famille_designe_ses_vrais_fichiers() -> void:
	_debut("Les dossiers d'une famille contiennent bien des .tres de sa classe")
	for famille in CatalogueDeDonnees.familles():
		var nom := str(famille["nom"])
		var classe := str(famille["classe"])
		var chemins := CatalogueDeDonnees.fichiers(famille["dossiers"])
		if chemins.is_empty():
			print("  (la famille « %s » est vide : rien à vérifier, l'écran le dit aussi)" % nom)
			continue
		var mauvais := 0
		for chemin in chemins:
			if not chemin.ends_with(".tres") or not FileAccess.file_exists(chemin):
				mauvais += 1
		_egal(mauvais, 0, "⚠️ Tous les fichiers de « %s » sont des .tres lisibles (%d)" % [nom, chemins.size()])
		var trie := chemins.duplicate()
		trie.sort()
		_egal(chemins, trie, "…et la liste est triée (l'écran s'y appuie)")
		# ⭐⭐ LA CLASSE EST VÉRIFIÉE SUR LES PREMIERS FICHIERS, PAS SUR TOUS : charger 1 400 objets prendrait des secondes
		# pour ne rien dire de plus, et UN fichier étranger dans un dossier n'est pas un défaut (l'écran monte le
		# formulaire de la classe RÉELLE de ce qu'il ouvre, pas de celle qu'on attendait).
		var examines: int = mini(5, chemins.size())
		var correspondances := 0
		for i in range(examines):
			var fiche: Resource = load(chemins[i]) as Resource
			if fiche == null or fiche.get_script() == null:
				continue
			if str((fiche.get_script() as Script).get_global_name()) == classe:
				correspondances += 1
		_verifier(
			correspondances > 0,
			"⭐⭐ « %s » : aucun des %d premiers fichiers ne porte %s" % [nom, examines, classe]
		)
	_fin("Les dossiers d'une famille contiennent bien des .tres de sa classe")


## ==============================================================================
## LE FORMULAIRE — celui qui se fabrique à partir de la classe
## ==============================================================================

func test_le_formulaire_montre_les_champs_et_les_remplit() -> void:
	_debut("Le formulaire se fabrique tout seul, et ce qu'on y écrit arrive dans la fiche")
	var fiche := FicheBoutique.new()
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(fiche)
	_verifier(
		formulaire.controles().size() > 3,
		"⭐⭐ Le formulaire monte des champs sans qu'on les lui nomme (%d)" % formulaire.controles().size()
	)
	# ⚠️ « id » ET « nom » SONT STRUCTURELS : l'écran écrit l'`id` d'une fiche neuve, et TOUTE fiche de ce projet en a un.
	_verifier(formulaire.controles().has("id"), "⭐⭐⭐ Chaque fiche a un « id », et il est modifiable ici")
	_verifier(formulaire.controles().has("nom"), "…et un « nom »")
	formulaire.ecrire("nom", "Boutique d'essai")
	_egal(fiche.nom, "Boutique d'essai", "⭐⭐ Ce qui s'écrit dans le formulaire arrive dans la fiche")
	# ⚠️⚠️ LES PROPRIÉTÉS DE `Resource` NE SONT PAS PROPOSÉES : les montrer laisserait croire qu'on renomme une fiche
	# alors qu'un `resource_name` ne change rien au jeu.
	for ecartee in FormulaireDeRessource.PROPRIETES_ECARTEES:
		_verifier(
			not formulaire.controles().has(ecartee),
			"⚠️ « %s » n'est pas proposé (ce n'est pas une donnée du jeu)" % ecartee
		)
	# ⭐⭐⭐ LES PHRASES FRANÇAISES SONT LUES DANS LE SCRIPT : les fiches documentent leurs champs, et c'est ce texte qui
	# sert d'infobulle. On ne vérifie pas UNE phrase (elles changent avec la documentation) mais qu'il y en a.
	var lues := 0
	for champ in formulaire.controles():
		if not formulaire.phrase_de(str(champ)).is_empty():
			lues += 1
	_verifier(lues >= 5, "⭐⭐ Le formulaire lit les phrases des champs dans le script (%d)" % lues)
	formulaire.free()
	_fin("Le formulaire se fabrique tout seul, et ce qu'on y écrit arrive dans la fiche")


## ⭐⭐⭐⭐⭐ LES GROUPES SE REPLIENT COMME UNE ARBORESCENCE (24 déc. 2026, demande de l'auteur : « tu peux faire en sorte
## que les "groupes" des différentes valeurs à l'export soit dans un groupement masqué au début (comme une arborescence) »).
##
## ⚠️⚠️ CE QUI EST VERROUILLÉ ICI N'EST PAS LE DESSIN, C'EST QU'UN GROUPE FERMÉ NE PERDE RIEN : les groupes sont repliés au
## départ, se déplient et se referment — ET AUCUN CHAMP NE DISPARAÎT. Sans cette dernière vérification, un formulaire qui ne
## construirait que le groupe ouvert aurait l'air de marcher, et enregistrerait une fiche vidée de tout ce qu'on n'a pas
## déplié : c'est le genre de défaut qui ne se voit qu'après avoir écrasé une donnée.
func test_les_groupes_se_replient_sans_perdre_de_champ() -> void:
	_debut("Replié au départ, repliable, et aucun champ ne disparaît")
	var fiche := FicheBoutique.new()
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(fiche)
	_verifier(formulaire.sections().size() >= 2, "⭐⭐ Une fiche se présente en groupes (%d)" % formulaire.sections().size())
	var champs_avant := formulaire.controles().size()
	for groupe in formulaire.sections():
		_verifier(
			not (formulaire.sections()[groupe]["contenu"] as Control).visible,
			"⚠️ Le groupe « %s » est REPLIÉ à l'ouverture" % str(groupe)
		)
	formulaire.deplier_tout(true)
	for groupe in formulaire.sections():
		_verifier(
			(formulaire.sections()[groupe]["contenu"] as Control).visible,
			"⭐⭐ « Tout déplier » ouvre le groupe « %s »" % str(groupe)
		)
	formulaire.deplier_tout(false)
	for groupe in formulaire.sections():
		_verifier(
			not (formulaire.sections()[groupe]["contenu"] as Control).visible,
			"⭐⭐ « Tout replier » referme le groupe « %s »" % str(groupe)
		)
	_egal(
		formulaire.controles().size(), champs_avant,
		"⚠️⚠️⚠️ Replier ne retire AUCUN champ (sinon enregistrer écraserait ce qu'on n'a pas ouvert)"
	)
	formulaire.ecrire("nom", "Écrit groupe replié")
	_egal(fiche.nom, "Écrit groupe replié", "…et un champ replié s'écrit quand même")
	formulaire.free()
	_fin("Replié au départ, repliable, et aucun champ ne disparaît")


## ⭐⭐⭐⭐⭐ UNE LISTE DE RÉFÉRENCES SE CHOISIT PAR SON NOM (24 déc. 2026).
##
## ⚠️⚠️ CE QUE CET ESSAI AURAIT DÛ VOIR, ET QU'IL VOIT MAINTENANT : un champ qui porte une LISTE de ressources
## (`boutiques` d'un lieu, `stock_initial` d'une boutique) tombait d'abord dans le champ de texte prévu pour les valeurs
## simples, et l'écran affichait « res://Resources/Shops/marchand.tres<Resource#-9223371881682303028> » — le NUMÉRO DE
## MÉMOIRE d'une ressource. La cause était un drapeau de Godot mal nommé (les tableaux sont annoncés par
## `PROPERTY_HINT_TYPE_STRING`, pas `PROPERTY_HINT_ARRAY_TYPE`), et le premier essai ne l'avait pas vu parce qu'il
## comptait les CHAMPS au lieu de regarder leur FORME. C'est cette forme qu'on verrouille ici.
func test_une_liste_de_references_se_choisit_par_son_nom() -> void:
	_debut("Un champ qui porte une liste de ressources offre des boutons, jamais une adresse mémoire")
	var famille := _famille_de_la_classe("FicheSite")
	_verifier(not famille.is_empty(), "⭐⭐ La table connaît les lieux")
	if famille.is_empty():
		_fin("Un champ qui porte une liste de ressources offre des boutons, jamais une adresse mémoire")
		return
	var chemins := CatalogueDeDonnees.fichiers(famille["dossiers"])
	_verifier(not chemins.is_empty(), "…et leur dossier contient des fichiers")
	if chemins.is_empty():
		_fin("Un champ qui porte une liste de ressources offre des boutons, jamais une adresse mémoire")
		return
	var lieu: Resource = load(chemins[0]) as Resource
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(lieu)
	var listes_de_references := 0
	for nom in formulaire.controles():
		var controle: Variant = formulaire.controles()[nom]
		if controle is VBoxContainer:
			for enfant in (controle as VBoxContainer).get_children():
				if enfant is Button:
					listes_de_references += 1
					break
		# ⚠️⚠️ ET AUCUN CHAMP NE MONTRE L'ADRESSE D'UNE RESSOURCE : c'est la signature exacte du défaut.
		_verifier(
			not _texte_de(controle).contains("Resource#"),
			"⚠️⚠️ « %s » montre une adresse mémoire au lieu du nom d'une ressource" % str(nom)
		)
	_verifier(
		listes_de_references > 0,
		"⭐⭐⭐ Une liste de références se présente en boutons (une par entrée, plus « Ajouter »)"
	)
	formulaire.free()
	_fin("Un champ qui porte une liste de ressources offre des boutons, jamais une adresse mémoire")


## ⭐⭐⭐⭐⭐ LE PREMIER TABLEAU DE RESSOURCES D'UN EFFET (7 janv. 2027) : `EffetCapacite.types_capacites` remplace le champ
## singulier `type_capacite` — demande de l'auteur : « si tu peux passer typeCapacite en array plutot qu'en simple valeur
## comme le reste des immunites ». ⚠️ C'est le PREMIER tableau de RESSOURCES d'un effet (les autres listes du même genre
## portent des MOTS), donc on verrouille les deux choses qui se perdraient en silence : l'écran l'affiche en BOUTONS —
## nommés, jamais une adresse mémoire, le défaut du 25 déc. 2026 — et les portes d'écriture le laissent TYPÉ, sans quoi
## un enregistrement perdrait le type de ses éléments (l'immunité ne nommerait plus personne).
func test_une_immunite_a_plusieurs_capacites_se_regle_a_l_ecran() -> void:
	_debut("Un effet qui protège de plusieurs capacités se règle par des boutons")
	# ⚠️ LES CAPACITÉS SONT MONTÉES ICI : aucune donnée du catalogue n'est citée.
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.IMMUNITE_CAPACITE
	var premiere := FicheCapacite.new()
	premiere.id = "essai_premiere"
	premiere.nom = "Première d'essai"
	var seconde := FicheCapacite.new()
	seconde.id = "essai_seconde"
	seconde.nom = "Seconde d'essai"
	var nommees: Array[FicheCapacite] = [premiere, seconde]
	effet.types_capacites = nommees

	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(effet)
	var controle: Variant = formulaire.controles().get("types_capacites", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ La liste des capacités se monte en lignes, comme toute référence")
	if controle is VBoxContainer:
		var montre := _texte_de(controle)
		for capacite in [premiere, seconde]:
			_verifier(
				montre.contains(capacite.id),
				"…et « %s » s'y lit par son nom" % capacite.id
			)
		_verifier(
			not montre.contains("Resource#"),
			"⚠️⚠️ Et jamais l'adresse mémoire d'une ressource"
		)
	# LES PORTES D'ÉCRITURE : ajouter, retirer, et rester typé.
	formulaire.ajouter_dans("types_capacites", FicheCapacite.new())
	_egal(effet.types_capacites.size(), 3, "L'écran ajoute une troisième capacité")
	formulaire.retirer_de("types_capacites", 0)
	_egal(effet.types_capacites.size(), 2, "…et le retrait en enlève une")
	_egal(
		effet.types_capacites.get_typed_builtin(), TYPE_OBJECT,
		"⭐⭐⭐ Et la liste RESTE typée : un Array nu perdrait le type de ses éléments à l'enregistrement"
	)
	formulaire.free()
	_fin("Un effet qui protège de plusieurs capacités se règle par des boutons")


## ⭐⭐⭐⭐⭐ UN TABLEAU DE TYPES DE DÉGÂTS SE COCHE, ET RANGE LE RANG (7 janv. 2027) : `EffetCapacite.types_degats_proteges`
## remplace le `type_degats` DE TOUTES LES PROTECTIONS — demande de l'auteur : « pour ce qui est des immunités à un type
## de dégâts ou d'attaque on pourrait passer par un array aussi comme les statuts/capacités ? », puis, l'idée étendue
## aux résistances : « ok ça paraît bien aussi ». ⚠️ C'est le cas SYMÉTRIQUE de `armes_maitrisees` : un tableau
## d'ENTIERS à menu, donc on verrouille les deux choses qui se perdraient en silence — l'écran en fait des CASES À
## COCHER (une par type, lues sur l'énuméré lui-même), et cocher range le RANG du type.
func test_une_immunite_a_plusieurs_types_de_degats_se_coche_a_l_ecran() -> void:
	var titre := "Un effet qui protège de plusieurs types de dégâts se coche, et range leurs rangs"
	_debut(titre)
	# ⚠️ LES TYPES SE LISENT SUR L'ÉNUMÉRÉ DU MOTEUR : rien n'est recopié du catalogue, et un type ajouté demain se
	# trouvera dans la liste sans qu'on touche à cet essai.
	var types: Array = GameConstants.TypeDegats.keys()
	_verifier(types.size() > 2, "⭐⭐ Les types de dégâts du moteur se lisent (%d)" % types.size())
	if types.size() < 3:
		_fin(titre)
		return
	var feu := int(types.find("FEU"))
	var poison := int(types.find("POISON"))

	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.IMMUNITE_TYPE_DEGATS
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(effet)
	var controle: Variant = formulaire.controles().get("types_degats_proteges", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ La liste se monte en une case par type, jamais en nombres à saisir")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	var cases: Array[CheckBox] = []
	for enfant in (controle as VBoxContainer).get_children():
		if enfant is CheckBox:
			cases.append(enfant as CheckBox)
	_egal(cases.size(), types.size(), "Une case par type de dégâts du moteur")

	# ⭐⭐⭐⭐ LE GESTE DE L'AUTEUR : il en coche DEUX — c'est tout l'objet du tableau.
	cases[feu].button_pressed = true
	cases[poison].button_pressed = true
	_egal(
		effet.types_degats_proteges, [feu, poison] as Array[int],
		"⭐⭐⭐ Cocher range le RANG des deux types (feu et poison) dans un seul tableau"
	)
	_egal(effet.types_degats_proteges.get_typed_builtin(), TYPE_INT, "…et la liste RESTE typée")
	# ⚠️ ET DÉCOCHER L'EN RETIRE : sans cela, un type coché par erreur rendrait la créature insensible pour de bon.
	cases[feu].button_pressed = false
	_egal(effet.types_degats_proteges, [poison] as Array[int], "Décocher retire ce type-là, et laisse l'autre")
	formulaire.free()
	_fin(titre)


## ⭐⭐⭐⭐ UNE LISTE DE FAMILLES SE COCHE, ET RANGE LE MOT (25 déc. 2026).
##
## ⚠️⚠️ CE QUI EST VERROUILLÉ ICI EST LE PLUS SILENCIEUX DES DÉFAUTS : `DefinitionClasse.armes_maitrisees` est une liste de
## MOTS (`Array[String]`, avec le menu des familles recopié du catalogue), et un formulaire qui rangerait le RANG d'un mot
## au lieu du mot — ce qu'il fait pour les énumérés d'entiers — écrirait un entier dans une liste de chaînes. Rien ne
## planterait : la classe ne maîtriserait simplement plus jamais rien, et la faute ne se verrait qu'en combat, des mois
## plus tard. On coche donc pour de vrai, et on relit ce qui est rangé.
func test_une_liste_de_familles_se_coche_et_range_le_mot() -> void:
	var titre := "Une liste de mots à menu se coche, et range le mot lui-même"
	_debut(titre)
	# ⚠️ LES MOTS SE LISENT SUR LA CLASSE (son `hint_string`), ils ne sont pas recopiés : si l'auteur élargit le
	# vocabulaire des familles, cet essai suit tout seul.
	var familles := _mots_proposes(DefinitionClasse.new(), "armes_maitrisees")
	_verifier(familles.size() >= 2, "⭐⭐ La classe propose les familles d'armes (%d)" % familles.size())
	if familles.size() < 2:
		_fin(titre)
		return

	var classe := DefinitionClasse.new()
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(classe)
	var controle: Variant = formulaire.controles().get("armes_maitrisees", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ La liste se monte en une case par famille, pas en texte libre")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	var cases: Array[CheckBox] = []
	for enfant in (controle as VBoxContainer).get_children():
		if enfant is CheckBox:
			cases.append(enfant as CheckBox)
	_egal(cases.size(), familles.size(), "Une case par mot proposé, dans l'ordre du catalogue")
	if cases.is_empty():
		formulaire.free()
		_fin(titre)
		return

	# ⭐⭐⭐ LE GESTE DE L'AUTEUR, ET CE QU'IL RANGE : le MOT, jamais son rang.
	cases[0].button_pressed = true
	_egal(
		classe.armes_maitrisees, [familles[0]] as Array[String],
		"⭐⭐⭐ Cocher range le MOT de la famille dans la liste de la classe"
	)
	# ⚠️ ET DÉCOCHER L'EN RETIRE : sans cela, une famille cochée par erreur ne pourrait plus jamais l'être.
	cases[0].button_pressed = false
	_verifier(classe.armes_maitrisees.is_empty(), "Décocher retire la famille de la liste")
	formulaire.free()
	_fin(titre)


## ⭐⭐⭐⭐⭐ UN MOT HORS MENU NE DISPARAÎT JAMAIS DE L'ÉCRAN (25 déc. 2026).
##
## ⚠️⚠️ C'EST LA RÈGLE QUI REND LES LISTES À MENU UTILISABLES. Depuis le 25 déc. 2026 le menu du champ `types` propose
## les DEUX moitiés du vocabulaire — les mots du MOTEUR (les types de dégâts, « spell », « objet ») PUIS les identifiants
## d'ÉTATS du catalogue, que la fiche calcule et lui donne au moment de l'afficher (voir `MenusDeLInspecteur`). ⭐ Il
## reste pourtant des mots que ni l'une ni l'autre ne connaît : un état RENOMMÉ ou RETIRÉ du catalogue, dont une fiche
## garde la trace. Sans cette règle, ouvrir cette fiche CACHERAIT ce mot : l'auteur croirait l'avoir perdu — et un
## formulaire qui ne montre pas ce qu'il enregistre est pire qu'un champ libre.
##
## ⭐ Le mot hors menu se montre COCHÉ, et le décocher le retire vraiment (c'est le même geste que les autres).
func test_un_mot_hors_menu_ne_disparait_pas_de_l_ecran() -> void:
	var titre := "Un mot que le menu ne propose pas se montre quand même, et se retire"
	_debut(titre)
	var effet := EffetCapacite.new()
	# ⚠️ AUCUN MOT DU PROJET N'EST RECOPIÉ ICI : le témoin est FABRIQUÉ, et on le rallonge tant qu'il tombe sur un mot que
	# le menu connaîtrait (un type de dégâts, ou un état du catalogue).
	var identifiants := Statuts.get_ids()
	var hors_menu := "un_mot_que_le_menu_ne_connait_pas"
	while GameConstants.TYPES_D_EFFET.has(hors_menu) or identifiants.has(hors_menu):
		hors_menu += "_"
	effet.types = [GameConstants.TYPES_D_EFFET[0], hors_menu] as Array[String]

	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(effet)
	var controle: Variant = formulaire.controles().get("types", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ Le champ des types se monte en cases à cocher")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	var cases: Array[CheckBox] = []
	for enfant in (controle as VBoxContainer).get_children():
		if enfant is CheckBox:
			cases.append(enfant as CheckBox)
	# ⚠️ LE MENU EST L'UNION DES DEUX LISTES : « poison » est À LA FOIS un type de dégâts et un état, il ne compte donc
	# qu'une fois. L'attendu se recalcule ici plutôt que de s'écrire en dur.
	var attendus := GameConstants.TYPES_D_EFFET.duplicate()
	for identifiant in identifiants:
		if not attendus.has(str(identifiant)):
			attendus.append(str(identifiant))
	_egal(
		cases.size(), attendus.size() + 1,
		"Une case par mot du menu (moteur + catalogue, sans doublon), PLUS une pour le mot hors menu"
	)
	var trouvee := false
	for case in cases:
		if case.text == hors_menu:
			trouvee = true
			_verifier(case.button_pressed, "⭐⭐⭐ Le mot hors menu se montre COCHÉ (%s)" % hors_menu)
	_verifier(trouvee, "⭐⭐⭐ « %s » figure bien à l'écran, à côté des mots du menu" % hors_menu)
	# ⚠️ ET IL SE RETIRE COMME LES AUTRES : c'est ce qui prouve qu'il n'est pas qu'un décor.
	for case in cases:
		if case.text == hors_menu:
			case.button_pressed = false
	_verifier(not effet.types.has(hors_menu), "…et le décocher le retire vraiment de la fiche")
	formulaire.free()
	_fin(titre)


## ==============================================================================
## LES DEUX CHAMPS QUE L'ÉDITEUR NE SAVAIT PAS OUVRIR (25 déc. 2026)
## ==============================================================================

## ⭐⭐⭐⭐⭐ C'EST LA DEMANDE DE L'AUTEUR, MOT POUR MOT : « Pour l'éditeur oui le but c'est de le rendre plus attractif et
## pratique pour l'édition (pour le moment j'utilise encore l'inspecteur plus rapide) ». Or deux FORMES de champs n'étaient
## pas éditables du tout, et c'est pour elles qu'il retournait à l'inspecteur :
##   • un TABLEAU COMPACTÉ — `statuts_immunises`, `statuts_soignes`, `categories_dispel` sont des `PackedStringArray`, que
##     le formulaire ne reconnaissait pas comme une liste : ces champs s'affichaient « — » ;
##   • un DICTIONNAIRE SIMPLE — le bonus de sauvegarde par type, avec sa phrase « à régler dans l'inspecteur de Godot ».
## Les deux essais ci-dessous verrouillent les deux, sur une fiche RÉELLE qui porte LES DEUX CHAMPS (`DefinitionRace`), et
## par les GESTES de l'auteur : cocher, tourner un montant, renommer une clé, ajouter une entrée, la retirer.
##
## ⚠️ AUCUN MOT DU CATALOGUE N'EST RECOPIÉ : le menu se lit sur la classe, et rien n'est enregistré — la fiche reste en
## mémoire, `res://Resources/` n'est pas touché (règle du haut de ce fichier).
func test_une_liste_compactee_se_coche_et_reste_compactee() -> void:
	var titre := "Un PackedStringArray à menu se coche dans l'éditeur, et reste compacté"
	_debut(titre)
	var race := DefinitionRace.new()
	var mots := _mots_proposes(race, "statuts_immunises")
	_verifier(mots.size() >= 2, "⭐⭐ La race propose les identifiants d'états du catalogue (%d)" % mots.size())
	if mots.size() < 2:
		_fin(titre)
		return
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(race)
	var controle: Variant = formulaire.controles().get("statuts_immunises", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ La liste compactée se monte en cases à cocher (et non en « — »)")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	var cases: Array[CheckBox] = []
	for enfant in (controle as VBoxContainer).get_children():
		if enfant is CheckBox:
			cases.append(enfant as CheckBox)
	_egal(cases.size(), mots.size(), "Une case par état proposé")
	var premiere := _case_au_texte(cases, mots[0])
	_verifier(premiere != null, "L'état « %s » a bien sa case" % mots[0])
	if premiere == null:
		formulaire.free()
		_fin(titre)
		return
	# ⭐⭐⭐⭐ LE GESTE DE L'AUTEUR, ET LA FORME QU'IL DOIT LAISSER DERRIÈRE : cocher range le mot dans la liste, qui RESTE un
	# `PackedStringArray` — sinon la fiche changerait de type à l'enregistrement, et le jeu la relirait autrement.
	premiere.button_pressed = true
	_egal(typeof(race.statuts_immunises), TYPE_PACKED_STRING_ARRAY, "⭐⭐⭐ Cocher laisse la fiche en PackedStringArray")
	_egal(race.statuts_immunises.size(), 1, "…et range le mot, une seule fois")
	if race.statuts_immunises.size() == 1:
		_egal(str(race.statuts_immunises[0]), mots[0], "…c'est bien le mot de la case cochée")
	premiere.button_pressed = false
	_egal(race.statuts_immunises.size(), 0, "Décocher la retire de la fiche")
	_egal(typeof(race.statuts_immunises), TYPE_PACKED_STRING_ARRAY, "…et la forme compactée tient jusqu'au bout")
	formulaire.free()
	_fin(titre)


func test_un_bonus_de_sauvegarde_se_regle_en_lignes() -> void:
	var titre := "Un dictionnaire à menu se règle en lignes, et chaque geste s'écrit dans la fiche"
	_debut(titre)
	var race := DefinitionRace.new()
	var cles := _cles_proposees(race, "bonus_sauvegarde_contre")
	_verifier(cles.size() >= 4, "⭐⭐ Le dictionnaire propose ses clés en menu (%d)" % cles.size())
	if cles.size() < 4:
		_fin(titre)
		return
	# ⚠️ LA FICHE DE L'ESSAI PORTE UN BONUS ET UN MALUS : c'est la forme réelle d'un bonus de sauvegarde (« +2 contre le
	# feu, -1 contre le froid »), et c'est elle qui prouve qu'un montant NÉGATIF se règle ici.
	race.bonus_sauvegarde_contre = { cles[0]: 2, cles[1]: -1 }
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(race)
	var controle: Variant = formulaire.controles().get("bonus_sauvegarde_contre", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ Le dictionnaire se monte en lignes (et non en « 2 entrées »)")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	var boite := controle as VBoxContainer
	var menus: Array[OptionButton] = []
	var montants: Array[SpinBox] = []
	for ligne in boite.get_children():
		for champ in ligne.get_children():
			if champ is OptionButton:
				menus.append(champ as OptionButton)
			elif champ is SpinBox:
				montants.append(champ as SpinBox)
	_egal(menus.size(), 2, "Une ligne par entrée, avec son menu de clés")
	_egal(montants.size(), 2, "…et son champ de montant")
	if menus.size() != 2 or montants.size() != 2:
		formulaire.free()
		_fin(titre)
		return
	_egal(menus[0].get_item_text(menus[0].selected), cles[0], "La première ligne montre la première clé")
	_egal(montants[1].value, -1.0, "…et la seconde son montant, signe compris")
	# ⭐⭐⭐ RÉGLER UN MONTANT — le geste le plus courant, et il n'a pas besoin de rebâtir la liste.
	montants[1].value = -3
	_egal(race.bonus_sauvegarde_contre.get(cles[1], null), -3, "⭐⭐⭐ Tourner le montant l'écrit dans la fiche")
	# ⭐⭐⭐⭐ RENOMMER UNE CLÉ GARDE SA PLACE : le dictionnaire se relit entrée par entrée, dans le même ordre, et l'on
	# vérifie donc que le mot neuf est À L'INDEX de l'ancien (et non simplement présent).
	var libre := _premier_mot_libre(cles, [cles[0], cles[1]])
	var avant: Array = race.bonus_sauvegarde_contre.keys()
	formulaire.renommer_dans("bonus_sauvegarde_contre", cles[1], libre)
	_egal(race.bonus_sauvegarde_contre.size(), avant.size(), "⭐⭐⭐ Renommer ne change pas le nombre d'entrées")
	_egal(
		str(race.bonus_sauvegarde_contre.keys()[avant.find(cles[1])]), libre,
		"⭐⭐⭐ …et le mot neuf (« %s ») se retrouve à la place exacte de l'ancien" % libre
	)
	_verifier(not race.bonus_sauvegarde_contre.has(cles[1]), "…l'ancienne clé a bien disparu")
	_egal(race.bonus_sauvegarde_contre.get(libre, null), -3, "…en gardant son montant")
	# ⭐⭐⭐⭐⭐ AJOUTER UNE ENTRÉE : le premier mot libre du menu, à zéro — et la liste se rebâtit TOUTE SEULE (c'est ce
	# rebâtissage qui doit survivre à un ajout suivi d'un retrait).
	var ajouter := _trouver_un_bouton(boite, "＋ Ajouter une entrée")
	_verifier(ajouter != null, "La liste propose d'ajouter une entrée")
	if ajouter == null:
		formulaire.free()
		_fin(titre)
		return
	var attendues: Array = [cles[0], libre]
	attendues.append(_premier_mot_libre(cles, attendues))
	ajouter.pressed.emit()
	_egal(race.bonus_sauvegarde_contre.size(), 3, "Ajouter pose une entrée de plus")
	_egal(race.bonus_sauvegarde_contre.keys(), attendues, "…sur le premier mot libre du menu, montant à zéro")
	# ⭐⭐⭐⭐⭐ ET L'ON RETIRE UNE ENTRÉE PAR LE ✕ DE SA LIGNE : c'est le second rebâtissage d'affilée, celui qui parle à la
	# case du formulaire remise en place (voir `_rebatir_la_liste`).
	var retirer := _trouver_un_bouton(boite, "✕")
	_verifier(retirer != null, "Chaque ligne porte son bouton de retrait")
	if retirer != null:
		retirer.pressed.emit()
	_egal(race.bonus_sauvegarde_contre.size(), 2, "Le ✕ retire l'entrée de sa ligne")
	_verifier(not race.bonus_sauvegarde_contre.has(cles[0]), "…et c'est bien la première qui est partie")
	formulaire.free()
	_fin(titre)


## ⭐⭐⭐⭐⭐ UNE LISTE LONGUE SE FILTRE (25 déc. 2026) — et le filtre CACHE sans jamais RETIRER.
##
## ⚠️⚠️ CE QUI REND CET ESSAI DÉLICAT, ET QUI EST MESURÉ : une `LineEdit` n'émet PAS `text_changed` quand on lui POSE son
## texte par code (seuls la frappe et `clear()` le font — mesuré le 25 déc. 2026). Un essai qui se contenterait de poser le
## texte passerait donc sans rien prouver. On vérifie donc DEUX choses, et dans cet ordre : que le champ est BRANCHÉ sur sa
## liste, puis que la fonction appelée cache les mots qui ne contiennent pas le texte. ⚠️ Et qu'aucune case n'est retirée au
## passage : un formulaire ne cache jamais ce qu'il enregistre.
func test_le_filtre_cache_les_mots_sans_en_retirer() -> void:
	var titre := "Le filtre d'une longue liste cache les mots sans en retirer aucun"
	_debut(titre)
	var race := DefinitionRace.new()
	var mots := _mots_proposes(race, "statuts_immunises")
	if mots.size() < FormulaireDeRessource.MENU_LONG:
		print("  (la liste ne fait que %d mots : pas de filtre, rien à éprouver ici)" % mots.size())
		_fin(titre)
		return
	# ⚠️ UN MOT EST COCHÉ AVANT DE FILTRER : c'est ce qui prouve que le filtre ne touche pas aux coches.
	race.statuts_immunises = PackedStringArray([mots[0]])
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(race)
	var controle: Variant = formulaire.controles().get("statuts_immunises", null)
	if not (controle is VBoxContainer):
		_fin(titre)
		return
	var boite := controle as VBoxContainer
	var cases: Array[CheckBox] = []
	var filtre: LineEdit = null
	for enfant in boite.get_children():
		if enfant is CheckBox:
			cases.append(enfant as CheckBox)
		elif enfant is LineEdit:
			filtre = enfant as LineEdit
	_verifier(filtre != null, "⭐⭐⭐ Une liste de %d mots reçoit un champ de filtre" % cases.size())
	if filtre == null or cases.is_empty():
		formulaire.free()
		_fin(titre)
		return
	_verifier(
		filtre.text_changed.get_connections().size() > 0,
		"⭐⭐⭐ Le champ de filtre est BRANCHÉ sur sa liste (voir la mesure en tête d'essai)"
	)
	# LE GESTE : les premières lettres d'un mot du catalogue, telles quelles.
	var debut := mots[0].substr(0, mini(3, mots[0].length()))
	filtre.text_changed.emit(debut)
	var visibles := 0
	var coche_visible := false
	for case in cases:
		if case.visible:
			visibles += 1
		if case.text == mots[0]:
			coche_visible = case.visible
			_verifier(case.button_pressed, "⭐⭐⭐ Le mot coché reste coché pendant le filtre")
	_verifier(visibles > 0, "…les mots qui contiennent « %s » restent visibles (%d)" % [debut, visibles])
	_verifier(visibles < cases.size(), "⭐⭐⭐ …et les autres sont CACHÉS (%d sur %d)" % [visibles, cases.size()])
	_verifier(coche_visible, "…dont le mot coché, puisqu'il contient le texte cherché")
	_egal(cases.size(), mots.size(), "⚠️ Le filtre ne RETIRE aucune case : le formulaire garde les siennes")
	_egal(race.statuts_immunises.size(), 1, "…et la fiche n'a pas bougé d'un mot")
	# ⚠️ ET EFFACER LE FILTRE REMONTRE TOUT : sans cela, une case cachée le resterait jusqu'au prochain rebâtissage.
	filtre.text_changed.emit("")
	var revenus := 0
	for case in cases:
		if case.visible:
			revenus += 1
	_egal(revenus, cases.size(), "Effacer le filtre remontre toutes les cases")
	formulaire.free()
	_fin(titre)


## ==============================================================================
## LES RESSOURCES INTÉGRÉES (25 déc. 2026)
## ==============================================================================

## ⭐⭐⭐⭐⭐ UNE RESSOURCE INTÉGRÉE SE NOMME (25 déc. 2026, demande de l'auteur : « ce sont soit une ressource que l'on crée
## directement à l'intérieur de la ressource mère (comme les capacités des monstres par exemple) ou un lien direct vers
## fiche capacité/sort »).
##
## ⚠️⚠️ UNE `sub_resource` N'A PAS DE FICHIER : le formulaire l'annonçait donc « FicheCapacite (sans fichier) », vingt fois
## de suite pour un monstre, sans qu'on sache laquelle on regardait ni laquelle on remplaçait. ⭐ Or c'est le cas ORDINAIRE
## du bestiaire — 911 monstres sur 1058 en portent (mesuré le 25 déc. 2026) — donc ce libellé-là était la règle, pas
## l'exception.
##
## ⚠️ LA FICHE RESTE EN MÉMOIRE : rien n'est écrit, aucun `.tres` n'est ouvert — c'est exactement ce qu'est une
## sous-ressource, et c'est ce que l'essai doit reproduire.
func test_une_ressource_integree_se_nomme() -> void:
	var titre := "Une ressource intégrée se montre par son nom, et non par « sans fichier »"
	_debut(titre)
	var integree := FicheCapacite.new()
	integree.id = "aura_d_essai"
	integree.nom = "Aura d'essai"
	var race := DefinitionRace.new()
	race.capacites = [integree] as Array[FicheCapacite]
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(race)
	var controle: Variant = formulaire.controles().get("capacites", null)
	_verifier(controle is VBoxContainer, "⭐⭐⭐ Le champ des capacités se monte en lignes")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	# ⚠️ ON RAMASSE LE BOUTON DE LA LIGNE (celui qui porte le libellé et le choix) : le ✕ de retrait n'en est pas un.
	var libelle := ""
	var infobulle := ""
	for ligne in (controle as VBoxContainer).get_children():
		for champ in ligne.get_children():
			if champ is Button and (champ as Button).text != "✕":
				libelle = (champ as Button).text
				infobulle = (champ as Button).tooltip_text
	_verifier(
		libelle.contains(integree.nom),
		"⭐⭐⭐ La ligne montre le NOM de la ressource intégrée (%s)" % libelle
	)
	_verifier(
		libelle.contains(integree.id),
		"…et son IDENTIFIANT, qui distingue deux homonymes (%s)" % libelle
	)
	_verifier(libelle.contains("intégrée"), "…en disant qu'elle est INTÉGRÉE à cette fiche (%s)" % libelle)
	_verifier(not libelle.contains("sans fichier"), "⚠️ Et plus jamais « sans fichier » (%s)" % libelle)
	# ⭐⭐ L'INFOBULLE DIT LA CONSÉQUENCE DU GESTE : remplacer une ressource intégrée par une du catalogue la DÉTACHE.
	_verifier(
		infobulle.contains("INTÉGRÉE"),
		"⭐⭐ L'infobulle prévient que la remplacer la fera quitter la fiche"
	)
	# ⚠️ ET ELLE PASSE TOUJOURS PAR LA PORTE D'UN CHOIX : le bouton reste cliquable (l'essai des références éprouve le
	# choix lui-même, sur une ressource du catalogue).
	_verifier(
		_trouver_un_bouton(controle as Node, libelle) != null,
		"…et la ligne garde son bouton, qui ouvre le choix d'une ressource"
	)
	formulaire.free()
	_fin(titre)


## ==============================================================================
## L'ENREGISTREMENT — et la preuve qu'un fichier du catalogue n'est jamais touché
## ==============================================================================
func test_on_enregistre_une_copie_sans_toucher_a_l_original() -> void:
	_debut("« Enregistrer » écrit la fiche ouverte, et rien d'autre sur le disque")
	var famille := _famille_de_la_classe("FicheBoutique")
	_verifier(not famille.is_empty(), "⭐⭐ La table connaît les boutiques")
	if famille.is_empty():
		_fin("« Enregistrer » écrit la fiche ouverte, et rien d'autre sur le disque")
		return
	var chemins := CatalogueDeDonnees.fichiers(famille["dossiers"])
	_verifier(not chemins.is_empty(), "…et leur dossier contient des fichiers")
	if chemins.is_empty():
		_fin("« Enregistrer » écrit la fiche ouverte, et rien d'autre sur le disque")
		return
	var origine: String = chemins[0]
	var texte_avant := _texte_du_fichier(origine)
	# ⚠️⚠️ ON TRAVAILLE SUR UNE COPIE, DANS LE DOSSIER D'ESSAI — jamais sur le fichier du catalogue.
	_preparer_le_dossier_de_test()
	var copie := (load(origine) as Resource).duplicate(true) as Resource
	var cible := DOSSIER_DES_ESSAIS.path_join("copie.tres")
	_egal(ResourceSaver.save(copie, cible), OK, "⭐⭐ La copie s'écrit dans le dossier d'essai")

	var ecran := _monter_l_ecran()
	_verifier(ecran.charger(cible), "⭐⭐ L'écran ouvre la copie")
	_verifier(
		ecran.chemin_courant().begins_with(DOSSIER_DES_ESSAIS),
		"⚠️⚠️⚠️ L'écran n'écrit que là où on l'a ouvert (jamais le fichier du catalogue)"
	)
	_verifier(not ecran.est_modifie(), "Ouvrir une fiche n'est pas la modifier")
	ecran.formulaire().ecrire("nom", "Nom écrit par l'essai")
	_verifier(ecran.est_modifie(), "⭐⭐ Écrire dans un champ marque la fiche comme modifiée")
	_egal(ecran.enregistrer(), OK, "⭐⭐⭐ « Enregistrer » écrit le fichier")
	_verifier(not ecran.est_modifie(), "…et la fiche n'est plus en attente")
	_verifier(
		_texte_du_fichier(cible).contains("Nom écrit par l'essai"),
		"⭐⭐⭐ La valeur est bien dans le FICHIER (relu sur le disque, pas dans la mémoire)"
	)
	# ⚠️⚠️⚠️ LA PREUVE QUI COMPTE : le fichier du catalogue est identique, octet pour octet.
	_egal(
		_texte_du_fichier(origine), texte_avant,
		"⚠️⚠️⚠️ LE FICHIER DU CATALOGUE N'A PAS BOUGÉ"
	)
	ecran.free()
	_vider_le_dossier_de_test()
	_fin("« Enregistrer » écrit la fiche ouverte, et rien d'autre sur le disque")


## ==============================================================================
## L'ÉCRAN — lister, choisir, créer et dupliquer
## ==============================================================================

func test_l_ecran_liste_charge_et_cree() -> void:
	_debut("L'écran liste sa famille, ouvre une fiche, en crée une neuve et la duplique")
	var ecran := _monter_l_ecran()
	_verifier(not ecran.famille_courante().is_empty(), "⭐⭐ L'écran s'ouvre sur une famille")
	_verifier(
		not ecran.fichiers().is_empty(),
		"⭐⭐ Il liste les fichiers de la famille (%d)" % ecran.fichiers().size()
	)
	# ⭐ LA RECHERCHE EST UN FILTRE, PAS UNE AUTRE LISTE : on cherche un morceau du premier nom, et on doit le retrouver.
	var premier: String = ecran.fichiers()[0]
	var morceau := premier.get_file().get_basename()
	ecran.chercher(morceau)
	var trouves := ecran.fichiers()
	_verifier(not trouves.is_empty(), "⭐⭐ La recherche ne perd pas ce qu'elle cherche")
	for chemin in trouves:
		_verifier(
			chemin.to_lower().contains(morceau.to_lower()),
			"…et tous les résultats contiennent le mot cherché"
		)
	ecran.chercher("")
	_egal(ecran.charger(premier), true, "⭐⭐ Choisir un fichier l'ouvre")
	_verifier(ecran.formulaire().ressource() != null, "…et le formulaire porte sa ressource")
	_verifier(not ecran.est_modifie(), "…sans la marquer modifiée")

	# ⚠️⚠️⚠️ LA CRÉATION SE FAIT DANS LE DOSSIER D'ESSAI, JAMAIS DANS `Resources/` : `nouvelle()` prend le dossier en
	# paramètre, et c'est ce qui rend cet essai possible sans risquer une donnée du catalogue. Le nom de fichier est
	# libre : l'essai ne se pose sur aucun identifiant du jeu.
	_preparer_le_dossier_de_test()
	_egal(ecran.nouvelle("fiche_d_essai", DOSSIER_DES_ESSAIS), OK, "⭐⭐⭐ Une fiche neuve se fabrique et s'enregistre")
	var neuve := DOSSIER_DES_ESSAIS.path_join("fiche_d_essai.tres")
	_verifier(FileAccess.file_exists(neuve), "…le fichier existe")
	_egal(ecran.chemin_courant(), neuve, "…et l'écran l'a ouverte")
	_verifier(not ecran.est_modifie(), "…sans rien avoir à enregistrer")
	# ⭐ L'`id` EST POSÉ D'OFFICE : c'est la clé par laquelle le jeu retrouve une fiche, et un fichier sans identifiant ne
	# se trouverait plus. On vérifie le NOM DU FICHIER dans le texte écrit, pas une valeur du catalogue.
	_verifier(
		_texte_du_fichier(neuve).contains("fiche_d_essai"),
		"⭐⭐ La fiche neuve porte l'identifiant de son fichier"
	)
	# ⚠️ DUPLIQUER ÉCRIT À CÔTÉ DE LA FICHE OUVERTE — donc dans le dossier d'essai, puisque c'est de là qu'elle vient.
	_egal(ecran.dupliquer_sous("copie_d_essai"), OK, "⭐⭐⭐ Dupliquer produit un second fichier")
	_verifier(FileAccess.file_exists(DOSSIER_DES_ESSAIS.path_join("copie_d_essai.tres")), "…à côté de l'originale")
	_egal(
		CatalogueDeDonnees.fichiers([DOSSIER_DES_ESSAIS]).size(), 2,
		"…et il n'y a bien que ces deux fichiers dans le dossier d'essai"
	)
	ecran.free()
	_vider_le_dossier_de_test()
	_fin("L'écran liste sa famille, ouvre une fiche, en crée une neuve et la duplique")


## ==============================================================================
## LA PORTE DU F10 — l'écran doit s'ouvrir depuis le jeu
## ==============================================================================

func test_le_menu_f10_ouvre_l_editeur() -> void:
	_debut("Le menu de debug propose l'éditeur de données et l'ouvre")
	if not GameConstants.DEBUG_ENABLED:
		print("  (debug éteint : le menu ne se construit pas, l'écran n'est pas atteignable — rien à vérifier)")
		_fin("Le menu de debug propose l'éditeur de données et l'ouvre")
		return
	var menu := (load(CHEMIN_MENU) as GDScript).new() as CanvasLayer
	add_child(menu)
	_verifier(menu != null, "⭐⭐ Le menu de debug se monte")
	if menu == null:
		_fin("Le menu de debug propose l'éditeur de données et l'ouvre")
		return
	# ⚠️ LE CONTENU SE REBÂTIT À CHAQUE OUVERTURE (l'équipe et les lieux changent) : on le demande donc explicitement,
	# au lieu d'attendre qu'un F10 appuie sur la touche.
	menu._rafraichir()
	var bouton := _trouver_un_bouton(menu, "Éditeur de données")
	_verifier(bouton != null, "⭐⭐ Le menu propose « Éditeur de données »")
	if bouton != null:
		bouton.pressed.emit()
		var ouvert: Variant = menu.get("_editeur_ouvert")
		_verifier(ouvert is EditeurDeDonnees, "⭐⭐⭐ Le bouton ouvre l'écran, et c'est bien lui")
		_verifier(ouvert is Control, "…devant tout (c'est un Control plein écran)")
	menu.free()
	_fin("Le menu de debug propose l'éditeur de données et l'ouvre")


## ==============================================================================
## LES LISTES D'ENTRÉES (Array[Dictionary]) ET L'ÉQUIPEMENT — la passe du 26 déc. 2026
## ==============================================================================
##
## ⭐⭐⭐⭐⭐ CE QUE CES ESSAIS VERROUILLENT : les champs que le formulaire montrait en lecture seule (« N entrées — à
## régler dans l'inspecteur de Godot ») se règlent maintenant à l'écran — chaque entrée est un bloc « clé : valeur »,
## la valeur se règle selon son TYPE RÉEL, une entrée neuve reprend les clés de la première, et un dictionnaire de
## RESSOURCES (l'équipement d'une créature) devient une ligne par emplacement avec le choix de ses fichiers.
##
## ⚠️ AUCUNE DONNÉE DU CATALOGUE N'EST RECOPIÉE : les fiches d'essai sont montées sur place (un objet d'essai, un
## monstre neuf), seuls les fichiers RÉELS lus par le choix sont ceux que la table des familles désigne.

func test_une_liste_d_entrees_se_regle_entree_par_entree() -> void:
	var titre := "Une liste de dictionnaires se règle entrée par entrée : régler, ajouter, retirer"
	_debut(titre)
	var monstre := FicheEntite.new()
	var objet := FicheItem.new()
	objet.id = "objet_d_essai"
	objet.nom = "Objet d'essai"
	monstre.table_de_tresor = [
		{"item": objet, "poids": 20, "qte": "1d2"},
		{"item": objet, "poids": 5, "qte": "1"},
	]
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(monstre)
	var controle: Variant = formulaire.controles().get("table_de_tresor", null)
	_verifier(controle is VBoxContainer, "⭐⭐ Le tableau de dictionnaires se monte en blocs (et non en « 2 entrées »)")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	var boite := controle as VBoxContainer
	var blocs := _blocs_d_entrees(boite)
	_egal(blocs.size(), 2, "Un bloc par entrée")
	var ajouter := _trouver_un_bouton(boite, "＋ Ajouter une entrée")
	_verifier(ajouter != null, "⭐⭐ La liste propose d'ajouter une entrée")
	if blocs.size() != 2 or ajouter == null:
		formulaire.free()
		_fin(titre)
		return
	# --- Les lignes du premier bloc : une par clé, avec son contrôle ---
	var lignes := _lignes_d_une_entree(blocs[0])
	_egal(lignes.size(), 3, "Le bloc porte une ligne par clé de l'entrée (item, poids, qte)")
	var poids: SpinBox = null
	for ligne in lignes:
		if str(ligne["cle"]) == "poids" and ligne["controle"] is SpinBox:
			poids = ligne["controle"] as SpinBox
	_verifier(poids != null, "⭐⭐⭐ La valeur d'un nombre est un champ que l'on tourne")
	if poids != null:
		poids.value = 33.0
		_egal(monstre.table_de_tresor[0].get("poids", -1), 33, "⭐⭐⭐ Tourner le champ l'écrit dans l'entrée de la fiche")
		_egal(monstre.table_de_tresor[1].get("poids", -1), 5, "…et seulement la sienne")
	# --- Un texte : le signal de la frappe écrit dans l'entrée ---
	var qte: LineEdit = null
	for ligne in _lignes_d_une_entree(blocs[1]):
		if str(ligne["cle"]) == "qte" and ligne["controle"] is LineEdit:
			qte = ligne["controle"] as LineEdit
	_verifier(qte != null, "⭐⭐ La valeur d'un texte est un champ de saisie")
	if qte != null:
		qte.text = "2d3"
		qte.text_changed.emit("2d3")
		_egal(str(monstre.table_de_tresor[1].get("qte", "")), "2d3", "⭐ La frappe s'écrit dans l'entrée")
	# --- Une ressource : le bouton ouvre la liste des fichiers de sa classe, et « — aucun — » la vide ---
	var bouton_objet: Button = null
	for ligne in _lignes_d_une_entree(blocs[1]):
		if str(ligne["cle"]) == "item" and ligne["controle"] is Button:
			bouton_objet = ligne["controle"] as Button
	_verifier(bouton_objet != null, "⭐⭐⭐ La valeur d'une ressource est un bouton de choix")
	_verifier(bouton_objet != null and bouton_objet.text.contains("Objet d'essai"), "…qui montre la ressource de l'entrée")
	if bouton_objet != null:
		bouton_objet.pressed.emit()
		var menu := _menu_ouvert_de(formulaire)
		_verifier(menu != null, "⭐⭐ Le bouton ouvre la liste des fichiers de sa classe")
		if menu != null:
			menu.id_pressed.emit(0)
			_egal(monstre.table_de_tresor[1].get("item", objet), null, "⭐⭐⭐ « — aucun — » vide l'entrée")
			_egal(monstre.table_de_tresor[0].get("item", null), objet, "…et ne touche pas à l'autre entrée")
			_egal(bouton_objet.text, "— aucun —", "…le bouton se relit tout seul")
	# --- Ajouter une entrée : les clés de la première, avec des valeurs NEUTRES ---
	ajouter.pressed.emit()
	_egal(monstre.table_de_tresor.size(), 3, "⭐⭐⭐ « ＋ Ajouter une entrée » ajoute une entrée")
	_egal(monstre.table_de_tresor[2].keys(), monstre.table_de_tresor[0].keys(), "…avec les clés de la première, dans l'ordre")
	_egal(monstre.table_de_tresor[2].get("item", "absent"), null, "…sans ressource")
	_egal(int(monstre.table_de_tresor[2].get("poids", -1)), 0, "…un poids neutre")
	_egal(str(monstre.table_de_tresor[2].get("qte", "x")), "", "…un texte vide")
	_egal(monstre.table_de_tresor[0].get("poids", -1), 33, "…et la première entrée n'a pas bougé")
	_egal(_blocs_d_entrees(boite).size(), 3, "⭐⭐ La liste s'est rebâtie : trois blocs à l'écran")
	# --- Retirer une entrée par le ✕ de son bloc ---
	var retirer: Button = _trouver_un_bouton(blocs[0], "✕")
	_verifier(retirer != null, "Chaque bloc porte son bouton de retrait")
	if retirer != null:
		retirer.pressed.emit()
	_egal(monstre.table_de_tresor.size(), 2, "⭐⭐ Le ✕ retire l'entrée de son bloc")
	_egal(monstre.table_de_tresor[0].get("poids", -1), 5, "…et c'est bien la première qui est partie")
	_egal(_blocs_d_entrees(boite).size(), 2, "…les blocs se sont rebâtis une seconde fois")
	formulaire.free()

	# --- Une liste VIDE ne dit pas ses clés : elle le dit, et n'invente pas d'entrée ---
	var vierge := FormulaireDeRessource.new()
	add_child(vierge)
	vierge.poser(FicheEntite.new())
	var vide: Variant = vierge.controles().get("table_de_tresor", null)
	_verifier(vide is VBoxContainer, "Une liste vide a quand même son bloc")
	if vide is VBoxContainer:
		_verifier(_texte_de(vide).contains("aucune entrée"), "⭐⭐ Une liste vide le dit au lieu d'inventer une entrée")
		_verifier(_trouver_un_bouton(vide as VBoxContainer, "＋ Ajouter une entrée") == null,
			"…et ne propose rien à ajouter (elle ne saurait pas quelles clés poser)")
	vierge.free()

	# --- Une table IMBRIQUÉE dans une entrée reste en lecture seule, avec son compte ---
	var rencontre := FicheRencontre.new()
	rencontre.rencontres_possibles = [{"nom": "Essai", "poids": 10, "groupes": [{"fiche": null, "quantite": 2}]}]
	var avec_groupes := FormulaireDeRessource.new()
	add_child(avec_groupes)
	avec_groupes.poser(rencontre)
	var bloc_des_rencontres: Variant = avec_groupes.controles().get("rencontres_possibles", null)
	if bloc_des_rencontres is VBoxContainer:
		var premiere := _blocs_d_entrees(bloc_des_rencontres as VBoxContainer)
		_verifier(premiere.size() == 1, "La liste des rencontres se monte aussi en blocs")
		var groupes: Control = null
		if premiere.size() == 1:
			for ligne in _lignes_d_une_entree(premiere[0]):
				if str(ligne["cle"]) == "groupes":
					groupes = ligne["controle"] as Control
		_verifier(groupes is Label, "⭐⭐ Une table imbriquée dans une entrée reste affichée sans être modifiable")
		_verifier(groupes is Label and (groupes as Label).text.contains("1"), "…avec son nombre d'éléments")
	else:
		_verifier(false, "⭐⭐ La liste des rencontres possibles doit se monter en blocs")
	avec_groupes.free()
	_fin(titre)


func test_un_equipement_se_choisit_emplacement_par_emplacement() -> void:
	var titre := "Un dictionnaire de ressources (l'équipement) se règle emplacement par emplacement"
	_debut(titre)
	# ⚠️ Les emplacements ne sont pas écrits ici : on prend les deux premiers de la table du jeu.
	var cles: Array = GameConstants.NOMS_SLOTS.keys()
	var emplacement: int = int(cles[0])
	var nom_du_slot: String = str(GameConstants.NOMS_SLOTS[emplacement])
	var monstre := FicheEntite.new()
	monstre.equipement = {emplacement: null}
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(monstre)
	var controle: Variant = formulaire.controles().get("equipement", null)
	_verifier(controle is VBoxContainer, "⭐⭐ L'équipement se monte en lignes (et non « 1 entrées — inspecteur de Godot »)")
	if not (controle is VBoxContainer):
		formulaire.free()
		_fin(titre)
		return
	var boite := controle as VBoxContainer
	var menus: Array[OptionButton] = []
	var boutons: Array[Button] = []
	for ligne in boite.get_children():
		if not (ligne is HBoxContainer):
			continue
		for champ in ligne.get_children():
			if champ is OptionButton:
				menus.append(champ as OptionButton)
			elif champ is Button and (champ as Button).text != "✕":
				boutons.append(champ as Button)
	_egal(menus.size(), 1, "Une ligne par emplacement, avec son menu de clé")
	_egal(boutons.size(), 1, "…et son bouton de valeur")
	if menus.size() != 1 or boutons.size() != 1:
		formulaire.free()
		_fin(titre)
		return
	var nom_du_slot_affiche := Traduction.texte(nom_du_slot)
	_egal(menus[0].get_item_text(menus[0].selected), nom_du_slot_affiche, "⭐⭐ Le menu nomme l'emplacement (« %s »)" % nom_du_slot_affiche)
	_egal(boutons[0].text, "— aucun —", "⭐⭐ Un emplacement vide le dit, et sait quand même quel catalogue proposer")
	# --- Choisir une ressource dans la liste ---
	boutons[0].pressed.emit()
	var menu := _menu_ouvert_de(formulaire)
	_verifier(menu != null, "⭐⭐ Le bouton ouvre la liste des fichiers de sa classe")
	if menu != null:
		var candidats := CatalogueDeDonnees.fichiers(CatalogueDeDonnees.dossiers_pour("FicheItem"))
		_verifier(candidats.size() > 0, "…et cette classe a des fichiers dans la table")
		if candidats.size() > 0:
			menu.id_pressed.emit(1)
			_egal(
				monstre.equipement.get(emplacement, "absent"), load(candidats[0]) as Resource,
				"⭐⭐⭐ Le choix s'écrit dans l'équipement de la fiche"
			)
			_verifier(
				boutons[0].text.contains(candidats[0].get_file().get_basename()),
				"…et le bouton montre l'objet choisi"
			)
	# --- Ajouter un emplacement : le premier nom qui n'est pas déjà pris ---
	var ajouter := _trouver_un_bouton(boite, "＋ Ajouter une entrée")
	_verifier(ajouter != null, "Le dictionnaire propose d'ajouter un emplacement")
	if ajouter != null and cles.size() > 1:
		ajouter.pressed.emit()
		_verifier(monstre.equipement.has(cles[1]), "⭐⭐⭐ L'emplacement ajouté est le premier libre de la table")
		_egal(monstre.equipement.get(cles[1], "absent"), null, "…et il est vide")
	formulaire.free()
	_fin(titre)


func test_changer_de_famille_avec_des_modifications_demande() -> void:
	var titre := "Changer de famille avec des modifications en attente demande d'abord"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouvelle("fiche_a_modifier", DOSSIER_DES_ESSAIS), OK, "Une fiche d'essai s'ouvre dans le dossier d'essai")
	_verifier(not ecran.est_modifie(), "…sans rien à enregistrer")
	var famille_avant := str(ecran.famille_courante().get("nom", ""))
	# ⚠️ Modifier par la PORTE du formulaire : c'est son signal CHAMP_MODIFIE qui marque la fiche.
	ecran.formulaire().ecrire("id", "fiche_a_modifier_bis")
	_verifier(ecran.est_modifie(), "La fiche est marquée modifiée")
	# ⚠️ Changer de famille est le geste qui REFERME la fiche : il ne doit pas perdre la saisie en silence.
	var familles := CatalogueDeDonnees.familles()
	var autre := -1
	for i in range(familles.size()):
		if str(familles[i].get("nom", "")) != famille_avant:
			autre = i
			break
	_verifier(autre >= 0, "Il y a au moins deux familles à essayer")
	if autre >= 0:
		ecran._changer_de_famille(autre)
		_egal(str(ecran.famille_courante().get("nom", "")), famille_avant, "⭐⭐ La famille n'a PAS changé tant qu'on n'a pas répondu")
		_egal(ecran.chemin_courant(), DOSSIER_DES_ESSAIS.path_join("fiche_a_modifier.tres"), "…ni la fiche ouverte")
		var question := _derniere_question(ecran)
		_verifier(question != null, "⭐⭐ Une question est posée avant de perdre les modifications")
		if question != null:
			# Refuser ne touche à rien (et remet le menu de famille sur celle qui est affichée).
			question.canceled.emit()
			# ⚠️ La fenêtre refusée est déjà en file de libération : on la sort de l'arbre tout de suite, sinon la
			# question suivante trouverait une fenêtre exclusive encore là (et Godot refuserait la seconde).
			ecran.remove_child(question)
			_egal(str(ecran.famille_courante().get("nom", "")), famille_avant, "Refuser laisse la famille en place")
			_verifier(ecran.est_modifie(), "…et les modifications sont toujours là")
			# Accepter abandonne les modifications et monte la nouvelle famille.
			ecran._changer_de_famille(autre)
			var seconde := _derniere_question(ecran)
			if seconde != null:
				seconde.confirmed.emit()
			_egal(str(ecran.famille_courante().get("nom", "")), str(familles[autre].get("nom", "")), "⭐⭐⭐ Accepter monte la famille demandée")
			_verifier(ecran.chemin_courant().is_empty(), "…et referme la fiche")
			_verifier(not ecran.est_modifie(), "…sans rien laisser en attente")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


func test_un_tableau_non_type_garde_le_genre_de_ses_valeurs() -> void:
	var titre := "Un tableau qui n'annonce pas ses éléments se règle sur leur genre réel"
	_debut(titre)
	var classe := DefinitionClasse.new()
	classe.attaques = [1, 2, 3]
	classe.emplacements = [[1, 0], [2, 0]]
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(classe)
	var controle: Variant = formulaire.controles().get("attaques", null)
	_verifier(controle is VBoxContainer, "Le tableau a son bloc, comme toutes les listes")
	var champ: TextEdit = null
	if controle is VBoxContainer:
		for enfant in (controle as VBoxContainer).get_children():
			if enfant is TextEdit:
				champ = enfant as TextEdit
	_verifier(champ != null, "⭐⭐ Un tableau non typé de nombres se règle dans un champ de texte")
	if champ != null:
		_egal(champ.text, "1\n2\n3", "…qui montre les valeurs telles qu'elles sont")
		champ.text = "2\n10"
		champ.text_changed.emit()
		_egal(classe.attaques.size(), 2, "⭐⭐⭐ Modifier le champ réécrit la liste")
		_egal(typeof(classe.attaques[1]), TYPE_INT, "⭐⭐⭐⭐ …et range des ENTIERS, pas des chaînes")
		_egal(classe.attaques, [2, 10], "…avec les valeurs tapées")
	var emplacements: Variant = formulaire.controles().get("emplacements", null)
	_verifier(emplacements != null and _texte_de(emplacements).contains("inspecteur de Godot"),
		"⭐⭐ Une liste de listes (les emplacements de sorts) reste en lecture seule : un champ de texte la casserait")
	formulaire.free()
	_fin(titre)


## Les blocs d'entrées d'une liste (directement posés dans le bloc de la propriété).
func _blocs_d_entrees(boite: VBoxContainer) -> Array[VBoxContainer]:
	var blocs: Array[VBoxContainer] = []
	for enfant in boite.get_children():
		if enfant is VBoxContainer:
			blocs.append(enfant as VBoxContainer)
	return blocs


## Les lignes « clé : valeur » d'un bloc d'entrée, lues sur ce qui est RÉELLEMENT à l'écran.
func _lignes_d_une_entree(bloc: VBoxContainer) -> Array[Dictionary]:
	var lignes: Array[Dictionary] = []
	for enfant in bloc.get_children():
		if not (enfant is HBoxContainer):
			continue
		var etiquette: Label = null
		var controle: Control = null
		for champ in enfant.get_children():
			if champ is Label and etiquette == null:
				etiquette = champ as Label
			elif champ is Control and not (champ is Button and (champ as Button).text == "✕"):
				controle = champ as Control
		# L'en-tête du bloc (« Entrée 1 » + son ✕) n'a pas de contrôle de valeur : c'est ce qui le distingue d'une ligne.
		if etiquette != null and controle != null:
			lignes.append({"cle": etiquette.text, "controle": controle})
	return lignes


## Le menu de choix qu'un bouton de référence vient d'ouvrir (il se pose sur le formulaire le temps du clic).
func _menu_ouvert_de(formulaire: FormulaireDeRessource) -> PopupMenu:
	for enfant in formulaire.get_children():
		if enfant is PopupMenu:
			return enfant as PopupMenu
	return null


## La dernière question posée par l'écran (les fenêtres de confirmation s'ajoutent à l'écran lui-même).
func _derniere_question(ecran: EditeurDeDonnees) -> ConfirmationDialog:
	var trouve: ConfirmationDialog = null
	for enfant in ecran.get_children():
		if enfant is ConfirmationDialog:
			trouve = enfant as ConfirmationDialog
	return trouve


## ==============================================================================
## LES OUTILS DE L'ESSAI
## ==============================================================================

## L'ÉCRAN, MONTÉ POUR DE VRAI : son `_ready` construit l'interface et liste la première famille. C'est ainsi qu'on éprouve
## le chemin réel plutôt qu'un appel de complaisance.
func _monter_l_ecran() -> EditeurDeDonnees:
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeDonnees
	add_child(ecran)
	return ecran


## LA FAMILLE D'UNE CLASSE, cherchée dans la table (aucun nom de famille n'est écrit ici).
func _famille_de_la_classe(classe: String) -> Dictionary:
	for famille in CatalogueDeDonnees.familles():
		if str(famille["classe"]) == classe:
			return famille
	return {}


func _preparer_le_dossier_de_test() -> void:
	_vider_le_dossier_de_test()
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)


## ⚠️ ON NE VIDE QUE LE DOSSIER DE CET ESSAI (`user://test_tmp/editeur_de_donnees`), jamais `user://test_tmp/` en entier :
## d'autres suites s'y rangent aussi.
func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_DES_ESSAIS)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(sous_dossier))


func _texte_du_fichier(chemin: String) -> String:
	var acces := FileAccess.open(chemin, FileAccess.READ)
	return "" if acces == null else acces.get_as_text()


func _trouver_un_bouton(noeud: Node, texte: String) -> Button:
	if noeud is Button and (noeud as Button).text == texte:
		return noeud as Button
	for enfant in noeud.get_children():
		var trouve := _trouver_un_bouton(enfant, texte)
		if trouve != null:
			return trouve
	return null


## LES MOTS QU'UN CHAMP À MENU PROPOSE, lus sur la classe elle-même : son `hint_string` porte « 4/2:épée,hache,masse » —
## le type des éléments, puis les mots. ⚠️ C'est exactement ce que l'auteur voit dans son menu déroulant, et rien n'est
## recopié du catalogue : un vocabulaire élargi passe ici tout seul.
func _mots_proposes(fiche: Object, champ: String) -> Array[String]:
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


## LES MOTS QU'UN DICTIONNAIRE PROPOSE COMME CLÉS, lus sur la classe : son `hint_string` porte « 4/2:feu,froid;2: » — les
## clés, PUIS le type des valeurs, séparés par un point-virgule (voir `MenusDeLInspecteur`). ⚠️ Rien n'est recopié du
## catalogue : un vocabulaire élargi passe ici tout seul.
func _cles_proposees(fiche: Object, champ: String) -> Array[String]:
	var mots: Array[String] = []
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) != champ:
			continue
		var indice := str(propriete["hint_string"])
		# ⚠️ ON COUPE D'ABORD AU POINT-VIRGULE : ce qui suit décrit les VALEURS, et sans cette coupe le dernier mot de la
		# liste s'appellerait « froid;2: ».
		indice = indice.split(";", false)[0]
		var deux_points := indice.find(":")
		if deux_points >= 0:
			indice = indice.substr(deux_points + 1)
		for mot in indice.split(",", false):
			mots.append(mot)
		return mots
	return mots


## LA CASE QUI PORTE UN TEXTE DONNÉ — ou rien. C'est ainsi qu'un essai clique la case qu'il veut sans se poser sur son rang,
## qui dépend de l'ordre du catalogue.
func _case_au_texte(cases: Array[CheckBox], texte: String) -> CheckBox:
	for case in cases:
		if case.text == texte:
			return case
	return null


## LE PREMIER MOT DU MENU QUI N'EST PAS DÉJÀ PRIS — le MÊME calcul que l'éditeur fait quand il ajoute une entrée : l'essai
## sait donc ce qui doit apparaître sans le recopier.
func _premier_mot_libre(cles: Array[String], pris: Array) -> String:
	for mot in cles:
		if not pris.has(mot):
			return mot
	return ""


## ⚠️ TOUT CE QU'UN CONTRÔLE MONTRE À L'ÉCRAN, ramassé récursivement : c'est ainsi qu'on attrape un texte fautif sans se
## poser sur un type de nœud précis (un `Label`, un `Button`, un `LineEdit`, un `TextEdit`…).
func _texte_de(noeud: Variant) -> String:
	if not (noeud is Node):
		return ""
	var noeud_texte := noeud as Node
	var morceaux: Array[String] = []
	if noeud_texte is Label:
		morceaux.append((noeud_texte as Label).text)
	elif noeud_texte is Button:
		morceaux.append((noeud_texte as Button).text)
	elif noeud_texte is LineEdit:
		morceaux.append((noeud_texte as LineEdit).text)
	elif noeud_texte is TextEdit:
		morceaux.append((noeud_texte as TextEdit).text)
	morceaux.append((noeud_texte.get("tooltip_text") as String) if noeud_texte.get("tooltip_text") != null else "")
	for enfant in noeud_texte.get_children():
		morceaux.append(_texte_de(enfant))
	return "\n".join(morceaux)


func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	# ⚠️ ON DIT CE QUI A ÉCHOUÉ, PAS SEULEMENT COMBIEN : un « 1 vérification(s) en échec » oblige à rouvrir l'essai pour
	# savoir de quoi il parle, et un essai qui ne dit pas ce qu'il reproche ne sert à moitié.
	for echec in echecs:
		print("    ✗ %s" % echec)
	push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])
