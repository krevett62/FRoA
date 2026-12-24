extends Control

## LA CARTE DU MONDE : les lieux de la région, les routes qui les relient, la durée des
## trajets et ce qui arrive en chemin.
##
## Cet écran ne calcule RIEN lui-même : les distances et les durées viennent de Voyage, les
## lieux de DefinitionsSites, l'échelle et la table d'événements de la région (FicheRegion).
## Changer la région ou sa table d'événements ne demande donc aucune retouche ici.

const TAILLE_MARQUEUR := Vector2(170, 32)

## ⭐⭐ LE PION DE L'ÉQUIPE ACTIVE — demande de l'auteur : « une icône qui représenterait la position de
## l'équipe active sur la carte lors d'un déplacement, ça rendrait la vue plus vivante ». Il n'apparaît
## QUE pendant un trajet : à l'arrêt, c'est le marqueur du lieu qui dit où l'on est, et le pion ne ferait
## que doubler l'information.
## ⚠️ La carte est PEINTE, pas du pixel art : l'icône se redimensionne donc en LISSÉ (voir _creer_le_pion),
## sinon ses bords sont hachés par le filtre Nearest du projet.
const ICONE_PION := "res://Assets/Icons/Worldmap/pion_equipe.png"
const TAILLE_PION := 112.0

## ⭐⭐ LE CERNE AU SOL : mesuré à l'écran, le drapeau SEUL se perdait dans la carte peinte, qui est dans les
## mêmes tons chauds que lui. Un anneau doré posé au sol sous le pion dit « c'est ICI » d'un seul regard —
## et il est fait d'un StyleBoxFlat à coins arrondis (une ellipse dorée), sans image ni script.
const TAILLE_CERNE := Vector2(104.0, 52.0)
var cerne: Panel = null

## Le pion, créé avec les marqueurs (voir _creer_le_pion) : une TextureRect que l'on DÉPLACE au fil des
## étapes — elle vit dans la même couche que les marqueurs, donc au-dessus de la carte.
var pion: TextureRect = null

@onready var zone_carte: Control = $ZoneCarte
@onready var carte: TextureRect = $ZoneCarte/Carte
@onready var marqueurs: Control = $ZoneCarte/Marqueurs
@onready var label_lieu: Label = $Panneau/Marge/Colonne/LabelLieu
@onready var label_temps: Label = $Panneau/Marge/Colonne/LabelTemps
## ⭐⭐⭐ LE PANNEAU DE LA PARTIE SUR LA ROUTE (demande de l'auteur, 24 déc. 2026 : « ajouter le panneau des
## ressources du groupe sur la worldmap quand l'équipe est en exploration », puis, une fois vu : « je veux le
## même panneau qui est déjà affiché au townhub »). C'EST DONC LE MÊME : un cadre aux mêmes couleurs et aux mêmes
## mots que le panneau d'informations du hub (`Scenes/Hub/town_hub.tscn`, son `PanneauInfo`) — la bourse de
## l'équipe (`GameState.get_texte_bourse()`) et l'équipe active (`GameState.get_texte_equipe_active()`), deux
## phrases PARTAGÉES : aucun des deux écrans n'écrit la sienne.
## ⭐⭐⭐ LE BANDEAU DE LA PARTIE EST UNE SCÈNE À PART (voir Scenes/Commun/panneau_de_la_partie.tscn), instanciée ici
## exactement comme au hub : même cadre, même police, mêmes phrases — demande de l'auteur : « le bandeau affiché sur
## la carte du monde, on ne pourrait pas lui créer sa propre scène et l'instancier ? Comme ça tu ne dois pas refaire
## deux fois le travail entre la vue du donjon et la vue de la world map, ils appellent tous les deux le même bandeau
## avec les mêmes infos. » La carte n'en montre que DEUX lignes (la bourse et l'équipe active) : son lieu et son
## horloge vivent déjà dans sa colonne, et un écran de voyage n'a pas à parler de sauvegarde — les trois autres lignes
## sont cachées dans la scène elle-même (voir ses réglages `montrer_...`).
@onready var panneau_ressources: PanneauDeLaPartie = $Panneau/Marge/Colonne/PanneauRessources as PanneauDeLaPartie
@onready var label_selection: Label = $Panneau/Marge/Colonne/LabelSelection
@onready var label_trajet: Label = $Panneau/Marge/Colonne/LabelTrajet
## ⭐⭐⭐ LE BOUTON D'ACTION — UN SEUL BOUTON POUR DEUX GESTES (demande de l'auteur, 24 déc. 2026) : « Voyager
## vers … » quand la cible est ailleurs, « Entrer dans … » quand l'équipe est dessus, grisé « Aucun lieu
## sélectionné » quand il n'y a rien à faire. Son ÉTAT se lit dans `_etat_du_bouton_d_action`, son GESTE dans
## `_on_bouton_action_presse` — et les deux familles de mots ne se mélangent plus.
@onready var bouton_action: Button = $Panneau/Marge/Colonne/BtnAction
@onready var bouton_camper: Button = $Panneau/Marge/Colonne/BtnCamper
@onready var menu_camp: MenuCamp = $MenuCamp
@onready var popup_fiche: PopupFichePerso = $PopupFichePerso
@onready var journal: Label = $Panneau/Marge/Colonne/Defilement/JournalVoyage

var region: FicheRegion = null
var site_selectionne: FicheSite = null
## ⭐⭐⭐ LA PORTE SÉLECTIONNÉE (voir LiaisonRegion) : UNE PORTE SE CHOISIT COMME UN LIEU, elle ne se franchit
## pas d'un clic. Demande de l'auteur (7 déc. 2026) : « on voyage directement en cliquant sur le bouton, mais
## on devrait plutôt avoir, comme vers les cryptes, un bouton Voyager ».
## Cliquer une porte la met donc ici, et c'est « Voyager » qui fait le reste — d'abord MARCHER jusqu'à elle,
## puis la franchir (voir _demander_le_passage).
var porte_selectionnee: LiaisonRegion = null
## ⭐⭐⭐ LE TRAJET QUI MÈNE À UNE PORTE, gardé côté écran : `_voyage_destination` (un FicheSite) ne peut pas le
## porter. ⚠️ Ce n'est qu'un CONFORT D'AFFICHAGE : la vérité vit sur l'équipe (PartyData.voyage_porte_id), ce
## qui permet de reprendre la route après un combat, un camp, ou une partie fermée.
var _voyage_porte: LiaisonRegion = null
## ⭐⭐⭐ LA QUESTION DU PASSAGE — « Voulez-vous voyager vers … ? » avec son temps de route (LiaisonRegion.heures).
## Construite en code, comme les boutons du combat et du changement de destination, pour ne pas avoir à
## toucher la scène.
var dialogue_passage: ConfirmationDialog = null
## ⭐⭐ LA QUESTION D'UN POINT D'INTÉRÊT — « L'eau est glacée. Y puiser ? ». Construite en code comme celle
## du passage, et pour la même raison : la carte n'a pas à porter un dialogue de plus dans sa scène.
var dialogue_point: ConfirmationDialog = null
## Le point d'intérêt sur lequel on a posé la question, le temps que le joueur réponde.
var _point_en_question: FicheSite = null
## ⭐⭐⭐ LA FENÊTRE DE L'ÉPREUVE — « Qui tente ? », un bouton par membre vivant (voir _demander_qui_tente).
## Construite en code comme les deux questions au-dessus, et pour la même raison.
var dialogue_epreuve: AcceptDialog = null
## ⭐⭐⭐ LE MENU DES ENTRÉES CONNUES (voir _demander_l_entree) : construit en code, comme le menu des gestes
## — il ne s'ouvre que devant un donjon dont on connaît PLUSIEURS entrées.
var menu_entrees: PopupMenu = null
## Lignes du journal du dernier voyage (les tests s'en servent pour vérifier)
var journal_voyage: Array[String] = []
## ⭐⭐ LE VOYAGE EN COURS (voir GameConstants.HEURES_PAR_ETAPE et _faire_une_etape) : où l'on va, et
## combien d'heures il reste. C'est ce qui laisse le temps de CAMPER au milieu du trajet et de
## reprendre ensuite — « sans avoir terminé tout le trajet d'une traite » (l'auteur).
var _voyage_destination: FicheSite = null
var _voyage_heures_restantes: float = 0.0
var _voyage_lignes: Array[String] = []
## ⭐⭐ LE COMBAT DE ROUTE ATTEND QU'ON AIT LU (l'auteur : « je ne parviens pas à lire les évènements du
## journal avant le combat, il faut permettre une "pause" le temps de lire le message affiché et faire
## commencer le combat ensuite »). Il est PROPOSÉ, jamais imposé.
var _combat_en_attente: TableDonjon = null
## ⭐⭐ L'EMBUSCADE QUE CE COMBAT A LE DROIT DE FAIRE. Elle voyage AVEC la table en attente : c'est
## l'événement qui a déclenché la rencontre qui le sait (voir EvenementVoyage.surprise_possible) — la table
## seule ne dit rien de la façon dont on tombe dessus.
var _surprise_du_combat_en_attente: bool = true
## ⚠️ LA PROVENANCE DU COMBAT NE VIT PAS ICI : c'est `GameState.butin_en_attente`, une donnée de PARTIE,
## parce qu'un combat change de scène et détruit cette carte-là (voir _livrer_le_butin_attendu).
var bouton_combattre: Button = null

## ⭐⭐⭐ IL N'Y A PLUS DE BOUTON « CHANGER DE DESTINATION » — LE CLIC LE FAIT (voir _reviser_la_route_si_l_on_marche,
## appelé par _on_marqueur_presse et _on_porte_presse) : cliquer une destination la mémorise, et « Voyager » fait
## l'étape suivante vers elle. Demande de l'auteur, 7 déc. 2026 : « c'est plus instinctif et ça fait un bouton de
## moins ». Retiré, jamais remplacé — et cela répare au passage l'impossibilité de viser une PORTE en cours de
## route (le bouton ne travaillait que sur un lieu choisi).

## ⭐⭐⭐ LA GESTION DE L'ÉQUIPE N'EST PLUS UN ÉCRAN À PART SUR LA CARTE (24 déc. 2026). L'auteur, devant les
## deux menus de la route : « le menu camp et gestion d'équipe peuvent être combinés dans le même menu (Camp) —
## le menu gestion d'équipe n'apporte que le bouton Gérer qui pourrait être transféré sur le menu camp ».
## C'est donc LE CAMP qui le porte, sur chaque ligne de l'ordre (`MenuCamp._on_gerer`), et le menu est celui de
## `Scenes/Commun/gestion_equipe.gd` — le même que la taverne. Un seul bouton, un seul menu, un seul geste.
## ⚠️ Le donjon, lui, garde le sien : l'auteur n'a parlé que de la route, et sa demande ne se retourne pas
## contre ce qu'il a déjà validé (« le bouton peut toujours servir [...] en exploration »).

## ⭐⭐⭐ L'ÉTAT QU'UNE EMBUSCADE POSERA À L'ENTRÉE EN COMBAT (voir Voyage.appliquer_evenement) : il est mis
## de côté pendant l'événement, et posé à l'instant où la bagarre part — jamais avant. C'est la réponse à
## « mes personnages se retrouvent tous avec des dégâts continus appliqués avant même le début du combat ».
var _statut_du_combat: String = ""

## ⭐⭐⭐ LE JOURNAL DES QUÊTES, SUR LA ROUTE AUSSI (demande de l'auteur : un bouton dans l'UI « en jeu ») :
## ⚠️ Il s'appelle `journal_quetes` parce que `journal`, ici, est déjà le LABEL du journal de voyage.
var journal_quetes: JournalDesQuetes = null


## ==============================================================================
## MISE EN PLACE
## ==============================================================================

func _ready() -> void:
	region = GameState.region
	if region == null:
		region = DefinitionsRegions.get_region_par_defaut()
		GameState.region = region
	# ⭐⭐⭐ OÙ L'ON SE TIENT : la carte montre l'ÉQUIPE QUE L'ON JOUE (chaque équipe a son lieu, c'est ce qui
	# permet d'en gérer plusieurs) — et quand elle est SUR LA ROUTE, le moteur répond RIEN (voir
	# GameState.get_lieu_de_jeu) : sur une porte, l'équipe n'est à aucun lieu, et c'est la carte qui le dit
	# (« Vous êtes à la porte … »).
	#
	# ⚠️⚠️ ET LE REPLI SUR LE LIEU DE DÉPART NE S'APPLIQUE PAS DANS CE CAS — c'est ce qui a coincé l'auteur le
	# 7 déc. 2026 (« une fois sur l'autre carte, si je clique sur la porte de retour et que j'annule, coincé »).
	# Cette ligne-ci réécrivait `site_actuel` avec le lieu QUITTÉ de l'équipe (`get_site_equipe` rend `site_id`,
	# que seule une ARRIVÉE réécrit) : on se tenait sur une porte des Hautes Terres et le panneau annonçait
	# « Vous êtes à Cendregarde », en proposant d'ENTRER dans une ville qui n'est même pas dans la région
	# affichée — et le repli du dessous faisait de même à chaque ouverture de la carte.
	var sur_la_route: bool = (
		GameState.equipe_active != null and GameState.equipe_active.est_sur_la_route()
	)
	if GameState.equipe_active != null:
		GameState.site_actuel = GameState.get_lieu_de_jeu(GameState.equipe_active)
	if GameState.site_actuel == null and not sur_la_route:
		# ⚠️ LE LIEU DE DÉPART EST CELUI DE LA RÉGION (voir FicheRegion.get_site_de_depart), et non celui du
		# catalogue global : c'est la région qui décide de son point d'entrée. Une région qui ne déclare
		# aucun lieu n'en a donc aucun, et l'écran le dit (plutôt que d'en inventer un ailleurs).
		GameState.site_actuel = region.get_site_de_depart() if region != null else null
	_appliquer_la_region()
	bouton_action.pressed.connect(_on_bouton_action_presse)
	bouton_camper.pressed.connect(_on_bouton_camper_presse)
	if menu_camp != null:
		menu_camp.camp_termine.connect(_on_camp_termine)
		menu_camp.fiche_demandee.connect(_on_fiche_demandee)
		# ⭐⭐⭐ ET LE GESTE D'ÉQUIPE FAIT DANS LE CAMP PRÉVIENT LA CARTE (24 déc. 2026) : depuis que le camp
		# porte lui-même « Gérer… » (un membre transféré, séparé, rendu à la guilde), ce que la carte affiche
		# change aussi — son panneau de la partie, ses marqueurs, ses boutons.
		menu_camp.equipe_modifiee.connect(_rafraichir)
	_installer_le_journal()
	_installer_le_menu_des_entrees()
	_reprendre_le_trajet_en_cours()
	$Panneau/Marge/Colonne/BtnRetour.pressed.connect(_on_bouton_retour_presse)
	# ⭐⭐ LE BOUTON DU COMBAT DE ROUTE : il n'apparaît qu'avec un combat en attente, et il laisse le
	# temps de lire le journal. Construit ici, juste sous « Voyager », pour ne pas toucher à la scène.
	bouton_combattre = Button.new()
	bouton_combattre.name = "BtnCombattre"
	bouton_combattre.text = "Combattre"
	bouton_combattre.visible = false
	bouton_combattre.pressed.connect(_on_bouton_combattre_presse)
	bouton_action.get_parent().add_child(bouton_combattre)
	# ⭐⭐⭐ LE BOUTON « CHANGER DE DESTINATION » A ÉTÉ RETIRÉ, ET C'EST LE CLIC QUI LE REMPLACE (demande de
	# l'auteur : « c'est plus instinctif et ça fait un bouton de moins ») : cliquer une destination la
	# mémorise — la route est réécrite sur-le-champ, voir _reviser_la_route_si_l_on_marche — et « Continuer la
	# route » reprend vers elle. Rien à construire ici, donc : un bouton de moins sous « Voyager ».
	# ⭐⭐⭐ LA QUESTION DU PASSAGE (voir _demander_le_passage) : construite en code, comme les deux boutons
	# ci-dessus, pour ne pas avoir à toucher la scène. Elle ne s'ouvre QUE lorsqu'on se tient devant une porte.
	dialogue_passage = ConfirmationDialog.new()
	dialogue_passage.name = "DialoguePassage"
	dialogue_passage.title = "Franchir la porte"
	dialogue_passage.ok_button_text = "Voyager"
	dialogue_passage.cancel_button_text = "Rester ici"
	dialogue_passage.confirmed.connect(_on_passage_confirme)
	add_child(dialogue_passage)
	zone_carte.resized.connect(_placer_marqueurs)
	# ⭐⭐ LE LECTEUR DE COORDONNÉES (outil de développement, voir _creer_le_lecteur) : il vit DANS la zone
	# de carte, donc ses nombres sont exactement ceux de `FicheSite.position_carte` — l'espace où les
	# marqueurs se dessinent.
	_creer_le_lecteur()
	zone_carte.gui_input.connect(_on_zone_carte_clic)
	set_process(true)

	_creer_marqueurs()
	_rafraichir()
	# Si l'on a REPRIS une route interrompue, le journal le dit tout de suite : sans cela, on ouvrirait la
	# carte en se demandant pourquoi le bouton s'appelle « Continuer la route ».
	if not _voyage_lignes.is_empty():
		_afficher_journal(_voyage_lignes)
	# ⭐⭐⭐ ET SI UN BUTIN ATTENDAIT SON COMBAT (voir GameState.butin_en_attente) : c'est ICI qu'il se
	# ramasse — on ne revient sur la carte qu'après la fin d'un combat, quel qu'ait été son résultat.
	_livrer_le_butin_attendu()


## Le rectangle réellement occupé par l'image dans la zone de carte (l'image est
## centrée et garde ses proportions : c'est ce que fait TextureRect en stretch_mode 5).
## `taille_zone` permet d'interroger la conversion sans dépendre d'un affichage réel.
func get_rect_carte(taille_zone := Vector2.ZERO) -> Rect2:
	var taille := taille_zone if taille_zone != Vector2.ZERO else zone_carte.size
	if region == null or taille.x <= 0.0 or taille.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var image := region.get_taille_carte()
	if image.x <= 0.0 or image.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var echelle := minf(taille.x / image.x, taille.y / image.y)
	return Rect2((taille - image * echelle) * 0.5, image * echelle)


## Position à l'écran du marqueur d'un lieu, depuis FicheSite.position_carte.
func get_position_marqueur(site: FicheSite, taille_zone := Vector2.ZERO) -> Vector2:
	return get_position_ecran(site.position_carte, taille_zone)


## ⭐⭐ LA CONVERSION CARTE → ÉCRAN, une seule fois pour tout le monde : les marqueurs de lieu ET le pion
## de l'équipe, qui n'est pas un lieu mais un POINT de la carte (voir Voyage.get_position). Deux copies de
## ce calcul finiraient par diverger, et le pion ne tomberait plus sur la route.
func get_position_ecran(sur_la_carte: Vector2, taille_zone := Vector2.ZERO) -> Vector2:
	var rect := get_rect_carte(taille_zone)
	var image := region.get_taille_carte() if region != null else Vector2.ONE
	if image.x <= 0.0 or image.y <= 0.0:
		return rect.position
	return rect.position + Vector2(
		sur_la_carte.x * rect.size.x / image.x,
		sur_la_carte.y * rect.size.y / image.y
	)


## ⭐⭐⭐ L'INVERSE DE LA CONVERSION — ÉCRAN → CARTE. C'est l'outil qui manquait pour RÉGLER une position :
## demande de l'auteur, 7 déc. 2026 : « je n'ai pas d'outil pour mesurer les coordonnées en pixel ».
##
## ⚠️ Elle reste l'EXACT INVERSE de get_position_ecran, et elle vit juste à côté de lui : deux calculs
## séparés finiraient par diverger, et le nombre affiché ne serait plus celui où le marqueur se dessine.
## C'est get_position_ecran qu'il faut lire pour comprendre ce qui se passe ici, pas l'inverse.
func get_position_sur_carte(position_ecran: Vector2, taille_zone := Vector2.ZERO) -> Vector2:
	var rect := get_rect_carte(taille_zone)
	var image := region.get_taille_carte() if region != null else Vector2.ONE
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or image.x <= 0.0 or image.y <= 0.0:
		return Vector2.ZERO
	var dans_l_image := position_ecran - rect.position
	return Vector2(
		dans_l_image.x * image.x / rect.size.x,
		dans_l_image.y * image.y / rect.size.y
	)


## ⭐⭐⭐ CE QUE LA RÉGION CHANGE À L'ÉCRAN : son image. Isolé parce que FRANCHIR UNE PORTE change de carte
## SANS changer de scène (voir _on_liaison_pressee) : c'est le même écran qui montre alors une autre carte,
## avec ses propres marqueurs, sa propre échelle et ses propres événements.
func _appliquer_la_region() -> void:
	if region != null:
		carte.texture = region.fond_carte


## ⭐⭐⭐ FRANCHIR UNE PORTE VERS UNE AUTRE RÉGION (voir LiaisonRegion, et GameState.changer_de_region qui
## décide). L'ÉTAT change AVANT l'écran : c'est le moteur qui dit si l'on passe, où l'on arrive, et qui
## écrit la partie. Ici, on ne fait que reconstruire ce qui se voit — fond, marqueurs, commandes, journal.
func _on_liaison_pressee(liaison: LiaisonRegion) -> void:
	var compte_rendu := GameState.changer_de_region(liaison)
	if compte_rendu.is_empty():
		return
	region = GameState.region
	_appliquer_la_region()
	_creer_marqueurs()
	# ⭐⭐ ON JOURNALISE LA TRAVERSÉE, ET ON LAISSE LE TEMPS DE LA LIRE (LiaisonRegion.heures, et ce qui
	# s'y est passé) : un combat en traversant est PROPOSÉ, jamais imposé — c'est la règle de la route, et
	# elle vaut ici aussi.
	var lignes: Array[String] = compte_rendu["logs"]
	_afficher_journal(lignes)
	_statut_du_combat = str(compte_rendu.get("statut_du_combat", ""))
	_rafraichir()
	if compte_rendu["combat"] != null:
		_proposer_le_combat(compte_rendu["combat"] as TableDonjon, bool(compte_rendu.get("surprise_possible", true)))


## ⭐⭐⭐ LA QUESTION DU PASSAGE — demande de l'auteur : « arrivée à la transition : voyager vers (voulez-vous
## voyager vers ....: Xh de route) ». Elle s'ouvre quand l'équipe ARRIVE sur une porte, et la porte ne se
## franchit que sur un OUI : c'est ce qui laisse le temps de lire, et de refuser.
##
## ⭐ La porte à franchir est celle sur laquelle on se tient (GameState.get_porte_equipe) — donc celle qui
## ramène d'où l'on vient : c'est la règle des portes, et « la liaison est exactement inversée » (l'auteur).
func _demander_le_passage() -> void:
	var liaison := GameState.get_porte_equipe(GameState.equipe_active)
	if dialogue_passage == null or liaison == null:
		return
	var cible := DefinitionsRegions.get_region(liaison.region_cible)
	dialogue_passage.dialog_text = "Voulez-vous voyager vers %s ?\n\n%s de route par « %s »." % [
		cible.nom if cible != null else liaison.region_cible,
		Voyage.get_texte_duree(liaison.heures),
		liaison.nom
	]
	dialogue_passage.popup_centered()


func _on_passage_confirme() -> void:
	var liaison := GameState.get_porte_equipe(GameState.equipe_active)
	if liaison == null:
		return
	_on_liaison_pressee(liaison)


func _creer_marqueurs() -> void:
	# ⚠️⚠️ ON LES RETIRE TOUT DE SUITE, ET ON LES LIBÈRE ENSUITE : `queue_free` seul laisse le nœud dans
	# l'arbre jusqu'à la fin de la frame, donc pendant un instant les marqueurs des DEUX régions coexistent —
	# et un clic juste après avoir franchi une porte pouvait tomber sur l'ancien. C'est l'idiome du projet
	# (voir SaveSlots._construire_liste).
	for enfant in marqueurs.get_children():
		marqueurs.remove_child(enfant)
		enfant.queue_free()
	if region == null:
		return
	# ⭐⭐⭐ LES LIEUX VIENNENT DE LA RÉGION (voir FicheRegion.get_sites) : c'est elle qui les déclare, avec
	# leurs coordonnées, et la carte en fait ses boutons — ajouter une ville à une région, c'est l'ajouter là.
	# ⚠️⚠️ UNE RÉGION QUI N'EN DÉCLARE AUCUN N'AFFICHE AUCUN LIEU : plus de repli sur le catalogue global
	# (voir FicheRegion.get_sites) — la carte montre exactement ce que la fiche déclare.
	var lieux := region.get_sites()
	for rang in range(lieux.size()):
		var site := lieux[rang]
		var bouton := Button.new()
		bouton.name = "Marqueur_%s" % site.id
		bouton.text = "%d. %s" % [rang + 1, site.nom] # le chiffre est aussi un raccourci clavier
		bouton.custom_minimum_size = TAILLE_MARQUEUR
		bouton.size = TAILLE_MARQUEUR
		bouton.tooltip_text = "%s — %s" % [site.nom, site.get_type_texte()]
		# ⭐⭐⭐ L'ICÔNE DU LIEU (7 déc. 2026) : celle de sa fiche, sinon celle de son TYPE (voir
		# FicheSite.get_icone_carte) — une ville, un donjon et un point d'intérêt se distinguent donc
		# d'un coup d'œil, sans rien assigner à la main.
		# ⚠️⚠️ `expand_icon` EST INDISPENSABLE : sans lui, l'image s'affiche à sa taille réelle (256 px
		# pour les icônes du projet, mesuré) et dévore le marqueur, qui en fait 32 de haut.
		bouton.icon = site.get_icone_carte()
		bouton.expand_icon = true
		# ⚠️ LISSÉ : les icônes sont PEINTES, comme la carte et le pion (voir _creer_le_pion) — le filtre
		# Nearest du projet hacherait leurs bords.
		bouton.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		bouton.pressed.connect(_on_marqueur_presse.bind(site))
		marqueurs.add_child(bouton)
	# ⭐⭐⭐ ET LES PORTES VERS LES AUTRES RÉGIONS (voir LiaisonRegion, et DefinitionsRegions.get_liaisons_utilisables
	# qui écarte celles dont la zone n'existe pas encore). Elles se dessinent comme des lieux, mais elles se
	# FRANCHISSENT — d'où le signe qui les distingue.
	# ⚠️ PAS DE NUMÉRO : la numérotation des lieux est celle des raccourcis clavier, et y insérer des portes
	# décalerait tout ce qui existe.
	for liaison in DefinitionsRegions.get_liaisons_utilisables(region):
		var cible := DefinitionsRegions.get_region(liaison.region_cible)
		var bouton_porte := Button.new()
		bouton_porte.name = "Liaison_%s" % liaison.region_cible
		bouton_porte.text = "⇢ %s" % liaison.nom
		bouton_porte.custom_minimum_size = TAILLE_MARQUEUR
		bouton_porte.size = TAILLE_MARQUEUR
		bouton_porte.tooltip_text = "Passer vers %s%s" % [
			cible.nom if cible != null else liaison.region_cible,
			"\n" + liaison.description.strip_edges() if not liaison.description.strip_edges().is_empty() else ""
		]
		# ⚠️ LA POSITION VOYAGE AVEC LE BOUTON : une porte n'est pas un lieu, et aller la rechercher par son
		# nom serait une seconde convention à tenir (voir _placer_marqueurs).
		bouton_porte.set_meta("sur_la_carte", liaison.depart)
		# ⭐⭐⭐ ON SÉLECTIONNE, ON NE TRAVERSE PAS : cliquer une porte la choisit comme on choisit un lieu, et
		# c'est « Voyager » qui fait le reste (voir _on_porte_pressee et _demander_le_passage). Un clic qui
		# change de région ne laissait rien relire ni rien refuser.
		bouton_porte.pressed.connect(_on_porte_pressee.bind(liaison))
		marqueurs.add_child(bouton_porte)
	_creer_le_pion()
	_placer_marqueurs()


## ⭐⭐ LE PION DE L'ÉQUIPE : créé comme les marqueurs, et reconstruit avec eux (voir _creer_marqueurs,
## qui commence par vider la couche).
func _creer_le_pion() -> void:
	pion = TextureRect.new()
	pion.name = "PionEquipe"
	pion.texture = load(ICONE_PION)
	# ⚠️⚠️ SANS CES DEUX LIGNES, LE PION EST GÉANT : par défaut un TextureRect prend la TAILLE DE SA
	# TEXTURE comme taille minimum (512 px ici, mesuré à l'écran — il recouvrait la moitié de la carte).
	# `EXPAND_IGNORE_SIZE` le laisse libre de sa taille, et `STRETCH_SCALE` fait suivre l'image.
	pion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pion.stretch_mode = TextureRect.STRETCH_SCALE
	# ⚠️ LISSÉ : la carte et son pion sont peints, là où le reste du projet est en pixel art.
	pion.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pion.z_index = 50
	pion.visible = false
	marqueurs.add_child(pion)
	# La taille se donne APRÈS l'entrée dans l'arbre : avant, la taille minimum de la texture gagne.
	pion.size = Vector2(TAILLE_PION, TAILLE_PION)

	# ⭐ LE CERNE AU SOL, sous le drapeau (z_index plus bas) : une ellipse dorée qui accroche l'œil.
	cerne = Panel.new()
	cerne.name = "CerneEquipe"
	cerne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cerne.z_index = 40
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.18)
	style.border_color = Color(0.96, 0.80, 0.34)
	style.set_border_width_all(3)
	var rayon := int(TAILLE_CERNE.y * 0.5)
	style.corner_radius_top_left = rayon
	style.corner_radius_top_right = rayon
	style.corner_radius_bottom_left = rayon
	style.corner_radius_bottom_right = rayon
	cerne.add_theme_stylebox_override("panel", style)
	cerne.visible = false
	marqueurs.add_child(cerne)
	cerne.size = TAILLE_CERNE


## ⭐ LE PION SE PLACE PAR LE BAS ET PAR LE CENTRE : c'est le monticule de l'icône qui marque l'endroit où
## l'équipe se trouve, pas le sommet de sa hampe (le dessin descend jusqu'au dernier pixel de l'image).
## Il n'y a de pion QUE pendant un trajet : arrivé, c'est le marqueur du lieu qu'on regarde.
func _placer_le_pion() -> void:
	if pion == null or cerne == null:
		return
	var equipe := GameState.equipe_active
	# ⭐⭐ LE PION SE MONTRE AUSSI QUAND ON SE TIENT SUR UNE PORTE (voir GameState.est_sur_une_porte) :
	# arrivée de l'autre côté, l'équipe n'est à AUCUN lieu (elle est sur la route, sur la porte), et sans cela
	# plus rien ne dirait où elle est — le marqueur du lieu qu'elle a quitté est dans une autre région.
	if equipe == null or (not equipe.est_en_chemin() and not GameState.est_sur_une_porte(equipe)):
		pion.visible = false
		cerne.visible = false
		return
	var sur_la_carte := get_position_ecran(_position_de_l_equipe())
	pion.visible = true
	cerne.visible = true
	# Le cerne est CENTRÉ sur l'endroit, le drapeau s'y plante par le bas de sa hampe (son monticule).
	cerne.position = sur_la_carte - TAILLE_CERNE * 0.5
	pion.position = sur_la_carte - Vector2(TAILLE_PION * 0.5, TAILLE_PION)


## ⭐⭐⭐ L'ANCRE DE L'ÉQUIPE : la PORTE sur laquelle elle se tient (voir PartyData.porte_id), ou le lieu d'où
## elle vient. C'est « je suis ici », en pixels de la carte.
## ⚠️ ELLE N'EST PLUS QUE LE REPLI DE LA POSITION : un trajet connaît désormais SON PROPRE POINT DE DÉPART
## (PartyData.voyage_depart_point, posé par Voyage et réécrit quand la destination change) — c'est lui qui fait
## que le pion repart du milieu de la route après un demi-tour. L'ancre sert aux trajets d'avant ce champ, et
## c'est elle qui dit où se tient une équipe qui ne voyage pas.
func _ancre_de_l_equipe(equipe: PartyData) -> Vector2:
	var porte := GameState.get_porte_equipe(equipe)
	if porte != null:
		return porte.depart
	var site := GameState.get_site_equipe(equipe)
	return site.position_carte if site != null else Vector2.ZERO


## ⭐⭐⭐ OÙ LE PION SE DESSINE, en pixels de carte : l'ancre, ou le point courant du trajet.
## ⚠️⚠️ LE CALCUL N'EST PAS ICI : il est dans le MOTEUR (Voyage.get_position_du_trajet), parce qu'il couvre
## les TROIS sortes de trajet — vers un lieu, vers une porte, et depuis une porte. L'écran en avait sa copie,
## qui ne connaissait que la porte : le pion restait donc planté sur la porte pendant une marche de cette
## porte vers un lieu de la région (et il n'y avait qu'un endroit pour s'en apercevoir, l'écran).
func _position_de_l_equipe() -> Vector2:
	var equipe := GameState.equipe_active
	if equipe == null:
		return Vector2.ZERO
	return Voyage.get_position_du_trajet(equipe, _ancre_de_l_equipe(equipe), region)


func _placer_marqueurs() -> void:
	for enfant in marqueurs.get_children():
		if enfant is Button:
			enfant.size = TAILLE_MARQUEUR
			# ⭐⭐ UN LIEU SE RETROUVE PAR SON NOM (Marqueur_<id>), une PORTE PORTE SA POSITION AVEC ELLE
			# (voir _creer_marqueurs) : elle n'est pas un lieu, et la chercher par son nom serait une seconde
			# convention à tenir. Les deux finissent au même endroit, get_position_ecran.
			var sur_la_carte: Vector2 = Vector2.ZERO
			if enfant.has_meta("sur_la_carte"):
				sur_la_carte = enfant.get_meta("sur_la_carte")
			else:
				var site := _site_du_marqueur(enfant.name)
				if site == null:
					continue
				sur_la_carte = site.position_carte
			enfant.position = get_position_ecran(sur_la_carte) - TAILLE_MARQUEUR * 0.5
	# ⭐ Le pion se replace AVEC eux : un redimensionnement de la fenêtre bouge la carte, donc la route.
	_placer_le_pion()


func _site_du_marqueur(nom: String) -> FicheSite:
	# ⭐⭐ LE LIEU SE RETROUVE D'ABORD DANS LA RÉGION AFFICHÉE (voir FicheRegion.get_site) : c'est elle qui l'a
	# déclaré, avec sa position sur SA carte. ⚠️ Le catalogue global reste en second, pour un lieu que la
	# région ne déclare pas (une ville de guilde, par exemple) — mais il ne fait plus apparaître de marqueur.
	var identifiant := nom.trim_prefix("Marqueur_")
	if region != null:
		var lieu := region.get_site(identifiant)
		if lieu != null:
			return lieu
	return DefinitionsSites.get_site(identifiant)


## ==============================================================================
## LE LECTEUR DE COORDONNÉES (outil de développement)
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR (7 déc. 2026) : « je n'ai pas d'outil pour mesurer les coordonnées en pixel »
## — pour placer une ville (`FicheSite.position_carte`) ou une porte (`LiaisonRegion.depart`) sur SA carte.
##
## Il suit la souris, affiche le couple EN PIXELS DE LA CARTE, et un clic sur la carte le met dans le
## presse-papier : il n'y a plus qu'à le coller dans l'inspecteur. C'est ce qui remplace « devine, puis
## relance le jeu pour voir ».
##
## ⚠️⚠️ IL N'EXISTE QUE SI L'INTERRUPTEUR EST OUVERT dans le menu de debug (F10 — voir
## MenuDebug.montrer_les_coordonnees) : fermé, la carte est exactement celle d'avant, au pixel près.
const TAILLE_LECTEUR := 190
var lecteur: Label = null
## Le dernier couple affiché, et si le clic vient de le copier : c'est ce qui fait disparaître le
## « copié » dès que la souris bouge — un accusé de réception qui ne ment jamais.
var _dernier_texte: String = ""
var _copie_recente: bool = false


func _creer_le_lecteur() -> void:
	lecteur = Label.new()
	lecteur.name = "LecteurCoordonnees"
	lecteur.visible = false
	# ⚠️ Il ne prend aucun clic : on doit pouvoir CONTINUER à cliquer les marqueurs sous lui.
	lecteur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sous la fiche de personnage (100), au-dessus des marqueurs et du pion.
	lecteur.z_index = 90
	lecteur.add_theme_color_override("font_color", Color(1, 1, 1))
	lecteur.add_theme_font_size_override("font_size", 15)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.72)
	style.border_color = Color(0.96, 0.80, 0.34)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	lecteur.add_theme_stylebox_override("normal", style)
	# ⚠️⚠️ UNE TAILLE MINIMUM, ET PAS UNE TAILLE IMPOSÉE : lui donner une hauteur de 0 (ou une taille fixe)
	# le laisse sans rien à dessiner — il était invisible à l'écran alors que tout le reste marchait. On lui
	# donne donc une largeur mini (pour le cadrage, voir _rafraichir_le_lecteur) et on le laisse se
	# dimensionner sur son texte.
	lecteur.custom_minimum_size = Vector2(TAILLE_LECTEUR, 24)
	zone_carte.add_child(lecteur)


## Le couple affiché, en clair : c'est ce texte-là qu'on colle dans la fiche.
func get_texte_coordonnees() -> String:
	var sur_la_carte := get_position_sur_carte(zone_carte.get_local_mouse_position())
	return "%d, %d" % [roundi(sur_la_carte.x), roundi(sur_la_carte.y)]


func _rafraichir_le_lecteur() -> void:
	if lecteur == null:
		return
	lecteur.visible = MenuDebug.montrer_les_coordonnees and region != null
	if not lecteur.visible:
		return
	# L'accusé de réception ne survit pas au mouvement de la souris : dès que le couple change, « copié ! »
	# disparaît — on ne peut donc pas croire avoir copié le nombre qu'on regarde maintenant.
	var texte := get_texte_coordonnees()
	if texte != _dernier_texte:
		_dernier_texte = texte
		_copie_recente = false
	lecteur.text = "📍 Carte : %s%s" % [texte, "   (copié !)" if _copie_recente else ""]
	# ⚠️ Sa TAILLE suit son texte (voir custom_minimum_size dans _creer_le_lecteur) : lui en imposer une
	# ici écraserait le réglage, et le cadre serait coupé.
	# ⚠️⚠️ LE LECTEUR SUIT LA SOURIS SANS JAMAIS SORTIR DE LA ZONE DE CARTE — ET ON BORNE LES DEUX BOUTS :
	# borner seulement le maximum le laissait partir à gauche dès que la souris était hors de la zone
	# (coordonnées négatives), donc invisible à l'écran. Au bord, il passerait de toute façon sous le
	# panneau de droite, et ses nombres deviendraient illisibles.
	var coin := zone_carte.get_local_mouse_position() + Vector2(14, 14)
	coin.x = clampf(coin.x, 0.0, maxf(0.0, zone_carte.size.x - TAILLE_LECTEUR))
	coin.y = clampf(coin.y, 0.0, maxf(0.0, zone_carte.size.y - 28.0))
	lecteur.position = coin


func _process(_delta: float) -> void:
	_rafraichir_le_lecteur()


## ⭐ Un CLIC sur la carte (pas sur un marqueur : eux gardent leur clic pour eux) met le couple dans le
## presse-papier — c'est le geste qui sert, puisqu'on le colle dans l'inspecteur.
## ⚠️ On ne l'écrit PAS dans le journal du voyage : ce journal raconte la route, pas les outils. Le lecteur
## l'annonce lui-même (« copié ! »), et la sortie de Godot garde une trace pour la copie à la main.
func _on_zone_carte_clic(evenement: InputEvent) -> void:
	if not MenuDebug.montrer_les_coordonnees:
		return
	var clic := evenement as InputEventMouseButton
	if clic == null or not clic.pressed or clic.button_index != MOUSE_BUTTON_LEFT:
		return
	var texte := get_texte_coordonnees()
	DisplayServer.clipboard_set(texte)
	_copie_recente = true
	print("Coordonnées de carte copiées : ", texte)


## ==============================================================================
## AFFICHAGE
## ==============================================================================

## ⭐⭐⭐ RAFRAÎCHIR : on règle d'abord les commandes selon l'état du jeu, PUIS on impose le seul cas qui
## les surclasse toutes — un combat en attente, qui ne laisse que « Combattre ».
func _rafraichir() -> void:
	_rafraichir_les_commandes()
	# ⭐⭐ LE PION SUIT CHAQUE ÉTAPE : _rafraichir est appelé après chacune (voir continuer_la_route), donc
	# l'icône avance sur la carte en même temps que le journal de la route se remplit.
	_placer_le_pion()
	if _combat_en_attente == null:
		return
	# ⭐⭐⭐ UN COMBAT EN ATTENTE NE LAISSE QU'UN GESTE : le lire, et le lancer. Demande de l'auteur :
	# « quand un évènement arrive, les boutons doivent être désactivés tant que le message n'est pas
	# validé dans le log […] le bouton "retour" devrait être bloqué aussi au moment de l'évènement ».
	# ⚠️ C'est ce qui manquait : on entrait dans la ville ou on campait EN PLEINE EMBUSCADE, parce que
	# l'écran oubliait le trajet au moment où le combat était proposé (voir continuer_la_route).
	var boutons: Array[Button] = [bouton_action, bouton_camper]
	for bouton in boutons:
		if bouton == null:
			continue
		bouton.disabled = true
		bouton.tooltip_text = "Le journal doit être lu : lancez le combat (bouton « Combattre »)."
	var retour := $Panneau/Marge/Colonne/BtnRetour as Button
	if retour != null:
		retour.disabled = true
		retour.tooltip_text = "Le journal doit être lu : lancez le combat."
	if bouton_combattre != null:
		bouton_combattre.visible = true


## ⭐⭐⭐ L'ÉTAT DU BOUTON D'ACTION — UN SEUL BOUTON, DEUX FAMILLES DE MOTS (demande de l'auteur, 24 déc. 2026) :
## « lieu cliqué et l'équipe est sur ce lieu "entrer dans…", lieu cliqué et l'équipe n'y est pas "voyager vers…" et
## voilà (ça épure et ça fait encore gagner un bouton). Rien de cliqué/sélectionné, bouton grisé "aucun lieu
## sélectionné" ? »
##
## ⚠️ LE GESTE NE CHANGE PAS : c'est `_on_bouton_action_presse` qui aiguille vers les mêmes chemins qu'avant. Ici, on
## ne choisit que le MOT — et on le choisit AVANT tous les `return` de `_rafraichir_les_commandes` : l'état du bouton
## ne dépend que de la situation (où l'on est, ce qui est choisi, ce qui attend), jamais du chemin par lequel on l'a
## lue.
##
## ⚠️⚠️ « RIEN DE SÉLECTIONNÉ » VAUT LE LIEU SOUS LES PIEDS : debout dans une ville, il y a quelque chose à faire
## (« Entrer dans Cendregarde ») — c'est le geste de tous les jours, et le griser pour exiger un clic sur le lieu où
## l'on se tient déjà serait une régression. Le bouton n'est donc gris que lorsqu'il n'y a VRAIMENT rien à faire :
## personne sous les pieds, rien de choisi.
func _etat_du_bouton_d_action(ici: FicheSite, porte_ici: LiaisonRegion, en_route: bool) -> void:
	if bouton_action == null:
		return
	var combat := _combat_en_attente != null

	# ── 1. EN CHEMIN : le bouton fait l'étape suivante, et on entre en arrivant (c'est dit au survol). ──
	if en_route:
		bouton_action.text = "Voyager vers %s" % _nom_de_la_destination()
		bouton_action.disabled = combat
		bouton_action.tooltip_text = (
			"Un combat attend : la route reprend après."
			if combat
			else "Une étape de plus vers %s — on entre en arrivant." % _nom_de_la_destination()
		)
		return

	# ── 2. UNE PORTE : la choisie passe avant celle où l'on se tient (voir _on_bouton_voyager_presse). ──
	if porte_selectionnee != null:
		bouton_action.text = "Voyager vers %s" % _nom_de_region(porte_selectionnee.region_cible)
		bouton_action.disabled = combat
		bouton_action.tooltip_text = (
			"Franchir « %s »." % porte_selectionnee.nom
			if porte_ici != null and porte_selectionnee.id == porte_ici.id
			else "Marcher jusqu'à la porte, puis la franchir (une étape à la fois)."
		)
		return
	if porte_ici != null and site_selectionne == null:
		bouton_action.text = "Voyager vers %s" % _nom_de_region(porte_ici.region_cible)
		bouton_action.disabled = combat
		bouton_action.tooltip_text = "Franchir « %s »." % porte_ici.nom
		return

	# ── 3. LA CIBLE : ce qui est choisi, sinon le lieu SOUS LES PIEDS (voir la note plus haut). ──
	var cible: FicheSite = site_selectionne if site_selectionne != null else ici
	if cible == null:
		bouton_action.text = "Aucun lieu sélectionné"
		bouton_action.disabled = true
		bouton_action.tooltip_text = "Cliquez un lieu sur la carte : le bouton dira ce qu'on peut y faire."
		return

	# ── 4. LA CIBLE EST SOUS LES PIEDS : ON ENTRE (et le verbe vient de la fiche du lieu). ──
	if cible == ici:
		var entrable := lieu_entrable()
		if entrable == null:
			bouton_action.text = "Entrer"
			bouton_action.disabled = true
			bouton_action.tooltip_text = "Aucune équipe à faire entrer."
			return
		bouton_action.disabled = combat
		if entrable.est_un_point_d_interet():
			# ⭐⭐⭐ UN POINT D'INTÉRÊT NE S'« ENTRE » PAS : il s'UTILISE. Le verbe vient de sa fiche —
			# « Puiser », « Fouiller », « Prier » (voir FicheSite.verbe) — et, à défaut, « Explorer ».
			# ⚠️ ET QUAND IL EST ÉPUISÉ, ON LE DIT ICI : c'est la carte qui porte cette information (voir
			# PointInteret.get_texte_indisponible), et non un écran qu'on n'ouvrira pas. Le bouton reste donc
			# VISIBLE mais fermé — le lieu n'est pas effacé, il est terminé.
			var disponible := PointInteret.est_disponible(entrable)
			bouton_action.disabled = combat or not disponible
			var verbe := entrable.verbe.strip_edges()
			bouton_action.text = verbe if not verbe.is_empty() else "Explorer"
			bouton_action.tooltip_text = "%s — %s" % [entrable.nom, entrable.get_type_texte()]
			if not disponible:
				bouton_action.tooltip_text += "\n" + PointInteret.get_texte_indisponible(entrable)
			return
		bouton_action.text = "Entrer dans %s" % entrable.nom
		bouton_action.tooltip_text = "%s — %s" % [entrable.nom, entrable.get_type_texte()]
		# ⭐⭐⭐ ON DIT QU'IL Y AURA UNE QUESTION : plusieurs entrées connues de ce donjon, et le survol en donne le
		# compte (voir _demander_l_entree). Un lieu qui n'est pas un donjon n'a jamais d'entrée connue.
		var entrees := GameState.get_entrees_du_donjon(entrable)
		if entrees.size() > 1:
			bouton_action.tooltip_text += (
				" · %d entrées connues : le bouton les proposera." % entrees.size()
			)
		return

	# ── 5. LA CIBLE EST AILLEURS : ON Y VA. ──
	bouton_action.text = "Voyager vers %s" % cible.nom
	bouton_action.tooltip_text = "Marcher jusqu'à %s, une étape à la fois." % cible.nom
	# ⭐⭐⭐ DEPUIS UNE PORTE, ON REJOINT N'IMPORTE QUEL LIEU DE LA RÉGION : le graphe des routes relie des LIEUX
	# entre eux (DefinitionsSites.peut_aller), et une porte n'en est pas un — elle est sur la route, entre deux
	# cartes. La marche se compte alors depuis la porte (voir _rafraichir_les_commandes).
	var joignable := (
		(porte_ici != null and ici == null) or (ici != null and DefinitionsSites.peut_aller(ici, cible))
	)
	if not joignable:
		bouton_action.disabled = true
		bouton_action.tooltip_text = "Aucune route ne mène là d'ici."
		return
	bouton_action.disabled = combat


## ⭐⭐ UN TRAJET EST EN COURS (vers un LIEU ou vers une PORTE — voir _voyage_porte) : les deux comptent comme
## « en route », sinon le panneau offrirait « Voyager » au milieu d'une marche vers une porte.
func _en_route() -> bool:
	return _voyage_destination != null or _voyage_porte != null


func _rafraichir_les_commandes() -> void:
	var ici := GameState.site_actuel
	# ⭐⭐ LA PORTE SUR LAQUELLE ON SE TIENT (voir GameState.est_sur_une_porte) : elle sert aux LIBELLÉS — « vous
	# êtes à la porte … » plutôt que « vous n'êtes nulle part » — comme aux commandes plus bas. Lue UNE fois.
	var porte_ici := GameState.get_porte_equipe(GameState.equipe_active)

	# ⭐⭐ EN CHEMIN, ON N'EST À AUCUN DES DEUX ENDROITS : le lieu d'une équipe qui voyage est encore celui
	# qu'elle a QUITTÉ (c'est l'ARRIVÉE qui l'écrira), si bien que la carte annonçait « Vous êtes à
	# Cendregarde » pendant qu'on marchait vers les cryptes, et surlignait Cendregarde comme « vous êtes
	# ici ». Le trajet se lit sur l'ÉQUIPE (PartyData), comme partout ailleurs.
	var en_chemin := GameState.equipe_active != null and GameState.equipe_active.est_en_chemin()
	var vers: FicheSite = DefinitionsSites.get_site(
		GameState.equipe_active.voyage_arrivee
	) if en_chemin else null

	if label_temps != null and GameState.temps != null:
		label_temps.text = GameState.temps.get_texte()

	# ⭐⭐⭐ LE PANNEAU DE LA PARTIE, LE MÊME QUE CELUI DU HUB (demande de l'auteur, 24 déc. 2026) : la bourse et
	# l'équipe active, dans un cadre. ⚠️ IL NE S'AFFICHE QUE S'IL Y A UNE ÉQUIPE À NOURRIR : sans équipe active,
	# la carte ne prête personne et n'a aucune bourse à montrer — la même garde que les boutons de voyage (voir
	# plus bas, `bouton_action`).
	# ⚠️⚠️ IL SE RAFRAÎCHIT ICI, AVEC LE RESTE : `_rafraichir` passe par cette fonction après chaque étape de
	# route, chaque camp et chaque retour de combat — l'or gagné ou les vivres consommés se voient donc tout de
	# suite, sans qu'un second chemin ait à y penser.
	if panneau_ressources != null:
		var il_y_a_une_equipe := GameState.equipe_active != null \
			and not GameState.equipe_active.membres.is_empty()
		panneau_ressources.visible = il_y_a_une_equipe
		if il_y_a_une_equipe:
			# Le bandeau lit GameState lui-même (bourse et équipe active) : la carte n'a aucune phrase à écrire,
			# exactement comme le hub — c'est le partage demandé par l'auteur.
			panneau_ressources.rafraichir()

	for enfant in marqueurs.get_children():
		if not enfant is Button:
			continue
		var site := _site_du_marqueur(enfant.name)
		var bouton := enfant as Button
		if site == null or ici == null:
			continue
		if en_chemin and site == ici:
			# Le lieu qu'on a quitté : on n'y est plus, c'est de là qu'on vient.
			bouton.modulate = Color.WHITE
			bouton.tooltip_text = "%s — le lieu que vous avez quitté" % site.nom
		elif en_chemin and site == vers:
			bouton.modulate = Color(1.0, 0.92, 0.6)
			bouton.tooltip_text = "%s — votre destination" % site.nom
		elif site == ici:
			bouton.modulate = Color(1.0, 0.92, 0.6) # le lieu où l'on se trouve
			bouton.tooltip_text = "%s — vous êtes ici" % site.nom
		elif DefinitionsSites.peut_aller(ici, site):
			bouton.modulate = Color.WHITE
			var heures_route := Voyage.duree_heures(ici, site, region)
			bouton.tooltip_text = "%s — %s de marche" % [site.nom, Voyage.get_texte_duree(heures_route)]
		else:
			bouton.modulate = Color(0.65, 0.65, 0.65)
			bouton.tooltip_text = "%s — aucune route ne mène là" % site.nom

	if en_chemin:
		label_lieu.text = "En route vers %s." % (vers.nom if vers != null else "une destination perdue")
	elif porte_ici != null and ici == null:
		# ⭐⭐⭐ SE TENIR SUR UNE PORTE, ÇA SE DIT COMME UN LIEU — demande de l'auteur : « la carte indique
		# "vous êtes nulle part", elle pourrait indiquer "vous êtes à porte du nord" comme si c'était un
		# lieu ». C'est vrai : l'équipe n'est à aucun LIEU (aucun service ne s'ouvre), mais elle est quelque
		# part, et la carte doit le dire — sans quoi elle a l'air perdue entre deux cartes.
		label_lieu.text = "Vous êtes à la porte « %s »." % porte_ici.nom
	elif ici != null:
		label_lieu.text = "Vous êtes à %s." % ici.nom
	else:
		label_lieu.text = "Vous n'êtes nulle part."

	# ⭐⭐⭐ UN SEUL BOUTON POUR DEUX GESTES (demande de l'auteur, 24 déc. 2026) : « les boutons "voyager/continuer la
	# route" et "entrer dans…" pourraient être un seul et même bouton : lieu cliqué et l'équipe est sur ce lieu
	# "entrer dans…", lieu cliqué et l'équipe n'y est pas "voyager vers…" et voilà (ça épure et ça fait encore
	# gagner un bouton). Rien de cliqué/sélectionné, bouton grisé "aucun lieu sélectionné" ? »
	# ⚠️ LE GESTE NE BOUGE PAS : `_on_bouton_action_presse` aiguille vers les mêmes chemins qu'avant (continuer la
	# route, franchir une porte, entrer, marcher). Ce qui suit ne s'occupe plus que des LIBELLÉS du panneau ; l'état
	# du bouton, lui, est décidé AVANT tous leurs `return` — il ne dépend que de la situation.
	# ⚠️⚠️ UN TRAJET PEUT MENER À UNE PORTE (voir _voyage_porte) : les deux comptent comme « en route », sinon le
	# panneau offrirait « Voyager » au milieu d'une marche vers une porte.
	var en_route := _en_route()
	_etat_du_bouton_d_action(ici, porte_ici, en_route)

	# On ne campe qu'avec une équipe jouée : c'est elle que le camp soigne
	if bouton_camper != null:
		var peut_camper := GameState.equipe_active != null and not GameState.equipe_active.membres.is_empty()
		bouton_camper.disabled = not peut_camper
		bouton_camper.tooltip_text = "" if peut_camper else "Aucune équipe active."

	# ⭐⭐ PENDANT UN VOYAGE, LE BOUTON D'ACTION FAIT L'ÉTAPE SUIVANTE (« Voyager vers … », voir
	# _etat_du_bouton_d_action) : on ne peut plus entrer dans un lieu, on est en chemin — et on y entrera en
	# arrivant. « Camper », juste à côté, reste ouvert : c'est ainsi qu'on s'arrête au milieu du trajet (demande
	# de l'auteur).
	if bouton_combattre != null:
		bouton_combattre.visible = _combat_en_attente != null

	if en_route:
		var vers_texte := _nom_de_la_destination()
		label_selection.text = "En route vers %s." % vers_texte
		label_trajet.text = "Encore %s de marche — une étape fait %s. Cliquez une autre destination pour changer de route." % [
			Voyage.get_texte_duree(_voyage_heures_restantes),
			Voyage.get_texte_duree(GameConstants.HEURES_PAR_ETAPE)
		]
		# ⭐⭐⭐ ON CHANGE DE DESTINATION EN CLIQUANT LA NOUVELLE (voir _reviser_la_route_si_l_on_marche) : la
		# route est réécrite à l'instant du clic, donc tout ce qui précède dit déjà où l'on va, et le bouton
		# reprend vers elle. Plus de bouton : deux commandes pour un seul but.
		return

	# ⭐⭐⭐ SE TENIR SUR UNE PORTE (voir GameState.est_sur_une_porte) : l'équipe est arrivée de l'autre côté,
	# sur la route et à AUCUN lieu. « Voyager », ici, c'est FRANCHIR la porte — et c'est la même question qui
	# repose, pour le joueur qui a répondu « Rester ici » (voir _demander_le_passage).
	if porte_ici != null and site_selectionne == null and porte_selectionnee == null:
		label_selection.text = "Vous êtes à la porte « %s ».\n%s" % [
			porte_ici.nom,
			porte_ici.description.strip_edges() if not porte_ici.description.strip_edges().is_empty() else "De là, vous pouvez rejoindre les lieux de la région."
		]
		label_trajet.text = "Franchir la porte : %s de route vers %s. Cliquez un lieu pour vous y rendre." % [
			Voyage.get_texte_duree(porte_ici.heures),
			_nom_de_region(porte_ici.region_cible)
		]
		return

	# ⭐⭐⭐ UNE PORTE SÉLECTIONNÉE : ce qu'elle promet — la région où elle mène, la marche pour y arriver, et
	# la traversée elle-même (LiaisonRegion.heures). C'est le pendant d'un lieu choisi, juste en dessous.
	if porte_selectionnee != null:
		var vers_region := _nom_de_region(porte_selectionnee.region_cible)
		label_selection.text = "Porte « %s » — vers %s\n%s" % [
			porte_selectionnee.nom,
			vers_region,
			porte_selectionnee.description.strip_edges() if not porte_selectionnee.description.strip_edges().is_empty() else "Un passage vers une autre carte."
		]
		# ⭐⭐⭐ UNE PORTE SUR LAQUELLE ON SE TIENT DÉJÀ (voir GameState.est_sur_une_porte) : il n'y a AUCUNE
		# marche à annoncer. Promettre une route de rien n'est pas une phrase, et c'est par là que l'auteur
		# s'est retrouvé coincé (« je clique sur la porte de retour et j'annule ») : la porte sélectionnée
		# était celle sous ses pieds. On le dit, et « Voyager » la FRANCHIT (voir commencer_le_voyage_vers_la_porte).
		if porte_ici != null and porte_selectionnee.id == porte_ici.id:
			label_trajet.text = "Vous êtes déjà à cette porte : « Voyager » la franchit — %s de route vers %s." % [
				Voyage.get_texte_duree(porte_selectionnee.heures), vers_region
			]
			return
		var marche := _position_de_l_equipe().distance_to(porte_selectionnee.depart)
		var heures_marche := region.get_heures(marche) if region != null else 0.0
		# ⭐⭐⭐ LA DISTANCE NE S'AFFICHE PAS : elle sert au CALCUL (c'est elle qui donne les heures de marche),
		# et le nombre de pixels de la carte n'est pas une information de jeu — demande de l'auteur, 7 déc. 2026 :
		# « retirer le nombre de pixel de la route juste indiquer le temps de voyage (elle sert juste au calcul
		# et n'a pas besoin d'être indiquée en jeu) ». ⚠️ Ne pas remettre `roundi(marche)` dans la phrase.
		label_trajet.text = "%s de marche jusqu'à la porte, puis %s de traversée vers %s." % [
			Voyage.get_texte_duree(heures_marche), Voyage.get_texte_duree(porte_selectionnee.heures), vers_region
		]
		return

	# ⭐⭐⭐ DEPUIS UNE PORTE, ON REJOINT N'IMPORTE QUEL LIEU DE LA RÉGION : le graphe des routes relie des
	# LIEUX entre eux (DefinitionsSites.peut_aller), et une porte n'en est pas un — elle est sur la route,
	# entre deux cartes. Sans cette branche, `site_actuel` étant vide, le panneau répondait « Vous y êtes
	# déjà » à N'IMPORTE quel lieu choisi et laissait « Voyager » grisé : c'est exactement ce que l'auteur a
	# signalé (« je ne peux plus choisir de destination »), et la distance se compte donc depuis la porte.
	if porte_ici != null and ici == null and site_selectionne != null:
		label_selection.text = "%s — %s\n%s" % [
			site_selectionne.nom, site_selectionne.get_type_texte(), site_selectionne.description
		]
		var pixels := _position_de_l_equipe().distance_to(site_selectionne.position_carte)
		var heures := region.get_heures(pixels) if region != null else 0.0
		# ⚠️ La distance sert au calcul des heures, elle ne s'affiche pas (voir plus haut : demande de l'auteur).
		label_trajet.text = "%s de marche." % Voyage.get_texte_duree(heures)
		return

	if site_selectionne == null:
		# ⚠️ L'INVITE NE PROMET PLUS DE BOUTON PAR SON NOM : il n'y en a plus qu'un, et c'est LUI qui dit ce qu'il
		# fera — « Entrer dans … », « Voyager vers … », ou grisé « Aucun lieu sélectionné » (voir
		# _etat_du_bouton_d_action).
		label_selection.text = "Cliquez un lieu sur la carte (ou tapez son numéro) — « Camper » (C), retour (Échap)."
		label_trajet.text = ""
		return

	label_selection.text = "%s — %s\n%s" % [
		site_selectionne.nom,
		site_selectionne.get_type_texte(),
		site_selectionne.description,
	]

	if ici == null or site_selectionne == ici:
		label_trajet.text = "Vous y êtes déjà."
		return

	if not DefinitionsSites.peut_aller(ici, site_selectionne):
		label_trajet.text = "Aucune route ne relie %s à %s." % [ici.nom, site_selectionne.nom]
		return

	var pixels := Voyage.distance(ici, site_selectionne)
	var heures := Voyage.duree_heures(ici, site_selectionne, region)
	# ⚠️ La distance sert au calcul des heures, elle ne s'affiche pas (voir plus haut : demande de l'auteur).
	label_trajet.text = "%s de marche." % Voyage.get_texte_duree(heures)


func _afficher_journal(lignes: Array[String]) -> void:
	journal_voyage = lignes
	journal.text = "\n".join(lignes) if not lignes.is_empty() else "Rien à signaler."


## ⭐ LE NOM DE CE QUE L'ON VA ATTEINDRE : un lieu, ou une porte (voir _voyage_porte). C'est ce que le
## panneau annonce, et c'est aussi le sujet de ses survols — une seule formulation, donc, pour les deux.
func _nom_de_la_destination() -> String:
	if _voyage_porte != null:
		return "la porte « %s »" % _voyage_porte.nom
	return _voyage_destination.nom if _voyage_destination != null else "une destination perdue"


## Le nom d'une région par son identifiant, ou l'identifiant lui-même si elle n'existe pas encore — ce qui
## peut arriver : une porte peut viser une région pas encore écrite, et elle ne se dessine alors pas.
func _nom_de_region(region_id: String) -> String:
	var cible := DefinitionsRegions.get_region(region_id)
	return cible.nom if cible != null else region_id


## ==============================================================================
## VOYAGER
## ==============================================================================

func _on_marqueur_presse(site: FicheSite) -> void:
	site_selectionne = site
	porte_selectionnee = null
	# ⭐⭐⭐ LE CLIC EST LE GESTE DU CHANGEMENT DE DESTINATION (voir _reviser_la_route_si_l_on_marche) : pendant une
	# route, il la réécrit sur-le-champ vers ce lieu ; le reste du temps, il ne fait que choisir.
	_reviser_la_route_si_l_on_marche(site, null)
	_rafraichir()


## ⭐⭐⭐ CHOISIR UNE PORTE (voir _creer_marqueurs) : elle se sélectionne comme un lieu, avec ce qu'elle promet
## — quelle région elle mène, ce que la marche jusqu'à elle coûte, et ce que la traversée coûte. Le voyage
## vers un lieu et le voyage vers une porte s'excluent : cliquer l'un vide l'autre.
func _on_porte_pressee(liaison: LiaisonRegion) -> void:
	porte_selectionnee = liaison
	site_selectionne = null
	# ⭐⭐⭐ UNE PORTE EST UNE DESTINATION COMME UNE AUTRE : le clic la vise pendant une route (défaut réparé —
	# l'auteur : « je ne peux pas changer de destination vers la route du nord »). Le reste du temps, il la
	# choisit, et « Voyager » la marche puis la franchit.
	_reviser_la_route_si_l_on_marche(null, liaison)
	_rafraichir()


## ⭐⭐⭐ LE GESTE DU BOUTON D'ACTION — DEUX FAMILLES DE MOTS, LES MÊMES CHEMINS QU'AVANT (demande de l'auteur,
## 24 déc. 2026 : un seul bouton au lieu de « Voyager » + « Entrer »).
##
## « Entrer dans … » : la cible (ce qui est choisi, ou le lieu sous les pieds — voir `_etat_du_bouton_d_action`) est
## le lieu où l'équipe se tient. On ouvre alors le lieu exactement comme le faisait son bouton.
## ⚠️ NI PORTE CHOISIE NI TRAJET EN COURS : une porte choisie et une route qui marche ont leurs propres chemins,
## juste en dessous, et ce sont eux qui doivent gagner.
func _on_bouton_action_presse() -> void:
	var ici := GameState.site_actuel
	var cible: FicheSite = site_selectionne if site_selectionne != null else ici
	if not _en_route() and porte_selectionnee == null and cible != null and cible == ici:
		_on_bouton_entrer_presse()
		return
	_on_bouton_voyager_presse()


## ⭐⭐ UN SEUL BOUTON, DEUX SENS : « Voyager » commence le trajet (première étape), et pendant un
## voyage il fait l'étape suivante. C'est ainsi qu'on peut s'arrêter en chemin — « Camper » est juste à
## côté, et le voyage attend là où il en est.
func _on_bouton_voyager_presse() -> void:
	if _voyage_destination != null or _voyage_porte != null:
		continuer_la_route()
		return
	# ⭐⭐⭐⚠️⚠️ CE QUI EST CHOISI PASSE AVANT LA PORTE OÙ L'ON SE TIENT — correctif du 7 déc. 2026, sur la
	# recette de l'auteur : « si je cherche à cliquer une destination et que je fais voyager, l'équipe ne bouge
	# plus, seul le message "voulez-vous voyager vers les hautes terres…" ». Debout sur une porte, ce message
	# est la réponse à « RIEN n'est choisi » — jamais à un lieu choisi, qui se MARCHE. L'ordre inverse avalait
	# le geste, et le joueur ne pouvait plus quitter la porte qu'en la franchissant.
	if porte_selectionnee != null:
		commencer_le_voyage_vers_la_porte(porte_selectionnee)
		return
	if site_selectionne != null:
		commencer_le_voyage(site_selectionne)
		return
	# ⭐⭐⭐ RIEN N'EST CHOISI, ET L'ON SE TIENT SUR UNE PORTE : « Voyager », c'est alors FRANCHIR cette porte — et
	# c'est une question (voir _demander_le_passage). Sans cette branche, le bouton ne faisait RIEN du tout sur
	# une porte : le joueur qui venait de répondre « Rester ici » n'avait plus qu'à cliquer la porte lui-même,
	# sans savoir quoi en faire.
	if GameState.est_sur_une_porte(GameState.equipe_active):
		_demander_le_passage()


## ⭐⭐ LE COMBAT DE ROUTE EST PROPOSÉ, JAMAIS IMPOSÉ (l'auteur : « je ne parviens pas à lire les
## évènements du journal avant le combat, il faut permettre une "pause" le temps de lire le message
## affiché et faire commencer le combat ensuite »). Le journal reste affiché, et le bouton « Combattre »
## apparaît : c'est le joueur qui déclenche.
## ⚠️ LA PROVENANCE D'UN COMBAT N'EST PAS ICI : un lieu qui attend le sien s'est déjà inscrit dans la PARTIE
## (`GameState.butin_en_attente`), parce que le combat change de scène et que cette carte-ci sera détruite.
func _proposer_le_combat(table: TableDonjon, surprise_possible: bool = true) -> void:
	_combat_en_attente = table
	_surprise_du_combat_en_attente = surprise_possible
	if bouton_combattre != null:
		bouton_combattre.visible = true
		bouton_combattre.tooltip_text = "Lancer le combat qui vient d'être annoncé."
	_rafraichir()


func _on_bouton_combattre_presse() -> void:
	var table := _combat_en_attente
	var surprise := _surprise_du_combat_en_attente
	_combat_en_attente = null
	_surprise_du_combat_en_attente = true
	if bouton_combattre != null:
		bouton_combattre.visible = false
	if table != null:
		_lancer_combat(table, surprise)


## ⭐⭐⭐ CLIQUER UNE DESTINATION, C'EST LA CHOISIR — ET PENDANT UNE ROUTE, C'EST LA RÉÉCRIRE.
##
## Demande de l'auteur, 7 déc. 2026 : « on clique sur le bouton d'un lieu (n'importe lequel) -> destination
## enregistrée devient CE lieu (on ne voyage pas encore) ; on clique sur "voyager" l'équipe se déplace depuis sa
## position actuelle vers la destination enregistrée par le dernier clic […]. C'est plus instinctif et ça fait un
## bouton de moins ». Il avait raison : le bouton « Changer de destination » est retiré, et c'est LE CLIC qui le
## remplace.
##
## ⚠️⚠️ ET IL N'Y A PLUS QU'UNE CHOSE À TENIR : la route, sur l'équipe. Avant, la carte gardait une « destination
## affichée » (le lieu sélectionné) à côté de la route mémorisée — deux états pour la même idée, et c'est de là
## que venaient la route de zéro pixel, le raccourci, et l'impossibilité de viser une PORTE (le bouton ne
## travaillait que sur un lieu choisi). Ici, le clic réécrit la route AUSSITÔT (`Voyage.viser_un_lieu` /
## `viser_une_porte`) : le panneau et le journal ne peuvent donc pas annoncer autre chose que ce qui est
## mémorisé.
##
## ⭐ ET UN CLIC DE TROP NE COÛTE RIEN : tant qu'aucune étape n'est faite, viser deux fois de suite repart du
## MÊME point (voir `Voyage._viser`). On peut donc cliquer, se raviser, cliquer ailleurs — et ne payer qu'en
## appuyant sur « Voyager ».
##
## ⚠️ Hors trajet, il n'y a rien à réécrire : le clic ne fait que CHOISIR, et c'est « Voyager » qui fait partir.
## ⚠️ Et un clic qui ne change rien (l'endroit où l'on se tient déjà) n'est pas une erreur à raconter : il
## n'écrit rien du tout.
func _reviser_la_route_si_l_on_marche(lieu: FicheSite, porte: LiaisonRegion) -> void:
	var equipe := GameState.equipe_active
	if equipe == null or not equipe.est_en_chemin():
		return
	var ancre := _ancre_de_l_equipe(equipe)
	var vise := false
	if lieu != null:
		vise = Voyage.viser_un_lieu(equipe, ancre, lieu, region)
	elif porte != null:
		vise = Voyage.viser_une_porte(equipe, ancre, porte, region)
	if not vise:
		return
	# ⭐⭐⭐ LE BUT PRÉCÉDENT S'EFFACE : un lieu ET une porte ne vont jamais ensemble (c'est le MOTEUR qui l'a
	# décidé, voir Voyage._viser) — les laisser tous les deux levés ici aurait fait dire au panneau « En route
	# vers la porte … » alors que la nouvelle route mène ailleurs. C'est par là que le raccourci de l'auteur est
	# passé (« je me suis retrouvé directement sur la porte du nord »).
	_voyage_destination = lieu
	_voyage_porte = porte
	_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
	# ⭐ LA LIGNE VA AU JOURNAL, MAIS LE JOURNAL S'AFFICHERA À L'ÉTAPE SUIVANTE (voir continuer_la_route) : un
	# clic ne doit pas réécrire le panneau de récit, sinon trois clics d'affilée le rempliraient de trois
	# « nouvelle destination » dont aucune n'a été suivie d'un pas.
	_voyage_lignes.append("Nouvelle destination : %s — %s de marche." % [
		_nom_de_la_destination(), Voyage.get_texte_duree(_voyage_heures_restantes)
	])


## ⭐⭐ `surprise_possible` VIENT DE L'ÉVÉNEMENT qui a déclenché la rencontre (voir EvenementVoyage) : à
## `false`, ce combat-là ne surprend personne, quel que soit le tirage.
func _lancer_combat(table: TableDonjon, surprise_possible: bool = true) -> void:
	var rencontre := table.tirer_rencontre()
	if rencontre.is_empty():
		# ⚠️ Un combat qui n'a pas lieu n'a pas eu lieu : l'état qui l'accompagnait est abandonné avec
		# lui, sinon le groupe garderait une blessure pour une bagarre qui n'a jamais commencé.
		# ⚠️ ET LE LIEU N'EST PAS CONSOMMÉ NON PLUS : sans adversaire, rien n'a été vécu.
		_statut_du_combat = ""
		GameState.sauvegarder_partie()
		return
	# ⚠️ RIEN N'EST CONSOMMÉ ICI : un lieu qui proposait ce combat attend son RÉSULTAT — c'est au retour sur
	# la carte, si l'on a GAGNÉ, qu'il sera consommé et son butin versé (voir _livrer_le_butin_attendu).
	# ⭐⭐⭐ L'ÉTAT D'UNE EMBUSCADE SE POSE ICI, À L'ENTRÉE EN COMBAT — demande de l'auteur : « mes
	# personnages se retrouvent tous avec des dégâts continus appliqués avant même le début du combat ».
	# Il est posé à l'instant où la bagarre part, et à personne d'autre : sur la route, le groupe reste
	# intact, et sa fiche comme le tableau des membres ne montrent aucun état.
	if not _statut_du_combat.is_empty() and GameState.equipe_active != null:
		for membre in GameState.equipe_active.membres:
			if membre != null and membre.est_vivant():
				# ⭐ L'ÉTAT DE L'EMBUSCADE EST SUBI, donc il se résiste : `true` en dernier argument
				# (voir FicheEntite.appliquer_statut) — une amulette qui protège des états vaut aussi
				# contre une embuscade, comme contre un sort lancé en combat.
				membre.appliquer_statut(_statut_du_combat, -1, "", null, false, 0, true)
		_statut_du_combat = ""
	# ⭐⭐ LES FONDS DE COMBAT DE LA RÉGION (FicheRegion.backgrounds_combat), comme un étage de donjon a les
	# siens : c'est ce que l'auteur demandait (« il a utilisé le même mécanisme qu'en donjon, il faudra
	# voir pour définir des backgrounds sur la worldmap »). ⚠️ La capture de l'écran ne sert plus que de
	# REPLI : sur une embuscade en pleine carte, elle ne donnait aucun fond.
	GameState.fonds_combat_niveau = []
	if region != null and not region.backgrounds_combat.is_empty():
		GameState.fonds_combat_niveau.assign(region.backgrounds_combat)
	else:
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image != null:
			GameState.fond_combat_texture = ImageTexture.create_from_image(image)
	GameState.sauvegarder_partie()
	GameState.lancer_combat(rencontre, GameConstants.WORLDMAP, table, surprise_possible, true)


## ⭐⭐ LE VOYAGE SE FAIT PAR ÉTAPES, et c'est une demande de l'auteur : « remanier les tirages
## d'évènements sur les trajets : 1 tous les X heures, message à chaque fois, puis on arrive à
## destination (rien ne se passe est aussi une possibilité et ainsi on a le choix d'ouvrir le menu au
## fur et à mesure et de choisir de camper sans avoir terminé tout le trajet d'une traite) ».
##
## Chaque étape fait avancer l'horloge ET la fatigue de ses propres heures, puis tire ses événements À
## CETTE HEURE-LÀ : c'est ce qui fait que le combat a lieu EN CHEMIN et non à l'arrivée — l'autre
## moitié du défaut signalé, « mes personnages commencent le combat avec déjà beaucoup de fatigue ».
## Entre deux étapes, on peut camper : le bouton est déjà là, et le voyage reprend où il en était.
##
## ⚠️ DEUX PORTES, UN SEUL CHEMIN : `voyager_vers` fait le trajet d'une traite (contrat inchangé, c'est
## ce que les tests vérifient) ; `commencer_le_voyage` / `continuer_la_route` le font étape par étape
## pour l'écran. Les deux passent par `_faire_une_etape`.
func voyager_vers(destination: FicheSite) -> Dictionary:
	var depart := GameState.site_actuel
	if depart == null or destination == null or depart == destination:
		return {}
	if not DefinitionsSites.peut_aller(depart, destination):
		return {}
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return {}

	var lignes: Array[String] = []
	var or_gagne := 0
	var combat: TableDonjon = null
	# ⭐ L'EMBUSCADE DU COMBAT QUI VA PARTIR, lue sur l'étape qui l'a déclenché (voir _faire_une_etape).
	var surprise_possible := true
	_commencer_le_voyage(destination)
	while combat == null:
		var etape := _faire_une_etape()
		lignes.append_array(etape["logs"])
		or_gagne += int(etape["or"])
		combat = etape["combat"]
		surprise_possible = bool(etape.get("surprise_possible", true))
		if etape["arrive"] or combat != null:
			break

	if combat == null:
		_arriver_a_destination(lignes)
	_afficher_journal(lignes)
	if combat != null:
		_lancer_combat(combat, surprise_possible)
		return {"logs": lignes, "or": or_gagne, "combat": combat}
	_fin_du_voyage()
	GameState.sauvegarder_partie()
	site_selectionne = null
	_rafraichir()
	return {"logs": lignes, "or": or_gagne, "combat": null}


## ⭐⭐ ON REPREND UNE ROUTE INTERROMPUE : l'équipe que l'on joue porte le chemin (PartyData), l'écran ne
## fait que le relire. Trois cas mènent ici, et c'est le même : un combat de route qui s'est déclenché, une
## nuit de camp au bord du chemin, ou une partie fermée entre deux étapes.
##
## ⚠️ Une destination qui n'existe plus (une région modifié entre deux parties) ne laisse pas l'équipe en
## chemin pour toujours : on efface le trajet et on le dit.
func _reprendre_le_trajet_en_cours() -> void:
	var equipe := GameState.equipe_active
	if equipe == null or not equipe.est_en_chemin():
		return
	# ⭐⭐ UN TRAJET VERS UNE PORTE SE REPREND COMME UN AUTRE : la porte est citée par son identifiant sur
	# l'équipe (`voyage_porte_id`), donc on la retrouve telle quelle — et si la fiche a changé entre deux
	# parties, on lâche le trajet au lieu de laisser une équipe en chemin pour toujours.
	if not equipe.voyage_porte_id.is_empty():
		var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
		if porte == null:
			Voyage.terminer(equipe)
			return
		_voyage_porte = porte
		_voyage_destination = null
		_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
		_voyage_lignes = ["En route vers la porte « %s » — %s de marche restante." % [
			porte.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		return
	var destination := DefinitionsSites.get_site(equipe.voyage_arrivee)
	if destination == null:
		Voyage.terminer(equipe)
		return
	_voyage_destination = destination
	_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
	_voyage_lignes = ["En route vers %s — %s de marche restante." % [
		destination.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
	]]


## ⭐ LA PREMIÈRE ÉTAPE, depuis le bouton « Voyager » : on note où l'on va et le temps qu'il reste.
func commencer_le_voyage(destination: FicheSite) -> void:
	if destination == null or GameState.equipe_active == null:
		return
	var depart := GameState.site_actuel
	# ⭐⭐⭐ DEPUIS UNE PORTE, ON REJOINT N'IMPORTE QUEL LIEU DE LA RÉGION : le graphe des routes relie des
	# LIEUX entre eux, et une porte n'en est pas un (voir LiaisonRegion). Le trajet part donc du POINT où
	# l'équipe se tient, et sa distance se mesure depuis ce point — pas depuis un lieu qu'elle a quitté.
	var porte := GameState.get_porte_equipe(GameState.equipe_active)
	if porte != null and depart == null:
		var blocage_porte := _blocage_de_charge()
		if not blocage_porte.is_empty():
			_afficher_journal([blocage_porte])
			return
		_voyage_destination = destination
		_voyage_porte = null
		_voyage_heures_restantes = (
			region.get_heures(porte.depart.distance_to(destination.position_carte)) if region != null else 0.0
		)
		Voyage.commencer_depuis_un_point(GameState.equipe_active, porte.depart, destination)
		_voyage_lignes = ["Départ depuis la porte « %s » vers %s — %s de marche." % [
			porte.nom, destination.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		site_selectionne = null
		continuer_la_route()
		return
	if depart == null or depart == destination:
		return
	if not DefinitionsSites.peut_aller(depart, destination):
		return
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return
	_commencer_le_voyage(destination)
	continuer_la_route()


## ⭐⭐⭐ MARCHER JUSQU'À UNE PORTE — demande de l'auteur : « un bouton voyager -> le pion se déplace jusqu'à
## la transition ». C'est le MÊME voyage que vers un lieu (mêmes étapes, même fatigue, mêmes événements de
## route) : seul le BOUT change de nature, et il se lit sur l'équipe (`voyage_porte_id`), jamais sur l'écran —
## c'est ce qui permet de reprendre la route après un combat, un camp, ou une partie fermée.
func commencer_le_voyage_vers_la_porte(liaison: LiaisonRegion) -> void:
	if liaison == null or GameState.equipe_active == null:
		return
	# ⚠️⚠️ ON NE MARCHE PAS VERS LA PORTE SUR LAQUELLE ON SE TIENT DÉJÀ — c'est le RACCOURCI que l'auteur a
	# trouvé en jouant : « j'ai commencé une étape de voyage vers porte du nord puis en cliquant sur Cendregarde
	# et de nouveau vers la porte du nord j'ai court-circuité tout le chemin ». La marche partait de l'ancre de
	# l'équipe — qui est LA PORTE elle-même quand on s'y tient — donc sa distance valait ZÉRO, la route
	# s'achevait dans la foulée, et l'équipe se retrouvait « arrivée » sur place, sans avoir marché.
	# ⭐ Ici, le geste n'est pas de marcher : c'est de FRANCHIR, et cela se demande.
	if not GameState.equipe_active.porte_id.is_empty() and liaison.id == GameState.equipe_active.porte_id:
		_demander_le_passage()
		return
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return
	# On part de LÀ OÙ L'ON EST : le lieu où l'on se tient, ou la porte sur laquelle on est déjà posé.
	var depuis := _ancre_de_l_equipe(GameState.equipe_active)
	# ⚠️⚠️ ET LE MOTEUR REFUSE UNE ROUTE DE ZÉRO PIXEL (voir Voyage.commencer_vers_porte) : si l'on est déjà
	# sur la porte, c'est qu'il n'y a rien à marcher — le geste juste est de la FRANCHIR, et cela se demande.
	# ⭐ L'écran ne modifie RIEN avant de savoir que le trajet a commencé : sinon il garderait un drapeau pour
	# une route qui n'existe pas (le défaut que ce projet a déjà payé deux fois aujourd'hui).
	if not Voyage.commencer_vers_porte(GameState.equipe_active, depuis, liaison):
		_demander_le_passage()
		return
	_voyage_porte = liaison
	_voyage_destination = null
	_voyage_heures_restantes = region.get_heures(depuis.distance_to(liaison.depart)) if region != null else 0.0
	_voyage_lignes = ["Départ vers la porte « %s » — %s de marche." % [
		liaison.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
	]]
	porte_selectionnee = null
	continuer_la_route()


## ⭐ CONTINUER LA ROUTE : une étape de plus (c'est ce que fait le bouton « Voyager » pendant un
## voyage). « Camper » reste à côté : c'est ainsi qu'on s'arrête au milieu du trajet, et qu'on repart
## après — le voyage attend là où il en est.
func continuer_la_route() -> void:
	# ⚠️ UN TRAJET VERS UNE PORTE N'A PAS DE `_voyage_destination` (c'est un FicheSite, et une porte n'en est
	# pas un) : s'arrêter à lui seul ferait qu'on ne marcherait jamais vers une porte.
	if _voyage_destination == null and _voyage_porte == null:
		return
	var etape := _faire_une_etape()
	var lignes: Array[String] = _voyage_lignes.duplicate()
	lignes.append_array(etape["logs"])
	if etape["arrive"]:
		# ⭐⭐ DEUX ARRIVÉES, DEUX RÈGLES : sur un LIEU, l'équipe s'y pose (le moteur le fait) ; sur une
		# PORTE, elle se tient dessus et l'on demande si l'on franchit. Le voyage, lui, est le même.
		if not _arriver_a_la_porte(lignes):
			_arriver_a_destination(lignes)
	_afficher_journal(lignes)
	_voyage_lignes = lignes

	if etape["combat"] != null:
		# ⭐⭐⭐ UN COMBAT EN CHEMIN : on s'arrête là, il ATTEND qu'on ait lu le journal — et L'ÉQUIPE EST
		# TOUJOURS EN ROUTE. L'écran jetait le trajet ici parce qu'il croyait le voyage fini, d'où
		# « Entrer dans Cendregarde » et « Camper » offerts EN PLEINE EMBUSCADE (auteur). Seule l'ARRIVÉE
		# efface une route (voir Voyage.terminer et _arriver_a_destination) : on ne l'oublie donc que si
		# l'on est vraiment arrivé.
		if etape["arrive"]:
			# ⚠️ ON ARRIVE QUAND MÊME : si le trajet menait à une PORTE, l'équipe s'y tient — le combat est
			# proposé par-dessus, et le journal raconte les deux. Sinon, c'est la fin du trajet ordinaire.
			if not _arriver_a_la_porte(lignes):
				_fin_du_voyage()
			else:
				_afficher_journal(lignes)
		_proposer_le_combat(etape["combat"], bool(etape.get("surprise_possible", true)))
		return
	if etape["arrive"]:
		_fin_du_voyage()
		GameState.sauvegarder_partie()
	site_selectionne = null
	_rafraichir()


func _commencer_le_voyage(destination: FicheSite) -> void:
	_voyage_destination = destination
	_voyage_heures_restantes = Voyage.duree_heures(GameState.site_actuel, destination, region)
	# ⭐⭐ LE TRAJET S'INSCRIT SUR L'ÉQUIPE (PartyData), pas sur l'écran : c'est ce qui permet de le
	# reprendre après un combat de route, une nuit de camp, ou une partie fermée (voir
	# _reprendre_le_trajet_en_cours). La DISTANCE, en pixels de carte, est la source ; le temps s'en
	# déduit (Voyage.get_heures_restantes).
	Voyage.commencer(GameState.equipe_active, GameState.site_actuel, destination)
	_voyage_lignes = ["Départ vers %s à %s — %s de marche." % [
		destination.nom, GameState.temps.get_heure_texte(), Voyage.get_texte_duree(_voyage_heures_restantes)
	]]


func _fin_du_voyage() -> void:
	_voyage_destination = null
	# ⚠️⚠️ LE TRAJET VERS UNE PORTE COMPTE AUSSI, et c'est LUI qu'on oubliait d'effacer : le drapeau restait
	# levé après l'arrivée, si bien que l'écran croyait encore une route en cours — le panneau restait sur
	# « En route vers la porte… », le bouton sur « Continuer la route », et cliquer un lieu ne changeait plus
	# rien. Défaut signalé par l'auteur : « si je refuse de voyager, je ne peux plus choisir de destination ni
	# même recliquer sur la route du col pour finalement y voyager ».
	_voyage_porte = null
	_voyage_heures_restantes = 0.0
	_voyage_lignes = []
	# Et l'état d'une embuscade ne survit pas au trajet qu'il accompagnait.
	_statut_du_combat = ""


## ⭐⭐ QUI RAMASSE UN OBJET TROUVÉ EN CHEMIN.
## ⚠️⚠️ LA RÈGLE VIT DANS LE MOTEUR (`GameState.distribuer_objet_trouve`), PAS ICI : la traversée d'une porte
## fait trouver des objets elle aussi, et deux copies finiraient par diverger — c'est exactement ce qui a
## produit le défaut de reprise de partie. L'écran ne fait plus qu'écrire la ligne que le moteur lui rend.
func _ranger_un_objet_trouve(objet: FicheItem, membres: Array[FicheEntite], logs: Array[String]) -> void:
	var ligne := GameState.distribuer_objet_trouve(objet, membres)
	if not ligne.is_empty():
		logs.append(ligne)


## ⭐⭐ UNE ÉTAPE : le temps passe, la fatigue monte, les événements sont jugés À CETTE HEURE-LÀ, et
## l'or et les objets sont rangés ici (c'est l'écran qui sait où : la bourse de la guilde).
## Rend `{ "logs", "or", "combat", "arrive" }`.
func _faire_une_etape() -> Dictionary:
	var logs: Array[String] = []
	var resultat := {"logs": logs, "or": 0, "combat": null, "arrive": false, "surprise_possible": true}
	# ⚠️ UN TRAJET VERS UNE PORTE n'a pas de `_voyage_destination` : c'est `_voyage_porte` qui le porte (et
	# après une reprise, l'équipe — voir _reprendre_le_trajet_en_cours). Sans les deux, on croirait le voyage
	# terminé avant d'avoir fait un pas, et l'on ne marcherait jamais vers une porte.
	if (_voyage_destination == null and _voyage_porte == null) or _voyage_heures_restantes <= 0.0:
		resultat["arrive"] = true
		return resultat

	var heures := minf(GameConstants.HEURES_PAR_ETAPE, _voyage_heures_restantes)
	# ⭐⭐ L'ÉTAPE S'INSCRIT SUR L'ÉQUIPE, EN PIXELS DE CARTE : le temps restant s'en déduit (la distance
	# est la source, voir PartyData). C'est ce qui rend une route reprenable.
	# ⚠️ Sans équipe active, il n'y a personne à qui inscrire une distance (un trajet d'écran seul) : on
	# retombe alors sur le décompte d'heures, qui suffit à finir le trajet.
	if GameState.equipe_active != null:
		_voyage_heures_restantes = Voyage.avancer(GameState.equipe_active, heures, region)
	else:
		_voyage_heures_restantes = maxf(0.0, _voyage_heures_restantes - heures)
	logs.append("— %s de marche%s." % [
		Voyage.get_texte_duree(heures),
		"" if _voyage_heures_restantes <= 0.0 else " (encore %s)" % Voyage.get_texte_duree(_voyage_heures_restantes)
	])

	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres = GameState.equipe_active.membres

	# Le voyage fait avancer l'horloge — et la nuit tombe peut-être en route. Marcher fatigue
	# aussi : le rythme de la route est une donnée (Fatigue.PAR_HEURE_ROUTE).
	var heures_de_nuit := Voyage.get_heures_de_nuit(heures, GameState.temps)
	var fatigue_avant := GameState.get_nom_fatigue_equipe()
	var aubes := GameState.avancer_le_temps(heures, Fatigue.PAR_HEURE_ROUTE)
	if heures_de_nuit > 0.0:
		logs.append("Vous marchez %s dans la nuit." % Voyage.get_texte_duree(heures_de_nuit))
	if aubes > 0:
		logs.append("L'aube se lève en chemin : les capacités du jour reviennent.")
	if GameState.get_nom_fatigue_equipe() != fatigue_avant:
		var palier := GameState.get_palier_fatigue_equipe()
		logs.append("Fatigue — %s : %s" % [palier.nom, palier.description])

	# ⭐ LES ÉVÉNEMENTS DE CETTE ÉTAPE, jugés à l'heure qu'il est SUR LA ROUTE : c'est ici que le
	# « combat en chemin » prend son sens, et que la nuit compte pour de bon.
	var table_rencontree: TableDonjon = null
	var or_gagne := 0
	# ⭐⭐ LES ÉVÉNEMENTS PROGRAMMÉS DE CETTE ÉTAPE. S'il n'en vient AUCUN, la route est calme — et c'est à ce
	# moment-là, et seulement là, que la table des événements automatiques s'en mêle (voir « LA ROUTE CALME »).
	var evenements_vecus := Voyage.tirer_evenements(heures, region, GameState.temps)
	for evenement in evenements_vecus:
		var compte_rendu := Voyage.appliquer_evenement(evenement, membres)
		for ligne in compte_rendu["logs"]:
			logs.append(ligne)
		or_gagne += _appliquer_un_retour(compte_rendu, membres, logs)
		# ⭐⭐⭐ LA PERTE D'UN OBJET N'EST PLUS FAITE ICI (demande de l'auteur : « il faut que ce soit un objet
		# du groupe […] et pas la bourse de l'équipe qui elle représente le stockage en ville »). C'est le
		# MOTEUR qui choisit la victime — un membre du groupe qui subit l'événement, un objet de son sac,
		# non équipé et qu'on peut lâcher — qui le retire, et qui écrit « Guerrier1 perd : X. » dans les
		# logs (voir Voyage.appliquer_evenement et Voyage.tirer_objet_a_perdre). L'écran n'a plus rien à
		# retirer, et surtout plus de bourse de guilde à fouiller.
		# ⚠️ Une embuscade a besoin de quelqu'un à attaquer : sans équipe active, on passe
		if compte_rendu["rencontre"] != null and table_rencontree == null and not membres.is_empty():
			table_rencontree = compte_rendu["rencontre"]
			# ⭐⭐ ET L'EMBUSCADE QUE L'ÉVÉNEMENT AUTORISE (ou pas) PART AVEC LA TABLE : c'est le seul
			# moment où on la connaît, le combat ne verra que la table (voir _lancer_combat).
			resultat["surprise_possible"] = bool(compte_rendu.get("surprise_possible", true))
			# ⭐⭐⭐ LA BLESSURE DE L'EMBUSCADE ATTEND LE COMBAT (voir Voyage.appliquer_evenement) : le
			# groupe ne porte donc AUCUN état sur la route — c'est _lancer_combat qui le posera.
			_statut_du_combat = str(compte_rendu.get("statut_du_combat", ""))

	if evenements_vecus.is_empty():
		# ⭐⭐⭐ LA ROUTE CALME (demande de l'auteur) : il ne s'est RIEN passé sur cette étape, alors la table
		# des événements automatiques s'en mêle — une cueillette, une chasse, une récolte… Un SEUL jet pour
		# l'étape, le meilleur du groupe s'y colle, et un ÉCHEC NE DIT RIEN : la ligne « La route est calme. »
		# plus bas est alors tout ce que le joueur lit (voir Voyage.tirer_evenement_de_route_calme).
		var calme := Voyage.tirer_evenement_de_route_calme(membres, GameState.get_regles())
		for ligne in calme["logs"]:
			logs.append(ligne)
		or_gagne += _appliquer_un_retour(calme, membres, logs)

	if or_gagne != 0:
		GameState.gold = maxi(0, GameState.gold + or_gagne)
		logs.append("Bourse : %d po." % GameState.gold)
	if table_rencontree == null:
		# ⭐ « Rien ne se passe » est une réponse en soi : l'auteur veut pouvoir lire chaque étape.
		logs.append("La route est calme.")
	else:
		logs.append("⚠️ Ils vous ont vus : le combat s'engage.")

	resultat["logs"] = logs
	resultat["or"] = or_gagne
	resultat["combat"] = table_rencontree
	resultat["arrive"] = _voyage_heures_restantes <= 0.0
	return resultat


## ⭐⭐⭐ L'ARRIVÉE SUR UNE PORTE : l'équipe se tient désormais SUR elle (voir PartyData.porte_id), elle n'est
## plus à aucun lieu — et l'on demande si l'on franchit.
##
## C'est le pendant de `_arriver_a_destination` pour un trajet vers un LIEU ; la seule différence entre les
## deux est ce que devient l'équipe, pas la route qu'elle a faite.
##
## Rend FAUX quand ce trajet ne menait pas à une porte : c'est à l'appelant de faire alors l'arrivée ordinaire.
func _arriver_a_la_porte(lignes: Array[String]) -> bool:
	var equipe := GameState.equipe_active
	if equipe == null or equipe.voyage_porte_id.is_empty():
		return false
	var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
	# ⭐ ON SE POSE SUR LA PORTE, ET PLUS À AUCUN LIEU : `site_actuel` reste vide, donc « Entrer » n'a rien à
	# proposer et aucun service ne s'ouvre — on est sur la route, devant une porte, et c'est de là qu'on repart.
	equipe.porte_id = equipe.voyage_porte_id
	Voyage.terminer(equipe)
	# ⭐⭐⭐ SE TENIR SUR UNE PORTE, C'EST ÊTRE SUR LA CARTE (voir PartyData.sur_la_carte) : la position de l'équipe
	# n'est plus un lieu mais un point de la région, et une sauvegarde faite ici doit ramener sur la CARTE.
	equipe.sur_la_carte = true
	GameState.site_actuel = null
	_fin_du_voyage()
	if porte != null:
		lignes.append("Vous voici à la porte « %s » — %s." % [porte.nom, GameState.temps.get_texte()])
		_demander_le_passage()
	return true


## L'ARRIVÉE : l'équipe ET l'écran sont au lieu voulu, et on le dit.
func _arriver_a_destination(logs: Array[String]) -> void:
	var destination := _voyage_destination
	if destination == null:
		return
	GameState.site_actuel = destination
	GameState.definir_site_equipe(GameState.equipe_active, destination)
	# ⭐ ARRIVER À UN LIEU, C'EST NE PLUS ÊTRE SUR UNE PORTE : on relève l'ancre de l'équipe (voir
	# PartyData.porte_id), sinon elle continuerait d'être dessinée sur la porte qu'elle a quittée.
	if GameState.equipe_active != null:
		GameState.equipe_active.porte_id = ""
		# ⭐⭐⭐ ET L'ON EST SUR LA CARTE, DEVANT CE LIEU — pas dedans (voir PartyData.sur_la_carte) : c'est ce
		# qu'une sauvegarde faite ici doit dire, sinon le jeu renvoie l'équipe au hub d'une ville où elle n'est
		# jamais entrée (« l'équipe est dissoute », auteur).
		GameState.equipe_active.sur_la_carte = true
	# ⭐ L'ARRIVÉE EFFACE LE TRAJET : l'équipe n'est plus en chemin (c'est la seule chose qui l'efface —
	# un combat, un camp ou une halte le laissent en place, exprès).
	Voyage.terminer(GameState.equipe_active)
	logs.append("Vous arrivez à %s — %s." % [destination.nom, GameState.temps.get_texte()])
	# ⭐⭐ ET SI UNE AUTRE ÉQUIPE EST ICI, ON LE DIT (demande de l'auteur : « si une équipe est présente
	# aux coordonnées où on se trouve on l'indique dans le log comme ça le joueur est informé, il n'a pas
	# besoin de tâtonner s'il a oublié l'endroit exact »). Sur la carte, l'endroit c'est le LIEU — et
	# c'est la même règle que la taverne et le donjon (GameState.equipes_au_meme_endroit).
	for autre in GameState.get_equipes_au_meme_endroit(GameState.equipe_active):
		logs.append("⭐ %s est ici aussi (%d membre·s) : la Gestion de l'équipe peut les réunir." % [
			autre.nom_equipe, autre.membres.size()
		])


## Le blocage par la charge, en clair — ou "" si l'on peut partir. Une seule question, posée deux fois
## (départ d'une traite, départ par étapes) : elle vit donc ici.
func _blocage_de_charge() -> String:
	if GameState.equipe_active == null:
		return ""
	Charge.rafraichir_equipe(GameState.equipe_active.membres)
	for membre in GameState.equipe_active.membres:
		if membre != null and not Charge.peut_se_deplacer(membre):
			return Charge.get_message_blocage(membre)
	return ""


## ==============================================================================
## RACCOURCIS CLAVIER
## ==============================================================================

## Dans l'esprit du donjon (C pour le camp) : les chiffres choisissent une destination,
## V voyage, Échap revient en ville.
func _unhandled_input(evenement: InputEvent) -> void:
	# ⭐⭐ UN COMBAT EN ATTENTE NE LAISSE RIEN PASSER : ni les chiffres, ni V, ni C, ni Échap — le journal
	# doit être lu et le combat lancé (« Combattre »). C'est le pendant clavier de _rafraichir.
	if _combat_en_attente != null:
		return
	# Le camp est modal : tant qu'il est ouvert, il a la main (comme dans le donjon) — et c'est lui qui porte
	# désormais le geste d'équipe (voir `_installer_le_journal` et MenuCamp._on_gerer), donc un seul écran à
	# connaître pour les deux.
	if menu_camp != null and menu_camp.visible:
		return
	if not evenement is InputEventKey or not evenement.is_pressed() or evenement.is_echo():
		return
	var touche := (evenement as InputEventKey).keycode
	var numero := _numero_de_touche(touche)
	if touche != KEY_V and touche != KEY_ESCAPE and touche != KEY_C and numero <= 0:
		return

	# On consomme la touche AVANT d'agir : quitter la carte libère la scène, et le viewport
	# n'existe alors plus pour l'annoncer.
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()

	if touche == KEY_C:
		_on_bouton_camper_presse()
	elif touche == KEY_V:
		# ⚠️ LA TOUCHE SUIT LE BOUTON, et non `voyager_vers` : le raccourci fait donc UNE ÉTAPE, et le
		# combat de route est PROPOSÉ comme avec la souris (au lieu d'être lancé dans la foulée).
		# `voyager_vers` garde son contrat — le trajet d'une traite — pour les appels directs et les tests.
		# ⭐⭐ ELLE SUIT LE BOUTON D'ACTION, donc elle ENTRE aussi quand on se tient sur le lieu visé : une seule
		# touche pour un seul bouton (voir _on_bouton_action_presse).
		_on_bouton_action_presse()
	elif touche == KEY_ESCAPE:
		_on_bouton_retour_presse()
	else:
		selectionner_par_numero(numero)


## 1 = le premier lieu de la liste (le même ordre que les marqueurs)
func _numero_de_touche(touche: Key) -> int:
	if touche < KEY_1 or touche > KEY_9:
		return 0
	return touche - KEY_1 + 1


func selectionner_par_numero(numero: int) -> void:
	# ⚠️⚠️ LES MÊMES LIEUX QUE LES MARQUEURS, DANS LE MÊME ORDRE : la liste vient de la RÉGION (voir
	# _creer_marqueurs). Elle lisait le CATALOGUE GLOBAL, si bien que la touche « 1 » annonçait Le Haut-Col
	# sur la carte du nord et sélectionnait Cendregarde (défaut relevé le 7 déc. 2026 en lisant ce fichier).
	var lieux: Array[FicheSite] = region.get_sites() if region != null else [] as Array[FicheSite]
	if numero < 1 or numero > lieux.size():
		return
	_on_marqueur_presse(lieux[numero - 1])


## ==============================================================================
## ENTRER DANS UN DONJON ET QUITTER LA CARTE
## ==============================================================================

## ⭐⭐ LE LIEU DEVANT LEQUEL ON PEUT ENTRER : celui où l'équipe se trouve, dès qu'il a une FicheSite
## et qu'une équipe est jouée. C'est la MÊME question pour une ville, un donjon et un point d'intérêt —
## l'auteur l'a demandé : « le bouton doit permettre d'entrer dans n'importe quel lieu si une
## FicheSite existe ».
func lieu_entrable() -> FicheSite:
	if GameState.equipe_active == null:
		return null
	return GameState.site_actuel


func peut_entrer_dans_le_lieu() -> bool:
	return lieu_entrable() != null


## Peut-on descendre ? Il faut être devant un lieu de type donjon, avec une équipe jouée. C'est la
## question que pose le DONJON seul (une ville s'ouvre, elle, par `entrer_dans_le_lieu`) — gardée à
## part parce que c'est elle qui dit si l'étage a un sens.
func peut_entrer_dans_le_donjon() -> bool:
	var ici := GameState.site_actuel
	return ici != null and ici.est_un_donjon() and GameState.equipe_active != null


## ⭐⭐ ENTRER DANS LE LIEU OÙ L'ON EST, et rendre l'écran qui le montre : le hub pour une ville (et
## l'équipe y rentre à l'auberge — c'est ainsi qu'elle cesse d'être « en exploration »), le donjon
## pour un donjon, la carte pour le reste. Tout l'état est posé par `GameState.teleporter_equipe`,
## le même chemin que le départ en exploration et le téléport du menu de debug.
## Rend une chaîne vide quand il n'y a rien à faire entrer : l'appelant ne change alors pas de scène.
func entrer_dans_le_lieu() -> String:
	var ici := lieu_entrable()
	if ici == null:
		return ""
	return GameState.teleporter_equipe(GameState.equipe_active, ici)


## On entre dans le donjon : l'équipe est marquée « dedans », ce qui la fera reprendre ici
## même si on la gare en sortant. L'appelant change de scène.
func entrer_dans_le_donjon() -> bool:
	if not peut_entrer_dans_le_donjon():
		return false
	GameState.equipe_active.dans_donjon = true
	GameState.sauvegarder_partie()
	return true


func _on_bouton_entrer_presse() -> void:
	# ⭐⭐⭐ UN POINT D'INTÉRÊT S'UTILISE SUR PLACE (voir _utiliser_le_point_d_interet) : son action n'est pas
	# une entrée, et elle ne change pas d'écran. On le traite AVANT tout le reste — sans quoi il tomberait
	# dans la branche « entrer », qui ne mène nulle part pour un lieu sans écran.
	var ici := lieu_entrable()
	if ici != null and ici.est_un_point_d_interet() and ici.ecran.strip_edges().is_empty():
		_utiliser_le_point_d_interet(ici)
		return
	# ⭐⭐⭐ PLUSIEURS ENTRÉES CONNUES ? C'est une QUESTION, pas une entrée en force (voir _demander_l_entree).
	if _demander_l_entree():
		return
	var scene := entrer_dans_le_lieu()
	if not scene.is_empty():
		get_tree().change_scene_to_file(scene)


## ⭐⭐⭐ UTILISER UN POINT D'INTÉRÊT DEPUIS LA CARTE (voir FicheSite, groupe « Point d'intérêt ») : le texte
## d'abord — s'il y en a un, c'est une QUESTION et l'on peut renoncer — puis le geste, la rencontre, et
## l'heure de l'usage.
##
## ⚠️ LA RÈGLE N'EST PAS ICI : `PointInteret` dit ce qui est possible, `Usage` dit comment un geste
## s'applique, `GameState` retient quand on y est venu. Cet écran ne fait que poser la question et raconter
## ce qui arrive — la répartition de tout le projet, les règles dans Engine/, la présentation dans Scenes/.
func _utiliser_le_point_d_interet(site: FicheSite) -> void:
	if site == null or not PointInteret.est_disponible(site):
		return
	if not site.texte_action.strip_edges().is_empty():
		_demander_le_point_d_interet(site)
		return
	_agir_sur_le_point_d_interet(site)


## La question du lieu. La fenêtre est construite à la PREMIÈRE question, comme celle du passage.
func _demander_le_point_d_interet(site: FicheSite) -> void:
	if dialogue_point == null:
		dialogue_point = ConfirmationDialog.new()
		dialogue_point.name = "DialoguePointInteret"
		dialogue_point.ok_button_text = "Oui"
		dialogue_point.cancel_button_text = "Non"
		dialogue_point.confirmed.connect(_on_point_d_interet_confirme)
		add_child(dialogue_point)
	_point_en_question = site
	dialogue_point.title = site.get_titre()
	dialogue_point.dialog_text = site.texte_action.strip_edges()
	dialogue_point.popup_centered()


func _on_point_d_interet_confirme() -> void:
	if _point_en_question != null:
		_agir_sur_le_point_d_interet(_point_en_question)


## ⭐⭐⭐ AGIR SUR UN POINT D'INTÉRÊT — et la PREMIÈRE chose à décider est l'ÉPREUVE, quand il y en a une (voir
## FicheSite.a_un_test). Demande de l'auteur (10 déc. 2026) : « Répondre oui à la question testera la capacité ou
## la compétence réglée -> réussite on résoud le site comme prévu / échec -> on insère un évènement d'échec ».
##
## ⚠️⚠️ QUI TENTE EST UN CHOIX DU JOUEUR, et jamais une optimisation automatique : « laisser le choix ici plutôt
## que de tester uniquement le meilleur ! ». On ouvre donc une fenêtre de noms au lieu d'envoyer d'office le
## meilleur du groupe — et c'est sur celui qu'on a désigné que l'échec retombera.
func _agir_sur_le_point_d_interet(site: FicheSite) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null:
		return
	if site.a_un_test():
		_demander_qui_tente(site)
		return
	_resoudre_le_point_d_interet(site)


## ⭐⭐⭐ QUI TENTE L'ÉPREUVE ? Une fenêtre, un bouton par membre VIVANT de l'équipe active, et « Renoncer » pour
## ne rien tenter du tout — un lieu ne prend jamais le joueur au piège, comme la question elle-même, à laquelle
## on peut répondre non.
##
## ⚠️ LES MORTS N'Y FIGURENT PAS : un personnage tombé ne tente rien, de même qu'il ne subit rien (voir
## Voyage.get_cibles, la même règle). Personne debout = personne à proposer, et l'on renonce.
func _demander_qui_tente(site: FicheSite) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null:
		return
	if dialogue_epreuve == null:
		dialogue_epreuve = AcceptDialog.new()
		dialogue_epreuve.name = "DialogueEpreuve"
		add_child(dialogue_epreuve)
	# Les boutons sont refaits à CHAQUE question : ils portent le nom de ceux qui sont debout MAINTENANT.
	# ⚠️ `add_button` range les boutons dans un conteneur INTERNE de la fenêtre : `get_children()` ne les voit
	# pas (et `find_children` ne les trouverait pas non plus, `owned` valant vrai par défaut pour du code) —
	# d'où les deux drapeaux explicites ci-dessous, sans quoi ils s'accumuleraient à chaque visite.
	for enfant in dialogue_epreuve.find_children("*", "Button", true, false):
		if enfant != dialogue_epreuve.get_ok_button():
			enfant.queue_free()
	var proposes := 0
	for membre in equipe.membres:
		if membre == null or not membre.est_vivant():
			continue
		var bouton := dialogue_epreuve.add_button(membre.nom, false, "")
		bouton.pressed.connect(_on_membre_tente.bind(membre, site))
		proposes += 1
	if proposes == 0:
		return
	# Le bouton d'acquiescement sert de porte de sortie : il ne tente rien, il referme.
	dialogue_epreuve.ok_button_text = "Renoncer"
	dialogue_epreuve.title = site.get_titre()
	dialogue_epreuve.dialog_text = "%s\n\nQui tente l'épreuve — %s (DD %d) ?" % [
		site.texte_action.strip_edges(), site.get_nom_du_test(), site.difficulte
	]
	dialogue_epreuve.popup_centered()


func _on_membre_tente(membre: FicheEntite, site: FicheSite) -> void:
	if dialogue_epreuve != null:
		dialogue_epreuve.hide()
	_resoudre_l_epreuve(site, membre)


## ⭐⭐⭐ L'ÉPREUVE, JOUÉE PAR CELUI QU'ON A DÉSIGNÉ. La RÈGLE est dans `PointInteret.tester` — qui sait QUI
## l'échec touche, et si le lieu se referme — et l'écran ne fait que l'appliquer et la raconter.
##
## ⚠️⚠️ UN ÉCHEC ARRÊTE TOUT : le lieu n'est NI vécu NI consommé (aucun usage marqué, aucun butin, aucun combat
## de lieu) — on pourra revenir, et retenter. C'est la règle de la tombe de l'auteur : « cela ne "désactive" pas
## le site on peut retenter, seule la réussite + la résolution du combat désactive le site ». La SEULE façon
## pour un échec de fermer un lieu est le drapeau `echec_desactive_le_site` de sa fiche.
func _resoudre_l_epreuve(site: FicheSite, membre: FicheEntite) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null or membre == null:
		return
	var retour := PointInteret.tester(site, membre, GameState.get_regles())
	var logs: Array[String] = retour["logs"]
	if not bool(retour["reussi"]):
		# Ce qu'un échec coûte : l'événement de la fiche, appliqué à celui qui a tenté, et ce qu'il peut
		# entraîner — de l'or, un objet, un combat même (« proposé, jamais imposé », comme sur la route).
		var or_du_a_l_echec := _appliquer_un_retour(retour, equipe.membres, logs)
		if or_du_a_l_echec != 0:
			GameState.gold = maxi(0, GameState.gold + or_du_a_l_echec)
			logs.append("Bourse : %d po." % GameState.gold)
		if retour["rencontre"] != null:
			_proposer_le_combat(retour["rencontre"], bool(retour["surprise_possible"]))
		if not logs.is_empty():
			_afficher_journal(logs)
		_rafraichir()
		return
	if not logs.is_empty():
		_afficher_journal(logs)
	_resoudre_le_point_d_interet(site, logs)


## LE GESTE, UNE FOIS LA QUESTION RÉPONDUE — et l'épreuve passée, quand il y en avait une : on l'applique, on
## raconte ce qui arrive, et l'on propose la rencontre s'il y en a une — « proposée, jamais imposée », comme un
## combat de route.
## ⚠️ `logs_initiaux` porte ce qui s'est DÉJÀ dit (le jet de l'épreuve) : le journal du lieu le garde en tête au
## lieu de l'effacer.
##
## ⭐⭐⭐ LE LIEU EST CONSOMMÉ QUAND IL A ÉTÉ VÉCU, PAS QUAND ON LE TOUCHE (décision de l'auteur, 7 déc. 2026 :
## « je pense qu'il faut le consommer à la résolution (exemple une tombe qu'on ne fouille pas de suite par peur
## du combat puis sur laquelle on revient) »). Un lieu qui a un geste ou un gain a DONNÉ ce qu'il avait : c'est
## fait. Un lieu qui n'a QUE son combat attend que le combat parte vraiment (voir `_lancer_combat`) — on peut
## donc renoncer, repartir, et revenir plus tard.
func _resoudre_le_point_d_interet(site: FicheSite, logs_initiaux: Array[String] = [] as Array[String]) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null:
		return
	var retour := PointInteret.agir(site, equipe.membres, GameState.get_regles())
	var logs: Array[String] = logs_initiaux
	var logs_du_geste: Array[String] = retour["logs"]
	for ligne in logs_du_geste:
		logs.append(ligne)
	# ⭐⭐⭐ LE COMBAT AVANT LE BUTIN (décision de l'auteur, 7 déc. 2026). Un lieu dont la résolution est un
	# combat ne donne RIEN maintenant et n'est pas consommé : on retient seulement QUEL lieu attend — et cela
	# va dans la PARTIE, parce que le combat change de scène et que cette carte-ci sera détruite.
	if PointInteret.est_consomme_au_geste(site):
		var gain := PointInteret.donner_le_gain(site)
		var logs_du_gain: Array[String] = gain["logs"]
		for ligne in logs_du_gain:
			logs.append(ligne)
		var or_gagne := _appliquer_un_retour(gain, equipe.membres, logs)
		if or_gagne != 0:
			GameState.gold = maxi(0, GameState.gold + or_gagne)
			logs.append("Bourse : %d po." % GameState.gold)
		PointInteret.marquer_usage(site)
	else:
		GameState.butin_en_attente = site.id
		logs.append("Ce qu'il y a là ne se prendra pas sans se battre.")
	if site.rencontre != null:
		_proposer_le_combat(site.rencontre, site.surprise_possible)
	if not logs.is_empty():
		_afficher_journal(logs)
	_rafraichir()


## ⭐⭐⭐ LIVRER LE BUTIN D'UN LIEU DONT LE COMBAT EST FINI — appelée à l'ouverture de la carte, parce que
## l'on ne revient ici qu'après la fin d'un combat (voir GameState.butin_en_attente).
##
## ⚠️ GAGNÉ, ET SEULEMENT GAGNÉ : fuir ou perdre ne consomme RIEN et ne donne RIEN — le lieu reste intact,
## et l'on peut revenir le refaire. C'est toute la décision de l'auteur : « le combat avant le butin ».
## ⚠️ ET L'ÉTAT SE VIDE DANS TOUS LES CAS : un butin oublié ne doit pas resurgir au milieu d'un autre
## voyage, ni sur une autre carte.
func _livrer_le_butin_attendu() -> void:
	var id := GameState.butin_en_attente
	var gagne := GameState.dernier_combat_gagne
	GameState.butin_en_attente = ""
	GameState.dernier_combat_gagne = false
	if id.is_empty() or not gagne:
		return
	var site := DefinitionsSites.get_site(id)
	if site == null:
		return
	var membres: Array[FicheEntite] = [] as Array[FicheEntite]
	if GameState.equipe_active != null:
		membres = GameState.equipe_active.membres
	var gain := PointInteret.donner_le_gain(site)
	var logs: Array[String] = gain["logs"]
	var or_gagne := _appliquer_un_retour(gain, membres, logs)
	if or_gagne != 0:
		GameState.gold = maxi(0, GameState.gold + or_gagne)
		logs.append("Bourse : %d po." % GameState.gold)
	PointInteret.marquer_usage(site)
	# ⚠️ SAUVEGARDER ICI : la victoire a déjà écrit sa partie (voir combat.gd), mais c'est MAINTENANT que le
	# butin est dans la réserve — un plantage entre les deux le perdrait.
	GameState.sauvegarder_partie()
	if not logs.is_empty():
		_afficher_journal(logs)


## ⭐⭐⭐ APPLIQUER CE QU'UN RETOUR PROMET, ET RIEN QU'ICI : les ressources, les objets, l'or. Les ÉVÉNEMENTS
## DE ROUTE et les POINTS D'INTÉRÊT passent par cette porte unique (le vocabulaire est celui de
## `Voyage.appliquer_un_gain`), donc une cueillette de chemin et une récolte de filon ne peuvent pas diverger.
## ⚠️ Ce faisant, elle répare un oubli : la route ANNONÇAIT les ressources d'un événement (« Trousses : +1. »)
## sans jamais les donner — le compte du retour n'était pas lu.
## Rend l'or gagné, que l'appelant ajoute à la bourse à SA façon : la route en fait son total d'étape, un lieu
## le dit tout de suite.
func _appliquer_un_retour(retour: Dictionary, membres: Array[FicheEntite], logs: Array[String]) -> int:
	for cle in retour.get("ressources", {}):
		GameState.ajouter_ressource(cle, int(retour["ressources"][cle]))
	for objet in retour.get("objets", []):
		_ranger_un_objet_trouve(objet, membres, logs)
	return int(retour.get("or", 0))


## ⭐⭐⭐ LES ENTRÉES CONNUES DU LIEU DEVANT LEQUEL ON SE TIENT — « les points E débloqués » (voir
## EntreesDonjon). VIDE pour une ville, pour un point d'intérêt, et pour un donjon où l'on n'a encore rien
## foulé : dans ces cas-là le bouton « Entrer » garde son comportement d'avant.
func get_entrees_du_lieu() -> Array[Dictionary]:
	var ici := lieu_entrable()
	if ici == null or not ici.est_un_donjon():
		return [] as Array[Dictionary]
	return GameState.get_entrees_du_donjon(ici)


## ⭐⭐⭐ REDESCENDRE PAR UNE ENTRÉE CHOISIE : l'équipe est posée à CET étage et à CETTE case, et l'on repart
## dans le donjon. Tout l'état passe par `GameState.placer_equipe_dans_le_donjon` — le même chemin que le
## menu de debug et le départ en exploration — donc c'est un déplacement d'équipe, pas une règle nouvelle.
## Rend l'écran à ouvrir, ou "" si l'entrée ne mène nulle part (un étage supprimé entre deux parties).
func entrer_par_l_entree(entree: Dictionary) -> String:
	var ici := lieu_entrable()
	if ici == null or entree.is_empty():
		return ""
	var etage := EntreesDonjon.get_etage(ici, str(entree.get("etage", "")))
	if etage == null:
		return ""
	var case: Vector2i = entree.get("case", Vector2i.ZERO)
	# ⚠️ UNE ENTRÉE DONT LA CASE N'EXISTE PLUS (l'auteur a retaillé la grille depuis) NE POSE PAS L'ÉQUIPE
	# DANS LE VIDE : on tient la promesse « redescendre à cet étage », à sa case d'arrivée — `Vector2i.ZERO`
	# le dit déjà, et c'est le donjon qui la posera (voir Dungeon.charger_etage).
	if not EntreesDonjon.case_valable(etage, case):
		case = Vector2i.ZERO
	return GameState.placer_equipe_dans_le_donjon(GameState.equipe_active, ici, etage, case)


## ⭐⭐⭐ PLUSIEURS ENTRÉES CONNUES ? ON DEMANDE PAR LAQUELLE — la demande de l'auteur : « une fois qu'on en
## a débloqué plusieurs dans le donjon A le bouton "entrer dans A" propose les différentes entrées déjà
## visitées (ex 1,1: Niveau 1 - 12,18: Niveau 1 - 17,2: Niveau 4) ». Avec une seule — ou aucune — on entre
## par la porte ordinaire : poser une question dont la réponse est unique ne sert à rien.
## Rend vrai quand la question a été posée : l'appelant ne fait alors rien d'autre.
func _demander_l_entree() -> bool:
	if menu_entrees == null:
		return false
	var entrees := get_entrees_du_lieu()
	if entrees.size() < 2:
		return false
	menu_entrees.clear()
	# ⚠️ On tient le compte NOUS-MÊMES : `add_item` ne rend rien (le piège déjà rencontré dans le menu des
	# gestes), et le rang de l'article est son identifiant.
	var index := 0
	for entree in entrees:
		menu_entrees.add_item(EntreesDonjon.get_libelle(GameState.site_actuel, entree))
		menu_entrees.set_item_metadata(index, entree)
		index += 1
	menu_entrees.position = Vector2i(get_viewport().get_mouse_position())
	menu_entrees.popup()
	return true


func _installer_le_menu_des_entrees() -> void:
	menu_entrees = PopupMenu.new()
	menu_entrees.name = "MenuEntrees"
	add_child(menu_entrees)
	menu_entrees.id_pressed.connect(_sur_entree_choisie)


func _sur_entree_choisie(id: int) -> void:
	if menu_entrees == null:
		return
	var entree: Variant = menu_entrees.get_item_metadata(id)
	if not (entree is Dictionary):
		return
	var scene := entrer_par_l_entree(entree as Dictionary)
	if not scene.is_empty():
		get_tree().change_scene_to_file(scene)


## ==============================================================================
## LE CAMP, SUR LA ROUTE COMME DANS LE DONJON
## ==============================================================================

## Le MÊME menu de camp que le donjon (MenuCamp) : repos de fortune, sorts à préparer,
## fiches. Ce qui change sur la route, c'est le contexte affiché — et le fait qu'une nuit
## passée dehors fait aussi avancer l'horloge (MenuCamp appelle GameState.dormir_une_nuit).
func _on_bouton_camper_presse() -> void:
	if menu_camp == null:
		return
	var lieu := GameState.site_actuel.nom if GameState.site_actuel != null else "un lieu sans nom"
	var heure := GameState.temps.get_texte() if GameState.temps != null else ""
	menu_camp.ouvrir("Sur la route, à %s — %s." % [lieu, heure])


## ⭐⭐⭐ LE JOURNAL DES QUÊTES, POSÉ À CÔTÉ DE « CAMPER » : sur la route, ce qui vient de se passer se relit
## sur place — une embuscade, un lieu découvert, une nuit passée. Aucun besoin de rentrer au hub.
func _installer_le_journal() -> void:
	journal_quetes = JournalDesQuetes.new()
	add_child(journal_quetes)
	if bouton_camper != null:
		JournalDesQuetes.poser_le_bouton(bouton_camper, _ouvrir_le_journal)


func _ouvrir_le_journal() -> void:
	if journal_quetes == null:
		return
	# Le camp est déjà un écran plein : on ne le recouvre pas.
	if menu_camp != null and menu_camp.visible:
		return
	journal_quetes.ouvrir()


## Le camp est terminé. S'il a été troublé, on se bat là où l'on est : la table de
## rencontres vient du RÉGION (FicheRegion.get_table_de_rencontre), jamais d'un chemin en dur.
func _on_camp_termine(rencontre: bool) -> void:
	site_selectionne = null
	_rafraichir()
	if not rencontre:
		GameState.sauvegarder_partie()
		return
	menu_camp.fermer()
	var table := region.get_table_de_rencontre() if region != null else null
	if table == null:
		_afficher_journal(["Des bruits dans la nuit... puis plus rien."])
		GameState.sauvegarder_partie()
		return
	_lancer_combat(table)


func _on_fiche_demandee(perso: FicheEntite) -> void:
	if popup_fiche != null:
		popup_fiche.ouvrir(perso, false)


## Quitter la carte : l'équipe RESTE où elle est (garée, mémorisée) et l'interface revient
## au hub — c'est ce qui permet de recruter ou de gérer une AUTRE équipe. Séparé de la
## navigation pour pouvoir être vérifié sans changer de scène.
func quitter_vers_le_hub() -> void:
	GameState.parker_equipe(GameState.equipe_active)
	GameState.sauvegarder_partie()


func _on_bouton_retour_presse() -> void:
	quitter_vers_le_hub()
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)
