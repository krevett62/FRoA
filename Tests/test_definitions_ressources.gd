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
## 2. LA RESSOURCE REMPLACE LE CODE — SANS EFFACER LE DÉFAUT
## ==============================================================================

func test_la_ressource_remplace_le_code() -> void:
	_debut("Une ressource remplace vraiment la définition du code, et le défaut reste lisible")

	_nettoyer()
	var du_code := DefinitionsPersonnage.get_classe_du_code(GameConstants.Classes.GUERRIER)
	_verifier(du_code != null, "Le code définit bien le Guerrier")

	_ecrire_classe(GameConstants.Classes.GUERRIER, "Guerrier d'essai", "1d1", "guerrier")

	# ⚠️⚠️ LE DOSSIER SE DÉCLARE (16 déc. 2026) : l'ancien champ `DefinitionsPersonnage.dossier_classes` n'est
	# PLUS lu — il n'y a plus de repli sur les dossiers du moteur (voir _nettoyer, et la décision de l'auteur sur la
	# configuration qui déclare ses dossiers).
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_ESSAI_RACES)
	DefinitionsPersonnage.recharger()

	var effective := DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER)
	_verifier(effective != null, "La classe reste définie")
	if effective != null:
		_egal(effective.nom, "Guerrier d'essai", "La définition EFFECTIVE vient de la ressource")
		_egal(effective.de_vie, "1d1", "…avec sa valeur, pas celle du code")
		_verifier(effective != du_code, "…et c'est bien un autre objet que celui du code")

	# Le DÉFAUT du code reste disponible : c'est lui que l'outil de génération écrit, et c'est lui
	# qui reprend la main si l'on retire la ressource.
	var defaut := DefinitionsPersonnage.get_classe_du_code(GameConstants.Classes.GUERRIER)
	_egal(defaut.de_vie, du_code.de_vie, "Le défaut du code n'a pas bougé")
	_verifier(defaut != effective, "Le défaut et l'effective sont deux définitions distinctes")

	# Et une classe SANS ressource garde exactement le défaut : c'est ce qui permet d'y aller une
	# classe à la fois, sans rien casser pour les autres.
	var sans_ressource := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	var mage_du_code := DefinitionsPersonnage.get_classe_du_code(GameConstants.Classes.MAGE)
	_verifier(sans_ressource == mage_du_code, "Une classe sans ressource n'est pas touchée")

	_fin("Une ressource remplace vraiment la définition du code, et le défaut reste lisible")


## ==============================================================================
## 3. LES DIX HÉROS DU d100 ONT LEUR RESSOURCE
## ==============================================================================

func test_les_heros_du_d100_ont_leur_ressource() -> void:
	_debut("Les dix héros du d100 ont une ressource, et elle porte la croissance")

	_nettoyer()

	var sans_ressource := PackedStringArray()
	var sans_croissance := PackedStringArray()
	var ecarts := PackedStringArray()

	for id in HEROS_D100:
		var effective := DefinitionsPersonnage.get_classe(id)
		var du_code := DefinitionsPersonnage.get_classe_du_code(id)
		var nom := GameConstants.get_nom_classe(id)
		if effective == null:
			sans_ressource.append(nom)
			continue
		# La preuve que la définition vient DU DISQUE : ce n'est pas l'objet du code.
		if effective == du_code:
			sans_ressource.append(nom)
			continue
		# ⚠️ Le piège d'une ressource écrite à la main : oublier la croissance, et perdre d'un coup
		# les pourcentages de caractéristiques ET les dés de PV/TP de niveau.
		if effective.croissance == null:
			sans_croissance.append(nom)
		# Les valeurs du classeur (les PV/TP de niveau 1) sont la référence : elles ne doivent pas
		# se perdre en passant par une ressource.
		if effective.pv_depart != du_code.pv_depart or effective.tp_depart != du_code.tp_depart:
			ecarts.append("%s (%d/%d au lieu de %d/%d)" % [
				nom, effective.pv_depart, effective.tp_depart, du_code.pv_depart, du_code.tp_depart
			])
		if effective.id != id:
			ecarts.append("%s (identifiant %d)" % [nom, int(effective.id)])
		# ⭐ ET LA TABLE DE SP ! Le champ s'appelait `vigueur` — le même mot que la SAUVEGARDE de
		# Vigueur — et une ressource qui garderait l'ancien nom perdrait sa réserve **sans rien
		# dire** : Godot ignore un champ inconnu. On compare donc au classeur, comme les PV.
		if effective.get_sp(1) != du_code.get_sp(1) or effective.sp_depart != du_code.sp_depart:
			ecarts.append("%s (SP %d au lieu de %d)" % [nom, effective.get_sp(1), du_code.get_sp(1)])

	print("  %d héros vérifié(s)" % HEROS_D100.size())
	_egal(sans_ressource.size(), 0, "Chaque héros a sa ressource (%s)" % ", ".join(sans_ressource))
	_egal(sans_croissance.size(), 0, "…et elle porte sa croissance (%s)" % ", ".join(sans_croissance))
	_egal(ecarts.size(), 0, "…avec les valeurs du classeur (%s)" % "; ".join(ecarts))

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
## 7. LE REPLI DU CODE — POUR CE QU'AUCUN SYSTÈME NE FOURNIT
## ==============================================================================

## ⭐⭐⭐ LA DEUXIÈME MOITIÉ DE LA DÉCISION DE L'AUTEUR (16 déc. 2026, ses mots) : « Je ne comprends pas pourquoi tu
## veux me générer 13 classes d20 ? Elles sont dans l'enum certes, mais si la config pointe un dossier avec
## uniquement 4 d'entre elles on n'utilise que ces 4 là en jeu. La seule exception que je vois en effet sont les
## classes de monstre qui elles devraient avoir un repli car n'existent pas en ressource pour le moment dans aucun
## système. »
##
## ⚠️⚠️ CE QUI EST ÉPROUVÉ ICI, et c'est DEUX choses : une classe qu'AUCUN dossier ne fournit (les monstres — le
## bestiaire a besoin de leur nom et de leur édition) SE NOMME quand même, par le REPLI du code ; et une classe
## qu'UN dossier fournit ne prend JAMAIS ce nom-là. Sans le second point, le premier serait vrai par accident.
##
## ⚠️ C'est le MÉCANISME du repli qui est éprouvé, jamais un équilibrage : l'essai LIT la table du code
## (`GameConstants.NOMS_CLASSES`) et cherche sa classe PAR SA PROPRIÉTÉ — une classe que le code nomme et qu'aucun
## dossier ne fournit. Il ne recopie donc aucun nom, et il ne nomme aucune classe en dur.
func test_le_repli_du_code_sert_les_classes_qu_aucun_dossier_ne_fournit() -> void:
	_debut("Le repli du code sert les classes qu'aucun dossier ne fournit")

	_nettoyer()
	# Un dossier d'essai qui contient UNE seule classe : tout le reste du catalogue n'est fourni par personne.
	_ecrire_classe(GameConstants.Classes.GUERRIER, "Protecteur de l'essai", "1d1", "guerrier_du_repli")
	DefinitionsPersonnage.charger_classes_du_dossier(DOSSIER_ESSAI)
	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, DOSSIER_ESSAI_RACES)
	DefinitionsPersonnage.recharger()

	# ⭐ ON CHERCHE LA CLASSE PAR SA PROPRIÉTÉ : le code la nomme, aucun dossier ne la fournit, et elle est définie.
	var du_dossier: Array = DefinitionsPersonnage.les_ids_de_classes_venus_du_dossier()
	var sans_dossier: int = -1
	for id_classe in GameConstants.Classes.values():
		if not GameConstants.NOMS_CLASSES.has(id_classe):
			continue
		if du_dossier.has(id_classe) or DefinitionsPersonnage.get_classe(id_classe) == null:
			continue
		sans_dossier = id_classe
		break
	_verifier(sans_dossier >= 0, "Le catalogue en compte au moins une : une classe que le code nomme et que personne ne fournit")

	if sans_dossier >= 0:
		var nom_du_repli: String = str(GameConstants.NOMS_CLASSES.get(sans_dossier, ""))
		_egal(
			DefinitionsPersonnage.nom_de_classe(sans_dossier), nom_du_repli,
			"Elle SE NOMME quand même, par le repli du code (le bestiaire en a besoin)"
		)
		_verifier(
			not DefinitionsPersonnage.abrege_de_classe(sans_dossier).strip_edges().is_empty(),
			"…et son abréviation est lisible aussi, jamais vide"
		)

	# ⚠️ LE VERSANT OPPOSÉ, celui qui donne son sens au reste : la classe DU DOSSIER ne prend pas le nom du repli.
	var nom_du_fichier: String = "Protecteur de l'essai"
	_egal(
		DefinitionsPersonnage.nom_de_classe(GameConstants.Classes.GUERRIER), nom_du_fichier,
		"Une classe qu'un dossier fournit prend le nom de SA RESSOURCE"
	)
	_verifier(
		nom_du_fichier != str(GameConstants.NOMS_CLASSES.get(GameConstants.Classes.GUERRIER, "")),
		"…et surtout PAS celui du code — c'est le défaut que l'auteur a vécu sur Chaz (« chasseur force » à l'écran, « Protecteur » dans sa ressource)"
	)

	_fin("Le repli du code sert les classes qu'aucun dossier ne fournit")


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
