class_name Options
extends RefCounted

## ⭐⭐⭐ LES RÉGLAGES DU JOUEUR, ceux qui valent pour les parties À VENIR (demande de l'auteur, 7 déc.
## 2026 : l'écran d'options du menu principal). Ils vivent dans un fichier à part, `user://options.cfg`,
## et JAMAIS dans une sauvegarde : changer un réglage ici ne touche aucune partie en cours.
##
## ⚠️⚠️ NE PAS CONFONDRE AVEC GameConstants : une CONSTANTE se règle dans le code, c'est le point de
## départ d'une installation neuve ; un RÉGLAGE se règle en jeu, et le fichier garde le choix du joueur.
## C'est la constante qui donne la valeur de DÉPART, lue quand le fichier n'existe pas encore.
##
## ⚠️ En ajouter un, c'est une clé et deux fonctions, pas un nouveau système : le mode de sauvegarde en
## était le premier, les PV de niveau 1 sont le second (8 déc. 2026).

const CHEMIN_DEFAUT: String = "user://options.cfg"
const SECTION: String = "jeu"
const CLE_MODE: String = "mode_sauvegarde_par_defaut"
## ⭐⭐⭐ LES PV DE DÉPART AU NIVEAU 1 (demande de l'auteur, 8 déc. 2026 : « on peut déjà ajouter hp max au
## niveau 1 (on a déjà la variable pour ça, défaut sur faux) »).
## ⚠️⚠️ LA CONSTANTE `GameConstants.PV_MAX_AU_NIVEAU_1` NE DISPARAÎT PAS, et c'est exactement le contrat de
## ce fichier : « c'est la constante qui donne la valeur de DÉPART, lue quand le fichier n'existe pas
## encore ». Elle devient ici le défaut du RÉGLAGE — l'installation neuve garde le comportement réglé dans
## le code, et le joueur peut en décider autrement sans qu'on touche à une ligne de code.
## ⚠️ Elle vaut pour les parties À VENIR : elle est lue au moment où l'on crée un personnage de niveau 1
## (voir FicheEntite), jamais relue après coup.
const CLE_PV_MAX_NIVEAU_1: String = "pv_max_niveau_1"
## ⭐⭐⭐ LES PV MAXIMAUX À LA MONTÉE DE NIVEAU (demande de l'auteur, 8 déc. 2026). Même contrat, même
## défaut de repli : `GameConstants.PV_MAX_A_LA_MONTEE` est la valeur d'une installation neuve, et le
## joueur peut en décider autrement.
## ⚠️⚠️ IL SE LIT AU MOMENT DE LA MONTÉE, pas à la création : celui-ci vaut donc pour les parties EN
## COURS, contrairement à `pv_max_niveau_1` qui ne concerne que les personnages à venir. C'est ce qui
## distingue les deux réglages, et l'écran d'options le dit au joueur.
const CLE_PV_MAX_A_LA_MONTEE: String = "pv_max_a_la_montee"
## ⭐⭐⭐ LES PV DES ENNEMIS (demande de l'auteur, 25 déc. 2026 : « les tirer au lancement de chaque rencontre
## ... uniquement sur une option activée ou non »). Activé, chaque créature ENNEMIE TIRE ses points de vie de
## ses dés de vie au début d'une rencontre : cinq gobelins de « 3d8 » n'ont plus tous 13 points de vie.
## ⚠️⚠️ LE REPLI EST DANS LA RÈGLE, pas ici : une fiche sans dés de vie écrits (tout le bestiaire du d100)
## garde ses PV — c'est ce qui permet à ce réglage de valoir un jour pour les autres systèmes.
## ⭐⭐ ELLE VAUT POUR TOUT CE QUI ENTRE EN SCÈNE, alliés invoqués compris (demande de l'auteur, 25 déc. 2026) :
## les bandes d'une rencontre, un renfort d'IA, un allié invoqué par la troupe, la nouvelle forme d'une
## métamorphose. ⚠️ JAMAIS un héros (voir `FicheEntite.tirer_les_pv_de_ses_des_de_vie`, le seul lecteur).
## ⚠️ Sans fichier d'options, on retombe sur `GameConstants.PV_DES_ENNEMIS_TIRES` : c'est la valeur de départ
## d'une installation neuve, le contrat de ce fichier depuis le premier réglage.
const CLE_PV_DES_ENNEMIS_TIRES: String = "pv_des_ennemis_tires"
## ⭐⭐ LA RECOPIE DES PARCHEMINS N'ÉCHOUE JAMAIS (demande de l'auteur, 9 déc. 2026 : « il faudra une option
## dans le menu "la recopie des parchemins n'échoue jamais" »). Le jet de recopie existe (voir
## `Parchemins.recopier`) ; ce réglage le neutralise pour qui ne veut pas rater un parchemin.
## ⚠️ `false` est le défaut, et c'est la règle du jeu : le jet décide. Le réglage ne touche QUE la recopie —
## le jet d'un LANCER depuis un parchemin reste, lui, toujours demandé.
const CLE_RECOPIE_INFAILLIBLE: String = "recopie_des_parchemins_infaillible"
## ⭐⭐⭐ UN PARCHEMIN RATÉ SURVIT-IL ? (demande de l'auteur, 9 déc. 2026 : « on pourra ajouter une option que
## les parchemins ne soient pas consommés en cas d'échec — pour l'écriture dans un grimoire, délai de 24h pour
## réessayer le même sort, pour le lancement en plein combat juste le tour de perdu sans l'objet »).
##
## ⚠️ `false` est le défaut, et c'est la règle du jeu : un échec dévore le parchemin. Activé, l'échec épargne
## l'objet, mais rien n'est gratuit pour autant : la RECOPIE laisse 24 h avant de retenter le même sort (voir
## `GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES`), et un LANCER raté ne coûte que son geste.
## ⚠️ Il ne concerne QUE l'échec : un parchemin dont la recopie RÉUSSIT est consommé, comme toujours.
const CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC: String = "parchemins_survivent_a_l_echec"
## ⭐⭐⭐ LES SIGNES PORTE-BONHEUR (demande de l'auteur, 10 déc. 2026 : « tu peux également ajouter une option
## dans le menu (activer les signes porte-bonheur) défaut sur vrai celle-ci »).
##
## ⚠️⚠️ `true` EST LE DÉFAUT, ET C'EST LA RÈGLE DU JEU : un personnage de d20 TIRE son signe de chance en
## arrivant (voir `SignesDeChance.donner_a`). Ce réglage est une PORTE DE SORTIE pour qui n'en veut pas — il ne
## change donc rien tant qu'on n'y touche pas, ce qui est exactement ce qu'un défaut doit faire.
## ⚠️ Il ne touche QUE le tirage : le dossier reste le catalogue (`GameConstants.DOSSIER_SIGNES_DE_CHANCE`), et
## un personnage qui a déjà son signe le garde — le réglage vaut pour les personnages qui ARRIVENT.
const CLE_SIGNES_DE_CHANCE: String = "signes_de_chance"
## ⭐⭐⭐ COMMENT ON CRÉE UN PERSONNAGE, ET AVEC QUELLE PUISSANCE (demande de l'auteur, 11 déc. 2026 :
## « proposer à la place un choix dans le menu des options avec 2 possibilités et 3 valeurs »).
##
## ⚠️⚠️ C'EST LE RÉGLAGE DU JOUEUR, PAS LA RÈGLE DU JEU : la configuration d'un jeu
## (`ConfigurationPartie.methode_caracteristiques`) donne la valeur de DÉPART — le contrat de ce fichier,
## « c'est la constante qui donne la valeur de départ ». Deux exceptions, et ce sont les seules :
##   • un jeu qui annonce **AUCUNE** a RAISON CONTRE LE JOUEUR (le d100 ne distribue rien : sa création est
##     une règle de ce jeu-là) — l'écran d'options grise alors son choix, et la méthode ne se choisit plus ;
##   • le jet **ÉCRIT** dans la configuration reste lu tant que le joueur n'a pas choisi de puissance
##     (`a_une_puissance_choisie`) : un jeu qui annonce « 27 » continue de le faire.
## Le détail est dans `CreationPersonnage.get_methode` et `.get_jet`, qui sont les SEULS lecteurs.
const CLE_METHODE_CREATION: String = "methode_creation"
const CLE_PUISSANCE_CREATION: String = "puissance_creation"

## Le fichier des options. ⚠️ Modifiable, comme `GameState.dossier_sauvegardes` : c'est ainsi qu'un test
## écrit dans SON fichier au lieu de celui du joueur (voir Tests/test_modes_de_sauvegarde.gd).
static var chemin: String = CHEMIN_DEFAUT


## Relit le fichier, ou rend un ConfigFile vide s'il n'existe pas encore (le cas d'une installation
## neuve, et celui d'un joueur qui n'a jamais ouvert l'écran d'options).
static func _lire() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(chemin)
	return config


## ⚠️⚠️ LE DOSSIER PEUT NE PAS EXISTER, ET `ConfigFile.save` NE LE CRÉE PAS : il échoue alors sur
## ERR_FILE_CANT_OPEN, sans rien dire de plus. C'est le cas d'un dossier d'options redirigé par un test,
## ou d'un dossier de sauvegardes effacé à la main. On le crée donc, comme le fait déjà l'écriture des
## sauvegardes (voir GameState._assurer_dossier_sauvegardes).
static func _ecrire(config: ConfigFile) -> void:
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := config.save(chemin)
	if erreur != OK:
		push_error("Impossible d'écrire les options (%s) : %s" % [chemin, str(erreur)])


## ⭐⭐⭐ LE MODE DE SAUVEGARDE DES PARTIES À VENIR — celui que recevra la prochaine partie créée (voir
## GameState.nouvelle_partie). ⚠️ Il ne change RIEN à une partie déjà commencée : son mode est dans sa
## sauvegarde, et c'est elle qui décide (voir SaveData.mode_sauvegarde).
static func get_mode_par_defaut() -> GameConstants.ModeSauvegarde:
	var depart := GameConstants.ModeSauvegarde.MANUEL if GameConstants.SAUVEGARDE_MANUELLE \
		else GameConstants.ModeSauvegarde.HARDCORE
	return _lire().get_value(SECTION, CLE_MODE, depart) as GameConstants.ModeSauvegarde


static func set_mode_par_defaut(mode: GameConstants.ModeSauvegarde) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_MODE, int(mode))
	_ecrire(config)


## ⭐⭐⭐ LES PV DE DÉPART AU NIVEAU 1 : au MAXIMUM du dé de vie, ou lancés comme à chaque montée de niveau
## (voir FicheEntite._preparer_le_niveau_1, qui est le seul lecteur, avec ses jumeaux MP et SP).
## ⚠️ SANS FICHIER D'OPTIONS, ON RETOMBE SUR LA CONSTANTE : `GameConstants.PV_MAX_AU_NIVEAU_1` est la
## valeur de départ d'une installation neuve, et c'est elle que lit un projet qui n'a jamais ouvert cet
## écran. Une partie existante n'est pas concernée — ses PV sont déjà écrits dans sa sauvegarde.
static func get_pv_max_niveau_1() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PV_MAX_NIVEAU_1, GameConstants.PV_MAX_AU_NIVEAU_1))


static func set_pv_max_niveau_1(valeur: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PV_MAX_NIVEAU_1, valeur)
	_ecrire(config)


## ⭐⭐⭐ LES PV MAXIMAUX À LA MONTÉE DE NIVEAU : le dé de vie de la classe au MAXIMUM à chaque montée, ou
## lancé (voir FicheEntite.augmenter_niveau, qui est le seul lecteur, avec ses jumeaux MP et SP).
## ⚠️ SANS FICHIER D'OPTIONS, ON RETOMBE SUR LA CONSTANTE, exactement comme pour les PV de niveau 1.
static func get_pv_max_a_la_montee() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PV_MAX_A_LA_MONTEE, GameConstants.PV_MAX_A_LA_MONTEE))


static func set_pv_max_a_la_montee(valeur: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PV_MAX_A_LA_MONTEE, valeur)
	_ecrire(config)


## ⭐⭐⭐ LES PV DES ENNEMIS : les points de vie d'une créature ennemie sont TIRÉS de ses dés de vie au début
## de chaque rencontre, au lieu d'être lus dans sa fiche (voir `FicheEntite.tirer_les_pv_de_ses_des_de_vie`).
## ⚠️ Sans fichier d'options, on retombe sur la constante, exactement comme les deux réglages de PV qui
## précèdent — et comme eux, il ne touche aucune sauvegarde : il est lu au moment où une bande se forme.
static func get_pv_des_ennemis_tires() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PV_DES_ENNEMIS_TIRES, GameConstants.PV_DES_ENNEMIS_TIRES))


static func set_pv_des_ennemis_tires(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PV_DES_ENNEMIS_TIRES, actif)
	_ecrire(config)


## ⭐⭐ LA RECOPIE DES PARCHEMINS N'ÉCHOUE JAMAIS : quand ce réglage est actif, la recopie d'un parchemin
## n'est même pas JETÉE — le sort entre au grimoire, et le parchemin est consommé comme toujours. Il ne
## concerne que la recopie : lancer un sort qu'on ne maîtrise pas depuis un parchemin demande son jet.
## ⚠️ Sans fichier d'options, `false` : le jet décide, c'est la règle du jeu.
static func get_recopie_des_parchemins_infaillible() -> bool:
	return bool(_lire().get_value(SECTION, CLE_RECOPIE_INFAILLIBLE, false))


static func set_recopie_des_parchemins_infaillible(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_RECOPIE_INFAILLIBLE, actif)
	_ecrire(config)


## ⭐⭐⭐ UN PARCHEMIN RATÉ SURVIT : quand ce réglage est actif, un échec ne consomme plus l'objet — ni en le
## recopiant, ni en le lançant. Voir `CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC` pour ce que cela change vraiment.
## ⚠️ Sans fichier d'options, `false` : l'échec dévore le parchemin, c'est la règle du jeu.
static func get_parchemins_survivent_a_l_echec() -> bool:
	return bool(_lire().get_value(SECTION, CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC, false))


static func set_parchemins_survivent_a_l_echec(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PARCHEMINS_SURVIVENT_A_L_ECHEC, actif)
	_ecrire(config)


## ⭐⭐⭐ LES SIGNES PORTE-BONHEUR : le tirage du signe de chance à l'arrivée d'un personnage de d20 (voir
## `SignesDeChance.donner_a`, qui est le seul lecteur).
## ⚠️ SANS FICHIER D'OPTIONS, `true` : c'est le défaut demandé par l'auteur, et le comportement du jeu.
static func get_signes_de_chance_actifs() -> bool:
	return bool(_lire().get_value(SECTION, CLE_SIGNES_DE_CHANCE, true))


static func set_signes_de_chance_actifs(actif: bool) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_SIGNES_DE_CHANCE, actif)
	_ecrire(config)


## ⭐⭐ LA MÉTHODE DE CRÉATION CHOISIE PAR LE JOUEUR. `depart` est ce que le JEU annonce (sa configuration) :
## c'est lui qui répond tant que le joueur n'a rien choisi — et un jeu qui annonce AUCUNE ne passe jamais
## ici (voir CreationPersonnage.get_methode, qui est le seul lecteur).
static func get_methode_creation(depart: GameConstants.MethodeCaracteristiques) -> GameConstants.MethodeCaracteristiques:
	return _lire().get_value(SECTION, CLE_METHODE_CREATION, int(depart)) as GameConstants.MethodeCaracteristiques


static func set_methode_creation(methode: GameConstants.MethodeCaracteristiques) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_METHODE_CREATION, int(methode))
	_ecrire(config)


## ⭐⭐ LA PUISSANCE CHOISIE PAR LE JOUEUR — elle seule, et son défaut est STANDARD (la première). ⚠️ C'est
## `a_une_puissance_choisie` qui dit si le joueur a parlé : sans choix, ce n'est pas cette valeur qui décide,
## c'est le jet écrit dans la configuration du jeu (voir CreationPersonnage.get_jet).
static func get_puissance_creation() -> GameConstants.PuissanceCaracteristiques:
	var depart := int(GameConstants.PuissanceCaracteristiques.STANDARD)
	return _lire().get_value(SECTION, CLE_PUISSANCE_CREATION, depart) as GameConstants.PuissanceCaracteristiques


static func set_puissance_creation(puissance: GameConstants.PuissanceCaracteristiques) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_PUISSANCE_CREATION, int(puissance))
	_ecrire(config)


## ⭐⭐ LE JOUEUR A-T-IL CHOISI SA PUISSANCE ? Tant que non, c'est le jet ÉCRIT dans la configuration du jeu
## qui est lu — un jeu qui annonce « 27 » continue donc de le faire, et rien ne change pour qui n'ouvre
## jamais l'écran d'options.
static func a_une_puissance_choisie() -> bool:
	return _lire().has_section_key(SECTION, CLE_PUISSANCE_CREATION)
