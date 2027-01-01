extends Node

## LES POINTS D'INTÉRÊT — le troisième type de lieu d'une région (valeur d'énuméré `SITE`).
##
## Demande de l'auteur, 7 déc. 2026 : « j'aimerais bien sur les cartes de région ajouter un nouveau type de
## site […] on le représenterait juste par une icône sur la map et je cherche tes idées pour les fonctions
## qu'on peut leur attribuer ». Nom retenu pour l'affichage : POINT D'INTÉRÊT.
##
## ⚠️ CE QU'ON VÉRIFIE ICI, et rien de plus : que le TYPE existe et se nomme, que l'ICÔNE suit le type, que
## la CARTE propose le verbe du lieu et ferme celui qui est épuisé, qu'une QUESTION précède le geste, que
## l'USAGE vit dans la PARTIE et non dans la fiche, que le GESTE passe bien par les effets des placeables, et
## qu'un lieu qui RÉCOLTE verse vraiment ce qu'il donne.
## ⭐⭐ ET LA RÈGLE DE CONSOMMATION, celle que l'auteur a tranchée : « consommer à la résolution (une tombe
## qu'on ne fouille pas de suite par peur du combat, puis sur laquelle on revient) ».
## La mécanique des effets elle-même est déjà gardée par `test_cases_donjon` : on ne la refait pas ici.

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


## Un GameState neutre : ces tests touchent à l'état de partie, ils n'ont rien à écrire chez le joueur.
## ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE, comme partout dans ce dossier : les sauvegardes, le fichier d'OPTIONS
## (le mode manuel s'y lit) et le dossier des RÉGIONS.
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test points d'intérêt"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## Un lieu d'essai : ces tests ne dépendent d'AUCUNE fiche du projet, seulement du TYPE et des ses champs.
func _site(id: String, type: int) -> FicheSite:
	var site := FicheSite.new()
	site.id = id
	site.nom = id
	site.type = type
	return site


## Une équipe jouable : une carte ne propose rien sans personne à jouer.
func _equipe() -> PartyData:
	var membre := FicheEntite.new()
	membre.nom = "Témoin"
	membre.pv_max = 20
	membre.pv_actuels = 20
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	return equipe


## La carte, ajoutée à l'arbre : c'est un écran, on l'interroge par ses nœuds et ses fonctions.
func _carte() -> Node:
	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	return carte


## ⭐⭐⭐ LE BOUTON D'ACTION DE LA CARTE — UN SEUL BOUTON POUR LES DEUX GESTES (voir
## worldmap._etat_du_bouton_d_action) : il dit « Explorer » ou le verbe du lieu, « Entrer dans … » quand l'équipe
## est dessus, et « Voyager vers … » quand la cible est ailleurs.
func _bouton_entrer(carte: Node) -> Button:
	return carte.find_child("BtnAction", true, false) as Button


## ==============================================================================
## L'ÉPREUVE D'UN LIEU — « Répondre oui à la question testera la capacité ou la compétence réglée »
## ==============================================================================
## Demande de l'auteur, 10 déc. 2026 : « pour les sites (points d'intérêt), ajouter un champ caractéristique un
## champ compétence et un champ difficulté. Répondre oui à la question testera la capacité ou la compétence
## réglée -> réussite on résoud le site comme prévu / échec -> on insère un évènement d'échec et un bool
## "désactive le site" », et, sur sa tombe : « échec on subit un peu de fatigue ou de faibles dégâts sur la
## personne qui a effectué le test (laisser le choix ici plutôt que de tester uniquement le meilleur !) mais
## cela ne "désactive" pas le site on peut retenter ».
##
## ⚠️⚠️ CES TESTS SONT EN d20, ET C'EST OBLIGATOIRE : une difficulté de 1000 échoue toujours et une de 1
## réussit toujours sur 1d20 + modificateur, alors que le d100 joue un SEUIL de pourcentage (borné entre 5 et
## 95) où l'on ne peut rien affirmer sans dé. Le hasard n'a donc aucune part ici : c'est le système qui est
## déterministe par construction, pas les dés.

## Un lieu qui demande une ÉPREUVE de caractéristique, à la difficulté donnée.
func _lieu_a_epreuve(id: String, difficulte: int) -> FicheSite:
	var lieu := _site(id, GameConstants.TYPE_SITE.SITE)
	lieu.texte_action = "Voulez-vous desceller ?"
	lieu.caracteristique = GameConstants.Abilities.STRENGTH
	lieu.difficulte = difficulte
	return lieu


## Un personnage présent, avec des PV à perdre.
func _temoin(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.force = 18
	perso.pv_max = 30
	perso.pv_actuels = 30
	return perso


## Un événement d'échec qui fait MAL, et à TOUTE la troupe : c'est exprès — un échec doit malgré tout tomber
## sur le seul personnage qui a tenté, même contre un événement écrit pour tout le monde (`cible = ALL`).
## ⚠️ On ne vérifie jamais le MONTANT (il est tiré au dé) : qu'il ait mal, et QUI a mal.
func _echec_qui_blesse() -> EvenementVoyage:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = "1d4"
	var evenement := EvenementVoyage.new()
	evenement.id = "echec_d_essai"
	evenement.nom = "Éboulement"
	evenement.texte = "La pierre cède sous vos doigts."
	evenement.cible = GameConstants.Target.ALL
	evenement.effets = [effet] as Array[EffetCapacite]
	return evenement


func test_l_epreuve_se_lit_sur_la_fiche() -> void:
	_debut("L'épreuve d'un lieu se lit sur sa fiche, et rien ne change pour les autres")
	_isoler_sauvegardes()

	# Un lieu ordinaire n'a AUCUNE épreuve : c'est le cas de tous les lieux déjà écrits.
	var ordinaire := _site("ordinaire", GameConstants.TYPE_SITE.SITE)
	_verifier(not ordinaire.a_un_test(), "Un lieu sans difficulté ne teste rien")
	_egal(ordinaire.get_nom_du_test(), "", "…et n'a rien à annoncer")

	# ⚠️ UNE DIFFICULTÉ À 0 = PAS D'ÉPREUVE, même si des champs traînent : c'est ce qui protège un lieu
	# qu'on n'a pas fini de régler.
	ordinaire.caracteristique = GameConstants.Abilities.STRENGTH
	_verifier(not ordinaire.a_un_test(), "Une caractéristique réglée mais une difficulté à 0 ne teste rien")

	# La caractéristique seule suffit, elle est nommée par le CATALOGUE (jamais par un mot écrit ici).
	var epreuve := _lieu_a_epreuve("epreuve", 15)
	_verifier(epreuve.a_un_test(), "Une difficulté et une caractéristique : le lieu teste")
	_egal(
		epreuve.get_nom_du_test(),
		GameConstants.get_nom_caracteristique(FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.STRENGTH)),
		"Son nom est celui de la caractéristique"
	)

	# ⭐ LA COMPÉTENCE PRIME : c'est elle qui est jouée quand les deux sont réglées.
	var competence := str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else ""
	_verifier(not competence.is_empty(), "Le catalogue des compétences en propose au moins une")
	epreuve.competence = competence
	_egal(
		epreuve.get_nom_du_test(),
		GameConstants.get_nom_competence(competence),
		"Compétence réglée : c'est ELLE qui est testée"
	)

	_rendre_les_sauvegardes()
	_fin("L'épreuve d'un lieu se lit sur sa fiche, et rien ne change pour les autres")


func test_un_echec_tombe_sur_celui_qui_a_tente() -> void:
	_debut("L'échec tombe sur celui qui a tenté, et sur personne d'autre")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var lieu := _lieu_a_epreuve("tombe_d_essai", 1000) # 1d20 + modificateur ne peut pas l'atteindre
	lieu.evenement_echec = _echec_qui_blesse()
	lieu.echec_desactive_le_site = false

	var temeraire := _temoin("Téméraire")
	var prudent := _temoin("Prudent")
	var restee_au_camp := _temoin("Restée au camp")
	# ⚠️ LA TROUPE EST LÀ, ELLE AUSSI — c'est ce qui donne son mordant à « et personne d'autre » : une
	# implémentation qui appliquerait l'échec à l'ÉQUIPE (au lieu du seul personnage qui a tenté) se voit ici.
	var equipe := GameState.creer_equipe("Les Témoins")
	GameState.ajouter_membre(equipe, temeraire)
	GameState.ajouter_membre(equipe, prudent)
	GameState.ajouter_membre(equipe, restee_au_camp)
	GameState.definir_equipe_active(equipe)
	var avant_temeraire := temeraire.pv_actuels
	var avant_prudent := prudent.pv_actuels
	var avant_absente := restee_au_camp.pv_actuels

	var retour := PointInteret.tester(lieu, temeraire, GameState.get_regles())

	_egal(bool(retour["reussi"]), false, "Une difficulté de 1000 échoue toujours")
	_verifier(temeraire.pv_actuels < avant_temeraire, "Celui qui a tenté a subi l'échec")
	_egal(prudent.pv_actuels, avant_prudent, "…et le groupe n'est pas touché pour autant")
	_egal(restee_au_camp.pv_actuels, avant_absente, "…ni personne d'autre")
	_verifier(str(retour["logs"]).contains("Téméraire"), "Le journal nomme celui qui a tenté : %s" % str(retour["logs"]))
	# ⚠️ LE LIEU RESTE OUVERT : la difficulté a échoué, mais la fiche n'a pas dit qu'un échec la ferme.
	_verifier(PointInteret.est_disponible(lieu), "Un échec ne ferme pas le lieu quand sa fiche ne le demande pas")

	_rendre_les_sauvegardes()
	_fin("L'échec tombe sur celui qui a tenté, et sur personne d'autre")


func test_un_echec_peut_tomber_sur_toute_la_troupe() -> void:
	_debut("Un échec peut tomber sur toute la troupe, quand la fiche le demande")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# ⭐⭐⭐ LE SECOND DRAPEAU DE L'AUTEUR (10 déc. 2026) : « ajoute un second bool "echec_affecte_equipe", un échec
	# par défaut affecte uniquement le personnage qui tente comme tu as fait mais parfois il peut aussi
	# déclencher une conséquence pour tous c'est bien d'avoir l'option ».
	var lieu := _lieu_a_epreuve("eboulement", 1000) # 1d20 + modificateur ne peut pas l'atteindre
	lieu.evenement_echec = _echec_qui_blesse()
	lieu.echec_affecte_equipe = true

	var temeraire := _temoin("Téméraire")
	var prudent := _temoin("Prudent")
	var troisieme := _temoin("Troisième")
	var equipe := GameState.creer_equipe("Les Témoins")
	GameState.ajouter_membre(equipe, temeraire)
	GameState.ajouter_membre(equipe, prudent)
	GameState.ajouter_membre(equipe, troisieme)
	GameState.definir_equipe_active(equipe)
	var avant_temeraire := temeraire.pv_actuels
	var avant_prudent := prudent.pv_actuels
	var avant_troisieme := troisieme.pv_actuels

	var retour := PointInteret.tester(lieu, temeraire, GameState.get_regles())

	_egal(bool(retour["reussi"]), false, "Une difficulté de 1000 échoue toujours")
	_verifier(temeraire.pv_actuels < avant_temeraire, "Celui qui a tenté a subi l'échec")
	_verifier(prudent.pv_actuels < avant_prudent, "…et le groupe le subit AVEC lui, comme la fiche le demande")
	_verifier(troisieme.pv_actuels < avant_troisieme, "…jusqu'au dernier des membres")

	# ⚠️⚠️ SANS TROUPE ACTIVE, ON RETOMBE SUR CELUI QUI A TENTÉ : une liste de cibles vide ne déclencherait rien
	# du tout — et un personnage seul (hors partie, ou dans un test) doit continuer de payer son échec.
	GameState.equipe_active = null
	var avant_solitaire := prudent.pv_actuels
	var seul := PointInteret.tester(lieu, prudent, GameState.get_regles())
	_egal(bool(seul["reussi"]), false, "Le test échoue encore, seul cette fois")
	_verifier(prudent.pv_actuels < avant_solitaire, "Sans troupe active, l'échec tombe quand même sur qui a tenté")

	_rendre_les_sauvegardes()
	_fin("Un échec peut tomber sur toute la troupe, quand la fiche le demande")


func test_un_echec_ne_ferme_le_lieu_que_si_la_fiche_le_dit() -> void:
	_debut("Un échec ne ferme le lieu que si la fiche le dit")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var lieu := _lieu_a_epreuve("puits_brise", 1000)
	lieu.echec_desactive_le_site = true
	var perso := _temoin("Malchanceux")

	var retour := PointInteret.tester(lieu, perso, GameState.get_regles())

	_egal(bool(retour["reussi"]), false, "Le test échoue")
	_verifier(not PointInteret.est_disponible(lieu), "…et le lieu se ferme, comme sa fiche le demande")
	_verifier(PointInteret.est_desactive(lieu), "C'est bien l'échec qui l'a fermé")
	var phrase := PointInteret.get_texte_indisponible(lieu)
	_verifier(not phrase.strip_edges().is_empty(), "Et la carte sait le dire : « %s »" % phrase)

	_rendre_les_sauvegardes()
	_fin("Un échec ne ferme le lieu que si la fiche le dit")


func test_une_reussite_laisse_le_lieu_intact() -> void:
	_debut("Une réussite n'applique aucun échec et ne consomme rien")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var lieu := _lieu_a_epreuve("tombe_ouverte", 1) # 1d20 + modificateur passe toujours
	lieu.evenement_echec = _echec_qui_blesse()
	lieu.echec_desactive_le_site = true
	var perso := _temoin("Chanceux")
	var avant := perso.pv_actuels

	var retour := PointInteret.tester(lieu, perso, GameState.get_regles())

	_egal(bool(retour["reussi"]), true, "Une difficulté de 1 est toujours atteinte")
	_egal(perso.pv_actuels, avant, "…et l'événement d'échec n'a pas été appliqué")
	_verifier(PointInteret.est_disponible(lieu), "Le lieu n'est pas fermé : c'est la RÉSOLUTION qui le consomme")
	# ⚠️ C'est l'APPELANT qui résout le lieu (geste, gains, combat) : `tester` ne fait que le jet et l'échec.

	_rendre_les_sauvegardes()
	_fin("Une réussite n'applique aucun échec et ne consomme rien")


func test_la_carte_demande_qui_tente() -> void:
	_debut("La carte demande QUI tente : un bouton par membre vivant")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var equipe := _equipe()
	var tombe := _temoin("Tombé")
	tombe.pv_actuels = 0
	GameState.ajouter_membre(equipe, tombe)

	var lieu := _lieu_a_epreuve("lieu_a_epreuve", 12)
	var carte := _carte()
	carte._agir_sur_le_point_d_interet(lieu)
	var fenetre := carte.get_node_or_null("DialogueEpreuve") as AcceptDialog
	_verifier(fenetre != null, "La carte ouvre la fenêtre de l'épreuve")
	if fenetre != null:
		var noms := PackedStringArray()
		for bouton in fenetre.find_children("*", "Button", true, false):
			if bouton != fenetre.get_ok_button():
				noms.append((bouton as Button).text)
		_egal(noms.size(), 1, "Un bouton par membre VIVANT — le mort n'y est pas : %s" % str(noms))
		_verifier(str(noms).contains("Témoin"), "…et il porte le nom du vivant : %s" % str(noms))
		_verifier(fenetre.dialog_text.contains("desceller"), "…et la question du lieu est rappelée : %s" % fenetre.dialog_text)
		_verifier(fenetre.visible, "La fenêtre est montrée")
		# ⚠️⚠️ ON LA REFERME, ET CE N'EST PAS DE LA COQUETTERIE : une fenêtre d'acceptation est EXCLUSIVE, et
		# une seule peut l'être à la fois. La laisser ouverte empêcherait la carte du test suivant d'ouvrir sa
		# propre question (mesuré : « the parent window already has another exclusive child »).
		fenetre.hide()

	_rendre_les_sauvegardes()
	_fin("La carte demande QUI tente : un bouton par membre vivant")


## ⭐ Demande de l'auteur : « Il est possible de faire pareil lors d'une épreuve sur un site ? » (le donjon
## montre, à côté du nom de celui qui agit, son bonus de compétence entre parenthèses — crochetage,
## désamorçage, enfoncer). Ici, même chose pour l'épreuve d'un point d'intérêt : le bouton de chaque membre
## porte « Nom (bonus) ». Le chiffre vient de la fiche (`PointInteret.get_bonus_du_test`), jamais d'une
## valeur écrite ici : modificateur formaté en d20, valeur brute en d100.
func test_les_boutons_de_l_epreuve_portent_le_bonus() -> void:
	_debut("Dans « Qui tente ? », chaque bouton porte le nom et le bonus de l'épreuve")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var equipe := GameState.creer_equipe("Les Témoins")
	var fort := _temoin("Témoin")
	var faible := _temoin("Maladroit")
	faible.force = 8
	GameState.ajouter_membre(equipe, fort)
	GameState.ajouter_membre(equipe, faible)
	GameState.definir_equipe_active(equipe)

	# 1. Épreuve de CARACTÉRISTIQUE : le bonus est le modificateur de la caractéristique en d20.
	var par_caracteristique := _lieu_a_epreuve("epreuve_de_force", 12)
	var carte := _carte()
	carte._agir_sur_le_point_d_interet(par_caracteristique)
	var fenetre := carte.get_node_or_null("DialogueEpreuve") as AcceptDialog
	_verifier(fenetre != null, "La fenêtre s'ouvre")
	if fenetre != null:
		var textes := PackedStringArray()
		for bouton in fenetre.find_children("*", "Button", true, false):
			if bouton != fenetre.get_ok_button():
				textes.append((bouton as Button).text)
		var bonus_fort := PointInteret.get_bonus_du_test(par_caracteristique, fort)
		var bonus_faible := PointInteret.get_bonus_du_test(par_caracteristique, faible)
		_verifier(textes.has("%s (%s)" % [fort.nom, bonus_fort]),
			"Le bouton du fort porte « Nom (bonus) » : %s" % str(textes))
		_verifier(textes.has("%s (%s)" % [faible.nom, bonus_faible]),
			"…et celui du faible le sien : %s" % str(textes))
		_verifier(bonus_fort != bonus_faible,
			"Les deux bonus diffèrent : le bouton dit vraiment qui est le meilleur")
		var nom_stat := FicheEntite.nom_stat_pour_ability(par_caracteristique.caracteristique)
		_egal(bonus_fort, GameConstants.formater_modificateur(fort.get_modificateur(nom_stat)),
			"Le bonus d'une caractéristique est son modificateur formaté")
		fenetre.hide()

	# 2. Épreuve de COMPÉTENCE : le bonus est le total de la compétence (le chiffre que le jet joue).
	var competence := str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else ""
	if not competence.is_empty():
		var par_competence := _lieu_a_epreuve("epreuve_de_competence", 12)
		par_competence.competence = competence
		var bonus_competence := PointInteret.get_bonus_du_test(par_competence, fort)
		_egal(bonus_competence, GameConstants.formater_modificateur(fort.get_total_competence(competence)),
			"Le bonus d'une compétence est son total formaté")
		carte._agir_sur_le_point_d_interet(par_competence)
		fenetre = carte.get_node_or_null("DialogueEpreuve") as AcceptDialog
		_verifier(fenetre != null, "La fenêtre de l'épreuve de compétence s'ouvre")
		if fenetre != null:
			var textes := PackedStringArray()
			for bouton in fenetre.find_children("*", "Button", true, false):
				if bouton != fenetre.get_ok_button():
					textes.append((bouton as Button).text)
			_verifier(textes.has("%s (%s)" % [fort.nom, bonus_competence]),
				"Le bouton de la compétence porte aussi son bonus : %s" % str(textes))
			fenetre.hide()

	# 3. En d100, le bonus est la valeur BRUTE (pas de signe +), comme le choix d'acteur du donjon.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var par_d100 := _lieu_a_epreuve("epreuve_d100", 12)
	par_d100.cible_d100 = 50
	var bonus_d100 := PointInteret.get_bonus_du_test(par_d100, fort)
	_egal(bonus_d100, str(fort.get_stat_totale(FicheEntite.nom_stat_pour_ability(par_d100.caracteristique))),
		"En d100, le bonus affiché est la valeur brute de la caractéristique")

	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()
	_fin("Dans « Qui tente ? », chaque bouton porte le nom et le bonus de l'épreuve")


func test_le_jet_dit_ce_qu_il_a_teste() -> void:
	_debut("Le jet dit ce qui a été testé : la compétence, ou la caractéristique")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var perso := _temoin("Témoin")
	var par_caracteristique := _lieu_a_epreuve("par_la_force", 1)
	var jet := PointInteret.get_resultat_du_test(par_caracteristique, perso, GameState.get_regles())
	_verifier(jet != null and jet.valide, "Un test de Force se joue")
	if jet != null:
		_egal(
			jet.competence,
			FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.STRENGTH),
			"Le jet nomme la caractéristique jouée"
		)

	var competence := str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else ""
	var par_competence := _lieu_a_epreuve("par_la_competence", 1)
	par_competence.competence = competence
	jet = PointInteret.get_resultat_du_test(par_competence, perso, GameState.get_regles())
	_verifier(jet != null and jet.valide, "Un test de compétence se joue")
	if jet != null:
		_egal(jet.competence, competence, "Le jet nomme la compétence jouée")

	_rendre_les_sauvegardes()
	_fin("Le jet dit ce qui a été testé : la compétence, ou la caractéristique")


## ==============================================================================
## 1. LE TYPE, ET SON NOM
## ==============================================================================

func test_le_point_d_interet_est_le_troisieme_type() -> void:
	_debut("Le type SITE s'appelle « Point d'intérêt »")
	_isoler_sauvegardes()

	var lieu := _site("un_lieu_d_essai", GameConstants.TYPE_SITE.SITE)
	_verifier(lieu.est_un_point_d_interet(), "Le type SITE est bien un point d'intérêt")
	_verifier(not lieu.est_une_ville(), "…et ce n'est pas une ville")
	_verifier(not lieu.est_un_donjon(), "…ni un donjon")
	_egal(lieu.get_type_texte(), "Point d'intérêt", "Le mot affiché est celui demandé par l'auteur")

	# ⚠️ LA PRÉMISSE : les deux autres types disent toujours ce qu'ils disaient. Sans cela, ce test
	# passerait même si `get_type_texte` s'était mis à répondre la même chose à tout le monde.
	_egal(_site("v", GameConstants.TYPE_SITE.TOWN).get_type_texte(), "Ville", "Une ville reste une ville")
	_egal(_site("d", GameConstants.TYPE_SITE.DONJON).get_type_texte(), "Donjon", "Un donjon reste un donjon")

	_rendre_les_sauvegardes()
	_fin("Le type SITE s'appelle « Point d'intérêt »")


## ==============================================================================
## 2. L'ICÔNE DE LA CARTE
## ==============================================================================

func test_l_icone_vient_de_la_fiche() -> void:
	_debut("Seule une icône déclarée par la fiche se pose sur la carte")
	_isoler_sauvegardes()

	# ⚠️ IL N'Y A PLUS DE REPLI PAR TYPE : sans icône déclarée, le lieu n'en pose pas. L'éditeur de région et la
	# carte lisent tous les deux `FicheSite.icone`, pour qu'une région dont l'image a déjà ses lieux peints ne
	# voie pas une icône se superposer à son dessin. Les trois types sont éprouvés : aucun n'en invente une.
	for type in [GameConstants.TYPE_SITE.TOWN, GameConstants.TYPE_SITE.DONJON, GameConstants.TYPE_SITE.SITE]:
		var sans_icone := _site("sans_%d" % int(type), type)
		_egal(sans_icone.get_icone_carte(), null,
			"Un lieu sans icône déclarée n'en pose pas (type %d)" % int(type))

	# Et une fiche qui déclare la SIENNE la porte — c'est elle que la carte dessine.
	var icone_a_moi: Texture2D = load("%stown.png" % GameConstants.DOSSIER_ICONES_CARTE)
	_verifier(icone_a_moi != null, "L'icône du dossier existe : %stown.png" % GameConstants.DOSSIER_ICONES_CARTE)
	var lieu := _site("avec_icone", GameConstants.TYPE_SITE.SITE)
	lieu.icone = icone_a_moi
	_egal(lieu.get_icone_carte(), icone_a_moi, "L'icône déclarée par la fiche est celle de la carte")

	_rendre_les_sauvegardes()
	_fin("Seule une icône déclarée par la fiche se pose sur la carte")


## ==============================================================================
## 3. L'USAGE UNIQUE ET LE DÉLAI
## ==============================================================================

func test_un_lieu_unique_ne_sert_qu_une_fois() -> void:
	_debut("Un point d'intérêt à usage unique ne sert qu'une fois")
	_isoler_sauvegardes()

	var idole := _site("idole_unique", GameConstants.TYPE_SITE.SITE)
	idole.usage_unique = true
	_verifier(PointInteret.est_disponible(idole), "Jamais touché : on peut y aller")
	_egal(PointInteret.get_texte_indisponible(idole), "", "…et il n'y a rien à dire au survol")

	PointInteret.marquer_usage(idole)
	_verifier(not PointInteret.est_disponible(idole), "Une fois touché, c'est fini pour de bon")
	_verifier(
		PointInteret.get_texte_indisponible(idole).contains("déjà"),
		"…et le survol le dit : « %s »" % PointInteret.get_texte_indisponible(idole)
	)
	_egal(
		PointInteret.get_texte_attente(idole), "",
		"Un usage unique n'a AUCUN délai à annoncer : c'est terminé, pas « à attendre »"
	)

	# ⚠️⚠️ ET C'EST UN ÉTAT DE PARTIE, PAS DE FICHE : la fiche est une donnée, elle ne retient rien —
	# l'heure vit dans `GameState.usages_sites`, et c'est elle qui part avec la sauvegarde.
	_verifier(GameState.usages_sites.has("idole_unique"), "L'usage est inscrit dans la PARTIE")
	_verifier(idole.usage_unique, "…et la fiche, elle, n'a pas été touchée")

	# Une partie NEUVE ne se souvient donc de rien : c'est ce que garantit le vidage au départ.
	GameState.reinitialiser_partie()
	_verifier(not GameState.usages_sites.has("idole_unique"), "Une partie neuve ne se souvient de rien")

	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt à usage unique ne sert qu'une fois")


func test_les_delais_se_comptent_en_minutes_de_jeu() -> void:
	_debut("Un point d'intérêt à délai repousse, en minutes de jeu")
	_isoler_sauvegardes()

	# Une horloge RÉELLE : sans elle, toutes les heures valent 0 et le test ne mesurerait rien.
	GameState.temps = TempsJeu.new(1, 12.0)

	var herbes := _site("herbes_rares", GameConstants.TYPE_SITE.SITE)
	herbes.usage_delai_minutes = 180.0
	PointInteret.marquer_usage(herbes)
	_verifier(not PointInteret.est_disponible(herbes), "On vient de le cueillir : il n'y a plus rien")
	_egal(PointInteret.get_texte_attente(herbes), "3 h 00", "…et il faut attendre trois heures")

	# ⭐ LA MÊME HORLOGUE QUE LES AUTELS : l'heure du dernier usage, en minutes de jeu. On remonte donc le
	# temps en écrivant cette heure — c'est exactement ce que fait la partie quand on joue plus longtemps.
	var midi := GameState.get_minutes_de_jeu()
	GameState.usages_sites[herbes.id] = midi - 100.0
	_verifier(not PointInteret.est_disponible(herbes), "Il faut le délai ENTIER, pas presque")
	_egal(PointInteret.get_texte_attente(herbes), "1 h 20", "…et le survol dit ce qu'il reste vraiment")

	GameState.usages_sites[herbes.id] = midi - 200.0
	_verifier(PointInteret.est_disponible(herbes), "Passé le délai, on peut y revenir")
	_egal(PointInteret.get_texte_attente(herbes), "", "…et il n'y a plus rien à annoncer")

	# Le temps, écrit comme on le dirait (les jours d'abord, puis les heures, puis les minutes).
	_egal(PointInteret.get_texte_de_minutes(0.0), "", "Aucune attente ne se dit pas")
	_egal(PointInteret.get_texte_de_minutes(25.0), "25 min", "Vingt-cinq minutes")
	_egal(PointInteret.get_texte_de_minutes(200.0), "3 h 20", "Trois heures vingt")
	_egal(PointInteret.get_texte_de_minutes(2.0 * 24 * 60), "2 j", "Deux jours")
	_egal(PointInteret.get_texte_de_minutes(2.0 * 24 * 60 + 4 * 60), "2 j 4 h", "Deux jours et quatre heures")

	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt à délai repousse, en minutes de jeu")


## ==============================================================================
## 4. L'ÉCRAN D'UN POINT D'INTÉRÊT
## ==============================================================================

func test_un_point_d_interet_a_ecran_renvoie_son_ecran() -> void:
	_debut("Un point d'intérêt qui déclare un écran l'ouvre, sans installer l'équipe dedans")
	_isoler_sauvegardes()

	var equipe := _equipe()
	var relais := _site("relais_d_essai", GameConstants.TYPE_SITE.SITE)
	relais.ecran = GameConstants.INN_HUB

	_egal(
		GameState.teleporter_equipe(equipe, relais), GameConstants.INN_HUB,
		"Un point d'intérêt à écran rend son écran"
	)
	_egal(equipe.site_id, "relais_d_essai", "L'équipe est notée au relais où elle s'est arrêtée")
	_verifier(equipe.sur_la_carte, "…mais elle n'est pas DEDANS : elle reste SUR LA CARTE")
	_egal(
		GameState.scene_pour_equipe(equipe), GameConstants.WORLDMAP,
		"…donc elle se reprend sur la carte, et non dans l'écran qu'elle a visité"
	)

	# ⚠️ LA CONTRE-ÉPREUVE : un point d'intérêt SANS écran rend la carte — il n'y a rien à ouvrir.
	var source := _site("source_d_essai", GameConstants.TYPE_SITE.SITE)
	_egal(
		GameState.teleporter_equipe(equipe, source), GameConstants.WORLDMAP,
		"Un point d'intérêt sans écran laisse sur la carte"
	)

	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt qui déclare un écran l'ouvre, sans installer l'équipe dedans")


## ==============================================================================
## 5. LA CARTE : LE VERBE, LA QUESTION, L'ÉPUISEMENT
## ==============================================================================

func test_la_carte_propose_le_verbe_et_ferme_le_lieu_epuise() -> void:
	_debut("Sur la carte, le bouton prend le verbe du lieu et se ferme quand c'est fini")
	_isoler_sauvegardes()

	_equipe()
	var source := _site("source_d_essai", GameConstants.TYPE_SITE.SITE)
	# ⭐ UN POINT D'INTÉRÊT VIDE N'OUVRE PLUS SON BOUTON (voir PointInteret.est_utile, que la carte lit
	# désormais) : le lieu d'essai reçoit donc un geste, comme un vrai point d'intérêt à visiter.
	source.geste = FichePlaceable.new()
	# ⚠️⚠️ L'ORDRE COMPTE : la carte, en s'ouvrant, reçoit d'où vient l'équipe et retombe sinon sur le LIEU DE
	# DÉPART de la région (c'est ainsi qu'on se retrouve devant Cendregarde sans l'avoir demandé). On pose
	# donc l'état APRÈS l'ouverture, puis on rafraîchit — exactement ce que fait une arrivée.
	var carte := _carte()
	GameState.site_actuel = source
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	# ⚠️ LA PRÉMISSE : sans bouton, il n'y a rien à mesurer.
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Sur la carte, le bouton prend le verbe du lieu et se ferme quand c'est fini")
		return

	_egal(bouton.text, "Explorer", "Sans verbe, le bouton dit « Explorer » — et non « Entrer dans … »")
	_verifier(not bouton.disabled, "Un lieu jamais visité reste ouvert")

	source.verbe = "Puiser"
	carte.call("_rafraichir_les_commandes")
	_egal(bouton.text, "Puiser", "Le verbe de la fiche devient le libellé du bouton")

	# ⭐⭐ ET UNE FOIS ÉPUISÉ : le bouton se FERME, mais reste LÀ — le lieu n'est pas effacé, il est terminé,
	# et c'est la carte qui porte l'information (le survol dit pourquoi).
	source.usage_unique = true
	PointInteret.marquer_usage(source)
	carte.call("_rafraichir_les_commandes")
	_verifier(bouton.disabled, "Un lieu unique déjà consommé ferme son bouton")
	_verifier(
		bouton.tooltip_text.contains("déjà"),
		"…et le survol dit pourquoi : « %s »" % bouton.tooltip_text
	)

	# ⚠️ LA CONTRE-ÉPREUVE : un lieu qui REPOUSSE n'est pas fermé éternellement (il l'est sur le moment).
	var herbes := _site("herbes", GameConstants.TYPE_SITE.SITE)
	herbes.geste = FichePlaceable.new()
	herbes.usage_delai_minutes = 60.0
	GameState.site_actuel = herbes
	carte.call("_rafraichir_les_commandes")
	_verifier(not bouton.disabled, "Un lieu qui repousse reste ouvert tant qu'on n'y a pas touché")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Sur la carte, le bouton prend le verbe du lieu et se ferme quand c'est fini")


func test_la_carte_pose_la_question_avant_de_consommer() -> void:
	_debut("La question d'un point d'intérêt précède le geste : on peut renoncer")
	_isoler_sauvegardes()

	_equipe()
	var source := _site("source_d_essai", GameConstants.TYPE_SITE.SITE)
	source.verbe = "Puiser"
	source.texte_action = "L'eau est glacée. Y puiser ?"
	# ⚠️ L'état APRÈS l'ouverture de la carte (voir le test précédent) : sinon la carte replace l'équipe au
	# lieu de départ de la région, et le bouton n'est plus celui de notre lieu.
	var carte := _carte()
	GameState.site_actuel = source
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("La question d'un point d'intérêt précède le geste : on peut renoncer")
		return

	bouton.pressed.emit()

	var dialogue: ConfirmationDialog = carte.get_node_or_null("DialoguePointInteret")
	_verifier(dialogue != null, "La question est posée dans un dialogue")
	if dialogue != null:
		_egal(dialogue.dialog_text, source.texte_action, "…avec le texte de la fiche")
		_egal(
			carte.get("_point_en_question"), source,
			"…et la carte retient sur QUOI elle a posé la question"
		)
	# ⭐⭐ RIEN N'EST ENCORE CONSOMMÉ : tant que le joueur n'a pas répondu, le lieu est intact — c'est ce qui
	# donne son sens à « on peut renoncer ».
	_verifier(not GameState.usages_sites.has("source_d_essai"), "Rien n'est consommé avant la réponse")

	# Renoncer ne consomme rien (le dialogue se contente de se fermer).
	if dialogue != null:
		dialogue.canceled.emit()
	_verifier(not GameState.usages_sites.has("source_d_essai"), "Renoncer ne consomme RIEN")

	# Et répondre oui fait le geste et inscrit l'usage.
	if dialogue != null:
		dialogue.confirmed.emit()
	_verifier(GameState.usages_sites.has("source_d_essai"), "Répondre oui inscrit l'usage dans la partie")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("La question d'un point d'intérêt précède le geste : on peut renoncer")


## ==============================================================================
## 6. LA CARTE : L'ICÔNE DU MARQUEUR ET LE NUMÉRO
## ==============================================================================

func test_l_icone_du_marqueur_et_son_numero() -> void:
	_debut("Chaque marqueur porte l'icône de sa fiche, et son numéro dit la vérité")
	_isoler_sauvegardes()

	# ⚠️⚠️ CE TEST-CI LIT LES RÉGIONS DU PROJET (celles de l'auteur), alors que l'isolation du début les a
	# mises de côté pour qu'aucun test n'écrive chez lui. On les remet donc en LECTURE : ce test ne fabrique
	# aucune région et n'en écrit aucune.
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	# La région du NORD, celle de l'auteur : elle ne déclare QU'UN lieu (Le Haut-Col).
	var nord := DefinitionsRegions.get_region("hautes_terres")
	_verifier(nord != null, "La région du nord existe")
	if nord == null:
		_rendre_les_sauvegardes()
		_fin("Chaque marqueur porte l'icône de sa fiche, et son numéro dit la vérité")
		return
	GameState.region = nord
	_equipe()
	var carte := _carte()

	# ⚠️ LA PRÉMISSE, et c'est elle qui rend ce test utile : le PREMIER lieu du CATALOGUE ne doit pas être
	# celui de cette carte — sinon « 1 » tomberait sur le bon lieu même en lisant la mauvaise liste.
	var tous := DefinitionsSites.get_tous()
	_verifier(tous.size() > 1, "Le catalogue porte plusieurs lieux (sinon le test ne mesure rien)")
	_verifier(
		tous[0].id != "le_haut_col",
		"…et le premier du catalogue n'est PAS Le Haut-Col (il est : %s)" % tous[0].id
	)

	var marqueur: Button = carte.find_child("Marqueur_le_haut_col", true, false)
	_verifier(marqueur != null, "Le marqueur du Haut-Col est dessiné")
	if marqueur != null:
		# ⚠️ Depuis le 8 jan. 2027, l'icône du marqueur est un TextureRect enfant nommé « Image » posé sur le
		# terrain (Button.icon ne remplissait pas la case dans le thème) : on la lit LÀ, pas sur le bouton.
		var image_du_marqueur := marqueur.find_child("Image", true, false) as TextureRect
		_verifier(image_du_marqueur != null and image_du_marqueur.texture != null,
			"…et il porte une icône")
		_verifier(
			image_du_marqueur != null and image_du_marqueur.texture == nord.get_sites()[0].get_icone_carte(),
			"…qui est celle déclarée par SA FICHE"
		)

	# Le numéro sélectionne le lieu qu'il annonce : les marqueurs viennent de la RÉGION, le raccourci aussi.
	carte.call("selectionner_par_numero", 1)
	_egal(
		carte.get("site_selectionne").id, "le_haut_col",
		"« 1 » sélectionne le premier marqueur DE LA CARTE"
	)

	# ⭐⭐ ET CHAQUE LIEU DÉCLARÉ A LE SIEN : on cherche par PROPRIÉTÉ (un marqueur existe pour tout lieu de la
	# région, et il porte l'icône de sa fiche), jamais par identifiant — les lieux de l'auteur changent, et
	# c'est la règle qu'on veut tenir, pas une liste.
	for lieu in nord.get_sites():
		var son_marqueur: Button = carte.find_child("Marqueur_%s" % lieu.id, true, false)
		_verifier(son_marqueur != null, "Le lieu « %s » a son marqueur sur la carte" % lieu.id)
		if son_marqueur != null:
			var image_du_lieu := son_marqueur.find_child("Image", true, false) as TextureRect
			_verifier(
				image_du_lieu != null and image_du_lieu.texture == lieu.get_icone_carte(),
				"…et l'icône de « %s » est celle de sa fiche" % lieu.id
			)

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Chaque marqueur porte l'icône de sa fiche, et son numéro dit la vérité")


## ==============================================================================
## 7. LE GESTE PASSE PAR LES EFFETS
## ==============================================================================

func test_le_geste_du_lieu_passe_par_les_effets() -> void:
	_debut("Le geste d'un point d'intérêt est appliqué comme celui d'un placeable")
	_isoler_sauvegardes()

	var idole := _site("idole_d_essai", GameConstants.TYPE_SITE.SITE)
	idole.geste = FichePlaceable.new()
	idole.geste.nom = "L'idole"
	# Une idole qui MORD : un effet sans DÉ (une formule fixe), pour un test qui ne dépend pas du hasard.
	# ⚠️ La mécanique des effets est déjà gardée par test_cases_donjon — ce qu'on vérifie ICI, c'est qu'un
	# point d'intérêt l'ATTEINT vraiment (c'est tout le pari du « geste du lieu »).
	var morsure := EffetCapacite.new()
	morsure.type = GameConstants.Effect.DAMAGE
	morsure.cible_stat = GameConstants.EffectTarget.HP
	morsure.formule = "2"
	var effets: Array[EffetCapacite] = [morsure]
	idole.geste.effets_utilisation = effets

	var temoin := FicheEntite.new()
	temoin.nom = "Témoin"
	temoin.pv_max = 30
	temoin.pv_actuels = 30
	var membres: Array[FicheEntite] = [temoin]
	var avant := temoin.pv_actuels

	# ⭐ `agir` rend le MÊME dictionnaire de retour qu'un événement de route (`logs`, `ressources`, `or`,
	# `objets`) : c'est ce qui permet à un lieu de récolter, et à l'écran de tout appliquer d'un coup.
	var retour := PointInteret.agir(idole, membres, GameState.get_regles())
	var logs: Array[String] = retour["logs"]
	_verifier(not logs.is_empty(), "Le geste est raconté : %s" % str(logs))
	_verifier(
		temoin.pv_actuels < avant,
		"…et il a vraiment mordu : %d → %d" % [avant, temoin.pv_actuels]
	)

	# Et l'attente de la fiche : `est_utile` dit si la carte a quelque chose à proposer.
	_verifier(PointInteret.est_utile(idole), "Un lieu qui a un geste est utile")
	_verifier(not PointInteret.est_utile(_site("vide", GameConstants.TYPE_SITE.SITE)), "Un lieu vide ne l'est pas")

	_rendre_les_sauvegardes()
	_fin("Le geste d'un point d'intérêt est appliqué comme celui d'un placeable")


## ==============================================================================
## 8. LA CONSOMMATION : À LA RÉSOLUTION, PAS AU GESTE
## ==============================================================================

func test_consommer_a_la_resolution_du_combat() -> void:
	_debut("Un lieu dont le combat est tout ce qu'il a attend ce combat — on peut renoncer et revenir")
	_isoler_sauvegardes()

	_equipe()

	# ⭐⭐⭐ LA RÈGLE, éprouvée là où elle vit (`PointInteret`) : c'est elle que la carte suit.
	var avec_geste := _site("avec_geste", GameConstants.TYPE_SITE.SITE)
	avec_geste.geste = FichePlaceable.new()
	var recolte := _site("avec_recolte", GameConstants.TYPE_SITE.SITE)
	var un_gain: Array[Dictionary] = [{"ressource": GameConstants.RESSOURCE_CAMP, "formule": "1"}]
	recolte.gain = un_gain
	var tombe := _site("tombe_du_col", GameConstants.TYPE_SITE.SITE)
	tombe.rencontre = FicheRencontre.new()
	var stele := _site("stele_muette", GameConstants.TYPE_SITE.SITE)

	_verifier(PointInteret.est_consomme_au_geste(avec_geste), "Un lieu qui a un geste est consommé au geste")
	_verifier(PointInteret.est_consomme_au_geste(recolte), "Un lieu qui récolte aussi : il a donné ce qu'il avait")
	_verifier(
		not PointInteret.est_consomme_au_geste(tombe),
		"⚠️⚠️ UN LIEU DONT LE COMBAT EST TOUT NE SE CONSOMME PAS AU GESTE (décision de l'auteur)"
	)
	_verifier(PointInteret.est_consomme_au_geste(stele), "Un lieu qui ne fait que parler est fini quand on l'a lu")

	# ⭐⭐ ET LA CARTE LE SUIT VRAIMENT : on touche la tombe, le combat est proposé, on renonce — et le lieu
	# doit rester INTACT, ouvert, là où l'on revient.
	var carte := _carte()
	GameState.site_actuel = tombe
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un lieu dont le combat est tout ce qu'il a attend ce combat — on peut renoncer et revenir")
		return

	bouton.pressed.emit()
	_verifier(carte.get("_combat_en_attente") != null, "Le combat est proposé, jamais imposé")
	_egal(
		GameState.butin_en_attente, "tombe_du_col",
		"…et la PARTIE retient quel lieu attend son combat (la carte, elle, sera détruite)"
	)
	_verifier(
		not GameState.usages_sites.has("tombe_du_col"),
		"⚠️⚠️ ON PEUT RENONCER : rien n'est consommé tant que le combat n'est pas parti"
	)
	_verifier(PointInteret.est_disponible(tombe), "…et le lieu reste donc ouvert, où l'on revient")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un lieu dont le combat est tout ce qu'il a attend ce combat — on peut renoncer et revenir")


## ==============================================================================
## 9. UN LIEU QUI RÉCOLTE
## ==============================================================================

func test_un_lieu_qui_recolte_donne_ses_ressources() -> void:
	_debut("Un point d'intérêt qui déclare un gain le donne vraiment, dans le vocabulaire des routes")
	_isoler_sauvegardes()

	_equipe()
	# ⚠️ Une formule FIXE : ce test ne dépend pas du hasard, et il ne recopie aucune constante de réglage.
	var cle := GameConstants.RESSOURCE_BRICOLAGE
	var filon := _site("filon_d_essai", GameConstants.TYPE_SITE.SITE)
	filon.verbe = "Extraire"
	var ses_gains: Array[Dictionary] = [{"ressource": cle, "formule": "3"}]
	filon.gain = ses_gains
	var avant := GameState.get_ressource(cle)

	var carte := _carte()
	GameState.site_actuel = filon
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un point d'intérêt qui déclare un gain le donne vraiment, dans le vocabulaire des routes")
		return

	_egal(bouton.text, "Extraire", "Le bouton prend le verbe du lieu")
	bouton.pressed.emit()

	_egal(GameState.get_ressource(cle), avant + 3, "Le gain du lieu est vraiment versé à la réserve")
	# ⭐ LA PRÉMISSE DE LISIBILITÉ : le journal le dit aussi, avec le NOM de la ressource — sans quoi le joueur
	# ne saurait pas ce qu'il vient de ramasser.
	_verifier(
		str(carte.get("journal_voyage")).contains(Ressources.get_nom(cle)),
		"…et le journal le raconte : %s" % str(carte.get("journal_voyage"))
	)
	# Un lieu de récolte sans borne reste ouvert : c'est sa fiche qui décide s'il repousse, jamais le code.
	_verifier(PointInteret.est_disponible(filon), "Une récolte sans borne reste ouverte")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt qui déclare un gain le donne vraiment, dans le vocabulaire des routes")


## ==============================================================================
## 10. LE RETOUR : LA PORTE UNIQUE DES GAINS
## ==============================================================================

func test_un_retour_verse_vraiment_ce_qu_il_promet() -> void:
	_debut("Un retour verse ses ressources et son or (la porte que partagent la route et les lieux)")
	_isoler_sauvegardes()

	_equipe()
	var carte := _carte()
	var cle := GameConstants.RESSOURCE_CAMP
	var avant := GameState.get_ressource(cle)
	# ⚠️ LA PRÉMISSE, et c'est elle qui donne son sens à ce test : sans ce garde, la route ANNONÇAIT les
	# ressources d'un événement dans son journal sans jamais les verser — le compte du retour n'était pas lu.
	var retour := {
		"logs": [] as Array[String],
		"ressources": {cle: 4},
		"or": 7,
		"objets": [] as Array[FicheItem],
	}
	var logs: Array[String] = retour["logs"]
	var or_gagne: int = carte.call("_appliquer_un_retour", retour, [] as Array[FicheEntite], logs)
	_egal(GameState.get_ressource(cle), avant + 4, "La ressource annoncée par un retour est VRAIMENT versée")
	_egal(or_gagne, 7, "…et l'or gagné est rendu à l'appelant, qui décide de sa bourse")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un retour verse ses ressources et son or (la porte que partagent la route et les lieux)")


## ==============================================================================
## 11. PLUSIEURS GAINS D'UN SEUL COUP
## ==============================================================================

func test_un_lieu_peut_donner_plusieurs_choses_d_un_coup() -> void:
	_debut("Un lieu qui déclare PLUSIEURS gains les donne tous (une tombe : des pierres ET des potions)")
	_isoler_sauvegardes()

	_equipe()
	var camp := GameConstants.RESSOURCE_CAMP
	var bricolage := GameConstants.RESSOURCE_BRICOLAGE
	var camp_avant := GameState.get_ressource(camp)
	var bricolage_avant := GameState.get_ressource(bricolage)
	var or_avant := GameState.gold

	# ⚠️ DES RESSOURCES ET DE L'OR, jamais un identifiant d'objet : ce test ne dépend d'AUCUNE entrée du
	# catalogue (l'auteur en ajoute et en retire tous les jours), et ses formules sont FIXES — aucun hasard.
	var butin := _site("butin_d_essai", GameConstants.TYPE_SITE.SITE)
	var ses_gains: Array[Dictionary] = [
		{"ressource": camp, "formule": "3"},
		{"ressource": bricolage, "formule": "2"},
		{"ressource": camp, "formule": "2"},
		{"or": "4"},
	]
	butin.gain = ses_gains

	var carte := _carte()
	GameState.site_actuel = butin
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un lieu qui déclare PLUSIEURS gains les donne tous (une tombe : des pierres ET des potions)")
		return

	bouton.pressed.emit()

	_egal(
		GameState.get_ressource(camp), camp_avant + 5,
		"Deux entrées pour la MÊME ressource s'additionnent (3 + 2)"
	)
	_egal(
		GameState.get_ressource(bricolage), bricolage_avant + 2,
		"…et une entrée d'une autre ressource donne bien la sienne"
	)
	_egal(GameState.gold, or_avant + 4, "…et l'or d'une entrée d'or arrive aussi")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un lieu qui déclare PLUSIEURS gains les donne tous (une tombe : des pierres ET des potions)")


## ==============================================================================
## 12. LE COMBAT AVANT LE BUTIN
## ==============================================================================

func test_le_butin_attend_la_victoire() -> void:
	_debut("Le butin d'un lieu à combat ne se ramasse qu'après la VICTOIRE")
	_isoler_sauvegardes()

	_equipe()
	var cle := GameConstants.RESSOURCE_BRICOLAGE
	var tombe := _site("tombe_d_essai", GameConstants.TYPE_SITE.SITE)
	var son_butin: Array[Dictionary] = [{"ressource": cle, "formule": "3"}]
	tombe.gain = son_butin
	tombe.rencontre = FicheRencontre.new()
	# ⚠️ LA PRÉMISSE : un lieu à combat n'est jamais consommé au geste — c'est la règle elle-même, et c'est
	# elle qui donne son sens à tout ce test.
	_verifier(
		not PointInteret.est_consomme_au_geste(tombe),
		"Un lieu qui a un combat attend sa résolution, même s'il a un butin"
	)
	var avant := GameState.get_ressource(cle)

	# On descelle : rien n'est donné, rien n'est consommé, et c'est la PARTIE qui sait qui attend.
	var carte := _carte()
	GameState.site_actuel = tombe
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Le butin d'un lieu à combat ne se ramasse qu'après la VICTOIRE")
		return

	bouton.pressed.emit()
	_egal(GameState.get_ressource(cle), avant, "Le butin n'est PAS donné avant le combat")
	_egal(GameState.butin_en_attente, "tombe_d_essai", "…mais la PARTIE retient le lieu qui l'attend")
	_verifier(not GameState.usages_sites.has("tombe_d_essai"), "…et rien n'est consommé")
	carte.queue_free()

	# ⭐ ON FUIT (ou l'on perd) : on revient sur la carte, et le lieu est INTACT — on pourra le refaire.
	# ⚠️ ET L'ON PASSE DÉJÀ PAR UN VRAI LIEU DU CATALOGUE : choisi PAR SA PROPRIÉTÉ (le premier que le
	# catalogue connaisse), jamais par son identifiant — un lieu de test n'existe que dans sa mémoire, et
	# ceux de l'auteur changent. C'est seulement ainsi que « la carte REFUSE de consommer » veut dire
	# quelque chose : si la fiche était introuvable, elle ne ferait rien pour une mauvaise raison.
	var tous := DefinitionsSites.get_tous()
	_verifier(not tous.is_empty(), "Le catalogue porte au moins un lieu (sinon ce test ne mesure rien)")
	var temoin: FicheSite = tous[0] if not tous.is_empty() else null
	if temoin != null:
		GameState.butin_en_attente = temoin.id
		GameState.dernier_combat_gagne = false
		var carte_fuite := _carte()
		_verifier(
			not GameState.usages_sites.has(temoin.id),
			"Une fuite ne consomme RIEN : « %s » reste à faire" % temoin.id
		)
		_verifier(
			GameState.butin_en_attente.is_empty(),
			"…et l'attente est vidée : ce butin ne resurgira pas au milieu d'un autre voyage"
		)
		carte_fuite.queue_free()

	# ⭐⭐ ON GAGNE : au retour sur la carte, le lieu est CONSOMMÉ — son épreuve est faite.
	# ⚠️ Le VERSEMENT du butin lui-même est gardé par les deux tests de la récolte, qui passent par la même
	# porte (`PointInteret.donner_le_gain` puis `worldmap._appliquer_un_retour`).
	if temoin != null:
		GameState.butin_en_attente = temoin.id
		GameState.dernier_combat_gagne = true
		var carte_gagnee := _carte()
		_verifier(
			GameState.usages_sites.has(temoin.id),
			"La victoire CONSOMME le lieu : « %s » a vécu son épreuve" % temoin.id
		)
		_verifier(GameState.butin_en_attente.is_empty(), "…et il n'attend plus rien")
		_verifier(not GameState.dernier_combat_gagne, "…et le résultat du combat est remis à zéro")
		carte_gagnee.queue_free()

	_rendre_les_sauvegardes()
	_fin("Le butin d'un lieu à combat ne se ramasse qu'après la VICTOIRE")


## ==============================================================================
## 13. LE BUTIN D'UN VRAI LIEU, JUSQU'AU JOURNAL
## ==============================================================================

func test_le_butin_d_un_lieu_du_catalogue_arrive_au_journal() -> void:
	_debut("Le butin d'un lieu du catalogue (combat + butin) est VERSÉ et RACONTÉ au retour")
	_isoler_sauvegardes()

	_equipe()
	# ⚠️⚠️ LE LIEU EST CHERCHÉ PAR SA PROPRIÉTÉ — un lieu qui a un combat ET un butin — jamais par son
	# identifiant : le catalogue est celui de l'auteur, et il change. C'est ce lieu-là qui éprouve la CHAÎNE
	# ENTIÈRE : sa fiche est RÉELLE (la carte doit la retrouver par son identifiant), et son gain est réel.
	var temoin: FicheSite = null
	for site in DefinitionsSites.get_tous():
		if site.rencontre != null and not site.gain.is_empty():
			temoin = site
			break
	_verifier(
		temoin != null,
		"Il existe un lieu du catalogue qui a un combat ET un butin (sinon ce test ne mesure rien)"
	)
	if temoin == null:
		_rendre_les_sauvegardes()
		_fin("Le butin d'un lieu du catalogue (combat + butin) est VERSÉ et RACONTÉ au retour")
		return

	# On vient de GAGNER son combat : au retour sur la carte, son butin se ramasse, et le journal doit le dire.
	GameState.butin_en_attente = temoin.id
	GameState.dernier_combat_gagne = true
	var carte := _carte()
	var lignes: Array = carte.get("journal_voyage")
	_verifier(
		not lignes.is_empty(),
		"Le journal RACONTE ce qu'on a ramassé (il est vide : rien n'a été versé ni dit)"
	)
	for ligne in lignes:
		print("    journal du butin : %s" % ligne)
	_verifier(
		GameState.usages_sites.has(temoin.id),
		"…et le lieu est consommé : « %s » a vécu son épreuve" % temoin.id
	)
	_verifier(GameState.butin_en_attente.is_empty(), "…et il n'attend plus rien")
	carte.queue_free()

	_rendre_les_sauvegardes()
	_fin("Le butin d'un lieu du catalogue (combat + butin) est VERSÉ et RACONTÉ au retour")


## ==============================================================================
## 14. LA LISTE ALÉATOIRE D'UN LIEU
## ==============================================================================

## ⭐⭐ Demande de l'auteur, 10 déc. 2026 : « pour les sites (de type site): on peut régler une liste de gains
## fixe, est-ce qu'on pourrait aussi y régler une liste aléatoire comme sur les entités? »
##
## ⚠️ CE QUI EST MESURÉ ICI, et rien d'autre : que la liste aléatoire soit VRAIMENT tirée (un nombre de tirages
## exact, une chance exacte), que la ligne à POIDS NUL ne sorte jamais, et que la liste FIXE tombe en même temps.
## Les formules sont FIXES (aucun dé) : le seul hasard est le CHOIX de la ligne, et il n'y en a qu'une tirable.
func test_un_lieu_tire_aussi_dans_sa_liste_aleatoire() -> void:
	_debut("Un lieu tire aussi dans sa liste aléatoire, avec ses poids et sa chance")
	_isoler_sauvegardes()

	_equipe()
	var camp := GameConstants.RESSOURCE_CAMP
	var bricolage := GameConstants.RESSOURCE_BRICOLAGE
	var filet := _site("filet_d_essai", GameConstants.TYPE_SITE.SITE)
	filet.verbe = "Relever"
	# Un gain FIXE (donné toujours) ET une liste aléatoire de deux entrées : les deux se cumulent.
	var fixe: Array[Dictionary] = [{"ressource": camp, "formule": "1"}]
	filet.gain = fixe
	var sa_table: Array[Dictionary] = [
		{"poids": 0, "ressource": bricolage, "formule": "99"},  # en réserve : ne sort JAMAIS
		{"poids": 10, "ressource": bricolage, "formule": "3"},
	]
	filet.table_de_gain = sa_table
	filet.tirages_de_gain = "2"
	var camp_avant := GameState.get_ressource(camp)
	var bricolage_avant := GameState.get_ressource(bricolage)

	# ⚠️ LA PRÉMISSE : un lieu qui n'a QUE cette liste est utile — sans quoi la carte ne lui ouvrirait même
	# pas son bouton, et le reste du test ne mesurerait rien.
	_verifier(PointInteret.est_utile(filet), "Un lieu qui n'a qu'une liste aléatoire est utile")
	_egal(filet.get_gains_tirables().size(), 1, "La ligne à poids nul n'est pas tirable")

	var carte := _carte()
	GameState.site_actuel = filet
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Un lieu tire aussi dans sa liste aléatoire, avec ses poids et sa chance")
		return

	bouton.pressed.emit()
	_egal(GameState.get_ressource(camp), camp_avant + 1, "Le gain FIXE tombe toujours (il ne dépend pas du tirage)")
	_egal(
		GameState.get_ressource(bricolage), bricolage_avant + 6,
		"…et la liste aléatoire donne deux fois 3 : « 2 » tirages"
	)

	# ⚠️⚠️ LA CHANCE : à 0, la liste ne sort plus — le FIXE, lui, tombe encore. C'est ce qui prouve que la
	# chance et le gain fixe sont deux choses distinctes.
	filet.chance_de_gain = 0
	var bricolage_apres := GameState.get_ressource(bricolage)
	bouton.pressed.emit()
	_egal(GameState.get_ressource(bricolage), bricolage_apres, "À chance 0, la liste aléatoire ne sort plus")
	_egal(GameState.get_ressource(camp), camp_avant + 2, "…mais le gain fixe tombe à chaque fois")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un lieu tire aussi dans sa liste aléatoire, avec ses poids et sa chance")


## ==============================================================================
## 11. L'ÉVÉNEMENT DE RÉUSSITE — LE PENDANT DE L'ÉVÉNEMENT D'ÉCHEC
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « j'ai remarqué sur les sites qu'on a uniquement un évènement
## echec, on ne peut pas paramétrer la même chose pour réussite (ou juste visite s'il n'y a pas de test) ».
##
## `FicheSite.evenement_reussite` est le pendant exact de `evenement_echec` : un `EvenementVoyage` qui résout le
## lieu au succès de l'épreuve ou à la simple visite — texte, effets sur la troupe, or, objets, ressources,
## combat, musique. Renseigné, il REMPLACE geste, gain et rencontre ; vide, rien ne change.
func test_l_evenement_de_reussite_resout_le_lieu() -> void:
	_debut("Un événement de réussite résout le lieu, comme l'événement d'échec")
	_isoler_sauvegardes()

	var temoin := FicheEntite.new()
	temoin.nom = "Témoin"
	temoin.pv_max = 30
	temoin.pv_actuels = 10
	var membres: Array[FicheEntite] = [temoin]

	# --- Ce que l'événement de réussite porte : tout le vocabulaire de l'échec, plus le gain de ressources.
	var reussite := EvenementVoyage.new()
	reussite.nom = "La stèle se lit"
	reussite.texte = "Les glyphes s'éclairent."
	var soin := EffetCapacite.new()
	soin.type = GameConstants.Effect.HEAL
	soin.cible_stat = GameConstants.EffectTarget.HP
	soin.formule = "3"
	var ses_effets: Array[EffetCapacite] = [soin]
	reussite.effets = ses_effets
	reussite.or_gain = "7"
	reussite.objet_gagne = [FicheItem.new()]
	reussite.gain = {"ressource": GameConstants.RESSOURCE_CAMP, "formule": "2"}
	reussite.surprise_possible = false

	var stele := _site("stele_d_essai", GameConstants.TYPE_SITE.SITE)
	stele.evenement_reussite = reussite
	# Ce que le lieu déclarait par ailleurs est REMPLACÉ : un geste qui mord, un gain de site, une rencontre de
	# site. Aucun des trois ne doit se produire.
	stele.geste = FichePlaceable.new()
	var morsure := EffetCapacite.new()
	morsure.type = GameConstants.Effect.DAMAGE
	morsure.cible_stat = GameConstants.EffectTarget.HP
	morsure.formule = "5"
	var effets_du_geste: Array[EffetCapacite] = [morsure]
	stele.geste.effets_utilisation = effets_du_geste
	var gain_du_site: Array[Dictionary] = [{"ressource": GameConstants.RESSOURCE_BRICOLAGE, "formule": "9"}]
	stele.gain = gain_du_site
	stele.rencontre = FicheRencontre.new()
	stele.surprise_possible = true

	_verifier(PointInteret.est_utile(stele), "Un lieu qui n'a qu'un événement de réussite est utile")

	var retour := PointInteret.agir(stele, membres, GameState.get_regles())
	var logs: Array[String] = retour["logs"]
	_verifier(not logs.is_empty(), "L'événement de réussite est raconté : %s" % str(logs))
	_egal(temoin.pv_actuels, 13, "…son effet de soin s'applique à la troupe")
	_egal(int(retour["or"]), 7, "…son or vient dans le retour")
	_egal((retour["objets"] as Array).size(), 1, "…son objet aussi")
	_egal(
		int((retour["ressources"] as Dictionary).get(GameConstants.RESSOURCE_CAMP, 0)), 2,
		"…et son gain de ressources"
	)
	_egal(
		int((retour["ressources"] as Dictionary).get(GameConstants.RESSOURCE_BRICOLAGE, 0)), 0,
		"⚠️ le gain du site est remplacé, pas cumulé"
	)
	_verifier(temoin.pv_actuels > 0, "…et le geste qui mord ne s'est pas appliqué")
	_egal(
		PointInteret.get_la_rencontre(stele), null,
		"la rencontre du site est remplacée par celle de l'événement (aucune ici)"
	)
	_verifier(PointInteret.est_consomme_au_geste(stele), "sans combat dans l'événement, le lieu est consommé au geste")
	var gain_du_lieu := PointInteret.donner_le_gain(stele)
	var gain_du_lieu_logs: Array[String] = gain_du_lieu["logs"]
	var gain_du_lieu_ressources: Dictionary = gain_du_lieu["ressources"]
	_egal(int(gain_du_lieu["or"]), 0, "le gain du site ne vient plus en plus de l'événement (ni or)")
	_verifier(gain_du_lieu_ressources.is_empty(), "…ni ressources")
	_verifier(gain_du_lieu_logs.is_empty(), "…ni ligne de journal")

	# --- Une rencontre DANS l'événement de réussite : c'est elle le combat du lieu, et elle a sa surprise à elle.
	var embusque := EvenementVoyage.new()
	embusque.rencontre = FicheRencontre.new()
	embusque.surprise_possible = false
	var tombe := _site("tombe_d_essai", GameConstants.TYPE_SITE.SITE)
	tombe.evenement_reussite = embusque
	_verifier(
		not PointInteret.est_consomme_au_geste(tombe),
		"un événement de réussite à combat se consomme après la victoire"
	)
	_egal(PointInteret.get_la_rencontre(tombe), embusque.rencontre, "…et c'est sa rencontre qui est proposée")
	_verifier(not PointInteret.la_rencontre_surprend(tombe), "…avec son propre surprise_possible")
	var retour_combat := PointInteret.agir(tombe, membres, GameState.get_regles())
	_egal(retour_combat["rencontre"], embusque.rencontre, "le retour de la réussite transporte la rencontre")
	_verifier(not bool(retour_combat["surprise_possible"]), "…et sa surprise")

	# --- Sans événement de réussite : rien ne change (le geste et la rencontre du site parlent comme avant).
	var ancien := _site("ancien_d_essai", GameConstants.TYPE_SITE.SITE)
	ancien.rencontre = FicheRencontre.new()
	ancien.surprise_possible = false
	_verifier(not PointInteret.est_consomme_au_geste(ancien), "un lieu à rencontre (sans événement) attend la victoire")
	_egal(PointInteret.get_la_rencontre(ancien), ancien.rencontre, "…et propose sa rencontre")
	_verifier(not PointInteret.la_rencontre_surprend(ancien), "…avec sa surprise à lui")

	_rendre_les_sauvegardes()
	_fin("Un événement de réussite résout le lieu, comme l'événement d'échec")


## Le BRANCHEMENT de la carte : c'est elle qui verse ce que le retour de la réussite promet (or, ressources,
## objets), marque le lieu consommé, ou pose son combat quand l'événement de réussite en porte un.
func test_la_carte_applique_l_evenement_de_reussite() -> void:
	_debut("La carte verse ce que l'événement de réussite promet et pose son combat")
	_isoler_sauvegardes()
	_equipe()

	var stele := _site("stele_carte_essai", GameConstants.TYPE_SITE.SITE)
	var reussite := EvenementVoyage.new()
	reussite.nom = "La stèle se lit"
	reussite.or_gain = "7"
	reussite.gain = {"ressource": GameConstants.RESSOURCE_CAMP, "formule": "2"}
	stele.evenement_reussite = reussite

	var or_avant := GameState.gold
	var camp_avant := GameState.get_ressource(GameConstants.RESSOURCE_CAMP)
	var carte := _carte()
	GameState.site_actuel = stele
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'entrée")
	if bouton == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("La carte verse ce que l'événement de réussite promet et pose son combat")
		return

	bouton.pressed.emit()
	_egal(GameState.gold, or_avant + 7, "L'or de l'événement de réussite est versé à la bourse")
	_egal(
		GameState.get_ressource(GameConstants.RESSOURCE_CAMP), camp_avant + 2,
		"…et son gain de ressources à la réserve"
	)
	_verifier(GameState.usages_sites.has("stele_carte_essai"), "…et le lieu est consommé (il a été vécu)")
	_verifier(
		str(carte.get("journal_voyage")).contains("La stèle se lit"),
		"…et le journal dit son nom : %s" % str(carte.get("journal_voyage"))
	)

	# Un événement de réussite qui porte une rencontre : le combat est proposé, le lieu attend la victoire.
	var autre := _site("stele_combat_essai", GameConstants.TYPE_SITE.SITE)
	var embusque := EvenementVoyage.new()
	embusque.rencontre = FicheRencontre.new()
	embusque.surprise_possible = false
	autre.evenement_reussite = embusque
	GameState.site_actuel = autre
	carte.call("_rafraichir_les_commandes")
	var bouton_autre := _bouton_entrer(carte)
	_verifier(bouton_autre != null, "La carte a bien son bouton pour l'autre lieu")
	if bouton_autre != null:
		bouton_autre.pressed.emit()
		_verifier(
			carte.get("_combat_en_attente") != null,
			"la rencontre de l'événement de réussite est proposée, jamais imposée"
		)
		_egal(
			GameState.butin_en_attente, "stele_combat_essai",
			"…et la partie retient quel lieu attend son combat"
		)
		_verifier(
			not GameState.usages_sites.has("stele_combat_essai"),
			"…et ce lieu-là n'est pas encore consommé"
		)

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("La carte verse ce que l'événement de réussite promet et pose son combat")


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « le journal doit défiler automatiquement vers sa dernière ligne
## quand il devient grand ».
##
## Le journal de la carte est un `Label` dans un `ScrollContainer` (`Defilement`) : à chaque affichage, le
## défilement redescend sur la dernière ligne — en différé, car la barre ne connaît sa hauteur qu'après la mise
## en page (même geste que le journal du donjon, `Dungeon._mettre_le_journal_en_bas`). Un journal court reste en
## haut.
func test_le_journal_de_la_carte_defile_jusqu_a_la_derniere_ligne() -> void:
	_debut("Le journal de la carte défile jusqu'à sa dernière ligne")
	_isoler_sauvegardes()
	_equipe()
	var carte := _carte()
	var defilement := carte.get("defilement_journal") as ScrollContainer
	_verifier(defilement != null, "La carte a bien sa zone de défilement")
	if defilement == null:
		carte.queue_free()
		_rendre_les_sauvegardes()
		_fin("Le journal de la carte défile jusqu'à sa dernière ligne")
		return

	var lignes: Array[String] = []
	for i in 120:
		lignes.append("Ligne %d du journal de voyage" % i)
	carte.call("_afficher_journal", lignes)
	# Le défilement se fait en différé : deux frames laissent la mise en page et la barre se calculer.
	await get_tree().process_frame
	await get_tree().process_frame
	var barre := defilement.get_v_scroll_bar()
	_verifier(
		barre.max_value > 0.0,
		"Avec 120 lignes, le journal dépasse la zone (max_value=%.1f)" % barre.max_value
	)
	_verifier(
		defilement.scroll_vertical > 0,
		"…et le défilement est descendu (scroll_vertical=%d)" % defilement.scroll_vertical
	)
	_verifier(
		float(defilement.scroll_vertical) >= barre.max_value - barre.page - 1.0,
		"…jusqu'en bas, sur la dernière ligne (scroll=%d, bas=%d)" % [
			defilement.scroll_vertical, int(barre.max_value - barre.page)
		]
	)

	# Un petit journal tient dans la zone : rien à dépasser, le défilement reste en haut.
	var courtes: Array[String] = ["Une seule ligne."]
	carte.call("_afficher_journal", courtes)
	await get_tree().process_frame
	await get_tree().process_frame
	_egal(defilement.scroll_vertical, 0, "Un journal court reste en haut")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Le journal de la carte défile jusqu'à sa dernière ligne")


## ==============================================================================
## 11. UN POINT D'INTÉRÊT À ÉCRAN (LE RELAIS) REÇOIT L'ÉQUIPE, ET UN LIEU VIDE NE PROPOSE PAS UN BOUTON MORT
## ==============================================================================

## ⭐⭐⭐ DÉFAUT SIGNALÉ PAR L'AUTEUR : « le site relais du col est censé proposer une auberge mais il ne se
## passe rien quand on clique sur le bouton Explorer lorsqu'on l'a atteint ».
## Deux moitiés dans la même règle : un point d'intérêt qui DÉCLARE UN ÉCRAN (`FicheSite.ecran`) l'ouvre, et
## l'équipe qui le visite — restée SUR LA CARTE — est prise en charge par le service (auberge, temple) ; un
## point d'intérêt VIDE, lui, n'offre plus un bouton qui ne fait rien.
func test_un_point_d_interet_a_ecran_recoit_l_equipe_et_rend_la_main_a_la_carte() -> void:
	_debut("Un point d'intérêt à écran reçoit l'équipe, et un lieu vide ne propose pas un bouton mort")
	_isoler_sauvegardes()

	var equipe := _equipe()
	var relais := _site("relais_d_essai", GameConstants.TYPE_SITE.SITE)
	relais.has_inn = true
	relais.ecran = GameConstants.INN_HUB
	var vide := _site("vide_d_essai", GameConstants.TYPE_SITE.SITE)
	# ⚠️ Les deux points d'intérêt sont DÉCLARÉS dans la région jouée : sans cela `get_site_equipe` retombe sur
	# le lieu de départ (la ville de la guilde), et l'essai croirait que l'équipe est en ville.
	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.nom = "Région d'essai"
	region.sites = [relais, vide] as Array[FicheSite]
	GameState.region = region
	_egal(GameState.teleporter_equipe(equipe, relais), GameConstants.INN_HUB,
		"Un point d'intérêt qui déclare un écran l'ouvre")
	_verifier(equipe.sur_la_carte, "…et l'équipe reste SUR LA CARTE, pas dedans")
	_verifier(GameState.equipe_active_est_recue(), "L'équipe sur place est PRISE EN CHARGE par le service")
	_verifier(GameState.get_equipes_a_l_auberge().has(equipe),
		"L'auberge du relais la propose à l'hébergement")
	_verifier(GameState.personnage_est_a_l_auberge(equipe.membres[0]),
		"…et ses membres sont dans la liste du temple et de l'entraînement")
	_egal(GameState.get_ecran_de_retour_d_un_service(), GameConstants.WORLDMAP,
		"En quittant l'auberge, on revient SUR LA CARTE, là où l'équipe s'était arrêtée")

	# LA CONTRE-ÉPREUVE : sans écran, un point d'intérêt n'est pas un service — rien ne le reçoit.
	_egal(GameState.get_site_equipe(equipe), relais, "L'équipe est bien comptée au relais (prémisse)")
	_egal(GameState.teleporter_equipe(equipe, vide), GameConstants.WORLDMAP,
		"Un point d'intérêt sans écran laisse sur la carte")
	_verifier(not GameState.equipe_active_est_recue(), "Sans écran, il ne prend personne en charge")
	_verifier(not GameState.get_equipes_a_l_auberge().has(equipe),
		"…et l'équipe n'est plus dans la liste de l'auberge")
	_verifier(not PointInteret.est_utile(vide), "Un point d'intérêt vide n'a rien à offrir")

	# Le service de la VILLE, lui, rend toujours le hub : c'est le cas ordinaire, qui ne bouge pas.
	equipe.sur_la_carte = false
	_egal(GameState.get_ecran_de_retour_d_un_service(), GameConstants.TOWN_HUB,
		"Un service de la ville rend le hub de la ville")

	# LA CARTE : le bouton ne s'ouvre plus sur un lieu vide, et il ouvre bien l'écran du relais.
	var carte := _carte()
	GameState.site_actuel = vide
	carte.call("_rafraichir_les_commandes")
	var bouton := _bouton_entrer(carte)
	_verifier(bouton != null, "La carte a bien son bouton d'action")
	if bouton != null:
		_verifier(bouton.disabled, "Un point d'intérêt vide ferme son bouton au lieu de ne rien faire")
		_verifier(bouton.tooltip_text.contains(
				Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_RIEN_A_FAIRE")),
			"…et le survol dit pourquoi : « %s »" % bouton.tooltip_text)
	GameState.site_actuel = relais
	equipe.sur_la_carte = true
	carte.call("_rafraichir_les_commandes")
	if bouton != null:
		_verifier(not bouton.disabled, "Un point d'intérêt à écran rouvre son bouton")
	_egal(carte.call("entrer_dans_le_lieu"), GameConstants.INN_HUB,
		"Le geste d'entrée mène bien à l'écran que la fiche déclare")

	carte.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt à écran reçoit l'équipe, et un lieu vide ne propose pas un bouton mort")


## ==============================================================================
## 12. UN POINT D'INTÉRÊT À PLUSIEURS SERVICES OUVRE LE HUB, QUI GRISE CE QUE LE LIEU N'OFFRE PAS
## ==============================================================================

## ⭐⭐ DÉCISION DE L'AUTEUR : « si un site propose plusieurs services, on ne peut pas simplement utiliser le
## townhub et griser les boutons des services non accessibles sur le site ? » — OUI. Un relais à auberge et
## comptoir n'a pas d'écran à lui : il déclare `ecran = TOWN_HUB`, le hub reste sur le lieu (au lieu de
## basculer sur la ville de la guilde) et grise les services que la fiche ne déclare pas. Ses sous-écrans
## (auberge, marché) rendent la main au hub du relais, et c'est le bouton de sortie qui ramène sur la carte.
func test_un_point_d_interet_a_plusieurs_services_ouvre_le_hub_et_grise_le_reste() -> void:
	_debut("Un point d'intérêt à plusieurs services ouvre le hub, qui grise ce que le lieu n'offre pas")
	_isoler_sauvegardes()
	var equipe := _equipe()
	var relais := _site("relais_hub_d_essai", GameConstants.TYPE_SITE.SITE)
	relais.has_inn = true
	relais.has_merchant = true
	relais.ecran = GameConstants.TOWN_HUB
	var region := FicheRegion.new()
	region.id = "region_hub_d_essai"
	region.nom = "Région du relais"
	region.sites = [relais] as Array[FicheSite]
	GameState.region = region
	_egal(GameState.teleporter_equipe(equipe, relais), GameConstants.TOWN_HUB,
		"Un point d'intérêt qui déclare le hub l'ouvre")
	_verifier(equipe.sur_la_carte, "…et l'équipe reste sur la carte (un relais n'est pas une ville)")
	_egal(GameState.get_ecran_de_retour_d_un_service(), GameConstants.TOWN_HUB,
		"Depuis l'auberge ou le marché du relais, on revient au HUB du relais, pas directement à la carte")

	var hub: Control = (load(GameConstants.TOWN_HUB) as PackedScene).instantiate()
	add_child(hub)
	_egal(GameState.site_actuel, relais, "Le hub reste sur le relais, il ne bascule pas sur la ville de la guilde")
	_verifier(GameState.hub_est_sur_le_site_actuel(), "…et la règle du hub le confirme")
	for nom in ["Auberge", "Marchand"]:
		var ouvert := hub.find_child(nom, true, false) as Button
		_verifier(ouvert != null and not ouvert.disabled, "%s est ouvert : le relais le propose" % nom)
	for nom in ["GestionEquipe", "Temple", "TrainingGrounds"]:
		var ferme := hub.find_child(nom, true, false) as Button
		_verifier(ferme != null and ferme.disabled, "%s est grisé : le relais ne le propose pas" % nom)
		_verifier(ferme != null and not ferme.tooltip_text.is_empty(), "…et le survol dit pourquoi")
	var retour := hub.find_child("BtnExploreStart", true, false) as Button
	_verifier(retour != null and retour.text == Traduction.texte("COMMON_RETOUR_A_LA_CARTE_TEXT"),
		"Le bouton de sortie dit qu'il ramène sur la carte : « %s »" % (retour.text if retour != null else ""))
	# La sortie du hub ramène l'équipe sur la carte, devant le relais.
	_egal(hub.call("preparer_le_depart"), GameConstants.WORLDMAP, "Quitter le hub du relais ouvre la carte")
	_verifier(equipe.sur_la_carte, "…l'équipe reste sur la carte")
	_egal(equipe.site_id, relais.id, "…devant le relais")

	hub.queue_free()
	_rendre_les_sauvegardes()
	_fin("Un point d'intérêt à plusieurs services ouvre le hub, qui grise ce que le lieu n'offre pas")
