extends Control

## L'auberge du hub : on y héberge l'équipe pour la nuit.
##
## Aucune règle de jeu ici : les qualités de service, leur prix PAR PERSONNAGE, ce qu'elles rendent et
## le fait de soigner viennent tous de `Repos` (et, derrière lui, de `FicheEntite.se_reposer_selon`).
## L'écran choisit l'équipe, affiche le prix total, débite l'or et montre le journal.
##
## Le prix étant par personnage, héberger quatre héros coûte quatre fois le prix : d'où le total annoncé
## avant de payer.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)

@onready var label_titre: Label = find_child("LabelTitre", true, false)
@onready var label_or: Label = find_child("LabelOr", true, false)
@onready var option_equipe: OptionButton = find_child("OptionEquipe", true, false)
@onready var label_membres: Label = find_child("LabelMembres", true, false)
@onready var liste_membres: VBoxContainer = find_child("ListeMembres", true, false)
@onready var liste_qualites: VBoxContainer = find_child("ListeQualites", true, false)
@onready var label_cout: Label = find_child("LabelCout", true, false)
@onready var btn_dormir: Button = find_child("BtnDormir", true, false)
@onready var label_message: Label = find_child("LabelMessage", true, false)
@onready var btn_retour: Button = find_child("BtnRetour", true, false)
@onready var popup_fiche: PopupFichePerso = find_child("PopupFichePerso", true, false)

## Équipe que l'on héberge, et service choisi
var equipe_selectionnee: PartyData = null
var qualite_selectionnee: QualiteRepos = null

## Le groupe des boutons de service (un seul choix à la fois)
var groupe_qualites: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	# La musique de la ville continue depuis le hub (même site, même flux : voir `Son.musique_du_site_actuel`).
	Son.musique_du_site_actuel()
	if label_titre != null:
		label_titre.text = Traduction.texte("AUBERGE_READY_TITLE_AUBERGE_SANGLIER")
		if GameState.site_actuel != null:
			label_titre.text = Traduction.texte("AUBERGE_READY_TITLE_AUBERGE") % GameState.site_actuel.nom

	_construire_qualites()

	if btn_dormir != null:
		btn_dormir.pressed.connect(_on_dormir_pressed)
	if btn_retour != null:
		btn_retour.pressed.connect(_on_retour_pressed)
		btn_retour.text = GameState.get_texte_du_retour_d_un_service()
	if popup_fiche != null:
		# La fiche peut changer l'équipement : on réaffiche l'état de l'équipe derrière
		popup_fiche.fiche_modifiee.connect(_rafraichir)
	if option_equipe != null:
		option_equipe.item_selected.connect(_on_equipe_choisie)

	_choisir_equipe_par_defaut()
	# La préparation des sorts se fait aussi en ville (auberge, taverne, camp) : le camp la montre en clair,
	# et ici — où la place manque — elle s'ouvre dans une popup. AVANT le premier rafraîchissement, pour que
	# la visibilité du bouton soit déjà juste (voir _installer_la_preparation).
	_installer_la_preparation()
	_rafraichir()


## ==============================================================================
## LA PRÉPARATION DES SORTS (voir ListeDePreparation, partagée avec la taverne et le camp)
## ==============================================================================

## Tout est construit en code : aucune scène de ville n'a besoin de connaître la préparation, et il n'y a
## donc qu'un endroit où la lire. Le bouton se pose dans la colonne des services, juste avant « Retour »,
## et la popup est celle des trois écrans (Scenes/Commun/popup_preparation_sort.tscn).
var popup_preparation: PopupPreparationSorts = null
var btn_preparation: Button = null


func _installer_la_preparation() -> void:
	popup_preparation = preload(
		"res://Scenes/Commun/popup_preparation_sort.tscn"
	).instantiate()
	add_child(popup_preparation)

	if btn_retour == null or btn_retour.get_parent() == null:
		return
	var parent := btn_retour.get_parent()
	btn_preparation = Button.new()
	btn_preparation.name = "BtnPreparerSorts"
	btn_preparation.text = Traduction.texte("COMMON_PREPARER_LES_SORTS_TEXT")
	btn_preparation.tooltip_text = Traduction.texte("AUBERGE_INSTALLER_LA_PREPARATION_TIP")
	btn_preparation.focus_mode = Control.FOCUS_NONE
	btn_preparation.pressed.connect(_on_preparer_les_sorts)
	parent.add_child(btn_preparation)
	parent.move_child(btn_preparation, btn_retour.get_index())
	btn_preparation.visible = ListeDePreparation.a_preparer_quelqu_un(_get_membres())


## Le bouton ne s'affiche QUE s'il y a quelqu'un à qui proposer la préparation (voir
## ListeDePreparation.a_preparer_quelqu_un).
func _on_preparer_les_sorts() -> void:
	if popup_preparation == null:
		return
	var lieu := label_titre.text if label_titre != null else ""
	if not popup_preparation.ouvrir(_get_membres(), lieu):
		_ecrire_message(Traduction.texte("AUBERGE_SORTS_TEXT"), false)


## ==============================================================================
## CONSTRUCTION DE LA LISTE DES SERVICES
## ==============================================================================

func _construire_qualites() -> void:
	if liste_qualites == null:
		return

	for enfant in liste_qualites.get_children():
		liste_qualites.remove_child(enfant)
		enfant.queue_free()

	var premier := true
	for qualite in _get_qualites_disponibles():
		var btn := Button.new()
		btn.name = "Qualite_%s" % qualite.id
		btn.toggle_mode = true
		btn.button_group = groupe_qualites
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(520, 56)
		btn.set_meta("qualite_id", qualite.id)
		btn.pressed.connect(_on_qualite_choisie.bind(qualite))
		liste_qualites.add_child(btn)

		if premier:
			btn.button_pressed = true
			qualite_selectionnee = qualite
			premier = false


## ==============================================================================
## RAFRAÎCHISSEMENT
## ==============================================================================

func _rafraichir() -> void:
	_rafraichir_equipes()
	_rafraichir_qualites()
	_rafraichir_membres()
	if btn_preparation != null:
		btn_preparation.visible = ListeDePreparation.a_preparer_quelqu_un(_get_membres())

	if label_or != null:
		label_or.text = GameState.get_texte_bourse()


## Ce que CETTE auberge propose : le lieu décide (FicheSite.qualites_auberge), et s'il
## n'en déclare aucune, on retombe sur toutes les qualités des règles.
func _get_qualites_disponibles() -> Array[QualiteRepos]:
	if GameState.site_actuel != null:
		return GameState.site_actuel.get_qualites_auberge()
	return Repos.get_qualites()


## Supplément de prix du lieu (FicheSite.majoration_prix_auberge) : 1.0 = prix des règles
func _majoration() -> float:
	if GameState.site_actuel != null:
		return GameState.site_actuel.majoration_prix_auberge
	return 1.0


func _rafraichir_equipes() -> void:
	if option_equipe == null:
		return

	option_equipe.clear()
	var equipes := _get_equipes_hebergeables()
	for equipe in equipes:
		option_equipe.add_item("%s (%d)" % [equipe.nom_equipe, equipe.membres.size()])

	if equipes.is_empty():
		equipe_selectionnee = null
		return

	# On garde l'équipe déjà choisie si elle est toujours là, sinon on prend l'active
	if equipe_selectionnee == null or not equipes.has(equipe_selectionnee):
		equipe_selectionnee = GameState.equipe_active if equipes.has(GameState.equipe_active) else equipes[0]

	option_equipe.select(equipes.find(equipe_selectionnee))


func _rafraichir_qualites() -> void:
	if liste_qualites == null:
		return

	var nb := _get_membres().size()
	for enfant in liste_qualites.get_children():
		var btn: Button = enfant
		var qualite := Repos.get_qualite(str(btn.get_meta("qualite_id")))
		if qualite == null:
			continue
		btn.text = "%s — %s\n%s" % [
			qualite.nom,
			Repos.get_texte_cout(qualite, nb, _majoration()),
			Repos.get_texte_services(qualite)
		]
		btn.tooltip_text = qualite.description


func _rafraichir_membres() -> void:
	if liste_membres == null:
		return

	for enfant in liste_membres.get_children():
		liste_membres.remove_child(enfant)
		enfant.queue_free()

	var membres := _get_membres()
	if label_membres != null:
		label_membres.text = Traduction.texte("AUBERGE_MEMBRES_TEXT_HEBERGER") % membres.size()

	if membres.is_empty():
		var vide := Label.new()
		vide.text = Traduction.texte("AUBERGE_MEMBRES_TEXT_EMPTY")
		vide.modulate = COULEUR_INFO
		vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vide.custom_minimum_size = Vector2(500, 0)
		liste_membres.add_child(vide)
	else:
		# Le TABLEAU PARTAGÉ (voir TableauPersonnages) : une ligne d'en-tête, puis une ligne par membre, aux
		# colonnes du SYSTÈME de la partie. Même tableau qu'à la taverne et au temple.
		liste_membres.add_child(TableauPersonnages.ligne_d_entete())
		for perso in membres:
			var ligne := TableauPersonnages.construire_ligne(
				TableauPersonnages.colonnes(),
				TableauPersonnages.valeurs(perso),
				membres.find(perso),
				perso
			)
			# Le nom est un bouton plat : seul chemin vers la fiche depuis l'auberge ; son info-bulle garde
			# le résumé complet (réserves comprises, et le mot « TOMBÉ »).
			var bouton := ligne.get_child(0) as Button
			if bouton != null:
				bouton.tooltip_text = _texte_membre(perso)
				bouton.pressed.connect(_on_membre_pressed.bind(perso))
			liste_membres.add_child(ligne)

	_rafraichir_prix()


func _rafraichir_prix() -> void:
	var membres := _get_membres()
	var nb := membres.size()

	if label_cout == null or btn_dormir == null:
		return

	if qualite_selectionnee == null or nb == 0:
		label_cout.text = "—"
		btn_dormir.disabled = true
		btn_dormir.tooltip_text = ""
		return

	var cout := Repos.cout_total(qualite_selectionnee, nb, _majoration())
	var abordable := Repos.peut_payer(qualite_selectionnee, nb, GameState.gold, _majoration())
	var texte := "%s : %s" % [
		qualite_selectionnee.nom,
		Repos.get_texte_cout(qualite_selectionnee, nb, _majoration())
	]
	if not abordable:
		texte += Traduction.texte("AUBERGE_PRIX_TEXT") % (cout - GameState.gold)
	label_cout.text = texte
	label_cout.modulate = COULEUR_INFO if abordable else COULEUR_ECHEC

	btn_dormir.disabled = not abordable
	btn_dormir.tooltip_text = "" if abordable else Traduction.texte("TEMPLE_RENDRE_TEXT_OR_DISPONIBLE") % (cout - GameState.gold)


## ==============================================================================
## LES MEMBRES DE L'ÉQUIPE
## ==============================================================================

## Le résumé d'un membre, pour l'INFO-BULLE de sa ligne : les colonnes montrent l'essentiel, l'infobulle
## dit le reste (réserves d'endurance, palier de fatigue, le mot « TOMBÉ »). Le texte vient du TABLEAU
## (TableauPersonnages.resume) : l'auberge, la taverne et le temple disent la même chose.
func _texte_membre(perso: FicheEntite) -> String:
	return TableauPersonnages.resume(perso)


## ==============================================================================
## QUI PEUT DORMIR ICI
## ==============================================================================

## Qui peut dormir ici : la décision n'est pas prise par l'écran, elle est dans GameState (voir
## get_equipes_a_l_auberge) — une équipe GARÉE campe dehors, même devant la porte : elle n'a ni lit ni
## soin. Le nom local est gardé parce que c'est le mot de l'auberge.
func _get_equipes_hebergeables() -> Array[PartyData]:
	return GameState.get_equipes_a_l_auberge()


func _get_membres() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	if equipe_selectionnee == null:
		return liste
	for perso in equipe_selectionnee.membres:
		if perso != null:
			liste.append(perso)
	return liste


func _choisir_equipe_par_defaut() -> void:
	var equipes := _get_equipes_hebergeables()
	if equipes.is_empty():
		return
	equipe_selectionnee = GameState.equipe_active if equipes.has(GameState.equipe_active) else equipes[0]


## ==============================================================================
## ACTIONS
## ==============================================================================

func _on_equipe_choisie(index: int) -> void:
	var equipes := _get_equipes_hebergeables()
	if index >= 0 and index < equipes.size():
		equipe_selectionnee = equipes[index]
		_rafraichir()


func _on_qualite_choisie(qualite: QualiteRepos) -> void:
	qualite_selectionnee = qualite
	_rafraichir_prix()


func _on_dormir_pressed() -> void:
	if qualite_selectionnee == null or equipe_selectionnee == null:
		return

	var membres := _get_membres()
	var resultat := Repos.reposer(qualite_selectionnee, membres, GameState.gold, _majoration())

	if not resultat.succes:
		_ecrire_message(str(resultat.message), false)
		_rafraichir()
		return

	# C'est l'écran qui paie : les règles se contentent d'annoncer le coût.
	GameState.gold = maxi(0, GameState.gold - int(resultat.cout))
	# Une nuit passe : on se réveille à l'aube, et les capacités du jour reviennent
	GameState.dormir_une_nuit()
	GameState.sauvegarder_partie()
	# Le SON GÉNÉRIQUE DU REPOS À L'AUBERGE (configuration du jeu, voir `ConfigurationPartie.son_repos_auberge`),
	# posé PAR-DESSUS la musique de la ville : celle-ci baisse en fondu le temps qu'il joue, puis remonte
	# (voir `Son.jouer_son_sur_la_musique`) — sans quoi le repos se devine à peine sous la musique.
	Son.jouer_son_sur_la_musique(ConfigurationPartie.get_active().son_repos_auberge)

	var logs: Array = resultat.logs
	var texte := str(resultat.message)
	if not logs.is_empty():
		texte += "\n" + "\n".join(logs)
	texte += Traduction.texte("AUBERGE_DORMIR_TEXT") % GameState.temps.get_texte()
	_ecrire_message(texte, true)
	_rafraichir()


func _on_membre_pressed(perso: FicheEntite) -> void:
	if popup_fiche != null:
		popup_fiche.ouvrir(perso)


func _on_retour_pressed() -> void:
	# On revient là d'où l'on vient : au hub de la ville, ou SUR LA CARTE quand on a poussé la porte d'une
	# auberge de relais (point d'intérêt resté sur la carte, voir GameState.get_ecran_de_retour_d_un_service).
	get_tree().change_scene_to_file(GameState.get_ecran_de_retour_d_un_service())


func _ecrire_message(texte: String, succes: bool) -> void:
	if label_message == null:
		return
	label_message.text = texte
	label_message.modulate = COULEUR_SUCCES if succes else COULEUR_ECHEC
