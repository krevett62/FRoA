class_name SocleDuProjet
extends RefCounted

## ⭐⭐⭐ LE SOCLE DU PROJET — CE QU'UN ESSAI APPELLE POUR REPARTIR DU JEU TEL QU'IL EST.
##
## ⚠️⚠️ POURQUOI IL EXISTE (24 déc. 2026). La suite entière tourne dans UN SEUL processus, fichier par
## fichier, par ordre alphabétique — et une douzaine de suites remplacent des réglages GLOBAUX sans
## les rendre : le SYSTÈME de règles, les DOSSIERS de définitions (classes, races), la CONFIGURATION
## active, et le DOSSIER DES RÉGIONS. Une assertion qui interrompt une suite en plein vol rend la
## fuite certaine : ce qui devait être rendu à la fin ne l'est jamais.
##
## ⚠️ MESURÉ, et c'est la raison de chaque ligne ci-dessous :
##   • `DefinitionsRegions.get_region_par_defaut()` rend NULL — les suites suivantes n'ont plus de
##     monde, et tombent en cascade (« Cannot call method 'duplicate' on a null value ») ;
##   • le catalogue des classes retombe sur les 16 classes du MOTEUR au lieu des 5 du jeu, et les
##     RACES disparaissent (« Aucune ressource de race pour « MONSTRE » »).
##
## ⚠️ CE N'EST PAS UN MASQUE, ET CE N'EST PAS UNE VALEUR FIGÉE : on ne recopie rien du jeu à la main,
## on REDEMANDE la configuration que le jeu charge lui-même au démarrage
## (`GameState.CONFIGURATION_DEFAUT`) — le jour où l'auteur change de jeu, ce socle suit. Et un essai
## qui veut autre chose (le d100, le SRPG, un dossier à lui) pose son réglage APRÈS cet appel, comme
## il le faisait déjà : il n'est donc jamais empêché de rien.

## Rend la partie au socle du projet : sa configuration (système, mode de montée, dossiers de classes
## et de races), et la région du CATALOGUE.
##
## ⚠️ `appliquer(false)` est LE geste du jeu, et il ne charge PAS le roster : un essai n'a pas à
## garnir la guilde de la partie de l'auteur (c'est « nouvelle partie » qui s'en charge).
static func rendre() -> void:
	# ⚠️ LES FENÊTRES ET LES ÉTATS D'ESSAI D'ABORD : ils ne dépendent d'aucun réglage, et les retirer ne
	# peut rien casser.
	fermer_les_fenetres_restantes()
	purger_les_etats_d_essai()
	# ⭐⭐ ET LA PARTIE ELLE-MÊME (24 déc. 2026, MESURÉ, et c'est ce qui a mis le doigt dessus au bout de la
	# suite) : les suites qui montent une équipe d'essai la LAISSENT dans `GameState.equipes` — la liste a un
	# PLAFOND (`GameConstants.MAX_EQUIPES`) et, au quatrième essai, l'arène refuse de lancer (« Trop d'équipes
	# en jeu : terminez d'abord un essai en cours ») : l'essai suivant tombe alors pour une raison qui n'est pas
	# la sienne (mesuré sur `test_un_essai_ne_s_enregistre_pas`).
	#
	# ⚠️ C'EST L'ÉTAT D'UN JEU QUI VIENT DE S'OUVRIR : aucune équipe, aucune équipe active — ni plus, ni moins.
	# On ne touche NI aux chemins d'écriture (`dossier_sauvegardes`, `Options.chemin`) NI aux dossiers de
	# définitions quand ils sont déjà posés : un essai qui veut le sien les pose APRÈS cet appel.
	GameState.equipes.clear()
	GameState.equipe_active = null
	# ⭐⭐⭐ ET LE DOSSIER DES BACKGROUNDS (6 janv. 2027) : c'est le quatrième réglage global de la même famille que
	# les dossiers de classes et de races, et il tombe exactement dans le même piège — une suite qui pointe le
	# catalogue sur son dossier d'essai et s'interrompt en plein vol le laisse en place, et TOUTES les suites
	# suivantes travaillent alors sur un catalogue de backgrounds tronqué (les fiches du projet disparaissent pour
	# tout le monde, et une face qui en attend une tombe pour une raison qui n'est pas la sienne).
	#
	# ⚠️ LE SON AUSSI (11 janv. 2027) : c'est un réglage global de la même famille — les essais REDIRIGENT le
	# dossier de la réserve des musiques de combat (et donc sa liste lue en mémoire) et laissent parfois une
	# musique ou un effet dans l'autoload `Son`. Sans ce rendu, la suite suivante hérite d'un flux qu'elle n'a
	# pas demandé — et un essai qui vérifie « sans donnée, rien n'est joué » lit la musique du précédent.
	Son.tout_arreter()
	MusiquesDeCombat.dossier = GameConstants.DOSSIER_MUSIQUES_DE_COMBAT
	MusiquesDeCombat.vider_le_cache()
	# ⚠️ IL EST POSÉ **AVANT** LA CONFIGURATION, ET C'EST IMPORTANT : c'est elle qui recharge le catalogue des
	# définitions (`ConfigurationPartie.appliquer` → `definir_dossiers_du_jeu` → `recharger`), donc poser la
	# variable après ne relirait rien du tout.
	DefinitionsPersonnage.dossier_backgrounds = DefinitionsPersonnage.DOSSIER_BACKGROUNDS
	# ⚠️⚠️ ET LES SOUS-CLASSES AVEC (6 janv. 2027), pour la MÊME raison : une suite qui les fait pointer sur son
	# laboratoire ne doit pas laisser les suivantes travailler sur un catalogue tronqué — le rendu est ici, au même
	# endroit que celui des backgrounds, et il ne dépend d'aucune suite.
	DefinitionsPersonnage.dossier_sous_classes = DefinitionsPersonnage.DOSSIER_SOUS_CLASSES
	var configuration := ConfigurationPartie.charger(GameState.CONFIGURATION_DEFAUT)
	if configuration != null:
		configuration.appliquer(false)
	else:
		# Le socle est introuvable : on ne laisse pas la suite dans un état pire que celui d'avant.
		push_warning(
			"Socle du projet : %s est illisible — on repart du système du projet."
			% GameState.CONFIGURATION_DEFAUT
		)
		GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	# ⚠️ ET LA LANGUE : c'est le cinquième réglage global, de la même famille. Une suite qui bascule le jeu en
	# anglais pour éprouver une traduction et s'interrompt en plein vol laisserait toutes les suivantes en
	# anglais — elles lisent alors des textes traduits là où elles attendent le français du projet.
	Traduction.choisir(Traduction.LANGUE_SOURCE)


## ⚠️⚠️ ET LES FENÊTRES RESTÉES OUVERTES (24 déc. 2026, MESURÉ). Après soixante-quinze fichiers de la
## suite, QUATRE CENT TRENTE-DEUX fenêtres EXCLUSIVES vivent encore sous la racine : les confirmations
## que le jeu pose (« ConfirmRenvoyer », les dialogues de `PopupFichePerso`, ceux du hub et du combat).
## Le jeu les libère par `queue_free()` — et un essai ne joue AUCUNE image : elles ne partent donc
## jamais. Comme elles sont exclusives, la première fenêtre exclusive d'un essai SUIVANT se fait
## refuser par Godot (« the parent window already has another exclusive child »), et cet essai tombe
## pour une raison qui n'est pas la sienne.
##
## C'est le même remède que pour l'état global, appliqué aux NŒUDS : on ferme les restes du fichier
## précédent au lieu de laisser la suite s'envenimer.
##
## ⚠️ ON NE TOUCHE JAMAIS À LA RACINE (c'est la fenêtre du jeu) : on ne ferme que ses descendantes.
## Rend le nombre de fenêtres fermées — une information pour le journal, jamais une condition.
static func fermer_les_fenetres_restantes() -> int:
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre == null or arbre.root == null:
		return 0
	var racine: Window = arbre.root
	var restes: Array[Window] = []
	_collecter_les_fenetres(racine, restes)
	var fermees := 0
	for fenetre in restes:
		if not is_instance_valid(fenetre) or fenetre == racine:
			continue
		fenetre.hide()
		fenetre.free()
		fermees += 1
	return fermees


static func _collecter_les_fenetres(noeud: Node, trouvailles: Array[Window]) -> void:
	if not is_instance_valid(noeud):
		return
	for enfant in noeud.get_children():
		if not is_instance_valid(enfant):
			continue
		if enfant is Window:
			trouvailles.append(enfant as Window)
		_collecter_les_fenetres(enfant, trouvailles)


## ⚠️⚠️ ET LES ÉTATS D'ESSAI LAISSÉS DANS LE CATALOGUE (24 déc. 2026, MESURÉ). Quatre suites s'en
## fabriquent un — `Statuts._ajouter`, parce que la règle qu'elles éprouvent passe par le catalogue — et
## le LAISSENT derrière elles. La suite voisine (`test_statuts::test_catalogue`) les visite ensuite, ne
## leur trouve pas de description (ce sont des états MONTÉS) et tombe à cause d'un autre : trois noms sont
## ainsi passés, « Bénédiction d'essai », « Bouclier d'essai » et « Entravé (essai) ».
##
## ⚠️ LA CONVENTION EST DANS LE NOM : un état monté par un essai porte un identifiant en « essai_ », et
## aucun état du CATALOGUE ne commence par là (vérifié sur les quatre fichiers qui en posent). On retire
## donc ceux-là, et rien d'autre.
##
## ⚠️ ON TIENT LES DEUX TABLES DE `Statuts` (la liste ET l'index par identifiant) : nettoyer la liste
## sans l'index laisserait l'état vivant pour toutes les lectures par identifiant.
## Rend le nombre d'états retirés — une information pour le journal, jamais une condition.
static func purger_les_etats_d_essai() -> int:
	var gardes: Array[Statut] = []
	var retires := 0
	for statut in Statuts.get_tous():
		if statut != null and statut.id.begins_with("essai"):
			retires += 1
			continue
		gardes.append(statut)
	if retires == 0:
		return 0
	Statuts._statuts.clear()
	Statuts._statuts.append_array(gardes)
	Statuts._par_id.clear()
	for statut in gardes:
		Statuts._par_id[statut.id] = statut
	return retires
