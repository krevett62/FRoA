extends Node

## ⭐⭐⭐⭐⭐ LES SOUS-CLASSES (6 janv. 2027) — la « semi-définition de classe » que l'auteur a demandée : un choix qui
## s'ajoute à la classe, sans jamais la remplacer.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI, ET RIEN D'AUTRE : le MÉCANISME. L'essai MONTE SES PROPRES voies dans son propre
## dossier (`user://test_tmp/sous_classes`), les accroche à une CLASSE DU CATALOGUE qu'il a trouvée par SA PROPRIÉTÉ, et
## n'attend RIEN des fiches de l'auteur — ni leurs noms, ni leurs capacités, ni leurs emplacements.
##
## Les cinq faces de la demande :
##   1. le catalogue se charge (et écarte ce qui n'est pas une voie, ou n'a pas d'identifiant) ;
##   2. les portes du choix : le système, le niveau d'accès, `proposable`, et le GARDE-FOU de la double déclaration ;
##   3. le choix s'ouvre à la naissance (niveau 1) et donne TOUT DE SUITE ce que la voie apporte ;
##   4. ⭐⭐ LES EMPLACEMENTS S'AJOUTENT — le cas que l'auteur a cité : une CLASSE SANS AUCUN emplacement qui en gagne
##      par sa voie (son « eldricht knight pour le fighter ») ;
##   5. sans voie, RIEN ne change — la promesse faite à tout le catalogue d'aujourd'hui.

var echecs: Array[String] = []

## Le dossier du laboratoire : MES voies, jamais celles de l'auteur.
const DOSSIER_ESSAI := "user://test_tmp/sous_classes"
const DOSSIER_DU_PROJET: String = DefinitionsPersonnage.DOSSIER_SOUS_CLASSES

const ID_LA_VOIE := "essai_la_voie"
const ID_SOUS_DOSSIER := "essai_voie_du_sous_dossier"
const ID_VOISINE := "essai_voie_du_voisin"
const ID_PLUS_TARD := "essai_voie_plus_tard"
const ID_RETIREE := "essai_voie_retiree"
const ID_PAR_PALIER := "essai_voie_par_palier"
## ⭐ CELLE QUI EMPRUNTE LA LISTE DE SORTS D'UNE CLASSE, sans nommer un seul sort (le cas du chevalier occultiste).
const ID_QUI_EMPRUNTE := "essai_voie_qui_emprunte"
## ⭐ CELLE QUI APPORTE LA RÈGLE DES EMPLACEMENTS BONUS DE LA CARACTÉRISTIQUE (3e édition).
const ID_BONUS := "essai_voie_des_emplacements_bonus"
## ⭐⭐⭐⭐⭐ CELLE QU'UN SORT DU CATALOGUE NOMME LUI-MÊME (7 janv. 2027) : elle n'écrit AUCUN sort et n'emprunte la liste
## d'aucune classe — les seuls sorts qu'elle peut recevoir sont ceux qui portent son identifiant dans leur champ
## `FicheCapacite.sous_classes`. C'est la troisième source de la liste d'une voie, et la seule qui vienne du catalogue.
const ID_NOMMEE_PAR_UN_SORT := "essai_voie_nommee_par_un_sort"
## ⚠️ TOUS les identifiants du laboratoire, dans l'ordre. ⭐⭐ ET SEULS CEUX DONT LE FICHIER A RÉELLEMENT ÉTÉ ÉCRIT
## (`_identifiants_ecrits`) sont ensuite listés par la classe : un laboratoire ne référence JAMAIS une voie qu'il n'a pas
## écrite, sinon la classe enverrait la fiche chercher une ressource absente — et le moteur, à juste titre, le dirait.
const LES_IDENTIFIANTS := [ID_LA_VOIE, ID_SOUS_DOSSIER, ID_VOISINE, ID_PLUS_TARD, ID_RETIREE, ID_PAR_PALIER, ID_QUI_EMPRUNTE, ID_BONUS, ID_NOMMEE_PAR_UN_SORT]
const ID_SANS_IDENTIFIANT := ""
## Le seul des fichiers du laboratoire que le catalogue ne doit PAS voir : ce n'est pas une voie du tout.
const FICHIER_ETRANGER := "essai_pas_une_voie"

## Les chiffres du LABORATOIRE (jamais ceux du catalogue) : ce que la voie donne, niveau par niveau.
const NIVEAU_DE_LA_VOIE_TARDIVE := 3
const EMPLACEMENTS_DE_LA_VOIE := "min(3, max(0, 1+niveau))"
const SORTS_DUS_DE_LA_VOIE := "1+niveau"

## Ce qui est trouvé une fois pour toutes : une classe que la création accepte, une AUTRE pour le garde-fou, et une
## classe SANS emplacements pour la face des emplacements (c'est là que le cas de l'auteur se joue).
var _classe: GameConstants.Classes = GameConstants.Classes.ALL
var _voisine: GameConstants.Classes = GameConstants.Classes.ALL
var _sans_emplacements: GameConstants.Classes = GameConstants.Classes.ALL
var _race: GameConstants.Races = GameConstants.Races.HUMAIN
var _stats: Dictionary = {}
var _capacite: String = ""
## Une SECONDE capacité, pour la face des paliers : l'une arrive au niveau 1, l'autre au niveau 3.
var _capacite_du_palier: String = ""
## ⭐⭐⭐ LES IDENTIFIANTS DES VOIES QUE LE LABORATOIRE A RÉELLEMENT ÉCRITES : c'est EUX, et eux seuls, que la classe va
## lister. Un laboratoire ne référence jamais un fichier qu'il n'a pas écrit.
var _identifiants_ecrits: Array[String] = []


## ==============================================================================
## OUTILS DE TEST (mêmes conventions que Tests/test_backgrounds.gd)
## ==============================================================================

## ⚠️⚠️ LE FICHIER D'OPTIONS EST REDIRIGÉ, comme dans toute suite qui CRÉE un personnage : la méthode et la puissance de
## création sont des réglages du JOUEUR (`Options`), et ils passent avant ce que la configuration annonce. On redirige
## aussi la partie et les régions — une création traverse les quêtes.
func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	DirAccess.make_dir_recursive_absolute("user://test_tmp")
	GameState.dossier_sauvegardes = "user://test_tmp/sauvegardes"
	GameState.slot_actuel = 8
	DirAccess.make_dir_recursive_absolute(GameState.dossier_sauvegardes)
	Options.chemin = "user://test_tmp/options_sous_classes.cfg"
	DefinitionsRegions.dossier_regions = "user://test_tmp/regions"
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	# ⚠️ LE DOSSIER DE L'ESSAI EST TOUJOURS RENDU : sinon les suites suivantes travailleraient sur un catalogue tronqué.
	_rendre_le_dossier_du_projet()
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


func _stats_neutres(valeur: int = 13) -> Dictionary:
	var stats := {}
	for cle in CreationPersonnage.get_stats_cles():
		stats[cle] = valeur
	return stats


## ⭐ LA PREMIÈRE COMBINAISON race × classe QUE L'ÉCRAN ACCEPTE, et une SECONDE classe pour le garde-fou : l'essai ne se
## fie donc à aucun nom de classe, et il ne tombe pas le jour où l'auteur change un prérequis.
func _trouver_les_classes() -> bool:
	_stats = _stats_neutres()
	_race = GameConstants.Races.HUMAIN
	for def_race in CreationPersonnage.get_races_jouables():
		for def_classe in CreationPersonnage.get_classes_jouables():
			var finales := CreationPersonnage.get_stats_finales(_stats, def_race.id, def_classe.id)
			if not CreationPersonnage.est_classe_ouverte(def_race.id, def_classe.id, finales):
				continue
			if _classe == GameConstants.Classes.ALL:
				_race = def_race.id
				_classe = def_classe.id
			elif def_classe.id != _classe and _voisine == GameConstants.Classes.ALL:
				_voisine = def_classe.id
	# LA CLASSE SANS EMPLACEMENTS : c'est elle qui porte le cas de l'auteur (une classe qui n'en a aucun, et dont la
	# voie en apporte). Trouvée par sa SEULE propriété, jamais par son nom.
	for def_classe in CreationPersonnage.get_classes_jouables():
		if not def_classe.a_des_emplacements():
			_sans_emplacements = def_classe.id
			break
	return _classe != GameConstants.Classes.ALL and _voisine != GameConstants.Classes.ALL


## Une capacité du CATALOGUE que ce témoin ne porte pas : prise par sa seule CATÉGORIE (les dons), jamais par son
## identifiant — le jour où l'auteur renomme un don, cette suite suit.
func _la_possede(perso: FicheEntite, identifiant: String) -> bool:
	for capacite in perso.get_toutes_capacites():
		if capacite != null and capacite.get_identifiant() == identifiant:
			return true
	return false


func _une_capacite_absente(perso: FicheEntite, exclure: Array = []) -> String:
	# ⚠️ LES DONS D'ABORD (c'est ce qu'une voie donne le plus souvent), puis TOUT LE CATALOGUE : un identifiant de
	# capacité se résout par sa catégorie, donc n'importe quelle entrée réelle fait l'affaire — et l'essai ne veut
	# dépendre d'aucune catégorie en particulier.
	var candidats := CatalogueCapacites.get_par_categorie("Don", GameState.systeme_de_regles)
	var trouvée := _premiere_absente(candidats, perso, exclure)
	if not trouvée.is_empty():
		return trouvée
	return _premiere_absente(CatalogueCapacites.get_toutes(), perso, exclure)


func _premiere_absente(candidats: Array, perso: FicheEntite, exclure: Array) -> String:
	for capacite in candidats:
		if capacite == null:
			continue
		var identifiant: String = capacite.get_identifiant()
		if exclure.has(identifiant):
			continue
		if not _la_possede(perso, identifiant):
			return identifiant
	return ""


## ==============================================================================
## LE LABORATOIRE
## ==============================================================================

func _vider_le_dossier(dossier: String) -> void:
	for chemin in GameConstants.fichiers_de(dossier):
		DirAccess.remove_absolute(chemin)


## ⭐⭐⭐ LE CŒUR DU LABORATOIRE : des voies à MOI, accrochées à une classe RÉELLE (celle que la création accepte), et le
## catalogue pointé dessus. ⚠️ La classe les LISTE parce que c'est la règle du chantier : la classe propose, la voie
## déclare son parent — et les deux doivent concorder (voir la face du garde-fou).
func _preparer_le_laboratoire() -> bool:
	if not _trouver_les_classes():
		return false
	var témoin: Variant = CreationPersonnage.creer("Témoin", _classe, _race, _stats, 0)
	if not témoin.succes:
		return false
	_capacite = _une_capacite_absente(témoin.personnage)
	_capacite_du_palier = _une_capacite_absente(témoin.personnage, [_capacite])

	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	_vider_le_dossier(DOSSIER_ESSAI)
	_identifiants_ecrits = []
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI + "/sous_dossier")

	# 1. LA VOIE TÉMOIN : tout ce qu'une voie peut porter — une capacité, des dons, des sorts, des EMPLACEMENTS et une
	#    caractéristique d'incantation (le cas d'une classe qui n'en avait aucune).
	_ecrire_voie(DOSSIER_ESSAI + "/essai_la_voie.tres", {
		"id": ID_LA_VOIE,
		"nom": "Voie du laboratoire",
		"description": "Montée par l'essai, pour éprouver le mécanisme.",
		"classe_parente": _classe,
		"niveau": 1,
		"capacites": { 1: [_capacite] } if not _capacite.is_empty() else {},
		"emplacements": [EMPLACEMENTS_DE_LA_VOIE],
		"caracteristique_incantation": GameConstants.Abilities.INTELLIGENCE,
		"choix_sorts": { "tous_les": SORTS_DUS_DE_LA_VOIE },
	})
	# 2. UN SOUS-DOSSIER : la lecture est récursive, comme tout le catalogue.
	_ecrire_voie(DOSSIER_ESSAI + "/sous_dossier/essai_voie_du_sous_dossier.tres", {
		"id": ID_SOUS_DOSSIER,
		"nom": "Voie du sous-dossier",
		"classe_parente": _classe,
	})
	# 3. LA VOISINE : elle déclare une AUTRE classe parente. ⚠️ C'est LE GARDE-FOU de la double déclaration — la classe
	#    qui la listerait l'écarte et le dit.
	_ecrire_voie(DOSSIER_ESSAI + "/essai_voie_du_voisin.tres", {
		"id": ID_VOISINE,
		"nom": "Voie du voisin",
		"classe_parente": _voisine,
	})
	# 4. CELLE QUI S'OUVRE PLUS TARD.
	_ecrire_voie(DOSSIER_ESSAI + "/essai_voie_plus_tard.tres", {
		"id": ID_PLUS_TARD,
		"nom": "Voie plus tardive",
		"classe_parente": _classe,
		"niveau": NIVEAU_DE_LA_VOIE_TARDIVE,
	})
	# 5. CELLE QUE LE DRAPEAU RETIRE DU CHOIX.
	_ecrire_voie(DOSSIER_ESSAI + "/essai_voie_retiree.tres", {
		"id": ID_RETIREE,
		"nom": "Voie retirée du choix",
		"classe_parente": _classe,
		"proposable": false,
	})
	# 6. UN FICHIER ÉTRANGER, déposé dans le dossier des voies : il doit être IGNORÉ.
	var étrangère := DefinitionBackground.new()
	étrangère.id = "pas_une_voie"
	if ResourceSaver.save(étrangère, DOSSIER_ESSAI + "/%s.tres" % FICHIER_ETRANGER) != OK:
		push_error("ECHEC : le fichier étranger du laboratoire ne s'écrit pas")
	# 7. UNE VOIE SANS IDENTIFIANT : introuvable par une fiche, donc ignorée.
	_ecrire_voie(DOSSIER_ESSAI + "/essai_sans_identifiant.tres", { "id": ID_SANS_IDENTIFIANT })
	# 8. CELLE QUI DONNE PAR PALIER : une capacité au niveau 1, une autre au niveau 3 — c'est la face de la montée.
	if not _capacite.is_empty() and not _capacite_du_palier.is_empty():
		_ecrire_voie(DOSSIER_ESSAI + "/essai_voie_par_palier.tres", {
			"id": ID_PAR_PALIER,
			"nom": "Voie par palier",
			"classe_parente": _classe,
			"capacites": { 1: [_capacite], 3: [_capacite_du_palier] },
		})
	# 9. ⭐ CELLE QUI EMPRUNTE LA LISTE DE SORTS D'UNE CLASSE (6 janv. 2027) : elle ne nomme aucun sort, elle dit de
	#    QUELLE CLASSE elle tient la sienne — le cas du chevalier occultiste, qui puise chez le magicien. Il lui faut
	#    des emplacements (ses sorts s'apprennent « avec les emplacements de leur niveau ») et une caractéristique.
	_ecrire_voie(DOSSIER_ESSAI + "/essai_voie_qui_emprunte.tres", {
		"id": ID_QUI_EMPRUNTE,
		"nom": "Voie qui emprunte",
		"classe_parente": _classe,
		"classe_de_sorts": GameConstants.Classes.MAGE,
		"choix_sorts": { "tous_les": 1 },
		"emplacements": [EMPLACEMENTS_DE_LA_VOIE],
		"caracteristique_incantation": GameConstants.Abilities.INTELLIGENCE,
	})
	# 10. ⭐ CELLE QUI APPORTE LA FORMULE DES EMPLACEMENTS BONUS (6 puis 7 janv. 2027) : une voie ouvre la magie, donc
	#     elle peut aussi apporter la règle de la 3e édition — et la fiche la lit sur la voie quand la classe se tait.
	#     ⚠️ C'est une FORMULE depuis le 7 janvier (l'auteur l'a demandé : « j'aimerais pouvoir personnaliser la
	#     formule ») : une chaîne vide vaut « je ne l'apporte pas », et une chaîne écrite est lue telle quelle.
	_ecrire_voie(DOSSIER_ESSAI + "/essai_voie_des_emplacements_bonus.tres", {
		"id": ID_BONUS,
		"nom": "Voie des emplacements bonus",
		"classe_parente": _classe,
		"emplacements": [EMPLACEMENTS_DE_LA_VOIE],
		"caracteristique_incantation": GameConstants.Abilities.INTELLIGENCE,
		"formule_des_emplacements_bonus": "max(0, (4 + mod_incantation - niveau_slot) / 4)",
	})
	# 11. ⭐⭐⭐⭐⭐ CELLE QU'UN SORT NOMME LUI-MÊME (7 janv. 2027) : elle n'écrit AUCUN sort et n'emprunte la liste d'aucune
	#     classe — les seuls sorts qu'elle peut recevoir sont ceux du catalogue qui portent son identifiant dans leur
	#     champ `sous_classes` (les sous-classes et domaines du compendium 5e, que l'auteur vient de faire ajouter).
	_ecrire_voie(DOSSIER_ESSAI + "/essai_voie_nommee_par_un_sort.tres", {
		"id": ID_NOMMEE_PAR_UN_SORT,
		"nom": "Voie nommée par un sort",
		"classe_parente": _classe,
	})

	# ⭐ LA CLASSE LES LISTE (c'est elle qui propose), et le catalogue est pointé sur le laboratoire.
	# ⚠️⚠️ L'ORDRE COMPTE : `recharger()` RELIT la classe depuis son fichier, donc tout réglage posé sur la copie du
	# catalogue AVANT lui est perdu — la liste doit être écrite APRÈS. (C'est ce que ce laboratoire a appris à ses
	# dépens : la première version posait la liste avant, et la classe se retrouvait sans aucune voie.)
	DefinitionsPersonnage.dossier_sous_classes = DOSSIER_ESSAI
	DefinitionsPersonnage.recharger()
	var def_classe := DefinitionsPersonnage.get_classe(_classe)
	if def_classe == null:
		push_error("ECHEC : la classe du laboratoire n'est pas au catalogue après rechargement")
		return false
	def_classe.sous_classes = _les_identifiants_du_laboratoire()
	return true


## ⚠️⚠️ POSER LA LISTE DE LA CLASSE EST TOUJOURS LA DERNIÈRE CHOSE : `recharger()` relit la classe depuis son fichier et
## efface donc tout réglage posé avant lui. Deux faces de cette suite l'ont appris à leurs dépens.
func _les_identifiants_du_laboratoire() -> Array[String]:
	return _identifiants_ecrits


## Accroche à la classe EXACTEMENT les voies demandées (les autres restent au catalogue, mais hors de sa liste).
func _accrocher_les_voies(identifiants: Array) -> bool:
	var def_classe := DefinitionsPersonnage.get_classe(_classe)
	if def_classe == null:
		return false
	var liste: Array[String] = []
	for identifiant in identifiants:
		liste.append(str(identifiant))
	def_classe.sous_classes = liste
	return true


func _ecrire_voie(chemin: String, champs: Dictionary) -> void:
	var def_voie := DefinitionSousClasse.new()
	def_voie.id = str(champs.get("id", ""))
	def_voie.nom = str(champs.get("nom", ""))
	def_voie.description = str(champs.get("description", ""))
	def_voie.systeme = champs.get("systeme", GameState.systeme_de_regles)
	def_voie.proposable = bool(champs.get("proposable", true))
	def_voie.classe_parente = champs.get("classe_parente", GameConstants.Classes.ALL)
	def_voie.niveau = int(champs.get("niveau", 1))
	def_voie.capacites.assign(champs.get("capacites", {}))
	def_voie.choix_dons.assign(champs.get("choix_dons", {}))
	def_voie.dons_disponibles.assign(champs.get("dons_disponibles", []))
	def_voie.choix_sorts.assign(champs.get("choix_sorts", {}))
	def_voie.sorts_disponibles.assign(champs.get("sorts_disponibles", []))
	def_voie.connait_toute_sa_liste = bool(champs.get("connait_toute_sa_liste", false))
	def_voie.emplacements.assign(champs.get("emplacements", []))
	def_voie.caracteristique_incantation = champs.get(
		"caracteristique_incantation", GameConstants.Abilities.NONE
	)
	def_voie.scaling_dd = str(champs.get("scaling_dd", ""))
	# ⭐ LES TROIS CHAMPS DU 6-7 JANVIER 2027 QUE CETTE SUITE ÉPROUVE (la liste empruntée à une classe, et la FORMULE
	# des emplacements bonus de la 3e) : le laboratoire les écrit comme les autres. ⚠️ La formule est une chaîne, et la
	# chaîne vide est son défaut — c'est elle qui veut dire « cette voie n'apporte pas la règle ».
	def_voie.classe_de_sorts = champs.get("classe_de_sorts", GameConstants.Classes.ALL)
	def_voie.formule_des_emplacements_bonus = str(champs.get("formule_des_emplacements_bonus", ""))
	if ResourceSaver.save(def_voie, chemin) != OK:
		push_error("ECHEC : la voie du laboratoire ne s'écrit pas (%s)" % chemin)
		return
	# ⭐ Une voie ÉCRITE est une voie que la classe pourra lister (voir _les_identifiants_du_laboratoire).
	if not def_voie.id.strip_edges().is_empty() and not _identifiants_ecrits.has(def_voie.id):
		_identifiants_ecrits.append(def_voie.id)


## Rend le dossier du projet au catalogue et relit : le laboratoire s'arrête ici.
func _rendre_le_dossier_du_projet() -> void:
	if DefinitionsPersonnage.dossier_sous_classes == DOSSIER_DU_PROJET:
		return
	DefinitionsPersonnage.dossier_sous_classes = DOSSIER_DU_PROJET
	DefinitionsPersonnage.recharger()


func _laboratoire_ou_echec(nom_test: String) -> bool:
	if _preparer_le_laboratoire():
		return true
	_verifier(false, "Le laboratoire n'a pas pu monter ses voies : le catalogue ne donne pas deux classes créables")
	_fin(nom_test)
	return false


## Le premier choix de voie en attente, ou -1 : c'est ce que l'écran de la fiche cherche pour se remplir.
func _index_du_choix_de_voie(perso: FicheEntite) -> int:
	for i in range(perso.choix_en_attente.size()):
		var choix: Dictionary = perso.choix_en_attente[i]
		if str(choix.get("type", "")) == "sous_classe":
			return i
	return -1


func _index_du_choix_de_sorts(perso: FicheEntite) -> int:
	for i in range(perso.choix_en_attente.size()):
		var choix: Dictionary = perso.choix_en_attente[i]
		if str(choix.get("type", "")) == "sort":
			return i
	return -1


## ==============================================================================
## 1. LE CATALOGUE
## ==============================================================================

func test_le_catalogue_se_charge() -> void:
	_debut("le catalogue des sous-classes se charge")
	if not _laboratoire_ou_echec("le catalogue des sous-classes se charge"):
		return

	var la_voie := DefinitionsPersonnage.get_sous_classe(ID_LA_VOIE)
	_verifier(la_voie != null, "La voie témoin est au catalogue")
	if la_voie != null:
		_egal(la_voie.classe_parente, _classe, "…et elle déclare sa classe parente")
		_egal(la_voie.niveau, 1, "…et son niveau d'accès")
		_egal(la_voie.get_emplacements(4)[0], 3, "Ses emplacements se lisent au niveau demandé (1 + 4 = 5, plafonné à 3)")
		_egal(la_voie.get_sorts_dus(2), 3, "Ses sorts dus suivent la formule (1 + 2)")
	_verifier(
		DefinitionsPersonnage.get_sous_classe(ID_SOUS_DOSSIER) != null,
		"Une voie rangée dans un sous-dossier est trouvée (la lecture est récursive)"
	)
	var noms := []
	var sans_identifiant := 0
	for def_voie in DefinitionsPersonnage.get_toutes_sous_classes():
		noms.append(def_voie.nom)
		if def_voie.id.strip_edges().is_empty():
			sans_identifiant += 1
	_verifier(not noms.has("Pas une voie"), "Le fichier étranger n'est pas entré au catalogue")
	_egal(sans_identifiant, 0, "Aucune voie sans identifiant n'est entrée au catalogue")
	# ⚠️ Le compte est celui du LABORATOIRE (il vient d'écrire ces fichiers), jamais une supposition sur le catalogue.
	var attendues := 0
	for def_voie in DefinitionsPersonnage.get_toutes_sous_classes():
		if _identifiants_ecrits.has(def_voie.id):
			attendues += 1
	_egal(
		attendues, _identifiants_ecrits.size(),
		"Toutes les voies écrites par le laboratoire sont entrées, et RIEN d'autre"
	)

	_fin("le catalogue des sous-classes se charge")


## ==============================================================================
## 2. LES PORTES DU CHOIX
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE GARDE-FOU DE LA DOUBLE DÉCLARATION, ET LE NIVEAU : la classe liste, la voie déclare — et quand les deux se
## contredisent, c'est la VOIE qui gagne (elle est écartée, et le moteur le dit). Le niveau, lui, décide QUAND le choix
## s'ouvre : une voie qui se prend au niveau 3 n'apparaît pas dans celui du niveau 1.
func test_les_portes_du_choix() -> void:
	_debut("les portes du choix d'une voie")
	if not _laboratoire_ou_echec("les portes du choix d'une voie"):
		return

	var ouvertes := []
	for def_voie in DefinitionsPersonnage.get_sous_classes_de_classe(_classe, GameState.systeme_de_regles):
		ouvertes.append(def_voie.id)
	_verifier(ouvertes.has(ID_LA_VOIE), "La voie de cette classe est là")
	_verifier(not ouvertes.has(ID_VOISINE), "…et celle qui déclare une AUTRE classe parente est écartée")
	_verifier(ouvertes.has(ID_PLUS_TARD), "Celle qui s'ouvre au niveau 3 est LÀ : c'est le niveau qui retarde le choix")
	_verifier(ouvertes.has(ID_RETIREE), "Celle que le drapeau retire est là : c'est l'ÉCRAN qui ne la propose pas")

	# ⭐ LA LISTE QUE L'ÉCRAN PROPOSE, à la naissance (niveau 1).
	var témoin: Variant = CreationPersonnage.creer("Témoin", _classe, _race, _stats, 0)
	_verifier(témoin.succes, "Le témoin se crée (%s)" % témoin.message)
	if not témoin.succes:
		_fin("les portes du choix d'une voie")
		return
	var perso: FicheEntite = témoin.personnage
	var index := _index_du_choix_de_voie(perso)
	_verifier(index >= 0, "Un choix de voie attend dès la création (sa voie s'ouvre au niveau 1)")
	var proposables := []
	if index >= 0:
		for def_voie in perso.get_candidats_sous_classes(index):
			proposables.append(def_voie.id)
	_verifier(proposables.has(ID_LA_VOIE), "…et l'écran propose la voie de la classe")
	_verifier(not proposables.has(ID_PLUS_TARD), "…pas celle qui s'ouvre plus tard")
	_verifier(not proposables.has(ID_RETIREE), "…ni celle que le drapeau a retirée du choix")
	_verifier(not proposables.has(ID_VOISINE), "…ni celle qui appartient à une autre classe")

	_fin("les portes du choix d'une voie")


## ==============================================================================
## 3. LE CHOIX, ET CE QU'IL DONNE TOUT DE SUITE
## ==============================================================================

func test_le_choix_de_la_voie_donne_tout_de_suite() -> void:
	_debut("choisir sa voie donne tout de suite ce qu'elle apporte")
	if not _laboratoire_ou_echec("choisir sa voie donne tout de suite ce qu'elle apporte"):
		return
	var résultat: Variant = CreationPersonnage.creer("Élu", _classe, _race, _stats, 0)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		_fin("choisir sa voie donne tout de suite ce qu'elle apporte")
		return
	var perso: FicheEntite = résultat.personnage
	# ⚠️⚠️ UN SECOND PERSONNAGE, IDENTIQUE ET SANS VOIE : c'est le TÉMOIN de la face. Le dû de sorts d'une voie se
	# mesure par ÉCART, jamais dans l'absolu — la classe du catalogue a le sien, et un grimoiré déjà rempli (une classe
	# qui connaît toute sa liste) absorbe la demande de la voie. L'écart, lui, vaut EXACTEMENT le dû de la voie, que la
	# classe connaisse sa liste ou non.
	var témoin: Variant = CreationPersonnage.creer("Témoin", _classe, _race, _stats, 0)
	if not témoin.succes:
		_fin("choisir sa voie donne tout de suite ce qu'elle apporte")
		return
	var dû_du_témoin: int = témoin.personnage.get_sorts_dus(1)

	var index := _index_du_choix_de_voie(perso)
	_verifier(index >= 0, "Le choix de voie attend")
	if index < 0:
		_fin("choisir sa voie donne tout de suite ce qu'elle apporte")
		return

	_verifier(not perso.a_une_sous_classe(), "Tant qu'il n'a pas tranché, il n'a aucune voie")
	_verifier(
		perso.choisir_sous_classe(index, ID_LA_VOIE),
		"Le choix de la voie passe par le moteur"
	)
	_egal(perso.sous_classe, ID_LA_VOIE, "…et la fiche la garde (c'est une donnée sauvegardée)")
	_verifier(perso.a_une_sous_classe(), "…donc elle en a une, désormais")
	_egal(_index_du_choix_de_voie(perso), -1, "…et le choix a disparu de la liste")
	if not _capacite.is_empty():
		_verifier(_la_possede(perso, _capacite), "Sa capacité est arrivée sur la fiche")

	# ⭐⭐⭐⭐ CE QU'ELLE EXIGE EN PLUS SE COMPTE AVEC CE QUE LA CLASSE EXIGE (6 janv. 2027) : le grimoire d'un personnage
	# est UN SEUL livre, donc le dû de sa voie s'AJOUTE à celui de sa classe — et l'écart avec le témoin identique vaut
	# exactement le dû de la voie à ce niveau. C'est la même mécanique que les dons, et c'est le MÉCANISME qu'on éprouve
	# ici, pas un chiffre du catalogue.
	var def_voie := DefinitionsPersonnage.get_sous_classe(ID_LA_VOIE)
	_egal(
		perso.get_sorts_dus(1) - dû_du_témoin, def_voie.get_sorts_dus(1),
		"Le dû de sorts de la voie s'ajoute à celui de la classe (mesuré par écart)"
	)
	# ⭐⭐⭐⭐⭐ ET ELLE OUVRE SA PORTE QUAND IL RESTE QUELQUE CHOSE À CHOISIR : c'est la règle de la fiche qui décide
	# (`get_nb_sorts_a_choisir`), et quand elle dit « il en manque », un choix doit attendre une réponse — c'est ce que
	# l'écran regarde pour se remplir. Rien n'est affirmé quand la règle dit qu'il n'en manque aucun (une classe au
	# grimoire déjà bien plus rempli que le dû de sa voie, par exemple).
	if perso.get_nb_sorts_a_choisir(1) > 0:
		_verifier(
			_index_du_choix_de_sorts(perso) >= 0,
			"Les sorts que la voie réclame en plus attendent une réponse"
		)

	# ⭐⭐⭐⭐⭐ ET ELLE EST REPLAYABLE SANS DOUBLER : c'est ce qui permet de la rappeler après coup (une fiche rechargée,
	# une montée de niveau). Une capacité, un sort, un emplacement : rien ne se compte deux fois.
	var capacites_avant := perso.get_toutes_capacites().size()
	perso.appliquer_sous_classe()
	_egal(
		perso.get_toutes_capacites().size(), capacites_avant,
		"Rejouer l'application de la voie ne double aucune capacité"
	)

	_fin("choisir sa voie donne tout de suite ce qu'elle apporte")


## ==============================================================================
## 4. ⭐⭐ LES EMPLACEMENTS S'AJOUTENT (le cas que l'auteur a cité)
## ==============================================================================
## ⭐⭐⭐⭐⭐ ET ELLE EST AUSSI LANCEUSE, LUI (7 janv. 2027) : la même face mesure ce que l'auteur a demandé —
## `est_lanceur()` et le résumé de la classe tiennent compte de la VOIE, alors que la définition, seule, ne peut pas.
## ⚠️ La promesse inverse est mesurée juste en dessous, dans la face « sans voie, rien ne change » : sans voie, la
## fiche répond exactement comme sa classe.

## ⭐⭐⭐⭐⭐ « une sous-classe qui ouvrirait de la magie à une classe qui n'en a pas au départ (eldricht knight pour le
## fighter) » — ses mots. ⚠️⚠️ C'EST LA FACE QUI PORTE TOUT LE CHANTIER DES EMPLACEMENTS : la classe n'en donne AUCUN
## (mesuré sur sa propre définition), la voie en donne, et la fiche doit avoir LES DEUX SOMMÉS — sans qu'une seule ligne
## de la classe ne change.
func test_les_emplacements_de_la_voie_s_ajoutent() -> void:
	_debut("les emplacements de la voie s'ajoutent à ceux de la classe")
	if not _laboratoire_ou_echec("les emplacements de la voie s'ajoutent à ceux de la classe"):
		return
	if _sans_emplacements == GameConstants.Classes.ALL:
		print("(aucune classe sans emplacements dans le catalogue — la face du cas de l'auteur est ignorée)")
		_fin("les emplacements de la voie s'ajoutent à ceux de la classe")
		return

	# La voie est accrochée à la CLASSE SANS EMPLACEMENTS pour cette face : c'est là que le cas se joue.
	var def_voie := DefinitionsPersonnage.get_sous_classe(ID_LA_VOIE)
	def_voie.classe_parente = _sans_emplacements
	DefinitionsPersonnage.dossier_sous_classes = DOSSIER_ESSAI
	var def_classe := DefinitionsPersonnage.get_classe(_sans_emplacements)
	var listes_avant: Array[String] = def_classe.sous_classes
	def_classe.sous_classes = [ID_LA_VOIE]
	DefinitionsPersonnage.recharger()
	# ⚠️ `recharger` relit le dossier : la voie rechargée est celle du DISQUE (parent = la classe de laboratoire). On
	# repose donc l'accroche sur la copie du catalogue, comme n'importe quel réglage de laboratoire.
	DefinitionsPersonnage.get_sous_classe(ID_LA_VOIE).classe_parente = _sans_emplacements
	DefinitionsPersonnage.get_classe(_sans_emplacements).sous_classes = [ID_LA_VOIE]

	var résultat: Variant = CreationPersonnage.creer("Chevalier", _sans_emplacements, _race, _stats, 0)
	_verifier(résultat.succes, "Un personnage de la classe sans emplacements se crée (%s)" % résultat.message)
	if not résultat.succes:
		def_classe.sous_classes = listes_avant
		_fin("les emplacements de la voie s'ajoutent à ceux de la classe")
		return
	var perso: FicheEntite = résultat.personnage

	# 1. LA CLASSE SEULE N'EN DONNE AUCUN — c'est la prémisse de la face, et on la mesure.
	var de_la_classe := perso.get_definition_classe().get_emplacements(1)
	_egal(de_la_classe[0], 0, "La classe n'a aucun emplacement au niveau 1 (c'est le cas de l'auteur)")
	_egal(perso.get_slots_max(1), 0, "…et le personnage n'en a aucun avant de choisir sa voie")

	# 2. LA VOIE EN APPORTE : le personnage en a, tout de suite.
	var index := _index_du_choix_de_voie(perso)
	_verifier(index >= 0, "Le choix de voie attend")
	if index >= 0:
		perso.choisir_sous_classe(index, ID_LA_VOIE)
	var de_la_voie := DefinitionsPersonnage.get_sous_classe(ID_LA_VOIE).get_emplacements(1)
	_verifier(de_la_voie[0] > 0, "La voie, elle, en donne : %d" % de_la_voie[0])
	_egal(
		perso.get_slots_max(1), de_la_voie[0],
		"…et le personnage les a (la classe n'en donnait aucun, donc la somme vaut ceux de la voie)"
	)
	_egal(
		perso.get_emplacements_du_niveau(1)[0], de_la_classe[0] + de_la_voie[0],
		"La ligne du niveau est bien la SOMME des deux"
	)
	_verifier(perso.a_des_emplacements_de_sorts(), "…et la fiche se sait lanceuse de sorts, désormais")
	# ⭐⭐⭐⭐⭐ ET ELLE SE SAIT LANCEUSE TOUT COURT (7 janv. 2027, réponse de l'auteur : « pour est_lanceur() oui il doit
	# prendre la sous-classe en compte si elle procure des emplacements »). ⚠️⚠️ LA CLASSE, ELLE, N'A PAS CHANGÉ D'AVIS :
	# c'est ce qui rend la face utile — les deux questions sont différentes, et c'est la FICHE qui a les deux sources.
	var classe_lanceuse: bool = perso.get_definition_classe().est_lanceur()
	_verifier(perso.est_lanceur(), "Le PERSONNAGE est un lanceur, même quand sa classe ne l'est pas")
	_egal(
		perso.est_lanceur_par_sa_voie(), not classe_lanceuse,
		"…et sa magie vient de sa VOIE exactement quand sa classe n'en a aucune"
	)
	var resume_en_jeu := perso.get_definition_classe().get_resume(perso.est_lanceur_par_sa_voie())
	_verifier(resume_en_jeu.contains("magie"), "Son résumé parle de magie : « %s »" % resume_en_jeu)
	if not classe_lanceuse:
		_verifier(
			not resume_en_jeu.contains("pas de magie"),
			"…et il ne dit plus « pas de magie » à quelqu'un qui en a : « %s »" % resume_en_jeu
		)
	# ⚠️ ET LE DÉFAUT DE L'ARGUMENT EST CELUI DU CATALOGUE : la classe seule ne bouge pas d'un caractère.
	_egal(
		perso.get_definition_classe().get_resume(), perso.get_definition_classe().get_resume(false),
		"Le résumé de la CLASSE SEULE est celui d'avant (le défaut de `par_sa_voie`)"
	)
	_egal(
		int(perso.get_caracteristique_incantation()), int(GameConstants.Abilities.INTELLIGENCE),
		"Sa caractéristique d'incantation vient de la voie (la classe n'en avait aucune)"
	)

	# 3. ET LA MONTÉE DE NIVEAU LES FAIT GRANDIR : les emplacements suivent la formule de la voie.
	var avant := perso.get_slots_max(1)
	while perso.level < 5:
		perso.augmenter_niveau()
	_verifier(
		perso.get_slots_max(1) >= avant,
		"À la montée, ses emplacements ne régressent pas (%d → %d)" % [avant, perso.get_slots_max(1)]
	)
	_egal(
		perso.get_slots_max(1), DefinitionsPersonnage.get_sous_classe(ID_LA_VOIE).get_emplacements(perso.level)[0],
		"…et ils suivent ceux de la voie au niveau atteint"
	)

	def_classe.sous_classes = listes_avant
	_fin("les emplacements de la voie s'ajoutent à ceux de la classe")


## ==============================================================================
## 5. SANS VOIE, RIEN NE CHANGE
## ==============================================================================

## ⚠️⚠️ LA PROMESSE FAITE À TOUT LE CATALOGUE D'AUJOURD'HUI : un personnage qui n'a pas de voie (et une classe qui n'en
## ouvre aucune) se comporte EXACTEMENT comme avant le chantier. C'est la même face que celle du background, et elle vaut
## pour les quatre portes : emplacements, sorts dus, dons, capacités.
func test_sans_voie_rien_ne_change() -> void:
	_debut("sans voie, rien ne change")
	if not _laboratoire_ou_echec("sans voie, rien ne change"):
		return

	# Une classe qui n'ouvre RIEN : on lui retire sa liste de voies (celle que le laboratoire venait d'écrire).
	var def_classe := DefinitionsPersonnage.get_classe(_classe)
	var listes_avant: Array[String] = def_classe.sous_classes
	def_classe.sous_classes = []
	var résultat: Variant = CreationPersonnage.creer("Nu", _classe, _race, _stats, 0)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		def_classe.sous_classes = listes_avant
		_fin("sans voie, rien ne change")
		return
	var perso: FicheEntite = résultat.personnage

	_egal(perso.sous_classe, "", "Aucune voie n'est choisie")
	_verifier(not perso.a_une_sous_classe(), "…et la fiche le sait")
	_egal(_index_du_choix_de_voie(perso), -1, "Aucun choix de voie ne s'ouvre : la classe n'en ouvre aucune")
	# ⭐⭐⭐⭐⭐ LANCEUR OU PAS, SANS VOIE, C'EST LA CLASSE QUI RÉPOND (7 janv. 2027) : la fiche ne peut pas inventer une
	# magie que personne ne lui donne — c'est la moitié de la règle de l'auteur, et celle qui protège tout le catalogue.
	_egal(perso.est_lanceur(), def_classe.est_lanceur(), "Sans voie, la fiche est lanceuse exactement comme sa classe")
	_verifier(not perso.est_lanceur_par_sa_voie(), "…et jamais « par sa voie » quand il n'en a pas")
	# ⚠️⚠️ LES QUATRE PORTES PARLENT DE LA CLASSE SEULE : c'est la mesure qui compte, pas une impression.
	_egal(
		perso.get_emplacements_du_niveau(1), def_classe.get_emplacements(1),
		"Les emplacements sont EXACTEMENT ceux de la classe"
	)
	_egal(perso.get_sorts_dus(3), def_classe.get_sorts_dus(3), "Le dû de sorts est celui de la classe")
	_egal(perso.get_nb_choix_dons(4), def_classe.get_nb_choix_dons(4), "Les dons sont ceux de la classe")
	_egal(
		perso.get_pool_de_sorts().size(), def_classe.sorts_disponibles.size(),
		"Le pool de sorts est celui de la classe"
	)
	_egal(perso.appliquer_sous_classe().size(), 0, "Appliquer une voie qu'il n'a pas ne dit rien du tout")

	def_classe.sous_classes = listes_avant
	_fin("sans voie, rien ne change")


## ==============================================================================
## 6. LES CAPACITÉS DE LA VOIE ARRIVENT PAR PALIER
## ==============================================================================

## ⭐⭐⭐⭐⭐ UNE VOIE DONNE SES CAPACITÉS COMME UNE CLASSE (6 janv. 2027) : `capacites` est indexé par NIVEAU, et une
## montée de plusieurs niveaux les franchit TOUTES — y compris celles de la voie. C'est la même correction que celle du
## 15 déc. 2026 sur les capacités de classe (« Kyra ne semble pas gagner gires au 13 »), et la fiche la satisfait en
## réunissant les DEUX listes avant d'apprendre.
func test_les_capacites_de_la_voie_arrivent_par_palier() -> void:
	_debut("les capacités d'une voie arrivent par palier")
	if not _laboratoire_ou_echec("les capacités d'une voie arrivent par palier"):
		return
	if _capacite.is_empty() or _capacite_du_palier.is_empty():
		print("(le catalogue ne donne pas deux dons libres — la face des paliers est ignorée)")
		_fin("les capacités d'une voie arrivent par palier")
		return
	_accrocher_les_voies([ID_PAR_PALIER])

	var résultat: Variant = CreationPersonnage.creer("Palier", _classe, _race, _stats, 0)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		_fin("les capacités d'une voie arrivent par palier")
		return
	var perso: FicheEntite = résultat.personnage
	var index := _index_du_choix_de_voie(perso)
	_verifier(index >= 0, "Le choix de voie attend")
	if index >= 0:
		perso.choisir_sous_classe(index, ID_PAR_PALIER)

	# Le palier du niveau 1 est là, celui du niveau 3 pas encore.
	_verifier(_la_possede(perso, _capacite), "La capacité du niveau 1 est arrivée avec la voie")
	_verifier(
		not _la_possede(perso, _capacite_du_palier),
		"…et celle du niveau 3 attend son heure"
	)

	# ⭐ LA MONTÉE DE NIVEAU LES FAIT ARRIVER, palier par palier : ici, un saut direct de 1 à 3 doit les franchir TOUS.
	while perso.level < NIVEAU_DE_LA_VOIE_TARDIVE:
		perso.augmenter_niveau()
	_egal(perso.level, NIVEAU_DE_LA_VOIE_TARDIVE, "Le personnage est monté au niveau du palier")
	_verifier(
		_la_possede(perso, _capacite_du_palier),
		"La capacité du palier de la voie est arrivée à la montée"
	)

	_fin("les capacités d'une voie arrivent par palier")


## ==============================================================================
## 7. LE NIVEAU D'ACCÈS DÉCIDE DU MOMENT
## ==============================================================================

## ⭐⭐⭐⭐⭐ « À LA CRÉATION OU PLUS TARD ? » — la question de l'auteur, et sa réponse est un champ : `niveau`. Une voie qui
## se déclare au niveau 3 n'apparaît pas dans le choix du niveau 1, puis se propose à la troisième montée. C'est le
## MÉCANISME, dans les deux sens — et il n'ajoute aucune règle à l'écran : c'est la fiche qui filtre.
func test_une_voie_tardive_s_ouvre_au_niveau_prevu() -> void:
	_debut("une voie tardive s'ouvre au niveau qu'elle déclare")
	if not _laboratoire_ou_echec("une voie tardive s'ouvre au niveau qu'elle déclare"):
		return
	_accrocher_les_voies([ID_PLUS_TARD])

	var résultat: Variant = CreationPersonnage.creer("Tardif", _classe, _race, _stats, 0)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		_fin("une voie tardive s'ouvre au niveau qu'elle déclare")
		return
	var perso: FicheEntite = résultat.personnage
	_egal(
		_index_du_choix_de_voie(perso), -1,
		"Aucun choix de voie à la naissance : celle-ci se prend au niveau %d" % NIVEAU_DE_LA_VOIE_TARDIVE
	)

	while perso.level < NIVEAU_DE_LA_VOIE_TARDIVE:
		perso.augmenter_niveau()
	var index := _index_du_choix_de_voie(perso)
	_verifier(
		index >= 0,
		"À la montée du niveau %d, son choix s'ouvre" % NIVEAU_DE_LA_VOIE_TARDIVE
	)
	var proposables := []
	if index >= 0:
		for def_voie in perso.get_candidats_sous_classes(index):
			proposables.append(def_voie.id)
	_verifier(proposables.has(ID_PLUS_TARD), "…et elle y est proposée")
	_verifier(perso.choisir_sous_classe(index, ID_PLUS_TARD), "…et elle se prend")
	_egal(perso.sous_classe, ID_PLUS_TARD, "…et la fiche la garde")

	_fin("une voie tardive s'ouvre au niveau qu'elle déclare")


## ⚠️⚠️ ACCROCHER LA VOIE DU LABORATOIRE À LA CLASSE DE LA FACE, ET AUX DEUX BOUTS : son `classe_parente` est reposé
## sur la copie du catalogue, et c'est la CLASSE qui la liste. C'est la double déclaration — les deux doivent concorder,
## sinon le garde-fou de `get_sous_classes_de_classe` l'écarte (et il a raison : une voie mal accrochée ne doit pas
## apparaître dans le choix d'une autre classe).
func _accrocher_une_voie_a(identifiant: String, id_classe: GameConstants.Classes) -> bool:
	var def_voie := DefinitionsPersonnage.get_sous_classe(identifiant)
	var def_classe := DefinitionsPersonnage.get_classe(id_classe)
	if def_voie == null or def_classe == null:
		return false
	def_voie.classe_parente = id_classe
	def_classe.sous_classes = [identifiant]
	return true


## ==============================================================================
## 8. ⭐ UNE VOIE PEUT EMPRUNTER LA LISTE DE SORTS D'UNE CLASSE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE CAS DU CHEVALIER OCCULTISTE, ET LA DEUXIÈME MOITIÉ DU DÉFAUT QUE L'AUTEUR A REMONTÉ LE 6 JANVIER 2027 :
## un sort dit lui-même à quelles CLASSES il appartient, et il n'en connaît aucune sous-classe — une voie qui ouvre la
## magie doit donc dire d'où vient sa liste. Sans cela, son choix de sorts n'aurait AUCUN candidat (les sorts de sa
## classe parente — un guerrier — n'existent pas), et le joueur resterait devant une porte fermée.
##
## ⚠️⚠️ LA FACE PASSE PAR LA CLASSE SANS EMPLACEMENTS (le guerrier), ET PAS PAR CELLE DU LABORATOIRE : une classe qui
## connaît toute sa liste (le clerc) reçoit la sienne à la naissance, son dû de sorts est donc déjà couvert et la voie
## n'aurait plus rien à lui demander — la face mesurerait alors autre chose que l'emprunt. C'est le même piège que
## dans la suite des sorts de la classe, et c'est celui du grimoire vide.
func test_une_voie_peut_emprunter_une_liste_de_sorts() -> void:
	_debut("une voie emprunte la liste de sorts d'une classe")
	if not _laboratoire_ou_echec("une voie emprunte la liste de sorts d'une classe"):
		return
	if _sans_emplacements == GameConstants.Classes.ALL:
		print("(aucune classe sans emplacements dans le catalogue — la face est ignorée)")
		_fin("une voie emprunte la liste de sorts d'une classe")
		return
	if not _accrocher_une_voie_a(ID_QUI_EMPRUNTE, _sans_emplacements):
		_verifier(false, "La voie du laboratoire n'a pas pu être accrochée à la classe de la face")
		_fin("une voie emprunte la liste de sorts d'une classe")
		return

	var résultat: Variant = CreationPersonnage.creer("Emprunteur", _sans_emplacements, _race, _stats, 0)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		_fin("une voie emprunte la liste de sorts d'une classe")
		return
	var perso: FicheEntite = résultat.personnage
	_egal(perso.get_nb_sorts_connus(), 0, "Cette classe arrive sans le moindre sort (elle n'en a aucun à son nom)")
	var index := _index_du_choix_de_voie(perso)
	_verifier(index >= 0, "Le choix de la voie attend")
	if index < 0:
		_fin("une voie emprunte la liste de sorts d'une classe")
		return
	_verifier(perso.choisir_sous_classe(index, ID_QUI_EMPRUNTE), "…et elle se prend")
	var def_voie := DefinitionsPersonnage.get_sous_classe(ID_QUI_EMPRUNTE)
	_verifier(def_voie != null and not def_voie.choix_sorts.is_empty(), "La voie porte son rythme de sorts")

	var index_sorts := _index_du_choix_de_sorts(perso)
	_verifier(index_sorts >= 0, "Sa voie lui demande un sort à connaître")
	if index_sorts < 0:
		_fin("une voie emprunte la liste de sorts d'une classe")
		return
	var proposés := perso.get_candidats_choix(index_sorts)
	_verifier(not proposés.is_empty(), "…et elle a de quoi le trancher (%d candidats)" % proposés.size())
	# ⭐ ET CE SONT LES SORTS DE LA CLASSE EMPRUNTÉE, trouvés PAR LEUR PROPRIÉTÉ : un sort du magicien que la CLASSE
	# PARENTE ne revendique pas — donc un sort qui ne peut venir que de l'emprunt.
	var emprunté := _un_sort_emprunté(GameConstants.Classes.MAGE, _sans_emplacements)
	if emprunté == null:
		print("(le catalogue n'a pas de sort de magicien que cette classe ne revendique pas — face partielle)")
	else:
		var trouvé := false
		for cap in proposés:
			if cap.id == emprunté.id:
				trouvé = true
		_verifier(
			trouvé,
			"Le sort emprunté « %s » (celui du magicien, pas celui de la classe) est proposé" % emprunté.nom
		)

	_fin("une voie emprunte la liste de sorts d'une classe")


## Un VRAI sort de l'édition de la classe, du niveau 1 au plus, que `proprietaire` revendique et que `exclu` ne
## revendique pas : la preuve qu'une liste a bien été EMPRUNTÉE. Trouvé par sa propriété, jamais par son nom.
func _un_sort_emprunté(
	proprietaire: GameConstants.Classes,
	exclu: GameConstants.Classes
) -> FicheCapacite:
	for cap in CatalogueCapacites.get_par_categorie("Sort", GameConstants.SystemeRegles.D20):
		if cap.n_est_pas_un_sort() or cap.niveau_slot > 1 or not cap.a_des_effets_reels():
			continue
		if cap.appartient_a_la_classe(proprietaire) and not cap.appartient_a_la_classe(exclu):
			return cap
	return null


## ==============================================================================
## 9. ⭐ UNE VOIE PEUT APPORTE LA RÈGLE DES EMPLACEMENTS BONUS
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA MÊME RÈGLE QUE LA CLASSE, MAIS SUR LA VOIE (6 janv. 2027) : c'est cohérent avec le reste de cette suite —
## une voie qui écrit la caractéristique d'incantation d'une classe qui n'en avait aucune peut aussi lui apporter la
## règle de la 3e édition. ⚠️ Et c'est bien la CLASSE qui l'emporte quand les deux l'activent : la fiche n'en lit qu'une.
func test_une_voie_peut_apporter_les_emplacements_bonus() -> void:
	_debut("une voie apporte la règle des emplacements bonus")
	if not _laboratoire_ou_echec("une voie apporte la règle des emplacements bonus"):
		return
	if _sans_emplacements == GameConstants.Classes.ALL:
		print("(aucune classe sans emplacements dans le catalogue — la face est ignorée)")
		_fin("une voie apporte la règle des emplacements bonus")
		return
	# La voie est accrochée à la CLASSE SANS EMPLACEMENTS : elle est alors la SEULE source d'emplacements, donc ce que
	# la face mesure ne peut venir que d'elle.
	if not _accrocher_une_voie_a(ID_BONUS, _sans_emplacements):
		_verifier(false, "La voie du laboratoire n'a pas pu être accrochée à la classe de la face")
		_fin("une voie apporte la règle des emplacements bonus")
		return
	var stats := _stats_neutres()
	stats["intelligence"] = 20
	var résultat: Variant = CreationPersonnage.creer("Bonus", _sans_emplacements, _race, stats, 0)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		_fin("une voie apporte la règle des emplacements bonus")
		return
	var perso: FicheEntite = résultat.personnage
	var index := _index_du_choix_de_voie(perso)
	_verifier(index >= 0, "Le choix de la voie attend")
	if index < 0:
		_fin("une voie apporte la règle des emplacements bonus")
		return
	perso.choisir_sous_classe(index, ID_BONUS)

	var def_voie := DefinitionsPersonnage.get_sous_classe(ID_BONUS)
	var bonus: int = perso.get_bonus_d_emplacements(1)
	_verifier(
		bonus > 0,
		"La règle lue sur la VOIE donne un bonus au niveau de sort 1 (%d, modificateur %d)" % [
			bonus, perso.get_modificateur("intelligence")
		]
	)
	_egal(
		perso.spell_slots_max[0], def_voie.get_emplacements(perso.level)[0],
		"⚠️ La TABLE ne porte que ce que la voie écrit : le bonus n'y est jamais rangé"
	)
	_egal(
		perso.get_slots_libres(1), perso.get_slots_max(1),
		"…et les emplacements bonus ARRIVENT PLEINS avec la voie (libres %d sur %d)" % [
			perso.get_slots_libres(1), perso.get_slots_max(1)
		]
	)

	_fin("une voie apporte la règle des emplacements bonus")


## ==============================================================================
## 10. ⭐⭐⭐⭐⭐ UN SORT DU CATALOGUE NOMME SA VOIE (les sous-classes et domaines du compendium)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA RÉPONSE DE L'AUTEUR DU 7 JANVIER 2027 : « oui il faut rajouter les éventuelles sous-classes et domaines
## maintenant qu'on peut les programmer (tant qu'elles n'existent pas ça ne changera rien) ». Le compendium 5e étiquette
## ainsi ses neuf domaines du clerc (« Cleric (Light) »), ses huit cercles du druide, ses cinq serments du paladin, ses
## quatre patrons du sorcier, et les deux voies du guerrier et du voleur : 28 étiquettes, que `FicheCapacite.sous_classes`
## porte désormais en clair (`light`, `eldritch_knight`, `great_old_one`…).
##
## ⚠️⚠️ LA FACE MESURE LE MÉCANISME, JAMAIS LA DONNÉE : le sort de sonde est MONTÉ ici (aucun sort du catalogue n'est
## cité), et la voie qui le reprend ne nomme aucun sort et n'emprunte la liste d'aucune classe — le « oui » ne peut donc
## venir que de l'étiquette. L'auteur peut retoucher ses sorts sans faire tomber cette face.
func test_un_sort_qui_nomme_une_voie_est_de_sa_liste() -> void:
	_debut("un sort qui nomme une voie est de sa liste")
	if not _laboratoire_ou_echec("un sort qui nomme une voie est de sa liste"):
		return
	if not _accrocher_les_voies([ID_NOMMEE_PAR_UN_SORT]):
		_verifier(false, "La voie du laboratoire n'a pas pu être accrochée à la classe de la face")
		_fin("un sort qui nomme une voie est de sa liste")
		return
	var résultat: Variant = CreationPersonnage.creer("Cité", _classe, _race, _stats, 0)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		_fin("un sort qui nomme une voie est de sa liste")
		return
	var perso: FicheEntite = résultat.personnage
	var index := _index_du_choix_de_voie(perso)
	_verifier(index >= 0, "Le choix de la voie attend")
	if index >= 0:
		perso.choisir_sous_classe(index, ID_NOMMEE_PAR_UN_SORT)
	var def_voie := DefinitionsPersonnage.get_sous_classe(ID_NOMMEE_PAR_UN_SORT)
	if def_voie == null:
		_verifier(false, "La voie du laboratoire n'est pas au catalogue")
		_fin("un sort qui nomme une voie est de sa liste")
		return
	_verifier(
		def_voie.sorts_disponibles.is_empty() and def_voie.classe_de_sorts == GameConstants.Classes.ALL,
		"Sa voie ne nomme aucun sort et n'emprunte rien : tout ce qu'elle reçoit vient des étiquettes"
	)

	var sonde := _une_sonde_de_sort()
	# 1. LA SONDE NOMME LA VOIE : elle est de sa liste.
	sonde.sous_classes = [ID_NOMMEE_PAR_UN_SORT]
	_verifier(
		perso._est_de_la_liste_de_la_voie(sonde, def_voie),
		"Le sort qui nomme la voie est de sa liste"
	)
	# 2. LA MÊME SONDE, MUETTE : rien. Sans cela, la voie reprendrait tout le catalogue.
	sonde.sous_classes = []
	_verifier(
		not perso._est_de_la_liste_de_la_voie(sonde, def_voie),
		"…et un sort muet reste dehors (la voie ne reçoit pas le catalogue)"
	)
	# 3. LA SONDE NOMME UNE AUTRE VOIE : rien non plus.
	sonde.sous_classes = [ID_VOISINE]
	_verifier(
		not perso._est_de_la_liste_de_la_voie(sonde, def_voie),
		"…et la voie d'un autre n'est pas la sienne"
	)
	# 4. ⚠️ ET L'IDENTIFIANT VIDE NE RÉPOND JAMAIS OUI : c'est la liste de la CLASSE qui passe cet argument, et une classe
	#    n'a pas de voie — sans cette garde, une étiquette vide ferait entrer des sorts chez tout le monde.
	sonde.sous_classes = [""]
	_verifier(
		not perso._est_de_la_liste_de_la_voie(sonde, def_voie),
		"…et une étiquette vide ne fait entrer personne"
	)
	_fin("un sort qui nomme une voie est de sa liste")


## ⭐⭐⭐⭐⭐ LES SORTS ÉTIQUETÉS DU CATALOGUE SONT BIEN ÉCRITS (7 janv. 2027) — ⚠️ CE QU'ON LEUR DEMANDE N'EST PAS UNE VALEUR
## mais une ÉCRITURE, et c'est l'import qui la tient : chaque étiquette est un IDENTIFIANT (minuscules, chiffres et tirets
## bas — `light`, `great_old_one`), jamais le libellé du compendium (« Great Old One »), et un sort étiqueté nomme AUSSI sa
## classe parente (le compendium les écrit toujours ensemble : mesuré, aucun sort n'est orphelin).
## ⚠️ Ces deux règles survivent à n'importe quel changement de données : elles ne citent aucun sort, aucun domaine.
func test_les_etiquettes_de_voie_du_catalogue_sont_des_identifiants() -> void:
	_debut("les étiquettes de voie du catalogue sont des identifiants")
	var etiquetes := 0
	var fautives: Array[String] = []
	var orphelins: Array[String] = []
	for cap in CatalogueCapacites.get_par_categorie("Sort", GameState.systeme_de_regles):
		if cap == null or cap.sous_classes.is_empty():
			continue
		etiquetes += 1
		for etiquette in cap.sous_classes:
			if not _est_un_identifiant(etiquette):
				fautives.append("%s → « %s »" % [cap.get_identifiant(), etiquette])
		if cap.get_classes().is_empty():
			orphelins.append(cap.get_identifiant())
	_verifier(etiquetes > 0, "Le catalogue porte des étiquettes de voie (%d sorts)" % etiquetes)
	_verifier(fautives.is_empty(), "…toutes écrites comme des identifiants (%s)" % ", ".join(fautives))
	_verifier(
		orphelins.is_empty(),
		"…et aucun sort étiqueté n'est sans classe parente (%s)" % ", ".join(orphelins)
	)
	_fin("les étiquettes de voie du catalogue sont des identifiants")


## Un identifiant de voie, tel que l'import l'écrit : des minuscules, des chiffres et des tirets bas, et rien d'autre.
func _est_un_identifiant(etiquette: String) -> bool:
	if etiquette.is_empty():
		return false
	for c in etiquette:
		if c >= "a" and c <= "z":
			continue
		if c >= "0" and c <= "9":
			continue
		if c == "_":
			continue
		return false
	return true


## ⚠️⚠️ LA SONDE EST MONTÉE ICI, JAMAIS PRISE AU CATALOGUE : c'est ce qui rend la face insensible aux données de l'auteur.
func _une_sonde_de_sort() -> FicheCapacite:
	var sonde := FicheCapacite.new()
	sonde.id = "sonde_de_voie"
	sonde.nom = "Sonde de voie"
	sonde.categorie = "Sort"
	sonde.niveau_slot = 1
	return sonde
