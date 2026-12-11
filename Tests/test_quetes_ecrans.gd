extends Node

## LES DEUX ÉCRANS DES QUÊTES — le journal et le tableau des contrats.
##
## ⭐⭐⭐ CE QU'ON MESURE ICI : ce que le JOUEUR voit et ce que ses clics FONT. Les deux écrans n'ont aucune
## règle à eux (elles sont dans `Quetes`) : un test qui les conduit vérifie donc surtout trois choses —
## que ce qui doit s'afficher s'affiche (les trois temps d'un contrat, les objectifs avec leur compte), que
## ce qui ne peut pas se faire est GRISÉ avec sa raison, et que la RÉCOMPENSE d'une remise est vraiment
## posée (l'or, les objets, les ressources, l'XP) — une seule fois.
##
## ⚠️ IL MÈNE SES PROPRES QUÊTES ET SON PROPRE MATÉRIEL : rien de l'auteur n'est recopiés (règle du projet).
## ⚠️⚠️ IL REDIRIGE LES SAUVEGARDES : une remise et une acceptation sauvegardent la partie.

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


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test quetes ecrans"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DirAccess.make_dir_recursive_absolute("user://sauvegardes_test/regions")
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## ⚠️ UNE QUÊTE MONTÉE PAR LE TEST : identifiant d'essai, aucune donnée de l'auteur recopiée.
func _une_quete(
	id: String, nom: String, type: GameConstants.TypeObjectif, cle: String = "", quantite: int = 1
) -> FicheQuete:
	var objectif := ObjectifQuete.new()
	objectif.type = type
	objectif.cle = cle
	objectif.quantite = quantite
	var quete := FicheQuete.new()
	quete.id = id
	quete.nom = nom
	quete.objectifs.append(objectif)
	return quete


## Une ÉQUIPE active d'un seul membre : celui qui reçoit l'XP d'une remise, et l'« équipe présente » que
## l'écran lit (`_membres_presents`).
func _une_equipe() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Témoin"
	perso.pv_max = 20
	perso.pv_actuels = 20
	GameState.guilde_personnages.append(perso)
	var equipe := GameState.creer_equipe("Les Témoins")
	GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	return perso


func _le_journal() -> JournalDesQuetes:
	var ecran := JournalDesQuetes.new()
	add_child(ecran)
	return ecran


func _le_tableau(donneur: String = "") -> TableauDesContrats:
	var ecran := TableauDesContrats.new()
	add_child(ecran)
	ecran.ouvrir(donneur)
	return ecran


func _un_bouton(ecran: Control, nom: String) -> Button:
	return ecran.find_child(nom, true, false) as Button


## Le TEXTE de la liste d'un écran, ligne à ligne : c'est ce que l'œil lit, et rien d'autre.
func _les_lignes(liste: VBoxContainer) -> Array[String]:
	var textes: Array[String] = []
	for enfant in liste.get_children():
		if enfant is Label:
			textes.append((enfant as Label).text)
		else:
			for sous in enfant.find_children("*", "Label", true, false):
				textes.append((sous as Label).text)
	return textes


## ==============================================================================
## 1. LE JOURNAL
## ==============================================================================

func test_le_journal_montre_ce_que_les_quetes_disent() -> void:
	_debut("Le journal montre, dans l'ordre, ce que les quêtes ont raconté")
	_isoler_sauvegardes()
	var journal := _le_journal()

	# ⚠️ UNE PARTIE NEUVE N'A RIEN VÉCU : le journal le DIT, il ne laisse pas un écran vide (un écran vide
	# fait croire à un bug).
	journal.rafraichir()
	_egal(_les_lignes(journal._liste).size(), 1, "Un journal vide ne porte qu'une ligne")
	_verifier(
		_les_lignes(journal._liste)[0].contains("Rien à raconter"),
		"…et elle dit qu'il n'y a rien à raconter"
	)

	# DEUX QUÊTES, TROIS FAITS : c'est le GUICHET qui écrit (voir Quetes._noter), pas le test.
	var premiere := _une_quete("essai_journal_1", "La première", GameConstants.TypeObjectif.EXPLORER, "", 1)
	Quetes.accepter(premiere)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 1.0)
	var seconde := _une_quete("essai_journal_2", "La seconde", GameConstants.TypeObjectif.EXPLORER, "", 5)
	Quetes.accepter(seconde)
	journal.rafraichir()

	var lignes := _les_lignes(journal._liste)
	_egal(lignes.size(), GameState.journal_des_quetes.size(), "Le journal montre TOUT ce qui a été dit")
	# ⚠️ L'ORDRE EST CELUI DES FAITS : accepter (« Nouvelle quête »), puis les DEUX phrases du guichet —
	# accomplir le seul objectif d'une quête la rend aussi « prête à être rendue » —, puis la seconde quête.
	_verifier(lignes[0].contains("Nouvelle quête"), "La première ligne annonce la quête")
	_verifier(lignes[1].contains("Objectif accompli"), "…la deuxième, l'objectif accompli")
	_verifier(lignes[2].contains("prête à être rendue"), "…la troisième, la quête prête")
	_verifier(lignes[3].contains("La seconde"), "…et la quête suivante vient après")

	# LES DEUX COULEURS : c'est la PHRASE qui décide (voir les mots de Quetes), pas l'écran.
	_egal(journal._teinte("Objectif accompli : X"), JournalDesQuetes.COULEUR_SUCCES, "« accompli » se lit en vert")
	_egal(journal._teinte("Quête échouée : X"), JournalDesQuetes.COULEUR_ECHEC, "« échoué » se lit en rouge")
	_egal(journal._teinte("Nouvelle quête : X"), JournalDesQuetes.COULEUR_INFO, "le reste reste clair")
	remove_child(journal)
	journal.free()
	_rendre_les_sauvegardes()
	_fin("Le journal montre, dans l'ordre, ce que les quêtes ont raconté")


## ==============================================================================
## 2. LE TABLEAU — CE QU'IL MONTRE
## ==============================================================================

func test_le_tableau_montre_les_trois_temps() -> void:
	_debut("Le tableau montre ce qui est à prendre, ce qui est en cours et ce qui est passé")
	_isoler_sauvegardes()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	# À PRENDRE : une quête de CE lieu… et une d'un AUTRE, qui ne doit pas apparaître ici.
	# ⚠️ ON LES FAIT CONNAÎTRE SANS LES PRENDRE (voir Quetes.enregistrer) : c'est ainsi qu'une quête hors
	# dossier entre dans les listes — sans quoi il n'y aurait rien à proposer ici.
	var du_lieu := _une_quete("essai_contrat_ici", "Le contrat du lieu", GameConstants.TypeObjectif.EXPLORER, "", 3)
	du_lieu.donneur = "cendregarde"
	du_lieu.or_gain = "2d6"
	du_lieu.xp = 11
	var d_ailleurs := _une_quete("essai_contrat_ailleurs", "Le contrat d'ailleurs", GameConstants.TypeObjectif.EXPLORER, "", 3)
	d_ailleurs.donneur = "cryptes_cendregarde"
	Quetes.enregistrer(du_lieu)
	Quetes.enregistrer(d_ailleurs)

	# EN COURS : une quête à moitié faite (deux objectifs, un seul rempli).
	# ⚠️ LES PHRASES SONT ÉCRITES ICI, comme l'auteur les écrira dans sa fiche : ce qu'on mesure est
	# l'AFFICHAGE (« — fait » / « — 0/3 »), jamais la phrase de secours.
	var en_cours := _une_quete("essai_contrat_cours", "Le contrat en cours", GameConstants.TypeObjectif.EXPLORER, "", 2)
	en_cours.objectifs[0].phrase = "Explorer deux cases"
	en_cours.objectifs.append(_un_objectif(GameConstants.TypeObjectif.DESAMORCER, "", 3, "Désamorcer trois pièges"))
	en_cours.donneur = "cendregarde"
	Quetes.accepter(en_cours)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 2.0)

	# PASSÉ : une accomplie (il faut la rendre pour qu'elle le soit).
	var finie := _une_quete("essai_contrat_fini", "Le contrat accompli", GameConstants.TypeObjectif.EXPLORER, "", 1)
	Quetes.accepter(finie)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 1.0)
	Quetes.remettre(finie)

	var tableau := _le_tableau("cendregarde")
	var lignes := _les_lignes(tableau._liste)
	var tout := "\n".join(lignes)
	_verifier(tout.contains("Le contrat du lieu"), "Le contrat du lieu est proposé")
	_verifier(not tout.contains("Le contrat d'ailleurs"), "…et celui d'un autre lieu ne l'est pas")
	_verifier(tout.contains("Le contrat en cours"), "La quête en cours est là")
	_verifier(tout.contains("Explorer deux cases — fait"), "…avec son objectif accompli : %s" % tout)
	_verifier(tout.contains("Désamorcer trois pièges — 0/3"), "…et celui qui reste à faire")
	_verifier(tout.contains("Le contrat accompli"), "La quête accomplie est au passé")
	_verifier(tout.contains("2d6 po") and tout.contains("11 XP"), "Ce qu'un contrat paie est annoncé")
	remove_child(tableau)
	tableau.free()
	_rendre_les_sauvegardes()
	_fin("Le tableau montre ce qui est à prendre, ce qui est en cours et ce qui est passé")


func _un_objectif(type: GameConstants.TypeObjectif, cle: String, quantite: int, phrase: String) -> ObjectifQuete:
	var objectif := ObjectifQuete.new()
	objectif.type = type
	objectif.cle = cle
	objectif.quantite = quantite
	objectif.phrase = phrase
	return objectif


## ==============================================================================
## 3. PRENDRE — ET CE QUI EMPÊCHE DE PRENDRE
## ==============================================================================

func test_prendre_au_tableau() -> void:
	_debut("Le bouton « Prendre » accepte la quête, et il est grisé quand elle ne se prend pas")
	_isoler_sauvegardes()
	var possible := _une_quete("essai_prendre", "Le contrat prenable", GameConstants.TypeObjectif.EXPLORER, "", 2)
	var trop_haute := _une_quete("essai_trop_haute", "Le contrat trop haut", GameConstants.TypeObjectif.EXPLORER, "", 2)
	trop_haute.niveau_requis = 9999
	Quetes.enregistrer(possible)
	Quetes.enregistrer(trop_haute)
	var tableau := _le_tableau("")

	var bouton := _un_bouton(tableau, "BtnPrendre_essai_prendre")
	_verifier(bouton != null, "Le contrat prenable a son bouton")
	if bouton != null:
		_verifier(not bouton.disabled, "…et il est actif")
		bouton.pressed.emit()
	_verifier(Quetes.est_acceptee(possible.id), "Le clic a accepté la quête")
	_verifier(
		Quetes.est_acceptee(possible.id) and tableau._label_message.text.contains("Nouvelle quête"),
		"…et l'écran a dit ce qui venait de se passer : %s" % tableau._label_message.text
	)

	# ⚠️⚠️ CE QUI NE SE PREND PAS RESTE À SA PLACE, GRISÉ, AVEC SA RAISON : la cacher ferait croire qu'elle
	# n'existe pas, alors que c'est justement celle qu'on veut atteindre un jour.
	var grise := _un_bouton(tableau, "BtnPrendre_essai_trop_haute")
	_verifier(grise != null, "Le contrat trop haut est montré")
	if grise != null:
		_verifier(grise.disabled, "…mais son bouton est grisé")
		_verifier(
			grise.tooltip_text.contains("niveau"),
			"…et l'info-bulle dit pourquoi : %s" % grise.tooltip_text
		)
	remove_child(tableau)
	tableau.free()
	_rendre_les_sauvegardes()
	_fin("Le bouton « Prendre » accepte la quête, et il est grisé quand elle ne se prend pas")


## ==============================================================================
## 4. RENDRE — CE QUE LA RÉCOMPENSE POSE VRAIMENT
## ==============================================================================

func test_rendre_paie_ce_que_la_fiche_annonce() -> void:
	_debut("Rendre une quête pose sa récompense — or, objets, ressources, XP — une seule fois")
	_isoler_sauvegardes()
	var temoin := _une_equipe()
	var ressource := str(GameConstants.RESSOURCES.keys()[0])
	var objet: FicheItem = CatalogueObjets.get_tous()[0] if not CatalogueObjets.get_tous().is_empty() else null
	_verifier(objet != null, "Le catalogue porte au moins un objet")

	var quete := _une_quete("essai_rendre", "Le contrat à rendre", GameConstants.TypeObjectif.EXPLORER, "", 1)
	quete.or_gain = "2d6"
	quete.xp = 13
	quete.ressources = {ressource: 2}
	if objet != null:
		quete.objets.append(objet)

	# TANT QUE L'OBJECTIF N'EST PAS FAIT, ON NE REND RIEN : le bouton est grisé et le dit.
	var tableau := _le_tableau("")
	Quetes.accepter(quete)
	tableau.rafraichir()
	var grise := _un_bouton(tableau, "BtnRendre_essai_rendre")
	_verifier(grise != null and grise.disabled, "Un objectif qui reste grise le bouton « Rendre »")
	if grise != null:
		_verifier(
			grise.tooltip_text.contains("objectif"),
			"…et l'info-bulle dit lequel manque : %s" % grise.tooltip_text
		)

	# L'OBJECTIF EST FAIT : le bouton s'ouvre, et le clic paie.
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 1.0)
	tableau.rafraichir()
	var or_avant := GameState.gold
	var ressource_avant := int(GameState.get_ressource(ressource))
	var objets_avant := GameState.inventaire_guilde.size()
	var xp_avant := temoin.xp_actuelle
	var ouvrable := _un_bouton(tableau, "BtnRendre_essai_rendre")
	_verifier(ouvrable != null and not ouvrable.disabled, "L'objectif fait ouvre le bouton")
	if ouvrable != null:
		ouvrable.pressed.emit()

	_verifier(Quetes.est_terminee(quete.id), "La quête est accomplie")
	_verifier(GameState.gold > or_avant, "L'or est entré dans la bourse (%d → %d)" % [or_avant, GameState.gold])
	_egal(
		int(GameState.get_ressource(ressource)), ressource_avant + 2,
		"Les ressources sont entrées au camp"
	)
	_egal(GameState.inventaire_guilde.size(), objets_avant + 1, "L'objet est dans la réserve de la guilde")
	_egal(temoin.xp_actuelle, xp_avant + quete.xp, "Chaque membre présent a reçu l'XP annoncée")
	_verifier(
		tableau._label_message.text.contains("Quête accomplie"),
		"L'écran a raconté la remise : %s" % tableau._label_message.text
	)
	_verifier(
		_le_journal_contient("Quête accomplie"),
		"…et le journal des quêtes l'a retenu"
	)

	# ⚠️⚠️ ON NE REND PAS DEUX FOIS : la quête est sortie des « en cours » (donc plus de bouton), et un
	# second clic n'existe plus. Ce qu'on mesure ici, c'est que la récompense ne retombe pas.
	var or_apres := GameState.gold
	var encore := _un_bouton(tableau, "BtnRendre_essai_rendre")
	_verifier(encore == null, "Le bouton « Rendre » a disparu du tableau")
	_egal(GameState.gold, or_apres, "…et l'or n'a pas bougé")
	remove_child(tableau)
	tableau.free()
	_rendre_les_sauvegardes()
	_fin("Rendre une quête pose sa récompense — or, objets, ressources, XP — une seule fois")


func _le_journal_contient(morceau: String) -> bool:
	for ligne in GameState.journal_des_quetes:
		if ligne.contains(morceau):
			return true
	return false


## ==============================================================================
## 5. ABANDONNER — CE QUE ÇA CHANGE
## ==============================================================================

func test_abandonner_au_tableau() -> void:
	_debut("Le bouton « Abandonner » annule la quête, et elle se repropose")
	_isoler_sauvegardes()
	var quete := _une_quete("essai_abandon_ecran", "Le contrat qu'on laisse", GameConstants.TypeObjectif.EXPLORER, "", 5)
	Quetes.accepter(quete)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 3.0)
	var tableau := _le_tableau("")
	_egal(Quetes.get_progres(quete.id), [3], "Trois cases de faites avant l'abandon")

	var bouton := _un_bouton(tableau, "BtnAbandonner_essai_abandon_ecran")
	_verifier(bouton != null, "La quête en cours a son bouton « Abandonner »")
	if bouton != null:
		bouton.pressed.emit()

	_egal(Quetes.get_etat(quete.id), Quetes.JAMAIS_VUE, "L'abandon a annulé la quête")
	_egal(Quetes.get_progres(quete.id), [], "…progression comprise")
	_verifier(
		_un_bouton(tableau, "BtnAbandonner_essai_abandon_ecran") == null,
		"…elle n'est plus dans les quêtes en cours"
	)
	var proposee := false
	for candidate in Quetes.get_propositions(""):
		if candidate.id == quete.id:
			proposee = true
	_verifier(proposee, "…et elle se repropose au tableau")
	remove_child(tableau)
	tableau.free()
	_rendre_les_sauvegardes()
	_fin("Le bouton « Abandonner » annule la quête, et elle se repropose")
