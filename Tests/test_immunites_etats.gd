extends Node

## Tests des IMMUNITÉS D'ÉTAT : ce qui empêche un Poison, un Sommeil ou une Paralysie de prendre.
##
## Une immunité se lit à TROIS endroits, et les trois aboutissent au même : FicheEntite
## .get_immunites(), consulté par appliquer_statut() — le passage unique des états, quelle que soit
## leur source (capacité, arme, attaque naturelle, événement ou piège).
##   • le champ `statuts_immunises` de la FICHE — un monstre monté à la main, un héros, et, depuis le
##     5 janv. 2027, les créatures du bestiaire (l'import leur en faisait une pseudo-capacité) ;
##   • celui de sa RACE, lu en direct sur sa définition ;
##   • les EFFETS des capacités PASSIVES qu'elle connaît (dons, talents de classe et de race, objets
##     portés) — la fiche d'une capacité n'a plus de liste à elle depuis le 5 janv. 2027.
##
## ⚠️ Un `push_error` fait échouer un test ; un `push_warning`, non — d'où le talent inconnu, qui
## est signalé sans interrompre la création.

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


func _perso(nom_perso: String = "Témoin") -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.force = 10
	perso.dexterite = 10
	perso.constitution = 10
	return perso


## Le seul véhicule d'une immunité en dehors de la fiche et de la race : une capacité PASSIVE. ⭐⭐⭐⭐⭐ et
## c'est un de ses EFFETS qui la porte (5 janv. 2027) : ce qu'une capacité protège est ce que ses effets
## protègent, comme ce qu'elle pose et ce qu'elle lève.
func _capacite_immunisee(nom_capacite: String, ids: PackedStringArray,
		passif: bool = true) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom_capacite
	cap.type = GameConstants.TypeCapacite.PASSIF if passif else GameConstants.TypeCapacite.ACTIF
	var garde := EffetCapacite.new()
	garde.statuts_immunises = ids
	cap.effets.append(garde)
	return cap


## ==============================================================================
## 1. L'IMMUNITÉ ÉCRITE SUR LA FICHE
## ==============================================================================

func test_immunite_ecrite_sur_la_fiche() -> void:
	_debut("Une immunité écrite sur la fiche")

	var perso := _perso("Mort-vivant")
	perso.statuts_immunises = PackedStringArray(["poison", "sleep"])

	_egal(perso.get_immunites().size(), 2, "La fiche annonce ses deux immunités")
	_verifier(perso.est_immunise_contre("poison"), "Le poison ne prend pas")
	_verifier(not perso.est_immunise_contre("paralysis"), "…mais la paralysie, si")

	# C'est le passage unique des états qui la fait respecter : rien n'est posé, et le journal le
	# dit — sans quoi le joueur croirait à un poison qui n'a pas pris.
	var logs := perso.appliquer_statut("poison", 3)
	_verifier(not perso.a_le_statut("poison"), "L'état n'est PAS posé")
	_verifier(
		not logs.is_empty() and logs[0].contains("insensible"),
		"…et le journal l'explique : %s" % str(logs)
	)
	_verifier(perso.appliquer_statut("paralysis", 3).size() >= 1, "Un état non couvert s'applique")
	_verifier(perso.a_le_statut("paralysis"), "…et il est bien en place")

	# Une donnée incomplète ne doit pas tout immuniser.
	var brouillon := _perso("Brouillon")
	brouillon.statuts_immunises = PackedStringArray([""])
	_egal(brouillon.get_immunites().size(), 0, "Un identifiant vide est ignoré")

	_fin("Une immunité écrite sur la fiche")


## ==============================================================================
## 2. L'IMMUNITÉ D'UNE RACE, LUE EN DIRECT
## ==============================================================================

func test_immunite_de_la_race() -> void:
	_debut("L'immunité d'une race est lue en direct")

	# ⚠️ On touche la définition EN MÉMOIRE (jamais le .tres de l'auteur) et on la remet en place
	# à la fin : le test ne doit rien laisser derrière lui pour les fichiers suivants.
	var def_race := DefinitionsPersonnage.get_race(GameConstants.Races.ELFE)
	_verifier(def_race != null, "La race elfe existe")
	if def_race == null:
		_fin("L'immunité d'une race est lue en direct")
		return
	var immunites_avant := def_race.statuts_immunises

	var elfe := _perso("Legolas")
	elfe.race = GameConstants.Races.ELFE
	# ⚠️ RELATIF À LA RACE, jamais à zéro : la fiche de l'auteur peut très bien déclarer déjà une
	# immunité à son elfe (le sommeil, par exemple). Le test vérifie que la fiche reçoit CE QUE SA
	# RACE DÉCLARE, pas que la race n'a rien — sinon une donnée juste ferait rougir la suite.
	_egal(
		elfe.get_immunites().size(), immunites_avant.size(),
		"Sans rien appliquer, la fiche ne reçoit que ce que sa race déclare"
	)

	def_race.statuts_immunises = PackedStringArray(["sleep"])
	# ⭐ LUE EN DIRECT : la fiche n'a rien eu à appliquer et en profite aussitôt — c'est ce qui
	# permet à un personnage DÉJÀ CRÉÉ de bénéficier d'une retouche du .tres.
	_egal(
		elfe.get_immunites().size(), 1,
		"La fiche voit l'immunité de sa race sans qu'on ait rien appliqué"
	)
	_verifier(elfe.est_immunise_contre("sleep"), "L'elfe ne dort pas")
	_verifier(not elfe.est_immunise_contre("poison"), "…mais il reste sensible au poison")
	_verifier(elfe.appliquer_statut("sleep").size() >= 1, "Le sommeil est refusé, avec un message")
	_verifier(not elfe.a_le_statut("sleep"), "…et l'état n'est pas posé")

	# Une autre race ne prend que les SIENNES : l'immunité posée sur l'elfe ne déborde pas.
	var humain := _perso("Bertrand")
	humain.race = GameConstants.Races.HUMAIN
	var def_humain := DefinitionsPersonnage.get_race(GameConstants.Races.HUMAIN)
	_egal(
		humain.get_immunites().size(), def_humain.statuts_immunises.size(),
		"Une autre race ne prend que ses propres immunités"
	)

	def_race.statuts_immunises = immunites_avant
	_egal(
		elfe.get_immunites().size(), immunites_avant.size(),
		"La définition remise, l'elfe revient à ses immunités"
	)

	_fin("L'immunité d'une race est lue en direct")


## ==============================================================================
## 3. LES TROIS SOURCES ENSEMBLE
## ==============================================================================

func test_immunite_par_une_capacite_passive() -> void:
	_debut("Une capacité passive, et une seule")

	var perso := _perso("Chasseur")
	var passif := _capacite_immunisee("Sang elfique", PackedStringArray(["sleep"]))
	var actif := _capacite_immunisee("Souffle", PackedStringArray(["fear"]), false)
	perso.talents_race = [passif, actif] as Array[FicheCapacite]

	_egal(perso.get_immunites().size(), 1, "Une seule immunité : celle du don PASSIF")
	_egal(perso.get_immunites()[0], "sleep", "…et c'est le sommeil")
	_verifier(not perso.est_immunise_contre("fear"), "Un don actif n'immunise jamais")

	# Les sources se cumulent, et la MÊME immunité écrite partout ne compte qu'une fois.
	perso.statuts_immunises = PackedStringArray(["sleep", "poison"])
	_egal(perso.get_immunites().size(), 2, "Les sources se cumulent sans doublon")
	_verifier(perso.get_immunites().has("poison"), "Le poison vient de la fiche")
	_verifier(perso.get_immunites().has("sleep"), "Le sommeil vient des deux")

	_fin("Une capacité passive, et une seule")


## ==============================================================================
## 4. LES TALENTS DE LA RACE
## ==============================================================================

func test_talents_de_la_race() -> void:
	_debut("Les talents d'une race deviennent des capacités")

	var def_race := DefinitionsPersonnage.get_race(GameConstants.Races.NAIN)
	_verifier(def_race != null, "La race naine existe")
	if def_race == null:
		_fin("Les talents d'une race deviennent des capacités")
		return
	var talents_avant := def_race.talents

	# Un identifiant RÉEL du catalogue, cité deux fois, et un qui n'existe pas.
	def_race.talents = ["blessing", "blessing", "pas_au_catalogue"] as Array[String]

	var nain := _perso("Borin")
	nain.race = GameConstants.Races.NAIN
	var logs := nain.appliquer_race()

	_egal(
		nain.talents_race.size(), 1,
		"Le talent connu est rangé (une fois), l'inconnu est laissé de côté"
	)
	if nain.talents_race.size() == 1:
		_egal(
			nain.talents_race[0], CatalogueCapacites.get_capacite("blessing"),
			"…et c'est bien la capacité du catalogue"
		)
	var annonce := false
	for ligne in logs:
		if str(ligne).contains("introuvable"):
			annonce = true
	_verifier(annonce, "Le talent introuvable est signalé : %s" % str(logs))

	# Un talent est une capacité CONNUE : c'est ce qui la fait compter pour les immunités, les
	# modificateurs permanents et l'affichage de la fiche.
	_verifier(
		nain.get_capacites_connues().has(CatalogueCapacites.get_capacite("blessing")),
		"…et la fiche la connaît, comme n'importe quelle capacité"
	)

	def_race.talents = talents_avant
	_fin("Les talents d'une race deviennent des capacités")


## ==============================================================================
## 5. L'ONGLET STATUS DE LA FICHE
## ==============================================================================

func test_la_fiche_montre_les_immunites() -> void:
	_debut("L'onglet Status montre les immunités")

	# Le popup se teste sans sa scène : seule sa mise en forme nous intéresse.
	var popup := PopupFichePerso.new()
	var perso := _perso("Immunisé")
	perso.statuts_immunises = PackedStringArray(["sleep"])
	popup.perso_actuel = perso

	var texte := popup._texte_onglet_status()
	_verifier(texte.contains("IMMUNITÉS"), "La section paraît : %s" % texte)
	_verifier(texte.contains(Statuts.get_nom("sleep")), "…et nomme l'état en clair")

	# Une fiche sans immunité n'affiche pas une section vide.
	popup.perso_actuel = _perso("Sobre")
	_verifier(
		not popup._texte_onglet_status().contains("IMMUNITÉS"),
		"Sans immunité, la section ne paraît pas"
	)
	popup.free()

	_fin("L'onglet Status montre les immunités")
