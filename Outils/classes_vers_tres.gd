## ==============================================================================
## ÉCRIRE LES DÉFINITIONS DE CLASSE (ET DE RACE) EN RESSOURCES
## ==============================================================================
##
## POURQUOI CET OUTIL. Dès qu'une ressource existe dans `res://Resources/Classes`, elle REMPLACE la
## définition construite en code (voir DefinitionsPersonnage, « LES RESSOURCES PRENNENT LA PRIORITÉ
## SUR LE CODE »). Écrire le `.tres` à la main, c'est donc repartir de zéro — et oublier la
## croissance du d100, la courbe d'XP, les PV/TP de départ, le profil de caractéristiques, les
## capacités apprises… Cet outil les recopie : on part de VALEURS JUSTES, puis on retouche.
##
## CE QU'IL FAIT
##   • une ressource par classe, nommée d'après l'identifiant de l'énuméré (« ALYS » → `alys_classe.tres`),
##     rangée par SYSTÈME comme le reste des données (`d100_ps4` / `d20_custom`) ;
##   • idem pour les races (« HUMAIN » → `humain_race.tres`) ;
##   • relançable : il écrase le fichier de même nom et ne touche à rien d'autre ;
##   • il lit les définitions DU CODE (`get_classe_du_code`), jamais les ressources déjà écrites —
##     relancer l'outil ne recopie donc pas une ressource dans elle-même ;
##   • il recharge les définitions à la fin, pour que la session en cours voie ce qu'il vient d'écrire.
##
## ⚠️ CE QUE LA COPIE FIGE. La définition telle que le CODE la construit AUJOURD'HUI : les tables
## d'attaque, de sauvegardes, de mana et d'emplacements sont écrites en clair dans la ressource.
## Sans conséquence pour une classe du d100 — sa progression est la CROISSANCE, et les tables du d20
## ne sont pas lues pour elle — ⚠️ mais le code est VIDE par défaut : régénérer une classe du d20 qui
## vit déjà ÉCRASE ce que son .tres portait (les emplacements de sorts du mage, par exemple).
##
## ⚠️⚠️ DEPUIS LE 20 DÉCEMBRE 2026, L'OUTIL NE TOUCHE PLUS À CE QUI EXISTE : un fichier déjà écrit est
## SAUTÉ, et rendu dans la liste « sautees » de son rapport. Son usage est donc de GARNIR CE QUI
## MANQUE (les identifiants sans fichier), et c'est exactement ce que réclament les avertissements du
## moteur (« Le nom de la classe BOSS vient encore du CODE … écris son .tres »). Réécrire vraiment une
## classe ou une race qui vit est un geste exprès : passer `forcer`.
##
## COMMENT S'EN SERVIR (les deux arguments sont facultatifs) :
##
##     var outil := load("res://Outils/classes_vers_tres.gd")
##     outil.ecrire_les_classes()                       # les classes du code qui n'ont PAS de fichier
##     outil.ecrire_les_classes([GameConstants.Classes.ALYS, GameConstants.Classes.CHAZ])
##     outil.ecrire_les_races()                         # idem pour les races
##     outil.ecrire_les_classes([], true)               # réécrit TOUT depuis le code : à ses risques

const DOSSIER_CLASSES_D100: String = "res://Resources/Classes/d100_ps4"
const DOSSIER_CLASSES_D20: String = "res://Resources/Classes/d20_custom"
const DOSSIER_RACES_D100: String = "res://Resources/Races/d100_ps4"
const DOSSIER_RACES_D20: String = "res://Resources/Races/d20_custom"


## Écrit une ressource par CLASSE. `ids` vide = toutes celles que le code définit.
## ⚠️ `forcer` est FAUX par défaut, et c'est la garde la plus importante de cet outil : un fichier déjà écrit
## n'est JAMAIS remplacé (voir plus bas — la ressource d'une classe est sa donnée, cet outil ne connaît que le code).
static func ecrire_les_classes(ids: Array = [], forcer: bool = false) -> Dictionary:
	var ecrits := PackedStringArray()
	var erreurs := PackedStringArray()
	var sautees := PackedStringArray()

	for id_classe in _ids_de_classes(ids):
		var def_classe := DefinitionsPersonnage.get_classe_du_code(id_classe)
		if def_classe == null:
			erreurs.append(
				"aucune définition dans le code pour %s" % GameConstants.get_nom_classe(id_classe)
			)
			continue
		var dossier := (
			DOSSIER_CLASSES_D100
			if def_classe.systeme == GameConstants.SystemeRegles.D100
			else DOSSIER_CLASSES_D20
		)
		var chemin := "%s/%s_classe.tres" % [dossier, _cle_classe(id_classe)]
		# ⚠️⚠️ ON N'ÉCRASE JAMAIS UNE CLASSE DÉJÀ ÉCRITE (20 déc. 2026). La ressource d'une classe est SA DONNÉE —
		# ses tables d'emplacements, ses capacités, son nom —, et cet outil, lui, part des valeurs du CODE : le
		# lancer sur un dossier déjà garni REMPLACERAIT le travail de l'auteur par des valeurs de code. C'est
		# exactement ce qu'il refuse (« on utilise une ressource et point »).
		# ⭐ Son usage est donc de GARNIR CE QUI MANQUE : les identifiants qui n'ont encore aucun fichier, et c'est
		# ce que les avertissements du moteur réclament (« Le nom de la classe BOSS vient encore du CODE »).
		# ⚠️ Pour réécrire vraiment une classe existante, c'est un geste à faire en connaissance — passer `forcer`.
		if ResourceLoader.exists(chemin) and not forcer:
			sautees.append(chemin)
			continue
		DirAccess.make_dir_recursive_absolute(dossier)
		if ResourceSaver.save(def_classe, chemin) != OK:
			erreurs.append("écriture impossible : %s" % chemin)
			continue
		ecrits.append(chemin)

	DefinitionsPersonnage.recharger()
	return _rapport(ecrits, erreurs, sautees)


## Écrit une ressource par RACE. `ids` vide = toutes celles que le code définit.
## ⚠️ `forcer` est FAUX par défaut, pour la même raison que pour les classes : une race déjà écrite est une donnée
## de l'auteur (ses résistances, ses modificateurs), et cet outil ne connaît que les valeurs du code.
static func ecrire_les_races(ids: Array = [], forcer: bool = false) -> Dictionary:
	var ecrits := PackedStringArray()
	var erreurs := PackedStringArray()
	var sautees := PackedStringArray()

	for id_race in _ids_de_races(ids):
		var def_race := DefinitionsPersonnage.get_race_du_code(id_race)
		if def_race == null:
			erreurs.append(
				"aucune définition dans le code pour %s" % GameConstants.get_nom_race(id_race)
			)
			continue
		var dossier := (
			DOSSIER_RACES_D100
			if def_race.systeme == GameConstants.SystemeRegles.D100
			else DOSSIER_RACES_D20
		)
		var chemin := "%s/%s_race.tres" % [dossier, _cle_race(id_race)]
		# ⚠️⚠️ LA MÊME GARDE QUE POUR LES CLASSES, ET ELLE VAUT ENCORE PLUS ICI : les races du d100 sont écrites à
		# la main (leurs résistances, leurs modificateurs), et leurs valeurs ont été données par l'auteur. Un outil
		# qui repart du code les effacerait.
		if ResourceLoader.exists(chemin) and not forcer:
			sautees.append(chemin)
			continue
		DirAccess.make_dir_recursive_absolute(dossier)
		if ResourceSaver.save(def_race, chemin) != OK:
			erreurs.append("écriture impossible : %s" % chemin)
			continue
		ecrits.append(chemin)

	DefinitionsPersonnage.recharger()
	return _rapport(ecrits, erreurs, sautees)


## ==============================================================================
## OUTILS
## ==============================================================================

## Les identifiants demandés, ou tous ceux que le code définit. On passe par la table des
## ARCHÉTYPES : c'est elle qui dit quelles classes le code sait construire.
static func _ids_de_classes(ids: Array) -> Array:
	if not ids.is_empty():
		return ids
	var liste: Array = []
	for id_classe in DefinitionsPersonnage.ARCHETYPE_PAR_CLASSE:
		liste.append(id_classe)
	return liste


static func _ids_de_races(ids: Array) -> Array:
	if not ids.is_empty():
		return ids
	var liste: Array = []
	for id_race in DefinitionsPersonnage.DETAILS_RACES:
		liste.append(id_race)
	return liste


## Le nom d'énuméré d'une classe, en minuscules : ALYS → « alys ». C'est le nom de fichier choisi
## pour ces ressources (« alys_classe.tres »), et il vient de l'identifiant, pas du nom affiché
## (qui peut changer : « Chasseur (agilité) » ne dit pas « Alys »).
static func _cle_classe(id_classe: GameConstants.Classes) -> String:
	var cles: Array = GameConstants.Classes.keys()
	var valeurs: Array = GameConstants.Classes.values()
	var index := valeurs.find(int(id_classe))
	if index < 0:
		return "classe_%d" % int(id_classe)
	return str(cles[index]).to_lower()


static func _cle_race(id_race: GameConstants.Races) -> String:
	var cles: Array = GameConstants.Races.keys()
	var valeurs: Array = GameConstants.Races.values()
	var index := valeurs.find(int(id_race))
	if index < 0:
		return "race_%d" % int(id_race)
	return str(cles[index]).to_lower()


static func _rapport(
	ecrits: PackedStringArray, erreurs: PackedStringArray, sautees: PackedStringArray = PackedStringArray()
) -> Dictionary:
	return {
		"ecrits": ecrits,
		"erreurs": erreurs,
		# ⚠️ CE QUI EXISTAIT DÉJÀ ET QUI N'A PAS ÉTÉ TOUCHÉ : à lire avant de relancer l'outil, parce que c'est
		# la liste des classes (ou des races) dont le fichier est une DONNÉE DE L'AUTEUR, pas une sortie de l'outil.
		"sautees": sautees,
	}
