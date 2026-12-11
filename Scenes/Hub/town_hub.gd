extends Control
@onready var label_equipe_active: Label = find_child("LabelEquipeActive", true, false)
@onready var label_lieu: Label = find_child("LabelLieu", true, false)
@onready var label_gold: Label = find_child("LabelGold", true, false)
@onready var label_temps: Label = find_child("LabelTemps", true, false)
@onready var label_sauvegarde: Label = find_child("LabelSauvegarde", true, false)
@onready var btn_explorer: Button = find_child("BtnExploreStart", true, false)
@onready var btn_equipe_out: Button = find_child("BtnExploreResume", true, false)
## ⭐⭐⭐ LE BOUTON DE SORTIE (voir _appliquer_le_mode_de_sauvegarde) : il change de nom ET de geste selon le
## MODE de la partie — « Sauvegarder et quitter » en hardcore, « Quitter sans sauvegarder » en manuel.
@onready var btn_save_quit: Button = find_child("SaveQuit", true, false)
## ⭐⭐⭐ LE SECOND BOUTON DE SORTIE (demande de l'auteur : « tu peux garder le bouton "sauvegarder et quitter"
## EN PLUS du bouton "quitter sans sauvegarder" en mode manuel »). Il ne paraît qu'en mode manuel : en
## hardcore la partie s'écrit déjà partout, il n'y aurait rien à abandonner.
@onready var btn_quit_sans: Button = find_child("QuitSansSauvegarder", true, false)
## ⭐⭐⭐ LES DEUX PORTES DES QUÊTES, DANS LA COLONNE DES SERVICES (demande de l'auteur, 11 déc. 2026) :
## « Contrats » ouvre le TABLEAU du lieu, « Journal des quêtes » le RÉCIT de ce qui s'est passé. Le premier
## s'éteint quand il n'y a rien à y faire (voir _actualiser_le_bouton_des_contrats) ; le second est toujours
## là — il raconte aussi ce qui est accompli et ce qui est manqué.
@onready var btn_contrats: Button = find_child("Contrats", true, false)
@onready var btn_journal_quetes: Button = find_child("JournalQuetes", true, false)

## ⭐⭐⭐ LES DEUX DIALOGUES DE SORTIE — IL Y EN A UN PAR BOUTON, ET LES DEUX DEMANDENT CONFIRMATION (demande
## de l'auteur : « quel que soit le mode, pour éviter un clic de travers ») : sauvegarder-et-partir n'est pas
## non plus un geste qu'on fait par erreur.
var _dialogue_quitter: ConfirmationDialog = null
var _dialogue_sauver_quitter: ConfirmationDialog = null

## ⭐⭐⭐ LES DEUX ÉCRANS DES QUÊTES, POSÉS ICI EN CODE (comme la gestion d'équipe : aucun fichier de scène
## à tenir). Le tableau prend le DONNEUR du lieu où l'on se trouve (voir TableauDesContrats.ouvrir) ; le
## journal, lui, se contente de lire ce que les guichets ont raconté.
var _contrats: TableauDesContrats = null
var _journal: JournalDesQuetes = null

# Fenêtre popup pour choisir quelle équipe "OUT" (en exploration) récupérer
var popup_equipes_out: AcceptDialog
var liste_equipes_out: VBoxContainer


## ⭐ Un bouton grisé ne dit pas pourquoi. Ce qu'on écrit au survol est la marche à suivre — même
## principe que les services absents du lieu (« Rien de tel ici. », voir _appliquer_service).
const MESSAGE_SANS_EQUIPE: String = "Choisissez d'abord une équipe dans Gestion de l'équipe."


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	## Ne charge le disque que si aucune partie n'est en cours (ex. lancement direct
	## de la scène depuis l'éditeur) : on reprend alors la sauvegarde la plus récente
	if GameState.guilde_personnages.is_empty():
		if GameState.slot_actuel == GameState.SLOT_AUCUN:
			# ⭐⭐ LE GESTE VIT DANS GameState (nettoyage du 10 déc. 2026) : le temple l'écrivait aux mêmes
			# lignes. La CONDITION, elle, reste ici — c'est la seule qui distingue les deux écrans.
			GameState.reprendre_ou_creer_la_partie()
	else:
		GameState.sauvegarder_partie()

	# Le hub EST une ville : si l'interface vient d'ailleurs (on quitte un donjon, ou une
	# équipe reste garée sur la route), on se replace dans la ville de la guilde. Un lieu
	# qui n'est pas une ville reste l'affaire de la carte du monde et du donjon.
	if GameState.site_actuel == null or not GameState.site_actuel.est_une_ville():
		GameState.site_actuel = GameState.get_ville_guilde()

	_creer_popup_equipes_out()
	_creer_les_ecrans_de_quetes()
	_appliquer_le_mode_de_sauvegarde()
	_actualiser_etat_hub()


## ⭐⭐⭐ CE QUE DEVIENT LE BOUTON DE SORTIE SELON LE MODE (voir GameConstants.ModeSauvegarde) — le seul
## endroit où les deux gestes se séparent.
##
##   • HARDCORE — la partie s'écrit déjà partout ; le bouton la réécrit pour que le départ soit explicite,
##     puis rentre au menu. Aucune question à poser : il n'y a rien à perdre.
##   • MANUEL — c'est l'inverse que le joueur vient chercher : partir SANS que sa sauvegarde bouge. D'où la
##     CONFIRMATION, et elle dit ce qui sera perdu — pas un « êtes-vous sûr » dans le vide.
func _appliquer_le_mode_de_sauvegarde() -> void:
	# ⭐⭐ « SAUVEGARDER ET QUITTER » EST TOUJOURS LÀ, DANS LES DEUX MODES (demande de l'auteur) : c'est la
	# sortie propre, et son libellé ne change pas — c'est celui de la scène.
	if btn_save_quit != null:
		btn_save_quit.tooltip_text = "Écrire la partie dans son slot, puis rentrer au menu principal."
	# ⭐ Et « Quitter sans sauvegarder » ne paraît QU'EN MODE MANUEL : en hardcore il n'y a rien à abandonner,
	# la partie vient d'être écrite. ⚠️ Pas de `pressed.connect` ici : la SCÈNE branche les deux boutons
	# (voir town_hub.tscn) — rebrancher appellerait le geste deux fois.
	if btn_quit_sans != null:
		btn_quit_sans.visible = GameState.sauvegarde_manuelle()
		btn_quit_sans.tooltip_text = "Rentrer au menu principal SANS écrire dans ta sauvegarde. Tout ce qui s'est passé depuis ta dernière sauvegarde sera perdu."

	# Les deux confirmations, bâties une fois pour toutes. ⚠️ Le texte du corps s'écrit au moment de l'ouvrir :
	# il nomme le slot de la partie (voir les deux gestionnaires plus bas).
	_dialogue_sauver_quitter = _creer_confirmation("Sauvegarder et quitter", "Sauvegarder et quitter", "Rester")
	_dialogue_sauver_quitter.confirmed.connect(_sauvegarder_et_quitter)
	_dialogue_quitter = _creer_confirmation("Quitter sans sauvegarder", "Quitter", "Rester")
	_dialogue_quitter.confirmed.connect(_quitter_sans_sauvegarder)


## Une confirmation de sortie : les deux en ont une, pour qu'aucun clic de travers ne fasse quitter le jeu.
func _creer_confirmation(titre: String, valider: String, annuler: String) -> ConfirmationDialog:
	var dialogue := ConfirmationDialog.new()
	dialogue.title = titre
	dialogue.ok_button_text = valider
	dialogue.cancel_button_text = annuler
	add_child(dialogue)
	return dialogue

func _actualiser_etat_hub() -> void:
	#print("--- ÉTAT DES ÉQUIPES AU HUB ---")
	#print("Nombre total d'équipes : ", GameState.equipes.size())
	#for eq in GameState.equipes:
	#	print(" -> ", eq.nom_equipe, " | Statut: ", eq.statut, " | Membres: ", eq.membres.size())
		
	if label_gold != null:
		# ⭐⭐⭐ LE BANDEAU DE LA PARTIE : l'or ET les trois ressources (camp, bricolage, composantes de
		# sort) — demande de l'auteur : « un décompte de ressources en bandeau pour la partie, un peu comme
		# l'or ». Le texte vient de GameState, donc tous les écrans disent la même chose.
		label_gold.text = GameState.get_texte_bourse()

	# L'horloge : le hub est le poste de commandement de la guilde, c'est là qu'on la lit
	if label_temps != null and GameState.temps != null:
		label_temps.text = GameState.temps.get_texte()

	# Rappel du slot sur lequel la partie en cours est sauvegardée automatiquement
	if label_sauvegarde != null:
		if GameState.slot_actuel > 0:
			var nom := GameState.nom_sauvegarde_actuelle
			if nom.is_empty():
				nom = "Partie %d" % GameState.slot_actuel
			label_sauvegarde.text = "Sauvegarde : %s (slot %d)" % [nom, GameState.slot_actuel]
			# ⭐⭐⭐ ET LE MODE, ICI AUSSI (voir GameConstants.get_nom_mode) : en manuel, le joueur doit savoir
			# que le jeu n'écrit plus tout seul, et par où il peut le faire. C'est le seul écran par lequel il
			# repasse à chaque retour en ville.
			if GameState.sauvegarde_manuelle():
				label_sauvegarde.text += "  ·  MANUEL — pense à sauvegarder (taverne, camp)"
		else:
			label_sauvegarde.text = "Aucune partie en cours"
		
	var a_equipe_valide := (GameState.equipe_active != null and not GameState.equipe_active.membres.is_empty())
	
	if label_equipe_active != null:
		if a_equipe_valide:
			label_equipe_active.text = "Équipe active : %s (%d membres)" % [
				GameState.equipe_active.nom_equipe,
				GameState.equipe_active.membres.size()
			]
		else:
			label_equipe_active.text = "Aucune équipe active sélectionnée"
			
	# ⭐ UNE SEULE PORTE POUR PARTIR — « Commencer l'exploration ». Le bouton « Carte du monde » a été
	# RETIRÉ de l'écran : il faisait exactement la même chose (l'auteur : « inutile d'en avoir deux »),
	# et deux portes pour un seul geste finissent toujours par diverger. L'endroit où l'on part se
	# règle désormais dans le code, à un seul endroit : GameConstants.LIEU_DE_DEPART.
	if btn_explorer != null:
		btn_explorer.disabled = not a_equipe_valide
		btn_explorer.tooltip_text = "" if a_equipe_valide else MESSAGE_SANS_EQUIPE
		
	# Vérifie s'il existe au moins une équipe avec le statut EXPLORATION ("OUT")
	var equipes_en_cours := _get_equipes_en_exploration()
	if btn_equipe_out != null:
		btn_equipe_out.disabled = equipes_en_cours.is_empty()
		btn_equipe_out.text = "Équipes sur le terrain (%d)" % equipes_en_cours.size()

	_appliquer_services_du_site()
	_actualiser_le_bouton_des_contrats()


## ⭐⭐⭐ LE FOND DE L'ÉCRAN VIENT DE LA FICHE DU LIEU (`FicheSite.background`) — défaut signalé par l'auteur,
## 7 déc. 2026 : « arrivé au Haut-Col j'ai bien les menus avec les réglages de la ficheSite, mais pas le
## background (j'ai la même image que Cendregarde) ». Tout le reste de l'écran suivait la fiche ; l'IMAGE, elle,
## était écrite EN DUR dans la scène : le hub montrait donc toujours la même ville, quel que soit le lieu.
##
## ⚠️ UNE FICHE SANS FOND GARDE CE QUE LA SCÈNE A DESSINÉ : on ne touche à la texture que si la fiche en
## apporte une. C'est ce qui permet d'ouvrir l'écran d'un lieu dont l'image n'est pas encore peinte — le repli
## est l'image de l'éditeur, jamais du vide.
func _appliquer_le_fond_du_site() -> void:
	var arriere_plan: TextureRect = find_child("ArrierePlan", true, false)
	var fond: Texture2D = GameState.site_actuel.background if GameState.site_actuel != null else null
	if arriere_plan != null and fond != null:
		arriere_plan.texture = fond


## Chaque lieu n'offre que ce qu'il a : on grise les portes des services absents et on
## écrit où l'on se trouve. Les règles de chaque service restent dans leur écran.
func _appliquer_services_du_site() -> void:
	var site := GameState.site_actuel

	# ⭐ LE FOND D'ABORD : c'est lui qui dit où l'on est avant même qu'on ait lu un mot.
	_appliquer_le_fond_du_site()

	if label_lieu != null:
		if site == null:
			label_lieu.text = "Aucun lieu (voir %s)" % DefinitionsSites.DOSSIER_SITES
		else:
			label_lieu.text = "%s — %s" % [site.nom, "ville" if site.est_une_ville() else "donjon"]

	if site == null:
		return

	# ⭐⭐ LES SERVICES DE LA VILLE NE SE FERMENT PLUS : ce ne sont plus les murs qui décident, ce sont
	# les LISTES. L'auberge, le temple et l'entraînement s'ouvrent donc toujours (une équipe garée sur
	# la route n'y a simplement personne à montrer — voir GameState.get_personnages_a_l_auberge, et
	# l'auteur : « il ne faut pas verrouiller le centre d'entraînement »). ⚠️ Le centre d'entraînement
	# doit rester ouvert même sans personne à entraîner : c'est là qu'on ENGAGE une recrue quand
	# l'équipe a été décimée — la création n'a besoin d'aucune liste.
	_appliquer_service("GestionEquipe", site.has_guild)
	_appliquer_service("Auberge", site.has_inn)
	_appliquer_service("Marchand", site.has_merchant)
	_appliquer_service("Temple", site.has_temple)
	_appliquer_service("TrainingGrounds", site.has_training)


func _appliquer_service(nom_bouton: String, disponible: bool) -> void:
	var bouton: Button = find_child(nom_bouton, true, false)
	if bouton == null:
		return
	bouton.disabled = not disponible
	bouton.tooltip_text = "" if disponible else "Rien de tel ici."


## ==============================================================================
## LES QUÊTES : LE TABLEAU ET LE JOURNAL
## ==============================================================================

## ⭐⭐⭐ LES DEUX ÉCRANS SE CONSTRUISENT TOUT SEULS : les poser, c'est les créer.
## Le tableau prévient quand un de ses gestes change quelque chose (une quête prise, rendue ou abandonnée) :
## le bouton du hub se relit alors de lui-même, sans qu'on ait à rouvrir l'écran.
func _creer_les_ecrans_de_quetes() -> void:
	_contrats = TableauDesContrats.new()
	add_child(_contrats)
	_contrats.contrats_modifies.connect(_actualiser_le_bouton_des_contrats)
	_journal = JournalDesQuetes.new()
	add_child(_journal)


## ⭐⭐⭐ LE BOUTON DES CONTRATS DIT CE QU'IL Y A À FAIRE ICI (demande de l'auteur : « grisé si aucune quête
## disponible sur ce site »).
## ⚠️⚠️ « DISPONIBLE » COMPTE AUSSI CE QU'ON PEUT RENDRE. Un bouton qui ne s'allumerait que pour PRENDRE un
## contrat empêcherait de RENDRE les autres — or c'est la même porte, et le hub est la seule qui l'ouvre.
## Il ne s'éteint donc que lorsqu'il n'y a STRICTEMENT rien à y faire, et il dit alors pourquoi (même
## principe que MESSAGE_SANS_EQUIPE) ; sinon il annonce les deux comptes.
func _actualiser_le_bouton_des_contrats() -> void:
	if btn_contrats == null:
		return
	var lieu: String = GameState.site_actuel.id if GameState.site_actuel != null else ""
	var a_prendre := Quetes.get_propositions(lieu).size()
	var a_rendre := 0
	for quete in Quetes.get_en_cours():
		if Quetes.raison_de_ne_pas_rendre(quete).is_empty():
			a_rendre += 1
	var possible := a_prendre > 0 or a_rendre > 0
	btn_contrats.disabled = not possible
	if not possible:
		btn_contrats.tooltip_text = "Aucun contrat ici pour l'instant : rien à prendre, rien à rendre."
	else:
		btn_contrats.tooltip_text = "%d à prendre, %d à rendre." % [a_prendre, a_rendre]


func _on_bouton_Contrats_pressed() -> void:
	if _contrats != null:
		_contrats.ouvrir()


func _on_bouton_JournalQuetes_pressed() -> void:
	if _journal != null:
		_journal.ouvrir()


## ==============================================================================
## NAVIGATION EXISTANTE
## ==============================================================================

func _on_bouton_GestionEquipe_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.TAVERN_HUB)

func _on_bouton_Auberge_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.INN_HUB)

func _on_bouton_Marchand_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.MARKET_HUB)

func _on_bouton_TrainingGrounds_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.TRAINING_GROUNDS)

func _on_bouton_Temple_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.TEMPLE_HUB)

## ⭐⭐⭐ « SAUVEGARDER ET QUITTER » — DANS LES DEUX MODES, et toujours après confirmation (demande de
## l'auteur : un clic de travers ne doit pas faire quitter le jeu, même quand la partie est écrite).
func _on_bouton_SaveQuit_pressed() -> void:
	var slot := GameState.slot_actuel
	_dialogue_sauver_quitter.dialog_text = ("Sauvegarder et quitter ?\n\n"
		+ "La partie sera écrite dans son slot (%d), puis le jeu rentrera au menu principal." % slot)
	_dialogue_sauver_quitter.popup_centered()


func _sauvegarder_et_quitter() -> void:
	# ⚠️ `sauvegarder_manuellement` : le joueur a explicitement demandé à garder, on écrit donc SON slot —
	# quel que soit le mode (en manuel, l'écriture automatique n'irait que dans la sauvegarde automatique).
	GameState.sauvegarder_manuellement()
	get_tree().change_scene_to_file(GameConstants.MENU_PRINCIPAL)


## ⭐⭐⭐ « QUITTER SANS SAUVEGARDER » — le geste que le mode manuel existe pour permettre (voir
## _appliquer_le_mode_de_sauvegarde : le bouton n'est visible qu'en manuel). On ne demande RIEN au disque.
func _on_bouton_QuitSansSauvegarder_pressed() -> void:
	_dialogue_quitter.dialog_text = ("Quitter sans sauvegarder ?\n\n"
		+ "Tout ce qui s'est passé depuis ta dernière sauvegarde sera perdu.\n\n"
		+ "Ta sauvegarde, elle, ne bougera pas : elle ne change que sur « Sauvegarder » "
		+ "(à la taverne ou au camp).")
	_dialogue_quitter.popup_centered()


## Le départ SANS sauvegarde : on rentre au menu et RIEN n'est écrit. C'est le geste que le mode manuel
## existe pour permettre — le même chemin qu'un « Quitter » du menu principal.
func _quitter_sans_sauvegarder() -> void:
	get_tree().change_scene_to_file(GameConstants.MENU_PRINCIPAL)


## ==============================================================================
## DÉPART EN EXPLORATION & REPRISE D'UNE ÉQUIPE "OUT" (Style Wizardry)
## ==============================================================================

## ⭐⭐ LE DÉPART EN EXPLORATION, EN UN SEUL ENDROIT.
##
## ⚠️ Avant, « Carte du monde » partait tout droit, sans rien préparer ni rien vérifier : on arrivait
## sur la carte sans équipe jouée — là où c'est le voyage qui déplace l'équipe, et où la carte lit son
## lieu. Ce bouton-là est supprimé (il faisait la même chose), et le départ est maintenant UN chemin.
##
## ⭐ L'ÉTAT D'ABORD, LA SCÈNE ENSUITE : la préparation est séparée de la navigation pour pouvoir être
## suivie dans un test sans qu'il change de scène sous ses pieds — la convention du projet (voir
## scene_pour_equipe et Worldmap.quitter_vers_le_hub). Rend l'écran à ouvrir, ou "" s'il n'y a
## personne à envoyer.
##
## ⭐ OÙ L'ON PART : `GameConstants.LIEU_DE_DEPART`. Par défaut la carte du monde (le jeu normal) ;
## avec l'identifiant d'un lieu, l'équipe y est TÉLÉPORTÉE — c'est ainsi qu'on éprouve une zone
## précise sans y marcher. Les deux cas passent par GameState.teleporter_equipe.
##
## ⚠️ `lieu_vise` existe pour les TESTS (le réglage est une CONSTANTE, que seul le code change) : un
## test demande le lieu qu'il veut vérifier, exactement comme `niveau_vise` pour le niveau de départ.
##
## ⭐ L'ÉTAT VIT DANS `GameState.partir_en_exploration` (l'équipe part, elle reste ACTIVE, sa position
## est notée) : le hub n'en est qu'un bouton, et la taverne en est un autre. Un seul endroit décide.
func preparer_le_depart(lieu_vise: String = GameConstants.LIEU_DE_DEPART) -> String:
	return GameState.partir_en_exploration(lieu_vise)


func _partir_en_exploration() -> void:
	var scene := preparer_le_depart()
	if not scene.is_empty():
		get_tree().change_scene_to_file(scene)


## À connecter au signal pressed() de ton bouton "Partir en exploration"
func _on_bouton_Explorer_pressed() -> void:
	_partir_en_exploration()


## À connecter au signal pressed() de ton bouton "Sélectionner une équipe en exploration"
func _on_bouton_EquipeOut_pressed() -> void:
	var equipes_out := _get_equipes_en_exploration()
	if equipes_out.is_empty():
		return
		
	# Nettoie et remplit la liste dans la popup
	for child in liste_equipes_out.get_children():
		child.queue_free()
		
	for eq: PartyData in equipes_out:
		var btn := Button.new()
		btn.text = _texte_equipe_garee(eq)
		btn.pressed.connect(func():
			popup_equipes_out.hide()
			_reprendre_equipe_exploration(eq)
		)
		liste_equipes_out.add_child(btn)
		
	popup_equipes_out.popup_centered()


## « Les Loups — Cendregarde (4 membres) », ou « … — Cryptes de Cendregarde (dans le donjon) » :
## on dit toujours OÙ est l'équipe, puisque chacune a son lieu.
func _texte_equipe_garee(equipe: PartyData) -> String:
	var site := GameState.get_site_equipe(equipe)
	var lieu := site.nom if site != null else "quelque part"
	if GameState.est_dans_un_donjon(equipe):
		lieu += " (dans le donjon)"
	return "%s — %s (%d membres)" % [equipe.nom_equipe, lieu, equipe.membres.size()]


func _reprendre_equipe_exploration(equipe: PartyData) -> void:
	# L'équipe reprend la main là où elle était ; celle que l'on jouait retourne à l'auberge
	if not GameState.reprendre_equipe(equipe):
		return

	# ⭐⭐⭐ OÙ L'ON REPREND, C'EST LE MOTEUR QUI LE DIT (GameState.get_lieu_de_jeu) : son LIEU, ou RIEN si elle
	# est sur la route — en chemin, ou arrêtée sur une porte qu'elle vient de franchir. Le hub écrivait ici
	# `get_site_equipe(equipe)`, qui rend le lieu de `site_id` : pour une équipe posée sur une porte, c'est
	# celui qu'elle a QUITTÉ (souvent une ville, et parfois d'une autre région) — le joueur se croyait en
	# ville avec son équipe restée sur la route, et la carte comme les services lui mentaient.
	GameState.site_actuel = GameState.get_lieu_de_jeu(equipe)
	GameState.sauvegarder_partie()
	get_tree().change_scene_to_file(scene_pour_equipe(equipe))


## L'écran où l'on retrouve une équipe garée : LÀ OÙ ELLE EST, tout simplement. Le DONJON si son lieu en
## est un (qu'elle soit descendue ou restée à l'entrée — c'est le même endroit, et le donjon l'inscrira
## dedans en s'ouvrant), LE HUB si elle campe dans une ville, LA CARTE si elle est sur une route ou
## devant autre chose.
##
## ⚠️ Défaut signalé par l'auteur, deux fois. D'abord : « quand je choisis une équipe déjà en exploration
## depuis le hub, plutôt que de m'envoyer directement où elle se trouve je passe par la carte du monde ».
## Puis, la fois d'après : « je suis obligé de cliquer sur entrer dans… pour me retrouver là où j'étais ».
## ⇒ Ce n'est donc plus le `dans_donjon` d'une équipe garée qui décide, mais la NATURE DE SON LIEU : une
## équipe qui campe aux cryptes appartient aux cryptes, même si la dernière chose qu'elle a faite a été
## d'en sortir (`dans_donjon` retombe alors à faux, voir Dungeon.sortir_du_donjon).
##
## ⭐ EN ROUTE, ON RETOURNE SUR LA ROUTE : le trajet est inscrit sur l'équipe (PartyData : départ, arrivée,
## distance parcourue), et la carte le reprend là où il en était.
##
## Séparé de la navigation pour pouvoir être vérifié sans changer de scène.
## ⚠️⚠️ CETTE MÉTHODE NE DÉCIDE PLUS RIEN : elle DÉLÈGUE au moteur (GameState.scene_pour_equipe), parce que
## l'écran de chargement a besoin de la même réponse. Elle reste ici, et garde son nom, parce que c'est par là
## que le hub ET les tests du projet la posent — la règle, elle, n'est plus écrite qu'à UN SEUL endroit.
func scene_pour_equipe(equipe: PartyData) -> String:
	return GameState.scene_pour_equipe(equipe)


func _get_equipes_en_exploration() -> Array[PartyData]:
	var resultat: Array[PartyData] = []
	for eq in GameState.equipes:
		if eq.statut == PartyData.Status.EXPLORATION:
			resultat.append(eq)
	return resultat


func _creer_popup_equipes_out() -> void:
	popup_equipes_out = AcceptDialog.new()
	popup_equipes_out.title = "Reprendre une expédition en cours"
	popup_equipes_out.ok_button_text = "Annuler"
	popup_equipes_out.min_size = Vector2i(360, 200)
	
	liste_equipes_out = VBoxContainer.new()
	popup_equipes_out.add_child(liste_equipes_out)
	add_child(popup_equipes_out)
