extends Node

## LES DONS DE RACE, ÉCRITS EN DIRECT SUR LA DÉFINITION.
##
## Une race peut donner des capacités à TOUT personnage de cette espèce, quelle que soit sa classe —
## les sorts mineurs d'un gnome, un don d'espèce. Deux chemins existent, et ils ne disent pas la même
## chose :
##   • `DefinitionRace.talents` : des IDENTIFIANTS, résolus par CatalogueCapacites, qui ne fouille
##     que Resources/Powers (voir CatalogueCapacites.DOSSIER_RACINE) — c'est le chemin du classeur ;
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
