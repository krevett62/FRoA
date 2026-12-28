extends Control

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, -1), # 0: Nord
	Vector2i(1, 0),  # 1: Est
	Vector2i(0, 1),  # 2: Sud
	Vector2i(-1, 0)  # 3: Ouest
]
const NOMS_DIRECTIONS: Array[String] = ["Nord", "Est", "Sud", "Ouest"]

# Rayon du radar autour du joueur (4 -> grille de 9x9 cases affichées)
const RAYON_RADAR: int = 4

## L'ÉTAGE que cette scène ouvre (un `DonjonEtage`, à assigner dans l'inspecteur — ex. `etage_1.tres`).
@export var etage_par_defaut: DonjonEtage # À assigner dans l'inspecteur (ex: etage_1.tres)

@onready var label_lieu: Label = find_child("LabelLieu", true, false)
@onready var mini_carte: GridContainer = find_child("MiniCarte", true, false)
@onready var btn_sortir: Button = find_child("BtnSortir", true, false)
@onready var btn_camp: Button = find_child("BtnCamp", true, false)
@onready var menu_camp: MenuCamp = find_child("MenuCamp", true, false)
@onready var vue_couloir: VueCouloir = find_child("VueCouloir", true, false)
@onready var popup_fiche_perso: PopupFichePerso = find_child("PopupFichePerso", true, false)
@onready var label_temps: Label = find_child("LabelTemps", true, false)
## ⭐⭐⭐ LE JOURNAL DE L'EXPÉDITION (28 déc. 2026, demande de l'auteur : « faire le journal de la même façon
## que sur la vue worldmap : défilement + historique sous les boutons à droite ») : le bas de l'écran ne
## montrait que le DERNIER message, et le geste d'il y a deux pas était perdu. Il vit maintenant dans le
## panneau de droite, comme le journal de la route (voir Worldmap._afficher_journal) : un titre, une zone
## qui DÉFILE, et l'historique de tout ce qui est arrivé dans l'étage.
@onready var journal: Label = find_child("JournalDonjon", true, false)
@onready var defilement_journal: ScrollContainer = find_child("DefilementJournal", true, false)
@onready var btn_fouiller: Button = find_child("BtnFouiller", true, false)
@onready var btn_desamorcer: Button = find_child("BtnDesamorcer", true, false)
@onready var btn_crocheter: Button = find_child("BtnCrocheter", true, false)
@onready var btn_activer: Button = find_child("BtnActiver", true, false)
@onready var btn_enfoncer: Button = find_child("BtnEnfoncer", true, false)
## ⭐⭐⭐ LE PANNEAU DE LA PARTIE (voir Scenes/Commun/panneau_de_la_partie.tscn) : le MÊME bandeau que le hub et
## que la carte du monde, dans la colonne de droite. Demande de l'auteur, 24 déc. 2026 : « ce serait bien de pouvoir
## aussi consulter les ressources quelque part quand on est dans un donjon ».
## ⚠️ IL SE RAFRAÎCHIT AVEC LE RESTE (voir _actualiser_bandeau_equipe) : l'or ramassé, les vivres consommés et
## l'équipe active s'y lisent donc à jour, sans qu'un second chemin ait à y penser.
@onready var panneau_ressources: PanneauDeLaPartie = find_child("PanneauRessources", true, false)

## ⭐⭐⭐ LE JOURNAL DES QUÊTES, DANS LE PANNEAU DU DONJON (demande de l'auteur : un bouton dans l'UI « en
## jeu ») : une quête se termine parfois au fond d'une salle, et on la relit sans remonter en ville.
## ⚠️ IL N'Y A PLUS D'ÉCRAN DE GESTION D'ÉQUIPE ICI (24 déc. 2026) : l'auteur a demandé que « camp » et « gérer
## l'équipe » forment un seul bouton, comme sur la route — c'est donc le CAMP qui porte le geste, sur chaque ligne
## de son ordre (voir MenuCamp), et `BtnGererEquipe` n'existe plus (voir _installer_le_journal).
var journal_quetes: JournalDesQuetes = null

## ⭐⭐⭐ L'HISTORIQUE DE L'EXPÉDITION (voir le journal du panneau) : ce qui est annoncé s'y ajoute au lieu
## d'écraser ce qui précédait. ⚠️ Le journal des QUÊTES, lui, est un écran à part (journal_quetes).
var journal_donjon: Array[String] = []
## Le dernier indice du check passif : repasser à chaque pas sur la même chose ne remplit pas le
## journal du même murmure (voir _signaler_l_indice).
var dernier_indice: String = ""
## Ce que le journal dit tant que rien n'est arrivé — le même mot que le journal de la route.
const TEXTE_JOURNAL_VIDE: String = "Rien à signaler pour l'instant."

var cartes_equipe: Array[Control] = []
var etage_actuel: DonjonEtage = null
var pos_joueur: Vector2i = Vector2i(1, 1)
var dir_joueur: int = 1
var pas_depuis_combat: int = 0
## Le système de règles qui juge les tests de compétence (fouille, désamorçage, crochetage) :
## c'est la CLASSE de l'équipe qui le déclare (DefinitionsPersonnage.SYSTEME_PAR_KIT), donc
## l'écran se contente de le demander à GameState.get_regles() — voir ReglesCombat.pour_systeme().
var regles: ReglesCombat = ReglesD20.new()
var popup_carte_complete: AcceptDialog
var grille_carte_complete: GridContainer
## ⭐⭐⭐ LA QUESTION DE SORTIE (voir _demander_la_sortie) : construite en code, comme la carte complète —
## elle ne s'ouvre que sur la case entrée, et une question qui n'a qu'un endroit n'a pas besoin d'être
## dessinée dans la scène.
var popup_sortie: AcceptDialog
#var coffres_ouverts: Array[String] = [] # Format "id_etage:x,y"
#var boss_vaincus: Array[String] = []


func _ready() -> void:
	if btn_sortir != null:
		btn_sortir.visible = true
		btn_sortir.text = "Retourner au Hub"
		btn_sortir.pressed.connect(_on_sortir_donjon)
	if mini_carte != null:
		mini_carte.mouse_filter = Control.MOUSE_FILTER_STOP
		mini_carte.gui_input.connect(_on_mini_carte_input)
	_creer_popup_carte_complete()
	_creer_popup_sortie()

	for i in range(6):
		# ⚠️ Le chemin est celui de dungeon.tscn : la rangée ZoneEquipeDonjon pend de VuePrincipale, qui
		# pend elle-même de HBoxContainer. Il donnait auparavant un chemin sans le HBoxContainer : il
		# renvoyait donc TOUJOURS null, et c'était le find_child de secours qui faisait tout le travail.
		var card := get_node_or_null("HBoxContainer/VuePrincipale/ZoneEquipeDonjon/Hero%d" % i)
		if card == null:
			card = find_child("Hero%d" % i, true, false)
		if card != null:
			cartes_equipe.append(card)
			if card is BaseButton:
				card.pressed.connect(_on_carte_equipe_pressed.bind(i))
				card.focus_mode = Control.FOCUS_NONE
				
	if popup_fiche_perso != null:
		popup_fiche_perso.fiche_modifiee.connect(_actualiser_bandeau_equipe)

	if btn_camp != null:
		btn_camp.pressed.connect(_on_bouton_Camp_pressed)
	if btn_fouiller != null:
		btn_fouiller.pressed.connect(_on_bouton_fouiller_pressed)
	if btn_desamorcer != null:
		btn_desamorcer.pressed.connect(_on_bouton_desamorcer_pressed)
	if btn_crocheter != null:
		btn_crocheter.pressed.connect(_on_bouton_crocheter_pressed)
	if btn_activer != null:
		btn_activer.pressed.connect(_on_bouton_activer_pressed)
	if btn_enfoncer != null:
		btn_enfoncer.pressed.connect(_on_bouton_enfoncer_pressed)

	# ⭐⭐⭐ LE CAMP PORTE LES GESTES SUR L'ÉQUIPE (demande de l'auteur, 24 déc. 2026 : « Dans le donjon pareil,
	# "camp" et "gérer l'équipe" peuvent former un seul bouton »). L'écran de gestion d'équipe du donjon et son
	# bouton `BtnGererEquipe` ont donc été supprimés : chaque ligne de l'ordre du camp porte « Gérer… », avec le
	# menu de la taverne et de la route (voir Scenes/Commun/gestion_equipe.gd, qui ne garde que le menu).
	_installer_le_journal()

	# Le système de règles de l'équipe (d20 ou d100) : un seul endroit à changer pour en
	# essayer un autre, et c'est la classe du personnage qui décide.
	regles = GameState.get_regles()
	if menu_camp != null:
		menu_camp.camp_termine.connect(_on_camp_termine)
		menu_camp.fiche_demandee.connect(_on_fiche_demandee)
		# ⭐⭐ UN GESTE FAIT DANS LE CAMP CHANGE QUI EST DANS L'ÉQUIPE JOUÉE (transférer, séparer, retirer) : les
		# vignettes du bas doivent suivre, exactement comme sur la carte du monde.
		menu_camp.equipe_modifiee.connect(_actualiser_bandeau_equipe)

	_actualiser_bandeau_equipe()
	_actualiser_horloge()
		
	# 1. Vérifie si l'équipe active a déjà un étage valide enregistré dans .map
	var chemin_etage := ""
	if GameState.equipe_active != null:
		# Être ici, c'est être DANS le donjon : c'est ce qui permettra de reprendre l'équipe
		# au bon endroit si on la gare en sortant.
		GameState.equipe_active.dans_donjon = true
		if ResourceLoader.exists(GameState.equipe_active.map):
			chemin_etage = GameState.equipe_active.map
		
	var etage_enregistre: DonjonEtage = load(chemin_etage) if not chemin_etage.is_empty() else null
	if etage_enregistre != null:
		charger_etage(etage_enregistre, false)
	else:
		# L'étage n'est plus construit dans le code : il vient du SITE (voir ci-dessous).
		_charger_l_etage_du_site()


## Ouvre le premier étage déclaré par le site où l'équipe se trouve (voir FicheSite.levels) :
## c'est le SITE qui commande, du premier niveau au dernier.
## Replis, dans l'ordre : l'étage assigné à la scène (`etage_par_defaut`, pour lancer
## dungeon.tscn sans partie en cours), puis un message clair et le retour au hub — on n'invente
## plus aucune carte dans le code.
func _charger_l_etage_du_site() -> void:
	var site: FicheSite = GameState.site_actuel
	var etages: Array[DonjonEtage] = []
	if site != null:
		etages = site.get_etages()
	if not etages.is_empty():
		charger_etage(etages[0], true)
		return
	# Sans SITE du tout — on lance dungeon.tscn directement, aucune partie en cours — l'étage
	# assigné dans l'inspecteur prend le relais. Un site qui n'a pas d'étage est, lui, un vrai cas
	# de jeu : on le dit, plutôt que de jouer le niveau d'un autre donjon.
	if site == null and etage_par_defaut != null:
		charger_etage(etage_par_defaut, true)
		return
	push_warning("Donjon sans étage déclaré : %s" % (site.id if site != null else "aucun site"))
	_message("Ce donjon n'a pas encore d'étage : il n'y a rien à explorer ici.")
	if GameState.equipe_active != null:
		GameState.equipe_active.dans_donjon = false
	# Différé : on est encore dans _ready.
	call_deferred("_rendre_la_main_au_hub")


## Retour au hub quand il n'y a rien à explorer (voir _charger_l_etage_du_site).
func _rendre_la_main_au_hub() -> void:
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)


# ==============================================================================
# CHARGEMENT & TRANSITION D'ÉTAGES
# ==============================================================================

func charger_etage(nouvel_etage: DonjonEtage, reinitialiser_pos: bool = true, pos_forcee: Vector2i = Vector2i(-1, -1)) -> void:
	if nouvel_etage == null:
		push_warning("charger_etage : aucun étage à charger")
		return
	# Un étage qui ne déclare AUCUNE texture (mur nul) reçoit le jeu du dossier par défaut : l'auteur
	# peut ainsi créer un niveau sans s'occuper des images. Un étage qui les déclare les garde.
	if nouvel_etage.tex_mur_defaut == null:
		var manquantes := nouvel_etage.charger_les_textures()
		if not manquantes.is_empty():
			push_warning("Textures de donjon absentes : %s" % ", ".join(manquantes))
	etage_actuel = nouvel_etage
	pas_depuis_combat = 0
	
	if GameState.equipe_active != null:
		if not nouvel_etage.resource_path.is_empty():
			GameState.equipe_active.map = nouvel_etage.resource_path
			
		if pos_forcee != Vector2i(-1, -1):
			pos_joueur = pos_forcee
			dir_joueur = nouvel_etage.direction_arrivee_defaut
		elif not reinitialiser_pos and GameState.equipe_active.position_donjon != Vector2i.ZERO:
			pos_joueur = GameState.equipe_active.position_donjon
			dir_joueur = GameState.equipe_active.direction_donjon
		else:
			pos_joueur = nouvel_etage.position_arrivee_defaut
			dir_joueur = nouvel_etage.direction_arrivee_defaut
			
		_sauvegarder_position_equipe()
	else:
		pos_joueur = nouvel_etage.position_arrivee_defaut
		dir_joueur = nouvel_etage.direction_arrivee_defaut
		
	_reveler_autour_joueur()
	_actualiser_vue()
	_message("Vous entrez dans : %s" % etage_actuel.nom_affiche)
	# ⭐⭐⭐ ON NOTE L'ENTRÉE QU'ON VIENT DE FOULER (voir _noter_l_entree) : c'est ainsi que « le premier se
	# débloque immédiatement » — on arrive dans un donjon sur la case entrée de son premier étage.
	_noter_l_entree()
	# ⭐ On arrive parfois SUR une équipe (on la retrouve après un téléport, ou on vient la secourir) :
	# le log le dit tout de suite, sans qu'on ait à faire un pas pour le découvrir.
	_annoncer_les_equipes_ici()


## ⭐⭐ « SI UNE ÉQUIPE EST PRÉSENTE AUX COORDONNÉES OÙ ON SE TROUVE, ON L'INDIQUE DANS LE LOG COMME ÇA
## LE JOUEUR EST INFORMÉ, IL N'A PAS BESOIN DE TÂTONNER S'IL A OUBLIÉ L'ENDROIT EXACT » (l'auteur).
## C'est la règle du MÊME ENDROIT de la taverne (GameState.equipes_au_meme_endroit : même lieu, même
## étage, même case) : ce que le log annonce est exactement ce que le bouton « Transférer » proposera.
func _annoncer_les_equipes_ici() -> void:
	var equipe := GameState.equipe_active
	if equipe == null or etage_actuel == null:
		return
	# ⚠️ La position de l'équipe doit être celle de l'ÉCRAN : `_sauvegarder_position_equipe` l'écrit à
	# chaque pas, et on la resynchronise ici pour que l'annonce ne mente jamais d'une case.
	_sauvegarder_position_equipe()
	for autre in GameState.get_equipes_au_meme_endroit(equipe):
		# ⭐⭐ LA MÊME RÈGLE QUE LE BOUTON « Transférer », mot pour mot (GameState.equipes_au_meme_endroit) —
		# et depuis qu'elle accepte deux équipes du même donjon même si l'une est restée à l'entrée, on
		# DIT LAQUELLE DES DEUX SITUATIONS on parle : sur cette case, ou ailleurs dans ce donjon.
		var meme_case := autre.dans_donjon and equipe.dans_donjon \
			and autre.map == equipe.map and autre.position_donjon == equipe.position_donjon
		_message("⭐ %s est ici%s (%d membre·s)." % [
			autre.nom_equipe,
			", sur cette case" if meme_case else ", dans ce donjon",
			autre.membres.size()
		])


## ==============================================================================
## LE JOURNAL DES QUÊTES, SUR PLACE
## ==============================================================================

## ⭐⭐⭐ LE JOURNAL DES QUÊTES, POSÉ À CÔTÉ DU CAMP : le couloir est long, et ce qui vient de s'y passer
## (une salle explorée, une créature abattue, un piège désamorcé) s'y lit sur place. Comme le camp, le bouton
## et l'écran sont construits ici : la scène n'a pas à les connaître.
func _installer_le_journal() -> void:
	journal_quetes = JournalDesQuetes.new()
	add_child(journal_quetes)
	# ⚠️ JUSTE APRÈS LE CAMP : l'ordre des boutons d'une colonne est un ordre, pas un sac (camp, journal,
	# retour au hub).
	if btn_camp != null:
		JournalDesQuetes.poser_le_bouton(btn_camp, _ouvrir_le_journal)


func _ouvrir_le_journal() -> void:
	if journal_quetes == null:
		return
	# Le camp est déjà un écran plein : on ne le recouvre pas.
	if menu_camp != null and menu_camp.visible:
		return
	journal_quetes.ouvrir()




## ==============================================================================
## DÉPLACEMENTS, ENTRÉES CLAVIER & BROUILLARD DE GUERRE
## ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if etage_actuel == null:
		return
	# Raccourcis du camp : C l'ouvre, Échap le referme (et il se referme au besoin).
	# Utile sans souris, et c'est aussi ainsi que les tests ouvrent le camp.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C and menu_camp != null and not menu_camp.visible:
			_on_bouton_Camp_pressed()
			return
		# F comme Fouiller : la recherche ne demande pas la souris (ni le menu du camp).
		if event.keycode == KEY_F and menu_camp != null and not menu_camp.visible:
			_on_bouton_fouiller_pressed()
			return
		# D comme Désamorcer (un piège repéré), R comme cRocheter (une serrure) : deux gestes de
		# plus qui ne demandent pas la souris.
		if event.keycode == KEY_D and menu_camp != null and not menu_camp.visible:
			_on_bouton_desamorcer_pressed()
			return
		if event.keycode == KEY_R and menu_camp != null and not menu_camp.visible:
			_on_bouton_crocheter_pressed()
			return
		# A comme Activer / Ouvrir : un autel à prier, un coffre à ouvrir. C'est le SEUL geste qui ne
		# coûte ni temps ni fatigue — on ne fait que tendre la main.
		if event.keycode == KEY_A and menu_camp != null and not menu_camp.visible:
			_on_bouton_activer_pressed()
			return
		# E comme Enfoncer : l'épaule dans la porte, quand personne ne sait crocheter.
		if event.keycode == KEY_E and menu_camp != null and not menu_camp.visible:
			_on_bouton_enfoncer_pressed()
			return
		if event.keycode == KEY_ESCAPE and menu_camp != null and menu_camp.visible:
			menu_camp.fermer()
			return
	# Le camp ouvert, on ne bouge plus : les flèches ne doivent pas faire avancer l'équipe
	# pendant qu'elle dort (ni déclencher de rencontre sur un pas).
	if menu_camp != null and menu_camp.visible:
		return
	if event.is_action_pressed("ui_up"):
		_deplacer(1)
	elif event.is_action_pressed("ui_down"):
		_deplacer(-1)
	elif event.is_action_pressed("ui_left"):
		dir_joueur = (dir_joueur + 3) % 4
		_sauvegarder_position_equipe()
		_actualiser_vue()
	elif event.is_action_pressed("ui_right"):
		dir_joueur = (dir_joueur + 1) % 4
		_sauvegarder_position_equipe()
		_actualiser_vue()


func _deplacer(sens: int) -> void:
	# ⭐⭐ IMMOBILISÉ PAR SA CHARGE : pas un pas de plus. C'est ICI que la règle mord, et le message dit
	# quoi faire (jeter) — sans quoi le joueur ne comprendrait pas pourquoi rien ne bouge.
	var bloque := _membre_immobilise()
	if not bloque.is_empty():
		_message(str(bloque.get("message", "")))
		return

	var cible := pos_joueur + (DIRECTIONS[dir_joueur] * sens)
	var passage_secret := false
	
	if etage_actuel.est_mur(cible):
		# Un PASSAGE SECRET déjà révélé se traverse : c'est tout l'intérêt de l'avoir trouvé.
		# Tant qu'il ne l'est pas, la pierre reste de la pierre.
		var passage := _objet_cache(cible)
		if passage.is_empty() or not _est_revele(cible) or not passage.has("vers"):
			_message("Un mur bloque le passage.")
			return
		var vers: Vector2i = passage.get("vers", cible)
		cible = vers
		passage_secret = true
		
	var code_cible := etage_actuel.get_code_case(cible)
	if CodesDonjon.est_de_famille(code_cible, CodesDonjon.PORTE_VERROUILLEE):
		# Une porte crochetée ne se referme pas (voir Engine/serrure.gd et
		# GameState.serrures_ouvertes) : c'est ce qui rend le crochetage utile.
		if not _cle_de_case(cible) in GameState.serrures_ouvertes:
			var evt: Dictionary = etage_actuel.evenements_cases.get(cible, {})
			_message(str(evt.get("message", "Cette porte est solidement verrouillée.")))
			return
		
	pos_joueur = cible
	pas_depuis_combat += 1
	# Chaque pas coûte du temps (DonjonEtage.minutes_par_pas) ET de la fatigue : c'est ce qui
	# fait tomber la nuit sous terre, et ce qui use l'équipe qui marche.
	var fatigue_avant: String = GameState.get_nom_fatigue_equipe()
	var aubes: int = GameState.avancer_de_minutes(minutes_par_pas_etage(), Fatigue.PAR_HEURE_DONJON)
	_actualiser_horloge()
	_sauvegarder_position_equipe()
	_reveler_autour_joueur()
	_actualiser_vue()
	if aubes > 0:
		_message("L'aube se lève sous terre : les capacités du jour reviennent.")
	elif GameState.get_nom_fatigue_equipe() != fatigue_avant:
		var palier: PalierFatigue = GameState.get_palier_fatigue_equipe()
		_message("Fatigue — %s : %s" % [palier.nom, palier.description])
	_verifier_evenement_case(code_cible)
	# ⭐⭐ UNE AUTRE ÉQUIPE SUR CETTE CASE ? On le dit (voir _annoncer_les_equipes_ici) : c'est la même
	# règle que la taverne, donc les mêmes équipes que celles qu'on pourra réorganiser.
	_annoncer_les_equipes_ici()
	# Le CHECK PASSIF : un indice éventuel, jamais une révélation (voir Engine/fouille.gd).
	_actualiser_indice()
	# Se glisser dans un passage se raconte à la suite du journal, sans effacer le message de la case.
	if passage_secret:
		_message("Vous vous glissez dans un passage secret...")

func _reveler_autour_joueur() -> void:
	if etage_actuel == null:
		return
	# Révèle la case du joueur et les 8 cases adjacentes (rayon 1)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := pos_joueur + Vector2i(dx, dy)
			var cle := "%s:%d,%d" % [etage_actuel.id_etage, c.x, c.y]
			if not cle in GameState.cases_explorees:
				GameState.cases_explorees.append(cle)
				# ⭐ LA QUÊTE : une case de plus, dans CET étage (voir Quetes.signaler).
				Quetes.signaler(int(GameConstants.TypeObjectif.EXPLORER), "", 1.0, etage_actuel.id_etage)

func _sauvegarder_position_equipe() -> void:
	if GameState.equipe_active != null:
		GameState.equipe_active.position_donjon = pos_joueur
		GameState.equipe_active.direction_donjon = dir_joueur


## ==============================================================================
## ÉVÉNEMENTS DE CASES (Escaliers, Coffres, Boss, Combats aléatoires)
## ==============================================================================

## Un piège de case (voir Engine/combat/piege.gd) ne se déclenche qu'UNE fois : une fois la
## première victime piquée, il ne repique plus. La mémoire vit dans GameState (donc dans la
## sauvegarde), jamais dans la ressource de l'étage, qui reste intacte.
func _declencher_piege(evt: Dictionary) -> void:
	var cle := "%s:%d,%d" % [etage_actuel.id_etage, pos_joueur.x, pos_joueur.y]
	if cle in GameState.pieges_declenches:
		return
	# Un piège DÉSAMORCÉ est mort : même déclenché de force, il ne fait plus rien.
	if cle in GameState.pieges_desamorces:
		return
	GameState.pieges_declenches.append(cle)

	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres.assign(GameState.equipe_active.membres)

	# Le SYSTÈME de règles part avec l'appel : c'est lui qui juge les sauvegardes des effets d'un
	# piège en ressource (voir Piege.appliquer_les_effets).
	for ligne in Piege.declencher(evt, membres, regles):
		_message(ligne)
	_actualiser_bandeau_equipe()
	# Le piège a parlé : l'indice du check passif n'a plus rien à apprendre, et pourra se redire plus tard.
	dernier_indice = ""


func _verifier_evenement_case(code: String) -> void:
	var cle_case := "%s:%d,%d" % [etage_actuel.id_etage, pos_joueur.x, pos_joueur.y]
	var evt: Dictionary = etage_actuel.evenements_cases.get(pos_joueur, {})
	
	# 1. Événement personnalisé défini dans evenements_cases (Texte, Téléporteur...)
	if evt.get("type") == "TELEPORTEUR" and evt.has("vers"):
		pos_joueur = evt.vers
		_sauvegarder_position_equipe()
		_reveler_autour_joueur()
		_actualiser_vue()
		_message(evt.get("message", "Un flash lumineux vous transporte ailleurs !"))
		return
	elif evt.get("type") == "TEXTE":
		_message(evt.get("message", ""))
		return
	elif evt.get("type") == "PIEGE":
		# Un piège REPÉRÉ par une inspection ne surprend plus : on l'enjambe.
		if _est_revele(pos_joueur):
			_message("Vous enjambez prudemment la dalle piégée.")
			return
		_declencher_piege(evt)
		return
		
	# 2. Comportement standard selon le code de la case
	if CodesDonjon.est_de_famille(code, CodesDonjon.SORTIE):
		# ⭐⭐⭐ C'EST ICI QUE LA SORTIE SE DEMANDE (voir _demander_la_sortie), donc on le dit en arrivant :
		# un joueur qui ne l'apprend pas au moment où il pose le pied sur la case ne le devinera pas.
		_message("Entrée du donjon — d'ici, vous pouvez sortir sur la carte et prendre la route.")
		# ⭐⭐ ET LA CASE DEVIENT UNE ENTRÉE CONNUE DE LA PARTIE (voir EntreesDonjon) : elle se proposera
		# au bouton « Entrer » de la carte, si le donjon en connaît plusieurs.
		_noter_l_entree()
		
	elif CodesDonjon.est_de_famille(code, CodesDonjon.PORTE) or CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE):
		_message("Vous franchissez une lourde porte en bois.")
		
	elif CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS):
		if not etage_actuel.chemin_etage_inferieur.is_empty() and ResourceLoader.exists(etage_actuel.chemin_etage_inferieur):
			var suivant: DonjonEtage = load(etage_actuel.chemin_etage_inferieur)
			charger_etage(suivant, true, etage_actuel.pos_arrivee_inferieur)
			GameState.sauvegarder_partie()
		else:
			_message("Cet escalier vers les profondeurs est condamné.")
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT):
		if not etage_actuel.chemin_etage_superieur.is_empty() and ResourceLoader.exists(etage_actuel.chemin_etage_superieur):
			var precedent: DonjonEtage = load(etage_actuel.chemin_etage_superieur)
			charger_etage(precedent, true, etage_actuel.pos_arrivee_superieur)
			GameState.sauvegarder_partie()
		else:
			_message("Cet escalier remonte vers l'entrée.")
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.COFFRE):
		# ⭐ UN COFFRE NE S'OUVRE PLUS EN MARCHANT DESSUS (décision de l'auteur) : c'est le geste
		# « Activer / Ouvrir » qui l'ouvre. Sans cela, un coffre PIÉGÉ se serait ouvert tout seul et
		# l'on n'aurait jamais eu l'occasion de le DÉSAMORCER avant — ce que l'auteur a justement
		# signalé. On se contente donc de le montrer du doigt.
		_message("Un coffre fermé. Activez-le (A) pour l'ouvrir.")
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.BOSS):
		if not cle_case in GameState.boss_vaincus and etage_actuel.rencontres_fixes.has(pos_joueur):
			GameState.boss_vaincus.append(cle_case)
			var rencontre_boss: Array[Dictionary] = []
			rencontre_boss.assign(etage_actuel.rencontres_fixes[pos_joueur])
			_lancer_combat_du_donjon(rencontre_boss, false, false)
		else:
			_message("La salle du gardien est silencieuse.")
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.SOL):
		_tenter_rencontre()


## Le tirage de rencontre, sur le compteur des pas : plus on s'attarde sous terre (marcher,
## mais aussi fouiller), plus on risque de croiser quelque chose.
func _tenter_rencontre() -> void:
	var chance_combat := pas_depuis_combat * etage_actuel.taux_rencontre_par_pas
	if DiceUtils.random_int(1, 100) <= chance_combat:
		pas_depuis_combat = 0
		_declencher_combat_aleatoire()
	else:
		_message("Le couloir est calme...")


## ==============================================================================
## FOUILLE : LE CHECK PASSIF ET L'INSPECTION (voir Engine/combat/fouille.gd)
## ==============================================================================
## Deux vitesses, comme demandé :
##   - le CHECK PASSIF, à chaque pas, ne donne qu'un INDICE (une ligne du journal, écrite seulement
##     quand il change — voir _signaler_l_indice, pour qu'il reste lisible le temps de la décision) ;
##   - l'INSPECTION, sur le bouton « Fouiller » (ou la touche F), RÉVÈLE : le piège est repéré
##     (on l'enjambe ensuite), le passage secret s'ouvre (on le traverse).
## Elle regarde la case où l'on se tient, celle que l'on regarde, ET — pour la fouille seule — celle
## d'après, tant que la vue n'est pas bouchée (voir `_cases_a_fouiller`) : on fouille le mur devant
## soi, et un peu plus loin quand le couloir continue.

## Une inspection prend du temps — et donc de la fatigue — et compte comme un pas.
## ⭐ Le chiffre vit dans GameConstants (MINUTES_FOUILLE), avec tous les autres réglages d'usure.


## Les membres de l'équipe active. Vide s'il n'y a personne à envoyer fouiller.
func _membres_equipe() -> Array[FicheEntite]:
	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres.assign(GameState.equipe_active.membres)
	return membres


## La clé d'une case, au même format que les cases explorées et les pièges déclenchés.
func _cle_de_case(coord: Vector2i) -> String:
	return "%s:%d,%d" % [etage_actuel.id_etage, coord.x, coord.y]


## La chose CACHÉE d'une case (un piège, un passage secret), ou {} : c'est Fouille qui décide
## de ce qui se cache, l'écran ne fait que lire et retenir.
func _objet_cache(coord: Vector2i) -> Dictionary:
	var evt: Dictionary = etage_actuel.evenements_cases.get(coord, {})
	return evt if Fouille.est_cache(evt) else {}


## Vrai si la chose de cette case a déjà été révélée par une inspection.
func _est_revele(coord: Vector2i) -> bool:
	return _cle_de_case(coord) in GameState.cases_revelees


## Les cases sur lesquelles les gestes de l'équipe agissent : celle où l'on se tient, et celle que
## l'on regarde. C'est la portée de la fouille ET des autres gestes — on agit sur ce qu'on a sous la
## main ou devant soi, jamais sur ce qui est à trois pas.
func _cases_a_portee() -> Array[Vector2i]:
	var cases: Array[Vector2i] = [pos_joueur]
	var devant := pos_joueur + DIRECTIONS[dir_joueur]
	if devant != pos_joueur:
		cases.append(devant)
	return cases


## ⭐ LA FOUILLE VA UNE CASE PLUS LOIN que les autres gestes (demandé par l'auteur : « on peut mettre
## + 1 case ») : on cherche devant, TANT QUE LA VUE N'EST PAS BOUCHÉE. Un mur devant n'ajoute donc
## rien au delà — mais la case du mur, elle, se fouille : c'est ainsi qu'on trouve un passage secret.
## Les AUTRES gestes gardent la portée courte de `_cases_a_portee` : fouiller un couloir et crocheter
## une porte ne demandent pas la même allonge.
func _cases_a_fouiller() -> Array[Vector2i]:
	var cases := _cases_a_portee()
	var devant := pos_joueur + DIRECTIONS[dir_joueur]
	if devant == pos_joueur or etage_actuel.bouche_la_vue(devant):
		return cases
	var au_dela := devant + DIRECTIONS[dir_joueur]
	if au_dela != devant:
		cases.append(au_dela)
	return cases


## L'ÉVÉNEMENT de case d'une coordonnée, tel quel (il peut être vide).
func _evenement(coord: Vector2i) -> Dictionary:
	return etage_actuel.evenements_cases.get(coord, {})


## LE CHECK PASSIF, à chaque pas : un indice, jamais une révélation — on sait qu'il y a
## quelque chose, pas ce que c'est. C'est l'inspection qui révèle.
func _check_passif() -> String:
	var membres := _membres_equipe()
	if membres.is_empty():
		return ""
	for coord in _cases_a_portee():
		if _est_revele(coord):
			continue
		var objet := _objet_cache(coord)
		if objet.is_empty():
			continue
		var phrase := Fouille.indice(objet, membres, regles)
		if not phrase.is_empty():
			return phrase
	return ""


## Le résultat du check passif, à la suite du journal.
func _actualiser_indice() -> void:
	_signaler_l_indice(_check_passif())


## ⭐ L'indice ne monte au journal que lorsqu'il CHANGE : le check passif repasse à chaque pas sur la
## même chose, et l'écrire à chaque pas remplirait le journal du même murmure. Un indice épuisé (le
## piège a parlé, voir _declencher_piege) remet dernier_indice à vide pour pouvoir se redire.
func _signaler_l_indice(texte: String) -> void:
	if texte == dernier_indice:
		return
	dernier_indice = texte
	if not texte.strip_edges().is_empty():
		_message(texte)


## L'INSPECTION, sur le bouton « Fouiller » : elle révèle pour de bon ce qui se cache. Le
## verrou « une seule fois » vit dans GameState.cases_revelees (donc dans la sauvegarde).
func _on_bouton_fouiller_pressed() -> void:
	if etage_actuel == null:
		return
	if menu_camp != null and menu_camp.visible:
		return

	var membres := _membres_equipe()
	if membres.is_empty():
		_message("Personne à envoyer fouiller...")
		return

	GameState.avancer_de_minutes(GameConstants.MINUTES_FOUILLE, Fatigue.PAR_HEURE_DONJON)
	_actualiser_horloge()

	# Fouiller, c'est s'attarder : cela compte comme un pas (voir _tenter_rencontre).
	pas_depuis_combat += 1

	var trouve := false
	var description := ""
	var jet := ""
	for coord in _cases_a_fouiller():
		if _est_revele(coord):
			continue
		var objet := _objet_cache(coord)
		if objet.is_empty():
			continue
		var inspection := Fouille.inspecter(objet, membres, regles)
		var verdict: ResultatCompetence = inspection["resultat"]
		if verdict != null:
			# Le jet se montre au joueur : c'est un jeu de dés, il a le droit de voir le dé.
			jet = verdict.detail
		if not bool(inspection["trouve"]):
			continue
		trouve = true
		GameState.cases_revelees.append(_cle_de_case(coord))
		description = Fouille.get_description(objet)

	# ⭐ ET LA CACHE, s'il y en a une : un placeable peut cacher un butin SUPPLÉMENTAIRE, derrière son
	# propre seuil (`FichePlaceable.dd_fouille`) — un double fond, une bourse sous la dalle. C'est une
	# AUTRE recherche que l'inspection (l'investigation, pas la perception), et une cache ne se trouve
	# qu'une fois : GameState.butins_caches_trouves s'en souvient.
	var cache := ""
	for coord in _cases_a_fouiller():
		var cle_cache := _cle_de_case(coord)
		if cle_cache in GameState.butins_caches_trouves:
			continue
		var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
		if placeable == null or not placeable.a_un_butin_cache():
			continue
		var recherche := Fouille.chercher_butin_cache(_evenement(coord), membres, regles)
		var verdict_cache: ResultatCompetence = recherche["resultat"]
		if verdict_cache != null:
			jet = verdict_cache.detail
		if not bool(recherche["trouve"]):
			continue
		GameState.butins_caches_trouves.append(cle_cache)
		# ⭐ LA QUÊTE : une cache de plus, dans cet étage.
		Quetes.signaler(int(GameConstants.TypeObjectif.TROUVER), "", 1.0, etage_actuel.id_etage)
		cache = " ".join(PackedStringArray(recherche["phrases"]))
		cache += " " + _donner_le_butin(placeable.tirer_butin_cache())

	# Le détail du jet suit l'histoire dans le journal, comme une ligne à part.
	_note_jet(jet)

	# La rencontre se juge d'abord (elle peut lancer un combat), la découverte se raconte
	# ensuite : sinon le « couloir est calme » effacerait ce qu'on vient de trouver.
	_tenter_rencontre()
	if not cache.is_empty():
		_message(cache)
	elif not description.is_empty():
		_message(description)
	elif not trouve:
		_message("Vous sondez la pierre et les dalles... rien de particulier.")
	_actualiser_vue()


## ==============================================================================
## DÉSAMORCER ET CROCHETER : LES DEUX GESTES QUI SUIVENT LA FOUILLE
## ==============================================================================
## La fouille RÉVÈLE ; ces deux actions en tirent parti :
##   - DÉSAMORCER le piège DÉJÀ REPÉRÉ de la case où l'on se tient. Une fois repéré, on peut
##     marcher dessus sans risque : c'est justement le moment de s'y mettre. En cas d'échec, le
##     mécanisme joue et le piège se déclenche pour de bon (c'est le prix du geste).
##   - CROCHETER la porte verrouillée que l'on regarde (une case « PV »), ou le coffre fermé à
##     clé sur lequel on se tient. GameState.serrures_ouvertes retient ce qui est ouvert.
## Les deux prennent le même temps qu'une fouille — donc de la fatigue — et comptent comme un
## pas : forcer une serrure dans un couloir n'est jamais gratuit.

## Le temps d'un geste d'équipe (désamorcer, crocheter).
## ⭐ Le chiffre vit dans GameConstants (MINUTES_GESTE), avec tous les autres réglages d'usure.


## Le temps et le risque d'un geste : dix minutes, de la fatigue, et un pas de plus vers la
## ⭐ QUI EST IMMOBILISÉ PAR SA CHARGE ? On rafraîchit d'abord la charge de chacun — son sac a pu
## changer depuis le dernier pas (un achat, du butin, un transfert) —, puis on regarde.
##
## Renvoie un dictionnaire VIDE si l'on peut marcher, sinon { "nom", "message" } du premier bloqué.
func _membre_immobilise() -> Dictionary:
	var membres := _membres_equipe()
	Charge.rafraichir_equipe(membres)
	for membre in membres:
		if membre != null and not Charge.peut_se_deplacer(membre):
			return { "nom": membre.nom, "message": Charge.get_message_blocage(membre) }
	return {}


## prochaine rencontre. Renvoie les membres de l'équipe, ou vide si personne n'est là.
func _commencer_geste(message_sans_equipe: String) -> Array[FicheEntite]:
	var membres := _membres_equipe()
	if membres.is_empty():
		_message(message_sans_equipe)
		return membres
	GameState.avancer_de_minutes(GameConstants.MINUTES_GESTE, Fatigue.PAR_HEURE_DONJON)
	_actualiser_horloge()
	pas_depuis_combat += 1
	return membres


## Les phrases d'un geste, mises bout à bout : les modules en renvoient une ou deux, l'écran
## n'a qu'un label pour les dire (et le jet, lui, va dans le label secondaire).
func _texte_phrases(paquet: Dictionary) -> String:
	return " ".join(PackedStringArray(paquet.get("phrases", [])))


## La coordonnée du piège DÉJÀ REPÉRÉ à portée, ou (-1, -1) : tant qu'un piège n'est pas repéré, on ne
## peut pas le désamorcer — et l'action ne doit surtout pas trahir sa présence.
## ⭐ LA PORTÉE EST CELLE DES AUTRES GESTES : le piège sous nos pieds, ou celui d'un PLACEABLE devant
## nous — un coffre piégé qu'on s'apprête à ouvrir, par exemple.
func _piege_a_desamorcer_a_portee() -> Vector2i:
	for coord in _cases_a_portee():
		var objet := _objet_cache(coord)
		if objet.is_empty() or Fouille.get_type(objet) != "PIEGE":
			continue
		if not _est_revele(coord) or _cle_de_case(coord) in GameState.pieges_desamorces:
			continue
		return coord
	return Vector2i(-1, -1)


## La serrure à portée : la porte VERROUILLÉE que l'on regarde (code « PV »), ou le coffre fermé
## à clé sur lequel on se tient. Vector2i(-1, -1) s'il n'y a rien à crocheter.
func _serrure_a_portee() -> Vector2i:
	var devant := pos_joueur + DIRECTIONS[dir_joueur]
	if CodesDonjon.est_de_famille(etage_actuel.get_code_case(devant), CodesDonjon.PORTE_VERROUILLEE) and not _cle_de_case(devant) in GameState.serrures_ouvertes:
		return devant
	var ici := _cle_de_case(pos_joueur)
	var evt: Dictionary = etage_actuel.evenements_cases.get(pos_joueur, {})
	if Serrure.est_serrure(evt) and not ici in GameState.serrures_ouvertes and not ici in GameState.coffres_ouverts:
		return pos_joueur
	return Vector2i(-1, -1)


func _on_bouton_desamorcer_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible):
		return

	var coord := _piege_a_desamorcer_a_portee()
	if coord.x < 0:
		_message("Vous tâtez la pierre à la recherche d'un mécanisme... rien sous la main.")
		return
	var objet := _objet_cache(coord)

	var membres := _commencer_geste("Personne pour désamorcer...")
	if membres.is_empty():
		return

	var tentative := Piege.desamorcer(objet, membres, regles)
	var verdict: ResultatCompetence = tentative["resultat"]
	var jet := verdict.detail if verdict != null else ""

	# La rencontre se juge d'abord : elle peut lancer un combat, et la suite du geste serait
	# alors racontée dans le vide.
	_tenter_rencontre()
	if bool(tentative["reussi"]):
		GameState.pieges_desamorces.append(_cle_de_case(coord))
		# ⭐ LA QUÊTE : un piège désamorcé de plus, dans cet étage.
		Quetes.signaler(int(GameConstants.TypeObjectif.DESAMORCER), "", 1.0, etage_actuel.id_etage)
		_message(_texte_phrases(tentative))
		_note_jet(jet)
	elif bool(tentative["echoue_de_loin"]):
		# ⭐ ÉCHEC CUISANT : le mécanisme joue et le piège se déclenche pour de bon. Le récit du piège
		# monte au journal, puis le jet et l'aveu de l'échec, à sa suite.
		_declencher_piege(objet)
		_note_jet("%s — %s" % [jet, _texte_phrases(tentative)])
	else:
		# ⭐ ÉCHEC DE JUSTESSE (cinq points ou moins en d20, voir ReglesCombat.a_echoue_de_loin) : RIEN
		# ne se déclenche. On le dit, parce que la différence entre « raté » et « raté de peu » est
		# tout l'intérêt du geste.
		_message("Vos doigts glissent, mais rien ne bouge : vous vous reprenez de justesse.")
		_note_jet("%s — %s" % [jet, _texte_phrases(tentative)])
	_actualiser_vue()


func _on_bouton_crocheter_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible):
		return

	var coord := _serrure_a_portee()
	if coord.x < 0:
		_message("Il n'y a pas de serrure à portée de main.")
		return

	# ⭐⭐⭐ CROCHETER COÛTE DU MATÉRIEL (demande de l'auteur : « nécessaire d'en avoir au minimum 1 pour
	# essayer de crocheter une serrure : en cas d'échec on consomme 1 ressource »). Sans matériel, on ne
	# tente même pas — et c'est l'ÉCHEC qui casse, pas la réussite.
	# ⚠️⚠️ CE CONTRÔLE PASSE AVANT `_commencer_geste` (demande de l'auteur, 10 déc. 2026) : c'est lui qui
	# PAIE le geste — dix minutes, de la fatigue, et un pas de plus vers la prochaine rencontre. Placé
	# après, un joueur sans matériel payait quand même pour un crochetage qui n'avait pas lieu.
	if not GameState.peut_payer_ressource(GameConstants.RESSOURCE_BRICOLAGE, Serrure.MATERIEL_PAR_TENTATIVE):
		_message("Il faut du matériel de bricolage pour s'attaquer à une serrure.")
		return

	var membres := _commencer_geste("Personne pour crocheter...")
	if membres.is_empty():
		return

	var evt: Dictionary = etage_actuel.evenements_cases.get(coord, {})

	var tentative := Serrure.crocheter(evt, membres, regles)
	var verdict: ResultatCompetence = tentative["resultat"]
	var jet := verdict.detail if verdict != null else ""

	_tenter_rencontre()
	var phrase := _texte_phrases(tentative)
	if bool(tentative["reussi"]):
		GameState.serrures_ouvertes.append(_cle_de_case(coord))
		# Un coffre crocheté livre son butin tout de suite : la serrure a cédé, l'ouvrir est la suite
		# naturelle du geste (et le coffre ne s'ouvre plus en marchant dessus).
		if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE):
			_ouvrir_coffre(coord)
		else:
			# ⭐ LA QUÊTE : crocheter une PORTE compte pour une serrure. Un coffre, lui, se compte à
			# l'ouverture (voir _ouvrir_coffre) — compter les deux ferait deux serrures d'un seul geste.
			Quetes.signaler(int(GameConstants.TypeObjectif.OUVRIR), "", 1.0, etage_actuel.id_etage)
	else:
		# ⭐⭐⭐ L'ÉCHEC DE PLUS DE CINQ POINTS CASSE LE MATÉRIEL (demande de l'auteur, 8 déc. 2026 : « casse
		# un outil en cas d'échec de plus de 5 points »). Le compte vient de la règle
		# (Serrure.materiel_consomme, qui lit la MARGE du jet), la dépense se fait ici.
		var marge := verdict.get_marge() if verdict != null else 0
		var casse := Serrure.materiel_consomme(false, marge)
		if casse > 0:
			GameState.ajouter_ressource(GameConstants.RESSOURCE_BRICOLAGE, -casse)
			phrase += "\nUn matériel de bricolage a cassé — il en reste %d." % \
				GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE)
		else:
			phrase += "\nLa tige a ripé, mais elle tient encore."
	_message(phrase)
	_note_jet(jet)
	_actualiser_vue()


## ==============================================================================
## ACTIVER / OUVRIR ET ENFONCER (les deux gestes ajoutés)
## ==============================================================================
## La portée de TOUS les gestes est la même : la case où l'on se tient et celle que l'on regarde
## (voir `_cases_a_portee`).
##   - ACTIVER / OUVRIR : on PRIE un autel, on ACTIVISE un mécanisme, on OUVRE un coffre. C'est le
##     seul geste GRATUIT — on tend la main, on ne s'attarde pas : ni minutes, ni fatigue, ni pas de
##     plus vers la prochaine rencontre.
##   - ENFONCER : l'épaule du plus fort contre ce qui déclare une solidité (`dd_solidite_d20`). Il
##     coûte comme les autres gestes (voir `_commencer_geste`), donc de la fatigue par le temps.
## ⚠️ Chaque bouton s'ÉTEINT quand il n'a rien à faire (voir `_actualiser_les_gestes`) : il interroge
## les mêmes lecteurs que le geste, donc il ne peut pas mentir sur ce qu'il peut.

## La coordonnée d'un placeable qui a quelque chose à FAIRE quand on l'active, ou (-1, -1).
## ⚠️ Un usage ÉPUISÉ n'en fait plus partie : un autel déjà prié (`usage_unique`) ou encore en repos
## (`usage_delai_minutes`) ne s'allume plus — voir `Usage.est_disponible`.
func _placeable_a_activer() -> Vector2i:
	var maintenant := GameState.get_minutes_de_jeu()
	for coord in _cases_a_portee():
		var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
		if placeable == null or not placeable.a_un_usage():
			continue
		var dernier := float(GameState.usages_placeables.get(_cle_de_case(coord), Usage.JAMAIS_UTILISE))
		if not Usage.est_disponible(_evenement(coord), dernier, maintenant):
			continue
		return coord
	return Vector2i(-1, -1)


## La coordonnée d'un coffre FERMÉ qu'on peut ouvrir — la case où l'on se tient, puis celle que l'on
## regarde (la portée commune des gestes). ⚠️ C'est le GESTE qui ouvre, plus la marche : depuis que
## le coffre ne s'ouvre plus en marchant dessus, on peut aussi bien l'ouvrir DE DEVANT — ce qui est
## justement ce qu'il faut quand il est piégé (on désamorce, puis on ouvre).
func _coffre_a_ouvrir() -> Vector2i:
	for coord in _cases_a_portee():
		if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE) \
				and not _cle_de_case(coord) in GameState.coffres_ouverts:
			return coord
	return Vector2i(-1, -1)


## ⭐ PEUT-ON L'OUVRIR ? Deux obstacles, et rien d'autre : la SERRURE (crochetage ou enfoncement —
## d'où le message qui dit par où continuer) et la CLÉ NOMMÉE (`cle_requise`, qui doit se trouver dans
## le sac de la guilde). Dit NON en le racontant ; c'est `_ouvrir_coffre` qui appelle.
func _peut_ouvrir_le_coffre(coord: Vector2i) -> bool:
	if Serrure.est_serrure(_evenement(coord)) and not _cle_de_case(coord) in GameState.serrures_ouvertes:
		_message("Ce coffre est fermé à clé. Crochetez-le (R), ou enfoncez-le (E).")
		return false
	var cle := CaseDonjon.get_cle_requise(_evenement(coord))
	if not cle.is_empty() and not _possede_la_cle(cle):
		_message("Il faudrait « %s » pour l'ouvrir." % cle)
		return false
	return true


## Le sac de la guilde contient-il cette clé ? Elle se lit par IDENTIFIANT (voir
## `FichePlaceable.cle_requise`) : une clé ne se consomme pas — elle ouvre, et elle reste.
func _possede_la_cle(cle: String) -> bool:
	for item in GameState.inventaire_guilde:
		if item != null and item.id == cle:
			return true
	return false


## La coordonnée d'une chose à ENFONCER : une solidité déclarée, pas déjà ouverte.
func _chose_a_enfoncer() -> Vector2i:
	for coord in _cases_a_portee():
		if not Serrure.est_forcable(_evenement(coord)):
			continue
		var cle := _cle_de_case(coord)
		if cle in GameState.serrures_ouvertes or cle in GameState.coffres_ouverts:
			continue
		return coord
	return Vector2i(-1, -1)


func _on_bouton_activer_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible):
		return
	var membres := _membres_equipe()
	if membres.is_empty():
		_message("Personne pour tendre la main...")
		return

	# 1. Un placeable qui FAIT quelque chose : on l'active (les règles sont dans Usage.utiliser).
	var coord := _placeable_a_activer()
	if coord.x >= 0:
		var cle_usage := _cle_de_case(coord)
		var maintenant := GameState.get_minutes_de_jeu()
		var dernier := float(GameState.usages_placeables.get(cle_usage, Usage.JAMAIS_UTILISE))
		# ⭐ LE REPOS : la fiche peut borner la répétition (`usage_unique`, `usage_delai_minutes`), et
		# c'est l'écran qui retient l'heure du dernier usage — voir `Usage.est_disponible`.
		if not Usage.est_disponible(_evenement(coord), dernier, maintenant):
			var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
			if placeable != null and placeable.usage_unique:
				_message("Vous avez déjà fait ce qu'il fallait ici.")
			else:
				var minutes := int(ceil(Usage.minutes_restantes(_evenement(coord), dernier, maintenant)))
				_message("Il faudra attendre encore %d minutes." % minutes)
			return

		var phrases := Usage.utiliser(_evenement(coord), membres, regles)
		if phrases.is_empty():
			_message("Vous touchez %s, sans plus." % _nom_du_placeable(coord))
		else:
			# L'heure du dernier usage entre dans la partie : c'est elle qui rend un délai (ou un
			# usage unique) effectif, et elle voyage avec la sauvegarde.
			GameState.usages_placeables[cle_usage] = maintenant
			_message(" ".join(PackedStringArray(phrases)))
		_actualiser_vue()
		return

	# 2. Un coffre fermé à portée : on l'ouvre par le geste, plus en marchant dessus.
	coord = _coffre_a_ouvrir()
	if coord.x >= 0:
		_ouvrir_coffre(coord)
		return

	_message("Il n'y a rien à activer par ici.")


## Le nom d'un placeable, pour les phrases : son nom, sinon « l'objet ».
func _nom_du_placeable(coord: Vector2i) -> String:
	var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
	if placeable != null and not placeable.nom.strip_edges().is_empty():
		return placeable.nom
	return "l'objet"


func _on_bouton_enfoncer_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible):
		return
	var coord := _chose_a_enfoncer()
	if coord.x < 0:
		_message("Il n'y a rien à enfoncer par ici.")
		return

	var membres := _commencer_geste("Personne pour enfoncer...")
	if membres.is_empty():
		return

	var tentative := Serrure.forcer(_evenement(coord), membres, regles)
	var verdict: ResultatCompetence = tentative["resultat"]
	var jet := verdict.detail if verdict != null else ""
	_tenter_rencontre()
	_message(_texte_phrases(tentative))
	if bool(tentative["reussi"]):
		GameState.serrures_ouvertes.append(_cle_de_case(coord))
		# Un coffre enfoncé livre son butin tout de suite, comme un coffre crocheté.
		if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE):
			_ouvrir_coffre(coord)
		else:
			# ⭐ LA QUÊTE : une porte enfoncée compte pour une serrure (même règle qu'au crochetage).
			Quetes.signaler(int(GameConstants.TypeObjectif.OUVRIR), "", 1.0, etage_actuel.id_etage)
	_note_jet(jet)
	_actualiser_vue()


## ⭐ LES BOUTONS S'ÉTEIGNENT QUAND ILS N'ONT RIEN À FAIRE : ils interrogent les mêmes lecteurs que
## les gestes, donc ils ne peuvent pas mentir. Un bouton grisé dit « pas ici, pas maintenant ».
func _actualiser_les_gestes() -> void:
	if btn_activer != null:
		btn_activer.disabled = _placeable_a_activer().x < 0 and _coffre_a_ouvrir().x < 0
	if btn_desamorcer != null:
		btn_desamorcer.disabled = _piege_a_desamorcer_a_portee().x < 0
	if btn_crocheter != null:
		btn_crocheter.disabled = _serrure_a_portee().x < 0
	if btn_enfoncer != null:
		btn_enfoncer.disabled = _chose_a_enfoncer().x < 0


## ==============================================================================
## LE BUTIN : LE DONNER ET LE DIRE
## ==============================================================================

## ⭐ DONNER UN BUTIN ET LE RACONTER : l'or va à la bourse de la guilde, les objets à son inventaire,
## et on NOMME ce qu'on a trouvé — les objets par leur nom, pas seulement le total.
func _donner_le_butin(butin: Dictionary) -> String:
	var or_trouve := int(butin.get("gold", 0))
	var items: Array = butin.get("items", [])
	if or_trouve > 0:
		GameState.gold += or_trouve
	for item in items:
		GameState.ajouter_item_guilde(item)
	var morceaux: Array[String] = []
	if or_trouve > 0:
		morceaux.append("%d pièces d'or" % or_trouve)
	for item in items:
		morceaux.append(str(item.nom))
	if morceaux.is_empty():
		return "Rien, pas même une pièce."
	return ", ".join(morceaux) + " !"


## Ouvrir un coffre et donner son butin : le même code pour un coffre devant soi, pour un coffre
## crocheté et pour un coffre enfoncé.
## ⭐ LE BUTIN DU PLACEABLE D'ABORD : un coffre déclaré par une fiche porte le SIEN (sa table, sa
## chance, ses entrées « toujours »). La table de l'ÉTAGE n'est qu'un repli — sans quoi un coffre
## écrit pour donner l'épée de famille donnerait le trésor du niveau.
func _ouvrir_coffre(coord: Vector2i) -> void:
	var cle_case := _cle_de_case(coord)
	if cle_case in GameState.coffres_ouverts:
		_message("Ce coffre est déjà vide.")
		return
	if not _peut_ouvrir_le_coffre(coord):
		return
	GameState.coffres_ouverts.append(cle_case)
	# ⭐ LA QUÊTE : un coffre ouvert — crocheté, enfoncé ou simplement soulevé — compte UNE fois, ici.
	Quetes.signaler(int(GameConstants.TypeObjectif.OUVRIR), "", 1.0, etage_actuel.id_etage)

	var butin := {}
	var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
	if placeable != null and (placeable.a_une_table_propre() or not placeable.get_or_effectif().strip_edges().is_empty()):
		butin = placeable.tirer_butin()
	elif etage_actuel.table_donjon != null:
		butin = etage_actuel.table_donjon.tirer_butin()

	_message("Coffre ouvert : %s" % _donner_le_butin(butin))
	GameState.sauvegarder_partie()
	_actualiser_vue()


## Lance le combat depuis le donjon. Le décor n'est plus PHOTOGRAPHIÉ mais TRANSMIS : l'étage, la
## case et l'orientation partent avec la rencontre, et la scène de combat redessine elle-même le
## couloir avec sa propre VueCouloir — le même dessin, les mêmes textures, les mêmes coordonnées,
## mais à la largeur de l'écran de combat au lieu de celle du panneau de vue. Le couloir s'en trouve
## élargi d'un tiers, ce qui rend aux monstres la place que la capture leur refusait.
##
## `surprise` et `fuite` sont transmis tels quels : c'est ce qui permet à la salle d'un
## gardien de se battre sans attaque surprise et sans qu'on puisse fuir.
func _lancer_combat_du_donjon(rencontre: Array[Dictionary], surprise: bool, fuite: bool) -> void:
	GameState.etage_combat = etage_actuel
	GameState.pos_combat = pos_joueur
	GameState.dir_combat = dir_joueur
	# Les fonds déclarés par l'étage : ils prennent le relais si la scène de combat n'a rien à
	# redessiner (voir Combat.choisir_fond), et c'est par eux qu'un niveau peut imposer son décor.
	GameState.fonds_combat_niveau = etage_actuel.battle_backgrounds
	GameState.sauvegarder_partie()
	GameState.lancer_combat(rencontre, GameConstants.DUNGEON_SCENE, etage_actuel.table_donjon, surprise, fuite)


func _declencher_combat_aleatoire() -> void:
	if etage_actuel.table_donjon == null:
		return
	var rencontre := etage_actuel.table_donjon.tirer_rencontre()
	if rencontre.is_empty():
		return
	_lancer_combat_du_donjon(rencontre, true, true)


## ==============================================================================
## LE CAMP (repos de fortune, sorts à préparer, fiches)
## ==============================================================================

func _on_bouton_Camp_pressed() -> void:
	if menu_camp == null:
		return
	var contexte := ""
	if etage_actuel != null:
		contexte = "%s — position (%d, %d), face au %s" % [
			etage_actuel.nom_affiche, pos_joueur.x, pos_joueur.y, NOMS_DIRECTIONS[dir_joueur]
		]
	menu_camp.ouvrir(contexte)


## Le camp est terminé : s'il a été troublé, la rencontre commence tout de suite.
func _on_camp_termine(rencontre: bool) -> void:
	_actualiser_horloge() # le camp a fait passer une nuit
	if not rencontre:
		return
	menu_camp.fermer()
	pas_depuis_combat = 0
	if etage_actuel == null or etage_actuel.table_donjon == null:
		_message("Des bruits dans le noir... puis plus rien.")
		return
	_message("Votre camp est surpris !")
	# Un court instant pour lire la phrase avant que l'écran de combat prenne la main
	await get_tree().create_timer(0.9).timeout
	_declencher_combat_aleatoire()


func _on_fiche_demandee(perso: FicheEntite) -> void:
	if popup_fiche_perso != null:
		popup_fiche_perso.ouvrir(perso, false)


# Laisse l'équipe sur place en mode EXPLORATION ("OUT") et retourne au Hub.
# L'équipe reste DEVANT le donjon (elle en sort) : le joueur peut reprendre cet équipage
# ou en envoyer un autre, et la carte du monde l'attend là où elle campe.
# ⭐ L'ÉTAT D'ABORD, LA SCÈNE ENSUITE — la convention du projet (voir Worldmap.quitter_vers_le_hub
# et TownHub.scene_pour_equipe) : c'est ce qui permet de suivre le parcours complet dans un test,
# sans qu'il change de scène sous ses pieds.
func sortir_du_donjon() -> void:
	if GameState.equipe_active == null:
		return
	_sauvegarder_position_equipe()
	GameState.equipe_active.dans_donjon = false
	# ⭐⭐⭐ SORTIR DU DONJON, C'EST SE RETROUVER SUR LA CARTE, devant son entrée (voir PartyData.sur_la_carte) :
	# c'est ce que la sauvegarde doit dire, et c'est ce qui fait que l'on reprend la carte — et non le donjon —
	# en reprenant cette équipe là.
	GameState.equipe_active.sur_la_carte = true
	GameState.definir_site_equipe(GameState.equipe_active, GameState.site_actuel)
	GameState.parker_equipe(GameState.equipe_active) # Libère le slot actif au Hub !
	GameState.sauvegarder_partie()


func _on_sortir_donjon() -> void:
	# ⭐⭐⭐ À L'ENTRÉE, LA SORTIE SE DEMANDE (voir est_a_l_entree) : rentrer au hub, ou sortir l'équipe sur
	# la carte pour prendre la route. Partout ailleurs dans le donjon, rien ne change — on ne pose pas la
	# question pour rien, et « Retourner au Hub » y garde exactement la mécanique que l'auteur connaît.
	if est_a_l_entree():
		_demander_la_sortie()
		return
	_on_retour_au_hub()


## ⭐⭐⭐ EST-ON SUR LA « CASE ENTRÉE » ? C'est le CODE de la case qui décide ('E', voir
## CodesDonjon.SORTIE) — jamais une coordonnée écrite ici en dur. L'auteur l'a demandé sous cette forme :
## « l'option ne s'active que si on est sur l'entrée du donjon (peu importe le niveau de cette case entrée
## on pourrait imaginer un raccourci au niveau X par la suite) ». Une seconde entrée, plus bas, marchera
## donc sans toucher à cette fonction : il suffira de poser un 'E' dans la grille de l'étage.
func est_a_l_entree() -> bool:
	if etage_actuel == null:
		return false
	return CodesDonjon.est_de_famille(etage_actuel.get_code_case(pos_joueur), CodesDonjon.SORTIE)


## La sortie d'origine, inchangée : l'équipe est GARÉE devant le donjon et le hub redevient libre pour
## recruter, soigner ou jouer une autre équipe (voir GameState.parker_equipe).
func _on_retour_au_hub() -> void:
	sortir_du_donjon()
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)


## ⭐⭐⭐ SORTIR DU DONJON POUR PRENDRE LA ROUTE : la seconde porte de la question. Tout l'état est posé
## par le MOTEUR (`GameState.sortir_sur_la_carte` : l'équipe reste celle que l'on joue et se retrouve
## devant le donjon, sur la carte) ; l'écran ne fait ensuite que suivre — la convention du projet, l'état
## d'abord, la scène ensuite.
func _on_sortir_sur_la_carte() -> void:
	var ecran := GameState.sortir_sur_la_carte()
	if not ecran.is_empty():
		get_tree().change_scene_to_file(ecran)


## ⭐⭐⭐ LA QUESTION, QUAND ON EST À L'ENTRÉE : [Retourner au Hub] ou [Sortir l'équipe du donjon]. Les
## deux sont proposées dans cet ordre — celui de l'auteur — et chacune annonce ce qu'elle fait : c'est
## exactement ce qui manquait, puisque rien ne disait qu'on pouvait repartir sur la route sans rentrer.
func _demander_la_sortie() -> void:
	if popup_sortie == null:
		return
	var lieu := GameState.site_actuel
	var nom := "ce donjon"
	if lieu != null:
		nom = lieu.nom_affiche if not lieu.nom_affiche.is_empty() else lieu.nom
	popup_sortie.dialog_text = (
		(
			"Vous êtes à l'entrée de %s.\n\n"
			+ "Rentrer au hub laisse l'équipe garée ici : vous retrouvez le hub libre pour recruter, "
			+ "soigner ou jouer une autre équipe.\n\n"
			+ "Sortir l'équipe du donjon la pose sur la carte du monde, devant l'entrée : elle reste "
			+ "celle que vous jouez, et de là elle peut prendre la route."
		)
		% nom
	)
	popup_sortie.popup_centered()


func _creer_popup_sortie() -> void:
	popup_sortie = AcceptDialog.new()
	popup_sortie.title = "Sortir du donjon"
	# ⭐ LE BOUTON OK GARDE LA MÉCANIQUE D'ORIGINE, et la seconde porte est un bouton À PART : les deux se
	# répondent par une action NOMMÉE, pas par la position d'un bouton dans la boîte de dialogue.
	popup_sortie.ok_button_text = "Retourner au Hub"
	popup_sortie.always_on_top = true
	popup_sortie.add_button("Sortir l'équipe du donjon", true, "sortir_sur_la_carte")
	popup_sortie.confirmed.connect(_on_retour_au_hub)
	popup_sortie.custom_action.connect(_sur_choix_de_sortie)
	add_child(popup_sortie)


## Ce que l'on a choisi dans la question de sortie. L'action est le mot donné à `add_button` ; le bouton
## OK, lui, n'en a pas — il passe par `confirmed` (voir _creer_popup_sortie).
func _sur_choix_de_sortie(action: StringName) -> void:
	if action == &"sortir_sur_la_carte":
		_on_sortir_sur_la_carte()


## ⭐⭐⭐ ON NOTE L'ENTRÉE DU DONJON SUR LAQUELLE ON SE TIENT — « les points E débloqués » (voir
## EntreesDonjon). Le CODE de la case décide ('E', la même famille que `est_a_l_entree`) : une case foulée,
## et rien d'autre, devient une entrée connue de la PARTIE — donc retrouvable par n'importe quelle équipe
## plus tard.
##
## ⚠️ Silence pour la PREMIÈRE entrée : c'est celle par laquelle on vient d'arriver, on n'a rien à en dire.
## Les suivantes sont des trouvailles (un raccourci, une seconde sortie) et celles-là, on les annonce —
## c'est ce qui apprend au joueur que le bouton « Entrer » va désormais lui poser la question.
func _noter_l_entree() -> void:
	if etage_actuel == null:
		return
	if not CodesDonjon.est_de_famille(etage_actuel.get_code_case(pos_joueur), CodesDonjon.SORTIE):
		return
	var avant := GameState.get_entrees_du_donjon(GameState.site_actuel).size()
	if not GameState.debloquer_entree(etage_actuel, pos_joueur):
		return
	if avant >= 1:
		_message(
			"Nouvelle sortie repérée — ce donjon en connaît maintenant %d : le bouton « Entrer » les proposera."
			% (avant + 1)
		)


## ==============================================================================
## RADAR LOCAL, CARTE COMPLÈTE & BANDEAU ÉQUIPE
## ==============================================================================

func _actualiser_vue() -> void:
	if label_lieu != null:
		label_lieu.text = "%s (%d, %d) - %s" % [etage_actuel.nom_affiche, pos_joueur.x, pos_joueur.y, NOMS_DIRECTIONS[dir_joueur]]
	if vue_couloir != null:
		# Les cases RÉVÉLÉES partent avec la vue : un placeable caché (une porte dérobée) ne se
		# dessine qu'une fois trouvé — c'est tout l'intérêt.
		vue_couloir.actualiser_vue(etage_actuel, pos_joueur, dir_joueur, GameState.coffres_ouverts, GameState.boss_vaincus, GameState.cases_revelees)
	_actualiser_bandeau_equipe()
	_actualiser_les_gestes()
	# ⭐⭐⭐ LE BOUTON DE SORTIE DIT CE QU'IL VA FAIRE : sur la case entrée, une question va s'ouvrir — d'où
	# les points de suspension, comme pour « Gérer l'équipe… » ; partout ailleurs, on rentre au hub comme
	# avant, et l'info-bulle dit où aller pour avoir le choix (une raison, jamais un bouton muet).
	if btn_sortir != null:
		var entree := est_a_l_entree()
		btn_sortir.text = "Sortir du donjon…" if entree else "Retourner au Hub"
		btn_sortir.tooltip_text = (
			"" if entree
			else "Pour sortir l'équipe sur la carte, rejoignez la case d'entrée du donjon."
		)
	_dessiner_mini_carte()


func _couleur_case_carte(coord: Vector2i, cle_case: String) -> Color:
	var code := etage_actuel.get_code_case(coord)
	# Ce qu'une fouille a révélé se voit sur la carte, même dans un mur : sinon, à quoi bon ?
	if cle_case in GameState.cases_revelees:
		# Un piège désamorcé n'est plus un danger : la carte le dit (et le reste du jeu peut
		# l'oublier).
		if cle_case in GameState.pieges_desamorces:
			return Color.DIM_GRAY
		var couleur: Variant = Fouille.get_couleur_carte(_objet_cache(coord))
		if couleur != null:
			return couleur as Color
	# ⭐ UN PLACEABLE DÉCLARE SA COULEUR DE CARTE (voir FichePlaceable.couleur_carte) : c'est ainsi
	# qu'un autel, une stèle ou une porte dérobée DÉCOUVERTE se repère d'un coup d'œil. Un placeable
	# caché ne se montre qu'une fois révélé — exactement comme dans la vue.
	var placeable: FichePlaceable = CaseDonjon.get_placeable(etage_actuel.evenements_cases.get(coord, {}))
	if placeable != null and placeable.couleur_carte.a > 0.0:
		if not placeable.is_hidden or cle_case in GameState.cases_revelees:
			return placeable.couleur_carte
	if etage_actuel.est_mur(coord):
		return Color.DIM_GRAY
	elif code == "E":
		return Color.DODGER_BLUE
	elif code.begins_with("P"):
		return Color.SADDLE_BROWN
	elif code.begins_with("S") or code.begins_with("M"):
		return Color.MEDIUM_PURPLE
	elif code.begins_with("B") and not cle_case in GameState.boss_vaincus:
		return Color.CRIMSON
	elif code.begins_with("C") and not cle_case in GameState.coffres_ouverts:
		return Color.ORANGE
	elif code.begins_with("T"):
		return Color.CYAN
	return Color(0.18, 0.18, 0.20)


func _dessiner_mini_carte() -> void:
	if mini_carte == null or etage_actuel == null:
		return
	for c in mini_carte.get_children():
		mini_carte.remove_child(c)
		c.queue_free()
		
	var taille_radar := (RAYON_RADAR * 2) + 1
	mini_carte.columns = taille_radar
	
	for dy in range(-RAYON_RADAR, RAYON_RADAR + 1):
		for dx in range(-RAYON_RADAR, RAYON_RADAR + 1):
			var case := ColorRect.new()
			case.custom_minimum_size = Vector2(22, 22)
			case.mouse_filter = Control.MOUSE_FILTER_IGNORE
			
			var coord := pos_joueur + Vector2i(dx, dy)
			var cle_case := "%s:%d,%d" % [etage_actuel.id_etage, coord.x, coord.y]
			
			if coord == pos_joueur:
				case.color = Color.GOLD
			elif not cle_case in GameState.cases_explorees:
				case.color = Color(0.04, 0.04, 0.05)
			else:
				case.color = _couleur_case_carte(coord, cle_case)
				
			mini_carte.add_child(case)


func _on_mini_carte_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_ouvrir_carte_complete()


func _creer_popup_carte_complete() -> void:
	popup_carte_complete = AcceptDialog.new()
	popup_carte_complete.title = "Carte de l'étage"
	popup_carte_complete.ok_button_text = "Fermer"
	popup_carte_complete.always_on_top = true
	
	var center := CenterContainer.new()
	popup_carte_complete.add_child(center)
	
	grille_carte_complete = GridContainer.new()
	grille_carte_complete.add_theme_constant_override("h_separation", 1)
	grille_carte_complete.add_theme_constant_override("v_separation", 1)
	center.add_child(grille_carte_complete)
	
	add_child(popup_carte_complete)


func _ouvrir_carte_complete() -> void:
	if etage_actuel == null or grille_carte_complete == null:
		return
		
	for c in grille_carte_complete.get_children():
		grille_carte_complete.remove_child(c)
		c.queue_free()
		
	var largeur := etage_actuel.get_largeur()
	var hauteur := etage_actuel.get_hauteur()
	if largeur == 0 or hauteur == 0:
		return
		
	popup_carte_complete.title = "Carte : %s" % etage_actuel.nom_affiche
	grille_carte_complete.columns = largeur
	var taille_case := clampi(floori(520.0 / max(hauteur, largeur)), 10, 22)
	
	for y in range(hauteur):
		for x in range(largeur):
			var coord := Vector2i(x, y)
			var cle_case := "%s:%d,%d" % [etage_actuel.id_etage, x, y]
			var case := ColorRect.new()
			case.custom_minimum_size = Vector2(taille_case, taille_case)
			
			if coord == pos_joueur:
				case.color = Color.GOLD
			elif not cle_case in GameState.cases_explorees:
				case.color = Color(0.04, 0.04, 0.05)
			else:
				case.color = _couleur_case_carte(coord, cle_case)
				
			grille_carte_complete.add_child(case)
			
	popup_carte_complete.size = Vector2i.ZERO
	popup_carte_complete.popup_centered()


func _actualiser_bandeau_equipe() -> void:
	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres = GameState.equipe_active.membres
		
	for i in range(cartes_equipe.size()):
		var card := cartes_equipe[i]
		if i < membres.size() and membres[i] != null:
			card.visible = true
			if card.has_method("actualiser"):
				card.actualiser(membres[i], i + 1)
		else:
			card.visible = false

	# ⭐⭐⭐ LE BANDEAU DE LA PARTIE SE RAFRAÎCHIT ICI, AVEC LES VIGNETTES : c'est le seul endroit par lequel
	# passe tout ce qui change l'état de l'équipe (une fiche modifiée, un objet ramassé, un camp, un geste du
	# camp). L'or, les ressources et le nom de l'équipe active sont donc à jour dans le donjon comme ailleurs.
	if panneau_ressources != null:
		panneau_ressources.rafraichir()


func _on_carte_equipe_pressed(index_hero: int) -> void:
	if popup_fiche_perso == null or GameState.equipe_active == null:
		return
	var membres: Array[FicheEntite] = GameState.equipe_active.membres
	if index_hero < membres.size() and membres[index_hero] != null:
		popup_fiche_perso.ouvrir(membres[index_hero], false)


## ⭐⭐⭐ TOUT CE QUI S'ANNONCE S'AJOUTE AU JOURNAL (voir le journal du panneau) : la ligne du bas ne
## montrait que le dernier message, et le reste était perdu au suivant. C'est le geste du journal de la
## route (Worldmap._afficher_journal) : on garde l'historique, on l'écrit, et le défilement se remet en
## bas pour que la dernière ligne soit celle qu'on lit.
func _message(txt: String) -> void:
	if txt.strip_edges().is_empty():
		return
	journal_donjon.append(txt)
	_afficher_journal()


func _afficher_journal() -> void:
	if journal == null:
		return
	journal.text = (
		"\n".join(PackedStringArray(journal_donjon))
		if not journal_donjon.is_empty()
		else TEXTE_JOURNAL_VIDE
	)
	# ⚠️ Différé : la barre de défilement ne connaît sa nouvelle hauteur qu'après la mise en page.
	_mettre_le_journal_en_bas.call_deferred()


func _mettre_le_journal_en_bas() -> void:
	if defilement_journal != null:
		defilement_journal.scroll_vertical = int(defilement_journal.get_v_scroll_bar().max_value)


## Le détail d'un jet de dés (le « dé » d'un geste) : une ligne du journal, à la suite de son histoire.
func _note_jet(texte: String) -> void:
	if not texte.strip_edges().is_empty():
		_message(texte)


## L'horloge du donjon : sous terre aussi, les heures passent et la nuit tombe. La ligne
## dit aussi où en est l'équipe (voir Fatigue).
func _actualiser_horloge() -> void:
	if label_temps == null or GameState.temps == null:
		return
	var texte: String = GameState.temps.get_texte()
	# ⭐ Le palier du groupe, QUAND le système en a un : en d100 le nom est vide (voir Fatigue) et
	# l'horloge reste seule, sans tiret orphelin.
	var palier_du_groupe := GameState.get_nom_fatigue_equipe()
	if GameState.equipe_active != null and not palier_du_groupe.is_empty():
		texte += " — %s" % palier_du_groupe
	label_temps.text = texte


## Le coût en minutes d'un pas dans l'étage courant — la durée par défaut vient de GameConstants
## (MINUTES_PAR_PAS) ; un étage peut en décider autrement pour lui seul (DonjonEtage.minutes_par_pas).
func minutes_par_pas_etage() -> float:
	if etage_actuel == null or etage_actuel.minutes_par_pas <= 0.0:
		return GameConstants.MINUTES_PAR_PAS
	return etage_actuel.minutes_par_pas
