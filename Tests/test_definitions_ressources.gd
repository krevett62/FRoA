extends Node

## LES RESSOURCES PRENNENT LA PRIORITÉ SUR LE CODE.
##
## Une classe (ou une race) écrite dans `Resources/Classes` (`Resources/Races`) REMPLACE, pour le
## même identifiant, la définition que le code vient de construire. C'est ce qui permet d'écrire les
## définitions au compte-gouttes — une classe à la fois — sans jamais casser les autres.
##
## Ces tests n'écrivent JAMAIS dans les dossiers du projet : ils fabriquent leurs propres
## ressources d'essai dans `user://` et pointent le dossier là le temps d'un test (voir
## DefinitionsPersonnage.dossier_classes / .dossier_races).

const DOSSIER_ESSAI := "user://essai_definitions"
## ⚠️ DES DOSSIERS À PART POUR LE TEST DU DRAPEAU. Le dossier d'essai commun appartient aux autres
## tests, et un fichier laissé là-dedans écrase leur définition (vu : un « Guerrier » à nous a fait
## tomber trois assertions des leurs). Un dossier d'essai ne se partage pas.
const DOSSIER_ESSAI_RACES := "user://essai_definitions_races"
const DOSSIER_ESSAI_DRAPEAU := "user://essai_drapeau"

## Les dix héros du d100 : ce sont eux qui ont leur ressource aujourd'hui.
const HEROS_D100: Array = [
	GameConstants.Classes.CHAZ, GameConstants.Classes.ALYS, GameConstants.Classes.RIKA,
	GameConstants.Classes.GRYZ, GameConstants.Classes.RUNE, GameConstants.Classes.RAJA,
	GameConstants.Classes.HAHN, GameConstants.Classes.KYRA, GameConstants.Classes.WREN,
	GameConstants.Classes.DEMI,
]

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % nom_test)


## ⚠️ Chaque test REND ce qu'il a emprunté, même en échec : le dossier d'essai disparaît et les
## dossiers du projet reprennent la main avant le test suivant.
func _fin(nom_test: String) -> void:
	_nettoyer()
	DefinitionsPersonnage.recharger()
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Remet le catalogue dans l'état où les tests l'attendent : les dossiers du MOTEUR (jamais ceux de
## la partie — une configuration enregistrée n'a rien à faire dans un test) et un dossier d'essai vide.
func _nettoyer() -> void:
	# ⚠️⚠️ LES DOSSIERS DU MOTEUR SE DÉCLARENT DÉSORMAIS COMME CEUX D'UNE PARTIE (16 déc. 2026, décision de
	# l'auteur : « La config contient les dossiers de classe et race à lire. Si ces dossiers sont vides c'est
	# évidemment une erreur de l'auteur, pas de repli en code : on affiche une erreur et on quitte »).
	# ⚠️ IL N'Y A PLUS DE REPLI : laisser les dossiers vides ferait de chaque essai de ce fichier une erreur de
	# configuration, et il ne lirait plus AUCUNE définition — c'est exactement ce qu'on ne veut plus.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	if not DirAccess.dir_exists_absolute(DOSSIER_ESSAI):
		return
	for fichier in DirAccess.get_files_at(DOSSIER_ESSAI):
		DirAccess.remove_absolute("%s/%s" % [DOSSIER_ESSAI, fichier])
	DirAccess.remove_absolute(DOSSIER_ESSAI)


## Écrit une classe d'essai dans le dossier d'essai, sous le nom demandé. `proposable` permet
## d'éprouver une classe qui EXISTE sans se proposer au joueur (voir le test du drapeau).
func _ecrire_classe(id: GameConstants.Classes, nom: String, de_vie: String, fichier: String,
		proposable: bool = true, dossier: String = DOSSIER_ESSAI) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	var essai := DefinitionClasse.new()
	essai.id = id
	essai.nom = nom
	essai.de_vie = de_vie
	essai.proposable = proposable
	var erreur := ResourceSaver.save(essai, "%s/%s.tres" % [dossier, fichier])
	_egal(erreur, OK, "La classe d'essai « %s » s'écrit sur le disque" % nom)


## Écrit une race d'essai (le drapeau `proposable` fonctionne exactement comme pour une classe).
func _ecrire_race(id: GameConstants.Races, nom: String, fichier: String, proposable: bool = true,
		dossier: String = DOSSIER_ESSAI_RACES) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	var essai := DefinitionRace.new()
	essai.id = id
	essai.nom = nom
	essai.proposable = proposable
	var erreur := ResourceSaver.save(essai, "%s/%s.tres" % [dossier, fichier])
	_egal(erreur, OK, "La race d'essai « %s » s'écrit sur le disque" % nom)


## Efface un dossier d'essai et ce qu'il contient (les fichiers d'abord : un dossier plein ne se
## supprime pas).
func _effacer_le_dossier(chemin: String) -> void:
	if not DirAccess.dir_exists_absolute(chemin):
		return
	for fichier in DirAccess.get_files_at(chemin):
		DirAccess.remove_absolute("%s/%s" % [chemin, fichier])
	DirAccess.remove_absolute(chemin)


## ==============================================================================
## 1. LIRE UN DOSSIER
## ==============================================================================

func test_le_chargement_d_un_dossier() -> void:
	_debut("Un dossier de définitions rend ce qu'il contient, et rien d'autre")

	_nettoyer()
	_ecrire_classe(GameConstants.Classes.GUERRIER, "Guerrier d'essai", "1d1", "guerrier")

	# Un fichier qui n'est PAS une définition de classe : il doit être signalé et ignoré, jamais
	# pris pour une classe au hasard.
	var intrus := FicheItem.new()
	intrus.id = "pas_une_classe"
	intrus.nom = "Pas une classe"
	_egal(
		ResourceSaver.save(intrus, "%s/intrus.tres" % DOSSIER_ESSAI), OK,
		"Le fichier intrus s'écrit aussi"
	)

	var trouvees := DefinitionsPersonnage.charger_classes_du_dossier(DOSSIER_ESSAI)
	_egal(trouvees.size(), 1, "Seule la classe est retenue (l'intrus est écarté)")
	_verifier(trouvees.has(GameConstants.Classes.GUERRIER), "…et elle est indexée par son identifiant")
	var chargee: DefinitionClasse = trouvees.get(GameConstants.Classes.GUERRIER)
	if chargee == null:
		_verifier(false, "La classe d'essai est lisible")
	else:
		_egal(chargee.nom, "Guerrier d'essai", "Le nom vient bien du disque")
		_egal(chargee.de_vie, "1d1", "…et ses valeurs aussi")

	# Un dossier absent ne trouve rien — et ce n'est PAS une erreur : on écrit les définitions au
	# fur et à mesure, un dossier vide (ou pas encore créé) est un état normal.
	_verifier(
		DefinitionsPersonnage.charger_classes_du_dossier("user://dossier_qui_n_existe_pas").is_empty(),
		"Un dossier absent ne trouve rien, sans se plaindre"
	)
	_fin("Un dossier de définitions rend ce qu'il contient, et rien d'autre")


## ==============================================================================
## 2. LA RESSOURCE EST LA SEULE SOURCE — AUCUN REPLI DU CODE
## ==============================================================================

func test_la_ressource_remplace_le_code() -> void:
	_debut("Une ressource est la seule définition, et une classe absente n'a plus de repli")

	_nettoyer()
	var source := load("res://Resources/Classes/d20_custom/guerrier_classe.tres") as DefinitionClasse
	_verifier(source != null, "La ressource du Guerrier se charge")

	_ecrire_classe(GameConstants.Classes.GUERRIER, "Guerrier d'essai", "1d1", "guerrier")

	# ⚠️⚠️ LE DOSSIER SE DÉCLARE (16 déc. 2026) : l'ancien champ `DefinitionsPersonnage.dossier_classes` n'est
	# PLUS lu — il n'y a plus de repli sur les dossiers du moteur (voir _nettoyer, et la décision de l'auteur sur la
	# configuration qui déclare ses dossiers).
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_ESSAI_RACES)
	DefinitionsPersonnage.recharger()

	var effective := DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER)
	_verifier(effective != null, "La classe du dossier est définie")
	if effective != null:
		_egal(effective.nom, "Guerrier d'essai", "La définition EFFECTIVE vient de la ressource")
		_egal(effective.de_vie, "1d1", "…avec sa valeur")
		_verifier(effective != source, "…et c'est bien une copie, pas l'objet chargé")

	# Et une classe SANS ressource dans le dossier n'a AUCUNE définition : le code n'invente plus de repli.
	var sans_ressource := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	_verifier(sans_ressource == null, "Une classe absente du dossier n'a aucune définition")

	_fin("Une ressource est la seule définition, et une classe absente n'a plus de repli")


## ==============================================================================
## 3. LES DIX HÉROS DU d100 ONT LEUR RESSOURCE
## ==============================================================================

func test_les_heros_du_d100_ont_leur_ressource() -> void:
	_debut("Les dix héros du d100 ont une ressource, et elle porte la croissance")

	_nettoyer()
	var ids_du_dossier: Array = DefinitionsPersonnage.les_ids_de_classes_venus_du_dossier()

	var sans_ressource := PackedStringArray()
	var sans_croissance := PackedStringArray()
	var ecarts := PackedStringArray()

	for id in HEROS_D100:
		var effective := DefinitionsPersonnage.get_classe(id)
		var nom := GameConstants.get_nom_classe(id)
		if effective == null or not ids_du_dossier.has(id):
			sans_ressource.append(nom)
			continue
		# ⚠️ Le piège d'une ressource écrite à la main : oublier la croissance, et perdre d'un coup
		# les pourcentages de caractéristiques ET les dés de PV/TP de niveau.
		if effective.croissance == null:
			sans_croissance.append(nom)
		if effective.id != id:
			ecarts.append("%s (identifiant %d)" % [nom, int(effective.id)])
		if effective.systeme != GameConstants.SystemeRegles.D100:
			ecarts.append("%s (système %d)" % [nom, int(effective.systeme)])
		# Le dé de TP/MP peut être vide (Wren et Demi n'en ont pas) : seul le dé de vie est requis.
		if effective.de_vie.is_empty():
			ecarts.append("%s (dé de vie manquant)" % nom)

	print("  %d héros vérifié(s)" % HEROS_D100.size())
	_egal(sans_ressource.size(), 0, "Chaque héros a sa ressource (%s)" % ", ".join(sans_ressource))
	_egal(sans_croissance.size(), 0, "…et elle porte sa croissance (%s)" % ", ".join(sans_croissance))
	_egal(ecarts.size(), 0, "…avec ses identifiants, son système et ses dés (%s)" % "; ".join(ecarts))

	_fin("Les dix héros du d100 ont une ressource, et elle porte la croissance")


## ==============================================================================
## 4. LES PLACES RÉSERVÉES DE L'ÉNUMÉRÉ
## ==============================================================================

func test_les_identifiants_reserves() -> void:
	_debut("Un identifiant sans nom ni définition est une place gardée, pas une erreur")

	var reservees := 0
	for id_classe in GameConstants.Classes.values():
		if not DefinitionsPersonnage.classe_est_reservee(id_classe):
			continue
		reservees += 1
		_verifier(
			DefinitionsPersonnage.get_classe(id_classe) == null,
			"Réservée = aucune définition (id %d)" % int(id_classe)
		)
		_verifier(
			not GameConstants.NOMS_CLASSES.has(id_classe),
			"…et aucun nom lisible (id %d)" % int(id_classe)
		)

	var races_reservees := 0
	for id_race in GameConstants.Races.values():
		if DefinitionsPersonnage.race_est_reservee(id_race):
			races_reservees += 1

	print("  %d classe(s) et %d race(s) réservée(s) dans l'énuméré" % [reservees, races_reservees])

	# Et l'inverse : une classe NOMMÉE n'est jamais une place gardée, même si sa définition
	# manquait — c'est justement ce que la suite doit signaler.
	_verifier(
		not DefinitionsPersonnage.classe_est_reservee(GameConstants.Classes.GUERRIER),
		"Une classe nommée n'est pas une place gardée"
	)

	_fin("Un identifiant sans nom ni définition est une place gardée, pas une erreur")


## ==============================================================================
## 5. LE DRAPEAU `proposable` : EXISTER SANS SE PROPOSER
## ==============================================================================

func test_le_drapeau_proposable() -> void:
	_debut("Une définition peut exister sans être proposée au joueur")

	# ⚠️ Le test pointe le dossier du JEU (celui de la partie), pas seulement le dossier du moteur :
	# c'est cette porte-là qui décide de ce qui entre dans le catalogue du jeu.
	_ecrire_classe(GameConstants.Classes.GUERRIER, "Guerrier visible", "1d10", "visible", true, DOSSIER_ESSAI_DRAPEAU)
	_ecrire_classe(GameConstants.Classes.BARBARE, "Barbare caché", "1d12", "cache", false, DOSSIER_ESSAI_DRAPEAU)
	# ⚠️ Le garde-fou du MOTEUR : même avec le drapeau levé, MONSTRE n'est pas une classe de héros.
	_ecrire_classe(GameConstants.Classes.MONSTRE, "Monstre qui s'ignore", "1d20", "monstre", true, DOSSIER_ESSAI_DRAPEAU)
	_ecrire_race(GameConstants.Races.ELFE, "Elfe visible", "visible", true, DOSSIER_ESSAI_RACES)
	_ecrire_race(GameConstants.Races.MONSTRE, "Monstre caché", "cache", false, DOSSIER_ESSAI_RACES)

	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI_DRAPEAU, DOSSIER_ESSAI_RACES)

	var classes_proposees: Array = []
	for def_classe in CreationPersonnage.get_classes_jouables():
		classes_proposees.append(def_classe.id)
	_verifier(
		classes_proposees.has(GameConstants.Classes.GUERRIER),
		"Une classe ordinaire se propose : %s" % str(classes_proposees)
	)
	_verifier(
		not classes_proposees.has(GameConstants.Classes.BARBARE),
		"…et le drapeau baissé la retire du menu"
	)
	_verifier(
		not classes_proposees.has(GameConstants.Classes.MONSTRE),
		"…même avec le drapeau levé, un archétype de monstre ne se propose pas"
	)

	# ⭐ LA CLASSE CACHÉE EXISTE TOUJOURS : le drapeau ne touche QUE la proposition, jamais le jeu.
	var cachee := DefinitionsPersonnage.get_classe(GameConstants.Classes.BARBARE)
	_verifier(cachee != null, "La classe cachée reste définie pour le moteur")
	if cachee != null:
		_egal(cachee.de_vie, "1d12", "…avec ses propres valeurs (son dé de vie)")
		_verifier(
			DefinitionsPersonnage.get_classes_du_systeme().has(cachee),
			"…et elle reste au catalogue du système : seul l'écran de création la boude"
		)

	var races_proposees: Array = []
	for def_race in CreationPersonnage.get_races_jouables():
		races_proposees.append(def_race.id)
	_verifier(races_proposees.has(GameConstants.Races.ELFE), "Une race ordinaire se propose")
	_verifier(not races_proposees.has(GameConstants.Races.MONSTRE), "…et la race cachée non")

	# On remet le catalogue dans l'état que les autres tests attendent — les dossiers du MOTEUR, déclarés comme le
	# ferait une partie (voir _nettoyer : IL N'Y A PLUS DE REPLI sur ces dossiers) — et on efface NOS dossiers,
	# jamais celui des autres.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	_effacer_le_dossier(DOSSIER_ESSAI_DRAPEAU)
	_effacer_le_dossier(DOSSIER_ESSAI_RACES)

	_fin("Une définition peut exister sans être proposée au joueur")


## ==============================================================================
## 6. LE NOM AFFICHÉ VIENT DE LA RESSOURCE
## ==============================================================================

## ⭐⭐⭐ CE QUE LES ÉCRANS LISENT (16 déc. 2026, décision de l'auteur : « J'aimerais vraiment cesser cette confusion
## avec les choses écrites en dur dans le code -> ça doit DEGAGER ! On utilise une ressource et point »).
##
## ⚠️⚠️ LE DÉFAUT QU'ON FERME ICI : l'écran de la fiche lisait `GameConstants.get_nom_classe`, qui répondait « Chaz
## (chasseur force) » pendant que la ressource de la classe disait « Protecteur ». DEUX vérités, et c'était celle du
## code qui s'affichait : l'auteur changeait sa donnée, et le code répondait à sa place.
##
## ⚠️ L'ESSAI MONTE SA PROPRE CLASSE (son nom à lui) et interroge les PORTES DES ÉCRANS : c'est elles que la fiche,
## le tableau de la guilde et l'écran de création appellent.
func test_le_nom_affiche_vient_de_la_ressource() -> void:
	_debut("Le nom et l'abréviation affichés viennent de la ressource de la classe")

	_nettoyer()
	_ecrire_classe(GameConstants.Classes.GUERRIER, "Protecteur de l'essai", "1d1", "guerrier_du_nom")
	var ecrites := DefinitionsPersonnage.charger_classes_du_dossier(DOSSIER_ESSAI)
	var attendu: String = str((ecrites[GameConstants.Classes.GUERRIER] as DefinitionClasse).nom)
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_ESSAI_RACES)
	DefinitionsPersonnage.recharger()

	_egal(
		DefinitionsPersonnage.nom_de_classe(GameConstants.Classes.GUERRIER), attendu,
		"Le nom affiché est celui du FICHIER de la classe"
	)
	# ⚠️ LE DISCRIMINANT : le nom du code n'est PAS celui du fichier. C'est exactement ce que l'auteur a vécu —
	# « Chaz (chasseur force) » à l'écran, « Protecteur » dans sa ressource.
	_verifier(
		attendu != GameConstants.get_nom_classe(GameConstants.Classes.GUERRIER),
		"…et ce n'est PAS celui du code (« %s »)" % GameConstants.get_nom_classe(GameConstants.Classes.GUERRIER)
	)
	# ⭐ SANS ABRÉVIATION ÉCRITE, elle se déduit du NOM DU FICHIER (jamais d'une table du code).
	_egal(
		DefinitionsPersonnage.abrege_de_classe(GameConstants.Classes.GUERRIER), attendu.substr(0, 3),
		"L'abréviation se déduit de SON nom"
	)

	_fin("Le nom et l'abréviation affichés viennent de la ressource de la classe")


## ==============================================================================
## 7. AUCUN REPLI DU CODE — UNE CLASSE ABSENTE N'EXISTE PAS
## ==============================================================================

## ⚠️⚠️ LES CLASSES DE MONSTRE ONT DÉSORMAIS LEURS RESSOURCES (le Monstre du d20 dans d20_custom et d20_DD5,
## les cinq archétypes du d100 dans d100_ps4). LA DERNIÈRE EXCEPTION EST DONC FERMÉE : le code ne fabrique plus
## aucune classe ni aucune race. Un dossier d'essai qui ne contient qu'une classe ne rend QUE celle-là ; toute
## autre classe nommée de l'énuméré répond null — même une classe de monstre.
##
## ⚠️ C'est le MÉCANISME qui est éprouvé, jamais un équilibrage : l'essai cherche une classe nommée PAR SA
## PROPRIÉTÉ (présente dans `GameConstants.NOMS_CLASSES`, absente du dossier), et ne nomme aucune classe en dur.
func test_aucun_repli_du_code_ne_remplace_une_ressource_absente() -> void:
	_debut("Sans ressource dans le dossier, aucune définition n'est fabriquée")

	_nettoyer()
	# Un dossier d'essai qui contient UNE seule classe : tout le reste du catalogue n'est fourni par personne.
	_ecrire_classe(GameConstants.Classes.GUERRIER, "Protecteur de l'essai", "1d1", "guerrier_du_repli")
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_ESSAI_RACES)
	DefinitionsPersonnage.recharger()

	var du_dossier: Array = DefinitionsPersonnage.les_ids_de_classes_venus_du_dossier()
	var absente: int = -1
	for id_classe in GameConstants.Classes.values():
		if not GameConstants.NOMS_CLASSES.has(id_classe) or du_dossier.has(id_classe):
			continue
		if DefinitionsPersonnage.get_classe(id_classe) == null:
			absente = id_classe
			break
	_verifier(
		absente >= 0,
		"Une classe nommée et absente du dossier n'a AUCUNE définition (pas de repli du code)"
	)
	_verifier(
		DefinitionsPersonnage.get_classe(GameConstants.Classes.MONSTRE) == null,
		"Les classes de monstre aussi viennent de leur ressource, jamais du code"
	)

	# La classe DU DOSSIER, elle, porte bien le nom de SA RESSOURCE.
	var nom_du_fichier: String = "Protecteur de l'essai"
	_egal(
		DefinitionsPersonnage.nom_de_classe(GameConstants.Classes.GUERRIER), nom_du_fichier,
		"Une classe qu'un dossier fournit prend le nom de SA RESSOURCE"
	)

	_fin("Sans ressource dans le dossier, aucune définition n'est fabriquée")


## ⭐⭐⭐ UNE DÉFINITION QUI EXISTE SANS NOM SE TAIT (21 déc. 2026, demande de l'auteur : « si une race n'a pas de nom
## dans son champ c'est possible de laisser l'affichage vide sur la fiche plutôt que l'ID […] j'ai laissé le nom vide
## dans la définition du coup mais cela affiche l'ID en repli je suppose »).
##
## ⚠️⚠️ CE QUI EST ÉPROUVÉ, ET LES DEUX MOITIÉS COMPTENT : une ressource qui EXISTE et ne dit rien rend une chaîne
## VIDE — ni son identifiant, ni un espace —, et la MÊME ressource, dès qu'on remplit son champ, se nomme aussitôt.
## Sans la seconde moitié, la première serait vraie par accident : une porte qui ne répondrait jamais rien passerait
## le premier essai sans rien prouver.
##
## ⚠️ L'essai MONTE ses deux ressources : il n'emprunte ni nom ni identifiant au catalogue de l'auteur, et le champ
## qu'il remplit est le sien. Il ne dépend donc pas de ce que ses .tres portent aujourd'hui.
func test_une_definition_sans_nom_se_tait() -> void:
	_debut("Une définition sans nom se tait, au lieu de montrer son identifiant")

	_nettoyer()
	_ecrire_classe(GameConstants.Classes.GUERRIER, "", "1d1", "classe_sans_nom")
	_ecrire_race(GameConstants.Races.ELFE, "", "race_sans_nom")
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_ESSAI_RACES)
	DefinitionsPersonnage.recharger()

	# ⚠️ LA RESSOURCE EXISTE — c'est la condition de tout l'essai, et c'est elle qui distingue « sans nom » de
	# « absente » (l'absence, elle, garde son identifiant et son signalement).
	_verifier(
		DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER) != null,
		"La classe d'essai existe bien dans le dossier d'essai"
	)
	_verifier(
		DefinitionsPersonnage.get_race(GameConstants.Races.ELFE) != null,
		"La race d'essai existe bien dans le dossier d'essai"
	)

	_egal(
		DefinitionsPersonnage.nom_de_classe(GameConstants.Classes.GUERRIER), "",
		"Une classe qui EXISTE sans nom ne montre RIEN (ni son identifiant, ni un mot inventé)"
	)
	_egal(
		DefinitionsPersonnage.nom_de_race(GameConstants.Races.ELFE), "",
		"Une race qui EXISTE sans nom ne montre RIEN non plus"
	)

	# ⭐⭐⭐ LA SECONDE MOITIÉ — LA MÊME DÉFINITION, NOMMÉE : c'est la promesse faite à l'auteur (« afficher le nom ne
	# demandera aucune modif juste renseigner le champ dans le tres »), et la preuve que le silence venait du CHAMP et
	# de rien d'autre.
	var nom_de_la_classe := "Protecteur de l'essai"
	var nom_de_la_race := "Elfe de l'essai"
	_ecrire_classe(GameConstants.Classes.GUERRIER, nom_de_la_classe, "1d1", "classe_sans_nom")
	_ecrire_race(GameConstants.Races.ELFE, nom_de_la_race, "race_sans_nom")
	DefinitionsPersonnage.recharger()

	_egal(
		DefinitionsPersonnage.nom_de_classe(GameConstants.Classes.GUERRIER), nom_de_la_classe,
		"Le champ rempli dans la ressource suffit : le nom s'affiche, sans une ligne de code de plus"
	)
	_egal(
		DefinitionsPersonnage.nom_de_race(GameConstants.Races.ELFE), nom_de_la_race,
		"…et pour la race aussi"
	)

	# ⚠️ ON REND SES DOSSIERS AU CATALOGUE ET ON EFFACE LES NÔTRES, comme le fait le test du drapeau : le dossier
	# d'essai commun appartient aux autres essais, et un fichier laissé là-dedans écrase leur définition.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	_effacer_le_dossier(DOSSIER_ESSAI)
	_effacer_le_dossier(DOSSIER_ESSAI_RACES)

	_fin("Une définition sans nom se tait, au lieu de montrer son identifiant")
