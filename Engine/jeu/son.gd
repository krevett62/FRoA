extends Node

## LE PORTIER DU SON ET DE LA MUSIQUE — un autoload, comme `GameState`, parce qu'il SURVIT aux changements
## de scène : toutes les transitions du jeu passent par `change_scene_to_file`, et un lecteur posé dans une
## scène serait coupé net à chaque passage d'écran (le hub → l'auberge → le marché → la carte).
##
## Le principe est celui des effets visuels (`FicheCapacite.effet_visuel`, `FicheItem.anim_standard`) : une
## fiche porte un `AudioStream`, ce portier le joue ; SANS DONNÉE, RIEN N'EST JOUÉ. Aucune liste de noms de
## fichiers, aucun chemin écrit dans un écran : les écrans DÉSIGNENT (`Son.jouer_musique(region.musique)`),
## ce module POSE.
##
## TROIS SORTES DE LECTURES :
##   • LA MUSIQUE DE CONTEXTE (carte, ville, donjon, menu, combat) : un seul lecteur, `jouer_musique(flux)`.
##     Le MÊME flux redemandé ne redémarre pas (c'est ce qui laisse la musique d'une ville continuer entre le
##     hub, l'auberge, le marché, le temple et l'entraînement) ; `null` éteint la musique.
##   • LA MUSIQUE D'ÉVÉNEMENT (`EvenementVoyage.musique`, courte) : `musique_d_evenement(flux)` la joue une
##     fois, pendant que la musique de fond baisse en fondu, puis la remonte à la fin — fondu-remplacement-
##     reprise. Une musique de contexte demandée pendant l'événement l'annule.
##   • LES EFFETS (`jouer_son(flux)`) : un pool de lecteurs, en parallèle. Le clic de bouton et la rupture de
##     combat passent par le même portier, branchés une seule fois ici.
##
## LES VOLUMES vivent dans `Options` (`user://options.cfg`, réglages du joueur) et sont appliqués aux deux
## bus (`Musique`, `Effets`), créés au démarrage s'ils manquent. `appliquer_volumes()` est rappelé par
## l'écran d'options à chaque changement.
##
## LE FOCUS PERDU met la musique en pause (`stream_paused`) ; il la reprend au retour. Les effets courts
## finissent d'eux-mêmes.

## Les deux bus audio et leurs noms : le lecteur de musique et celui des événements vont sur `Musique`, le
## pool d'effets sur `Effets`. Le volume du joueur vit sur ces bus ; les fondus d'un morceau à l'autre vivent
## sur le `volume_db` des lecteurs, les deux ne se mangent pas.
const BUS_MUSIQUE: String = "Musique"
const BUS_EFFETS: String = "Effets"
## Le plancher d'un fondu : -80 dB est le silence de Godot (linéaire 0 refusé par `linear_to_db`).
const VOLUME_SILENCE_DB: float = -80.0

## Le lecteur de la musique de contexte, celui de la musique d'événement, et le pool des effets.
var _musique: AudioStreamPlayer = null
var _evenement: AudioStreamPlayer = null
var _effets: Array[AudioStreamPlayer] = []
var _prochain_effet: int = 0
## La musique DEMANDÉE (ce que l'écran a voulu), même pendant un fondu : `get_musique_voulue` la rend, et
## c'est elle qui dit « le même flux est déjà demandé, ne redémarre pas ».
var _musique_voulue: AudioStream = null
## Le fondu en cours (un seul à la fois : chaque nouvelle demande tue le précédent).
var _fondu: Tween = null
## Le dernier effet joué — lu par les essais (`Tests/test_son.gd`), jamais par le jeu.
var _dernier_son: AudioStream = null


func _ready() -> void:
	# Les fondus et les musiques tournent même si l'arbre est en pause (un menu modal en pause ne doit pas
	# geler la musique).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_creer_les_bus()
	_creer_les_lecteurs()
	appliquer_volumes()
	var arbre := get_tree()
	if arbre != null:
		arbre.node_added.connect(_sur_noeud_ajoute)
		# Les boutons déjà dans l'arbre (l'autoload démarre avant la scène principale : normalement il n'y en
		# a aucun, mais un bouton posé par un autre autoload serait déjà là).
		_brancher_les_boutons(arbre.root)


## ==============================================================================
## LA MUSIQUE DE CONTEXTE
## ==============================================================================

## La musique d'un écran : la carte, la ville, un étage de donjon, le menu, un combat. `null` = silence
## (aucune musique « qui reste » d'un écran précédent : sans données, rien n'est joué).
## Le MÊME flux déjà demandé ne redémarre pas : l'appel est sûr dans chaque `_ready`, les sous-écrans d'une
## ville se le repassent sans faire sauter la musique.
func jouer_musique(flux: AudioStream, duree_fondu: float = -1.0) -> void:
	if duree_fondu < 0.0:
		duree_fondu = GameConstants.SON_FONDU_MUSIQUE_SECONDES
	if flux == _musique_voulue:
		if _evenement.playing:
			# Un événement court avait baissé la musique de fond : on l'interrompt et on remonte la musique.
			_annuler_evenement()
			_monter_le_volume(_musique, duree_fondu)
		elif flux != null and not _musique.playing:
			# La musique demandée a fini de jouer (un flux non bouclé) : elle repart. Seul un flux EN COURS ne
			# redémarre pas.
			_lancer_musique(flux, duree_fondu)
		return
	_annuler_evenement()
	_kill_fondu()
	_musique_voulue = flux
	if flux == null:
		_eteindre_le_lecteur(_musique, duree_fondu)
		return
	if _musique.playing and _musique.stream != flux:
		# Fondu sortant de l'ancienne musique, puis la nouvelle arrive en fondu entrant.
		var moitie: float = duree_fondu * 0.5
		_fondu = create_tween()
		_fondu.tween_property(_musique, "volume_db", VOLUME_SILENCE_DB, moitie)
		_fondu.tween_callback(_lancer_musique.bind(flux, moitie))
	else:
		_lancer_musique(flux, duree_fondu)


## La musique du LIEU où l'équipe se trouve (`GameState.site_actuel`) : le hub, l'auberge, la taverne, le marché,
## le temple et le centre d'entraînement l'appellent tous, et comme le même flux ne redémarre pas, la musique de
## la ville continue d'un écran à l'autre. Sans site (ou sans musique déclarée) : silence.
func musique_du_site_actuel() -> void:
	var site: FicheSite = GameState.site_actuel
	jouer_musique(site.musique if site != null else null)


## La musique d'un événement court : elle remplace la musique de fond le temps de se jouer (fondu sortant),
## puis la musique de fond revient en fondu entrant. Un deuxième événement remplace le premier.
func musique_d_evenement(flux: AudioStream) -> void:
	if flux == null:
		return
	if _evenement.playing:
		_evenement.stop()
	_evenement.stream = flux
	_evenement.volume_db = 0.0
	_evenement.play()
	if not _musique.playing:
		return
	_kill_fondu()
	_fondu = create_tween()
	_fondu.tween_property(_musique, "volume_db", VOLUME_SILENCE_DB, GameConstants.SON_FONDU_EVENEMENT_SECONDES)


## L'événement a fini de se jouer : la musique de fond revient en fondu entrant, là où elle en est.
func _sur_fin_evenement() -> void:
	_evenement.stream = null
	if _musique.playing:
		_monter_le_volume(_musique, GameConstants.SON_FONDU_EVENEMENT_SECONDES)


## Rend le silence : la musique de contexte tombe en fondu, le lecteur d'événement s'arrête.
func _eteindre_le_lecteur(lecteur: AudioStreamPlayer, duree: float) -> void:
	if lecteur == null:
		return
	if not lecteur.playing:
		lecteur.stream = null
		return
	if duree <= 0.0:
		lecteur.stop()
		lecteur.stream = null
		return
	_fondu = create_tween()
	_fondu.tween_property(lecteur, "volume_db", VOLUME_SILENCE_DB, duree)
	_fondu.tween_callback(_finir_d_eteindre.bind(lecteur))


func _finir_d_eteindre(lecteur: AudioStreamPlayer) -> void:
	lecteur.stop()
	lecteur.stream = null
	lecteur.volume_db = 0.0


## Lance la musique sur le lecteur de contexte, en fondu entrant (ou sec si `duree` vaut zéro).
func _lancer_musique(flux: AudioStream, duree: float) -> void:
	if flux == null:
		return
	_musique.stream = flux
	_musique.volume_db = VOLUME_SILENCE_DB if duree > 0.0 else 0.0
	_musique.play()
	if duree > 0.0:
		_fondu = create_tween()
		_fondu.tween_property(_musique, "volume_db", 0.0, duree)


## Remonte le volume d'un lecteur vers 0 dB (la reprise après un événement, ou une musique baissée qu'on
## redemande). Sans lecture, il n'y a rien à remonter.
func _monter_le_volume(lecteur: AudioStreamPlayer, duree: float) -> void:
	if lecteur == null or not lecteur.playing:
		return
	_kill_fondu()
	if lecteur.volume_db >= 0.0:
		lecteur.volume_db = 0.0
		return
	_fondu = create_tween()
	_fondu.tween_property(lecteur, "volume_db", 0.0, duree)


## Un événement court laisse place à autre chose (nouvelle musique de contexte, nouvel événement) : on
## l'arrête net. La musique de fond a pu être baissée par lui — `jouer_musique` la remet à son niveau.
func _annuler_evenement() -> void:
	if _evenement.playing:
		_evenement.stop()
	_evenement.stream = null


func _kill_fondu() -> void:
	if _fondu != null and _fondu.is_valid():
		_fondu.kill()
	_fondu = null


## ==============================================================================
## LES EFFETS
## ==============================================================================

## Joue un effet court. Null = rien. Rend le lecteur utilisé (le jeu l'ignore ; les essais peuvent le lire).
func jouer_son(flux: AudioStream, volume_db: float = 0.0, hauteur: float = 1.0) -> AudioStreamPlayer:
	if flux == null:
		return null
	var lecteur := _prendre_un_lecteur()
	lecteur.stream = flux
	lecteur.volume_db = volume_db
	lecteur.pitch_scale = hauteur
	lecteur.play()
	_dernier_son = flux
	return lecteur


## Le clic de tous les boutons du jeu (`ConfigurationPartie.son_clic`). Appelé par le branchement global.
func jouer_le_clic_de_bouton() -> void:
	jouer_son(ConfigurationPartie.get_active().son_clic)


## La rupture entre la scène précédente et le combat (`ConfigurationPartie.son_rupture_combat`), au moment
## où `GameState.lancer_combat` change de scène : l'autoload survit au changement, le son passe la porte.
func jouer_rupture_de_combat() -> void:
	jouer_son(ConfigurationPartie.get_active().son_rupture_combat)


## Le premier lecteur libre du pool, sinon le prochain du tourniquet (un effet qui se répète vite ne s'empile
## pas indéfiniment).
func _prendre_un_lecteur() -> AudioStreamPlayer:
	for lecteur in _effets:
		if not lecteur.playing:
			return lecteur
	var choisi := _effets[_prochain_effet]
	_prochain_effet = (_prochain_effet + 1) % _effets.size()
	return choisi


## ==============================================================================
## LES BUS ET LES VOLUMES
## ==============================================================================

## Applique les volumes du joueur (`Options`) aux deux bus. Appelé au démarrage et par l'écran d'options à
## chaque réglage : le changement vaut tout de suite, sans redémarrer.
func appliquer_volumes() -> void:
	_creer_les_bus()
	_appliquer_le_volume(BUS_MUSIQUE, Options.get_volume_musique())
	_appliquer_le_volume(BUS_EFFETS, Options.get_volume_effets())


func _appliquer_le_volume(nom_bus: String, pourcent: int) -> void:
	var index := AudioServer.get_bus_index(nom_bus)
	if index < 0:
		return
	if pourcent <= 0:
		AudioServer.set_bus_mute(index, true)
		return
	AudioServer.set_bus_mute(index, false)
	AudioServer.set_bus_volume_db(index, linear_to_db(float(clampi(pourcent, 0, 100)) / 100.0))


func _creer_les_bus() -> void:
	for nom in [BUS_MUSIQUE, BUS_EFFETS]:
		if AudioServer.get_bus_index(nom) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(index, nom)
		AudioServer.set_bus_send(index, "Master")


## ==============================================================================
## LE FOCUS PERDU
## ==============================================================================

## La fenêtre perd le focus (alt-tab, un clic ailleurs) : la musique se met en pause ; elle reprend au
## retour, à la même position — un événement en cours reste en pause lui aussi, sa fin ne se déclenche donc
## qu'au retour. Les effets courts ne sont pas touchés : ils finissent d'eux-mêmes.
func _notification(what: int) -> void:
	if _musique == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_mettre_la_musique_en_pause(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_mettre_la_musique_en_pause(false)


func _mettre_la_musique_en_pause(en_pause: bool) -> void:
	for lecteur in [_musique, _evenement]:
		if lecteur != null and lecteur.playing:
			lecteur.stream_paused = en_pause


## ==============================================================================
## LE CLIC DES BOUTONS
## ==============================================================================

## Un bouton ajouté à l'arbre (celui de la scène comme ceux des fenêtres construites à la main) reçoit le
## clic générique. Une seule fois par bouton : un bouton déplacé peut repasser par `node_added`.
func _sur_noeud_ajoute(noeud: Node) -> void:
	if noeud is BaseButton:
		_brancher_le_bouton(noeud as BaseButton)


func _brancher_le_bouton(bouton: BaseButton) -> void:
	if not bouton.pressed.is_connected(_jouer_le_clic):
		bouton.pressed.connect(_jouer_le_clic)


func _jouer_le_clic() -> void:
	jouer_le_clic_de_bouton()


func _brancher_les_boutons(noeud: Node) -> void:
	if noeud == null:
		return
	if noeud is BaseButton:
		_brancher_le_bouton(noeud as BaseButton)
	for enfant in noeud.get_children():
		_brancher_les_boutons(enfant)


## ==============================================================================
## LECTEURS ET ACCESSEURS D'ESSAI
## ==============================================================================

func _creer_les_lecteurs() -> void:
	_musique = _creer_un_lecteur(BUS_MUSIQUE)
	_evenement = _creer_un_lecteur(BUS_MUSIQUE)
	_evenement.finished.connect(_sur_fin_evenement)
	for i in range(maxi(1, GameConstants.SON_LECTEURS_EFFETS)):
		_effets.append(_creer_un_lecteur(BUS_EFFETS))


func _creer_un_lecteur(nom_bus: String) -> AudioStreamPlayer:
	var lecteur := AudioStreamPlayer.new()
	lecteur.bus = nom_bus
	add_child(lecteur)
	return lecteur


## Arrête tout et oublie la musique demandée. Appelé par le socle des essais avant chaque suite (`SocleDuProjet`).
func tout_arreter() -> void:
	_kill_fondu()
	_musique_voulue = null
	_dernier_son = null
	for lecteur in _tous_les_lecteurs():
		if lecteur == null:
			continue
		lecteur.stop()
		lecteur.stream = null
		lecteur.stream_paused = false
		lecteur.volume_db = 0.0
		lecteur.pitch_scale = 1.0


func _tous_les_lecteurs() -> Array[AudioStreamPlayer]:
	var liste: Array[AudioStreamPlayer] = []
	if _musique != null:
		liste.append(_musique)
	if _evenement != null:
		liste.append(_evenement)
	liste.append_array(_effets)
	return liste


## La musique logiquement demandée (celle de l'écran en cours), même pendant un fondu.
func get_musique_voulue() -> AudioStream:
	return _musique_voulue


## Le flux réellement posé sur le lecteur de musique.
func get_musique_jouee() -> AudioStream:
	return _musique.stream if _musique != null else null


func est_musique_en_lecture() -> bool:
	return _musique != null and _musique.playing


func get_position_musique() -> float:
	return _musique.get_playback_position() if _musique != null else 0.0


## Le volume du lecteur de musique (pas celui du bus) : la valeur de fondu en cours, en dB. Les essais s'en servent
## pour voir la baisse de l'événement et sa remontée.
func get_volume_musique_db() -> float:
	return _musique.volume_db if _musique != null else 0.0


func est_evenement_en_lecture() -> bool:
	return _evenement != null and _evenement.playing


## Le dernier effet passé par `jouer_son` (clic, rupture, cast, impact...) : lu par les essais seulement.
func get_dernier_son_joue() -> AudioStream:
	return _dernier_son


## Le dernier effet oublié (entre deux vérifications d'un essai).
func oublier_le_dernier_son() -> void:
	_dernier_son = null
