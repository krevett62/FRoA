extends Control

## ⭐⭐⭐⭐⭐ LE HARNAIS DU CHOIX DE LA VOIE (6 janv. 2027) — pour VOIR, sur la vraie fiche, le choix qu'une sous-classe
## ouvre à un personnage, et ce qu'il lui donne.
##
## ⚠️⚠️ C'EST LE CAS QUE L'AUTEUR A CITÉ LUI-MÊME : un GUERRIER, qui n'a AUCUN emplacement de sorts ni aucune
## caractéristique d'incantation, prend la voie du « Chevalier occultiste » et devient lanceur — sans qu'une seule ligne
## de sa classe ne change. La voie d'essai vit dans `res://Resources/SousClasses/chevalier_occultiste.tres` et le
## Guerrier la liste (`sous_classes`) : c'est la double déclaration.
##
## LE DÉROULÉ, ET CE QUE LA CONSOLE DIT :
##   1. un guerrier de niveau 3, monté par LA PORTE DU JEU (`appliquer_definition_classe`, puis ses montées) — à ce
##      niveau-là, la voie s'ouvre (`niveau = 3` dans sa fiche) ;
##   2. son état AVANT : aucun emplacement, aucune caractéristique d'incantation ;
##   3. l'écran ouvre le VRAI dialogue des choix de la fiche perso (« Choix à faire »), qui montre ses candidats ;
##   4. un clic sur le candidat (l'entrée du harnais, par son texte) la lui fait prendre, et la console dit ce qu'il a
##      APRÈS : ses emplacements, sa caractéristique d'incantation, les sorts qu'il lui reste à choisir.
##
## ⚠️ UN HARNAIS N'ÉCRIT JAMAIS DANS LES FICHES DU PROJET : dossier de sauvegardes, options et régions détournés, slot 8.

const CHEMIN_FICHE := "res://Scenes/Hub/popup_fiche_perso.tscn"
const CLASSE := GameConstants.Classes.GUERRIER
## Le niveau où la voie du chevalier occultiste s'ouvre (c'est sa fiche qui le dit, pas ce harnais).
const NIVEAU := 3

var _perso: FicheEntite = null
var _fiche: PopupFichePerso = null


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais choix de la voie"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"

	_perso = _un_guerrier_du_niveau_de_la_voie()
	if _perso == null:
		print("⚠️ Aucune voie ne s'ouvre à ce niveau : rien à montrer.")
		return
	GameState.guilde_personnages.append(_perso)
	var equipe := GameState.creer_equipe("La voie")
	GameState.ajouter_membre(equipe, _perso)
	GameState.definir_equipe_active(equipe)

	_dire_l_etat("AVANT le choix", _perso)

	_fiche = (load(CHEMIN_FICHE) as PackedScene).instantiate() as PopupFichePerso
	add_child(_fiche)
	_fiche.ouvrir(_perso)
	_ouvrir_le_dialogue_des_choix(_fiche)

	# ⭐ LE DÉROULÉ DU HARNAIS, EN TROIS TEMPS (chaque étape laisse le temps à l'écran de se redessiner) :
	#   1. prendre la voie — en pressant le bouton des candidats, comme le projet le fait partout ailleurs
	#      (⚠️ un clic de souris ne traverse pas la sous-fenêtre d'un dialogue : c'est le BOUTON qui est pressé) ;
	#   2. refermer le dialogue et montrer l'onglet des sorts, où le guerrier lit ses nouveaux emplacements ;
	#   3. redire son état, pour que l'écran et le journal racontent la même chose.
	_planifier(0.8, _prendre_la_voie)
	_planifier(1.6, _trancher_le_sort_que_la_voie_demande)
	_planifier(2.4, _montrer_les_sorts)
	_planifier(3.2, func() -> void: _dire_l_etat("APRÈS le choix", _perso))


func _planifier(secondes: float, geste: Callable) -> void:
	var attente := Timer.new()
	attente.wait_time = secondes
	attente.one_shot = true
	attente.timeout.connect(geste)
	add_child(attente)
	attente.start()


## Le geste du joueur : presser le candidat que l'écran vient de lui proposer.
func _prendre_la_voie() -> void:
	for enfant in _fiche.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton == null or not bouton.visible:
			continue
		if bouton.text.begins_with("Choix à faire") or bouton.text.begins_with("Chevalier"):
			if bouton.text.begins_with("Chevalier"):
				print("--- le joueur presse « %s » ---" % bouton.text)
				bouton.pressed.emit()
				return


## ⭐⭐⭐⭐⭐ LA CONSÉQUENCE DU CHOIX, TRANCHÉE À SON TOUR : la voie exige un sort à connaître (le sien, à son niveau), et
## le dialogue l'a rouvert dès la voie prise. On prend donc le premier sort qu'il propose — c'est la même mécanique que
## celle d'un mage, et le dialogue se referme de lui-même quand il ne reste plus rien à trancher.
func _trancher_le_sort_que_la_voie_demande() -> void:
	var dialogue := _le_dialogue()
	if dialogue == null:
		print("⚠️ Le dialogue des choix a disparu : rien à trancher.")
		return
	# ⚠️ LES BOUTONS DE SERVICE DU DIALOGUE (OK, Cancel) NE SONT PAS DES CANDIDATS — et ils sont trouvés les PREMIERS
	# (ils vivent dans la barre d'actions de la sous-fenêtre, avant sa liste). On les écarte par leur TEXTE : le reste
	# est un candidat, pris dans l'ordre où le moteur les a filtrés.
	for enfant in dialogue.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton == null or bouton.text == "OK" or bouton.text == "Cancel":
			continue
		print("--- le joueur tranche : « %s » ---" % bouton.text)
		bouton.pressed.emit()
		return
	print("⚠️ Aucun candidat à trancher dans le dialogue.")


## Le dialogue des CHOIX, ou null quand il n'y en a pas. ⚠️ On le trouve par son TITRE, pas par sa classe : la fiche en
## ouvre plusieurs au même endroit (celui du bouton « Renommer », par exemple), et le premier venu n'est pas le bon.
func _le_dialogue() -> AcceptDialog:
	for noeud in _fiche.find_children("*", "AcceptDialog", true, false):
		var dialogue := noeud as AcceptDialog
		if dialogue != null and dialogue.title.to_lower().contains("choix"):
			return dialogue
	return null


## Les boutons du DIALOGUE des choix (la sous-fenêtre), les candidats compris.
func _les_boutons_du_dialogue() -> Array:
	var dialogue := _le_dialogue()
	return [] if dialogue == null else dialogue.find_children("*", "Button", true, false)


## La fiche montrée telle que le joueur la lira après coup : sur l'onglet des sorts, où se lisent ses emplacements
## désormais — le dialogue s'étant refermé de lui-même, faute de choix en attente.
func _montrer_les_sorts() -> void:
	for enfant in _fiche.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton != null and bouton.text.to_lower().begins_with("sorts"):
			bouton.pressed.emit()
			print("--- la fiche est montrée sur ses sorts ---")
			return
	print("⚠️ L'onglet des sorts n'a pas été trouvé.")


## ⭐⭐⭐⭐⭐ UN GUERRIER DE NIVEAU 3, MONTÉ PAR LA PORTE DU JEU : `appliquer_definition_classe` donne ce que la classe
## accorde, puis chaque montée passe par `augmenter_niveau` — c'est elle qui ouvre le choix de la voie au niveau prévu
## (voir FicheEntite._ouvrir_les_choix). Un personnage fabriqué à la main n'ouvrirait aucun choix.
func _un_guerrier_du_niveau_de_la_voie() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Renaud"
	perso.classe = CLASSE
	perso.level = 1
	perso.force = 16
	perso.constitution = 14
	perso.intelligence = 13
	perso.pv_max = 12
	perso.pv_actuels = 12
	perso.appliquer_definition_classe()
	while perso.level < NIVEAU:
		perso.augmenter_niveau()
	return perso


## Ce que la fiche dit du personnage, dans l'ordre où le joueur le lirait : ses emplacements, sa caractéristique
## d'incantation, son dû de sorts, et ce qui l'attend au choix.
func _dire_l_etat(moment: String, perso: FicheEntite) -> void:
	var def_classe := perso.get_definition_classe()
	print("=== %s — %s, %s de niveau %d ===" % [
		moment, perso.nom, GameConstants.get_nom_classe(perso.classe), perso.level
	])
	print("  voie portée            : %s" % (
		"aucune" if not perso.a_une_sous_classe() else perso.sous_classe
	))
	print("  emplacements du niveau : %s" % str(perso.get_emplacements_du_niveau(perso.level)))
	print("  la fiche se sait lanceuse : %s" % str(perso.a_des_emplacements_de_sorts()))
	print("  caractéristique d'incantation : %s (celle de la classe : %s)" % [
		_nom_de_la_caracteristique(perso.get_caracteristique_incantation()),
		_nom_de_la_caracteristique(def_classe.caracteristique_incantation)
	])
	print("  sorts à connaître dûs : %d · connus : %d · encore à choisir : %d" % [
		perso.get_sorts_dus(perso.level), perso.get_nb_sorts_connus(),
		perso.get_nb_sorts_a_choisir(perso.level)
	])
	for index in range(perso.choix_en_attente.size()):
		var choix: Dictionary = perso.choix_en_attente[index]
		if str(choix.get("type", "")) != "sous_classe":
			print("  choix en attente       : %s × %d" % [
				str(choix.get("type", "")), int(choix.get("nombre", 1))
			])
			continue
		for def_voie in perso.get_candidats_sous_classes(index):
			print("  VOIE PROPOSÉE          : %s — %s" % [def_voie.nom, def_voie.get_resume()])


## Le nom lisible d'une caractéristique d'incantation, `aucune` comprise : `NONE` est le cas d'une classe qui ne lance
## pas de sorts — c'est-à-dire l'état du guerrier avant sa voie, et ce que le harnais doit montrer.
func _nom_de_la_caracteristique(caracteristique: GameConstants.Abilities) -> String:
	if caracteristique == GameConstants.Abilities.NONE:
		return "aucune"
	return GameConstants.get_nom_caracteristique(FicheEntite.nom_stat_pour_ability(caracteristique))


## Le bouton des choix est FABRIQUÉ par l'écran (il n'est pas dans la scène) : on le trouve donc par ce qu'il DIT.
func _ouvrir_le_dialogue_des_choix(fiche: PopupFichePerso) -> void:
	for enfant in fiche.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton != null and bouton.text.begins_with("Choix à faire"):
			bouton.pressed.emit()
			print("--- l'écran affiche le choix de la voie ---")
			return
	print("⚠️ Le bouton « Choix à faire » n'a pas été trouvé : rien à afficher (aucun choix en attente ?).")
