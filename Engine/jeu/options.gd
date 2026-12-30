class_name Options
extends RefCounted

## Les réglages du joueur, ceux qui valent pour les parties à venir : ils vivent dans `user://options.cfg`, et
## jamais dans une sauvegarde — changer un réglage ici ne touche aucune partie en cours.
##
## Ne pas confondre avec GameConstants : une CONSTANTE se règle dans le code et donne la valeur de DÉPART, lue
## quand le fichier n'existe pas encore ; un RÉGLAGE se règle en jeu, et le fichier garde le choix du joueur.
##
## En ajouter un, c'est une clé et deux fonctions, pas un nouveau système.

const CHEMIN_DEFAUT: String = "user://options.cfg"
const SECTION: String = "jeu"
const CLE_MODE: String = "mode_sauvegarde_par_defaut"
## La langue du jeu : un code (`fr`, `en`…). Vide tant que le joueur n'a rien choisi — le jeu démarre alors
## dans sa langue source (voir Traduction.appliquer_la_langue_des_options, seul lecteur, et l'écran d'options
## qui seul l'écrit).
const CLE_LANGUE: String = "langue"
## Les PV de départ au niveau 1 : `GameConstants.PV_MAX_AU_NIVEAU_1` est le défaut du réglage (le repli d'une
## installation neuve), le joueur peut en décider autrement. Lu au moment où l'on crée un personnage de niveau
## 1 (voir FicheEntite), jamais relu après coup.
const CLE_PV_MAX_NIVEAU_1: String = "pv_max_niveau_1"
## Les PV maximaux à la montée de niveau, même contrat : `GameConstants.PV_MAX_A_LA_MONTEE` est le repli. Il se
## lit au moment de la montée, donc il vaut aussi pour les parties EN COURS, là où `pv_max_niveau_1` ne
## concerne que les personnages à venir.
const CLE_PV_MAX_A_LA_MONTEE: String = "pv_max_a_la_montee"
## Les PV des ennemis : chaque créature ennemie TIRE ses points de vie de ses dés de vie au début d'une
## rencontre. Le repli est dans la règle : une fiche sans dés de vie écrits (tout le bestiaire du d100) garde ses
## PV. Vaut pour tout ce qui entre en scène (bandes, renforts, alliés invoqués, métamorphose), jamais un héros
## (voir `FicheEntite.tirer_les_pv_de_ses_des_de_vie`, le seul lecteur). Sans fichier d'options, repli sur
## `GameConstants.PV_DES_ENNEMIS_TIRES`.
const CLE_PV_DES_ENNEMIS_TIRES: String = "pv_des_ennemis_tires"
## La recopie des parchemins n'échoue jamais : le réglage neutralise le jet de recopie (voir
## `Parchemins.recopier`). `false` est le défaut et c'est la règle du jeu : le jet décide. Ne touche QUE la
## recopie — le jet d'un LANCER depuis un parchemin reste toujours demandé.
const CLE_RECOPIE_INFAILLIBLE: String = "recopie_des_parchemins_infaillible"
## Un parchemin raté survit-il ? `false` est le défaut et c'est la règle du jeu (un échec dévore le parchemin).
## Activé, l'échec épargne l'objet mais rien n'est gratuit : la RECOPIE laisse 24 h avant de retenter le même
## sort (voir `GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES`), et un LANCER raté ne coûte que son geste. Ne
## concerne que l'échec : une recopie RÉUSSIE consomme le parchemin.
const CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC: String = "parchemins_survivent_a_l_echec"
## Les signes porte-bonheur : `true` est le défaut et c'est la règle du jeu — un personnage de d20 TIRE son signe
## de chance en arrivant (voir `SignesDeChance.donner_a`). Le réglage est une porte de sortie pour qui n'en veut
## pas. Il ne touche que le tirage (le dossier reste `GameConstants.DOSSIER_SIGNES_DE_CHANCE`) et vaut pour les
## personnages qui ARRIVENT : qui a déjà son signe le garde.
const CLE_SIGNES_DE_CHANCE: String = "signes_de_chance"
## Comment on crée un personnage, et avec quelle puissance.
##
## C'est le réglage du joueur, pas la règle du jeu : la configuration d'un jeu
## (`ConfigurationPartie.methode_caracteristiques`) donne la valeur de DÉPART, avec deux exceptions :
##   • un jeu qui annonce AUCUNE a raison contre le joueur (le d100 ne distribue rien) : l'écran grise son choix ;
##   • le jet ÉCRIT dans la configuration reste lu tant que le joueur n'a pas choisi de puissance
##     (`a_une_puissance_choisie`) : un jeu qui annonce « 27 » continue de le faire.
## Les seuls lecteurs sont `CreationPersonnage.get_methode` et `.get_jet`.
const CLE_METHODE_CREATION: String = "methode_creation"
const CLE_PUISSANCE_CREATION: String = "puissance_creation"

## Le volume de la MUSIQUE et celui des EFFETS, en pour cent (0 = muet, 100 = plein). Sans fichier d'options,
## repli sur `GameConstants.SON_VOLUME_MUSIQUE_DEFAUT` / `SON_VOLUME_EFFETS_DEFAUT`. L'autoload `Son` les lit
## et les applique aux bus audio (`Son.appliquer_volumes`) ; l'écran d'options les règle et rappelle cette
## application. Ce sont des réglages du joueur : aucune sauvegarde de partie n'en porte.
const CLE_VOLUME_MUSIQUE: String = "volume_musique"
const CLE_VOLUME_EFFETS: String = "volume_effets"

## Le fichier des options, modifiable comme `GameState.dossier_sauvegardes`.
static var chemin: String = CHEMIN_DEFAUT


## Relit le fichier, ou rend un ConfigFile vide s'il n'existe pas encore (installation neuve, ou joueur qui n'a
## jamais ouvert l'écran d'options).
static func _lire() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(chemin)
	return config


## Le dossier peut ne pas exister et `ConfigFile.save` ne le crée pas : il échoue alors sur ERR_FILE_CANT_OPEN.
## On le crée donc, comme le fait l'écriture des sauvegardes (voir GameState._assurer_dossier_sauvegardes).
static func _ecrire(config: ConfigFile) -> void:
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := config.save(chemin)
	if erreur != OK:
		push_error("Impossible d'écrire les options (%s) : %s" % [chemin, str(erreur)])


## Le mode de sauvegarde des parties à venir, celui que recevra la prochaine partie créée (voir
## GameState.nouvelle_partie). Il ne change rien à une partie déjà commencée : son mode est dans sa sauvegarde
## (voir SaveData.mode_sauvegarde).
static func get_mode_par_defaut() -> GameConstants.ModeSauvegarde:
	var depart := GameConstants.ModeSauvegarde.MANUEL if GameConstants.SAUVEGARDE_MANUELLE \
		else GameConstants.ModeSauvegarde.HARDCORE
	return _lire().get_value(SECTION, CLE_MODE, depart) as GameConstants.ModeSauvegarde


static func set_mode_par_defaut(mode: GameConstants.ModeSauvegarde) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_MODE, int(mode))
	_ecrire(config)


## Les PV de départ au niveau 1 : au MAXIMUM du dé de vie, ou lancés comme à chaque montée de niveau (voir
## FicheEntite._preparer_le_niveau_1, seul lecteur avec ses jumeaux MP et SP). Sans fichier d'options, repli sur
## `GameConstants.PV_MAX_AU_NIVEAU_1`. Une partie existante n'est pas concernée : ses PV sont dans sa
## sauvegarde.
static func get_pv_max_niveau_1() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PV_MAX_NIVEAU_1, GameConstants.PV_MAX_AU_NIVEAU_1))


static func set_pv_max_niveau_1(valeur: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PV_MAX_NIVEAU_1, valeur)
	_ecrire(config)


## Les PV maximaux à la montée de niveau : le dé de vie de la classe au MAXIMUM à chaque montée, ou lancé (voir
## FicheEntite.augmenter_niveau, seul lecteur avec ses jumeaux MP et SP). Sans fichier d'options, repli sur la
## constante, comme pour les PV de niveau 1.
static func get_pv_max_a_la_montee() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PV_MAX_A_LA_MONTEE, GameConstants.PV_MAX_A_LA_MONTEE))


static func set_pv_max_a_la_montee(valeur: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PV_MAX_A_LA_MONTEE, valeur)
	_ecrire(config)


## Les PV des ennemis : TIRÉS de leurs dés de vie au début de chaque rencontre, au lieu d'être lus dans leur
## fiche (voir `FicheEntite.tirer_les_pv_de_ses_des_de_vie`). Sans fichier d'options, repli sur la constante ; lu
## au moment où une bande se forme, donc aucune sauvegarde touchée.
static func get_pv_des_ennemis_tires() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PV_DES_ENNEMIS_TIRES, GameConstants.PV_DES_ENNEMIS_TIRES))


static func set_pv_des_ennemis_tires(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PV_DES_ENNEMIS_TIRES, actif)
	_ecrire(config)


## La recopie des parchemins n'échoue jamais : la recopie n'est même pas JETÉE — le sort entre au grimoire et le
## parchemin est consommé comme toujours. Ne concerne que la recopie. Sans fichier d'options, `false`.
static func get_recopie_des_parchemins_infaillible() -> bool:
	return bool(_lire().get_value(SECTION, CLE_RECOPIE_INFAILLIBLE, false))


static func set_recopie_des_parchemins_infaillible(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_RECOPIE_INFAILLIBLE, actif)
	_ecrire(config)


## Un parchemin raté survit : un échec ne consomme plus l'objet, ni en le recopiant ni en le lançant (voir
## `CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC`). Sans fichier d'options, `false` : l'échec dévore le parchemin.
static func get_parchemins_survivent_a_l_echec() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC, false))


static func set_parchemins_survivent_a_l_echec(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC, actif)
	_ecrire(config)


## Les signes porte-bonheur : le tirage du signe de chance à l'arrivée d'un personnage de d20 (voir
## `SignesDeChance.donner_a`, seul lecteur). Sans fichier d'options, `true` : c'est le comportement du jeu.
static func get_signes_de_chance_actifs() -> bool:
	return bool(_lire().get_value(SECTION, CLE_SIGNES_DE_CHANCE, true))


static func set_signes_de_chance_actifs(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_SIGNES_DE_CHANCE, actif)
	_ecrire(config)


## La méthode de création choisie par le joueur. `depart` est ce que le JEU annonce (sa configuration) : c'est
## lui qui répond tant que le joueur n'a rien choisi, et un jeu qui annonce AUCUNE ne passe jamais ici (voir
## CreationPersonnage.get_methode, seul lecteur).
static func get_methode_creation(depart: GameConstants.MethodeCaracteristiques) -> GameConstants.MethodeCaracteristiques:
	return _lire().get_value(SECTION, CLE_METHODE_CREATION, int(depart)) as GameConstants.MethodeCaracteristiques


static func set_methode_creation(methode: GameConstants.MethodeCaracteristiques) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_METHODE_CREATION, int(methode))
	_ecrire(config)


## La puissance choisie par le joueur — elle seule, défaut STANDARD. C'est `a_une_puissance_choisie` qui dit
## si le joueur a parlé : sans choix, c'est le jet écrit dans la configuration du jeu qui décide (voir
## CreationPersonnage.get_jet).
static func get_puissance_creation() -> GameConstants.PuissanceCaracteristiques:
	var depart := int(GameConstants.PuissanceCaracteristiques.STANDARD)
	return _lire().get_value(SECTION, CLE_PUISSANCE_CREATION, depart) as GameConstants.PuissanceCaracteristiques


static func set_puissance_creation(puissance: GameConstants.PuissanceCaracteristiques) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PUISSANCE_CREATION, int(puissance))
	_ecrire(config)


## Le joueur a-t-il choisi sa puissance ? Tant que non, c'est le jet ÉCRIT dans la configuration du jeu qui est
## lu — un jeu qui annonce « 27 » continue donc de le faire.
static func a_une_puissance_choisie() -> bool:
	return _lire().has_section_key(SECTION, CLE_PUISSANCE_CREATION)


## Le volume de la musique, en pour cent. Une valeur écrite hors bornes est ramenée entre 0 et 100.
static func get_volume_musique() -> int:
	var valeur := int(_lire().get_value(SECTION, CLE_VOLUME_MUSIQUE, GameConstants.SON_VOLUME_MUSIQUE_DEFAUT))
	return clampi(valeur, 0, 100)


static func set_volume_musique(pourcent: int) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_VOLUME_MUSIQUE, clampi(pourcent, 0, 100))
	_ecrire(config)


## Le volume des effets, en pour cent. Même contrat que celui de la musique.
static func get_volume_effets() -> int:
	var valeur := int(_lire().get_value(SECTION, CLE_VOLUME_EFFETS, GameConstants.SON_VOLUME_EFFETS_DEFAUT))
	return clampi(valeur, 0, 100)


static func set_volume_effets(pourcent: int) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_VOLUME_EFFETS, clampi(pourcent, 0, 100))
	_ecrire(config)


## La langue du jeu. Vide tant que le joueur n'a rien choisi : le jeu reste alors dans sa langue source
## (`Traduction.LANGUE_SOURCE`). Un code dont le catalogue a disparu depuis retombe aussi sur la source.
static func get_langue() -> String:
	return str(_lire().get_value(SECTION, CLE_LANGUE, ""))


static func set_langue(code: String) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_LANGUE, code)
	_ecrire(config)


## ==============================================================================
## LES TOUCHES DU JOUEUR — une section À PART dans le fichier (`touches`)
## ==============================================================================
## Une clé par ACTION (`deplacer_avant`, `camp`, `journal`, `fiche_1`…) et le code de la touche Godot (`Key`)
## comme valeur. Le NOM des actions et leurs touches par défaut vivent dans `Touches` (Engine/jeu/touches.gd),
## seul lecteur : ici, on ne fait que garder le choix du joueur dans le fichier.
##
## ⚠️ Ce sont les touches de TOUT le jeu, lues à chaque appui : changer un réglage vaut tout de suite, sans
## redémarrer. Sans fichier d'options (ou sans la clé), c'est le défaut de `Touches` qui répond.
const SECTION_TOUCHES: String = "touches"


static func get_touche(action: StringName, defaut: Key) -> Key:
	return int(_lire().get_value(SECTION_TOUCHES, String(action), int(defaut))) as Key


static func set_touche(action: StringName, touche: Key) -> void:
	var config := _lire()
	config.set_value(SECTION_TOUCHES, String(action), int(touche))
	_ecrire(config)


## Le joueur a-t-il choisi une touche pour cette action ? Sans choix, c'est le défaut de `Touches` qui s'applique.
static func a_choisi_la_touche(action: StringName) -> bool:
	return _lire().has_section_key(SECTION_TOUCHES, String(action))


## Efface le choix du joueur pour cette action : elle reprend la touche par défaut de `Touches`.
## Sans choix écrit (section ou clé absente), il n'y a rien à effacer : on ne touche pas au fichier.
static func effacer_touche(action: StringName) -> void:
	var config := _lire()
	if not config.has_section_key(SECTION_TOUCHES, String(action)):
		return
	config.erase_section_key(SECTION_TOUCHES, String(action))
	_ecrire(config)
