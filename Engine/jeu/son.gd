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


## LA BOUCLE D'UNE MUSIQUE DE CONTEXTE (ville, carte, donjon, combat, menu) : elle tourne tant qu'un écran la
## demande. Les musiques du projet sont importées SANS boucle (`loop=false` dans leur `.import`), et la boucle se
## pose donc ici, à la lecture — le flux reste la donnée de la fiche, le portier décide comment il tourne.
## Une musique d'ÉVÉNEMENT (`musique_d_evenement`), elle, joue UNE FOIS : c'est sa fin qui rend la main à la
## musique de fond. Les deux fonctionnent sur `AudioStreamWAV`, `AudioStreamMP3` et `AudioStreamOggVorbis` ; un
## autre genre de flux n'est pas touché (sans donnée, rien n'est joué).
func _mettre_la_musique_en_boucle(flux: AudioStream) -> void:
	if flux is AudioStreamWAV:
		var wav := flux as AudioStreamWAV
		var echantillons := wav.get_length() * float(wav.mix_rate)
		# `AudioStreamWAV` ne boucle PAS si `loop_end` vaut 0 : il faut la fin du flux en échantillons (vérifié).
		wav.loop_begin = 0
		wav.loop_end = maxi(1, int(roundf(maxf(echantillons, 1.0))))
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif flux is AudioStreamMP3:
		(flux as AudioStreamMP3).loop = true
	elif flux is AudioStreamOggVorbis:
		(flux as AudioStreamOggVorbis).loop = true


## L'inverse pour une musique d'ÉVÉNEMENT : elle doit finir pour que la musique de fond revienne (un même flux
## peut avoir été mis en boucle par une lecture de contexte avant, ou importé bouclé).
func _mettre_la_musique_hors_boucle(flux: AudioStream) -> void:
	if flux is AudioStreamWAV:
		(flux as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif flux is AudioStreamMP3:
		(flux as AudioStreamMP3).loop = false
	elif flux is AudioStreamOggVorbis:
		(flux as AudioStreamOggVorbis).loop = false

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
## Le son long posé par-dessus la musique (`jouer_son_sur_la_musique`) et le niveau de la musique avant la
## baisse : la musique descend le temps que ce son joue et remonte quand il a fini.
var _son_qui_baisse: AudioStreamPlayer = null
var _niveau_musique_avant_baisse: float = 0.0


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
## Elle joue UNE FOIS (non bouclée) : c'est sa fin qui fait revenir la musique de fond (voir `_sur_fin_evenement`).
func musique_d_evenement(flux: AudioStream) -> void:
	if flux == null:
		return
	if _evenement.playing:
		_evenement.stop()
	_mettre_la_musique_hors_boucle(flux)
	_evenement.stream = flux
	_evenement.volume_db = 0.0
	_evenement.play()
	if not _musique.playing:
		return
	_kill_fondu()
	_fondu = create_tween()
	_fondu.tween_property(_musique, "volume_db", VOLUME_SILENCE_DB, GameConstants.SON_FONDU_EVENEMENT_SECONDES)


## LA MUSIQUE DE LA RÉUSSITE D'UN SITE EN EXPLORATION (un point d'intérêt sur la carte, `TYPE_SITE.SITE`) : celle
## de son événement de réussite (`EvenementVoyage.musique`) d'abord, sinon le son de réussite de la fiche
## (`FicheSite.musique_reussite`). ⚠️ PAS de repli générique : `son_site_generique` est le son de l'ARRIVÉE sur
## un lieu, pas celui de sa résolution (auteur, 30 déc. 2026 : « pour la réussite ou l'échec, s'il n'y a pas de
## musique n'utilise pas de repli — le plus important est le son en arrivant pour marquer l'arrivée sur un lieu
## spécial »). Sans musique sur l'événement ni sur la fiche : rien.
## JAMAIS pour une ville (`TYPE_SITE.TOWN`) ni un donjon : un site en ville n'est pas un événement de carte, sa
## musique est celle de son écran (`musique_du_site_actuel`), et un donjon a ses étages (`DonjonEtage.musique`).
## Appelé par `worldmap.gd` quand la récompense est versée : `_resoudre_le_point_d_interet` (réussite de l'épreuve
## ou visite) ET `_livrer_le_butin_attendu` (le combat du lieu est GAGNÉ — même moment, même musique).
##
## ⚠️ LA RÉUSSITE EST À PART DE L'ARRIVÉE SUR LE SITE : la musique du lieu (`FicheSite.musique`) ne rejoue pas
## ici : elle a déjà joué à l'ARRIVÉE (voir `musique_de_site_a_l_arrivee`).
func musique_d_evenement_de_site(site: FicheSite) -> void:
	if site == null or not site.est_un_point_d_interet():
		return
	var flux: AudioStream = null
	if site.evenement_reussite != null and site.evenement_reussite.musique != null:
		flux = site.evenement_reussite.musique
	elif site.musique_reussite != null:
		flux = site.musique_reussite
	if flux == null:
		return
	musique_d_evenement(flux)


## LA MUSIQUE D'UN SITE À L'ARRIVÉE SUR LA CARTE — « comme un événement » : dès que l'équipe arrive sur un site
## autre qu'une ville (un point d'intérêt, un donjon), la musique du lieu (`FicheSite.musique`), sinon le générique
## de repli `ConfigurationPartie.son_site_generique` (demande de l'auteur, 30 déc. 2026 : « pour le 5 justement
## il y a un repli qui est son_site_generique sur la configuration »), joue une fois par-dessus la musique de
## zone, qui baisse en fondu puis revient (voir `musique_d_evenement`). Jamais pour une ville : sa musique est
## celle de son écran (`musique_du_site_actuel`), pas un événement de carte. Sans aucune donnée ni générique : rien.
##
## ⚠️ L'ÉVÉNEMENT DE RÉUSSITE EST À PART DE L'ARRIVÉE : sa musique (`evenement_reussite.musique`,
## `FicheSite.musique_reussite`) ne joue PAS ici — elle joue quand l'événement se résout (voir
## `musique_d_evenement_de_site`).
func musique_de_site_a_l_arrivee(site: FicheSite) -> void:
	if site == null or site.est_une_ville():
		return
	var flux: AudioStream = site.musique if site.musique != null \
		else ConfigurationPartie.get_active().son_site_generique
	musique_d_evenement(flux)


## L'ÉCHEC D'UN SITE EN EXPLORATION (l'ÉPREUVE ratée) : la musique de son événement d'échec
## (`EvenementVoyage.musique`) d'abord, sinon le son d'échec de la fiche (`FicheSite.musique_echec`). ⚠️ PAS de
## repli générique (même règle que la réussite). Sans musique sur l'événement ni sur la fiche : rien. Seulement
## pour un point d'intérêt (jamais une ville). ⚠️ Un COMBAT perdu ne passe pas ici : il joue sa propre défaite
## (`son_defaite`) et ramène au hub (auteur, 30 déc. 2026).
func musique_d_evenement_d_echec_de_site(site: FicheSite) -> void:
	if site == null or not site.est_un_point_d_interet():
		return
	var flux: AudioStream = null
	if site.evenement_echec != null and site.evenement_echec.musique != null:
		flux = site.evenement_echec.musique
	elif site.musique_echec != null:
		flux = site.musique_echec
	if flux == null:
		return
	musique_d_evenement(flux)


## LA MUSIQUE COURTE D'UN ÉVÉNEMENT MAJEUR DE VOYAGE (`Major/`, ceux que les régions déclarent et que
## `Voyage.tirer_evenements` tire) : celle de l'événement (`EvenementVoyage.musique`), sinon le générique de repli
## `ConfigurationPartie.son_evenement_majeur_generique`. Appelé par `worldmap.gd` à chaque événement d'étape.
func musique_d_evenement_majeur(evenement: EvenementVoyage) -> void:
	if evenement == null:
		return
	musique_d_evenement(
		evenement.musique if evenement.musique != null else ConfigurationPartie.get_active().son_evenement_majeur_generique
	)


## LA MUSIQUE COURTE D'UN ÉVÉNEMENT MINEUR (la « route calme », `Minor/`) : celle de l'événement, sinon le
## générique de repli `ConfigurationPartie.son_evenement_mineur_generique` — un petit son pour un petit événement.
func musique_d_evenement_mineur(evenement: EvenementVoyage) -> void:
	if evenement == null:
		return
	musique_d_evenement(
		evenement.musique if evenement.musique != null else ConfigurationPartie.get_active().son_evenement_mineur_generique
	)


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
## Une musique de CONTEXTE boucle (voir `_mettre_la_musique_en_boucle`) : ville, carte, donjon, combat et menu
## tournent tant qu'un écran les demande, même si leur `.import` dit `loop=false`.
func _lancer_musique(flux: AudioStream, duree: float) -> void:
	if flux == null:
		return
	_mettre_la_musique_en_boucle(flux)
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


## UN SON POSÉ PAR-DESSUS LA MUSIQUE (le repos à l'auberge, le repos au campement) : le son joue, et la musique
## de fond descend à `GameConstants.SON_VOLUME_SOUS_UN_SON_DB` en fondu le temps qu'il joue, puis remonte à son
## niveau d'avant quand le son a fini — on entend le son au lieu de le deviner sous la musique.
## Sans musique en cours (ou pendant un événement qui l'a déjà fait taire), le son joue simplement.
## Rend le lecteur du pool (le jeu l'ignore ; les essais peuvent le lire), `null` sans flux.
func jouer_son_sur_la_musique(flux: AudioStream) -> AudioStreamPlayer:
	var lecteur := jouer_son(flux)
	if lecteur == null:
		return null
	if not lecteur.finished.is_connected(_sur_fin_du_son_qui_baisse):
		lecteur.finished.connect(_sur_fin_du_son_qui_baisse.bind(lecteur))
	_son_qui_baisse = lecteur
	if _musique == null or not _musique.playing or (_evenement != null and _evenement.playing):
		return lecteur
	_niveau_musique_avant_baisse = _musique.volume_db
	var cible := minf(_niveau_musique_avant_baisse, GameConstants.SON_VOLUME_SOUS_UN_SON_DB)
	_kill_fondu()
	_fondu = create_tween()
	_fondu.tween_property(_musique, "volume_db", cible, GameConstants.SON_FONDU_BAISSE_SECONDES)
	return lecteur


## Le son qui avait baissé la musique a fini : la musique remonte à son niveau d'avant, en fondu.
func _sur_fin_du_son_qui_baisse(lecteur: AudioStreamPlayer) -> void:
	if lecteur != _son_qui_baisse:
		return
	_son_qui_baisse = null
	if _musique == null or not _musique.playing:
		return
	if _evenement != null and _evenement.playing:
		return
	if _musique.volume_db >= _niveau_musique_avant_baisse:
		return
	_kill_fondu()
	_fondu = create_tween()
	_fondu.tween_property(_musique, "volume_db", _niveau_musique_avant_baisse, GameConstants.SON_FONDU_BAISSE_SECONDES)


## Le clic de tous les boutons du jeu (`ConfigurationPartie.son_clic`). Appelé par le branchement global.
func jouer_le_clic_de_bouton() -> void:
	jouer_son(ConfigurationPartie.get_active().son_clic)


## La rupture entre la scène précédente et le combat (`ConfigurationPartie.son_rupture_combat`), au moment
## où `GameState.lancer_combat` change de scène : l'autoload survit au changement, le son passe la porte.
func jouer_rupture_de_combat() -> void:
	jouer_son(ConfigurationPartie.get_active().son_rupture_combat)


## L'IMPACT D'UN COUP QUI TOUCHE : celui de l'arme tenue (`FicheItem.son_impact`), sinon l'attaque naturelle de la
## créature (`FicheEntite.son_impact`), sinon le son GÉNÉRIQUE de repli de la configuration
## (`ConfigurationPartie.son_impact_generique`). Appelé par `ActionsDeCombat.resoudre_un_coup`, une seule fois
## pour les deux écrans de combat.
func jouer_le_son_d_impact(arme: FicheItem, attaquant: FicheEntite) -> void:
	if arme != null and arme.son_impact != null:
		jouer_son(arme.son_impact)
	elif attaquant != null and attaquant.son_impact != null:
		jouer_son(attaquant.son_impact)
	else:
		jouer_son(ConfigurationPartie.get_active().son_impact_generique)


## LE SON D'UN COUP QUI RATE : le générique de la configuration (`ConfigurationPartie.son_esquive_generique`).
## Aucun impact ne joue pour un coup raté : seul celui-ci, s'il est configuré.
func jouer_le_son_de_coup_rate() -> void:
	jouer_son(ConfigurationPartie.get_active().son_esquive_generique)


## LE SON D'UN COUP CRITIQUE (`ConfigurationPartie.son_critique_generique`), joué EN PLUS de l'impact quand le
## coup qui touche est critique : la fiche ne porte pas de son de critique, celui-ci est donc toujours générique.
func jouer_le_son_de_coup_critique() -> void:
	jouer_son(ConfigurationPartie.get_active().son_critique_generique)


## LE SON DE LANCEMENT (le « cast ») d'une capacité : celui de la fiche (`FicheCapacite.son`), sinon le son
## GÉNÉRIQUE de repli (`ConfigurationPartie.son_cast_generique`). Appelé par `ActionsDeCombat.lancer_une_capacite`
## (les deux écrans de combat) et `LancementsDeCamp.lancer` (au camp).
func jouer_le_son_de_cast(cap: FicheCapacite) -> void:
	if cap == null:
		return
	jouer_son(cap.son if cap.son != null else ConfigurationPartie.get_active().son_cast_generique)


## LE SON DE L'EFFET d'une capacité, APRÈS son lancement : celui de la fiche (`FicheCapacite.son_effet`), sinon le
## son GÉNÉRIQUE de la configuration qui convient à la NATURE de la capacité (`FicheCapacite.get_nature_sonore`) :
## dégâts, soin, renfort ou affaiblissement. Une capacité qui ne fait rien de ces quatre choses ne sonne pas
## d'effet — et sans donnée, rien n'est joué. Appelé par `combat.gd` et `combat_tactical.gd` quand l'effet se pose.
func jouer_le_son_d_effet(cap: FicheCapacite) -> void:
	if cap == null:
		return
	if cap.son_effet != null:
		jouer_son(cap.son_effet)
		return
	var configuration := ConfigurationPartie.get_active()
	match cap.get_nature_sonore():
		GameConstants.Effect.DAMAGE:
			jouer_son(configuration.son_effet_degats)
		GameConstants.Effect.HEAL:
			jouer_son(configuration.son_effet_soin)
		GameConstants.Effect.BOOST:
			jouer_son(configuration.son_effet_boost)
		GameConstants.Effect.CURSE:
			jouer_son(configuration.son_effet_malediction)
		_:
			pass


## LE SON D'UNE PORTE FRANCHIE (donjon) : celui du placeable de la porte s'il en déclare un
## (`FichePlaceable.son_usage`), sinon celui de l'étage (`DonjonEtage.son_porte`), sinon le repli générique
## `ConfigurationPartie.son_porte_generique`. Appelé par `dungeon.gd` au moment où la porte s'ouvre (touche
## E) — plus en marchant : les portes se franchissent par le geste.
func jouer_le_son_de_porte(placeable: FichePlaceable, etage: DonjonEtage) -> void:
	if placeable != null and placeable.son_usage != null:
		jouer_son(placeable.son_usage)
		return
	if etage != null and etage.son_porte != null:
		jouer_son(etage.son_porte)
		return
	jouer_son(ConfigurationPartie.get_active().son_porte_generique)


## LE SON D'UN VERROU QUI TIENT : joué quand on essaie d'ouvrir ou de franchir une porte ou un placeable
## VERROUILLÉ. Celui de la fiche (`FichePlaceable.son_verrouille`) d'abord, sinon le repli générique
## `ConfigurationPartie.son_verrouille_generique`. Sans l'un ni l'autre : rien.
func jouer_le_son_de_verrouille(placeable: FichePlaceable) -> void:
	if placeable != null and placeable.son_verrouille != null:
		jouer_son(placeable.son_verrouille)
		return
	jouer_son(ConfigurationPartie.get_active().son_verrouille_generique)


## LE SON D'UN PIÈGE QUI SE DÉCLENCHE : celui du placeable piégé (`FichePlaceable.son_piege`) d'abord, sinon
## celui de la fiche du piège (`FichePiege.son`), sinon le repli générique
## `ConfigurationPartie.son_piege_generique`. Une case piégée sans fiche (`placeable` nul) et sans générique
## reste silencieuse, comme toujours.
func jouer_le_son_de_piege(placeable: FichePlaceable, fiche_piege: FichePiege) -> void:
	if placeable != null and placeable.son_piege != null:
		jouer_son(placeable.son_piege)
		return
	if fiche_piege != null and fiche_piege.son != null:
		jouer_son(fiche_piege.son)
		return
	jouer_son(ConfigurationPartie.get_active().son_piege_generique)


## LE SON D'UN INDICE DE CHECK PASSIF RÉUSSI (donjon) : le repli générique de la configuration
## (`ConfigurationPartie.son_indice_generique`). Sans donnée : rien n'est joué, comme toujours.
func jouer_le_son_d_indice() -> void:
	jouer_son(ConfigurationPartie.get_active().son_indice_generique)


## LA FIN D'UN COMBAT, en un seul geste : la MUSIQUE DE COMBAT s'éteint (fondu sortant) et le son de l'issue
## joue — `son_fuite`, sinon `son_victoire`, sinon `son_defaite` (configuration du jeu). Appelé par
## `combat.gd` et `combat_tactical.gd` au moment où le panneau de résultat paraît.
##
## ⚠️ La musique s'arrête ICI, et pas seulement parce que la scène de retour la remplace : en jeu normal la
## ville, la carte ou le donjon redemandent la leur aussitôt, mais l'ARÈNE DE MISE AU POINT (`GameConstants.
## DEBUG_COMBAT`) n'en demande aucune — sans cette extinction, la musique de combat continuait d'y tourner
## après la fin (vu par l'auteur le 30 déc. 2026 : « la musique joue mais ne s'arrête pas à la fin du combat »).
func terminer_le_combat(victoire: bool, fuite: bool = false) -> void:
	jouer_musique(null)
	var configuration := ConfigurationPartie.get_active()
	if fuite:
		jouer_son(configuration.son_fuite)
	elif victoire:
		jouer_son(configuration.son_victoire)
	else:
		jouer_son(configuration.son_defaite)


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

## L'APPLICATION perd le focus (alt-tab, un clic ailleurs) : la musique se met en pause ; elle reprend au
## retour, à la même position — un événement en cours reste en pause lui aussi, sa fin ne se déclenche donc
## qu'au retour. Les effets courts ne sont pas touchés : ils finissent d'eux-mêmes.
##
## ⚠️ SEULEMENT `APPLICATION_FOCUS_OUT/IN`, PAS `WM_WINDOW_FOCUS_OUT/IN` : ouvrir une sous-fenêtre du jeu — un
## dialogue de choix, un menu déroulant (`AcceptDialog`, `ConfirmationDialog`, `PopupMenu`…) — envoie
## `WM_WINDOW_FOCUS_OUT` à la fenêtre principale alors que l'application a toujours le focus. Écouter ce signal
## mettait la musique en PAUSE à chaque menu (constaté par l'auteur le 30 déc. 2026 : « quand on ouvre un menu
## avec sélection de choix, la musique s'arrête »), et elle n'en revenait jamais : à la fermeture le lecteur,
## en pause, ne répond plus `playing`, donc la reprise ne le touchait pas.
func _notification(what: int) -> void:
	if _musique == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mettre_la_musique_en_pause(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_mettre_la_musique_en_pause(false)


func _mettre_la_musique_en_pause(en_pause: bool) -> void:
	for lecteur in [_musique, _evenement]:
		if lecteur == null:
			continue
		if en_pause:
			# Un lecteur déjà en pause ne reçoit rien de plus ; `playing` est faux pour un lecteur en pause.
			if lecteur.playing and not lecteur.stream_paused:
				lecteur.stream_paused = true
		elif lecteur.stream_paused:
			# La reprise ne teste PAS `playing` : un lecteur gelé par `stream_paused` n'est plus « playing ».
			lecteur.stream_paused = false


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
	_son_qui_baisse = null
	_niveau_musique_avant_baisse = 0.0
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


## La musique est-elle GELÉE (l'application a perdu le focus : voir `_notification`) ? Lu par les essais.
func est_musique_en_pause() -> bool:
	return _musique != null and _musique.stream_paused


func get_position_musique() -> float:
	return _musique.get_playback_position() if _musique != null else 0.0


## Le volume du lecteur de musique (pas celui du bus) : la valeur de fondu en cours, en dB. Les essais s'en servent
## pour voir la baisse de l'événement et sa remontée.
func get_volume_musique_db() -> float:
	return _musique.volume_db if _musique != null else 0.0


func est_evenement_en_lecture() -> bool:
	return _evenement != null and _evenement.playing


## Le flux réellement posé sur le lecteur d'événement (les essais s'en servent pour voir quel repli a joué).
func get_evenement_joue() -> AudioStream:
	return _evenement.stream if _evenement != null else null


## Le dernier effet passé par `jouer_son` (clic, rupture, cast, impact...) : lu par les essais seulement.
func get_dernier_son_joue() -> AudioStream:
	return _dernier_son


## Le dernier effet oublié (entre deux vérifications d'un essai).
func oublier_le_dernier_son() -> void:
	_dernier_son = null
