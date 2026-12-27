extends Node

## ⭐⭐⭐⭐⭐ LE BACKGROUND D'UN PERSONNAGE (6 janv. 2027) — ce qu'il était AVANT d'embrasser sa classe.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI, ET RIEN D'AUTRE : le MÉCANISME. L'essai MONTE SES PROPRES backgrounds dans son
## propre dossier (`user://test_tmp/backgrounds`) et n'attend RIEN des quatre fiches de l'auteur — ni leurs
## compétences, ni leurs objets, ni leur nombre. Il les trouve par leur PROPRIÉTÉ (leur système, leur drapeau) et
## ne recopie aucun chiffre du catalogue : le bonus qu'il éprouve est le SIEN, et la compétence témoin est trouvée
## en LISANT ce que la classe donne déjà.
##
## Les quatre faces de la demande de l'auteur :
##   1. ce qu'un background annonce ARRIVE sur la fiche — compétences, capacités, objets ;
##   2. ses compétences S'AJOUTENT à celles de la classe (les trois sources se somment, l'écart les rejoue) ;
##   3. un background INCONNU, ou aucun background du tout, ne change RIEN — et ne casse rien ;
##   4. un dossier VIDE n'est PAS une erreur, contrairement à celui des classes et des races : c'est un jeu
##      sans backgrounds, et c'est un état normal.

var echecs: Array[String] = []

## Le dossier du laboratoire : MES backgrounds, jamais ceux de l'auteur.
const DOSSIER_ESSAI := "user://test_tmp/backgrounds"
## Un dossier RÉEL mais VIDE : la façon de dire « il n'y a rien à lire » sans se tromper de sujet.
const DOSSIER_VIDE := "user://test_tmp/backgrounds_vides"
## Le dossier du projet, tel que la définition le déclare — jamais recopié à la main.
const DOSSIER_DU_PROJET: String = DefinitionsPersonnage.DOSSIER_BACKGROUNDS

## Le background témoin, qui porte TOUT ce qu'un background peut porter. Le préfixe « essai » est la convention
## du projet pour ce qui n'appartient pas au catalogue (voir SocleDuProjet.purger_les_etats_d_essai).
const ID_TEMOIN := "essai_du_laboratoire"
const ID_SOUS_DOSSIER := "essai_du_sous_dossier"
const ID_AUTRE_SYSTEME := "essai_d_un_autre_systeme"
const ID_RETIRE_DU_CHOIX := "essai_retire_du_choix"
const ID_SANS_IDENTIFIANT := ""
## Le seul des quatre que le catalogue ne doit PAS voir : il n'est pas un background du tout.
const FICHIER_ETRANGER := "essai_pas_un_background"

## Les chiffres du LABORATOIRE (jamais ceux du catalogue) : le bonus du passé et le nombre d'exemplaires au sac.
const BONUS_TEMOIN := 2
const QUANTITE_TEMOIN := 2

## Ce qui est trouvé une fois pour toutes les faces : la classe et la race que la création accepte, et les
## identifiants que le laboratoire sait monter.
var _classe: GameConstants.Classes = GameConstants.Classes.ALL
var _race: GameConstants.Races = GameConstants.Races.HUMAIN
var _stats: Dictionary = {}
var _competence: String = ""
## ⚠️ DEUX COMPÉTENCES DIFFÉRENTES, ET C'EST VOULU : `_competence` est celle où le laboratoire donne son BONUS
## (les points de la 3ᵉ), `_competence_maitrisee` celle où il accorde sa MAÎTRISE (la 4ᵉ/5ᵉ). Les mettre sur la même
## ferait agir les deux à la fois, et une face « le bonus du passé vaut exactement 2 » deviendrait fausse pour une
## bonne raison — chaque face mesure donc UNE chose.
var _competence_maitrisee: String = ""
var _capacite: String = ""
var _objet: FicheItem = null


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

## ⚠️⚠️ LA MÉTHODE ET LA PUISSANCE DE CRÉATION SONT DES RÉGLAGES DU JOUEUR (Options), et ils passent AVANT ce que
## la configuration du jeu annonce : sans ce fichier redirigé, ces faces échoueraient dès que l'auteur a choisi un
## tirage dans son menu (le piège qui a déjà fait tomber quatorze suites). On redirige donc AUSSI la partie, les
## options et les régions, comme le veut la convention du projet — une création traverse les quêtes.
func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	DirAccess.make_dir_recursive_absolute("user://test_tmp")
	GameState.dossier_sauvegardes = "user://test_tmp/sauvegardes"
	GameState.slot_actuel = 8
	DirAccess.make_dir_recursive_absolute(GameState.dossier_sauvegardes)
	Options.chemin = "user://test_tmp/options_backgrounds.cfg"
	DefinitionsRegions.dossier_regions = "user://test_tmp/regions"
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	# ⚠️ LE DOSSIER DE L'ESSAI EST TOUJOURS RENDU, même quand une face a échoué : sans quoi les suites suivantes
	# travailleraient sur un catalogue de backgrounds tronqué.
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


## Des caractéristiques qui ouvrent les classes du projet (voir Tests/test_equipement_de_depart.gd, même
## convention) : l'essai ne choisit pas une classe « facile », il CHERCHE celle que la création accepte.
func _stats_neutres(valeur: int = 13) -> Dictionary:
	var stats := {}
	for cle in CreationPersonnage.get_stats_cles():
		stats[cle] = valeur
	return stats


## ⭐ LA PREMIÈRE COMBINAISON race × classe QUE L'ÉCRAN ACCEPTE, avec ses caractéristiques : l'essai ne se fie donc à
## aucun nom de classe ni à aucun prérequis du catalogue, et il ne tombe pas le jour où l'auteur en change un. Il
## demande la règle à la porte de l'ÉCRAN (`est_classe_ouverte`, restrictions de la race comprises), pas à une règle
## recopiée.
func _trouver_une_creation() -> bool:
	_stats = _stats_neutres()
	for def_race in CreationPersonnage.get_races_jouables():
		for def_classe in CreationPersonnage.get_classes_jouables():
			var finales := CreationPersonnage.get_stats_finales(_stats, def_race.id, def_classe.id)
			if CreationPersonnage.est_classe_ouverte(def_race.id, def_classe.id, finales):
				_race = def_race.id
				_classe = def_classe.id
				return true
	return false


## Monte le laboratoire, ou DÉCLARE L'ESSAI EN ÉCHEC.
##
## ⚠️⚠️ C'EST UN VRAI ÉCHEC, PAS UN SAUT, et l'expérience l'a montré le jour même : un saut silencieux (« aucune
## classe créable, essai ignoré ») a masqué un vrai défaut du code — `get_classes_jouables` avait perdu deux lignes
## et rendait une liste VIDE, si bien que ces six faces passaient en ne vérifiant RIEN. Un catalogue sans aucune
## classe créable est un code cassé : il doit se voir.
func _laboratoire_ou_echec(nom_test: String) -> bool:
	if _preparer_le_laboratoire():
		return true
	_verifier(false, "Le catalogue ne donne aucune classe créable : le laboratoire n'a pas pu monter ses fiches")
	_fin(nom_test)
	return false


## La compétence témoin : celle où la CLASSE donne DÉJÀ quelque chose, pour que la somme se voie (le passé s'AJOUTE
## à la classe au lieu de la remplacer). Trouvée en LISANT la définition, jamais en recopiant un chiffre ; à défaut,
## la première du vocabulaire du moteur — et l'essai le dit.
func _compétence_de_la_classe(def_classe: DefinitionClasse) -> String:
	for cle in GameConstants.get_ids_des_competences():
		if def_classe.get_competence(cle, 1) != 0:
			return cle
	return GameConstants.get_ids_des_competences()[0]


## Une compétence du vocabulaire du moteur, AUTRE que celle du bonus : c'est celle que le laboratoire fait
## MAÎTRISER. Elle se lit dans `GameConstants.get_ids_des_competences()` — l'essai n'invente aucun nom.
func _une_autre_compétence(a_eviter: String) -> String:
	for cle in GameConstants.get_ids_des_competences():
		if cle != a_eviter:
			return cle
	return ""


## Une capacité du CATALOGUE que ce témoin ne porte pas : prise par sa seule CATÉGORIE (les dons), jamais par son
## identifiant — le jour où l'auteur renomme un don, cette face suit. Rend "" si le catalogue n'en donne aucun.
func _une_capacite_absente(perso: FicheEntite) -> String:
	for capacite in CatalogueCapacites.get_par_categorie("Don", GameState.systeme_de_regles):
		if capacite == null:
			continue
		if not _la_possede(perso, capacite.get_identifiant()):
			return capacite.get_identifiant()
	return ""


## Vrai si la fiche porte cette capacité, d'où qu'elle vienne (don, talent de classe, talent de race, grimoire,
## objet porté) — la question se pose à la fiche, pas à un conteneur précis.
func _la_possede(perso: FicheEntite, identifiant: String) -> bool:
	for capacite in perso.get_toutes_capacites():
		if capacite != null and capacite.get_identifiant() == identifiant:
			return true
	return false


## ==============================================================================
## LE LABORATOIRE
## ==============================================================================

## Vide le dossier d'essai de ses .tres : l'essai ne travaille que sur ses fichiers, et jamais sur ceux d'un autre.
func _vider_le_dossier(dossier: String) -> void:
	for chemin in GameConstants.fichiers_de(dossier):
		DirAccess.remove_absolute(chemin)


## ⭐⭐⭐ LE CŒUR DU LABORATOIRE : des fiches à MOI, écrites dans un dossier à MOI, et le catalogue pointé dessus.
##
## ⚠️⚠️ LE TÉMOIN EST CRÉÉ AVANT : c'est de lui (et de sa classe, lue au catalogue) que viennent la compétence et la
## capacité de laboratoire. On n'invente donc aucun identifiant de capacité — on prend un don que le témoin n'a pas,
## trouvé par sa catégorie.
func _preparer_le_laboratoire() -> bool:
	if not _trouver_une_creation():
		return false
	var témoin: Variant = CreationPersonnage.creer("Témoin", _classe, _race, _stats, 0)
	if not témoin.succes:
		return false
	var ficelle: FicheEntite = témoin.personnage
	_competence = _compétence_de_la_classe(ficelle.get_definition_classe())
	_competence_maitrisee = _une_autre_compétence(_competence)
	_capacite = _une_capacite_absente(ficelle)
	_objet = FicheItem.new()
	_objet.id = "objet_du_laboratoire"
	_objet.nom = "Objet du laboratoire"

	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	_vider_le_dossier(DOSSIER_ESSAI)
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI + "/sous_dossier")

	# 1. LE TÉMOIN : tout ce qu'un background peut porter. Son système est celui de la PARTIE, sinon il ne serait
	#    même pas proposé (c'est justement ce que la face des portes du choix éprouve).
	_ecrire_background(DOSSIER_ESSAI + "/essai_du_laboratoire.tres", {
		"id": ID_TEMOIN,
		"nom": "Background du laboratoire",
		"description": "Monté par l'essai, pour éprouver le mécanisme et rien d'autre.",
		"systeme": GameState.systeme_de_regles,
		"proposable": true,
		"competences": { _competence: BONUS_TEMOIN },
		"competences_maitrisees": (
			[_competence_maitrisee] if not _competence_maitrisee.is_empty() else []
		),
		"capacites": [_capacite] if not _capacite.is_empty() else [],
		"objets_de_depart": [{ "item": _objet, "quantite": QUANTITE_TEMOIN }],
	})
	# 2. UN SOUS-DOSSIER : la façon dont l'auteur range les siens par système, et la preuve que la lecture est
	#    récursive.
	_ecrire_background(DOSSIER_ESSAI + "/sous_dossier/essai_du_sous_dossier.tres", {
		"id": ID_SOUS_DOSSIER,
		"nom": "Background du sous-dossier",
	})
	# 3. UN AUTRE SYSTÈME : il existe, mais une partie qui n'est pas la sienne ne le propose pas.
	_ecrire_background(DOSSIER_ESSAI + "/essai_d_un_autre_systeme.tres", {
		"id": ID_AUTRE_SYSTEME,
		"nom": "Background de l'autre système",
		"systeme": _l_autre_systeme(),
	})
	# 4. RETIRÉ DU CHOIX : la fiche reste au catalogue, mais le drapeau la sort de la liste qu'un écran propose.
	_ecrire_background(DOSSIER_ESSAI + "/essai_retire_du_choix.tres", {
		"id": ID_RETIRE_DU_CHOIX,
		"nom": "Background retiré du choix",
		"systeme": GameState.systeme_de_regles,
		"proposable": false,
	})
	# 5. UN FICHIER ÉTRANGER : une CLASSE, déposée dans le dossier des backgrounds. Elle doit être IGNORÉE — c'est
	#    le genre de faute de rangement qu'un dossier fouillé récursivement rencontre tôt ou tard.
	var étrangère := DefinitionClasse.new()
	étrangère.nom = "Pas un background"
	if ResourceSaver.save(étrangère, DOSSIER_ESSAI + "/%s.tres" % FICHIER_ETRANGER) != OK:
		push_error("ECHEC : le fichier étranger du laboratoire ne s'écrit pas")
	# 6. SANS IDENTIFIANT : une fiche écrite mais introuvable par une fiche de personnage — ignorée, elle aussi.
	_ecrire_background(DOSSIER_ESSAI + "/essai_sans_identifiant.tres", { "id": ID_SANS_IDENTIFIANT })

	# ⭐ ET ON POINTE LE CATALOGUE DESSUS, puis on relit : sans `recharger`, le catalogue resterait celui d'avant.
	DefinitionsPersonnage.dossier_backgrounds = DOSSIER_ESSAI
	DefinitionsPersonnage.recharger()
	return true


## Écrit une fiche de background à partir d'un dictionnaire : l'essai ne pose que les champs qu'il nomme, et laisse
## les autres à leur défaut.
func _ecrire_background(chemin: String, champs: Dictionary) -> void:
	var def_background := DefinitionBackground.new()
	def_background.id = str(champs.get("id", ""))
	def_background.nom = str(champs.get("nom", ""))
	def_background.description = str(champs.get("description", ""))
	def_background.systeme = champs.get("systeme", GameState.systeme_de_regles)
	def_background.proposable = bool(champs.get("proposable", true))
	def_background.competences.assign(champs.get("competences", {}))
	def_background.competences_maitrisees.assign(champs.get("competences_maitrisees", []))
	def_background.capacites.assign(champs.get("capacites", []))
	def_background.objets_de_depart.assign(champs.get("objets_de_depart", []))
	if ResourceSaver.save(def_background, chemin) != OK:
		push_error("ECHEC : la fiche du laboratoire ne s'écrit pas (%s)" % chemin)


## Le système qui n'est PAS celui de la partie : lu dans l'énuméré, donc juste quel que soit le jeu monté.
func _l_autre_systeme() -> GameConstants.SystemeRegles:
	for valeur in GameConstants.SystemeRegles.values():
		if int(valeur) != int(GameState.systeme_de_regles):
			return valeur
	return GameConstants.SystemeRegles.D100


## Rend le dossier du projet au catalogue et relit : le laboratoire s'arrête ici.
func _rendre_le_dossier_du_projet() -> void:
	if DefinitionsPersonnage.dossier_backgrounds == DOSSIER_DU_PROJET:
		return
	DefinitionsPersonnage.dossier_backgrounds = DOSSIER_DU_PROJET
	DefinitionsPersonnage.recharger()


## Une fiche de personnage prête à recevoir un passé : sa classe et sa race sont celles du laboratoire.
func _fiche_temoin() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Porteur"
	fiche.classe = _classe
	fiche.race = _race
	fiche.level = 1
	return fiche


## ==============================================================================
## 1. LE CHARGEMENT DU CATALOGUE
## ==============================================================================

## ⭐⭐⭐ LE CATALOGUE DES BACKGROUNDS SE LIT COMME CELUI DES CLASSES : récursivement, par identifiant, en signalant
## ce qui n'est pas une fiche et ce qui n'a pas d'identifiant — mais SANS JAMAIS refuser de continuer.
func test_le_catalogue_se_charge() -> void:
	_debut("le catalogue des backgrounds se charge")
	if not _laboratoire_ou_echec("le catalogue des backgrounds se charge"):
		return

	var témoin := DefinitionsPersonnage.get_background(ID_TEMOIN)
	_verifier(témoin != null, "Le background témoin est au catalogue")
	if témoin != null:
		_egal(témoin.id, ID_TEMOIN, "…et c'est bien lui")
		_egal(témoin.get_competence(_competence), BONUS_TEMOIN, "Son bonus de compétence est lu")
		_egal(témoin.capacites.size(), 0 if _capacite.is_empty() else 1, "Sa capacité est au catalogue aussi")
		if not _capacite.is_empty():
			_egal(témoin.capacites[0], _capacite, "…c'est celle du laboratoire")
		# ⚠️ L'OBJET SURVIT AU PASSAGE PAR LE DISQUE : c'est la ressource du catalogue qu'on retrouve, pas celle du
		# laboratoire — d'où la comparaison par son NOM, jamais par son identité.
		_egal(témoin.objets_de_depart.size(), 1, "Son objet de départ est écrit et relu")
		if témoin.objets_de_depart.size() == 1:
			var ligne: Dictionary = témoin.objets_de_depart[0]
			var item: FicheItem = ligne.get("item", null)
			_verifier(item != null, "…avec un objet qui se charge vraiment")
			if item != null:
				_egal(item.nom, _objet.nom, "…et c'est le sien")
			_egal(int(ligne.get("quantite", 0)), QUANTITE_TEMOIN, "…à la quantité demandée")

	_verifier(
		DefinitionsPersonnage.get_background(ID_SOUS_DOSSIER) != null,
		"Un background rangé dans un sous-dossier est trouvé (la lecture est récursive)"
	)
	_verifier(
		DefinitionsPersonnage.get_background(ID_AUTRE_SYSTEME) != null,
		"Celui d'un autre système est au catalogue : c'est le CHOIX qui le filtre, pas le chargement"
	)
	_verifier(
		DefinitionsPersonnage.get_background(ID_RETIRE_DU_CHOIX) != null,
		"Celui qui est retiré du choix reste au catalogue"
	)
	# ⚠️⚠️ LES DEUX FAUTES DE RANGEMENT SONT ÉCARTÉES : un fichier qui n'est pas une DefinitionBackground, et une
	# fiche sans identifiant (introuvable par une fiche de personnage, donc inutile).
	var noms := []
	for def_background in DefinitionsPersonnage.get_tous_backgrounds():
		noms.append(def_background.nom)
	_verifier(not noms.has("Pas un background"), "Le fichier étranger (une CLASSE) n'est pas entré au catalogue")
	var sans_identifiant := 0
	for def_background in DefinitionsPersonnage.get_tous_backgrounds():
		if def_background.id.strip_edges().is_empty():
			sans_identifiant += 1
	_egal(sans_identifiant, 0, "Aucune fiche sans identifiant n'est entrée au catalogue")
	_egal(
		DefinitionsPersonnage.get_tous_backgrounds().size(), 4,
		"Quatre fiches valables, et les deux autres écartées"
	)

	_fin("le catalogue des backgrounds se charge")


## ⭐⭐⭐⭐⭐ UN DOSSIER VIDE **N'EST PAS** UNE ERREUR — c'est toute la différence avec les classes et les races, et la
## décision du 6 janvier 2027 : un jeu sans backgrounds (le d100) est un jeu normal.
func test_un_dossier_vide_n_est_pas_une_erreur() -> void:
	_debut("un dossier de backgrounds vide n'est pas une erreur")
	DirAccess.make_dir_recursive_absolute(DOSSIER_VIDE)
	_vider_le_dossier(DOSSIER_VIDE)

	DefinitionsPersonnage.dossier_backgrounds = DOSSIER_VIDE
	DefinitionsPersonnage.recharger()

	_egal(
		DefinitionsPersonnage.erreur_de_configuration, "",
		"Un dossier vide ne SIGNALE rien : « %s »" % DefinitionsPersonnage.erreur_de_configuration
	)
	_egal(DefinitionsPersonnage.get_tous_backgrounds().size(), 0, "…et il n'y a rien à lire")
	_egal(CreationPersonnage.get_backgrounds_jouables().size(), 0, "…donc rien à proposer")
	# ⭐ Et les PORTES répondent quand même : c'est ce qui permet à un écran de ne rien proposer sans mourir.
	_egal(DefinitionsPersonnage.get_background("peu_importe"), null, "Un identifiant inconnu rend null")
	_egal(
		DefinitionsPersonnage.nom_de_background("peu_importe"), "peu_importe",
		"…et son nom reste l'identifiant, sans rien signaler"
	)

	# Un dossier qui N'EXISTE PAS se comporte pareil : c'est un jeu sans backgrounds, pas une erreur de plus.
	DefinitionsPersonnage.dossier_backgrounds = "user://test_tmp/backgrounds_qui_n_existent_pas"
	DefinitionsPersonnage.recharger()
	_egal(
		DefinitionsPersonnage.erreur_de_configuration, "",
		"Un dossier absent ne SIGNALE rien non plus : « %s »" % DefinitionsPersonnage.erreur_de_configuration
	)
	_egal(DefinitionsPersonnage.get_tous_backgrounds().size(), 0, "…et il n'y a rien à lire, là non plus")

	_fin("un dossier de backgrounds vide n'est pas une erreur")


## ==============================================================================
## 2. CE QUE LE PASSÉ APPORTE À LA CRÉATION
## ==============================================================================

## ⭐⭐⭐⭐ LES COMPÉTENCES S'ADDITIONNENT À CELLES DE LA CLASSE. C'est le cœur de la troisième source : le passé ne
## remplace rien, il AJOUTE — et la compétence témoin est justement une où la classe donne déjà quelque chose.
func test_les_competences_du_passe_s_ajoutent() -> void:
	_debut("les compétences du passé s'ajoutent à celles de la classe")
	if not _laboratoire_ou_echec("les compétences du passé s'ajoutent à celles de la classe"):
		return

	var fiche := _fiche_temoin()
	fiche.appliquer_race()
	fiche.appliquer_definition_classe()
	var sans := fiche.get_bonus_competence(_competence)

	fiche.background = ID_TEMOIN
	fiche.appliquer_background()
	var avec := fiche.get_bonus_competence(_competence)

	_egal(avec - sans, BONUS_TEMOIN, "Le passé ajoute exactement son bonus à ce que la classe donnait déjà")
	_verifier(
		fiche.bonus_competences_kits.has(_competence),
		"…et la somme est retenue (bonus_competences_kits), donc rejouable par écart"
	)

	# ⭐⭐ REJOUER LA PORTE NE DOUBLE RIEN : c'est ce qui la rend sûre à appeler après coup — un personnage déjà créé
	# qui reçoit un passé, ou une montée de niveau qui relit la classe.
	for _essai in 3:
		fiche.appliquer_background()
	_egal(fiche.get_bonus_competence(_competence), avec, "Rejouer la porte ne double pas le bonus")

	_fin("les compétences du passé s'ajoutent à celles de la classe")


## ⭐⭐⭐ LES CAPACITÉS ET LES OBJETS ARRIVENT AUSSI — et le journal le dit, puisque l'écran de création ne montre
## que lui. Les objets passent par la MÊME porte que la dotation d'une classe : copies, marquées de recrue,
## invendables.
func test_les_capacites_et_les_objets_arrivent() -> void:
	_debut("les capacités et les objets du passé arrivent")
	if not _laboratoire_ou_echec("les capacités et les objets du passé arrivent"):
		return

	var témoin := CreationPersonnage.creer("Sans passé", _classe, _race, _stats, 0)
	_verifier(témoin.succes, "Le témoin se crée (%s)" % témoin.message)
	var passé: Variant = CreationPersonnage.creer("Avec passé", _classe, _race, _stats, 0, ID_TEMOIN)
	_verifier(passé.succes, "Celui qui a un passé se crée aussi (%s)" % passé.message)
	if not témoin.succes or not passé.succes:
		_fin("les capacités et les objets du passé arrivent")
		return
	var nu: FicheEntite = témoin.personnage
	var habillé: FicheEntite = passé.personnage

	_egal(habillé.background, ID_TEMOIN, "La fiche GARDE son passé (c'est un champ sauvegardé)")
	_egal(
		habillé.get_bonus_competence(_competence) - nu.get_bonus_competence(_competence), BONUS_TEMOIN,
		"Sa compétence de passé s'ajoute à ce que sa classe lui donnait déjà"
	)
	if not _capacite.is_empty():
		_verifier(_la_possede(nu, _capacite) == false, "Le témoin n'a pas la capacité du laboratoire (elle est neuve)")
		_verifier(_la_possede(habillé, _capacite), "…et celui qui a le passé l'a reçue")

	# LES OBJETS : la même marque que la dotation d'une classe, et rien chez le témoin.
	var siens: Array[FicheItem] = []
	for item in habillé.inventaire:
		if item != null and item.nom.contains(_objet.nom):
			siens.append(item)
	_egal(siens.size(), QUANTITE_TEMOIN, "Le passé met ses exemplaires au sac")
	for item in siens:
		_egal(item.sellable, false, "%s se donne non vendable, comme une dotation de classe" % item.nom)
		_verifier(item.get_nom_affiche().contains("de recrue"), "…et porte la marque de recrue")
	var chez_le_temoin := 0
	for item in nu.inventaire:
		if item != null and item.nom.contains(_objet.nom):
			chez_le_temoin += 1
	_egal(chez_le_temoin, 0, "Rien de tout ça chez celui qui n'a pas de passé")

	var journal := "  ".join(passé.logs)
	_verifier(journal.contains("Dotation du passé"), "Le journal annonce la dotation du passé (%s)" % journal)
	if not _capacite.is_empty():
		_verifier(journal.contains("Capacité du passé"), "…et la capacité qu'il donne (%s)" % journal)
	var journal_du_temoin := "  ".join(témoin.logs)
	_verifier(
		not journal_du_temoin.contains("Dotation du passé") and not journal_du_temoin.contains("Capacité du passé"),
		"Un personnage sans passé n'a AUCUNE ligne de passé au journal (%s)" % journal_du_temoin
	)

	_fin("les capacités et les objets du passé arrivent")


## ⚠️⚠️ UN PASSÉ INCONNU NE CASSE RIEN : la création réussit, et la fiche se comporte exactement comme si elle n'en
## avait pas. C'est la différence de fond avec une classe absente — un passé est un EXTRA, jamais une condition.
func test_un_passe_inconnu_ne_change_rien() -> void:
	_debut("un passé inconnu ne change rien")
	if not _laboratoire_ou_echec("un passé inconnu ne change rien"):
		return

	var nu: Variant = CreationPersonnage.creer("Sans passé", _classe, _race, _stats, 0)
	var inconnu: Variant = CreationPersonnage.creer(
		"Passé inconnu", _classe, _race, _stats, 0, "un_background_qui_n_existe_pas"
	)
	_verifier(inconnu.succes, "La création réussit malgré le passé inconnu (%s)" % inconnu.message)
	if not nu.succes or not inconnu.succes:
		_fin("un passé inconnu ne change rien")
		return
	var témoin: FicheEntite = nu.personnage
	var autre: FicheEntite = inconnu.personnage
	_egal(
		autre.get_bonus_competence(_competence), témoin.get_bonus_competence(_competence),
		"Les compétences sont exactement celles de la classe"
	)
	_egal(autre.inventaire.size(), témoin.inventaire.size(), "…et le sac aussi")
	_egal(autre.get_definition_background(), null, "Sa définition est introuvable, et c'est tout")

	# Une fiche SANS passé du tout (tout le bestiaire, et tout personnage d'un jeu sans backgrounds) ne dit rien et
	# n'ajoute rien : sa porte rend une liste vide, pas une erreur.
	var fiche := _fiche_temoin()
	_egal(fiche.background, "", "Une fiche neuve n'a aucun passé")
	_egal(fiche.get_definition_background(), null, "…donc aucune définition de passé")
	_egal(fiche.appliquer_background().size(), 0, "…et appliquer son passé ne dit rien du tout")

	_fin("un passé inconnu ne change rien")


## ==============================================================================
## 3. LES PORTES DU CHOIX (ce qu'un écran peut proposer)
## ==============================================================================

## ⭐⭐⭐ DEUX PORTES, ET ELLES SE LISENT COMME CELLES DES CLASSES : le SYSTÈME de la partie, puis le drapeau de la
## fiche (`proposable`). L'essai monte ses deux cas limites plutôt que de compter sur les fiches de l'auteur —
## et il vérifie par leur IDENTIFIANT, jamais par le nombre, puisque le projet en contient déjà.
func test_les_portes_du_choix() -> void:
	_debut("les portes du choix d'un background")
	if not _laboratoire_ou_echec("les portes du choix d'un background"):
		return

	var du_systeme := []
	for def_background in DefinitionsPersonnage.get_backgrounds_du_systeme(GameState.systeme_de_regles):
		du_systeme.append(def_background.id)
	_verifier(du_systeme.has(ID_TEMOIN), "Le background de la partie est là")
	_verifier(
		not du_systeme.has(ID_AUTRE_SYSTEME), "Celui de l'autre système n'y est pas"
	)
	var de_l_autre := []
	for def_background in DefinitionsPersonnage.get_backgrounds_du_systeme(_l_autre_systeme()):
		de_l_autre.append(def_background.id)
	_verifier(
		de_l_autre.has(ID_AUTRE_SYSTEME) and not de_l_autre.has(ID_TEMOIN),
		"…et la question posée à l'autre système dit exactement l'inverse"
	)

	# LA LISTE D'UN ÉCRAN : le système, puis le drapeau.
	var jouables := []
	for def_background in CreationPersonnage.get_backgrounds_jouables():
		jouables.append(def_background.id)
	_verifier(jouables.has(ID_TEMOIN), "La liste de l'écran propose le background de la partie")
	_verifier(not jouables.has(ID_RETIRE_DU_CHOIX), "…et pas celui que le drapeau a retiré du choix")
	_verifier(not jouables.has(ID_AUTRE_SYSTEME), "…ni celui d'un autre système")

	# ⭐ LE DRAPEAU SEUL DÉCIDE : on le relève sur la fiche du catalogue, et elle entre dans la liste — sans rien
	# réécrire, puisque c'est `proposable` que l'écran lit.
	var retire := DefinitionsPersonnage.get_background(ID_RETIRE_DU_CHOIX)
	retire.proposable = true
	var après := []
	for def_background in CreationPersonnage.get_backgrounds_jouables():
		après.append(def_background.id)
	_verifier(après.has(ID_RETIRE_DU_CHOIX), "Le drapeau relevé, la fiche entre dans la liste")

	_fin("les portes du choix d'un background")


## ==============================================================================
## 4. LA COMPÉTENCE MAÎTRISÉE DU PASSÉ (6 janv. 2027 — « pour la 5ᵉ »)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE PASSÉ SAIT DES CHOSES, ET LA 5ᵉ LE LIT COMME UNE MAÎTRISE (là où la 3ᵉ lit le BONUS, juste au-dessus).
##
## ⚠️⚠️ LE CŒUR DE CETTE FACE N'EST PAS QU'ELLE ARRIVE — c'est qu'elle NE MANGE RIEN : la maîtrise d'un passé ne
## consomme aucun des choix que la CLASSE accorde (`get_competences_maitrisables_restantes` ne bouge pas), et elle
## n'apparaît pas dans `get_competences_maitrisees()`, qui est la liste des choix du joueur.
func test_une_competence_maitrisee_du_passe_arrive_sans_rien_manger() -> void:
	_debut("une compétence maîtrisée du passé arrive sans rien manger")
	if not _laboratoire_ou_echec("une compétence maîtrisée du passé arrive sans rien manger"):
		return

	var nu_r: Variant = CreationPersonnage.creer("Sans passé", _classe, _race, _stats, 0)
	var habillé_r: Variant = CreationPersonnage.creer("Avec passé", _classe, _race, _stats, 0, ID_TEMOIN)
	_verifier(nu_r.succes and habillé_r.succes, "Les deux se créent (%s / %s)" % [nu_r.message, habillé_r.message])
	if not (nu_r.succes and habillé_r.succes):
		_fin("une compétence maîtrisée du passé arrive sans rien manger")
		return
	var nu: FicheEntite = nu_r.personnage
	var habillé: FicheEntite = habillé_r.personnage

	_verifier(habillé.est_une_maitrise_de_kit(_competence_maitrisee), "La fiche sait que ce savoir vient de son passé")
	_verifier(not nu.est_une_maitrise_de_kit(_competence_maitrisee), "…et le témoin n'en sait rien")
	_verifier(
		habillé.get_degre_competence(_competence_maitrisee) >= FicheEntite.MAITRISE,
		"Elle est MAÎTRISÉE (degré %s)" % habillé.get_degre_competence(_competence_maitrisee)
	)
	_verifier(
		nu.get_degre_competence(_competence_maitrisee) < FicheEntite.MAITRISE,
		"…et le témoin ne l'était pas (degré %s)" % nu.get_degre_competence(_competence_maitrisee)
	)
	# ⚠️ LA PASTILLE DE LA FICHE SUIT LA MÊME LECTURE, sauf en 3ᵉ — où elle ne connaît que ses rangs.
	if habillé.get_edition() != GameConstants.EditionD20.EDITION_3:
		_egal(
			habillé.get_marque_competence(_competence_maitrisee), "M",
			"…et la fiche la marque comme les autres maîtrises"
		)

	_egal(
		habillé.get_competences_maitrisables_restantes(), nu.get_competences_maitrisables_restantes(),
		"Le savoir du passé ne prend AUCUN des choix de la classe"
	)
	_verifier(
		not habillé.get_competences_maitrisees().has(_competence_maitrisee),
		"…et il n'est pas compté comme un choix du joueur (get_competences_maitrisees l'ignore)"
	)
	_verifier(
		"  ".join(habillé_r.logs).contains("Compétence du passé"),
		"Le journal l'annonce au joueur (%s)" % ["  ".join(habillé_r.logs)]
	)

	# ⭐ ET LA PORTE EST REPLAYABLE : rappeler le passé n'ajoute pas deux fois la même compétence.
	habillé.appliquer_background()
	_egal(habillé.maitrises_des_kits.count(_competence_maitrisee), 1, "Rejouer la porte ne double pas la maîtrise")

	_fin("une compétence maîtrisée du passé arrive sans rien manger")


## ⚠️⚠️ UNE MAÎTRISE DU PASSÉ NE SE DÉCOCHE PAS — et c'est pour ça qu'elle vit HORS du dictionnaire des degrés :
## le geste de l'écran quand le joueur décoche (`definir_degre_competence(cle, 0.0)`) efface un degré, jamais un
## passé. ⭐ Et une EXPERTISE garde le dessus : elle, elle s'écrit dans le dictionnaire, qui est lu en premier.
func test_une_maitrise_du_passe_ne_se_decoche_pas() -> void:
	_debut("une maîtrise du passé ne se décoche pas")
	if not _laboratoire_ou_echec("une maîtrise du passé ne se décoche pas"):
		return
	var résultat: Variant = CreationPersonnage.creer("Passé", _classe, _race, _stats, 0, ID_TEMOIN)
	_verifier(résultat.succes, "La création réussit (%s)" % résultat.message)
	if not résultat.succes:
		_fin("une maîtrise du passé ne se décoche pas")
		return
	var perso: FicheEntite = résultat.personnage

	perso.definir_degre_competence(_competence_maitrisee, 0.0)
	_verifier(
		perso.competence_est_maitrisee(_competence_maitrisee),
		"Décochée, elle reste maîtrisée : un passé ne s'efface pas"
	)
	_verifier(perso.est_une_maitrise_de_kit(_competence_maitrisee), "…et c'est bien le passé qui la porte")

	# ⭐ LE DESSUS DU PASSÉ : l'expertise, quand la classe en accorde une à ce niveau. Elle double une maîtrise, et
	# c'est justement ce que le passé vient de fournir.
	if perso.get_expertises_accordees() > 0:
		_verifier(
			perso.definir_expertise_competence(_competence_maitrisee, true),
			"Une expertise peut se poser SUR le savoir du passé"
		)
		_egal(
			perso.get_degre_competence(_competence_maitrisee), FicheEntite.EXPERTISE,
			"…et c'est l'expertise qui parle alors, pas le passé"
		)
		perso.definir_expertise_competence(_competence_maitrisee, false)
		_verifier(
			perso.competence_est_maitrisee(_competence_maitrisee),
			"L'expertise retirée, la maîtrise du passé est toujours là"
		)
	else:
		print("(cette classe n'accorde aucune expertise à ce niveau — le dessus du passé n'est pas éprouvé ici)")

	_fin("une maîtrise du passé ne se décoche pas")
