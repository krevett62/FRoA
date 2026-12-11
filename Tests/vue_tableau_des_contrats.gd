extends Control

## LE HARNAIS DU TABLEAU DES CONTRATS — pour VOIR les quatre états d'un coup d'œil.
##
## ⭐⭐ Il garnit le tableau pour que TOUT soit visible en une fois : ce qui est à prendre (dont un contrat
## impossible à prendre, avec sa raison dans l'info-bulle), ce qui est en cours (dont une quête PRÊTE à
## être rendue, et une à moitié faite), et ce qui est au passé (une accomplie, une échouée).
## ⚠️ Les quêtes sont montées ICI, sauf celle du dossier de l'auteur — qui apparaît dans « À PRENDRE »
## parce qu'elle est proposée à Cendregarde, le lieu du harnais.

const CHEMIN_TABLEAU := "res://Scenes/Hub/tableau_des_contrats.gd"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais contrats"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.gold = 120

	var equipe := GameState.creer_equipe("Les Contractants")
	for nom in ["Armand", "Berthe", "Célestin"]:
		var perso := _un_membre(nom)
		GameState.guilde_personnages.append(perso)
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)

	# → À PRENDRE (une seule : la quête de l'auteur, proposée à Cendregarde).
	#    ⚠️ Et une quête INATTEIGNABLE, pour voir le bouton grisé et sa raison au survol.
	var trop_haute := _une_quete("harnais_contrats_trop_haute", "Le contrat qu'on ne peut pas prendre", [
		_objectif(GameConstants.TypeObjectif.EXPLORER, "", 5, "Explorer cinq cases"),
	])
	trop_haute.niveau_requis = 9
	# Elle n'est jamais acceptée : c'est la raison qui la garde au tableau.

	# → EN COURS : une à moitié faite, une PRÊTE (le bouton « Rendre » est alors le seul actif).
	# ⚠️ LES NOMBRES SONT GRANDS DEVANT CE QUE LE HARNAIS SIGNALE : un signal touche TOUTES les quêtes en
	# cours (voir Quetes.signaler), donc une quête montée à 2 désamorçages se retrouve finie dès que le
	# harnais en signale deux pour ses autres quêtes. Ce qu'on veut VOIR, c'est un « Rendre » grisé.
	var moitie := _une_quete("harnais_contrats_moitie", "La quête à moitié faite", [
		_objectif(GameConstants.TypeObjectif.EXPLORER, "", 12, "Explorer douze cases"),
		_objectif(GameConstants.TypeObjectif.DESAMORCER, "", 5, "Désamorcer cinq pièges"),
	])
	Quetes.accepter(moitie)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 4.0)

	var prete := _une_quete("harnais_contrats_prete", "La quête prête à être rendue", [
		_objectif(GameConstants.TypeObjectif.DESAMORCER, "", 1, "Désamorcer un piège"),
	])
	Quetes.accepter(prete)
	Quetes.signaler(GameConstants.TypeObjectif.DESAMORCER, "", 1.0)

	# → AU PASSÉ : une accomplie (remise, donc payée), une échouée (son délai est tombé).
	var accomplie := _une_quete("harnais_contrats_accomplie", "La quête accomplie", [
		_objectif(GameConstants.TypeObjectif.DESAMORCER, "", 1, "Désamorcer un piège"),
	])
	Quetes.accepter(accomplie)
	Quetes.signaler(GameConstants.TypeObjectif.DESAMORCER, "", 1.0)
	Quetes.remettre(accomplie, equipe.membres)

	var echouee := _une_quete("harnais_contrats_echouee", "La quête échouée", [
		_objectif(GameConstants.TypeObjectif.EXPLORER, "", 99, "Explorer tout le donjon"),
	])
	echouee.duree_heures = 1.0
	Quetes.accepter(echouee)
	GameState.avancer_le_temps(2.0, 0.0)

	var ecran: TableauDesContrats = (load(CHEMIN_TABLEAU) as GDScript).new()
	add_child(ecran)
	ecran.ouvrir("cendregarde")


func _une_quete(id: String, nom: String, objectifs: Array[ObjectifQuete]) -> FicheQuete:
	var quete := FicheQuete.new()
	quete.id = id
	quete.nom = nom
	quete.resume = "Une quête montée par le harnais."
	quete.texte = "On vous regarde, et on attend."
	quete.donneur = "cendregarde"
	quete.objectifs.assign(objectifs)
	quete.or_gain = "2d6"
	quete.xp = 25
	return quete


func _objectif(type: GameConstants.TypeObjectif, cle: String, quantite: int, phrase: String) -> ObjectifQuete:
	var objectif := ObjectifQuete.new()
	objectif.type = type
	objectif.cle = cle
	objectif.quantite = quantite
	objectif.phrase = phrase
	return objectif


func _un_membre(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.classe = GameConstants.Classes.GUERRIER
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso
