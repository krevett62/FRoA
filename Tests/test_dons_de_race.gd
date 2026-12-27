extends Node

## LES DONS DE RACE, ÉCRITS EN DIRECT SUR LA DÉFINITION.
##
## Une race peut donner des capacités à TOUT personnage de cette espèce, quelle que soit sa classe —
## les sorts mineurs d'un gnome, un don d'espèce. Deux chemins existent, et ils ne disent pas la même
## chose :
##   • `DefinitionRace.talents` : des IDENTIFIANTS, résolus par CatalogueCapacites, qui fouille les DEUX
##     arbres du catalogue (`Resources/Powers` et `Resources/Spells`, voir CatalogueCapacites.DOSSIERS_RACINES)
##     — c'est le chemin du classeur ;
##   • `DefinitionRace.capacites` : de VRAIES ressources, données en direct, qui peuvent donc vivre
##     n'importe où — y compris dans le catalogue 5e d'un autre système.
##
## ⭐ Les deux arrivent au même endroit sur la fiche : `talents_race`, le conteneur des capacités qui
## viennent de l'ESPÈCE. Un don PASSIF y agit en permanence, un don ACTIF s'y lance.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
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


func _fiche(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.force = 10
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso


## Un don PASSIF : il modifie le personnage en permanence (« Peau de gnome : +1 en défense »).
func _don_passif() -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Ruse gnome"
	cap.categorie = "Don"
	cap.type = GameConstants.TypeCapacite.PASSIF
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.AC
	effet.formule = "1"
	cap.effets.append(effet)
	return cap


## Un SORT MINEUR : actif, il se lance — c'est la capacité d'espèce qui n'appartient à aucune classe.
func _sort_mineur() -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Illusion mineure"
	cap.categorie = "Sort"
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.systeme = GameConstants.SystemeRegles.D20
	return cap


func _race(capacites: Array[FicheCapacite]) -> DefinitionRace:
	var race := DefinitionRace.new()
	race.id = GameConstants.Races.GNOME if GameConstants.Races.has("GNOME") else GameConstants.Races.ALL
	race.nom = "Gnome"
	race.capacites = capacites
	return race


## ==============================================================================
## 1. LA RACE DONNE SES CAPACITÉS
## ==============================================================================

func test_la_race_donne_ses_capacites() -> void:
	_debut("Une race donne ses dons et ses sorts mineurs, quelle que soit la classe")

	var passif := _don_passif()
	var mineur := _sort_mineur()
	var race := _race([passif, mineur])
	var perso := _fiche("Bilbo")

	_egal(perso.talents_race.size(), 0, "Aucun don d'espèce au départ")
	var logs := perso.appliquer_capacites_de_race(race)

	_egal(perso.talents_race.size(), 2, "Les deux capacités de la race arrivent sur la fiche")
	_verifier(perso.talents_race.has(passif), "Le don passif y est")
	_verifier(perso.talents_race.has(mineur), "Le sort mineur aussi")
	_verifier("\n".join(logs).contains("Ruse gnome"), "Le journal nomme ce que la race donne")
	_verifier("\n".join(logs).contains("Illusion mineure"), "…et le second aussi")

	# ⭐ ELLES SONT CONNUES DE LA FICHE : c'est tout l'intérêt — un sort mineur se lance, un don passif
	# agit, sans que la classe y soit pour quoi que ce soit.
	_verifier(perso.get_capacites_connues().has(mineur), "La capacité est connue de la fiche")
	_verifier(perso.get_dons_et_talents().has(passif), "…et le don d'espèce est listé comme tel")

	# Le PASSIF agit en permanence : sa défense en porte le bonus.
	var defense_avec := perso.get_stat_totale("classe_armure")
	var sans := _fiche("Sans don").get_stat_totale("classe_armure")
	_egal(defense_avec, sans + 1, "Le don passif de la race pèse sur les totaux")

	# L'ACTIF est lançable : il apparaît dans les capacités utilisables.
	_verifier(perso.get_capacites_utilisables().has(mineur), "Le sort mineur se lance")

	_fin("Une race donne ses dons et ses sorts mineurs, quelle que soit la classe")


func test_deux_fois_ne_double_pas() -> void:
	_debut("Appliquer deux fois les capacités d'une race ne les double pas")

	var race := _race([_don_passif()])
	var perso := _fiche("Bilbo")
	perso.appliquer_capacites_de_race(race)
	perso.appliquer_capacites_de_race(race)
	_egal(perso.talents_race.size(), 1, "Un seul exemplaire, malgré deux passages")

	# ⚠️ Et le bonus ne compte qu'une fois : c'est la même capacité, donc un seul modificateur.
	var defense := perso.get_stat_totale("classe_armure")
	_egal(defense, _fiche("Sans don").get_stat_totale("classe_armure") + 1,
		"Le don ne compte qu'une fois dans les totaux")

	_fin("Appliquer deux fois les capacités d'une race ne les double pas")


func test_le_resume_de_la_race() -> void:
	_debut("Le résumé d'une race annonce les dons qu'elle donne")

	var race := _race([_don_passif(), _sort_mineur()])
	var resume := race.get_resume()
	_verifier(resume.contains("Gnome"), "Le résumé commence par le nom")
	_verifier(resume.contains("dons : "), "…et nomme ses dons : %s" % resume)
	_verifier(resume.contains("Ruse gnome") and resume.contains("Illusion mineure"),
		"…les deux, par leur nom")

	# Une race sans capacité n'annonce rien de tel : pas de ligne vide.
	var nue := _race([] as Array[FicheCapacite])
	_verifier(not nue.get_resume().contains("dons : "), "Une race sans don n'en parle pas")

	_fin("Le résumé d'une race annonce les dons qu'elle donne")


func test_sans_definition_rien_ne_casse() -> void:
	_debut("Sans définition de race, la fonction ne fait rien et ne casse rien")

	var perso := _fiche("Bilbo")
	_egal(perso.appliquer_capacites_de_race(null).size(), 0, "Aucune phrase pour une race absente")
	_egal(perso.talents_race.size(), 0, "…et la fiche reste intacte")

	_fin("Sans définition de race, la fonction ne fait rien et ne casse rien")


## ==============================================================================
## 5. LE POUVOIR QUI SE DÉCLARE D'UNE RACE (l'image de `classe` / `classes`)
## ==============================================================================

## ⭐⭐⭐ DEUX VALEURS DE L'ÉNUMÉRÉ, PRISES À LA SOURCE — jamais écrites en dur : le catalogue des races est une
## DONNÉE, et un test qui recopie « NAIN » tombe le jour où l'entrée est renommée.
func _deux_valeurs(enumeration: Dictionary) -> Array:
	var liste: Array = []
	for cle in enumeration.keys():
		if str(cle) == "ALL":
			continue
		liste.append(enumeration[cle])
	return liste


## ⭐⭐⭐ LES DEUX PORTES SE LISENT PAREIL (décision de l'auteur, 24 déc. 2026 : « fait de la même façon que pour
## classe/classes si on veut être uniforme ») — forme SIMPLE + LISTE, cumulées, sans doublon, et `ALL` EXCLU
## des deux côtés : « aucune en particulier » n'est pas « toutes ».
func test_la_race_se_lit_comme_la_classe() -> void:
	_debut("Un pouvoir se déclare d'une race comme d'une classe : simple + liste, ALL exclu des deux")

	var classes := _deux_valeurs(GameConstants.Classes)
	var races := _deux_valeurs(GameConstants.Races)
	if classes.size() < 2 or races.size() < 2:
		print("SKIP : moins de deux races ou de deux classes dans l'énuméré")
		return
	var classe_a: GameConstants.Classes = classes[0]
	var classe_b: GameConstants.Classes = classes[1]
	var race_a: GameConstants.Races = races[0]
	var race_b: GameConstants.Races = races[1]

	# LA FORME SIMPLE, des deux côtés.
	var simple := FicheCapacite.new()
	simple.classe = classe_a
	simple.race = race_a
	_egal(simple.get_classes().size(), 1, "La classe simple se lit")
	_egal(simple.get_races().size(), 1, "La race simple aussi")
	_verifier(simple.appartient_a_la_classe(classe_a) and simple.appartient_a_la_race(race_a),
		"…et le pouvoir appartient à cette classe et à cette race")
	_verifier(not simple.appartient_a_la_classe(classe_b) and not simple.appartient_a_la_race(race_b),
		"…pas aux autres")

	# ⚠️⚠️ ALL SEUL NE DÉCLARE RIEN — la règle STRICTE, identique pour les deux : sinon chaque pouvoir sans
	# étiquette entrerait dans la liste de tout le monde.
	var neutre := FicheCapacite.new()
	_egal(neutre.get_classes().size(), 0, "ALL ne remplit pas la liste des classes")
	_egal(neutre.get_races().size(), 0, "ALL ne remplit pas celle des races")
	_verifier(not neutre.appartient_a_la_classe(classe_a), "ALL ne veut pas dire « toutes les classes »")
	_verifier(not neutre.appartient_a_la_race(race_a), "…ni « toutes les races »")

	# LES DEUX FORMES SE CUMULENT, sans doublon, et l'ALL glissé dans une liste est jeté lui aussi.
	var cumul := FicheCapacite.new()
	var classes_voulues: Array[GameConstants.Classes] = [classe_a, classe_b, GameConstants.Classes.ALL]
	var races_voulues: Array[GameConstants.Races] = [race_a, race_b, GameConstants.Races.ALL]
	cumul.classe = classe_a
	cumul.classes = classes_voulues
	cumul.race = race_a
	cumul.races = races_voulues
	_egal(cumul.get_classes().size(), 2, "Forme simple + liste = les deux classes, sans doublon ni ALL")
	_egal(cumul.get_races().size(), 2, "…et les deux races de même")

	_fin("Un pouvoir se déclare d'une race comme d'une classe : simple + liste, ALL exclu des deux")


## ⭐⭐⭐ LE SECOND CHEMIN DE LA RACE : un pouvoir du CATALOGUE qui se déclare d'elle entre dans `talents_race`
## sans être recopié dans la définition de la race — c'est l'image du couple
## `appartient_a_la_classe` / `DefinitionClasse.sorts_disponibles`.
##
## ⚠️ CE TEST NE RECOPIE AUCUNE DONNÉE : il ne se sert que du don qu'il fabrique (comme les autres du fichier),
## et il vérifie le MÉCANISME — ce qui entre, et ce qui n'entre pas deux fois — jamais le contenu du catalogue.
func test_la_race_des_pouvoirs_ne_double_pas() -> void:
	_debut("Un pouvoir qui se déclare d'une race entre chez elle, et ne se double pas")

	var race := _race([] as Array[FicheCapacite])
	var perso := _fiche("Bilbo")
	perso.appliquer_capacites_de_race(race)
	var apres_premier := perso.talents_race.size()
	perso.appliquer_capacites_de_race(race)
	_egal(perso.talents_race.size(), apres_premier,
		"Un second passage n'ajoute rien, catalogue compris")

	# ⭐ ET LE MÉCANISME SE VOIT SUR UN POUVOIR QUI SE DÉCLARE : il répond oui sur SA race, non sur une autre.
	# ⚠️ La race se prend à la SOURCE, jamais en dur — et surtout pas `race.id`, qui peut valoir ALL (la race
	# d'essai du fichier prend GNOME s'il existe, sinon ALL) : un pouvoir qui se déclare d'ALL n'appartient à
	# personne, donc l'assertion tomberait pour rien.
	var disponibles := _deux_valeurs(GameConstants.Races)
	if disponibles.is_empty():
		print("SKIP : aucune race nommée dans l'énuméré")
		_fin("Un pouvoir qui se déclare d'une race entre chez elle, et ne se double pas")
		return
	var sienne: GameConstants.Races = disponibles[0]
	var taggue := _don_passif()
	taggue.race = sienne
	_verifier(taggue.appartient_a_la_race(sienne), "Le pouvoir se déclare de sa race")
	if disponibles.size() >= 2:
		_verifier(not taggue.appartient_a_la_race(disponibles[1]), "…et pas d'une autre")

	_fin("Un pouvoir qui se déclare d'une race entre chez elle, et ne se double pas")
