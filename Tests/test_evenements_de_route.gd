extends Node

## ⭐⭐⭐ LES ÉVÉNEMENTS DE « ROUTE CALME » — demande de l'auteur (7 déc. 2026) : « des évènements "automatiques"
## de voyage quand la route est calme : tirage au hasard entre cueillette, chasse, trouvaille mineure, plantes
## médicinales… quand il ne se passe rien sur une étape (aucun évènement), on tire un élément de cette table au
## hasard auquel on associe une compétence. Le jet réussi, on gagne une ressource ; le jet raté, l'évènement
## reste silencieux (la route est calme...). Un seul jet par étape, on prend le meilleur de l'équipe active. »
##
## ⭐⭐⭐ DEPUIS LE 22 DÉC. 2026, LA TABLE N'EST PLUS UNE CONSTANTE DU CODE : ce sont des `EvenementVoyage`
## rangés dans `Resources/EvenementsVoyage/<jeu>/Minor` (les événements automatiques sont dans `Major`), et
## c'est le dossier déclaré par la partie qui les choisit (`ConfigurationPartie.dossier_evenements_voyage`).
##
## Deux choses sont éprouvées ici, et rien d'autre :
##   • LA TABLE EST UNE DONNÉE DE L'AUTEUR (EvenementsVoyage.get_mineurs()) : on vérifie qu'elle est
##     COHÉRENTE — une compétence qui n'existe pas au catalogue, un objet introuvable, un DD manquant sont
##     des fautes de frappe, et un test est exactement fait pour les attraper. Aucun de ses chiffres n'est
##     recopié ici : la table est LUE.
##   • LA LOI est éprouvée avec une table à soi (le paramètre `evenements` de
##     Voyage.tirer_evenement_de_route_calme), pour être déterministe : un gain exact, un silence exact.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	# Le dossier des événements vient de la CONFIGURATION DU PROJET : on repart du socle, comme au démarrage.
	SocleDuProjet.rendre()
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


## Un membre de test, bien vivant. Les caractéristiques se règlent pour désigner un spécialiste : c'est ce
## que le groupe envoie (voir Fouille.get_meilleur_pour, qui lit le SCORE du système).
func _membre(nom_membre: String, sagesse: int = 10, intelligence: int = 10) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_membre
	perso.pv_max = 30
	perso.pv_actuels = 30
	perso.constitution = 12
	perso.sagesse = sagesse
	perso.intelligence = intelligence
	return perso


## Un événement de route calme monté par le test : c'est la même fiche que les `.tres` de `Minor/`.
func _entree(
		id: String, nom: String, competences: Array, dd: int, gain: Dictionary, poids: int = 10
) -> EvenementVoyage:
	var evenement := EvenementVoyage.new()
	evenement.id = id
	evenement.nom = nom
	evenement.texte = "Texte de %s." % nom
	var liste: Array[String] = []
	for competence in competences:
		liste.append(str(competence))
	evenement.competences = liste
	evenement.dd = dd
	evenement.gain = gain
	evenement.poids = poids
	return evenement


func _sans_doublon(valeurs: Array[EvenementVoyage]) -> Array[EvenementVoyage]:
	var uniques: Array[EvenementVoyage] = []
	for valeur in valeurs:
		if not uniques.has(valeur):
			uniques.append(valeur)
	return uniques


## Nettoie le dossier d'essai des événements (jamais en dehors de `user://test_tmp/`).
func _nettoyer_dossier(dossier: String) -> void:
	for sous_dossier in ["Major", "Minor"]:
		var chemin := dossier.path_join(sous_dossier)
		if not DirAccess.dir_exists_absolute(chemin):
			continue
		for fichier in DirAccess.get_files_at(chemin):
			DirAccess.remove_absolute(chemin.path_join(fichier))
		DirAccess.remove_absolute(chemin)
	if DirAccess.dir_exists_absolute(dossier):
		DirAccess.remove_absolute(dossier)


## ==============================================================================
## 1. LA TABLE DE L'AUTEUR EST COHÉRENTE
## ==============================================================================

func test_la_table_de_l_auteur_est_coherente() -> void:
	_debut("La table des événements de route est cohérente")
	var table := EvenementsVoyage.get_mineurs()
	var majeurs := EvenementsVoyage.get_majeurs()
	_verifier(not table.is_empty(), "La table des événements de route n'est pas vide")
	_verifier(not majeurs.is_empty(), "Le dossier des événements automatiques n'est pas vide")
	print("table : %d événement(s) de route calme, %d événement(s) automatique(s)" % [table.size(), majeurs.size()])

	for evenement in table:
		var ou := "« %s »" % evenement.id
		_verifier(not evenement.id.is_empty(), "%s a un identifiant" % ou)
		_verifier(not evenement.nom.is_empty(), "%s a un nom" % ou)
		_verifier(not evenement.texte.is_empty(), "%s a un texte" % ou)
		_verifier(evenement.dd > 0, "%s a une difficulté (%d)" % [ou, evenement.dd])
		_verifier(evenement.poids >= 0, "%s a un poids valide (%d)" % [ou, evenement.poids])

		# ⚠️ LA COMPÉTENCE DOIT EXISTER AU CATALOGUE : « connaissance » au lieu de « connaissances » est
		# exactement la faute de frappe qu'on vient chercher ici — sinon l'événement ne se joue jamais.
		_verifier(not evenement.competences.is_empty(), "%s nomme au moins une compétence" % ou)
		for competence in evenement.competences:
			_verifier(
				Competences.existe(competence),
				"%s : la compétence « %s » existe au catalogue (%s)" % [
					ou, competence, GameConstants.get_nom_competence(competence)
				]
			)

		# LE GAIN : une ressource connue, un objet qui se résout, ou de l'or. Sans gain, l'entrée est une
		# saynète — c'est permis, mais alors elle ne doit rien annoncer.
		var gain: Dictionary = evenement.gain
		if gain.has("ressource"):
			var cle := str(gain["ressource"])
			_verifier(
				Ressources.existe(cle),
				"%s : la ressource « %s » existe (%s)" % [ou, cle, Ressources.get_nom(cle)]
			)
		if gain.has("objet"):
			var id_objet := str(gain["objet"])
			_verifier(
				CatalogueObjets.existe(id_objet),
				"%s : l'objet « %s » se trouve au catalogue" % [ou, id_objet]
			)
		if gain.has("or"):
			_verifier(
				DiceUtils.get_value(str(gain["or"])) >= 0,
				"%s : la formule d'or « %s » se lit" % [ou, str(gain["or"])]
			)
		if not gain.is_empty():
			_verifier(
				gain.has("ressource") or gain.has("objet") or gain.has("or"),
				"%s : le gain se dit en ressource, en objet ou en or (obtenu : %s)" % [ou, str(gain)]
			)

	# Les événements automatiques (Major) suivent la même exigence d'identité et de texte.
	for evenement in majeurs:
		_verifier(not evenement.id.is_empty(), "Un événement majeur a un identifiant")
		_verifier(not evenement.nom.is_empty(), "L'événement majeur « %s » a un nom" % evenement.id)
		_verifier(not evenement.texte.is_empty(), "L'événement majeur « %s » a un texte" % evenement.id)

	print("compétences citées : ", _toutes_les_competences(table))
	_fin("La table des événements de route est cohérente")


func _toutes_les_competences(table: Array[EvenementVoyage]) -> String:
	var vues := PackedStringArray()
	for evenement in table:
		for competence in evenement.competences:
			if not vues.has(str(competence)):
				vues.append(str(competence))
	return " · ".join(vues)


## ==============================================================================
## 1 bis. LE DOSSIER VIENT DE LA CONFIGURATION (FILTRAGE PAR JEU)
## ==============================================================================

func test_le_dossier_des_evenements_vient_de_la_configuration() -> void:
	_debut("Le dossier d'événements de la partie choisit les événements lus")
	const DOSSIER_ESSAI := "user://test_tmp/evenements_voyage_essai"
	_nettoyer_dossier(DOSSIER_ESSAI)
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI.path_join("Major"))
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI.path_join("Minor"))

	var mineur := _entree("essai_mineur", "Essai mineur", ["survie"], 10, {"ressource": str(Ressources.get_ids()[0]), "formule": "1"})
	var majeur := EvenementVoyage.new()
	majeur.id = "essai_majeur"
	majeur.nom = "Essai majeur"
	majeur.texte = "Un texte d'essai."
	var ecriture_ok := (
		ResourceSaver.save(mineur, DOSSIER_ESSAI.path_join("Minor/essai_mineur.tres")) == OK
		and ResourceSaver.save(majeur, DOSSIER_ESSAI.path_join("Major/essai_majeur.tres")) == OK
	)
	_verifier(ecriture_ok, "Les deux événements d'essai s'écrivent dans le dossier temporaire")

	var copie := ConfigurationPartie.get_active().duplicate() as ConfigurationPartie
	ConfigurationPartie.active = copie
	copie.dossier_evenements_voyage = DOSSIER_ESSAI
	EvenementsVoyage.vider_le_cache()

	var mineurs := EvenementsVoyage.get_mineurs()
	var majeurs := EvenementsVoyage.get_majeurs()
	_egal(mineurs.size(), 1, "Le dossier Minor de la partie fait la table de route calme")
	_egal(majeurs.size(), 1, "Le dossier Major de la partie fait la table des événements automatiques")
	if not mineurs.is_empty():
		_egal(mineurs[0].id, "essai_mineur", "…et c'est bien l'événement d'essai qui est lu")
	if not majeurs.is_empty():
		_egal(majeurs[0].id, "essai_majeur", "…de même pour le majeur")
	_verifier(EvenementsVoyage.get_par_id("essai_mineur") != null, "Un événement se retrouve par son identifiant dans le dossier lu")

	# Un dossier vide retombe sur le dossier d20 du projet (aucun repli en code sur d'anciennes tables).
	copie.dossier_evenements_voyage = ""
	EvenementsVoyage.vider_le_cache()
	_egal(EvenementsVoyage.get_dossier(), EvenementsVoyage.DOSSIER_DEFAUT, "VIDE = le dossier d20 du projet")
	_verifier(not EvenementsVoyage.get_mineurs().is_empty(), "…et ses événements sont bien lus")

	_nettoyer_dossier(DOSSIER_ESSAI)
	SocleDuProjet.rendre()
	EvenementsVoyage.vider_le_cache()
	_fin("Le dossier d'événements de la partie choisit les événements lus")


## ==============================================================================
## 2. UNE RÉUSSITE DONNE EXACTEMENT CE QUE LA LIGNE ANNONCE
## ==============================================================================

func test_une_reussite_donne_ce_que_la_ligne_annonce() -> void:
	_debut("Une réussite donne exactement ce que la ligne annonce")
	var equipe: Array[FicheEntite] = [_membre("Guerrier1", 20, 10), _membre("Mage1", 10, 20)]
	var regles := GameState.get_regles()
	var ressource := str(Ressources.get_ids()[0])

	# ⚠️ UNE DIFFICULTÉ TRÈS BASSE POUR ÊTRE SÛR DE RÉUSSIR (un dé peut toujours donner 1 : on essaie
	# plusieurs fois, et on vérifie les INVARIANTS de chaque réussite — c'est cela qui compte).
	var table: Array[EvenementVoyage] = [
		_entree("toujours", "Toujours", ["survie"], -50, {"ressource": ressource, "formule": "2"}),
	]
	var reussites := 0
	var quantite_vue := 0
	for _essai in range(200):
		var resultat := Voyage.tirer_evenement_de_route_calme(equipe, regles, table)
		if not resultat["reussi"]:
			continue
		reussites += 1
		quantite_vue = int((resultat["ressources"] as Dictionary).get(ressource, 0))
		_egal(quantite_vue, 2, "La formule « 2 » donne exactement 2")
		_verifier((resultat["objets"] as Array).is_empty(), "…et rien d'autre")
		_egal(int(resultat["or"]), 0, "…ni d'or")
		_verifier((resultat["logs"] as Array).size() >= 3, "Le journal raconte l'événement : %s" % str(resultat["logs"]))
		_verifier((resultat["qui"] as FicheEntite) != null, "Le journal peut NOMMER qui s'y est collé")
		_verifier(not str(resultat["competence"]).is_empty(), "La compétence jouée est connue")
		_verifier(int(resultat["dd"]) == -50, "La difficulté jouée est celle de la ligne")
		_verifier(resultat["resultat"] != null, "Le jet est rendu à l'appelant (détail compris)")
	_verifier(reussites > 0, "Avec une difficulté très basse, l'événement finit par réussir")
	print("réussites : %d / 200, gain : %d ressource(s)" % [reussites, quantite_vue])

	# ⭐ ET LE GAIN D'UN OBJET PASSE PAR LE CATALOGUE : c'est une COPIE qu'on reçoit, comme chez le marchand.
	# L'objet est PRIS au catalogue (jamais nommé en dur : l'auteur renomme et supprime comme il veut).
	var objets_du_catalogue := CatalogueObjets.get_tous()
	var objet: FicheItem = null
	for candidat in objets_du_catalogue:
		if candidat != null and not candidat.id.is_empty():
			objet = candidat
			break
	if objet != null:
		var table_objet: Array[EvenementVoyage] = [
			_entree("objet", "Objet", ["survie"], -50, {"objet": objet.id, "formule": "1"}),
		]
		var trouve := false
		for _essai in range(200):
			var resultat := Voyage.tirer_evenement_de_route_calme(equipe, regles, table_objet)
			if not resultat["reussi"]:
				continue
			trouve = true
			var objets: Array = resultat["objets"]
			_egal(objets.size(), 1, "La formule « 1 » donne un exemplaire")
			if not objets.is_empty():
				var recu: FicheItem = objets[0]
				_egal(recu.id, objet.id, "C'est bien l'objet nommé par la ligne")
				_verifier(recu != objet, "…et c'est une COPIE : le catalogue n'est pas donné au joueur")
			break
		_verifier(trouve, "Un objet annoncé finit par tomber")

	_fin("Une réussite donne exactement ce que la ligne annonce")


## ==============================================================================
## 3. UN ÉCHEC EST SILENCIEUX
## ==============================================================================

func test_un_echec_est_silencieux() -> void:
	_debut("Un échec ne dit rien et ne donne rien")
	var equipe: Array[FicheEntite] = [_membre("Guerrier1")]
	var regles := GameState.get_regles()
	var ressource := str(Ressources.get_ids()[0])
	var table: Array[EvenementVoyage] = [
		_entree("jamais", "Jamais", ["survie"], 9999, {"ressource": ressource, "formule": "1d6"}),
	]
	var echecs_vus := 0
	for _essai in range(200):
		var resultat := Voyage.tirer_evenement_de_route_calme(equipe, regles, table)
		if resultat["reussi"]:
			continue
		echecs_vus += 1
		# ⚠️⭐ LE CŒUR DE LA DEMANDE : « le jet raté, l'évènement reste silencieux (la route est calme...) ».
		_verifier(
			(resultat["logs"] as Array).is_empty(),
			"Un échec ne raconte RIEN (obtenu : %s)" % str(resultat["logs"])
		)
		_verifier((resultat["ressources"] as Dictionary).is_empty(), "Un échec ne donne aucune ressource")
		_verifier((resultat["objets"] as Array).is_empty(), "…ni aucun objet")
		_egal(int(resultat["or"]), 0, "…ni d'or")
	_verifier(echecs_vus > 0, "Avec une difficulté inatteignable, l'événement échoue")
	print("échecs silencieux : %d / 200" % echecs_vus)
	_fin("Un échec ne dit rien et ne donne rien")


## ==============================================================================
## 4. LE MEILLEUR DU GROUPE, ET UN SEUL JET
## ==============================================================================

func test_le_meilleur_du_groupe_y_va() -> void:
	_debut("C'est le meilleur du groupe qui tente, une seule fois")
	# Deux spécialistes : Saga (Sagesse) et Intello (Intelligence). L'événement accepte les deux compétences —
	# et c'est le MEILLEUR SCORE des deux qui tente.
	var saga := _membre("Saga", 20, 8)
	var intello := _membre("Intello", 8, 20)
	var equipe: Array[FicheEntite] = [saga, intello]
	var regles := GameState.get_regles()
	var ressource := str(Ressources.get_ids()[0])
	var table: Array[EvenementVoyage] = [
		_entree("mixte", "Mixte", ["survie", "connaissances"], -50, {"ressource": ressource, "formule": "1"}),
	]

	# ⭐ L'ATTENDU SE DÉDUIT DU SYSTÈME : c'est le score de Fouille qui désigne le spécialiste, et le test
	# demande au MÊME endroit qui est le meilleur — jamais un « c'est Saga » écrit à la main.
	var score_saga := Fouille.get_score_pour(saga, "survie", regles)
	var score_intello := Fouille.get_score_pour(intello, "connaissances", regles)
	var attendu: FicheEntite = saga if score_saga >= score_intello else intello
	print("scores — Saga (survie) : %d | Intello (connaissances) : %d → %s" % [
		score_saga, score_intello, attendu.nom
	])

	var choisis := {}
	for _essai in range(30):
		var resultat := Voyage.tirer_evenement_de_route_calme(equipe, regles, table)
		var qui: FicheEntite = resultat["qui"]
		if qui == null:
			continue
		choisis[qui.nom] = true
		# UN SEUL JET : un seul résultat, et la compétence jouée est l'une des deux annoncées.
		_verifier(resultat["resultat"] != null, "Un seul jet, et il est rendu")
		_verifier(
			["survie", "connaissances"].has(str(resultat["competence"])),
			"La compétence jouée est l'une des deux de la ligne (%s)" % str(resultat["competence"])
		)
	_egal(choisis.keys(), [attendu.nom], "C'est toujours le meilleur qui s'y colle (30 tirages)")

	# Plus personne debout : personne ne tente, et rien ne se dit.
	var morts: Array[FicheEntite] = [_membre("Tombé")]
	morts[0].pv_actuels = 0
	var rien := Voyage.tirer_evenement_de_route_calme(morts, regles, table)
	_verifier(not rien["reussi"], "Sans personne debout, il n'y a pas d'événement")
	_verifier((rien["logs"] as Array).is_empty(), "…et rien à raconter")
	_egal(rien["qui"], null, "…et personne qui tente")

	# Une table vide : rien non plus.
	var vide_table: Array[EvenementVoyage] = []
	var vide := Voyage.tirer_evenement_de_route_calme(equipe, regles, vide_table)
	_verifier(not vide["reussi"], "Une table vide ne donne rien")

	_fin("C'est le meilleur du groupe qui tente, une seule fois")


## ==============================================================================
## 5. LE TIRAGE PARCOURT TOUTE LA TABLE
## ==============================================================================

func test_le_tirage_parcourt_toute_la_table() -> void:
	_debut("Le tirage finit par passer par toutes les lignes")
	var equipe: Array[FicheEntite] = [_membre("Guerrier1", 20, 20)]
	var regles := GameState.get_regles()
	var ressource := str(Ressources.get_ids()[0])
	var noms := ["Alpha", "Beta", "Gamma"]
	var table: Array[EvenementVoyage] = []
	for nom in noms:
		# ⚠️ Difficulté très BASSE pour que le tirage se voie : un échec ne raconte rien, donc il ne
		# laisserait pas de trace à compter (c'est justement la règle).
		table.append(_entree(nom.to_lower(), nom, ["survie"], -50, {"ressource": ressource, "formule": "1"}))

	var vus := {}
	for _essai in range(120):
		var resultat := Voyage.tirer_evenement_de_route_calme(equipe, regles, table)
		if resultat["reussi"]:
			vus[str(resultat["nom"])] = true
	print("lignes vues : ", str(vus.keys()))
	for nom in noms:
		_verifier(vus.has(nom), "Le tirage finit par passer par « %s » (120 tirages)" % nom)
	_fin("Le tirage finit par passer par toutes les lignes")


## ⭐⭐ LE POIDS D'UNE LIGNE (demande de l'auteur, 10 déc. 2026 : « à part les évènements de route calme auxquels
## j'aimerais que tu rajoute un poids stp »). La LOI s'éprouve avec une table à soi — une ligne à poids nul ne
## sort jamais, celle qui pèse sort — et la table de l'auteur est LUE, jamais recopiée : on lui demande
## seulement que chaque événement porte un poids valide, sans dire lequel (c'est lui qui règle ses fréquences).
func test_le_poids_d_une_ligne() -> void:
	_debut("Le tirage des événements de route calme suit les poids")
	var equipe: Array[FicheEntite] = [_membre("Guerrier1", 20, 20)]
	var regles := GameState.get_regles()
	var ressource := str(Ressources.get_ids()[0])

	# Une table à moi : une ligne en réserve, une ligne qui pèse tout le reste.
	var reservee := _entree("reservee", "En réserve", ["survie"], -50, {"ressource": ressource, "formule": "1"}, 0)
	var pesante := _entree("pesante", "Toujours vue", ["survie"], -50, {"ressource": ressource, "formule": "1"}, 5)
	var table: Array[EvenementVoyage] = _sans_doublon([reservee, pesante])

	var vus := {}
	for _essai in range(80):
		var resultat := Voyage.tirer_evenement_de_route_calme(equipe, regles, table)
		if resultat["reussi"]:
			vus[str(resultat["id"])] = true
	_verifier(not vus.has("reservee"), "Une ligne à poids nul ne sort jamais (80 tirages)")
	_verifier(vus.has("pesante"), "…et celle qui pèse sort")

	# ⚠️ ET LA TABLE DE L'AUTEUR PORTE UN POIDS VALIDE SUR CHAQUE LIGNE : c'est ce qui lui permet de rendre une
	# ligne plus rare qu'une autre sans la retirer. On vérifie le MÉCANISME, jamais la valeur réglée.
	for evenement in EvenementsVoyage.get_mineurs():
		_verifier(evenement.poids >= 0, "La ligne « %s » de la table de l'auteur a un poids valide" % evenement.id)
	_fin("Le tirage des événements de route calme suit les poids")
