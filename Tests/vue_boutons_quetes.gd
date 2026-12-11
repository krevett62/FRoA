extends Control

## LE HUB AVEC SES DEUX PORTES DE QUÊTES — harnais de vérification à l'œil (11 déc. 2026).
##
## ⚠️⚠️ IL REDIRIGE LES CHEMINS D'ÉCRITURE AVANT DE MONTER LE HUB : le hub écrit la partie en s'ouvrant
## (voir town_hub.gd::_ready), et ce harnais ne doit pas toucher à la partie de l'auteur. C'est la même
## isolation que celle des tests.
##
## ⭐ LES DEUX BOUTONS SE CLIQUENT VRAIMENT : le tableau des contrats et le journal s'ouvrent tels qu'ils
## s'ouvriront en jeu. C'est le BRANCHEMENT qu'on regarde ici, pas les règles.

const ID_QUETE_D_ESSAI := "vue_boutons_quetes"


func _ready() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Vue boutons quetes"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"
	DirAccess.make_dir_recursive_absolute("user://sauvegardes_test/regions")
	GameState.reinitialiser_partie()
	# ⭐⭐ EN MODE MANUEL, EXPRÈS : c'est le cas le PLUS CHARGÉ du hub — la ligne « MANUEL — pense à
	# sauvegarder » allonge l'encart d'infos (c'est elle qui le faisait mordre sur le premier bouton), et
	# « Quitter sans sauvegarder » s'ajoute à la colonne. Si la mise en page tient ici, elle tient partout.
	GameState.mode_sauvegarde = GameConstants.ModeSauvegarde.MANUEL

	var hub := (load(GameConstants.TOWN_HUB) as PackedScene).instantiate()
	add_child(hub)

	# ⭐ UNE QUÊTE OFFERTE PAR LE LIEU OÙ LE HUB S'EST POSÉ : le bouton « Contrats » est donc allumé, et le
	# tableau a de quoi se remplir — c'est ce qu'on veut VOIR (grisé, il ne montrerait rien du tout).
	var site := GameState.site_actuel
	if site != null:
		_offrir_une_quete(site.id)
	hub.call("_actualiser_le_bouton_des_contrats")

	var btn_contrats: Button = hub.find_child("Contrats", true, false)
	var btn_journal: Button = hub.find_child("JournalQuetes", true, false)
	print("Bouton « Contrats » : %s (info-bulle « %s »)" % [
		"GRISÉ" if btn_contrats != null and btn_contrats.disabled else "allumé",
		btn_contrats.tooltip_text if btn_contrats != null else "absent",
	])
	print("Bouton « Journal des quêtes » : %s" % ("présent" if btn_journal != null else "ABSENT"))


## Une quête d'essai offerte par ce lieu : le harnais ne recopie aucune donnée de l'auteur.
func _offrir_une_quete(donneur: String) -> void:
	var objectif := ObjectifQuete.new()
	objectif.type = GameConstants.TypeObjectif.EXPLORER
	objectif.quantite = 12
	var quete := FicheQuete.new()
	quete.id = ID_QUETE_D_ESSAI
	quete.nom = "Les salles basses"
	quete.resume = "Relever les salles basses du bourg, une par une."
	quete.donneur = donneur
	quete.or_gain = "2d6"
	quete.xp = 11
	quete.objectifs.append(objectif)
	Quetes.enregistrer(quete)
