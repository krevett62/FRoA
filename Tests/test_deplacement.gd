extends Node

## ⭐⭐⭐ LE DÉPLACEMENT D'UN COMBATTANT (21 déc. 2026) : trois sources nouvelles, et UN SEUL total.
##
## Demande de l'auteur : « ajoute aux définitions de race la variable deplacement_base […] aux définitions de classe un
## modificateur_déplacement (ce sera utile pour certaines classes en mode srpg) et la même variable aux ficheItem pour
## leur bonus (celle là pourra être utile dans tous les systèmes). Normalement les effets peuvent déjà affecter cette
## valeur avec boost->vitesse_case. »
##
## ⚠️⚠️ CE QUE CET ESSAI VERROUILLE : la BASE vient de la RACE quand la fiche n'en déclare pas (et le pas du jeu quand il
## n'y a pas de race), le MODIFICATEUR de la CLASSE s'y ajoute, et ce que les OBJETS apportent arrive par la même porte
## que les EFFETS — `FicheEntite.get_stat_totale("vitesse_cases")`, celle que « Hâte » emprunte déjà. Rien de tout cela
## n'est recomposé ailleurs : `ReglesTactiques.points_de_mouvement` lit le total, et c'est lui que le plateau joue.
##
## ⚠️ AUCUN CHIFFRE DU CATALOGUE N'EST RECOPIÉ ICI : la base d'une race et le modificateur d'une classe se LISENT sur
## leurs définitions, et l'essai confronte ce qu'il a posé à ce que la fiche répond. Une race ou une classe retouchée
## par l'auteur ne le fait donc pas rougir — c'est la règle de tous les essais de ce projet.
##
## ⚠️ LES DÉFINITIONS DU JEU SONT LUES, JAMAIS ÉCRITES : cet essai ne touche à aucun fichier de l'auteur.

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


## ⚠️ UNE FICHE MONTÉE ICI, jamais lue dans les ressources de l'auteur : son nom, ses points de vie, sa race et sa
## classe sont posés par l'essai. Tout ce qu'elle vaut ensuite se LIT sur les définitions du jeu.
func _une_fiche(race: GameConstants.Races, classe: GameConstants.Classes) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Le marcheur de l'essai"
	fiche.pv_max = 20
	fiche.pv_actuels = 20
	fiche.race = race
	fiche.classe = classe
	return fiche


## ⭐⭐⭐ LA PREMIÈRE RACE QUI A UNE DÉFINITION DANS LE JEU, trouvée par sa seule PRÉSENCE — jamais par son nom ni par son
## identifiant. C'est la règle des essais de ce projet, et elle vaut ici pour la même raison : une race ajoutée, renommée
## ou retirée par l'auteur ne doit pas casser cet essai, seulement le nourrir.
func _une_race_definie() -> GameConstants.Races:
	for cle in GameConstants.Races.keys():
		var id: int = int(GameConstants.Races[cle])
		if DefinitionsPersonnage.get_race(id) != null:
			return id as GameConstants.Races
	return GameConstants.Races.ALL


## ⭐⭐ LA PREMIÈRE CLASSE QUI A UNE DÉFINITION, même règle — et `ALL` quand le jeu n'en a aucune.
func _une_classe_definie() -> GameConstants.Classes:
	for cle in GameConstants.Classes.keys():
		var id: int = int(GameConstants.Classes[cle])
		if DefinitionsPersonnage.get_classe(id) != null:
			return id as GameConstants.Classes
	return GameConstants.Classes.ALL


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ LES TROIS SOURCES, DANS L'ORDRE — c'est LA demande de l'auteur, et c'est la seule chose qui décide du pas.
func test_le_pas_vient_de_la_race_puis_de_la_classe_puis_des_objets() -> void:
	_debut("Le pas : la base de la race, le modificateur de la classe, le bonus des objets")

	var race := _une_race_definie()
	var classe := _une_classe_definie()
	_verifier(race != GameConstants.Races.ALL, "Le jeu a au moins une race définie")
	_verifier(classe != GameConstants.Classes.ALL, "Le jeu a au moins une classe définie")
	if race == GameConstants.Races.ALL or classe == GameConstants.Classes.ALL:
		_fin("Le pas : la base de la race, le modificateur de la classe, le bonus des objets")
		return

	var def_race: DefinitionRace = DefinitionsPersonnage.get_race(race)
	var def_classe: DefinitionClasse = DefinitionsPersonnage.get_classe(classe)
	var fiche := _une_fiche(race, classe)

	# ⚠️⚠️ LES DEUX VALEURS SE LISENT SUR LEURS DÉFINITIONS, jamais recopiées : c'est le même contrat que partout
	# ailleurs dans ce projet, et une race qui passe de 6 à 8 ne fait pas rougir cet essai.
	var attendu: int = def_race.deplacement_base + def_classe.modificateur_deplacement
	_egal(
		fiche.get_vitesse_cases_totale(), attendu,
		"Le pas = base de la race + modificateur de la classe"
	)

	# ⭐⭐ ET LES OBJETS ARRIVENT PAR LA MÊME PORTE QUE LES EFFETS : `get_stat_totale("vitesse_cases")`. On pose donc un
	# objet monté ici, avec un bonus quelconque, et le total doit gagner EXACTEMENT ce bonus.
	#
	# ⚠️⚠️ UN OBJET SE PORTE PAR SON TYPE ET SON EMPLACEMENT (`FicheEntite.equiper_item` refuse un objet sans
	# emplacement — « Cet objet ne peut pas être équipé ») : on lui donne donc les deux, comme à n'importe quelle pièce
	# du jeu. C'est mesuré, pas deviné : sans ces deux lignes, l'essai a vu le bonus ne PAS arriver.
	var botte := FicheItem.new()
	botte.nom = "La botte d'essai"
	botte.type = GameConstants.TypeItem.ARME
	botte.emplacement = GameConstants.SlotType.MAIN_D
	var bonus := 2
	botte.modificateur_deplacement = bonus
	# ⚠️ L'OBJET DOIT ÊTRE AU SAC AVANT D'ÊTRE PORTÉ : `equiper_item` le retire du sac (c'est la règle du projet).
	fiche.inventaire.append(botte)
	var pose: Dictionary = fiche.equiper_item(botte)
	_verifier(bool(pose.get("succes", false)), "La botte d'essai se porte (%s)" % str(pose.get("message", "")))
	_egal(
		fiche.get_vitesse_cases_totale(), attendu + bonus,
		"…et le pas gagne exactement leur bonus"
	)

	# ⚠️ ET LE PLATEAU LIT CE MÊME CHIFFRE : c'est lui qui décide combien de cases un tour autorise. Sans cette ligne,
	# l'essai prouverait la fiche et pas le jeu.
	_egal(
		ReglesTactiques.points_de_mouvement(fiche), attendu + bonus,
		"Le plateau joue ce total, ni un autre"
	)

	_fin("Le pas : la base de la race, le modificateur de la classe, le bonus des objets")


## ⚠️⚠️ UNE FICHE SANS RACE GARDE LE PAS DU JEU : « 0 = je ne dis rien », et c'est ce qui fait qu'un monstre bâti à la
## main, ou une fiche d'avant ce chantier, ne bouge pas d'une case. Le chiffre se lit sur la CONSTANTE, jamais recopié.
func test_sans_race_le_pas_reste_celui_du_jeu() -> void:
	_debut("Sans race, le pas reste celui du jeu")

	var fiche := _une_fiche(GameConstants.Races.ALL, GameConstants.Classes.ALL)
	_egal(
		fiche.get_vitesse_cases_totale(), GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT,
		"Un pas sans race ni classe est celui du jeu"
	)
	_egal(
		ReglesTactiques.points_de_mouvement(fiche), GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT,
		"…et le plateau le lit tel quel"
	)

	_fin("Sans race, le pas reste celui du jeu")


## ⭐⭐ LE SPÉCIFIQUE PRIME SUR LE GÉNÉRAL, comme partout dans ce projet : une fiche qui déclare SA vitesse en cases (un
## monstre du compendium, un personnage taillé à la main) parle AVANT sa race. C'est ce qui garde intact tout ce qui
## existait avant ce chantier.
func test_une_fiche_qui_declare_sa_vitesse_parle_avant_sa_race() -> void:
	_debut("Une fiche qui déclare sa vitesse parle avant sa race")

	var race := _une_race_definie()
	var classe := _une_classe_definie()
	if race == GameConstants.Races.ALL or classe == GameConstants.Classes.ALL:
		echecs.append("Le jeu n'a pas de race ou de classe définie : rien à éprouver")
		_fin("Une fiche qui déclare sa vitesse parle avant sa race")
		return

	var def_race: DefinitionRace = DefinitionsPersonnage.get_race(race)
	var def_classe: DefinitionClasse = DefinitionsPersonnage.get_classe(classe)
	var fiche := _une_fiche(race, classe)
	# ⚠️ UNE VITESSE DIFFÉRENTE DE CELLE DE SA RACE, et DÉDUITE d'elle : si les deux valeurs tombaient par hasard sur
	# le même nombre, l'essai ne prouverait plus rien.
	fiche.vitesse_cases = float(def_race.deplacement_base + 3)
	_egal(
		fiche.get_vitesse_cases_totale(), int(fiche.vitesse_cases) + def_classe.modificateur_deplacement,
		"La vitesse déclarée par la fiche remplace celle de sa race"
	)

	_fin("Une fiche qui déclare sa vitesse parle avant sa race")
