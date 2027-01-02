extends Control
## ==============================================================================
## MISE AU POINT DES COMBATS
## ==============================================================================
##
## Écran de DÉVELOPPEMENT, hors du parcours de jeu : essayer une ressource (monstre, capacité,
## arme) sans donjon ni sauvegarde, et équilibrer un groupe contre l'équipe. Il n'écrit rien dans
## la partie en cours (voir _mettre_de_cote / _restituer).
##
## Le choix des règles bascule `GameConstants.SYSTEME_DE_REGLES` (`static var`) le temps de
## l'essai ; un redémarrage remet la valeur du projet. Les deux systèmes ne se mélangent jamais :
## la liste des monstres se limite à celui que le CHEMIN DE LA FICHE nomme (« d20 », « d100 »), et
## tout `Resources/Monsters` est parcouru récursivement (voir _fichiers). L'indication entre
## parenthèses d'une entrée est son dossier IMMÉDIAT, ce qui distingue deux fiches homonymes.
## Charger une rencontre du classeur bascule seule sur son système.
##
## Une rencontre porte ses créatures, leurs quantités et leur distance : elle garnit les
## emplacements d'un coup. L'arène liste DEUX choses, dans les deux modes à plateau (TACTIQUE et
## STRATÉGIQUE) — elles ne se montrent plus qu'en CLASSIQUE seulement :
##   • la FICHE TERRAIN (`Resources/TerrainsCombat`, les deux modes) : elle charge ses données et sa
##     scène/image, sans aucun script — c'est un simple combat de test ;
##   • la MISSION (`.tres` de `DOSSIER_MISSIONS`, sous-dossiers compris) : elle lie sa fiche de
##     terrain (qui contient tout le champ de bataille) et ajoute ce qu'elle a écrit — camps,
##     objectif, événements (`script_de_mission`).
## Le mode d'une fiche terrain ou d'une mission qui en porte une s'impose : la mission ou la fiche
## décident de la grille (hexagonale en TACTIQUE, carrée en STRATÉGIQUE).
##
## Le mode vient de la configuration, que l'arène ANNONCE (voir `_appliquer_le_mode`) : plafonds du
## jeu en classique (`GameConstants.PLAFOND_DE_MONSTRES`, `PLAFOND_DE_LA_TROUPE`), quantités LIBRES
## dans les deux modes à plateau, partant de six par camp ou de ce que la fiche terrain peint. Le mode
## posé pour un essai n'est écrit qu'EN MÉMOIRE et rendu en quittant l'arène (_mettre_de_cote
## / _restituer).
##
## Le combat se joue SANS attaque surprise (essai reproductible) et la fuite reste possible ; à la
## fin on revient ici. Un essai ne doit JAMAIS s'enregistrer dans la partie : le combat de victoire
## sauvegarde tout seul (voir combat.gd), la cible est donc neutralisée le temps de l'essai.

const DOSSIER_JOUEURS := "res://Resources/Characters"
const DOSSIER_MONSTRES := "res://Resources/Monsters"
const DOSSIER_RENCONTRES := "res://Resources/Encounters"
## Dossier des `FicheMission` listées par l'arène. Absent ou vide, le sélecteur n'offre que « — aucune — ».
const DOSSIER_MISSIONS := "res://Resources/Missions"
## Borne de WIDGET des deux compteurs, pas un plafond de jeu : un `SpinBox` refuse de fonctionner
## sans `max_value`. Assez grand pour tout ce qu'une carte peut porter.
const EMPLACEMENTS_SANS_MAXI: int = 999
## Nombre d'emplacements quand la fiche terrain ne dit rien : point de départ d'un essai sans terrain, six
## par camp.
const EMPLACEMENTS_SANS_TERRAIN: int = 6
const AUCUN := "COMMON_AUCUN_TIRET_TEXT"

## Ce que l'essai met de côté (et rend au retour) : la partie en cours ne doit pas bouger.
static var _slot_mis_de_cote: Variant = null
static var _equipe_mise_de_cote: PartyData = null
static var _equipe_d_essai: PartyData = null
## Système de règles de la PARTIE, mis de côté : le sélecteur de l'arène l'écrit pour ses essais
## (voir _sur_systeme_change), la partie ne doit pas en sortir changée.
static var _systeme_mis_de_cote: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES
## Un essai est en cours : la partie est mise de côté et c'est _restituer, au RETOUR du combat, qui la
## lui rend. SEUL témoin qui distingue « quitter l'arène pour le hub » (rendre son système à la
## partie) de « partir lancer l'essai » (le lui laisser).
##
## Ne JAMAIS prendre « l'équipe mise de côté n'est pas nulle » pour ce témoin : une partie SANS équipe
## active met `null` de côté, et _exit_tree rendrait alors son système à la partie pendant le
## changement de scène — le combat s'ouvrirait en d20 quel que soit le mode choisi.
static var _essai_en_cours: bool = false
## Ce que l'arène se rappelle d'un passage à l'autre (voir la section 7) : le système, la rencontre, et
## par emplacement sa fiche, sa quantité, sa distance et son niveau. Comme le reste de ce bloc, ce
## n'est PAS de la partie.
static var _memoire: Dictionary = {}

var _choix_systeme: OptionButton
## Mode de la configuration testée, ANNONCÉ ici avec ses deux plafonds d'unités : il se dit dans
## Resources/Configuration (voir `_appliquer_le_mode`).
var _etiquette_mode: Label
## Le mode de la configuration tel qu'il était AVANT l'essai : c'est lui qu'on rend.
var _mode_mis_de_cote: int = -1
## Mission que joue l'essai, ou « — aucune — » : les `.tres` trouvés dans `DOSSIER_MISSIONS`.
## `PackedStringArray`, parce que c'est ce que `GameConstants.fichiers_de` rend : un `Array[String]`
## refuserait l'affectation.
var _choix_mission: OptionButton
var _missions: PackedStringArray = PackedStringArray()
## FICHE TERRAIN de l'essai : une `FicheTerrainCombat` du catalogue `TerrainsDeCombat` — les deux modes,
## stratégique (grille carrée) et tactique (grille hexagonale). Choisie, elle charge ses données et sa
## scène/image SANS aucun script : c'est un simple combat de test ; son mode s'impose et ses deux camps
## se PRÉ-REMPLISSENT dans les rangées, à régler avant d'essayer (`CarteStrategique.mission_de`).
var _choix_terrain: OptionButton
var _terrains: PackedStringArray = PackedStringArray()
## LE CATALOGUE DES FICHES TERRAIN, LU UNE FOIS ET GARDÉ : `_remplir_terrains` est rejoué à chaque changement de
## mode, et relire `TerrainsDeCombat.get_tous` sans aucune référence vivante rechargeait les `.tres` (et leur scène
## peinte) depuis le disque — 1,3 seconde par bascule de mode. Le dossier lu est retenu pour qu'un essai qui
## redirige `TerrainsDeCombat.dossier` reparte bien de son propre catalogue.
var _catalogue_terrains: Array[FicheTerrainCombat] = []
var _catalogue_terrains_dossier: String = ""
## LES MISSIONS DÉJÀ LUES, par leur chemin : `_remplir_missions` les relit à chaque changement de mode ; sans cette
## référence, chaque `load` relisait le `.tres` et ses données depuis le disque.
var _missions_lues: Dictionary = {}
## Chemin de la fiche terrain choisie, gardé pour survivre à une reconstruction d'écran : `_tout_rebatir`
## démonte la liste des fiches, une sélection dans un `OptionButton` serait perdue au premier
## changement d'emplacement. La mission voyage dans `_memoire`, la fiche terrain tient ici.
var _terrain_choisi: String = ""
## La fiche terrain vient d'être choisie, elle a la parole une fois : sans ce drapeau, le pré-remplissage
## était écrasé par la reprise du dernier essai à la reconstruction qui suit le choix.
var _terrain_a_preter: bool = false
## Fiche terrain déjà lue, gardée avec son chemin : `_la_mission_du_terrain` est appelée plusieurs fois par
## reconstruction d'écran (plafonds, listes, pré-remplissage), une instanciation par appel sinon.
## Changer de fiche change le chemin donc relit ; une fiche réenregistrée demande de rouvrir l'arène.
var _terrain_lu: String = ""
var _mission_du_terrain: FicheMission = null
## Nombre d'emplacements de cet essai, pour les deux camps : part de ce que le mode propose (voir
## `_remplir_l_ecran`), puis se règle avec les deux compteurs — qui ne se montrent PAS en classique,
## le mode des plafonds du jeu (voir `_appliquer_le_mode`).
var _spin_joueurs: SpinBox
var _spin_monstres: SpinBox
var _nb_joueurs: int = 0
var _nb_monstres: int = 0
## Titres et listes des deux sélecteurs que le mode CLASSIQUE fait disparaître : un titre et sa liste vont
## ensemble, en cacher un seul laisserait « MISSION » suivi du vide.
var _titre_mission: Label
var _titre_terrain: Label
## Libellé d'une fiche, appris UNE fois par chemin : charger la fiche pour lire son nom coûtait, le
## dossier des monstres en compte un millier. Une fiche ajoutée demande de rouvrir l'arène, comme
## pour la fiche terrain lue (voir `_terrain_lu`).
var _libelles: Dictionary = {}
var _choix_table: OptionButton
var _choix_entree: OptionButton
var _choix_joueur: Array[OptionButton] = []
var _choix_monstre: Array[OptionButton] = []
var _quantites: Array[SpinBox] = []
var _distances: Array[OptionButton] = []
## Le NOMBRE de chaque rangée de la troupe, dans les DEUX modes à plateau (il se cache en classique) :
##   • en TACTIQUE, combien de créatures du même modèle tiennent sous un même pion — écrit sur la
##     copie engagée par `_joueurs_choisis` (`FicheEntite.nombre_dans_l_unite`) ;
##   • en STRATÉGIQUE, combien d'UNITÉS INDIVIDUELLES la rangée engage : chacune sa copie, son corps
##     sur le plateau et son tour, exactement comme la quantité d'un groupe ennemi.
## Une rangée à 1 reste une créature seule dans les deux cas.
var _nombres_joueur: Array[SpinBox] = []
## Le libellé « Nb » qui précède chaque compteur de la troupe : il se cache en mode classique, avec
## son compteur (voir `_appliquer_le_mode`).
var _etiquettes_nombre_joueur: Array[Label] = []
## Le MODE que l'essai joue quand l'arène s'écarte de la configuration : « selon la configuration »
## (la valeur -1) ou l'un des trois modes. C'est le seul moyen d'essayer le combat d'armée (mode
## TACTIQUE) sans éditer un `.tres`.
var _choix_mode: OptionButton
## Le NIVEAU auquel l'arène fait monter chaque combattant (voir _selecteur_de_niveau) : un héros
## comme un monstre, ce qui permet de regarder la variante « niveau 12 » du même profil.
var _niveaux_joueur: Array[SpinBox] = []
var _niveaux_monstre: Array[SpinBox] = []
var _message: Label
## Couleur que la carte donne à chaque rangée, avec le chemin du modèle qui l'a portée : l'arène
## remplit ses emplacements PAR CHEMIN (`_preter_le_terrain`), la palette de l'unité de la carte se
## perdrait sinon. `_fiche_preparee` l'écrit sur la copie que l'essai engagera, et seulement si la
## rangée porte encore ce modèle.
var _palette_des_rangees: Dictionary = {}
var _tables: Array[FicheRencontre] = []
## Modèles préparés, par emplacement (« j0 »…« j5 » pour l'équipe, « m0 »…« m4 » pour les monstres) :
## la COPIE d'une fiche que l'ATELIER règle et que l'essai engage ensuite. Voir _fiche_preparee ; vie
## dans la mémoire de l'arène, comme les autres choix.
var _prepares: Dictionary = {}


## La fiche de personnage, la même que celle du donjon et du combat : lecture seule ici, sauf les
## boutons de montée et de choix des capacités, actifs sur la fiche préparée réelle (voir
## `_sur_fiche_choisie` et `PopupFichePerso.mode_progression_seule`).
var popup_fiche_perso: PopupFichePerso = null

## L'ATELIER : règle la fiche d'un emplacement — objets, sac, capacités avec leur coût et leurs
## usages, dissimulation — sans écrire de fichier (voir EditeurCombattant). Un seul écran pour tous
## les emplacements : il suit la fiche qu'on lui donne.
var atelier: EditeurCombattant = null

## LA PRÉPARATION DES SORTS DE L'ARÈNE : la même popup que l'auberge et la taverne, ouverte sur les
## fiches PRÉPARÉES des emplacements de gauche. Elle n'écrit que sur ces copies d'essai, jamais dans
## la partie ni dans les fichiers.
var popup_preparation: PopupPreparationSorts = null
## Les deux gestes de préparation : préparer les sorts (popup partagée) et se reposer pour appliquer
## la liste préparée (mémoriser), uniquement pour les fiches préparées de l'arène.
var btn_preparer_sorts: Button = null
var btn_reposer: Button = null


func _ready() -> void:
	# Retour d'un essai (le combat renvoie ici) : la partie retrouve ce que l'essai lui avait
	# emprunté, puis l'écran se rebâtit — le sélecteur suit le système rendu (voir
	# _remplir_systemes). C'est _essai_en_cours qui le dit, jamais l'équipe mise de côté.
	if _essai_en_cours:
		# Une reprise REBÂTIT l'écran, donc touche les sélecteurs, dont les gestionnaires ÉCRIVENT la
		# mémoire : sans ce drapeau, la reprise effaçait les choix qu'elle venait reprendre (voir
		# memoriser_les_choix).
		_reprise_a_faire = true
		_restituer()
	else:
		# Entrée dans l'arène : mettre le système de la partie de côté avant que le sélecteur (ou
		# le lancement) ne l'écrive — c'est le seul moment où il est intact.
		_systeme_mis_de_cote = GameState.systeme_de_regles
		_configuration_mise_de_cote = ConfigurationPartie.active
	# Nombre d'emplacements lu AVANT de bâtir, ce sont les rangées de l'écran. Zéro = « le mode décide »
	# (arène fraîche) ; sinon le nombre du dernier essai.
	_nb_joueurs = int(_memoire.get("nb_joueurs", 0))
	_nb_monstres = int(_memoire.get("nb_monstres", 0))
	_remplir_l_ecran()
	# Reprise finie : la mémoire peut de nouveau s'écrire (voir _reprise_a_faire).
	_reprise_a_faire = false


## ==============================================================================
## 1. L'INTERFACE
## ==============================================================================

func _exit_tree() -> void:
	# Pas d'écriture de la mémoire en partant LANCER un essai : la sortie rebâtit l'écran et écraserait
	# les choix retenus par `preparer_l_essai` avec `terrain = ""` et des rangées vides. Rentrer au hub,
	# lui, laisse l'écran tel quel. `_essai_en_cours` dit laquelle des deux sorties c'est.
	if not _essai_en_cours:
		memoriser_les_choix()
	# Quitter l'arène pour de bon rend son système à la partie — sauf en partant lancer un essai, où
	# c'est _restituer, au retour du combat, qui le rendra.
	if not _essai_en_cours:
		GameState.systeme_de_regles = _systeme_mis_de_cote
		# La configuration aussi : l'arène applique celle qu'elle teste (`appliquer`), elle rend donc la
		# sienne à la partie.
		ConfigurationPartie.active = _configuration_mise_de_cote


func _construire_interface() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var fond := ColorRect.new()
	fond.color = Color(0.07, 0.07, 0.10)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		marge.add_theme_constant_override(cote, 14)
	add_child(marge)

	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 28)
	marge.add_child(colonnes)

	# Colonne de gauche resserrée : une colonne coûte la SOMME de ses contrôles (numéro + liste + Fiche +
	# Préparer + niveau + nombre), ce minimum suit donc les largeurs de la liste (voir _liste).
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size = Vector2(700, 0)
	gauche.add_theme_constant_override("separation", 4)
	colonnes.add_child(gauche)

	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 4)
	colonnes.add_child(droite)

	_titre(gauche, Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_CONFIGURATION_SYSTEM"))
	_choix_systeme = _liste(gauche, 250.0)

	# MODE DE L'ESSAI : celui de la configuration par défaut, ou l'un des trois choisi ici pour un
	# essai (le combat d'armée du mode TACTIQUE se teste par cette liste).
	_titre(gauche, Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_MODE_ESSAI"))
	_choix_mode = _liste(gauche, 430.0)
	_choix_mode.add_item(Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_SELON_CONFIGURATION"))
	_choix_mode.set_item_metadata(0, -1)
	for mode in [
		GameConstants.ModeDeCombat.CLASSIQUE,
		GameConstants.ModeDeCombat.TACTIQUE,
		GameConstants.ModeDeCombat.STRATEGIQUE,
	]:
		_choix_mode.add_item(GameConstants.nom_du_mode(mode))
		_choix_mode.set_item_metadata(_choix_mode.item_count - 1, mode)
	_choix_mode.selected = 0

	# Mode de la configuration, affiché avec ses deux plafonds d'unités.
	_etiquette_mode = Label.new()
	_etiquette_mode.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiquette_mode.custom_minimum_size = Vector2(430, 0)
	_etiquette_mode.add_theme_color_override("font_color", Color(0.62, 0.82, 1.0))
	gauche.add_child(_etiquette_mode)

	# Mission de l'essai : « — aucune — » pour un essai ordinaire, sinon l'essai joue la mission — sa
	# fiche de terrain, ses deux camps, son objectif et ses événements (voir `_la_mission_choisie`).
	_titre_mission = _titre(gauche, Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_MISSION_APPORTE"))
	_choix_mission = _liste(gauche, 430.0)

	# Fiche terrain : une `FicheTerrainCombat` des deux modes, avec ses données et sa scène/image. Choisie,
	# elle décide du NOMBRE d'emplacements des deux camps — et c'est un combat de test SANS script.
	_titre_terrain = _titre(gauche, Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_CARTE_DONNE"))
	_choix_terrain = _liste(gauche, 430.0)

	_titre(gauche, Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_RENCONTRE_GARNIT"))
	var ligne_rencontre := HBoxContainer.new()
	ligne_rencontre.add_theme_constant_override("separation", 6)
	gauche.add_child(ligne_rencontre)
	_choix_table = _liste(ligne_rencontre, 345.0)
	_choix_entree = _liste(ligne_rencontre, 455.0)

	# Rangées de l'équipe et leur compteur, MASQUÉ EN CLASSIQUE (voir `_appliquer_le_mode`) : ce mode
	# applique les plafonds du JEU (six héros, cinq monstres), il n'y a rien à y régler. Ailleurs le
	# réglage est LIBRE et part de six par camp ou de ce que la carte peint. Une rangée laissée sur
	# « — aucun — » ne compte pas : le plafond est un maximum, jamais une obligation.
	var titre_equipe := HBoxContainer.new()
	titre_equipe.add_theme_constant_override("separation", 8)
	gauche.add_child(titre_equipe)
	var mot_equipe := Label.new()
	mot_equipe.text = Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_EQUIPE")
	titre_equipe.add_child(mot_equipe)
	_spin_joueurs = SpinBox.new()
	_spin_joueurs.max_value = EMPLACEMENTS_SANS_MAXI
	_spin_joueurs.value = _nb_joueurs
	_spin_joueurs.custom_minimum_size = Vector2(90, 0)
	titre_equipe.add_child(_spin_joueurs)

	for i in range(_nb_joueurs):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		gauche.add_child(ligne)
		var numero := Label.new()
		numero.text = "%d." % (i + 1)
		numero.custom_minimum_size = Vector2(18, 0)
		ligne.add_child(numero)
		var liste := _liste(ligne, 330.0)
		_choix_joueur.append(liste)
		_bouton_fiche(ligne, liste)
		_bouton_atelier(ligne, liste)
		_niveaux_joueur.append(_selecteur_de_niveau(ligne))
		# LA CASE « NOMBRE » : combien de créatures de cette fiche sous le même pion (tactique) ou en
		# unités individuelles (stratégique). Le libellé et le compteur se cachent en classique.
		var etiquette_nombre := Label.new()
		etiquette_nombre.text = Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_NB")
		etiquette_nombre.custom_minimum_size = Vector2(26, 0)
		etiquette_nombre.tooltip_text = Traduction.texte(
			"DEBUG_COMBAT_INTERFACE_TIP"
		)
		ligne.add_child(etiquette_nombre)
		_etiquettes_nombre_joueur.append(etiquette_nombre)
		var nombre := SpinBox.new()
		nombre.min_value = 1
		nombre.max_value = GameConstants.MAX_UNIT_SIZE
		nombre.value = 1
		nombre.custom_minimum_size = Vector2(62, 0)
		nombre.tooltip_text = Traduction.texte(
			"DEBUG_COMBAT_INTERFACE_TIP"
		)
		ligne.add_child(nombre)
		_nombres_joueur.append(nombre)

	# La préparation des sorts de l'arène : elle agit sur les fiches PRÉPARÉES de la colonne de gauche
	# (les copies d'essai, jamais la partie). Le repos applique la liste préparée et rend les emplacements,
	# exactement comme un camp de fortune, mais uniquement dans l'arène.
	var ligne_sorts := HBoxContainer.new()
	ligne_sorts.add_theme_constant_override("separation", 8)
	gauche.add_child(ligne_sorts)
	var mot_sorts := Label.new()
	mot_sorts.text = Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_SORTS_ARENE")
	ligne_sorts.add_child(mot_sorts)
	btn_preparer_sorts = Button.new()
	btn_preparer_sorts.name = "BtnPreparerSorts"
	btn_preparer_sorts.text = Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_PREPARER_SORTS")
	btn_preparer_sorts.focus_mode = Control.FOCUS_NONE
	btn_preparer_sorts.tooltip_text = Traduction.texte(
		"DEBUG_COMBAT_INTERFACE_TIP_CHOISIR_SORTS"
	)
	btn_preparer_sorts.pressed.connect(_sur_bouton_preparation_sorts)
	ligne_sorts.add_child(btn_preparer_sorts)
	btn_reposer = Button.new()
	btn_reposer.name = "BtnReposArene"
	btn_reposer.text = Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_REPOSER_MEMORISER")
	btn_reposer.focus_mode = Control.FOCUS_NONE
	btn_reposer.tooltip_text = Traduction.texte(
		"DEBUG_COMBAT_INTERFACE_TIP_APPLIQUER_LISTE"
	)
	btn_reposer.pressed.connect(_sur_bouton_repos)
	ligne_sorts.add_child(btn_reposer)

	# Même chose pour les monstres, l'autre camp (voir le commentaire de l'ÉQUIPE, plus haut).
	var titre_monstres := HBoxContainer.new()
	titre_monstres.add_theme_constant_override("separation", 8)
	droite.add_child(titre_monstres)
	var mot_monstres := Label.new()
	mot_monstres.text = Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_MONSTRES")
	titre_monstres.add_child(mot_monstres)
	_spin_monstres = SpinBox.new()
	_spin_monstres.max_value = EMPLACEMENTS_SANS_MAXI
	_spin_monstres.value = _nb_monstres
	_spin_monstres.custom_minimum_size = Vector2(90, 0)
	titre_monstres.add_child(_spin_monstres)

	for i in range(_nb_monstres):
		_ligne_monstre(droite, i)

	droite.add_child(HSeparator.new())
	var lancer := Button.new()
	lancer.text = Traduction.texte("DEBUG_COMBAT_INTERFACE_TEXT_LANCER_COMBAT")
	lancer.custom_minimum_size = Vector2(0, 40)
	lancer.pressed.connect(_lancer)
	droite.add_child(lancer)

	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(540, 0)
	_message.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	droite.add_child(_message)

	_choix_systeme.item_selected.connect(_sur_systeme_change)
	_choix_mode.item_selected.connect(_sur_mode_change)
	_choix_table.item_selected.connect(_sur_table_choisie)
	_choix_entree.item_selected.connect(_sur_entree_choisie)
	# Les compteurs rebâtissent les rangées ; la mission aussi, parce qu'elle impose sa fiche de terrain
	# (mode, camps, pré-remplissage).
	_spin_joueurs.value_changed.connect(_sur_nombre_change)
	_spin_monstres.value_changed.connect(_sur_nombre_change)
	_choix_mission.item_selected.connect(_sur_mission_change)
	# La fiche terrain rebâtit aussi : elle change le NOMBRE d'emplacements, donc les rangées.
	_choix_terrain.item_selected.connect(_sur_terrain_change)

	# Fiche de personnage en lecture seule, la même scène que le donjon et le combat : elle suit le
	# système choisi (CA et Attaque en d20 ; Att/Mag/Déf/Mdf et TP en d100). Elle ne s'ouvre que par
	# le bouton « Fiche » d'un emplacement, jamais par un choix dans une liste.
	popup_fiche_perso = preload("res://Scenes/Hub/popup_fiche_perso.tscn").instantiate() as PopupFichePerso
	popup_fiche_perso.name = "PopupFichePerso"
	add_child(popup_fiche_perso)

	# L'atelier, posé une fois pour toutes : il s'ouvre depuis le bouton « Préparer » de chaque
	# emplacement, le même écran sert à tous.
	atelier = preload("res://Scenes/Debug/editeur_combattant.tscn").instantiate() as EditeurCombattant
	atelier.name = "Atelier"
	add_child(atelier)

	# La popup partagée de préparation des sorts (celle de l'auberge, de la taverne et du camp) : elle
	# couvre l'arène quand on l'ouvre, et ne travaille que sur les fiches préparées de l'essai.
	popup_preparation = preload("res://Scenes/Commun/popup_preparation_sort.tscn").instantiate() as PopupPreparationSorts
	popup_preparation.name = "PopupPreparationSorts"
	popup_preparation.z_index = 110
	add_child(popup_preparation)


## Un bouton « Fiche » à côté d'un sélecteur : ouvre la fiche de ce qui est choisi À VOLONTÉ.
## Changer le sélecteur de système rebâtit la fiche sans la rouvrir, d'où ce bouton.
func _bouton_fiche(parent: Node, liste: OptionButton) -> Button:
	var bouton := Button.new()
	bouton.text = Traduction.texte("DEBUG_COMBAT_BOUTON_FICHE_TEXT")
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(58, 0)
	bouton.tooltip_text = Traduction.texte("DEBUG_COMBAT_BOUTON_FICHE_TIP")
	bouton.pressed.connect(_sur_bouton_fiche.bind(liste))
	parent.add_child(bouton)
	return bouton


func _sur_bouton_fiche(liste: OptionButton) -> void:
	_sur_fiche_choisie(liste.selected, liste)


## Le bouton de l'ATELIER, à côté de « Fiche » : règle la fiche de l'emplacement (objets, sac,
## capacités et leur coût, dissimulation) — c'est cette fiche préparée que l'essai engagera.
func _bouton_atelier(parent: Node, liste: OptionButton) -> Button:
	var bouton := Button.new()
	bouton.text = Traduction.texte("DEBUG_COMBAT_BOUTON_ATELIER_TEXT")
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(76, 0)
	bouton.tooltip_text = Traduction.texte("DEBUG_COMBAT_BOUTON_ATELIER_TIP")
	bouton.pressed.connect(_sur_bouton_atelier.bind(liste))
	parent.add_child(bouton)
	return bouton


func _sur_bouton_atelier(liste: OptionButton) -> void:
	if atelier == null:
		return
	var fiche := _fiche_preparee(liste)
	if fiche == null:
		_message.text = Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_ATELIER_TEXT_CHOISISSEZ_ABORD")
		return
	atelier.ouvrir(fiche, Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_ATELIER_TEXT_ATELIER_EMPLACEMENT") % [
		fiche.nom,
		Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_ATELIER_TEXT_EQUIPE")
		if _cle_de_la_ligne(liste).begins_with("j")
		else Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_ATELIER_TEXT_MONSTRES"),
		int(_cle_de_la_ligne(liste).substr(1)) + 1
	])


## Les fiches PRÉPARÉES des emplacements de gauche qui partent à l'essai : celles que la préparation
## des sorts et le repos de l'arène modifient. Une rangée laissée sur « — aucun — » ne compte pas.
func _fiches_preparees_des_joueurs() -> Array[FicheEntite]:
	var fiches: Array[FicheEntite] = []
	for i in range(mini(_choix_joueur.size(), _nb_joueurs)):
		var preparee := _fiche_preparee(_choix_joueur[i])
		if preparee != null:
			fiches.append(preparee)
	return fiches


## « Préparer les sorts » de l'arène : ouvre la popup partagée sur les fiches préparées de gauche.
## Elle n'écrit que la liste À VENIR des copies d'essai (FicheEntite.memoriser / oublier) ; le repos
## restant le seul moment où elle s'applique, comme dans le jeu.
func _sur_bouton_preparation_sorts() -> void:
	if popup_preparation == null:
		return
	var fiches := _fiches_preparees_des_joueurs()
	if fiches.is_empty():
		_message.text = Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_PREPARATION_SORTS_TEXT_EMPTY")
		return
	if not popup_preparation.ouvrir(fiches, Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_PREPARATION_SORTS_TEXT_ARENE_MISE")):
		_message.text = Traduction.texte(
			"DEBUG_COMBAT_SUR_BOUTON_PREPARATION_SORTS_TEXT_PERSONNE_PREPARER"
		)
		return
	_message.text = Traduction.texte(
		"DEBUG_COMBAT_SUR_BOUTON_PREPARATION_SORTS_TEXT_PREPARATION_SORTS"
	)


## « Se reposer (mémoriser) » : le camp de fortune du jeu (Repos.reposer), passé sur les fiches
## préparées de gauche. Il applique la liste préparée, rend les emplacements de sorts, les réserves et
## les usages — uniquement pour l'essai, rien n'est sauvegardé.
func _sur_bouton_repos() -> void:
	var fiches := _fiches_preparees_des_joueurs()
	if fiches.is_empty():
		_message.text = Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_PREPARATION_SORTS_TEXT_EMPTY")
		return
	var resultat := Repos.reposer(QualiteRepos.camp(), fiches, 0)
	if not bool(resultat.get("succes", false)):
		_message.text = str(resultat.get("message", ""))
		return
	var morceaux := PackedStringArray()
	morceaux.append(Traduction.texte(
		"DEBUG_COMBAT_SUR_BOUTON_REPOS_TEXT_REPOS_ARENE"
	))
	for ligne in resultat.get("logs", []):
		morceaux.append(str(ligne))
	_message.text = "\n".join(morceaux)
	if popup_preparation != null and popup_preparation.visible:
		popup_preparation.ouvrir(fiches, Traduction.texte("DEBUG_COMBAT_SUR_BOUTON_PREPARATION_SORTS_TEXT_ARENE_MISE"))


## La fiche que l'essai engagera, et que l'atelier règle : construite UNE fois par ligne (copie du
## modèle montée au niveau demandé, jamais la ressource elle-même), puis gardée dans la mémoire de
## l'arène.
##
## Elle se REBÂTIT dès que la ligne change de FICHE — un modèle préparé ne doit pas survivre à un
## autre choix, sinon l'emplacement engagerait quelqu'un d'autre que ce qu'on y lit. Quand la ligne
## change de NIVEAU, elle garde en revanche sa préparation : voir plus bas.
func _fiche_preparee(liste: OptionButton) -> FicheEntite:
	var cle := _cle_de_la_ligne(liste)
	if cle.is_empty() or liste == null or liste.selected < 0:
		return null
	var chemin: String = str(liste.get_item_metadata(liste.selected))
	if chemin.is_empty():
		return null
	var niveau := _niveau_de(liste)
	var memoire: Dictionary = _prepares.get(cle, {})
	var deja: FicheEntite = memoire.get("fiche")
	var meme_fiche := deja != null and str(memoire.get("chemin", "")) == chemin
	var niveau_precedent := int(memoire.get("niveau", 0))
	if meme_fiche and niveau_precedent == niveau:
		return deja

	# Le NIVEAU change, la préparation reste. Le niveau qui MONTE s'applique à la copie DÉJÀ PRÉPARÉE,
	# qui garde donc équipement, capacités, états et dissimulation. Le niveau qui REDESCEND oblige à
	# repartir du modèle — le moteur ne sait pas défaire une montée (FicheEntite.passer_au_niveau ne
	# descend jamais) — et _rejouer_la_preparation() reporte alors ce que l'atelier avait réglé.
	if meme_fiche and niveau > niveau_precedent:
		deja.passer_au_niveau(niveau)
		# Le maximum de PV a bougé avec le niveau : la copie arrive PLEINE (voir
		# FicheEntite.arriver_plein).
		deja.arriver_plein()
		_prepares[cle] = { "fiche": deja, "chemin": chemin, "niveau": niveau }
		return deja

	var modele: FicheEntite = load(chemin)
	if modele == null:
		return null
	# Un essai ne salit pas la ressource : c'est la COPIE qui monte de niveau, comme partout ailleurs
	# dans cet écran. Un monstre garde son profil et grandit dans sa CLASSE DE MONSTRE.
	var fiche: FicheEntite = modele.duplicate(true)
	fiche.passer_au_niveau(niveau)
	if meme_fiche:
		_rejouer_la_preparation(deja, fiche)
	# Le modèle est un INSTANTANÉ : le maximum de PV se lit au niveau demandé (voir
	# FicheEntite.arriver_plein), sinon la copie garde les PV écrits dans le .tres.
	fiche.arriver_plein()
	# Couleur donnée par la carte (voir `_preter_le_terrain` et `_palette_des_rangees`) : écrite sur la
	# COPIE, et seulement si la rangée porte encore le modèle que la carte lui a donné.
	var donnee_par_la_carte: Dictionary = _palette_des_rangees.get(cle, {})
	if int(donnee_par_la_carte.get("palette", 0)) > 0 \
			and str(donnee_par_la_carte.get("chemin", "")) == chemin:
		fiche.palette = int(donnee_par_la_carte["palette"])
	_prepares[cle] = { "fiche": fiche, "chemin": chemin, "niveau": niveau }
	return fiche


## Reporte une préparation sur une copie neuve, quand la copie préparée ne peut pas être gardée : le
## niveau REDESCEND (voir _fiche_preparee) et il faut repartir du modèle.
##
## Ce qui est reporté est ce que l'atelier sait régler (voir editeur_combattant.gd) :
##   • le sac et l'équipement ;
##   • les capacités INNÉES et leurs surcharges de PORTEUR (coût, usages, marque d'attaque de base) ;
##   • les états en cours ;
##   • la dissimulation ;
##   • la chance de l'IA (`ai_bit`) et les poids de ses pouvoirs (`ai_block`).
## Le reste — PV, caractéristiques, tables de classe, réserves, capacités apprises — vient de la
## MONTÉE DE NIVEAU : le recopier serait une faute. Une pièce que le niveau neuf ne permet plus est
## REFUSÉE par les règles, et l'écran le dit.
func _rejouer_la_preparation(source: FicheEntite, cible: FicheEntite) -> void:
	if source == null or cible == null:
		return
	var refuses := PackedStringArray()
	# 1. Le SAC d'abord, l'équipement ensuite : equiper_item() retire l'objet du sac.
	cible.inventaire.assign(source.inventaire)
	for slot in source.equipement.keys():
		var objet: FicheItem = source.equipement.get(slot)
		if objet == null:
			continue
		var pose := cible.equiper_item(objet)
		if not bool(pose.get("succes", false)):
			refuses.append(objet.get_nom_affiche())
	# 2. Les capacités, et les surcharges qui valent POUR CE PORTEUR.
	# Les capacités issues d'un CHOIX DE MONTÉE (voir PopupFichePerso.mode_progression_seule) ne
	# sont PAS reportées : quand le niveau redescend, les choix précédents sont annulés et se
	# refont au nouveau niveau. Celles posées par l'atelier restent reportées.
	var choisies: Array = source.get_meta(&"capacites_choisies_par_montee", [])
	var ids_choisis: PackedStringArray = PackedStringArray()
	for element in choisies:
		ids_choisis.append(str(element))
	for capacite in source.capacites_innées:
		if capacite == null:
			continue
		if ids_choisis.has(capacite.get_identifiant()) or ids_choisis.has(capacite.id):
			continue
		if not cible.capacites_innées.has(capacite):
			cible.capacites_innées.append(capacite)
	cible.cout_capacites = source.cout_capacites.duplicate()
	cible.usages_max_capacites = source.usages_max_capacites.duplicate()
	cible.attaque_de_base_capacites = source.attaque_de_base_capacites.duplicate()
	for identifiant in ids_choisis:
		cible.cout_capacites.erase(identifiant)
		cible.usages_max_capacites.erase(identifiant)
		cible.attaque_de_base_capacites.erase(identifiant)
	# 3. Les états, posés par le même chemin qu'une partie : l'immunité d'une race s'y applique aussi.
	for id: String in source.get_statuts_actifs():
		cible.appliquer_statut(id)
	# 4. La dissimulation et la chance de l'IA : champs NUS de la fiche, recopiés tels quels (leur
	# total se recalcule). Les poids de l'IA sont une TABLE : copie PROFONDE.
	cible.dissimulation = source.dissimulation
	cible.ai_bit = source.ai_bit
	cible.ai_block = source.ai_block.duplicate(true)
	if not refuses.is_empty():
		_message.text = Traduction.texte("DEBUG_COMBAT_REJOUER_LA_PREPARATION_TEXT") % ", ".join(refuses)


## La clé d'un emplacement dans la mémoire de l'arène — « j0 »…« j5 » pour l'équipe, « m0 »…« m4 »
## pour les monstres : c'est le tableau de sélecteurs qui le dit, comme dans _niveau_de.
func _cle_de_la_ligne(liste: OptionButton) -> String:
	var index := _choix_joueur.find(liste)
	if index >= 0:
		return "j%d" % index
	index = _choix_monstre.find(liste)
	if index >= 0:
		return "m%d" % index
	return ""


## Ouvre la fiche de personnage de ce qui est choisi dans un emplacement, en LECTURE SEULE comme en
## combat ; une entrée « aucun » ne fait rien.
##
## Ouvre LA FICHE PRÉPARÉE (voir _fiche_preparee), celle que l'essai engagera : l'atelier et la fiche
## parlent du MÊME combattant. La fiche reste en LECTURE SEULE (rien de l'équipement ni du sac ne
## s'y règle), sauf les boutons de MONTÉE DE NIVEAU et de CHOIX DES CAPACITÉS : eux travaillent sur
## la fiche préparée RÉELLE, pour que les choix du spinbox « Niv » se tranchent ici et arrivent
## jusqu'à l'essai. Baisser le niveau repart du modèle et refait les choix (voir
## _rejouer_la_preparation).
func _sur_fiche_choisie(_index: int, liste: OptionButton) -> void:
	if popup_fiche_perso == null:
		return
	var preparee := _fiche_preparee(liste)
	if preparee == null:
		return
	popup_fiche_perso.ouvrir(preparee, true, false, true)


## Le niveau demandé pour la ligne qui porte cette liste. Les tableaux de sélecteurs sont PARALLÈLES
## à ceux des listes, remplis dans le même ordre (voir _construire_interface et _ligne_monstre).
func _niveau_de(liste: OptionButton) -> int:
	var index := _choix_joueur.find(liste)
	if index >= 0:
		return int(_niveaux_joueur[index].value)
	index = _choix_monstre.find(liste)
	if index >= 0 and index < _niveaux_monstre.size():
		return int(_niveaux_monstre[index].value)
	return 1


## Le titre d'une section de l'écran. Rend son étiquette : les sections MISSION et FICHE TERRAIN s'effacent selon le
## mode (voir `_appliquer_le_mode`), et cacher un titre demande de le tenir.
func _titre(parent: Node, texte: String) -> Label:
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	parent.add_child(label)
	return label


## Fabrique toutes les listes de l'arène. `custom_minimum_size` n'est qu'un MINIMUM : un `OptionButton`
## prend le plus long de ses éléments comme minimum (`fit_to_longest_item`, vrai par défaut), d'où une
## liste qui s'élargit dès qu'une fiche porte un nom long. Les deux propriétés vont ensemble :
## `fit_to_longest_item = false` fige le minimum, `clip_text = true` rogne le texte trop long.
func _liste(parent: Node, largeur: float) -> OptionButton:
	var liste := OptionButton.new()
	liste.custom_minimum_size = Vector2(largeur, 26)
	liste.clip_text = true
	liste.fit_to_longest_item = false
	parent.add_child(liste)
	return liste


func _ligne_monstre(parent: Node, index: int) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	parent.add_child(ligne)

	var numero := Label.new()
	numero.text = "%d." % (index + 1)
	numero.custom_minimum_size = Vector2(18, 0)
	ligne.add_child(numero)

	_choix_monstre.append(_liste(ligne, 300.0))
	_bouton_fiche(ligne, _choix_monstre.back())
	_bouton_atelier(ligne, _choix_monstre.back())
	# Le niveau vient AVANT la quantité et la distance, comme dans la colonne des héros : la rangée
	# d'un monstre est la plus large de l'écran (liste + Fiche + Préparer + quantité + distance +
	# niveau), en dernier la boîte de niveau sortait du cadre. La liste garde 300 et la distance 160
	# pour que la rangée entière tienne.
	_niveaux_monstre.append(_selecteur_de_niveau(ligne))

	var quantite := SpinBox.new()
	quantite.min_value = 1
	quantite.max_value = GameConstants.MAX_UNIT_SIZE
	quantite.value = 1
	quantite.custom_minimum_size = Vector2(62, 0)
	_quantites.append(quantite)
	ligne.add_child(quantite)

	# La distance garde 160 : en dessous le libellé « CLOSE » est rogné.
	var distance := _liste(ligne, 160.0)
	_distances.append(distance)
	_remplir_distances(distance)


## Le NIVEAU auquel l'arène amène le combattant de cet emplacement : passer_au_niveau() travaille,
## donc tables, croissance, réserves et plafond de la classe (ou de la race) jouent comme dans une
## partie. Un monstre garde son profil et gagne les niveaux de sa CLASSE DE MONSTRE (Minion, Élite,
## Champion, Boss). Ne DESCEND jamais : demander un niveau plus bas ne déshabille pas une fiche montée.
func _selecteur_de_niveau(parent: Node) -> SpinBox:
	var etiquette := Label.new()
	etiquette.text = Traduction.texte("COMMON_NIV_TEXT")
	etiquette.custom_minimum_size = Vector2(26, 0)
	parent.add_child(etiquette)

	var niveau := SpinBox.new()
	niveau.min_value = 1
	# Plafond = `GameConstants.MAX_LEVEL`, comme dans l'atelier.
	niveau.max_value = GameConstants.MAX_LEVEL
	niveau.value = 1
	niveau.custom_minimum_size = Vector2(58, 0)
	niveau.tooltip_text = Traduction.texte("DEBUG_COMBAT_SELECTEUR_DE_NIVEAU_TIP")
	parent.add_child(niveau)
	return niveau


## ==============================================================================
## 2. LES LISTES (elles suivent le système choisi)
## ==============================================================================

## Configurations proposées par l'arène, lues sur le disque : un dossier de configuration ajouté se voit
## sans toucher à ce fichier.
##
## C'est la configuration qu'il faut choisir, pas seulement le système : les définitions de classes et
## de races sont lues dans les dossiers qu'elle nomme (`DefinitionsPersonnage.definir_dossiers_du_jeu`,
## appelé par `ConfigurationPartie.appliquer`). N'écrire que `GameState.systeme_de_regles` testait du
## d100 avec les dossiers d20, et le moteur retombait sur des classes construites EN CODE — les
## ressources des dossiers configurés sont désormais la seule source.
var _configurations: Array[String] = []

## La configuration ACTIVE de la partie, mise de côté à l'entrée et rendue à la sortie :
## `ConfigurationPartie.appliquer` fait de la configuration choisie l'ACTIVE (`active = self`), et
## c'est elle que lisent le mode de montée et les autres réglages de partie. Même contrat que
## `_systeme_mis_de_cote`.
var _configuration_mise_de_cote: ConfigurationPartie = null

## La configuration que l'arène montre, retenue pour elle : la sélection du SÉLECTEUR ne survit pas à
## `_construire_interface`, le widget étant RECRÉÉ à chaque rebâtiment. Même rôle que `_terrain_choisi`.
## Écrite par la seule porte du choix (`_sur_systeme_change`) et par `_remplir_systemes` quand c'est
## lui qui a décidé.
var _configuration_choisie: String = ""


func _remplir_systemes() -> void:
	# Le choix en cours se capture AVANT que la liste ne soit refaite : `_configurations` est vidée juste
	# après. Un premier passage n'a encore aucun choix, c'est le défaut du jeu qui décidera.
	var choisi := _configuration_choisie
	# Recherche PAR LE NOM, jamais par la position dans l'énuméré : un changement d'ordre des systèmes
	# ne change pas la configuration d'ouverture.
	_configurations.clear()
	for configuration in ConfigurationPartie.charger_du_dossier("res://Resources/Configuration"):
		if configuration == null:
			continue
		_configurations.append(configuration.resource_path)

	_choix_systeme.clear()
	for chemin in _configurations:
		var configuration := ConfigurationPartie.charger(chemin)
		if configuration == null:
			continue
		# Le système reste dans les MÉTADONNÉES : c'est lui que lisent les autres listes de l'écran
		# (monstres, fiche) pour se garnir. Le nom affiché est celui de la configuration.
		_choix_systeme.add_item(configuration.nom_du_jeu)
		_choix_systeme.set_item_metadata(
			_choix_systeme.item_count - 1, configuration.systeme_de_regles
		)

	# TROIS NIVEAUX, DANS CET ORDRE : 1) le choix EN COURS — la fonction est rejouée à CHAQUE
	# rebâtiment (`_tout_rebatir`), un rebâtiment ne doit donc rien changer ; 2) la MÉMOIRE du dernier
	# essai ; 3) le DÉFAUT DU JEU, `GameState.CONFIGURATION_DEFAUT`, le chemin que le jeu lit à son
	# démarrage — c'est lui qu'on propose pour une arène fraîche, pas la configuration active, qu'un
	# essai précédent a pu changer. La reprise des choix garde la priorité (voir `restaurer_les_choix`).
	var chemin := choisi
	if chemin.is_empty():
		chemin = str(_memoire.get("configuration", ""))
	if chemin.is_empty() or not _configurations.has(chemin):
		chemin = GameState.CONFIGURATION_DEFAUT
	var sienne := _configurations.find(chemin)
	if sienne < 0:
		# Repli : chemin absent de la liste (fichier absent ou renommé), on propose l'ACTIVE, ce que la
		# partie joue réellement. Si elle manque aussi, l'arène reste sur la première de la liste.
		var active := ConfigurationPartie.get_active()
		if active != null and not active.resource_path.is_empty():
			sienne = _configurations.find(active.resource_path)
	if sienne >= 0:
		_choix_systeme.selected = sienne
		# Retenue pour les rebâtiments suivants : c'est ce chemin-là qui a décidé, défaut du jeu compris.
		_configuration_choisie = _configurations[sienne]
		# Le mode n'est PAS annoncé ici : `_appliquer_le_mode` lit la configuration ACTIVE, et celle
		# qu'on vient de choisir ne l'est pas encore. C'est `_appliquer_la_configuration_choisie`, plus
		# loin dans `_remplir_l_ecran`, qui la rend active PUIS relit le mode.
		return

	# Le mode suit la configuration active, et c'est lui qui recadre les compteurs d'emplacements et
	# leurs plafonds.
	_appliquer_le_mode()


func _remplir_distances(liste: OptionButton) -> void:
	liste.clear()
	var cles: Array = GameConstants.Distance.keys()
	for cle in cles:
		liste.add_item(str(cle))
		liste.set_item_metadata(liste.item_count - 1, GameConstants.Distance[cle])
	liste.selected = maxi(0, cles.find("CLOSE"))


func _remplir_joueurs() -> void:
	# Le roster nommé par la configuration, sinon tous les personnages du système regardé.
	#
	# L'arène lit le CHAMP écrit par l'auteur (`ConfigurationPartie.roster_de_depart`), pas
	# `get_roster()` : ce dernier ne rend jamais vide pour un système connu, il retombe sur
	# `GameState.ROSTERS_PAR_SYSTEME`. Ce repli est la règle d'un NOUVEAU JEU, pas celle d'un outil de
	# mise au point.
	#   • un roster NOMMÉ est lu TEL QUEL et sans filtre — la configuration EST le système ;
	#   • sans roster nommé, on liste `DOSSIER_JOUEURS` EN ENTIER, SOUS-DOSSIERS COMPRIS (un dossier de
	#     travail apparaît dès qu'on le crée), et l'on garde les fiches du système regardé.
	# Le CHEMIN parle d'abord (« Roster_d100/… »), la FICHE ensuite (`FicheEntite.systeme`, absent des
	# fiches d20, qui prennent alors le défaut du moteur).
	var configuration := ConfigurationPartie.get_active()
	var nommé := "" if configuration == null else configuration.roster_de_depart.strip_edges()
	var chemins := PackedStringArray()
	if not nommé.is_empty():
		# `roster_de_depart` peut être un CHEMIN complet ou un simple NOM relatif aux personnages :
		# convention de `lister_rosters`.
		var dossier := nommé if nommé.begins_with("res://") else "%s/%s" % [DOSSIER_JOUEURS, nommé]
		chemins = _fichiers(dossier)
	else:
		var systeme: int = int(_choix_systeme.get_item_metadata(_choix_systeme.selected))
		for chemin in _fichiers(DOSSIER_JOUEURS):
			if _systeme_de_la_fiche(chemin) == systeme:
				chemins.append(chemin)
	chemins.sort()
	# L'ARÈNE EST UN OUTIL DE MISE AU POINT : les fiches de MONSTRES sont proposées dans les
	# emplacements de gauche comme dans la colonne de droite, dans TOUS les modes de combat — on
	# peut ainsi essayer un monstre côté joueur en classique ou en stratégique aussi.
	for chemin in _chemins_des_monstres():
		if not chemins.has(chemin):
			chemins.append(chemin)
	for liste in _choix_joueur:
		var garde: int = maxi(0, liste.selected)
		liste.clear()
		liste.add_item(Traduction.texte(AUCUN))
		liste.set_item_metadata(0, "")
		for chemin in chemins:
			liste.add_item(_libelle_fiche(chemin))
			liste.set_item_metadata(liste.item_count - 1, chemin)
		liste.selected = clampi(garde, 0, liste.item_count - 1)


## Le système d'une fiche de personnage : le CHEMIN d'abord (« Roster_d100/… »), la FICHE ensuite (son
## champ `systeme`, absent des fiches de d20 — il vaut alors le défaut du moteur, D20).
##
## Rend -1 quand rien ne parle : l'appelant écarte alors la fiche du système regardé, contrairement
## aux monstres dont une fiche non classée SUIT le système regardé.
func _systeme_de_la_fiche(chemin: String) -> int:
	var du_chemin := _systeme_du_chemin(chemin)
	if du_chemin >= 0:
		return du_chemin
	var fiche: FicheEntite = load(chemin)
	return int(fiche.systeme) if fiche != null else -1


## Les chemins de monstres du système regardé, dans l'ordre où les deux colonnes les proposent :
## le dossier de la configuration en premier (lu tel quel, sans filtre), sinon `DOSSIER_MONSTRES`
## trié par le mot de système porté par le chemin (une fiche sans système suit celui qu'on regarde).
func _chemins_des_monstres() -> PackedStringArray:
	var systeme: int = int(_choix_systeme.get_item_metadata(_choix_systeme.selected))
	# Le dossier de monstres de la configuration passe en premier. Ce champ n'existe QUE pour l'arène :
	# en jeu, une rencontre nomme elle-même ses créatures, aucun dossier n'est lu (voir
	# ConfigurationPartie).
	var du_systeme := PackedStringArray()
	var dossier := ""
	var configuration := ConfigurationPartie.get_active()
	if configuration != null:
		dossier = configuration.dossier_monstres
	if not dossier.is_empty():
		du_systeme = _fichiers(dossier)
	for chemin in (PackedStringArray() if not dossier.is_empty() else _fichiers(DOSSIER_MONSTRES)):
		# Tous les sous-dossiers sont déjà là (voir _fichiers) : ce qui range un monstre dans un
		# système, c'est le mot que porte son CHEMIN, pas son dossier immédiat. Une fiche qui ne nomme
		# aucun système est « non classée » et suit celui qu'on regarde.
		var sien := _systeme_du_chemin(chemin)
		if sien < 0 or sien == systeme:
			du_systeme.append(chemin)
	if du_systeme.is_empty():
		# Le repli ne vaut QUE sans dossier nommé : une configuration qui nomme un dossier vide ne doit
		# pas se rabattre sur tout le catalogue.
		if dossier.is_empty():
			du_systeme = _fichiers(DOSSIER_MONSTRES) # repli : un système sans dossier dédié montre tout
	du_systeme.sort()
	return du_systeme


func _remplir_monstres() -> void:
	var du_systeme := _chemins_des_monstres()
	for liste in _choix_monstre:
		var garde: int = liste.selected
		liste.clear()
		liste.add_item(Traduction.texte(AUCUN))
		liste.set_item_metadata(0, "")
		for chemin in du_systeme:
			liste.add_item(_libelle_fiche(chemin))
			liste.set_item_metadata(liste.item_count - 1, chemin)
		liste.selected = clampi(garde, 0, liste.item_count - 1)


func _remplir_tables() -> void:
	_tables.clear()
	_choix_table.clear()
	# Le dossier de rencontres de la configuration passe en premier : sans effet en jeu, il évite de
	# proposer les rencontres d'un autre jeu. Vide, c'est `DOSSIER_RENCONTRES`.
	var dossier := DOSSIER_RENCONTRES
	var configuration := ConfigurationPartie.get_active()
	if configuration != null and not configuration.dossier_rencontres.is_empty():
		dossier = configuration.dossier_rencontres
	for chemin in _fichiers(dossier):
		var table: FicheRencontre = load(chemin)
		if table != null and not table.rencontres_possibles.is_empty():
			_tables.append(table)
			# Le dossier affiché entre parenthèses est nettoyé de son slash final : un dossier écrit
			# « .../d100_ps4/ » donne un chemin avec un double slash, dont `get_file()` est vide.
			_choix_table.add_item("%s  (%s)" % [
				chemin.get_file().get_basename(), _dossier_de(chemin)
			])
	_choix_table.add_item(Traduction.texte(AUCUN))
	_choix_table.selected = 0
	_remplir_entrees()


## Le NOM du dossier qui porte un chemin, robuste au slash final (voir _libelle_fiche).
func _dossier_de(chemin: String) -> String:
	var dossier := chemin.get_base_dir()
	while dossier.ends_with("/"):
		dossier = dossier.trim_suffix("/")
	return dossier.get_file()


func _remplir_entrees() -> void:
	_choix_entree.clear()
	var index: int = _choix_table.selected
	if index < 0 or index >= _tables.size():
		_choix_entree.add_item(Traduction.texte(AUCUN))
		_choix_entree.selected = 0
		return
	_choix_entree.add_item(Traduction.texte("DEBUG_COMBAT_ENTREES_TEXT"))
	for entree in _tables[index].rencontres_possibles:
		_choix_entree.add_item(_libelle_entree(entree))
	_choix_entree.selected = 0


## ==============================================================================
## 3. LES CHOIX
## ==============================================================================

## Le système que lit l'arène : tant qu'elle est ouverte, son sélecteur décide de la lecture des
## fiches (« CA »/« Déf », caractéristiques du d100), des monstres proposés et du système de l'essai.
##
## La PARTIE n'en perd rien : son système est mis de côté en entrant l'arène (_systeme_mis_de_cote) et
## lui est rendu en sortant (_exit_tree). La partie garde son système, l'OUTIL lit le sien.
func _ecrire_le_systeme_de_l_ecran() -> void:
	_appliquer_la_configuration_choisie()


## Applique la configuration que le sélecteur montre : les dossiers de définitions (classes, races)
## viennent d'elle, et c'est `ConfigurationPartie.appliquer` qui les fait relire par
## `DefinitionsPersonnage` — poser le SYSTÈME ne suffit pas.
##
## `appliquer(false)` : la partie et sa guilde ne sont PAS touchées, aucun roster n'est chargé ici,
## l'arène garnit sa propre liste de joueurs. `appliquer` fait aussi de cette configuration l'ACTIVE
## (`active = self`), lue par `get_mode_montee` et les autres réglages de partie : elle est mise de
## côté à l'entrée et rendue à la sortie (voir _configuration_mise_de_cote).
func _appliquer_la_configuration_choisie() -> void:
	var index := _choix_systeme.selected
	if index < 0 or index >= _configurations.size():
		return
	var configuration := ConfigurationPartie.charger(_configurations[index])
	if configuration == null:
		return
	configuration.appliquer(false)
	# `appliquer` recopie le système de la configuration dans la partie : les autres listes de l'écran
	# (monstres, fiches) continuent de le lire là.
	_remplir_monstres()
	# Le mode APRÈS, PAS AVANT : c'est cette fonction-ci qui rend la configuration active, et
	# `_appliquer_le_mode` lit la configuration active. `_appliquer_le_mode` ne rebâtit rien.
	_appliquer_le_mode()


func _sur_systeme_change(index: int) -> void:
	# Le sélecteur ÉCRIT le système de la partie ET applique la configuration : fiche, monstres et règles
	# basculent ENSEMBLE. Une partie réelle n'en change jamais, et aucun fichier n'est réécrit.
	if index < 0 or index >= _configurations.size():
		return
	# Seule porte du CHOIX de configuration (le clic, et la reprise d'un essai) : le widget ne survit pas
	# aux rebâtiments, voir `_remplir_systemes`.
	_configuration_choisie = _configurations[index]
	# On synchronise la liste sur l'index reçu : `_appliquer_la_configuration_choisie` lit
	# `_choix_systeme.selected`, jamais l'index passé.
	if _choix_systeme.selected != index:
		_choix_systeme.selected = index
	_appliquer_la_configuration_choisie()
	# Le mode appartient à la configuration qu'on vient d'appliquer : changer de configuration peut donc
	# changer de mode, et avec lui les plafonds que les compteurs affichent. On ne rebâtit PAS ici,
	# cette porte est rejouée par la reprise des choix (voir `restaurer_les_choix`).
	_appliquer_le_mode()
	# Les joueurs suivent : le roster vient de la configuration.
	_remplir_joueurs()
	# Les rencontres aussi : leur dossier vient de la configuration.
	_remplir_tables()


func _sur_table_choisie(_index: int) -> void:
	_remplir_entrees()


## Choisir une rencontre garnit les cinq emplacements : c'est le chemin le plus court.
func _sur_entree_choisie(index: int) -> void:
	var index_table: int = _choix_table.selected
	if index_table < 0 or index_table >= _tables.size():
		return
	var table: FicheRencontre = _tables[index_table]
	var groupes: Array = []
	var libelle: String = ""
	if index <= 0:
		# « au hasard » : le tirage de la table, qui compose une rencontre complète
		var tirage: Array[Dictionary] = table.tirer_rencontre(0)
		groupes = tirage
		libelle = Traduction.texte("DEBUG_COMBAT_SUR_ENTREE_CHOISIE_TEXT_INDEX") % [
			_choix_table.get_item_text(index_table), tirage.size()
		]
	else:
		var entree: Dictionary = table.rencontres_possibles[index - 1]
		groupes = entree.get("groupes", [])
		libelle = _libelle_entree(entree)

	_vider_monstres()
	_garnir_monstres(groupes)
	_message.text = Traduction.texte("DEBUG_COMBAT_SUR_ENTREE_CHOISIE_TEXT_RENCONTRE_CHARGEE") % libelle


func _garnir_monstres(groupes: Array) -> void:
	var slot: int = 0
	for groupe in groupes:
		# Le plafond est celui de l'essai, donc du MODE : au-delà de `_nb_monstres` groupes, la
		# rencontre en laisse à la porte.
		if slot >= _nb_monstres:
			break
		var fiche: FicheEntite = groupe.get("fiche")
		if fiche == null:
			continue
		# Une rencontre du classeur dit à quel système elle appartient par son dossier.
		_suivre_le_systeme_de(fiche.resource_path)
		_choisir_fiche(_choix_monstre[slot], fiche)
		# Une entrée de table donne des bornes (min/max) ; un tirage donne une quantité.
		_quantites[slot].value = int(groupe.get("quantite", groupe.get("min", 1)))
		_choisir_valeur(_distances[slot], int(groupe.get("distance", GameConstants.Distance.CLOSE)))
		slot += 1


func _vider_monstres() -> void:
	for i in range(_choix_monstre.size()):
		_choix_monstre[i].selected = 0
		_quantites[i].value = 1
		_niveaux_monstre[i].value = 1
		_remplir_distances(_distances[i])


## Bascule le sélecteur sur le système de la fiche qu'on vient de charger (une rencontre du classeur
## dit le sien par son chemin, où qu'elle soit rangée). Un chemin muet ne change rien.
func _suivre_le_systeme_de(chemin: String) -> void:
	var cible := _systeme_du_chemin(chemin)
	if cible < 0 or int(_choix_systeme.get_item_metadata(_choix_systeme.selected)) == cible:
		return
	_selectionner_valeur(_choix_systeme, cible)
	_remplir_monstres()


## ==============================================================================
## 3 bis. LE MODE, LE NOMBRE D'EMPLACEMENTS, ET LA MISSION
## ==============================================================================
##
## Le mode vient de la CONFIGURATION, et l'arène s'y adapte : c'est lui qui décide du NOMBRE d'unités
## que débloque le mode stratégique, et des plafonds des deux compteurs.

## Point de départ de l'équipe, qui est aussi son MINIMUM : la fiche terrain d'abord (elle seule connaît
## le nombre de places que sa scène a peintes, ce qui permet aussi de RETIRER des unités), sinon six,
## sinon le plafond du jeu en classique. Voir `EMPLACEMENTS_SANS_MAXI` pour la borne du widget.
func _depart_des_joueurs() -> int:
	var du_terrain := _places_du_terrain()
	if du_terrain > 0:
		return du_terrain
	# En classique, le départ est celui du JEU : ce mode ne se règle pas.
	if GameConstants.les_plafonds_tombent(_le_mode_de_l_essai()):
		return EMPLACEMENTS_SANS_TERRAIN
	return GameConstants.PLAFOND_DE_LA_TROUPE


## Point de départ des monstres : même règle, l'autre camp (la fiche terrain d'abord, six en mode à
## plateau, cinq en classique).
func _depart_des_monstres() -> int:
	var du_terrain := _ennemis_du_terrain()
	if du_terrain > 0:
		return du_terrain
	if GameConstants.les_plafonds_tombent(_le_mode_de_l_essai()):
		return EMPLACEMENTS_SANS_TERRAIN
	return GameConstants.PLAFOND_DE_MONSTRES


## Le mode que cet essai va jouer : celui de la fiche terrain choisie (strategyque = grille carrée, tactique =
## grille hexagonale), sinon celui de la mission choisie (le mode de sa fiche de terrain, ou stratégique quand
## elle n'en porte pas), sinon le mode de base (sélecteur de l'arène, ou configuration choisie puis active).
## Une fiche terrain ou une mission IMPOSENT leur mode, dans les deux sens.
func _le_mode_de_l_essai() -> int:
	var terrain := _le_terrain_choisi()
	if terrain != null:
		return _mode_du_terrain(terrain)
	if _une_mission_est_choisie():
		var mission := _la_mission_choisie()
		if mission != null and mission.terrain != null:
			return _mode_du_terrain(mission.terrain)
		return GameConstants.ModeDeCombat.STRATEGIQUE
	return _mode_de_base()


## Le mode de combat d'une fiche terrain : TACTIQUE (grille hexagonale) ou STRATEGIQUE (grille carrée).
static func _mode_du_terrain(terrain: FicheTerrainCombat) -> int:
	if terrain != null and terrain.mode == FicheTerrainCombat.Mode.TACTIQUE:
		return GameConstants.ModeDeCombat.TACTIQUE
	return GameConstants.ModeDeCombat.STRATEGIQUE


## Le mode voulu SANS regarder la mission ni la fiche terrain : c'est lui que le sélecteur de l'arène
## règle. Le sélecteur de l'arène d'abord, puis la configuration choisie, puis l'active.
func _mode_de_base() -> int:
	# Le sélecteur de l'arène d'abord, quand il s'écarte de la configuration : c'est par lui qu'on
	# essaie le combat d'armée (mode TACTIQUE) sans toucher à un `.tres`.
	var choisi := _mode_choisi_a_la_main()
	if choisi >= 0:
		return choisi
	# La configuration CHOISIE d'abord, l'ACTIVE ensuite : `_remplir_l_ecran` demande son mode AVANT
	# d'appliquer la configuration choisie, et l'active est encore celle de la PARTIE.
	var chemin := _configuration_choisie
	if chemin.is_empty():
		chemin = str(_memoire.get("configuration", ""))
	if not chemin.is_empty():
		var choisie := ConfigurationPartie.charger(chemin)
		if choisie != null:
			return choisie.mode_effectif()
	var configuration := ConfigurationPartie.get_active()
	if configuration == null:
		return GameConstants.mode_de_combat_par_defaut()
	return configuration.mode_effectif()


## Le mode que le sélecteur de l'arène impose, ou -1 pour « selon la configuration ».
func _mode_choisi_a_la_main() -> int:
	if _choix_mode == null or _choix_mode.selected < 0:
		return -1
	return int(_choix_mode.get_item_metadata(_choix_mode.selected))


## Le MODE DE L'ESSAI a changé dans le sélecteur : on relit ce que le mode autorise (les compteurs
## et la case « nombre »), sans rebâtir les rangées — même comportement que le changement de
## configuration (voir `_sur_systeme_change`).
func _sur_mode_change(_index: int) -> void:
	# Choisir un mode à la main écarte une fiche terrain ou une mission dont le mode diffère : sinon leur mode
	# continuerait de s'imposer (voir `_le_mode_de_l_essai`) et le sélecteur semblerait sans effet. Les deux
	# listes restent offertes dans les DEUX modes à plateau, elles ne s'effacent qu'en CLASSIQUE.
	var avait_un_choix_de_plateau := _un_terrain_est_choisi() or _une_mission_est_choisie()
	var efface := avait_un_choix_de_plateau and _le_mode_de_l_essai() != _mode_de_base()
	if efface:
		_effacer_les_choix_de_mission_et_de_terrain()
	# ⭐ PAS DE REBÂTIMENT DE L'ÉCRAN : prendre 4 à 5 secondes à chaque changement de mode venait de
	# `_tout_rebatir`, qui recréait toute l'interface et relisait tout le catalogue de monstres. Le mode ne
	# change QUE des visibilités, des bornes de compteurs et le contenu filtré des deux listes de plateau
	# (mission, fiche terrain) : on applique ces trois choses en place. Les rangées en trop restent à l'écran
	# mais `_nb_joueurs` / `_nb_monstres` font foi (même règle qu'avant, voir `_appliquer_le_mode`).
	memoriser_les_choix()
	_rafraichir_les_listes_du_mode()
	_appliquer_le_mode()
	# Les compteurs suivent le minimum du mode (six par camp en plateau, plafonds du jeu en classique) : les
	# valeurs sont reposées sans émettre `value_changed`, qui rappellerait `_sur_nombre_change` et rebâtirait.
	if _spin_joueurs != null:
		_spin_joueurs.set_block_signals(true)
		_spin_joueurs.set_value_no_signal(float(_nb_joueurs))
		_spin_joueurs.set_block_signals(false)
	if _spin_monstres != null:
		_spin_monstres.set_block_signals(true)
		_spin_monstres.set_value_no_signal(float(_nb_monstres))
		_spin_monstres.set_block_signals(false)


## Remet à « aucune » la mission et la fiche terrain et oublie la fiche chargée : leurs choix ne doivent ni se
## voir ni peser sur l'essai (mode, plafonds, camp pré-rempli).
func _effacer_les_choix_de_mission_et_de_terrain() -> void:
	if _choix_mission != null:
		_choix_mission.selected = 0
	if _choix_terrain != null:
		_choix_terrain.selected = 0
	_terrain_choisi = ""
	_terrain_lu = ""
	_mission_du_terrain = null
	_terrain_a_preter = false


## Y a-t-il une mission de choisie ? L'entrée 0 du sélecteur est « — aucune — » : c'est elle qui répond non.
func _une_mission_est_choisie() -> bool:
	return _choix_mission != null and _choix_mission.selected > 0


## Le mode, montré et appliqué aux compteurs : appelé quand la configuration change (voir
## `_remplir_systemes`) et après une reprise. Il ne pose RIEN sur la configuration : il lit et affiche.
##
## IL NE REBÂTIT PAS L'ÉCRAN : c'est `_remplir_l_ecran` qui décide des rangées, et la reprise des choix
## repasse par ici. Les rangées en trop ne gênent pas : `_nb_joueurs` et `_nb_monstres` font foi quand on
## lit les choix (voir `_joueurs_choisis` et `_rencontre_choisie`).
func _appliquer_le_mode() -> void:
	var mode := _le_mode_de_l_essai()
	if _etiquette_mode != null:
		_etiquette_mode.text = _phrase_du_mode(mode)
	# En CLASSIQUE seulement, la mission et la fiche terrain s'effacent : l'écran d'origine ne connaît ni
	# plateau peint ni objectif. Dans les DEUX modes à plateau (TACTIQUE et STRATEGIQUE), les deux listes
	# restent offertes ; c'est le mode de la fiche ou de la mission qui tranche (voir `_le_mode_de_l_essai`).
	var sans_mission_ni_terrain := mode == GameConstants.ModeDeCombat.CLASSIQUE
	if _titre_mission != null:
		_titre_mission.visible = not sans_mission_ni_terrain
	if _choix_mission != null:
		_choix_mission.visible = not sans_mission_ni_terrain
	if _titre_terrain != null:
		_titre_terrain.visible = not sans_mission_ni_terrain
	if _choix_terrain != null:
		_choix_terrain.visible = not sans_mission_ni_terrain
	var cache := mode == GameConstants.ModeDeCombat.CLASSIQUE
	# LA CASE « NOMBRE » de la troupe sert dans les DEUX modes à plateau, avec la même différence que
	# le compteur du camp d'en face : en TACTIQUE elle range plusieurs créatures sous un même pion, en
	# STRATÉGIQUE elle duplique la créature en AUTANT D'UNITÉS INDIVIDUELLES (voir `_joueurs_choisis`).
	# En CLASSIQUE seulement elle se cache avec son libellé : les plafonds du jeu s'appliquent, il n'y
	# a rien à y régler — le compteur garde sa valeur pour le prochain essai à plateau.
	var avec_nombre := not cache
	for i in range(_nombres_joueur.size()):
		_nombres_joueur[i].visible = avec_nombre
		if i < _etiquettes_nombre_joueur.size():
			_etiquettes_nombre_joueur[i].visible = avec_nombre
	# Les deux compteurs ne se montrent pas en classique : ce mode applique les plafonds du JEU (six
	# héros, cinq monstres), il n'y a rien à y régler. En classique le compte redescend à ces plafonds :
	# les rangées en trop restent à l'écran mais ne partent pas au combat, `_nb_*` fait foi.
	if _spin_joueurs != null:
		_spin_joueurs.visible = not cache
		_poser_les_bornes(_spin_joueurs, _depart_des_joueurs(), _nb_joueurs)
	if _spin_monstres != null:
		_spin_monstres.visible = not cache
		_poser_les_bornes(_spin_monstres, _depart_des_monstres(), _nb_monstres)
	if cache:
		_nb_joueurs = GameConstants.PLAFOND_DE_LA_TROUPE
		_nb_monstres = GameConstants.PLAFOND_DE_MONSTRES
	else:
		# Le MINIMUM est celui du mode (six et six, ou ce que la carte peint), sans maximum. On ne REBÂTIT
		# pas ici : les rangées ajoutées apparaîtront au prochain rebâtiment, le compte ne bouge plus.
		_nb_joueurs = clampi(_nb_joueurs, _depart_des_joueurs(), EMPLACEMENTS_SANS_MAXI)
		_nb_monstres = clampi(_nb_monstres, _depart_des_monstres(), EMPLACEMENTS_SANS_MAXI)


## Pose le minimum, le maximum et la valeur d'un compteur d'emplacements SANS émettre son signal :
## changer le minimum d'un `SpinBox` borne sa valeur, et l'émission `value_changed` rappellerait
## `_sur_nombre_change` (qui rebâtit l'écran) au milieu de la mise à jour du mode.
func _poser_les_bornes(boite: SpinBox, minimum: int, valeur: int) -> void:
	boite.set_block_signals(true)
	boite.min_value = minimum
	boite.max_value = EMPLACEMENTS_SANS_MAXI
	boite.set_value_no_signal(clampi(valeur, minimum, EMPLACEMENTS_SANS_MAXI))
	boite.set_block_signals(false)


## La phrase du mode, telle qu'on la lit en ouvrant l'arène : ce qu'on va jouer et ce que ça autorise.
## Les chiffres viennent des constantes du jeu, jamais d'un « 5 » écrit ici.
func _phrase_du_mode(mode: int) -> String:
	if _une_mission_est_choisie():
		return Traduction.texte("DEBUG_COMBAT_PHRASE_DU_MODE_TEXT_MODE_IMPOSE") % (
			GameConstants.nom_du_mode(mode)
		)
	if _un_terrain_est_choisi():
		return Traduction.texte("DEBUG_COMBAT_PHRASE_DU_MODE_TEXT_MODE_CARTE") % [
			GameConstants.nom_du_mode(mode), _places_du_terrain(), _ennemis_du_terrain()
		]
	if mode == GameConstants.ModeDeCombat.TACTIQUE:
		return Traduction.texte(
			"DEBUG_COMBAT_PHRASE_DU_MODE_TEXT_MODE_COMBAT"
		) % GameConstants.nom_du_mode(mode)
	if GameConstants.les_plafonds_tombent(mode):
		return Traduction.texte("DEBUG_COMBAT_PHRASE_DU_MODE_TEXT_MODE_QUANTITES") % [
			GameConstants.nom_du_mode(mode), _depart_des_joueurs()
		]
	return Traduction.texte("DEBUG_COMBAT_PHRASE_DU_MODE_TEXT_MODE_MONSTRES") % [
		GameConstants.nom_du_mode(mode),
		GameConstants.PLAFOND_DE_MONSTRES,
		GameConstants.PLAFOND_DE_LA_TROUPE,
	]


## Le nombre d'emplacements a changé : les rangées se rebâtissent, ce sont des NŒUDS. On retient d'abord
## l'état de l'arène (`memoriser_les_choix`), puis on rebâtit, et la reprise repose le reste.
func _sur_nombre_change(_valeur: float) -> void:
	if _spin_joueurs == null or _spin_monstres == null:
		return
	_nb_joueurs = int(_spin_joueurs.value)
	_nb_monstres = int(_spin_monstres.value)
	memoriser_les_choix()
	_tout_rebatir()


## La mission choisie change tout l'essai : elle impose le mode de sa fiche de terrain et repose celle-ci dans le
## sélecteur FICHE TERRAIN, par le même chemin de code (`_poser_le_terrain`). La fiche de terrain CONTIENT TOUT le
## champ de bataille — plateau, mode, dessin, et sa scène peinte porte les camps —, la mission n'y ajoute que ce
## qu'elle a écrit (identité, objectif, événements `script_de_mission`, camps éventuels). Sans fiche de terrain,
## la mission joue ses propres unités et impose le mode stratégique.
##
## La mémoire est réécrite derrière : `_tout_rebatir` repose la fiche terrain depuis la mémoire
## (`restaurer_les_choix`), écrite avant la pose elle dirait encore « aucune fiche terrain » et le rebâtiment
## remettrait la fiche à vide.
func _sur_mission_change(_index: int) -> void:
	memoriser_les_choix()
	var son_terrain := _le_terrain_de_la_mission_choisie()
	if not son_terrain.is_empty():
		_terrain_a_preter = true
		_poser_le_terrain(son_terrain)
		# APRÈS la pose : `_poser_le_terrain` applique le mode au passage, et les deux comptes doivent être
		# ceux de la fiche terrain au moment du rebâtiment.
		_nb_joueurs = _places_du_terrain()
		_nb_monstres = _ennemis_du_terrain()
		# La mémoire suit, sinon le rebâtiment repose la fiche d'avant (voir plus haut).
		memoriser_les_choix()
	else:
		_poser_le_terrain("")
		_terrain_a_preter = false
	_tout_rebatir()


## L'écran rebâti de zéro : on libère les enfants, on oublie les listes, et `_remplir_l_ecran` refait tout
## dans l'ordre. Appelé par la mission et la fiche terrain (`_sur_mission_change`, `_sur_terrain_change`).
func _tout_rebatir() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	_choix_joueur.clear()
	_choix_monstre.clear()
	_quantites.clear()
	_distances.clear()
	_niveaux_joueur.clear()
	_niveaux_monstre.clear()
	_nombres_joueur.clear()
	_etiquettes_nombre_joueur.clear()
	_remplir_l_ecran()


## Tout ce que l'écran fait en s'ouvrant, dans l'ordre : c'est aussi ce qui se rejoue quand on rebâtit
## (voir `_tout_rebatir`). Les rangées se posent ICI, avant de bâtir : ce sont des NŒUDS de l'écran.
## Une rangée laissée sur « — aucun — » ne compte pas, le plafond est un maximum, jamais une obligation
## (voir `_joueurs_choisis` / `_rencontre_choisie`).
func _remplir_l_ecran() -> void:
	# Zéro veut dire « le défaut du mode » : une arène fraîche part des plafonds du mode, une arène qui
	# revient d'un essai garde les nombres réglés (ils voyagent avec la mémoire, voir `memoriser_les_choix`).
	if _nb_joueurs <= 0:
		_nb_joueurs = _depart_des_joueurs()
	if _nb_monstres <= 0:
		_nb_monstres = _depart_des_monstres()
	# Une mémoire d'une version antérieure peut porter n'importe quoi : le compte reste sous la borne du
	# widget. Le MINIMUM se vérifie plus loin, dans `_appliquer_le_mode`, quand le mode est connu : ici la
	# configuration n'est pas encore appliquée.
	_nb_joueurs = clampi(_nb_joueurs, 1, EMPLACEMENTS_SANS_MAXI)
	_nb_monstres = clampi(_nb_monstres, 1, EMPLACEMENTS_SANS_MAXI)
	_construire_interface()
	# On garnit les listes EN SOURDINE : garnir une liste d'options émet `item_selected` (la première
	# entrée ajoutée à une liste vide sélectionne l'entrée 0), et chaque population rappellerait son
	# gestionnaire, qui REBÂTIT l'écran et remet les comptes à zéro. La parole est rendue APRÈS
	# `_remplir_missions`, donc AVANT `restaurer_les_choix`, qui a besoin des signaux.
	_bloquer_les_signaux_des_listes(true)
	_remplir_systemes()
	# La liste des fiches terrain AVANT tout ce qui en dépend : elle porte la fiche choisie, donc les plafonds,
	# les listes et le pré-remplissage.
	_remplir_terrains()
	# La configuration s'applique AVANT que les listes ne se garnissent : la liste des joueurs lit le
	# roster de la configuration ACTIVE.
	_appliquer_la_configuration_choisie()
	_remplir_joueurs()
	_remplir_tables()
	_remplir_monstres()
	_remplir_missions()
	_bloquer_les_signaux_des_listes(false)
	# La reprise vient en DERNIER et commande : elle repose les choix de l'auteur sur des listes déjà
	# garnies. Ne rien regarnir après elle, `_remplir_*` VIDE sa liste avant de la remplir et effacerait
	# ce que la reprise vient de reposer.
	if restaurer_les_choix():
		_message.text = Traduction.texte("DEBUG_COMBAT_ECRAN_TEXT_VOS_CHOIX")
	else:
		_message.text = Traduction.texte("DEBUG_COMBAT_ECRAN_TEXT_SINON")
	# Sauf quand la fiche terrain vient d'être choisie : elle passe alors par-dessus la reprise, une seule fois
	# (voir `_terrain_a_preter`).
	if _terrain_a_preter:
		_terrain_a_preter = false
		_preter_le_terrain()
	# Et la configuration FINALE, celle que la reprise a pu changer : elle décide dans quel système l'arène
	# lit ses fiches (voir _ecrire_le_systeme_de_l_ecran).
	_ecrire_le_systeme_de_l_ecran()


## Coupe la parole aux listes pendant qu'on les garnit (voir `_remplir_l_ecran`). Les deux listes de CAMP
## sont des TABLEAUX (`_choix_joueur`, `_choix_monstre`) ; une liste absente est ignorée.
func _bloquer_les_signaux_des_listes(bloquer: bool) -> void:
	var listes: Array = [_choix_systeme, _choix_mode, _choix_terrain, _choix_mission, _choix_table, _choix_entree]
	listes.append_array(_choix_joueur)
	listes.append_array(_choix_monstre)
	for liste in listes:
		var boite := liste as Object
		if boite != null:
			boite.set_block_signals(bloquer)


## ==============================================================================
## LES MISSIONS
## ==============================================================================

## Les missions trouvées dans `DOSSIER_MISSIONS`, récursivement : chacune est proposée par son NOM et
## c'est son CHEMIN qui voyage (dans la mémoire, comme les configurations).
##
## Un dossier absent n'est pas une erreur : le sélecteur n'offre alors que « — aucune — » (voir
## `GameConstants.fichiers_de`).
func _remplir_missions() -> void:
	if _choix_mission == null:
		return
	# La mission actuellement retenue survit à un regarnissage (changement de mode) : on la retrouve par son
	# CHEMIN, comme le reste de la mémoire de l'arène.
	var chemin_retenu := ""
	if _choix_mission.selected >= 0 and _choix_mission.selected < _choix_mission.item_count:
		chemin_retenu = str(_choix_mission.get_item_metadata(_choix_mission.selected))
	_choix_mission.clear()
	_choix_mission.add_item(Traduction.texte(AUCUN))
	_choix_mission.set_item_metadata(0, "")
	_missions = GameConstants.fichiers_de(DOSSIER_MISSIONS)
	var mode_filtre := _mode_pour_filtrer_les_listes()
	for chemin in _missions:
		var mission := _charger_mission(chemin)
		if mission == null:
			continue
		# ⭐ TACTIQUE et STRATÉGIQUE ne montrent QUE leurs missions : une mission sans terrain se joue en
		# stratégique (voir `_le_mode_de_l_essai`), et une mission qui porte une fiche terrain suit le mode
		# de cette fiche. En CLASSIQUE, où les deux listes sont masquées, on ne filtre rien.
		if mode_filtre != GameConstants.ModeDeCombat.CLASSIQUE \
				and _mode_d_une_mission(mission) != mode_filtre:
			continue
		var libelle := mission.nom
		if libelle.is_empty():
			libelle = mission.id
		if libelle.is_empty():
			libelle = chemin.get_file().get_basename()
		_choix_mission.add_item(libelle)
		_choix_mission.set_item_metadata(_choix_mission.item_count - 1, chemin)
	_choix_mission.selected = 0
	if not chemin_retenu.is_empty():
		for i in range(_choix_mission.item_count):
			if str(_choix_mission.get_item_metadata(i)) == chemin_retenu:
				_choix_mission.selected = i
				break


## Le mode dont les deux listes de plateau (mission, fiche terrain) doivent montrer les fiches. CLASSIQUE (ou
## aucun mode à plateau) veut dire « pas de filtre » : ces listes sont de toute façon masquées dans ce mode.
func _mode_pour_filtrer_les_listes() -> int:
	var mode := _le_mode_de_l_essai()
	if not GameConstants.joue_sur_le_plateau(mode):
		return GameConstants.ModeDeCombat.CLASSIQUE
	return mode


## Le mode d'une mission : celui de sa fiche de terrain, ou STRATÉGIQUE quand elle n'en porte pas (même règle
## que `_le_mode_de_l_essai`).
func _mode_d_une_mission(mission: FicheMission) -> int:
	if mission != null and mission.terrain != null:
		return _mode_du_terrain(mission.terrain)
	return GameConstants.ModeDeCombat.STRATEGIQUE


## Regarnit les deux listes filtrées par le mode (mission, fiche terrain) sans réveiller leurs gestionnaires.
func _rafraichir_les_listes_du_mode() -> void:
	_bloquer_les_signaux_des_listes(true)
	_remplir_missions()
	_remplir_terrains()
	_bloquer_les_signaux_des_listes(false)


## La mission d'un chemin, ou null : seul endroit qui la charge. Un chemin vide vaut « aucune mission », et un
## fichier qui n'est pas une mission est IGNORÉ plutôt que de faire tomber l'écran.
func _charger_mission(chemin: String) -> FicheMission:
	if chemin.is_empty():
		return null
	if _missions_lues.has(chemin):
		return _missions_lues[chemin] as FicheMission
	if not ResourceLoader.exists(chemin):
		return null
	var ressource := load(chemin)
	if ressource is FicheMission:
		_missions_lues[chemin] = ressource
		return ressource as FicheMission
	return null


## LA MISSION QUE L'ESSAI VA JOUER, ou null.
func _la_mission_choisie() -> FicheMission:
	return _charger_mission(_chemin_de_la_mission_choisie())


## La fiche terrain que la mission choisie désigne (`FicheMission.terrain`), ou une chaîne vide quand elle n'en
## porte aucune : elle contient tout le champ de bataille. Passe par `_la_mission_choisie`, donc par le même
## chargement que l'essai.
func _le_terrain_de_la_mission_choisie() -> String:
	var mission := _la_mission_choisie()
	if mission == null or mission.terrain == null:
		return ""
	return mission.terrain.resource_path


## LE CHEMIN DE LA MISSION CHOISIE, ou une chaîne vide : c'est ce que la mémoire de l'arène retient, et ce que
## `_poser_la_mission` repose au retour d'un essai.
func _chemin_de_la_mission_choisie() -> String:
	if _choix_mission == null or _choix_mission.selected < 0:
		return ""
	return str(_choix_mission.get_item_metadata(_choix_mission.selected))


## Repose une mission par son chemin SANS émettre `item_selected` : Godot ne l'émet pas quand c'est le
## code qui écrit `selected`, une reprise ne doit donc pas déclencher de rebâtiment.
## Un chemin absent de la liste (mission supprimée) retombe sur « aucune ».
func _poser_la_mission(chemin: String) -> void:
	if _choix_mission == null:
		return
	for i in range(_choix_mission.item_count):
		if str(_choix_mission.get_item_metadata(i)) == chemin:
			_choix_mission.selected = i
			_appliquer_le_mode()
			return
	_choix_mission.selected = 0
	_appliquer_le_mode()


## ==============================================================================
## LES FICHES DE TERRAIN
## ==============================================================================
##
## Une fiche terrain (`FicheTerrainCombat`, `Resources/TerrainsCombat`, les DEUX modes) porte TOUT le champ de
## bataille — mode, plateau, murs, coûts, types, image ou scène peinte — et sa scène peinte porte les camps d'une
## carte stratégique (`CarteStrategique.mission_de`). L'arène s'en sert pour deux choses : ce que la fiche apporte
## PRÉ-REMPLIT les rangées, et ce qu'elle peint DÉCIDE du nombre d'emplacements. Aucun script : c'est un simple
## combat de test.

## Y a-t-il une fiche terrain de choisie ? Répond sur le chemin retenu, PAS sur la liste : c'est ce qui la rend
## vraie pendant une reconstruction d'écran (voir `_terrain_choisi`).
func _un_terrain_est_choisi() -> bool:
	return not _terrain_choisi.is_empty()


## LE CHEMIN DE LA FICHE TERRAIN CHOISIE (vide quand il n'y en a pas) : c'est lui que la mémoire de l'arène retient.
func _chemin_du_terrain_choisi() -> String:
	return _terrain_choisi


## La fiche terrain chargée à ce chemin, ou null (chemin vide, fichier disparu, ressource d'un autre type).
func _charger_le_terrain(chemin: String) -> FicheTerrainCombat:
	if chemin.is_empty() or not ResourceLoader.exists(chemin):
		return null
	var ressource := load(chemin)
	if ressource is FicheTerrainCombat:
		return ressource as FicheTerrainCombat
	return null


## La fiche terrain choisie, ou null.
func _le_terrain_choisi() -> FicheTerrainCombat:
	return _charger_le_terrain(_chemin_du_terrain_choisi())


## La mission que la fiche terrain choisie porte, ou null : le terrain de la fiche et les camps de sa scène peinte
## (`CarteStrategique.mission_de`), sans aucun script. Relue quand la FICHE change (voir `_terrain_lu`) : les
## plafonds, les listes et le pré-remplissage l'appellent chacun.
func _la_mission_du_terrain() -> FicheMission:
	var chemin := _chemin_du_terrain_choisi()
	if chemin.is_empty():
		_terrain_lu = ""
		_mission_du_terrain = null
		return null
	if chemin != _terrain_lu or _mission_du_terrain == null:
		_terrain_lu = chemin
		_mission_du_terrain = CarteStrategique.mission_de(_charger_le_terrain(chemin))
	return _mission_du_terrain


## Combien de places la scène peinte de la fiche terrain dessine pour le joueur, ou 0 quand il n'y a pas de fiche
## — ou qu'elle n'en peint aucune : le mode reprend alors la main plutôt qu'un essai à zéro emplacement.
##
## C'est le nombre de SLOTS de la carte, et non la taille de sa zone (qui compte des CASES). Le nombre de
## rangées est le nombre de gens alignables, comme à droite le nombre de groupes (`_ennemis_du_terrain`).
func _places_du_terrain() -> int:
	var mission := _la_mission_du_terrain()
	if mission == null:
		return 0
	return mission.cases_de_la_troupe.size()


## COMBIEN D'ENNEMIS LA FICHE TERRAIN A POSÉS, ou 0 : même règle, et c'est ce compte que les rangées d'en face
## suivent.
func _ennemis_du_terrain() -> int:
	var mission := _la_mission_du_terrain()
	if mission == null:
		return 0
	return mission.ennemis.size()


## Les fiches terrain trouvées dans `TerrainsDeCombat`, récursivement et dans les DEUX modes : chacune est proposée
## par son NOM et c'est son CHEMIN qui voyage (dans la mémoire, comme les missions). Le catalogue `get_tous()`
## lit déjà les sous-dossiers (`Strategiques/`, `Tactiques/`).
func _remplir_terrains() -> void:
	if _choix_terrain == null:
		return
	_choix_terrain.clear()
	_choix_terrain.add_item(Traduction.texte(AUCUN))
	_choix_terrain.set_item_metadata(0, "")
	_terrains = PackedStringArray()
	var mode_filtre := _mode_pour_filtrer_les_listes()
	if _catalogue_terrains.is_empty() or _catalogue_terrains_dossier != TerrainsDeCombat.dossier:
		_catalogue_terrains = TerrainsDeCombat.get_tous()
		_catalogue_terrains_dossier = TerrainsDeCombat.dossier
	for terrain in _catalogue_terrains:
		if terrain == null or terrain.resource_path.is_empty():
			continue
		# ⭐ TACTIQUE et STRATÉGIQUE ne montrent QUE leurs fiches terrain (le MODE de la `FicheTerrainCombat`) ;
		# en CLASSIQUE les listes sont masquées, on ne filtre rien.
		if mode_filtre != GameConstants.ModeDeCombat.CLASSIQUE \
				and _mode_du_terrain(terrain) != mode_filtre:
			continue
		_terrains.append(terrain.resource_path)
		var libelle := str(terrain.nom).strip_edges()
		if libelle.is_empty():
			libelle = str(terrain.id).strip_edges()
		if libelle.is_empty():
			libelle = terrain.resource_path.get_file().get_basename()
		_choix_terrain.add_item(libelle)
		_choix_terrain.set_item_metadata(_choix_terrain.item_count - 1, terrain.resource_path)
	# On repose la fiche retenue (voir `_terrain_choisi`) : sans cette boucle, un changement d'emplacement
	# ramènerait l'arène sur « aucune fiche ».
	for i in range(_choix_terrain.item_count):
		if str(_choix_terrain.get_item_metadata(i)) == _terrain_choisi:
			_choix_terrain.selected = i
			return
	_choix_terrain.selected = 0
	# Une fiche retenue qui n'est pas dans la liste (fichier disparu, ou fiche d'un autre mode que le filtre
	# écarte) ne reste pas choisie : son mode ne doit pas s'imposer sans fiche visible.
	_terrain_choisi = ""
	_terrain_lu = ""
	_mission_du_terrain = null
	_terrain_a_preter = false


## La fiche terrain choisie change tout l'essai : elle impose son mode, décide du NOMBRE d'emplacements et
## pré-remplit les deux camps, d'où un rebâtiment. Les deux comptes suivent la fiche ; zéro veut dire « le défaut du
## mode » quand elle n'a rien à dire (voir `_remplir_l_ecran`).
##
## Choisir une fiche terrain, c'est demander un simple combat de TEST, sans script : une mission restée sélectionnée
## et qui ne porte pas ce terrain est remise à « aucune ».
func _sur_terrain_change(index: int) -> void:
	# Le chemin se lit ICI, tout de suite : c'est le seul moment où la sélection est fraîche, et c'est lui qui
	# survivra au rebâtiment (voir `_terrain_choisi`).
	_terrain_choisi = ""
	if _choix_terrain != null and index >= 0:
		_terrain_choisi = str(_choix_terrain.get_item_metadata(index))
	if _une_mission_est_choisie():
		var mission := _la_mission_choisie()
		if mission == null or _le_terrain_de_la_mission_choisie() != _terrain_choisi:
			_choix_mission.selected = 0
	_terrain_a_preter = not _terrain_choisi.is_empty()
	memoriser_les_choix()
	_nb_joueurs = _places_du_terrain()
	_nb_monstres = _ennemis_du_terrain()
	_tout_rebatir()


## Repose une fiche terrain par son chemin, sans émettre `item_selected` (même raison que la mission : une reprise
## ne rebâtit pas l'écran). Un chemin disparu retombe sur « aucune ».
func _poser_le_terrain(chemin: String) -> void:
	_terrain_choisi = chemin
	if _choix_terrain == null:
		return
	for i in range(_choix_terrain.item_count):
		if str(_choix_terrain.get_item_metadata(i)) == chemin:
			_choix_terrain.selected = i
			_appliquer_le_mode()
			return
	# Un chemin absent de la liste (fichier disparu, ou fiche d'un autre mode que le filtre écarte) ne reste pas
	# retenu : sans cela, son mode continuerait de s'imposer sans qu'aucune fiche ne soit sélectionnée.
	_terrain_choisi = ""
	_terrain_lu = ""
	_mission_du_terrain = null
	_terrain_a_preter = false
	_choix_terrain.selected = 0
	_appliquer_le_mode()


## Pré-remplit les rangées avec ce que la fiche terrain apporte : ses ennemis à droite, les unités que sa scène
## prête à gauche. C'est un PRÉ-REMPLISSAGE, pas une décision : ce sont les RANGÉES qui partent au combat (voir
## `preparer_l_essai`), tout ce qui est posé ici peut être retiré, remplacé ou monté de niveau.
##
## Passe AVANT `restaurer_les_choix`, qui commande : sinon la fiche écraserait les choix de l'auteur à chaque
## retour de combat. Un chemin absent de la liste y est AJOUTÉ par `_choisir_chemin`.
func _preter_le_terrain() -> void:
	var mission := _la_mission_du_terrain()
	if mission == null:
		return
	for i in range(mini(_choix_monstre.size(), mission.ennemis.size())):
		_choisir_chemin(_choix_monstre[i], str(mission.ennemis[i].get("chemin", "")))
		if i < _quantites.size():
			_quantites[i].value = 1.0
		# Le niveau de la carte arrive aussi dans la rangée : c'est le DÉFAUT de la carte, celui que
		# l'auteur doit voir arriver pour pouvoir le surcharger. Lu SUR LA FICHE de l'ennemi
		# (`FicheEntite.level`), ce que le jeu monte ; une entrée sans fiche chargée laisse la rangée à 1.
		if i < _niveaux_monstre.size():
			var fiche_de_la_carte: FicheEntite = mission.ennemis[i].get("fiche")
			if fiche_de_la_carte != null:
				_niveaux_monstre[i].value = maxi(1, fiche_de_la_carte.level)
		# Et la couleur de la carte, même règle que le niveau : elle vit sur l'unité de la carte
		# (`UniteStrategique.palette`). Voir `_fiche_preparee`, qui l'écrit sur la COPIE de l'essai.
		_palette_des_rangees[_cle_de_la_ligne(_choix_monstre[i])] = {
			"chemin": str(mission.ennemis[i].get("chemin", "")),
			"palette": FicheMission.palette_de_l_entree(mission.ennemis[i]),
		}
	for i in range(mini(_choix_joueur.size(), mission.unites.size())):
		_choisir_chemin(_choix_joueur[i], str(mission.unites[i].get("chemin", "")))
		# La couleur aussi, côté joueur : même règle que pour les monstres.
		_palette_des_rangees[_cle_de_la_ligne(_choix_joueur[i])] = {
			"chemin": str(mission.unites[i].get("chemin", "")),
			"palette": FicheMission.palette_de_l_entree(mission.unites[i]),
		}


## ==============================================================================
## 4. LE LANCEMENT
## ==============================================================================

## La moitié vérifiable du lancement : elle prépare l'équipe d'essai et le système de règles,
## sans changer de scène (c'est GameState.lancer_combat qui s'en charge, juste après).
func preparer_l_essai() -> bool:
	# La mémoire s'écrit ICI, avant tout le reste : le lancement rebâtit l'écran, et la sortie qui suit
	# (`_exit_tree`) le verrait vide — elle retiendrait `terrain = ""` et des rangées vides, donc le retour ne
	# pourrait plus rien reposer. Ici l'écran est encore exactement ce que l'auteur vient de régler.
	memoriser_les_choix()
	var mission := _la_mission_choisie()
	var joueurs := _joueurs_choisis()
	if joueurs.is_empty():
		_message.text = Traduction.texte("DEBUG_COMBAT_ESSAI_TEXT_EMPTY")
		return false
	# Quand une mission est choisie, les monstres viennent d'elle : elle apporte ses groupes d'en face, inutile
	# donc d'exiger des emplacements garnis. La TROUPE reste obligatoire : `GameState.lancer_combat` refuse un
	# combat sans équipe active, règle du jeu et non de l'arène.
	var rencontre := _rencontre_choisie()
	# Une FICHE TERRAIN choisie apporte le PLATEAU et ses camps (sa scène peinte) : la mission venue d'elle donne le
	# terrain et les PLACES de la troupe, mais ses deux CAMPS viennent des rangées — l'auteur peut retirer ou
	# modifier ce que la fiche prévoyait. SANS mission choisie, cette mission n'a AUCUN script : c'est un simple
	# combat de test. Avec une mission, celle-ci garde son identité, son objectif et ses événements
	# (`script_de_mission`), et son terrain est la fiche choisie.
	#
	# On prend une COPIE (`duplicate`) et non la fiche en cache : les camps remplacés ne doivent pas devenir
	# ceux que les plafonds reliront au retour du combat. Les unités prêtées par la scène s'effacent, elles ont été
	# pré-remplies dans les rangées du joueur (voir `_preter_le_terrain`) et naîtraient deux fois.
	#
	# Le niveau de la rangée voyage DANS LA FICHE : `_rencontre_choisie` engage la fiche PRÉPARÉE, déjà montée
	# au niveau demandé (voir `_fiche_preparee`).
	if _un_terrain_est_choisi():
		var du_terrain := _la_mission_du_terrain()
		if mission == null:
			if du_terrain != null:
				mission = du_terrain.duplicate(true) as FicheMission
		else:
			mission = mission.duplicate(true) as FicheMission
			var terrain := _le_terrain_choisi()
			if terrain != null:
				mission.terrain = terrain
		if mission != null and du_terrain != null:
			mission.ennemis = rencontre
			mission.unites = [] as Array[Dictionary]
	if mission == null and rencontre.is_empty():
		_message.text = Traduction.texte("DEBUG_COMBAT_ESSAI_TEXT_CHOISISSEZ_MOINS")
		return false
	if GameState.equipes.size() >= GameConstants.MAX_EQUIPES:
		_message.text = Traduction.texte("DEBUG_COMBAT_ESSAI_TEXT_TROP_EQUIPES")
		return false

	GameState.systeme_de_regles = int(
		_choix_systeme.get_item_metadata(_choix_systeme.selected)
	) as GameConstants.SystemeRegles
	# La mission se pose AVANT le lancement : c'est l'écran du plateau qui la lit, et le seul chemin par lequel
	# une mission entre en jeu. Un essai ordinaire EFFACE celle d'un essai précédent.
	GameState.mission_en_cours = mission
	_mettre_de_cote()
	var equipe := GameState.creer_equipe(Traduction.texte("DEBUG_COMBAT_ESSAI_TEXT_ESSAI_MISE"))
	_equipe_d_essai = equipe
	for fiche in joueurs:
		# L'ARÈNE N'EST PAS LA PARTIE : en STRATÉGIQUE, la case « Nb » de la troupe multiplie une rangée en
		# unités individuelles, comme la quantité d'un groupe ennemi — qui n'est jamais bornée par le plafond
		# de cinq dans ce mode (voir `_la_rencontre`). Ce peut donc être plus que le plafond d'une équipe de la
		# partie (`GameState.MAX_MEMBRES_PAR_EQUIPE`) : le surplus va directement dans la troupe d'essai.
		if not GameState.ajouter_membre(equipe, fiche):
			equipe.membres.append(fiche)
	GameState.definir_equipe_active(equipe)
	GameState.rencontre_en_cours = rencontre
	return true


func _lancer() -> void:
	if not preparer_l_essai():
		return
	GameState.lancer_combat(_rencontre_choisie(), GameConstants.DEBUG_COMBAT, null, false, true)


func _joueurs_choisis() -> Array[FicheEntite]:
	var choisis: Array[FicheEntite] = []
	var mode := _le_mode_de_l_essai()
	# SEULES LES RANGÉES DU COMPTE COMPTENT : quand le mode a réduit le nombre d'emplacements, les rangées
	# en trop restent à l'écran mais ne partent pas au combat. C'est `_nb_joueurs` qui fait foi.
	for i in range(mini(_choix_joueur.size(), _nb_joueurs)):
		var liste := _choix_joueur[i]
		var preparee := _fiche_preparee(liste)
		if preparee == null:
			continue
		var nombre := 1
		if i < _nombres_joueur.size() and mode != GameConstants.ModeDeCombat.CLASSIQUE:
			nombre = maxi(1, int(_nombres_joueur[i].value))
		if mode == GameConstants.ModeDeCombat.STRATEGIQUE:
			# EN STRATÉGIQUE, CHAQUE CRÉATURE EST UNE UNITÉ INDIVIDUELLE (comme le camp d'en face, où la
			# quantité d'un groupe = autant de combattants posés) : la case « Nb » engage donc `nombre`
			# copies PROFONDES de la fiche, chacune avec ses PV, ses usages et son tour sur le plateau.
			for _exemplaire in range(nombre):
				var une: FicheEntite = preparee.duplicate(true) as FicheEntite
				if une == null:
					continue
				une.nombre_dans_l_unite = 1
				choisis.append(une)
			continue
		# Le combat reçoit une COPIE : il blesse, tue, dépense emplacements et usages, tandis que
		# l'emplacement garde sa préparation intacte pour l'essai suivant.
		var copie: FicheEntite = preparee.duplicate(true) as FicheEntite
		# EN TACTIQUE, le nombre est celui du combat d'armée : combien de créatures du même modèle tiennent
		# sous ce pion (les autres deviennent les réserves de l'unité groupée, voir combat_tactical.gd).
		# En CLASSIQUE il reste à 1 : le compteur est caché et les plafonds du jeu s'appliquent.
		copie.nombre_dans_l_unite = nombre
		choisis.append(copie)
	return choisis


func _rencontre_choisie() -> Array[Dictionary]:
	var rencontre: Array[Dictionary] = []
	# Même règle que pour l'équipe : le COMPTE fait foi, pas la taille des listes.
	# Les CASES PEINTES sur la carte survivent aux rangées : la scène peinte de la fiche terrain porte ses
	# ennemis AVEC leurs cases (voir `CarteStrategique`), mais l'arène remplace les deux camps par ses RANGÉES,
	# qui ne connaissent que fiche, quantité et distance — le déploiement retomberait sinon sur les BANDES DE
	# DISTANCE.
	#
	# La rangée i garde la case peinte pour i : le pré-remplissage a posé les ennemis de la fiche dans cet ordre
	# (voir `_preter_le_terrain`). L'auteur garde la main sur QUI s'y tient, pas sur OÙ.
	var places: Array = []
	if _un_terrain_est_choisi():
		var du_terrain := _la_mission_du_terrain()
		if du_terrain != null:
			places = FicheMission.positions_des_groupes(du_terrain.ennemis)
	for i in range(mini(_choix_monstre.size(), _nb_monstres)):
		var preparee := _fiche_preparee(_choix_monstre[i])
		if preparee == null:
			continue
		var rangee := {
			"fiche": preparee.duplicate(true),
			"quantite": int(_quantites[i].value),
			"distance": int(_distances[i].get_item_metadata(_distances[i].selected)),
		}
		if i < places.size() and not (places[i] as Array).is_empty():
			rangee["positions"] = places[i]
		rencontre.append(rangee)
	return rencontre


## ==============================================================================
## 5. LA PARTIE EN COURS EST PRÊTÉE, PAS VOLÉE
## ==============================================================================

## Le combat de victoire sauvegarde tout seul (voir combat.gd) : on neutralise la cible le temps
## de l'essai, et on met l'équipe active du joueur de côté.
func _mettre_de_cote() -> void:
	_slot_mis_de_cote = GameState.slot_actuel
	_equipe_mise_de_cote = GameState.equipe_active # peut être nulle : c'est _essai_en_cours qui compte
	_essai_en_cours = true
	GameState.slot_actuel = GameState.SLOT_AUCUN
	# Et le mode de combat avec : l'essai pose le mode qu'il joue sur la configuration ACTIVE — c'est
	# `ConfigurationPartie.ecran_de_combat()` que lit `GameState.lancer_combat` pour ouvrir l'une ou l'autre
	# scène — et la valeur d'origine est mise de côté pour être rendue. EN MÉMOIRE SEULEMENT : aucun `.tres`
	# n'est écrit. Une mission impose le stratégique (voir `_le_mode_de_l_essai`).
	var active := ConfigurationPartie.get_active()
	if active != null:
		_mode_mis_de_cote = active.mode_de_combat
		active.mode_de_combat = _le_mode_de_l_essai()


func _restituer() -> void:
	GameState.slot_actuel = int(_slot_mis_de_cote)
	# La configuration avec, sur CE chemin aussi : l'arène a appliqué la sienne avant de lancer le combat, elle
	# rend donc la sienne à la partie.
	ConfigurationPartie.active = _configuration_mise_de_cote
	# Et le mode de combat aussi : un essai ne laisse pas la partie du joueur dans un autre mode, sur les DEUX
	# chemins de retour.
	var active := ConfigurationPartie.get_active()
	if active != null:
		active.mode_de_combat = _mode_mis_de_cote
	# Le système de la partie, rendu tel qu'il était : un essai en d100 ne laisse pas la partie en d100
	# (le sélecteur suit tout seul, voir _remplir_systemes).
	GameState.systeme_de_regles = _systeme_mis_de_cote
	_essai_en_cours = false
	if _equipe_d_essai != null:
		GameState.equipes.erase(_equipe_d_essai)
		_equipe_d_essai = null
	if _equipe_mise_de_cote != null:
		var equipe: PartyData = _equipe_mise_de_cote
		_equipe_mise_de_cote = null
		if not GameState.definir_equipe_active(equipe):
			GameState.equipe_active = equipe # elle explorait : on la remet sans la déranger
	else:
		# La partie n'avait aucune équipe active en entrant : elle n'en a toujours pas.
		GameState.equipe_active = null


## ==============================================================================
## 6. OUTILS
## ==============================================================================

## Le système d'une fiche, lu dans son CHEMIN (« d20 », « d100 » quelque part dans son dossier) : c'est ce
## qui permet de ranger des monstres où l'on veut sous `Resources/Monsters` sans que les deux systèmes ne
## se croisent jamais.
##
## La RÈGLE vit dans GameConstants.systeme_du_chemin, partagée avec l'atelier de l'arène. Rend -1 quand le
## chemin ne dit rien : c'est à l'appelant de décider.
func _systeme_du_chemin(chemin: String) -> int:
	return GameConstants.systeme_du_chemin(chemin)


## Tous les .tres d'un dossier, SOUS-DOSSIERS COMPRIS : c'est ce qui fait que l'arène voit un dossier de
## travail dès qu'on le crée. La RÈGLE vit dans GameConstants.fichiers_de, que l'atelier lit aussi.
## L'ordre est celui du disque, les appelants trient.
func _fichiers(dossier: String) -> PackedStringArray:
	return GameConstants.fichiers_de(dossier)


func _libelle_fiche(chemin: String) -> String:
	if _libelles.has(chemin):
		return str(_libelles[chemin])
	var fiche: FicheEntite = load(chemin)
	var nom: String = fiche.nom if fiche != null else chemin.get_file().get_basename()
	# Dossier affiché entre parenthèses, robuste au slash final : `GameConstants.fichiers_de` colle
	# `dossier + "/"`, donc un dossier écrit avec un slash final donne un « ...//fichier.tres » dont
	# `get_file()` rend une chaîne vide. On nettoie avant de prendre le nom, sans toucher au fichier lu.
	var dossier := chemin.get_base_dir().trim_suffix("/")
	while dossier.ends_with("/"):
		dossier = dossier.trim_suffix("/")
	var dossier_nom := dossier.get_file()
	var libelle := "%s   (%s)" % [nom, dossier_nom]
	_libelles[chemin] = libelle
	return libelle


func _libelle_entree(entree: Dictionary) -> String:
	var creatures := PackedStringArray()
	for groupe in entree.get("groupes", []):
		var fiche: FicheEntite = groupe.get("fiche")
		if fiche == null:
			continue
		var minimum: int = int(groupe.get("min", 1))
		var maximum: int = int(groupe.get("max", minimum))
		var quantite: String = str(minimum) if minimum == maximum else "%d-%d" % [minimum, maximum]
		creatures.append("%s x%s" % [fiche.nom, quantite])
	var detail := " + ".join(creatures)
	var nom: String = str(entree.get("nom", "")).strip_edges()
	if nom.is_empty():
		return detail if not detail.is_empty() else Traduction.texte("DEBUG_COMBAT_ENTREE_TEXT_RENCONTRE")
	return "%s — %s" % [nom, detail] if not detail.is_empty() else nom


func _selectionner_valeur(liste: OptionButton, valeur: int) -> void:
	for i in range(liste.item_count):
		if int(liste.get_item_metadata(i)) == valeur:
			liste.selected = i
			return
	liste.selected = 0


func _choisir_valeur(liste: OptionButton, valeur: int) -> void:
	_selectionner_valeur(liste, valeur)


func _choisir_fiche(liste: OptionButton, fiche: FicheEntite) -> void:
	if fiche.resource_path.is_empty():
		return
	_choisir_chemin(liste, fiche.resource_path)


## Bascule une liste sur l'entrée dont la MÉTADONNÉE est ce chemin (fiche de personnage ou de monstre, voir
## _remplir_joueurs). Un chemin vide, c'est l'entrée « — aucun — », une valeur comme une autre.
##
## Un monstre absent de la liste y est AJOUTÉ plutôt que perdu : la configuration peut restreindre la liste à
## un dossier (`dossier_monstres`), et l'arène ne cache jamais un fichier qu'on lui désigne.
func _choisir_chemin(liste: OptionButton, chemin: String) -> void:
	if chemin.is_empty():
		liste.selected = 0
		return
	for i in range(liste.item_count):
		if str(liste.get_item_metadata(i)) == chemin:
			liste.selected = i
			return
	liste.add_item("   %s   (%s)" % [_libelle_de(chemin), _dossier_de(chemin)])
	liste.set_item_metadata(liste.item_count - 1, chemin)
	liste.selected = liste.item_count - 1


## Le NOM d'une créature, sans son dossier : la moitié de `_libelle_fiche`, pour l'entrée ajoutée.
func _libelle_de(chemin: String) -> String:
	var fiche: FicheEntite = load(chemin)
	return fiche.nom if fiche != null else chemin.get_file().get_basename()


## ==============================================================================
## 7. LA MÉMOIRE DE L'ARÈNE
## ==============================================================================
##
## Un essai se juge souvent en le REJOUANT avec une seule chose changée : l'arène se rappelle donc ses
## choix d'un passage à l'autre.
##
## Ce n'est PAS de la partie : rangé à côté du matériel mis de côté, jamais dans GameState.
##
## On retient des VALEURS — le chemin d'une fiche, la valeur d'une distance — et jamais des index : une
## fiche ajoutée dans un dossier décale tous les index. Seule exception, l'ENTRÉE d'une rencontre, qui n'a
## pas de nom stable : elle se relit dans la table retenue.


## Le CHEMIN de la configuration que le sélecteur montre, ou vide : c'est ce que la mémoire de l'arène
## retient (voir memoriser_les_choix), un index se décalerait dès qu'un fichier s'ajoute.
func _chemin_de_la_configuration(index: int) -> String:
	if index < 0 or index >= _configurations.size():
		return ""
	return _configurations[index]


## Fenêtre de la reprise : pendant qu'un écran rejoue les choix d'un essai, les rebâtiments passent par les
## sélecteurs et leurs gestionnaires, qui ÉCRIVENT la mémoire — la reprise écraserait ses propres choix juste
## avant de les lire. Ce drapeau la fait taire le temps d'un `_ready`, puis il est remis à faux.
static var _reprise_a_faire: bool = false


## Ce que l'arène retient en quittant l'écran (voir _exit_tree : partir lancer un essai, ou rentrer au hub).
##
## Elle se TAIT pendant une reprise : sans cela, le rebâtiment qui accompagne la reprise réécrirait une
## mémoire VIDE avant que la reprise n'y lise quoi que ce soit (voir `_reprise_a_faire`).
func memoriser_les_choix() -> void:
	if _reprise_a_faire:
		return
	var table := ""
	var index_table: int = _choix_table.selected
	if index_table >= 0 and index_table < _tables.size():
		table = _tables[index_table].resource_path
	_memoire = {
		"systeme": int(_choix_systeme.get_item_metadata(_choix_systeme.selected)),
		# La CONFIGURATION par son chemin : le SYSTÈME ne suffit pas, deux configurations peuvent porter
		# le même (« defaut » et « defaut_d20 » sont toutes deux d20). On retient le chemin, pas un index.
		"configuration": _chemin_de_la_configuration(_choix_systeme.selected),
		"table": table,
		"entree": _choix_entree.selected,
		"joueurs": _chemins_des(_choix_joueur),
		"monstres": _chemins_des(_choix_monstre),
		"distances": _valeurs_des(_distances),
		"quantites": _nombres_des(_quantites),
		"nombres_joueur": _nombres_des(_nombres_joueur),
		"niveaux_joueur": _nombres_des(_niveaux_joueur),
		"niveaux_monstre": _nombres_des(_niveaux_monstre),
		"mode_essai": _mode_choisi_a_la_main(),
		# Les MODÈLES PRÉPARÉS partent avec les choix : revenir d'un essai rendrait sinon un emplacement
		# vide de tout ce qu'on y avait mis.
		"prepares": _prepares,
		# La MISSION et la FICHE TERRAIN par leur chemin, comme le reste : revenir d'un essai rend l'arène
		# DANS L'ÉTAT où on l'a laissée.
		"mission": _chemin_de_la_mission_choisie(),
		"terrain": _chemin_du_terrain_choisi(),
		# Le NOMBRE D'EMPLACEMENTS : il décide des RANGÉES, qui se bâtissent AVANT la reprise des choix —
		# c'est `_ready` qui le relit. Clés distinctes de celles des LISTES (« joueurs », « monstres »).
		"nb_joueurs": _nb_joueurs,
		"nb_monstres": _nb_monstres,
	}


## Repose les choix retenus dans les sélecteurs. Rend false s'il n'y avait rien à reprendre.
##
## À appeler APRÈS les _remplir_* (voir _ready) : le système retenu décide quels monstres la liste propose,
## et la rencontre se relit dans la table retenue.
func restaurer_les_choix() -> bool:
	if _memoire.is_empty():
		return false
	# La CONFIGURATION d'abord, par son chemin ; le repli sur le système reste, pour une mémoire écrite par
	# une version antérieure.
	#
	# Elle passe par la PORTE du changement de système : poser `.selected` n'ÉMET PAS `item_selected`, donc
	# la configuration de la PARTIE resterait celle qu'un écran frais vient d'appliquer, et monstres et
	# rencontres se garniraient pour elle. `_sur_systeme_change` est la MÊME porte que le clic.
	var configuration := str(_memoire.get("configuration", ""))
	var retrouvee := false
	if not configuration.is_empty():
		for i in range(_configurations.size()):
			if _configurations[i] == configuration:
				retrouvee = true
				_sur_systeme_change(i)
				break
	if not retrouvee:
		var systeme: int = int(_memoire.get("systeme", -1))
		if systeme >= 0:
			_selectionner_valeur(_choix_systeme, systeme)
			_sur_systeme_change(_choix_systeme.selected)
	# La MISSION reprise, par son CHEMIN comme la configuration : deux missions du même nom ne se confondent
	# pas. Le NOMBRE d'emplacements, lui, a déjà été relu par `_ready` : il décide des rangées.
	if _choix_mission != null:
		_poser_la_mission(str(_memoire.get("mission", "")))
	# La FICHE TERRAIN reprise aussi, et AVANT les listes de camps : elle décide du nombre d'emplacements, donc des
	# rangées que les lignes suivantes vont garnir.
	if _choix_terrain != null:
		_poser_le_terrain(str(_memoire.get("terrain", "")))
	# La rencontre, par le CHEMIN de sa table : un index bougerait si un fichier s'ajoutait.
	var table := str(_memoire.get("table", ""))
	if not table.is_empty():
		for i in range(_tables.size()):
			if _tables[i].resource_path == table:
				_choix_table.selected = i
				_remplir_entrees()
				_choix_entree.selected = clampi(
					int(_memoire.get("entree", 0)), 0, maxi(0, _choix_entree.item_count - 1))
				break
	# Le MODE repris : il ne filtre plus les fiches de la colonne de gauche (les monstres y sont
	# dans tous les modes), mais il impose le mode de l'essai et recadre ses compteurs.
	if _choix_mode != null:
		_selectionner_valeur(_choix_mode, int(_memoire.get("mode_essai", -1)))
	_poser_les_chemins(_choix_joueur, _memoire.get("joueurs", []))
	_poser_les_chemins(_choix_monstre, _memoire.get("monstres", []))
	_poser_les_valeurs(_distances, _memoire.get("distances", []))
	_poser_les_nombres(_quantites, _memoire.get("quantites", []))
	_poser_les_nombres(_nombres_joueur, _memoire.get("nombres_joueur", []))
	_poser_les_nombres(_niveaux_joueur, _memoire.get("niveaux_joueur", []))
	_poser_les_nombres(_niveaux_monstre, _memoire.get("niveaux_monstre", []))
	# Les modèles préparés (voir memoriser_les_choix) : _fiche_preparee les rendra à la ligne qui les
	# réclame, à condition qu'elle porte toujours la même fiche au même niveau.
	_prepares = _memoire.get("prepares", {})
	# ⭐ LES DEUX LISTES SUIVENT LE MODE REPRIS : une fiche terrain ou une mission de l'autre mode que le filtre
	# écarte ne doit pas rester affichée dans la liste. Les signaux sont déjà coupés par `_remplir_l_ecran`.
	_remplir_missions()
	_remplir_terrains()
	return true


## Efface la mémoire, partagée et survivante aux scènes.
static func oublier_les_choix() -> void:
	_memoire = {}


## Les chemins retenus par une famille de listes ("" pour l'entrée « — aucun — »).
func _chemins_des(listes: Array) -> Array:
	var sortie: Array = []
	for liste in listes:
		var bouton := liste as OptionButton
		if bouton == null or bouton.selected < 0:
			sortie.append("")
			continue
		sortie.append(str(bouton.get_item_metadata(bouton.selected)))
	return sortie


## Les valeurs d'énuméré retenues par une famille de listes (les distances).
func _valeurs_des(listes: Array) -> Array:
	var sortie: Array = []
	for liste in listes:
		var bouton := liste as OptionButton
		if bouton == null or bouton.selected < 0:
			sortie.append(-1)
			continue
		sortie.append(int(bouton.get_item_metadata(bouton.selected)))
	return sortie


## Les nombres retenus par une famille de boîtes (quantités et niveaux).
func _nombres_des(boites: Array) -> Array:
	var sortie: Array = []
	for boite in boites:
		sortie.append(int((boite as SpinBox).value))
	return sortie


func _poser_les_chemins(listes: Array, chemins: Array) -> void:
	for i in range(mini(listes.size(), chemins.size())):
		_choisir_chemin(listes[i], str(chemins[i]))


func _poser_les_valeurs(listes: Array, valeurs: Array) -> void:
	for i in range(mini(listes.size(), valeurs.size())):
		var valeur: int = int(valeurs[i])
		if valeur >= 0:
			_selectionner_valeur(listes[i], valeur)


func _poser_les_nombres(boites: Array, nombres: Array) -> void:
	for i in range(mini(boites.size(), nombres.size())):
		(boites[i] as SpinBox).value = float(int(nombres[i]))
