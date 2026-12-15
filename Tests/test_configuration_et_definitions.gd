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
## ⭐⭐ LE ROUGE EST EMBARQUÉ : `test_sans_configuration_le_code_gagne()` affirme que SANS dossier
## nommé, la définition vient du code — c'est précisément ce qui se passait dans l'arène.

var _echecs: Array[String] = []
var _reussis: int = 0

## Le dossier temporaire de l'essai : ses propres classes, jamais celles de l'auteur.
const DOSSIER_ESSAI := "user://test_tmp/classes_configuration"

## ⭐ Un dossier RÉEL mais VIDE : c'est ainsi qu'on demande « le disque n'a rien à dire » sans tomber
## sur le repli du moteur (voir test_sans_dossier_le_code_gagne).
const DOSSIER_VIDE := "user://test_tmp/classes_vides"


func _init() -> void:
	_preparer_le_dossier_d_essai()
	test_le_dossier_de_la_configuration_est_lu()
	test_un_dossier_inexistant_ne_donne_rien()
	test_sans_dossier_le_code_gagne()
	_rapport()


## ⭐ LE CŒUR : une classe écrite dans un dossier nommé par la configuration est CELLE QUE LE MOTEUR
## LIT — et elle remplace ce que le code construirait.
func test_le_dossier_de_la_configuration_est_lu() -> void:
	var avant := _dossiers_actuels()
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_ESSAI)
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


## Un dossier qui n'existe pas ne doit RIEN donner : la définition reste celle du code, au lieu de
## faire croire que le catalogue est vide.
func test_un_dossier_inexistant_ne_donne_rien() -> void:
	var avant := _dossiers_actuels()
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		"res://Resources/Classes/dossier_qui_n_existe_pas", ""
	)
	var fiche := _classe_d_essai()
	_verifier(fiche != null, "Un dossier absent laisse la définition du code en place")
	_rendre_les_dossiers(avant)


## ⭐⭐ LA PREUVE DU ROUGE : avec un dossier de jeu RÉEL MAIS VIDE, le disque n'a rien à donner et
## c'est le CODE qui fournit la définition — celle que l'arène utilisait sans le savoir.
##
## ⚠️⚠️ ET SURTOUT PAS DES DOSSIERS VIDES AU SENS « chaîne vide » : `definitions_personnage.gd:903`
## retombe alors sur `dossier_classes` (le catalogue du MOTEUR), le disque gagne quand même, et
## l'assertion est fausse — c'est l'erreur que cet essai a attrapée au premier passage (2/3).
func test_sans_dossier_le_code_gagne() -> void:
	_preparer_le_dossier_vide()
	var avant := _dossiers_actuels()
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_VIDE, DOSSIER_VIDE)
	var fiche := _classe_d_essai()
	_verifier(
		not _niveau_7_contient(fiche, "du_fichier"),
		"Sans rien sur le disque, la classe vient du CODE, pas du dossier d'essai"
	)
	_verifier(fiche.capacites.has(7), "…et la classe du code a bien un niveau 7")
	_rendre_les_dossiers(avant)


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
	classe.capacites = { 7: ["du_fichier"] }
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
