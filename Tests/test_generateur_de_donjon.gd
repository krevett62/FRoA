extends Node

## LE GÉNÉRATEUR DE DONJON / CAVERNE (Engine/region/generateur_de_donjon.gd) ET SON BRANCHEMENT DANS
## L'ÉDITEUR DE CARTES.
##
## ⚠️ AUCUN ESSAI NE RECOPIE UNE VALEUR DU CATALOGUE : les codes se lisent sur `CodesDonjon`, les
## algorithmes sur `GenerateurDeDonjon.ALGORITHMES`, les bornes sur le générateur. Les seules valeurs
## écrites ici sont la graine et le nom du niveau d'essai.
## ⚠️⚠️ RIEN ICI N'ÉCRIT DANS `res://Resources/` : le niveau d'essai naît dans `user://test_tmp/`.

const CHEMIN_ECRAN: String = "res://Scenes/Editor/map_creator.tscn"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/generateur_de_donjon"
## Les quatre décalages des sens de regard du donjon : 0 Nord, 1 Est, 2 Sud, 3 Ouest.
const PAS_DES_SENS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
]

var echecs: Array[String] = []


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


## L'étage d'essai porte la grille générée (aucun fichier touché).
func _etage_de(resultat: Dictionary) -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.carte_grille.assign(resultat["grille"])
	return etage


## Toutes les cases praticables (tout ce qui n'est pas un mur de `CodesDonjon`) joignables depuis
## `depart` en quatre-voisines, relues sur l'étage comme le jeu les lit.
func _cases_joignables(etage: DonjonEtage, depart: Vector2i) -> Dictionary:
	var vues := {}
	if etage.est_mur(depart):
		return vues
	var file: Array[Vector2i] = [depart]
	vues[depart] = true
	while not file.is_empty():
		var courante: Vector2i = file.pop_front()
		for delta in PAS_DES_SENS:
			var voisine := courante + delta
			if vues.has(voisine):
				continue
			if voisine.x < 0 or voisine.y < 0 or voisine.x >= etage.get_largeur() or voisine.y >= etage.get_hauteur():
				continue
			if etage.est_mur(voisine):
				continue
			vues[voisine] = true
			file.append(voisine)
	return vues


## Un code de la grille générée : mur, sol, sortie ou escalier descendant — rien d'autre.
func _code_connu(code: String) -> bool:
	return CodesDonjon.est_mur(code) \
		or code == CodesDonjon.SOL \
		or CodesDonjon.est_de_famille(code, CodesDonjon.SORTIE) \
		or CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS)


## Vérifie qu'une carte générée est jouable : lignes régulières, codes connus, bordure de murs, une
## seule SORTIE (sur l'arrivée), un sens d'arrivée ouvert, tout le sol atteignable, un escalier
## descendant quand le sol fait plus d'une case.
func _verifier_la_carte(resultat: Dictionary, largeur: int, hauteur: int, contexte: String) -> void:
	_verifier(not resultat.is_empty(), "%s : le générateur rend une carte" % contexte)
	if resultat.is_empty():
		return
	var etage := _etage_de(resultat)
	_egal(etage.get_largeur(), largeur, "%s : la carte a la largeur demandée" % contexte)
	_egal(etage.get_hauteur(), hauteur, "%s : la carte a la hauteur demandée" % contexte)
	var nombre_de_sorties := 0
	var nombre_d_escaliers := 0
	var nombre_de_sols := 0
	for y in etage.get_hauteur():
		for x in etage.get_largeur():
			var coord := Vector2i(x, y)
			var code := etage.get_code_case(coord)
			_verifier(_code_connu(code), "%s : le code %s de %s est un code connu" % [contexte, code, str(coord)])
			var sur_la_bordure := x == 0 or y == 0 or x == etage.get_largeur() - 1 or y == etage.get_hauteur() - 1
			if sur_la_bordure:
				_verifier(
					CodesDonjon.est_mur(code),
					"%s : la bordure de la carte est entièrement un mur (reproche en %s)" % [contexte, str(coord)]
				)
			if CodesDonjon.est_mur(code):
				continue
			nombre_de_sols += 1
			if CodesDonjon.est_de_famille(code, CodesDonjon.SORTIE):
				nombre_de_sorties += 1
			if CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS):
				nombre_d_escaliers += 1
	_egal(nombre_de_sorties, 1, "%s : la carte porte exactement une sortie" % contexte)
	var arrivee: Vector2i = resultat["arrivee"]
	_verifier(
		CodesDonjon.est_de_famille(etage.get_code_case(arrivee), CodesDonjon.SORTIE),
		"%s : la case d'arrivée porte la sortie" % contexte
	)
	var direction: int = int(resultat["direction"])
	_verifier(direction >= 0 and direction < PAS_DES_SENS.size(), "%s : le sens d'arrivée est un des quatre" % contexte)
	var devant := arrivee + PAS_DES_SENS[direction]
	_verifier(not etage.est_mur(devant), "%s : le regard d'arrivée donne sur une case praticable" % contexte)
	_egal(
		_cases_joignables(etage, arrivee).size(), nombre_de_sols,
		"%s : tout le sol de la carte est atteignable depuis l'arrivée" % contexte
	)
	if nombre_de_sols > 1:
		_egal(nombre_d_escaliers, 1, "%s : la carte porte un escalier descendant" % contexte)


func test_chaque_algorithme_produit_une_carte_jouable() -> void:
	_debut("Chaque algorithme produit une carte jouable")
	for entree in GenerateurDeDonjon.ALGORITHMES:
		var algorithme := int(entree["id"])
		var resultat := GenerateurDeDonjon.generer(
			algorithme, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, 12345
		)
		_verifier_la_carte(
			resultat, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE,
			GenerateurDeDonjon.nom_de(algorithme)
		)
	_fin("Chaque algorithme produit une carte jouable")


func test_une_petite_grille_reste_dans_les_bornes() -> void:
	_debut("Une grille plus petite que le minimum est ramenée dans les bornes")
	var resultat := GenerateurDeDonjon.generer(
		GenerateurDeDonjon.Algorithme.SALLES_ET_COULOIRS, 1, 1, 99
	)
	_verifier_la_carte(
		resultat, GenerateurDeDonjon.LARGEUR_MINIMALE, GenerateurDeDonjon.HAUTEUR_MINIMALE,
		"grille minuscule"
	)
	_fin("Une grille plus petite que le minimum est ramenée dans les bornes")


func test_la_graine_est_reproductible() -> void:
	_debut("La même graine redonne la même carte, une autre graine en donne une autre")
	for entree in GenerateurDeDonjon.ALGORITHMES:
		var algorithme := int(entree["id"])
		var nom := GenerateurDeDonjon.nom_de(algorithme)
		var a := GenerateurDeDonjon.generer(algorithme, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, 4242)
		var b := GenerateurDeDonjon.generer(algorithme, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, 4242)
		var c := GenerateurDeDonjon.generer(algorithme, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, 4243)
		_egal(b["grille"], a["grille"], "%s : la même graine redonne la même carte" % nom)
		_egal(int(b["graine"]), 4242, "%s : la graine demandée est rendue" % nom)
		_verifier(a["grille"] != c["grille"], "%s : une autre graine donne une autre carte" % nom)
	# Sans graine (0), le générateur en tire une et la rend : elle sert à redemander la carte.
	var au_hasard := GenerateurDeDonjon.generer(GenerateurDeDonjon.Algorithme.AUTOMATE_CELLULAIRE, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, 0)
	_verifier(int(au_hasard.get("graine", 0)) > 0, "Une graine au hasard est tirée quand on n'en donne pas")
	var rejouee := GenerateurDeDonjon.generer(GenerateurDeDonjon.Algorithme.AUTOMATE_CELLULAIRE, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, int(au_hasard["graine"]))
	_egal(rejouee["grille"], au_hasard["grille"], "La graine rendue permet de redemander la même carte")
	_fin("La même graine redonne la même carte, une autre graine en donne une autre")


func test_les_parametres_sont_bornes_et_par_defaut_identiques() -> void:
	_debut("Chaque algorithme a ses réglages, bornés, et leurs défauts gardent la carte")
	for entree in GenerateurDeDonjon.ALGORITHMES:
		var algorithme := int(entree["id"])
		var nom := GenerateurDeDonjon.nom_de(algorithme)
		var definitions := GenerateurDeDonjon.parametres_de(algorithme)
		_verifier(not definitions.is_empty(), "%s : l'algorithme déclare ses réglages" % nom)
		var defauts := GenerateurDeDonjon.parametres_par_defaut(algorithme)
		for definition in definitions:
			var cle := str(definition["cle"])
			_verifier(defauts.has(cle), "%s : le réglage %s a un défaut" % [nom, cle])
			var trop_bas: Dictionary = {cle: int(definition["min"]) - 1000}
			_egal(
				int(GenerateurDeDonjon.normaliser_les_parametres(algorithme, trop_bas)[cle]),
				int(definition["min"]),
				"%s : %s est ramené à son minimum" % [nom, cle]
			)
			var trop_haut: Dictionary = {cle: int(definition["max"]) + 1000}
			_egal(
				int(GenerateurDeDonjon.normaliser_les_parametres(algorithme, trop_haut)[cle]),
				int(definition["max"]),
				"%s : %s est ramené à son maximum" % [nom, cle]
			)
		# Un réglage inconnu est ignoré, et l'absence de dictionnaire redonne exactement la carte d'avant.
		var inconnu := GenerateurDeDonjon.normaliser_les_parametres(algorithme, {"reglage_qui_n_existe_pas": 123})
		_egal(inconnu, defauts, "%s : un réglage inconnu ne trouble pas les défauts" % nom)
		var sans := GenerateurDeDonjon.generer(
			algorithme, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, 4242
		)
		var avec := GenerateurDeDonjon.generer(
			algorithme, GenerateurDeDonjon.LARGEUR_PROPOSEE, GenerateurDeDonjon.HAUTEUR_PROPOSEE, 4242, defauts
		)
		_egal(avec["grille"], sans["grille"], "%s : les défauts redonnent la carte sans réglages" % nom)
	_fin("Chaque algorithme a ses réglages, bornés, et leurs défauts gardent la carte")


func test_chaque_reglage_change_la_carte() -> void:
	_debut("Chaque réglage agit vraiment sur la carte générée")
	var largeur := 31
	var hauteur := 21
	var graine := 54321
	for entree in GenerateurDeDonjon.ALGORITHMES:
		var algorithme := int(entree["id"])
		var nom := GenerateurDeDonjon.nom_de(algorithme)
		var defauts := GenerateurDeDonjon.parametres_par_defaut(algorithme)
		var reference := GenerateurDeDonjon.generer(algorithme, largeur, hauteur, graine, defauts)
		_verifier_la_carte(reference, largeur, hauteur, "%s (défauts)" % nom)
		for definition in GenerateurDeDonjon.parametres_de(algorithme):
			var cle := str(definition["cle"])
			var change := false
			for extremite in [definition["min"], definition["max"]]:
				var reglages: Dictionary = defauts.duplicate()
				reglages[cle] = int(extremite)
				var resultat := GenerateurDeDonjon.generer(algorithme, largeur, hauteur, graine, reglages)
				_verifier_la_carte(resultat, largeur, hauteur, "%s — %s=%s" % [nom, cle, str(extremite)])
				if not resultat.is_empty() and resultat["grille"] != reference["grille"]:
					change = true
			_verifier(change, "%s : le réglage « %s » change la carte" % [nom, cle])
	_fin("Chaque réglage agit vraiment sur la carte générée")


func test_l_editeur_genere_dans_l_etage_ouvert() -> void:
	_debut("L'éditeur de cartes génère dans l'étage ouvert")
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeCarte
	add_child(ecran)
	ecran.dossier_des_rencontres = DOSSIER_DES_ESSAIS
	# Le dossier d'essai est à nous : on efface le niveau laissé par un essai précédent, s'il existe.
	var chemin_d_essai := DOSSIER_DES_ESSAIS.path_join("essai_generation.tres")
	if FileAccess.file_exists(chemin_d_essai):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(chemin_d_essai))
	var erreur := ecran.nouveau("essai_generation", DOSSIER_DES_ESSAIS)
	_egal(erreur, OK, "Le niveau d'essai se fabrique dans le dossier d'essai")
	var etage := ecran.etage()
	_verifier(etage != null, "L'étage d'essai est ouvert")
	if etage == null:
		ecran.free()
		_fin("L'éditeur de cartes génère dans l'étage ouvert")
		return
	# Des restes sur l'ancienne grille : la génération doit les effacer (leurs coordonnées ne désignent plus rien).
	etage.evenements_cases[Vector2i(1, 1)] = {"type": "PIEGE"}
	etage.zones_rencontres[Vector2i(1, 1)] = 0
	etage.rencontres_fixes[Vector2i(1, 1)] = {}
	etage.connexions_cases[Vector2i(1, 1)] = []
	var largeur := GenerateurDeDonjon.LARGEUR_PROPOSEE
	var hauteur := GenerateurDeDonjon.HAUTEUR_PROPOSEE
	var graine := 777
	var ok := ecran.generer(GenerateurDeDonjon.Algorithme.SALLES_ET_COULOIRS, largeur, hauteur, graine)
	_verifier(ok, "« generer » accepte la demande sur un étage ouvert")
	_verifier_la_carte(
		{"grille": etage.carte_grille, "arrivee": etage.position_arrivee_defaut, "direction": etage.direction_arrivee_defaut},
		largeur, hauteur, "éditeur"
	)
	_verifier(ecran.est_modifie(), "La génération marque l'étage comme modifié")
	_verifier(etage.evenements_cases.is_empty(), "Les événements de cases de l'ancienne grille sont effacés")
	_verifier(etage.zones_rencontres.is_empty(), "Les zones de l'ancienne grille sont effacées")
	_verifier(etage.rencontres_fixes.is_empty(), "Les rencontres fixes de l'ancienne grille sont effacées")
	_verifier(etage.connexions_cases.is_empty(), "Les liaisons par case de l'ancienne grille sont effacées")
	# La même graine, redemandée dans le même étage, redonne la même carte.
	var premiere_grille: Array = etage.carte_grille.duplicate()
	ecran.generer(GenerateurDeDonjon.Algorithme.SALLES_ET_COULOIRS, largeur, hauteur, graine)
	_egal(etage.carte_grille, premiere_grille, "Deux générations de même graine donnent la même carte dans l'éditeur")
	# Les réglages de l'algorithme passent par l'éditeur jusqu'au générateur, sans être perdus en route.
	var reglages: Dictionary = {
		"salles": 4, "taille_salles": 150, "boucles": 0,
	}
	var attendu := GenerateurDeDonjon.generer(
		GenerateurDeDonjon.Algorithme.SALLES_ET_COULOIRS, largeur, hauteur, graine, reglages
	)
	_verifier(
		ecran.generer(GenerateurDeDonjon.Algorithme.SALLES_ET_COULOIRS, largeur, hauteur, graine, reglages),
		"« generer » accepte les réglages de l'algorithme"
	)
	_egal(
		etage.carte_grille, attendu["grille"],
		"L'éditeur transmet les réglages au générateur (même carte qu'un appel direct)"
	)
	ecran.free()
	_fin("L'éditeur de cartes génère dans l'étage ouvert")
