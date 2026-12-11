extends Control

## LE HARNAIS DU JOURNAL DES QUÊTES — pour VOIR le journal tel qu'il sera.
##
## ⭐⭐ Il ne fabrique AUCUNE phrase à la main : il fait vivre de vraies quêtes (il en accepte une montée
## ici, il la fait avancer, il en fait échouer une autre) et c'est le GUICHET qui écrit dans le journal
## (voir Quetes._noter). Ce qu'on regarde est donc le texte du jeu, au mot près — y compris ses deux
## couleurs (vert « accompli », rouge « échoué »).

const CHEMIN_JOURNAL := "res://Scenes/Commun/journal_des_quetes.gd"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais journal"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	# 1. UNE QUÊTE QU'ON PREND, ET QU'ON FAIT AVANCER : deux objectifs, dont un accompli.
	var chasse := _une_quete("harnais_journal_chasse", "La chasse du harnais", [
		_objectif(GameConstants.TypeObjectif.EXPLORER, "", 3, "Explorer trois cases du donjon"),
		_objectif(GameConstants.TypeObjectif.DESAMORCER, "", 1, "Désamorcer un piège"),
	])
	Quetes.accepter(chasse)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 3.0)

	# 2. UNE QUÊTE PRÊTE À ÊTRE RENDUE : le guichet le dit tout seul à la dernière case.
	var livraison := _une_quete("harnais_journal_livraison", "La livraison du harnais", [
		_objectif(GameConstants.TypeObjectif.ATTEINDRE, "", 1, "Se rendre au filon du col"),
	])
	livraison.objectifs[0].lieu = "filon_du_col"
	Quetes.accepter(livraison)
	Quetes.signaler(GameConstants.TypeObjectif.ATTEINDRE, "", 1.0, "filon_du_col")

	# 3. UNE QUÊTE QUI ÉCHOUE : son délai tombe avec l'horloge (le rouge du journal). ⚠️ Elle porte une
	# échéance d'UNE heure : c'est le temps qui la fait échouer, pas une ligne écrite ici.
	var pressee := _une_quete("harnais_journal_pressee", "La course du harnais", [
		_objectif(GameConstants.TypeObjectif.EXPLORER, "", 99, "Explorer tout le donjon"),
	])
	pressee.duree_heures = 1.0
	Quetes.accepter(pressee)
	GameState.avancer_le_temps(2.0, 0.0)

	var ecran: JournalDesQuetes = (load(CHEMIN_JOURNAL) as GDScript).new()
	add_child(ecran)
	ecran.ouvrir()


func _une_quete(id: String, nom: String, objectifs: Array[ObjectifQuete]) -> FicheQuete:
	var quete := FicheQuete.new()
	quete.id = id
	quete.nom = nom
	quete.resume = "Une quête montée par le harnais."
	quete.objectifs.assign(objectifs)
	quete.or_gain = "2d6"
	quete.xp = 5
	return quete


func _objectif(type: GameConstants.TypeObjectif, cle: String, quantite: int, phrase: String) -> ObjectifQuete:
	var objectif := ObjectifQuete.new()
	objectif.type = type
	objectif.cle = cle
	objectif.quantite = quantite
	objectif.phrase = phrase
	return objectif
