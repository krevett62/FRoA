extends Node

## ⭐⭐⭐⭐⭐ LES DICTIONNAIRES TYPÉS, ET CE QU'ILS OUVRENT (25 déc. 2026 — demande de l'auteur : « mon plus gros problème
## quand j'édite des ressources dans l'inspecteur, ce sont les endroits où on peut entrer des valeurs libres, ex dictionnaire
## non typé »).
##
## ⚠️⚠️ CE FICHIER GARDE UN MÉCANISME, PAS UNE LISTE DE CHAMPS. Ce qui est éprouvé ici, c'est ce que TYPER un dictionnaire
## apporte, et les trois choses vont ensemble :
##   1. Godot refuse une valeur du mauvais genre (« Attempted to set a variable of type 'String' into a TypedDictionary… »)
##      — l'erreur devient bruyante au lieu d'être silencieuse ;
##   2. ses CLÉS peuvent porter un menu, calculé depuis leur catalogue (`MenusDeLInspecteur`) — y compris les clés
##      ENTIÈRES des types de dégâts, qui s'écrivent « 3 » dans les fiches et qu'un chiffre faux enverrait sur un autre
##      élément sans un mot ;
##   3. l'éditeur de données du jeu (F10) sait enfin les OUVRIR : `FormulaireDeRessource` n'édite un dictionnaire que s'il
##      est typé, parce que c'est la seule façon de savoir quoi écrire dans ses cases.
##
## ⚠️⚠️ AUCUN MOT N'EST ÉCRIT EN DUR ICI : les attendus se LISENT dans leur catalogue (`GameConstants.get_stats_du_systeme`,
## `get_ids_des_competences`, `get_noms_des_types_de_degats`, `SAUVEGARDES`) et les rangs des types de dégâts se comparent à
## l'énuméré lui-même. Ajouter une caractéristique, une compétence ou un type de dégâts : ces essais suivent tout seuls.
##
## ⚠️ AUCUNE PARTIE N'EST SAUVEGARDÉE, AUCUN `.tres` N'EST ÉCRIT : les fiches sont fabriquées en mémoire, et les données
## réelles ne sont que L U E S (pour vérifier que les clés qui existent déjà sont bien des types de dégâts).

var echecs: Array[String] = []


## ==============================================================================
## 1. LES CLÉS ENTIÈRES DES TYPES DE DÉGÂTS, NOMMÉES
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE CŒUR DE TOUT CE TRAVAIL : `resistances`, `reduction`, `bonus_resistances` et `bonus_reductions` ont des clés
## ÉCRITES EN CHIFFRES dans les fiches — `{ 3: 50, 5: -50 }` — parce que ce sont les valeurs d'un énuméré. Un chiffre faux
## donne une résistance au mauvais élément, et RIEN ne le dit : ni Godot, ni le jeu. Le menu les nomme donc, et chaque mot
## porte SON RANG.
##
## ⚠️⚠️ L'ESSAI NE COMPARE PAS UNE LISTE DE MOTS : il vérifie que le rang annoncé pour chaque mot est bien SA VALEUR dans
## l'énuméré (`GameConstants.TypeDegats`). Un menu qui nommerait « feu » à côté du rang 5 serait donc démasqué ici, même si
## sa liste avait la bonne taille et le bon ordre apparent.
func test_les_types_de_degats_sont_proposes_par_leur_nom() -> void:
	var titre := "Les résistances proposent les types de dégâts par leur nom, avec leur rang"
	_debut(titre)
	for cas: Array in [[DefinitionRace.new(), "resistances"], [FicheEntite.new(), "resistances"],
			[FicheEntite.new(), "reduction"], [FicheItem.new(), "bonus_resistances"],
			[FicheItem.new(), "bonus_reductions"]]:
		var fiche: Resource = cas[0]
		var champ := str(cas[1])
		_verifier(_est_outil(fiche), "⭐⭐ %s est `@tool`" % fiche.get_script().resource_path.get_file())
		var couples := _mots_et_rangs(fiche, champ)
		_egal(
			couples.size(), GameConstants.TypeDegats.size(),
			"⭐⭐⭐ « %s » propose tous les types de dégâts (%d)" % [champ, GameConstants.TypeDegats.size()]
		)
		for couple: Array in couples:
			var mot := str(couple[0])
			var rang := int(couple[1])
			_verifier(
				GameConstants.TypeDegats.has(mot.to_upper()),
				"⚠️ Le mot « %s » proposé par « %s » est bien un membre de l'énuméré" % [mot, champ]
			)
			if not GameConstants.TypeDegats.has(mot.to_upper()):
				continue
			_egal(
				rang, int(GameConstants.TypeDegats[mot.to_upper()]),
				"⭐⭐⭐ « %s » est proposé au rang %d, qui est SA valeur dans l'énuméré" % [mot, rang]
			)
	_fin(titre)


## ⭐⭐⭐⭐⭐ ET LES CLÉS QUI EXISTENT DÉJÀ SONT BIEN DANS CET ÉNUMÉRÉ : c'est la moitié « données » du même contrôle. Un
## `.tres` qui porterait « 99 » pour une résistance ne désignerait AUCUN type, et le jeu le lirait comme une résistance à
## rien — cet essai le dit, une fois, sur les fichiers réels.
func test_les_resistances_ecrites_sont_des_types_qui_existent() -> void:
	var titre := "Les clés de résistance des fichiers réels sont des types de dégâts qui existent"
	_debut(titre)
	var lues := 0
	var inconnues: Array[String] = []
	for dossier: String in ["res://Resources/Classes/d20_custom", "res://Resources/Races/d20_custom",
			"res://Resources/Monstres", "res://Resources/Monsters", "res://Resources/Items"]:
		var ouvreur := DirAccess.open(dossier)
		if ouvreur == null:
			continue
		for fichier in ouvreur.get_files():
			if not fichier.ends_with(".tres"):
				continue
			var fiche: Resource = load(dossier + "/" + fichier)
			if fiche == null:
				continue
			for champ: String in ["resistances", "reduction", "bonus_resistances", "bonus_reductions"]:
				if not (champ in fiche) or not (fiche.get(champ) is Dictionary):
					continue
				for cle: Variant in (fiche.get(champ) as Dictionary).keys():
					lues += 1
					# ⚠️ Une clé entière est la VALEUR d'un type de dégâts : elle doit être dans l'énuméré.
					if typeof(cle) == TYPE_INT and GameConstants.TypeDegats.values().has(cle):
						continue
					if typeof(cle) == TYPE_STRING and GameConstants.TypeDegats.has(str(cle).to_upper()):
						continue
					inconnues.append("%s/%s : %s" % [dossier.get_file(), fichier, str(cle)])
	_verifier(lues > 0, "⭐ Des clés de résistance ont été lues dans les fichiers du projet (%d)" % lues)
	if not lues > 0:
		_fin(titre)
		return
	_egal(inconnues, [] as Array[String], "⭐⭐ Aucune clé ne désigne un type de dégâts qui n'existe pas")
	_fin(titre)


## ==============================================================================
## 2. LES AUTRES CLÉS, CHACUNE PAR SON CATALOGUE
## ==============================================================================

## ⭐⭐⭐⭐⭐ CHAQUE DICTIONNAIRE DONT LES CLÉS SONT DES MOTS DU CATALOGUE PROPOSE SON CATALOGUE : les caractéristiques viennent
## du SYSTÈME de la fiche (une classe du d100 n'a jamais les six mots du d20 sous les yeux), les compétences du catalogue
## des compétences, les sauvegardes de `GameConstants.SAUVEGARDES`.
##
## ⚠️⚠️ `SAUVEGARDES` EXISTE POUR CET ESSAI AUTANT QUE POUR LE MENU : les trois mots « vigueur », « réflexe » et « volonté »
## n'étaient tenus EN CLAIR NULLE PART avant le 25 déc. 2026 — ils vivaient dans les `.tres` et dans l'importeur —, et une
## faute de frappe y était donc silencieuse (« viguer » ne maîtrise rien). L'essai vérifie AUSSI que chacun de ces trois
## mots est bien le NOM d'un champ de la fiche : un catalogue qui nommerait un champ absent serait un piège de plus.
func test_chaque_catalogue_alimente_ses_cles() -> void:
	var titre := "Les clés d'un dictionnaire se lisent dans leur catalogue, et les sauvegardes existent"
	_debut(titre)
	var classe := DefinitionClasse.new()
	var race := DefinitionRace.new()
	var monstre := FicheEntite.new()
	for fiche: Resource in [classe, race]:
		fiche.set("systeme", GameConstants.SYSTEME_DE_REGLES)
	var cas: Array = [
		[classe, "modificateurs_stats"], [classe, "exigences"], [classe, "points_de_depart"],
		[race, "modificateurs"],
	]
	for entree: Array in cas:
		var fiche: Resource = entree[0]
		_egal(
			_cles_proposees(fiche, str(entree[1])),
			GameConstants.get_stats_du_systeme(int(fiche.get("systeme"))),
			"⭐⭐⭐ « %s » propose les caractéristiques de SON système" % str(entree[1])
		)
	# ⭐⭐⭐⭐⭐ `competences` ET `sauvegardes` SONT DANS CETTE LISTE DEPUIS LE 25 déc. 2026 : elles ont un menu de clés TOUT EN
	# gardant des valeurs libres (`Dictionary[String, Variant]`), ce qui est exactement la demande de l'auteur — voir
	# `test_une_cle_typee_avec_des_valeurs_libres` pour ce que cela exige du formulaire de l'éditeur.
	for entree: Array in [[classe, "competences"], [race, "competences"], [monstre, "degres_competences"],
			[monstre, "rangs_competences"], [monstre, "bonus_competences_kits"]]:
		_egal(
			_cles_proposees(entree[0], str(entree[1])), GameConstants.get_ids_des_competences(),
			"⭐⭐⭐ « %s » propose les compétences du catalogue" % str(entree[1])
		)
	_egal(
		_cles_proposees(classe, "sauvegardes"), GameConstants.SAUVEGARDES,
		"⭐⭐⭐⭐⭐ Les CLÉS de `sauvegardes` sont les trois jets, nommés par le catalogue (« viguer » ne maîtrisait rien)"
	)
	_egal(
		GameConstants.SAUVEGARDES.size(), 3,
		"⭐⭐ Le vocabulaire des sauvegardes porte ses trois jets"
	)
	for sauvegarde: String in GameConstants.SAUVEGARDES:
		_verifier(
			sauvegarde in monstre,
			"⭐⭐⭐ « %s » (de GameConstants.SAUVEGARDES) est le nom d'un champ de FicheEntite" % sauvegarde
		)
	_egal(
		_cles_proposees(classe, "sauvegardes_maitrisees"), GameConstants.SAUVEGARDES,
		"⭐⭐⭐ Une classe ne maîtrise que des sauvegardes qui existent, et toutes sont proposées"
	)
	_egal(
		_cles_proposees(monstre, "sauvegardes_maitrisees"), GameConstants.SAUVEGARDES,
		"⭐⭐⭐ Une créature non plus"
	)
	# ⭐⭐⭐⭐⭐ LA CARACTÉRISTIQUE QUI PORTE CHAQUE SAUVEGARDE MAÎTRISÉE (5 janv. 2027) : c'est elle qui fait tenir les
	# six jets d'un compendium de 5e dans nos trois sauvegardes, et son menu propose les SIX du d20 — une faute de
	# frappe y serait aussi silencieuse que dans `sauvegardes_maitrisees`.
	_egal(
		_cles_proposees(monstre, "caracteristiques_maitrisees"), GameConstants.STATS_SYSTEME_D20,
		"⭐⭐⭐⭐⭐ Une créature dit QUELLE caractéristique porte ses sauvegardes maîtrisées, parmi les six du d20"
	)
	# ⭐⭐⭐⭐⭐ LES QUATRE DICTIONNAIRES D'OBJET « CONTRE UN TYPE D'ENTITÉ » (13 janv. 2027) : leurs clés sont les
	# valeurs de `GameConstants.TypeEntite`, proposées par leur NOM et à LEUR RANG — comme les types de dégâts.
	var attendus_types: Array = []
	for type_entite in GameConstants.TypeEntite.values():
		attendus_types.append([GameConstants.get_nom_type_entite(type_entite), type_entite])
	for champ: String in ["bonus_sauvegarde_contre_type", "bonus_classe_armure_contre_type",
			"bonus_attaque_contre_type", "bonus_degats_contre_type"]:
		var objet := FicheItem.new()
		_verifier(_est_outil(objet), "⭐⭐ FicheItem est `@tool` pour « %s »" % champ)
		_egal(
			_mots_et_rangs(objet, champ), attendus_types,
			"⭐⭐⭐⭐ « %s » propose chaque type d'entité par son nom AVEC son rang" % champ
		)
		_verifier(
			_lisible_par_l_editeur(_indices_de(objet, champ)),
			"⭐⭐⭐ …et F10 sait l'éditer (clés entières simples, montants entiers)"
		)
	_fin(titre)


## ==============================================================================
## 3. LES CAPACITÉS DE LA RESSOURCE ELLE-MÊME (la demande de l'auteur)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE MENU DÉCOULE DES CAPACITÉS CONNUES DE LA FICHE, PAS DU CATALOGUE (25 déc. 2026 — « regardes avec @tool si on
## peut avoir une liste qui découlerait de la liste des capacités connues de la ressource pour alimenter les dictionnaires
## qui les demandent comme usages_max_capacites ou attaque_de_base_capacites »).
##
## ⚠️⚠️ CE QUE L'ESSAI ÉPROUVE, ET POURQUOI C'EST CELA : le menu doit contenir les capacités de la fiche ET RIEN D'AUTRE.
## Proposer les 219 pouvoirs du catalogue serait un menu impraticable, et il laisserait écrire des usages pour un pouvoir
## que la créature n'a pas. ⭐ On vérifie aussi qu'une capacité ÉCRITE DANS LA FICHE (sans identifiant, donc désignée par son
## NOM) est proposée sous la même forme que celle que le jeu lit — c'est `get_identifiant()` des deux côtés : sans quoi les
## usages réglés ici ne seraient jamais retrouvés au lancement.
func test_le_menu_suit_les_capacites_de_la_fiche() -> void:
	var titre := "Le menu des usages propose les capacités de CETTE fiche, et rien d'autre"
	_debut(titre)
	var monstre := FicheEntite.new()
	var boule := _capacite("fireball", "Boule de feu")
	var soin := _capacite("heal", "Soin")
	var ecrite := _capacite("", "Souffle du dragonborn")
	monstre.capacites_innées = [boule, ecrite] as Array[FicheCapacite]
	monstre.grimoire_sorts = [soin, boule] as Array[FicheCapacite]
	# ⚠️⚠️ L'ATTENDU SE CALCULE COMME LE MENU, ET C'EST LE MÉCANISME QU'ON ÉPROUVE : `get_capacites_connues()` rend la MÊME
	# capacité deux fois quand elle est innée ET au grimoire (« fireball » ci-dessous), parce qu'elle liste des RESSOURCES
	# et que ses deux listes portent le même objet. Le menu, lui, propose des IDENTIFIANTS : il n'en montre donc qu'un, sans
	# quoi l'auteur croirait à deux pouvoirs (l'essai `_doublons` juste en dessous le dit à sa façon).
	var connues := MenusDeLInspecteur.identifiants_des_capacites(monstre.get_capacites_connues())
	_verifier(connues.size() >= 3, "⭐ La fiche connaît ses capacités (%d)" % connues.size())
	for champ: String in ["usages_max_capacites", "cout_capacites", "attaque_de_base_capacites", "reessais_de_parchemin"]:
		_egal(
			_cles_proposees(monstre, champ), connues,
			"⭐⭐⭐ « %s » propose les capacités connues de la fiche, dans leur ordre" % champ
		)
	_egal(
		_doublons(_cles_proposees(monstre, "usages_max_capacites")), [] as Array[String],
		"⚠️ Une capacité citée deux fois (préparée ET au grimoire) n'est proposée qu'une fois"
	)
	var vide := FicheEntite.new()
	_egal(
		_cles_proposees(vide, "usages_max_capacites"), [] as Array[String],
		"⭐ Une fiche sans capacité ne propose RIEN : le champ reste libre, au lieu d'inventer une liste"
	)
	# ⭐⭐⭐ ET POUR UNE CLASSE, LA MÊME IDÉE : ses deux dictionnaires d'usages parlent des pouvoirs qu'ELLE accorde, dédits
	# à tous les niveaux — un pouvoir accordé au niveau 1 ET au niveau 3 ne se propose pas deux fois.
	var classe := DefinitionClasse.new()
	classe.capacites = {1: ["fireball"], 3: ["heal", "fireball"]}
	var attendues: Array[String] = ["fireball", "heal"]
	for champ: String in ["usages_depart", "croissance_usages"]:
		_egal(
			_cles_proposees(classe, champ), attendues,
			"⭐⭐⭐ « %s » propose les capacités de la classe, sans doublon" % champ
		)
	_fin(titre)


## ==============================================================================
## 4. CE QUI RESTE LIBRE — ET L'ESSAI QUI L'EXPLIQUE
## ==============================================================================

## ⭐⭐⭐⭐⭐ TOUT N'EST PAS TYPABLE, ET C'EST UNE RÈGLE, PAS UN OUBLI : `Dictionary[int, Array[String]]` N'EXISTE PAS en
## GDScript (« Nested typed collections are not supported », mesuré le 25 déc. 2026). Les dictionnaires qui rangent des
## TABLEAUX ou des dictionnaires — `DefinitionClasse.capacites`, ses `sauvegardes` (un montant par niveau, ou une formule),
## `choix_dons`, `FicheNiveau.rencontres_fixes` — restent donc libres, et l'essai l'affirme pour que personne, plus tard,
## ne leur écrive un type par ressemblance.
##
## ⚠️⚠️ `sauvegardes` EST LE CAS QUI COMPTE : il est TECHNIQUEMENT typable pour ses clés, et l'envie de lui donner le menu
## des trois sauvegardes est réelle. Ce serait un dégât : un `hint_string` de dictionnaire typé ferait REFUSER par
## l'inspecteur les valeurs qui y vivent vraiment (une table par niveau, une formule), c'est-à-dire exactement ce que
## l'auteur y écrit à la main. L'essai garde donc l'absence de menu SUR CE CHAMP-LÀ, et dit pourquoi.
func test_les_dictionnaires_imbriques_restent_libres() -> void:
	var titre := "Un dictionnaire de collections imbriquées reste libre — et le dit"
	_debut(titre)
	# ⚠️⚠️ CE QU'IL EN RESTE, ET POURQUOI (mesuré le 25 déc. 2026) : GDScript REFUSE les collections typées imbriquées
	# (« Nested typed collections are not supported »), et les valeurs de ceux-ci sont des tables ou des dictionnaires.
	# Ils n'annoncent donc AUCUN type, et l'éditeur de données le DIT au lieu d'écraser leurs valeurs.
	# ⭐⭐ LA LISTE SE RÉDUIT, ET C'EST LE BUT DE CES SÉANCES : ne restent que les deux tables de `FicheNiveau`, qui
	# portent des rencontres et des événements écrits en toutes lettres. ⚠️ `FicheEntite.equipement` (des slots vers des
	# `FicheItem`) et ses deux tables de séries par catégorie d'arme (`[String, SpriteFrames]`) sont TYPÉS depuis ce
	# jour-là : leurs deux moitiés sont annoncées, donc plus rien à deviner — et leurs clés se nomment (voir les essais
	# suivants, qui éprouvent ce que ce typage apporte).
	var niveau: Resource = load("res://Engine/fiches/fiche_niveau.gd").new()
	for cas: Array in [[niveau, "rencontres_fixes"], [niveau, "evenements_cases"]]:
		var indices := _indices_de(cas[0], str(cas[1]))
		_verifier(
			indices.is_empty(),
			"⭐⭐ « %s » garde un `hint_string` VIDE (aucun type annoncé) : c'est un dictionnaire libre" % str(cas[1])
		)
		_verifier(
			not _est_un_dictionnaire_type(indices),
			"⭐⭐⭐ « %s » reste réglable dans l'inspecteur, avec ses tables" % str(cas[1])
		)
		_verifier(
			not _lisible_par_l_editeur(indices),
			"⭐⭐⭐ …et l'éditeur de données DIT qu'il ne sait pas l'éditer au lieu d'écraser ses valeurs"
		)
	_fin(titre)


## ==============================================================================
## 4 bis. LES DEMI-TYPÉS : UNE CLÉ CONNUE, UNE VALEUR LIBRE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA DEMANDE DE L'AUTEUR (25 déc. 2026 : « peut-on avoir des dictionnaires avec uniquement un type sur la clé ou
## la valeur et l'autre en libre ? ») — OUI, et c'est même la SEULE façon de donner un menu de clés à un champ dont les
## valeurs peuvent être une formule : `Dictionary[String, Variant]`.
##
## ⚠️⚠️ CE QUE CET ESSAI ÉPROUVE, ET POURQUOI C'EST LE POINT SENSIBLE : l'inspecteur de Godot annonce les types d'un
## dictionnaire par son `hint_string`, et il REFUSE toute valeur qui n'est pas du type annoncé. Écrire un menu sur un
## dictionnaire dont les valeurs ne sont PAS annoncées lui ferait donc refuser les formules et les tables qui y vivent —
## c'est exactement ce que faisait mon premier essai, qui a cassé la compilation de `test_montee_niveau.gd` en typant
## `modificateurs_stats` en `int`. On vérifie donc les QUATRE choses ensemble :
##   • la clé est annoncée (donc elle a un menu, et une faute y est impossible) ;
##   • la valeur est LIBRE (une table, une formule et un nombre cohabitent) ;
##   • le lecteur du jeu les lit toujours comme avant ;
##   • et l'éditeur de données sait ouvrir le champ sans rien y casser.
func test_une_cle_typee_avec_des_valeurs_libres() -> void:
	var titre := "Une clé peut être typée sans que ses valeurs le soient"
	_debut(titre)
	var classe := DefinitionClasse.new()
	for champ: String in ["modificateurs_stats", "competences", "sauvegardes"]:
		var indices := _indices_de(classe, champ)
		_verifier(
			_est_un_dictionnaire_type(indices),
			"⭐⭐⭐ « %s » annonce ses DEUX moitiés (« %s » : la clé, puis la valeur)" % [champ, indices]
		)
		_egal(
			MenusDeLInspecteur.type_annonce(indices), TYPE_STRING,
			"⭐⭐⭐ …dont une CLÉ de texte, donc avec un menu"
		)
		_verifier(
			_lisible_par_l_editeur(indices),
			"⭐⭐⭐ …et l'éditeur de données sait ouvrir « %s » (c'est le bénéfice : sans type annoncé, il refusait)" % champ
		)
	# ⭐⭐⭐ UNE TABLE, UNE FORMULE ET UN NOMBRE COHABITENT DANS LE MÊME CHAMP : c'est tout l'intérêt du demi-typage — la
	# classe ne s'interdit pas la formule en se donnant un menu. ⚠️ On range par `assign()` parce que la table vient d'une
	# VARIABLE, ce qu'un champ typé refuse quand on passe par `=` (mesuré le 25 déc. 2026) — et un littéral écrit sur place,
	# lui, se convertit tout seul (`Tests/test_formules.gd` range exactement « { "vigueur": [1, 2], "reflexe": "niveau/2" } »).
	classe.sauvegardes.assign({"vigueur": [2, 3, 4], "reflexe": "niveau/3", "volonte": 1})
	_egal(classe.sauvegardes.size(), GameConstants.SAUVEGARDES.size(), "⭐⭐⭐ Les trois sauvegardes y sont rangées")
	_egal(
		typeof(classe.sauvegardes.get("vigueur", null)), TYPE_ARRAY,
		"⭐⭐⭐ Une TABLE par niveau reste une table (et ne devient pas du texte)"
	)
	_egal(
		classe.get_sauvegarde("reflexe", 3), Formules.valeur("niveau/3", 3),
		"⭐⭐⭐ Et une FORMULE s'y lit comme une formule — c'est elle qui justifie des valeurs libres"
	)
	_egal(classe.get_sauvegarde("volonte", 3), 1, "⭐⭐⭐ Un nombre écrit en clair ne bouge pas, comme avant")
	_fin(titre)


## ==============================================================================
## 5. L'ÉDITEUR DE DONNÉES SAIT ENFIN LES OUVRIR
## ==============================================================================

## ⭐⭐⭐⭐⭐ TYPER UN DICTIONNAIRE, C'EST AUSSI L'OUVRIR DANS F10 — et c'est le bénéfice que l'auteur ne demandait pas : sa
## règle est que l'éditeur n'invente pas les types (« Un dictionnaire : à régler dans l'inspecteur de Godot »), donc un
## dictionnaire typé EST éditable. L'essai le vérifie par le GESTE : régler le montant d'une résistance range bien un
## ENTIER dans la fiche, et choisir un mot dans le menu des clés renomme la clé en gardant son montant.
func test_l_editeur_edite_un_dictionnaire_type() -> void:
	var titre := "F10 ouvre un dictionnaire typé : ses clés au menu, ses montants réglables"
	_debut(titre)
	var monstre := FicheEntite.new()
	var temoin := int(GameConstants.TypeDegats.FEU)
	monstre.resistances = {temoin: 50}
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(monstre)
	var boite: Variant = formulaire.controles().get("resistances", null)
	_verifier(boite is VBoxContainer, "⭐⭐⭐ Le dictionnaire typé est éditable (et non « à régler dans l'inspecteur »)")
	if boite is VBoxContainer:
		var ligne := _premiere_ligne(boite as VBoxContainer)
		_verifier(ligne != null, "⭐ Une entrée existante s'affiche")
		if ligne != null:
			var cle := ligne.get_child(0)
			var montant := ligne.get_child(1)
			_verifier(cle is OptionButton, "⭐⭐⭐ La clé est un MENU (les types de dégâts), pas un champ de texte")
			_verifier(montant is SpinBox, "⭐⭐ Le montant se règle dans un champ de nombre")
			if cle is OptionButton:
				_egal(
					(cle as OptionButton).get_item_text((cle as OptionButton).selected),
					GameConstants.get_noms_des_types_de_degats()[temoin],
					"⭐⭐⭐ …et le type s'y lit par son nom, pas par son chiffre"
				)
			if montant is SpinBox:
				(montant as SpinBox).value = 75
				_egal(
					int(monstre.resistances.get(temoin, 0)), 75,
					"⭐⭐⭐ Régler le montant écrit un NOMBRE dans la fiche (et non le texte du champ)"
				)
			# ⭐ RENOMMER PAR LE MENU : on choisit un AUTRE type, la clé change et le montant suit.
			if cle is OptionButton:
				var autre := -1
				for i in range((cle as OptionButton).item_count):
					if int((cle as OptionButton).get_item_metadata(i)) != temoin:
						autre = i
						break
				if autre >= 0:
					var voulu := int((cle as OptionButton).get_item_metadata(autre))
					(cle as OptionButton).item_selected.emit(autre)
					_verifier(
						monstre.resistances.has(voulu) and not monstre.resistances.has(temoin),
						"⭐⭐⭐ Choisir un autre type RENOMME la clé, en gardant son montant"
					)
	formulaire.free()
	_fin(titre)


## ⭐⭐⭐⭐⭐ UNE CLÉ QUI N'EST PAS DU TEXTE NE SE RENOMME PAS, ET NE S'INVENTE PAS : `FicheTerrainCombat.couts` range
## « une case → son prix » (`Vector2i(9, 6)`). L'éditeur montre donc la clé en LECTURE SEULE, laisse régler le prix, et
## GRISE le bouton d'ajout — sans quoi il proposerait d'ajouter une case au hasard, ou écrirait une clé que la fiche refuse.
## ⭐ Même règle pour les clés ENTIÈRES sans menu (`expertises` : le niveau où la classe accorde une expertise).
func test_une_cle_qui_n_est_pas_du_texte_ne_s_invente_pas() -> void:
	var titre := "Une clé de case ou de niveau se montre, ne se renomme pas et ne s'invente pas"
	_debut(titre)
	var terrain: Resource = load("res://Engine/tactique/fiche_terrain_combat.gd").new()
	var case_temoin := Vector2i(9, 6)
	terrain.set("couts", {case_temoin: 2})
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(terrain)
	_verifier(
		_lisible_par_l_editeur(_indices_de(terrain, "couts")),
		"⭐⭐⭐ Un dictionnaire typé dont les clés sont des CASES est éditable (ses montants se règlent)"
	)
	var boite: Variant = formulaire.controles().get("couts", null)
	if boite is VBoxContainer:
		var ligne := _premiere_ligne(boite as VBoxContainer)
		if ligne != null:
			var cle := ligne.get_child(0)
			_verifier(cle is Label, "⭐⭐⭐ La case s'affiche en LECTURE SEULE (ce n'est pas du texte)")
			if cle is Label:
				_egal((cle as Label).text, str(case_temoin), "…et elle se lit telle quelle")
			_verifier(ligne.get_child(1) is SpinBox, "⭐⭐ Son prix, lui, se règle")
		var ajout := _dernier_bouton(boite as VBoxContainer)
		_verifier(ajout != null and (ajout as Button).disabled, "⭐⭐⭐ On n'ajoute pas une case au hasard : le bouton est grisé")
	var classe := DefinitionClasse.new()
	classe.expertises = {6: 1}
	var autre := FormulaireDeRessource.new()
	add_child(autre)
	autre.poser(classe)
	var boite_expertises: Variant = autre.controles().get("expertises", null)
	if boite_expertises is VBoxContainer:
		var ligne := _premiere_ligne(boite_expertises as VBoxContainer)
		if ligne != null:
			_verifier(
				ligne.get_child(0) is Label,
				"⭐⭐⭐ Le NIVEAU d'une expertise (une clé entière) se montre sans se renommer"
			)
		var ajout := _dernier_bouton(boite_expertises as VBoxContainer)
		_verifier(
			ajout != null and (ajout as Button).disabled,
			"⭐⭐⭐ …et il ne s'invente pas non plus : on règle des niveaux depuis l'inspecteur"
		)
	formulaire.free()
	autre.free()
	_fin(titre)


## ==============================================================================
## 6. LE CHAMP LIBRE QUI RESTE, ET QUI A LE DROIT DE L'ÊTRE
## ==============================================================================

## ⭐⭐⭐⭐⭐ UN DICTIONNAIRE NON TYPÉ N'EST PAS ÉDITABLE, ET L'ÉDITEUR LE DIT : c'est la règle d'origine, et elle vaut encore.
## L'essai la garde pour qu'un futur « il suffirait d'éditer ça aussi » ne fasse pas écrire des valeurs au hasard dans un
## champ dont personne ne connaît le type.
## ⚠️ IL SE PREND SUR `FicheNiveau.rencontres_fixes` DEPUIS LE 25 déc. 2026, parce que `FicheEntite.equipement` — qui
## servait d'exemple — est TYPÉ maintenant (`[int, FicheItem]`) : ce qui reste vraiment nu, ce sont les tables de niveau,
## qui portent des rencontres écrites en toutes lettres.
func test_un_dictionnaire_sans_type_reste_a_l_inspecteur() -> void:
	var titre := "Un dictionnaire dont on ne connaît pas les types n'est pas éditable dans F10"
	_debut(titre)
	var niveau: Resource = load("res://Engine/fiches/fiche_niveau.gd").new()
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(niveau)
	var boite: Variant = formulaire.controles().get("rencontres_fixes", null)
	_verifier(boite is VBoxContainer, "⭐ Le champ est montré (on ne cache jamais ce qu'on n'édite pas)")
	_verifier(
		not _lisible_par_l_editeur(_indices_de(niveau, "rencontres_fixes")),
		"⭐⭐⭐ F10 annonce qu'il ne sait pas l'éditer, au lieu de deviner ses types"
	)
	if boite is VBoxContainer:
		var texte := ""
		for enfant in (boite as VBoxContainer).get_children():
			if enfant is Label:
				texte += (enfant as Label).text
		_verifier(
			texte.contains("inspecteur"),
			"⭐⭐⭐ …et il le DIT à l'auteur (« à régler dans l'inspecteur de Godot »)"
		)
	formulaire.free()
	_fin(titre)


## ==============================================================================
## 7. L'ÉQUIPEMENT : DES SLOTS NOMMÉS, ET RIEN D'AUTRE QU'UN OBJET
## ==============================================================================

## ⭐⭐⭐⭐⭐ CE QUE LE TYPAGE DE L'ÉQUIPEMENT APPORTE (25 déc. 2026).
##
## ⚠️⚠️ SES CLÉS S'ÉCRIVENT EN CHIFFRES dans les fiches — `equipement = { 1: ExtResource(...), 2: null }` — et « 5 » pose
## la pièce sur la TÊTE. Un chiffre faux habillait donc le mauvais membre, en silence, et un mot pouvait entrer à la
## place d'un objet. Maintenant les DEUX moitiés sont annoncées : l'inspecteur refuse ce qui n'est pas un `FicheItem`
## (mesuré : « Unable to convert value at key "7" from "String" to "Object" »), et le champ des clés propose les slots
## NOMMÉS.
##
## ⭐ AUCUN NOM N'EST ÉCRIT EN DUR ICI : le témoin est la table que le jeu utilise vraiment (`GameConstants.NOMS_SLOTS`),
## et l'essai exige le nom ET le rang — les slots commencent à 1 (AUCUN n'en est un), et l'ordre d'écriture de la table
## n'est pas celui des valeurs (« Torse » vaut 4, « Tête » 5, « Deux mains » 3).
func test_l_equipement_nomme_ses_emplacements() -> void:
	var titre := "L'équipement annonce ses deux moitiés et nomme ses emplacements"
	_debut(titre)
	var monstre := FicheEntite.new()
	var indices := _indices_de(monstre, "equipement")
	_verifier(
		_est_un_dictionnaire_type(indices),
		"⭐⭐⭐ L'équipement annonce ses DEUX moitiés (« %s ») : l'inspecteur sait ce qu'il accepte" % indices
	)
	_egal(
		MenusDeLInspecteur.type_annonce(MenusDeLInspecteur._cles_du_hint_string(indices)), TYPE_INT,
		"⭐ …une clé ENTIÈRE (un slot de l'énuméré), et non un mot"
	)
	_egal(
		MenusDeLInspecteur.type_annonce(MenusDeLInspecteur._type_des_valeurs(indices)), TYPE_OBJECT,
		"⭐⭐⭐ …et une valeur OBJET : un mot ne se range plus dans l'équipement d'un pion"
	)
	# LE MENU, MOT POUR MOT CELUI DU JEU : le nom ET le rang, pris sur `NOMS_SLOTS` et sur ses clés.
	var attendus: Array = []
	for slot: int in GameConstants.NOMS_SLOTS:
		attendus.append([GameConstants.NOMS_SLOTS[slot], slot])
	_egal(
		_mots_et_rangs(monstre, "equipement"), attendus,
		"⭐⭐⭐⭐ Le menu propose chaque emplacement NOMMÉ avec SON RANG (« Tête:5 ») — la table du jeu, jamais une recopie"
	)
	_verifier(
		not _lisible_par_l_editeur(indices),
		"⭐ F10 laisse ce champ à l'inspecteur (un objet n'a pas d'éditeur simple) et le DIT, au lieu de deviner"
	)
	_fin(titre)


## ==============================================================================
## 8. LES TABLES DE SÉRIES PAR CATÉGORIE D'ARME
## ==============================================================================

## ⭐⭐⭐⭐⭐ LES DEUX TABLES QUI CHANGENT LE DESSIN DU PION SELON L'ARME TENUE (25 déc. 2026).
##
## ⚠️⚠️ LEUR VALEUR EST LA SÉRIE À JOUER, pas son nom : le pion change de dessin quand le personnage change d'arme, et
## `serie_pour_l_arme` la lit pour le plateau comme pour le combat. Ranger un mot (un nom de clip, une faute de frappe)
## y faisait tomber le pion À L'ÉCRAN, loin de la fiche — désormais les deux moitiés sont annoncées et l'écriture est
## refusée sur-le-champ (« Unable to convert value at key "hache" from "String" to "Object" », mesuré).
##
## ⭐ LEURS CLÉS, ELLES, N'ONT PAS DE MENU, ET C'EST VOULU : il n'existe AUCUNE liste des catégories d'ANIMATION dans le
## projet — celle des armes mêle les armes et les six éléments, dont l'auteur a dit qu'ils ne sont pas des catégories
## d'animation. L'essai garde donc l'absence de menu, pour qu'un futur « il suffirait de proposer `CATEGORIES_SRPG` » ne
## fasse pas écrire des mots qui n'en sont pas.
##
## ⭐⭐ ET LE PLUS IMPORTANT EST AILLEURS : LES FICHES DÉJÀ ÉCRITES SE RECHARGENT. Un personnage du catalogue porte
## « { "hache": ExtResource(...) } » depuis le 22 déc. ; l'essai en ouvre un vrai, trouvé PAR SA PROPRIÉTÉ et jamais par
## son nom — un personnage renommé ou rangé ailleurs ne le fait pas tomber.
func test_les_tables_de_series_ne_prennent_que_des_series() -> void:
	var titre := "Les tables de séries par catégorie n'acceptent qu'une série, et se rechargent"
	_debut(titre)
	var monstre := FicheEntite.new()
	for champ: String in ["animations_par_categorie", "animations_tactiques_par_categorie"]:
		var indices := _indices_de(monstre, champ)
		_verifier(
			_est_un_dictionnaire_type(indices),
			"⭐⭐⭐ « %s » annonce ses DEUX moitiés (« %s ») : l'inspecteur sait ce qu'il accepte" % [champ, indices]
		)
		_egal(
			MenusDeLInspecteur.type_annonce(MenusDeLInspecteur._cles_du_hint_string(indices)), TYPE_STRING,
			"⭐ Sa clé est la catégorie de l'arme, donc du TEXTE"
		)
		_egal(
			MenusDeLInspecteur.type_annonce(MenusDeLInspecteur._type_des_valeurs(indices)), TYPE_OBJECT,
			"⭐⭐⭐ Et sa valeur un OBJET (la série elle-même), jamais le nom d'un clip"
		)
		_verifier(
			_cles_proposees(monstre, champ).is_empty(),
			"⭐⭐ …et AUCUN menu de clés : cette liste n'existe pas dans le projet, on n'en invente donc pas une"
		)
	var chemin := _un_personnage_avec_une_table()
	if chemin.is_empty():
		print("  (aucun personnage du catalogue ne porte de table de séries : rien à recharger)")
	else:
		var fiche: Resource = load(chemin)
		_verifier(fiche != null, "⭐⭐⭐ Une fiche déjà écrite (%s) se recharge" % chemin.get_file())
		if fiche != null:
			_verifier(
				not fiche.animations_par_categorie.is_empty(),
				"⭐⭐⭐ …sa table par catégorie est bien là, entière"
			)
			_verifier(
				fiche.animations_par_categorie.values()[0] is SpriteFrames,
				"⭐⭐⭐ …et chaque entrée reste une SÉRIE"
			)
	_fin(titre)


## ==============================================================================
## LES OUTILS DES ESSAIS
## ==============================================================================

## UN PERSONNAGE DU CATALOGUE QUI PORTE UNE TABLE DE SÉRIES — trouvé PAR SA PROPRIÉTÉ, jamais par son nom ni par son
## fichier : un personnage renommé ou rangé dans un autre dossier ne fait pas tomber l'essai, et une fiche neuve qui
## apporte la première table est trouvée toute seule. Rend "" quand le catalogue n'en porte aucune.
func _un_personnage_avec_une_table() -> String:
	var a_visiter: Array[String] = ["res://Resources/Characters"]
	while not a_visiter.is_empty():
		var dossier: String = a_visiter.pop_back()
		var ouvreur := DirAccess.open(dossier)
		if ouvreur == null:
			continue
		for nom in ouvreur.get_files():
			if not nom.ends_with(".tres"):
				continue
			var fiche: Resource = load("%s/%s" % [dossier, nom])
			if fiche != null and not fiche.animations_par_categorie.is_empty():
				return "%s/%s" % [dossier, nom]
		for sous_dossier in ouvreur.get_directories():
			a_visiter.append("%s/%s" % [dossier, sous_dossier])
	return ""


func _capacite(identifiant: String, nom: String) -> FicheCapacite:
	var capacite: FicheCapacite = load("res://Engine/fiches/fiche_capacite.gd").new()
	capacite.id = identifiant
	capacite.nom = nom
	return capacite


## LES MOTS ET LEURS RANGS, tels que le menu les annonce : « 2/2:feu:3,froid:4 » rend [[feu, 3], [froid, 4]].
func _mots_et_rangs(fiche: Object, champ: String) -> Array:
	var couples: Array = []
	var indices := _indices_de(fiche, champ)
	var moitie := _moitie_des_cles(indices)
	for mot in moitie.split(",", false):
		var rang := mot.rfind(":")
		if rang > 0:
			couples.append([mot.substr(0, rang), mot.substr(rang + 1).to_int()])
		else:
			couples.append([mot, 0])
	return couples


## LES SEULS MOTS DU MENU D'UN DICTIONNAIRE (sans leur rang) : c'est ce que l'auteur lit dans son menu.
func _cles_proposees(fiche: Object, champ: String) -> Array[String]:
	var mots: Array[String] = []
	for couple: Array in _mots_et_rangs(fiche, champ):
		mots.append(str(couple[0]))
	return mots


## LA MOITIÉ « CLÉS » D'UN `hint_string` : « 4/2:feu,froid;2: » → « feu,froid ». ⚠️ C'est la PREMIÈRE des deux moitiés que
## `PROPERTY_HINT_DICTIONARY_TYPE` sépare d'un point-virgule — la seconde décrit les VALEURS.
func _moitie_des_cles(indices: String) -> String:
	var moities := indices.split(";", false)
	if moities.is_empty():
		return ""
	var moitie := str(moities[0])
	var apres := moitie.find(":")
	return moitie.substr(apres + 1) if apres > 0 else moitie


func _indices_de(fiche: Object, champ: String) -> String:
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) == champ:
			return str(propriete["hint_string"])
	return ""


## LE DICTIONNAIRE EST-IL TYPÉ POUR GODOT ? Son `hint_string` porte alors DEUX moitiés, séparées d'un point-virgule
## (« 4:;2: » = des clés de texte, des valeurs entières). ⚠️ Un dictionnaire libre n'annonce RIEN : « ».
func _est_un_dictionnaire_type(indices: String) -> bool:
	return indices.split(";", false).size() == 2


## L'ÉDITEUR DE DONNÉES SAIT-IL L'ÉDITER ? On lui pose la question à LUI (`FormulaireDeRessource`), jamais à une copie de sa
## règle : un essai qui recopierait « clé de texte et valeur simple » finirait par contredire le formulaire.
func _lisible_par_l_editeur(indices: String) -> bool:
	var formulaire := FormulaireDeRessource.new()
	var lisible: bool = formulaire.call("_type_du_dictionnaire_est_simple", indices)
	formulaire.free()
	return lisible


func _premiere_ligne(boite: VBoxContainer) -> HBoxContainer:
	for enfant in boite.get_children():
		if enfant is HBoxContainer:
			return enfant as HBoxContainer
	return null


func _dernier_bouton(boite: VBoxContainer) -> Button:
	var trouves: Array[Button] = []
	for enfant in boite.get_children():
		if enfant is Button:
			trouves.append(enfant as Button)
	return trouves[trouves.size() - 1] if not trouves.is_empty() else null


func _est_outil(fiche: Object) -> bool:
	var script: Script = fiche.get_script()
	if script == null:
		return false
	return str(script.source_code).begins_with("@tool")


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
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	echecs.clear()
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])
