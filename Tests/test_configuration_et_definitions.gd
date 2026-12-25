extends Node

## LA CONFIGURATION DÉCIDE DE CE QUE LE MOTEUR LIT (bug joué par l'auteur, 15 déc. 2026).
##
## ⭐⭐⭐ LE BUG, ET IL A COÛTÉ CHER : l'arène n'écrivait que `GameState.systeme_de_regles`, jamais la
## configuration. Or ce sont les DOSSIERS DE DÉFINITIONS qui viennent de la configuration
## (`ConfigurationPartie.appliquer` -> `DefinitionsPersonnage.definir_dossiers_du_jeu`). L'arène
## testait donc du d100 en lisant les dossiers du d20 : le moteur retombait sur les classes
## construites EN CODE (`_fabriquer_classe`), qui ne suivent pas les `.tres` corrigés — d'où une Kyra
## qui « gardait une vieille version » (Rimit présent, Gires absent) quoi qu'on régénère.
##
## ⚠️⚠️ L'ESSAI MONTE SA PROPRE CONFIGURATION ET SON PROPRE DOSSIER temporaire : il ne dépend ni des
## fichiers de l'auteur, ni de l'équilibrage de ses classes. Il vérifie le MÉCANISME : un dossier de
## définitions nommé par une configuration est réellement lu par le moteur.
##
## ⭐⭐ LE ROUGE EST EMBARQUÉ : les deux dernières faces fabriquent une configuration VOLONTAIREMENT fausse et
## éprouvent ce que le moteur en fait.
##
## ⭐⭐⭐ ET DEPUIS LE 20 DÉCEMBRE 2026, LE REPLI N'EXISTE PLUS (ses mots : « La config contient les dossiers de
## classe et race à lire. Si ces dossiers sont vides c'est évidemment une erreur de l'auteur, pas de repli en code :
## on affiche une erreur et on quitte »). ⚠️⚠️ CES DEUX FACES AFFIRMAIENT L'INVERSE — « un dossier absent laisse la
## définition du code en place », « sans rien sur le disque, la classe vient du CODE » —, c'était le repli, et il a
## disparu : un dossier qui ne donne rien est une ERREUR, et le code n'invente plus de définition de secours.
##
## ⚠️⚠️ LE CONTRÔLE QUI QUITTE EST DANS LE JEU, PAS ICI : c'est `GameState.appliquer_la_configuration_par_defaut`
## qui affiche l'erreur et arrête tout à l'ouverture. ⭐ Le moteur, lui, se contente de la SIGNALER et de la garder
## (`DefinitionsPersonnage.erreur_de_configuration`) — c'est ce que ces faces éprouvent, et c'est aussi ce qui
## permet à un essai de fabriquer exprès une configuration fausse sans mourir.

var _echecs: Array[String] = []
var _reussis: int = 0

## Le dossier temporaire de l'essai : ses propres classes, jamais celles de l'auteur.
const DOSSIER_ESSAI := "user://test_tmp/classes_configuration"

## ⭐ Un dossier RÉEL mais VIDE : c'est ainsi qu'on demande « le disque n'a rien à dire » sans se tromper de sujet
## (voir test_un_dossier_vide_est_une_erreur).
const DOSSIER_VIDE := "user://test_tmp/classes_vides"

## Le dossier des RACES de l'essai : celui des héros du d100, déjà utilisé plus bas pour la classe témoin. Un dossier
## qui en contient vraiment, donc : ce n'est pas le sujet de ce fichier, et il ne doit pas ajouter sa propre erreur.
const DOSSIER_RACES_DE_L_ESSAI := "res://Resources/Races/d100_ps4"


func _init() -> void:
	_preparer_le_dossier_d_essai()
	test_le_dossier_de_la_configuration_est_lu()
	test_un_dossier_inexistant_ne_donne_rien()
	test_un_dossier_vide_est_une_erreur()
	_rapport()


## ⭐ LE CŒUR : une classe écrite dans un dossier nommé par la configuration est CELLE QUE LE MOTEUR
## LIT — et elle remplace ce que le code construirait.
func test_le_dossier_de_la_configuration_est_lu() -> void:
	var avant := _dossiers_actuels()
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_RACES_DE_L_ESSAI)
	var fiche := _classe_d_essai()
	_verifier(
		fiche.capacites.has(7) and str(fiche.capacites[7]).contains("du_fichier"),
		"Le dossier nommé par la configuration est lu par le moteur (le bug de l'arène)"
	)
	_verifier(
		not fiche.capacites.has(9),
		"…et la classe est celle du FICHIER : le niveau 9 du code n'y est pas"
	)
	_rendre_les_dossiers(avant)


## Un dossier qui n'existe pas ne donne RIEN — et c'est une ERREUR, pas un retour au code.
##
## ⭐⭐⭐ CE QUE CETTE FACE DISAIT AVANT : « un dossier absent laisse la définition du code en place ». C'était le
## REPLI, celui que l'auteur a fait disparaître : le disque n'a rien à dire, donc le moteur n'invente RIEN, il
## SIGNALE — et la fiche ne trouve alors aucune définition du tout. ⚠️ `recharger()` est dans l'appel : sans lui,
## les tables déjà construites resteraient en place et l'essai éprouverait le chargement précédent.
func test_un_dossier_inexistant_ne_donne_rien() -> void:
	var avant := _dossiers_actuels()
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		"res://Resources/Classes/dossier_qui_n_existe_pas", DOSSIER_RACES_DE_L_ESSAI
	)
	DefinitionsPersonnage.recharger()
	_verifier(
		not DefinitionsPersonnage.erreur_de_configuration.is_empty(),
		"Un dossier absent est SIGNALÉ : « %s »" % DefinitionsPersonnage.erreur_de_configuration
	)
	_verifier(
		not DefinitionsPersonnage.les_ids_de_classes_venus_du_dossier().has(GameConstants.Classes.ALYS),
		"…et la classe ne vient PAS du fichier (rien n'a été lu dans ce dossier)"
	)
	# ⚠️⚠️ LE DERNIER REPLI QUI RESTE, ET IL EST DIT : faute de fichier, c'est le DÉFAUT fabriqué par le code qui
	# répond encore (voir `_fabriquer_classe`). C'est le seul morceau de « classe écrite dans le code » qui survive,
	# il est SIGNALÉ par `nom_de_classe`, et il partira quand toutes les classes auront leur .tres.
	_verifier(
		_classe_repond_est_celle_du_code(GameConstants.Classes.ALYS),
		"…mais la classe répond quand même : c'est le DÉFAUT DU CODE (le dernier repli, à retirer un jour)"
	)
	_rendre_les_dossiers(avant)


## ⭐⭐⭐ UN DOSSIER RÉEL MAIS VIDE EST UNE ERREUR (ses mots : « pas de repli en code : on affiche une erreur et on
## quitte »).
##
## ⚠️⚠️ CETTE FACE AFFIRMAIT L'INVERSE — « sans rien sur le disque, la classe vient du CODE » —, et son nom disait
## « le code gagne ». ⭐ La différence est dans le VERBE : le code ne « gagne » plus rien, il ne reste que ce qui
## n'a pas encore de ressource, et le moteur le DIT.
##
## ⚠️⚠️ ELLE VISAIT AUSSI LE PIÈGE INVERSÉ DU 15 DÉCEMBRE : des dossiers vides au sens « chaîne vide » retombaient
## sur le catalogue du MOTEUR, si bien qu'il fallait un dossier réel mais vide pour éprouver le repli. Ce repli-là
## n'existe plus : une chaîne vide est signalée elle aussi (voir test_un_dossier_inexistant_ne_donne_rien, dont le
## dossier n'existe pas non plus).
func test_un_dossier_vide_est_une_erreur() -> void:
	_preparer_le_dossier_vide()
	var avant := _dossiers_actuels()
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_VIDE, DOSSIER_RACES_DE_L_ESSAI)
	DefinitionsPersonnage.recharger()
	_verifier(
		DefinitionsPersonnage.erreur_de_configuration.contains("aucune classe"),
		"Un dossier vide est SIGNALÉ, et l'erreur nomme ce qui manque : « %s »"
		% DefinitionsPersonnage.erreur_de_configuration
	)
	_verifier(
		not DefinitionsPersonnage.les_ids_de_classes_venus_du_dossier().has(GameConstants.Classes.ALYS),
		"…et rien n'en vient : le dossier vide n'a rien donné"
	)
	_rendre_les_dossiers(avant)


## ⭐ LA CLASSE QUI RÉPOND EST-ELLE CELLE DU CODE ? On demande les DEUX à leurs portes et on compare — aucune valeur
## n'est recopiée. C'est la façon de dire « ce n'est pas une donnée, c'est encore le défaut du code ».
func _classe_repond_est_celle_du_code(id: GameConstants.Classes) -> bool:
	var repond := DefinitionsPersonnage.get_classe(id)
	var du_code := DefinitionsPersonnage.get_classe_du_code(id)
	if repond == null or du_code == null:
		return false
	return repond.id == du_code.id and repond.nom == du_code.nom


## Une CLASSE de l'énuméré du moteur, lue par son identifiant : c'est ainsi que les fiches de héros
## la retrouvent (`FicheEntite.get_definition_classe` -> `DefinitionsPersonnage.get_classe`).
func _classe_d_essai() -> DefinitionClasse:
	return DefinitionsPersonnage.get_classe(GameConstants.Classes.ALYS)


## Deux dossiers et une classe, écrits par l'essai lui-même : le MÉCANISME se vérifie sans toucher aux
## données de l'auteur.
func _preparer_le_dossier_d_essai() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_VIDE)
	var racine := DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	if racine != OK and not DirAccess.dir_exists_absolute(DOSSIER_ESSAI):
		push_error("ECHEC : dossier d'essai impossible (%s)" % error_string(racine))
	var source := "res://Resources/Classes/d100_ps4/alys_classe.tres"
	var classe = ResourceLoader.load(source)
	if classe == null:
		push_error("ECHEC : la classe témoin ne se charge pas (%s)" % source)
		return
	# ⚠️⚠️ PAR `assign()`, ET NON PAR `=`, PARCE QUE `classe` EST SANS TYPE ICI (`ResourceLoader.load` rend un Variant) :
	# un littéral écrit sur place ne se convertit que si Godot CONNAÎT le type du champ (« classe.capacites = {…} » marche
	# quand la variable est déclarée `DefinitionClasse`), et un dictionnaire TYPÉ refuse alors une `Dictionary` nue sans un
	# mot — mesuré le 25 déc. 2026, le jour où `capacites` est devenu `Dictionary[int, Array]`.
	classe.capacites.assign({ 7: ["du_fichier"] })
	var sortie := "%s/alys_classe.tres" % DOSSIER_ESSAI
	# ⚠️ Une COPIE : l'essai écrit sa propre classe, jamais celle de l'auteur.
	if ResourceSaver.save(classe, sortie) != OK:
		push_error("ECHEC : la classe d'essai ne s'écrit pas (%s)" % sortie)


## ⭐⭐ LE SEUL DISCRIMINANT QUI NE DÉPEND D'AUCUNE DONNÉE DE L'AUTEUR : la classe d'essai porte la
## valeur « du_fichier » au niveau 7, le code porte la sienne. Comparer les NIVEAUX ne dit rien — les
## deux jeux de niveaux sont identiques (constaté le 15 déc. 2026 : `[1,7,8,9,13,15,18,26,29]` des deux
## côtés). On regarde donc le CONTENU, et seulement s'il vient de l'essai.
func _niveau_7_contient(fiche: DefinitionClasse, marqueur: String) -> bool:
	return fiche.capacites.has(7) and str(fiche.capacites[7]).contains(marqueur)


## Le dossier VIDE de l'essai : créé au besoin, jamais rempli.
func _preparer_le_dossier_vide() -> void:
	if not DirAccess.dir_exists_absolute(DOSSIER_VIDE):
		DirAccess.make_dir_recursive_absolute(DOSSIER_VIDE)


func _rendre_les_dossiers(avant: Array) -> void:
	DefinitionsPersonnage.definir_dossiers_du_jeu(str(avant[0]), str(avant[1]))


## Les dossiers que le moteur lit en ce moment, lus là où ils vivent : `definir_dossiers_du_jeu` ne
## rend rien, c'est donc AVANT l'appel qu'on les prend, pour pouvoir les remettre après.
func _dossiers_actuels() -> Array:
	return [DefinitionsPersonnage.dossier_du_jeu_classes, DefinitionsPersonnage.dossier_du_jeu_races]


func _verifier(condition: bool, message: String) -> void:
	if condition:
		_reussis += 1
	else:
		_echecs.append(message)


func _rapport() -> void:
	print("=== test_configuration_et_definitions : %d verifications ===" % (_reussis + _echecs.size()))
	if _echecs.is_empty():
		print("%d/%d OK" % [_reussis, _reussis])
		return
	for echec in _echecs:
		push_error("ECHEC : %s" % echec)
	print("%d/%d" % [_reussis, _reussis + _echecs.size()])
