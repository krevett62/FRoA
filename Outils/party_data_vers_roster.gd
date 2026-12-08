## ==============================================================================
## ÉCRIRE LE ROSTER DU d100 D'APRÈS LA FEUILLE « PARTY DATA »
## ==============================================================================
##
## POURQUOI CET OUTIL. Un héros du d100 vit dans TROIS fichiers : la feuille du classeur
## (`Docs/VBA/party_data.tsv`), sa DÉFINITION DE CLASSE (`Resources/Classes/d100_ps4`) et sa FICHE
## de roster (`Resources/Characters/Roster_d100`). Les deux premières se régénèrent
## (`Outils/classes_vers_tres.gd`), la troisième s'édite à la main — et c'est là que les valeurs
## finissent par diverger : une fiche écrite avant une correction de la feuille garde l'ancienne
## valeur pour toujours, et rien ne le signale.
##
## CE QU'IL ÉCRIT, et RIEN D'AUTRE :
##   • les six caractéristiques de BASE, prises aux colonnes « B-For B-Con B-Dex B-Agi B-Int B-Men » ;
##   • les CAPACITÉS DU NIVEAU 1 de la classe du héros (`DefinitionClasse.get_ids_capacites(1)`) et
##     leur compte d'usages journaliers — la fiche et sa classe disent donc exactement la même chose ;
##   • l'ÉQUIPEMENT de la colonne « Equip », chaque objet allant dans l'emplacement que SA PROPRE
##     définition annonce (c'est elle qui sait qu'une robe se porte sur le corps) ;
##   • les bonus PLATS des dérivées, nuls sur un personnage nu (voir `_ecrire_derivees`).
##
## ⚠️ LA FEUILLE PUBLIE DEUX SÉRIES, ET IL FAUT LA BONNE. « Int » est le TOTAL, « E-Int » ce que les
## objets y mettent : la canne en bois de Rune explique son 12 (11 de base + 1). Prendre la colonne
## simple pour la base d'une fiche qui ajoute ensuite son équipement ferait compter la canne DEUX
## FOIS. C'est pourquoi tout ce qui est lu ici vient d'une colonne « B- », la BASE.
##
## ⚠️ CE QU'IL NE TOUCHE PAS : les résistances (elles viennent de la RACE), les PV/TP/SP, l'XP, le
## portrait, les compétences, le grimoire, tout le reste de la fiche. Il ne crée aucune fiche
## manquante — il le signale.
##
## ⚠️ LES OBJETS RESTENT DES RÉFÉRENCES au catalogue, comme dans le roster du d20 : chaque fiche les
## désolidarise au chargement (`FicheEntite.rendre_objets_uniques`, appelée par GameState), donc deux
## héros qui portent le même modèle de couteau ne partagent pas le même exemplaire en jeu.
##
## COMMENT S'EN SERVIR :
##
##     var outil := load("res://Outils/party_data_vers_roster.gd")
##     var rapport := outil.ecrire_le_roster()
##     print(rapport["ecrits"], rapport["problemes"])
##
## Relançable : il réécrit les mêmes fichiers et ne touche à rien d'autre.

const CHEMIN_FEUILLE: String = "res://Docs/VBA/party_data.tsv"
const DOSSIER_ROSTER: String = "res://Resources/Characters/Roster_d100"
const DOSSIER_OBJETS: String = "res://Resources/Items"
const DOSSIER_OBJETS_D100: String = "res://Resources/Items/d100_ps4"

## Les six caractéristiques de la feuille, et le champ de fiche qui les reçoit.
## Les DEUX noms sont pris tels quels dans l'en-tête de la feuille, sans rien deviner.
const CARACTERISTIQUES: Array = [
	["For", "force"],
	["Con", "constitution"],
	["Dex", "dexterite"],
	["Agi", "agilite"],
	["Int", "intelligence"],
	["Men", "mental"],
]

## Le préfixe des colonnes de BASE de la feuille : « B-For » est la Force du personnage, « For » son
## total (base + équipement).
const PREFIXE_BASE: String = "B-"

## Les cases vides de la colonne « Equip » : la feuille termine ses listes par des « 0 »
## (des emplacements réservés du classeur, pas des objets).
const CASES_VIDES: Array = ["", "Empty", "0", "-"]


## Écrit la fiche de chaque héros dans `dossier`. Renvoie
## { "ecrits": Array[String], "problemes": Array[String] }.
static func ecrire_le_roster(dossier: String = DOSSIER_ROSTER) -> Dictionary:
	var ecrits: Array[String] = []
	var problemes: Array[String] = []
	var lignes: Array = _lire_la_feuille(problemes)
	if lignes.is_empty():
		problemes.append("aucun héros lu dans %s" % CHEMIN_FEUILLE)
		return { "ecrits": ecrits, "problemes": problemes }

	var objets: Dictionary = _objets_par_nom()

	for ligne_brute in lignes:
		var ligne: Dictionary = ligne_brute
		var nom: String = str(ligne.get("Party", "")).strip_edges()
		var chemin := "%s/%s.tres" % [dossier, nom.to_lower()]
		if not ResourceLoader.exists(chemin):
			problemes.append("%s : aucune fiche dans %s" % [nom, dossier])
			continue
		var fiche: FicheEntite = load(chemin)
		if fiche == null:
			problemes.append("%s : %s n'est pas une fiche de personnage" % [nom, chemin])
			continue

		_ecrire_caracteristiques(fiche, ligne, nom, problemes)
		_ecrire_derivees(fiche)
		_ecrire_capacites(fiche, nom, problemes)
		_ecrire_equipement(fiche, ligne, objets, nom, problemes)

		if ResourceSaver.save(fiche, chemin) != OK:
			problemes.append("%s : écriture impossible" % chemin)
		else:
			ecrits.append(chemin)

	return { "ecrits": ecrits, "problemes": problemes }


## Les six caractéristiques de BASE, écrites sur la fiche TELLES QUE la feuille les donne.
static func _ecrire_caracteristiques(
	fiche: FicheEntite, ligne: Dictionary, nom: String, problemes: Array[String]
) -> void:
	for paire in CARACTERISTIQUES:
		var simple: String = paire[0]
		var champ: String = paire[1]
		var valeur: String = _valeur(ligne, PREFIXE_BASE + simple, simple)
		if not valeur.is_valid_int():
			problemes.append("%s : la feuille n'a pas de valeur pour « %s »" % [nom, simple])
			continue
		fiche.set(champ, int(valeur))


## LES QUATRE DÉRIVÉES du d100, et ce que la fiche doit y porter.
##
## Le classeur les calcule chacune comme UNE CARACTÉRISTIQUE plus ce que l'équipement apporte :
##
##     Att = Force + E-For/E-Att          Def = Constitution + E-Con/E-Def
##     Mag = Intelligence + E-Mag/Int     Mdf = Mental + E-Men/E-Mdf
##
## C'est déjà ce que fait le moteur (`FicheEntite.get_stat_totale`, clés « attaque », « defense »,
## « magie », « mdf »), équipement compris : il n'y a donc RIEN à écrire dans la fiche, sinon les
## BONUS PLATS qu'un sort ou un don y ajouterait — et sur un personnage nu, ils sont NULS.
##
## ⚠️ Le piège que ces deux lignes évitent : `DefinitionClasse.get_attaque(1)` valait 1 pour trois
## classes (table du CODE) et `appliquer_definition_classe` écrivait ce « +1 » dans `bonus_attaque`,
## que le moteur AJOUTE à l'attaque calculée — Chaz affichait Att 20 au lieu de 19 (9 de Force + 5
## par couteau).
##
## ⚠️ ET LA DÉFENSE S'APPELLE « defense », PAS « classe_armure ». La classe d'armure est une notion du
## d20, et la Défense du d100 part de la CONSTITUTION : recopier une Constitution dans ce champ-là ne
## sert à rien et trompe qui le lit.
static func _ecrire_derivees(fiche: FicheEntite) -> void:
	fiche.bonus_attaque = 0
	fiche.classe_armure = 0


## Une valeur de la feuille : la colonne `preferee` d'abord, la colonne `repli` si la première manque.
static func _valeur(ligne: Dictionary, preferee: String, repli: String) -> String:
	var valeur: String = str(ligne.get(preferee, "")).strip_edges()
	if valeur.is_valid_int():
		return valeur
	return str(ligne.get(repli, "")).strip_edges()


## Les capacités du NIVEAU 1 de la classe, reprises telles quelles, puis le compte des usages
## journaliers — c'est `initialiser_usages_journaliers()` qui donne au pouvoir-signature le nombre
## d'utilisations de la feuille (« Earth », 3 usages pour Chaz) et UNE aux autres.
static func _ecrire_capacites(fiche: FicheEntite, nom: String, problemes: Array[String]) -> void:
	var def_classe: DefinitionClasse = fiche.get_definition_classe()
	if def_classe == null:
		problemes.append(
			"%s : aucune classe (%d) — capacités laissées telles quelles" % [nom, fiche.classe]
		)
		return
	for id_brut in def_classe.get_ids_capacites(1):
		var identifiant: String = str(id_brut)
		if fiche.apprendre_capacite(identifiant) == null:
			problemes.append(
				"%s : capacité introuvable dans le catalogue — « %s »" % [nom, identifiant]
			)
	fiche.initialiser_usages_journaliers()


## L'équipement de la colonne « Equip ». On repart d'une fiche nue : l'ancien matériel est retiré
## (de force, un objet maudit ne doit pas bloquer un outil hors jeu) et le sac est vidé, parce qu'un
## roster de niveau 1 n'a que son paquetage de départ.
static func _ecrire_equipement(
	fiche: FicheEntite, ligne: Dictionary, objets: Dictionary, nom: String, problemes: Array[String]
) -> void:
	for cle in fiche.equipement.keys():
		var slot: GameConstants.SlotType = cle as GameConstants.SlotType
		fiche.desequiper_slot(slot, true)
	fiche.inventaire.clear()

	for morceau in str(ligne.get("Equip", "")).split("//"):
		var objet: String = morceau.strip_edges()
		if objet.is_empty() or CASES_VIDES.has(objet):
			continue
		var cle := objet.to_lower()
		if not objets.has(cle):
			problemes.append("%s : aucun objet ne s'appelle « %s »" % [nom, objet])
			continue
		var item: FicheItem = objets[cle]
		var resultat: Dictionary = _poser(fiche, item)
		if not bool(resultat.get("succes", false)):
			problemes.append("%s : « %s » — %s" % [nom, objet, resultat.get("message", "")])


## Pose un objet dans l'emplacement que sa définition annonce. La feuille donne DEUX FOIS la même arme
## quand le héros en tient une dans chaque main (Chaz, Gryz, Rika) : comme `equiper_item` REMPLACE ce
## qui occupe déjà l'emplacement, la seconde passe par l'autre main — sans quoi il n'y aurait qu'une
## arme là où le classeur en décrit deux.
static func _poser(fiche: FicheEntite, item: FicheItem) -> Dictionary:
	var emplacement: GameConstants.SlotType = item.emplacement
	var occupant: FicheItem = fiche.equipement.get(emplacement)
	if occupant != null and emplacement == GameConstants.SlotType.MAIN_D \
			and fiche.equipement.get(GameConstants.SlotType.MAIN_G) == null:
		fiche._definir_slot(GameConstants.SlotType.MAIN_G, item)
		return { "succes": true, "message": "%s dans l'autre main" % item.get_nom_affiche() }
	return fiche.equiper_item(item)


## La feuille, une entrée par héros, indexée par NOM DE COLONNE (« For », « Equip »…).
## Les lignes de séparation et la ligne « Blank » ne sont pas des personnages : elles sont sautées.
static func _lire_la_feuille(problemes: Array[String]) -> Array:
	var lignes: Array = []
	var fichier := FileAccess.open(CHEMIN_FEUILLE, FileAccess.READ)
	if fichier == null:
		problemes.append("feuille illisible : %s" % CHEMIN_FEUILLE)
		return lignes
	var entete := fichier.get_line().split("\t")
	while not fichier.eof_reached():
		var cellules := fichier.get_line().split("\t")
		if cellules.size() < entete.size():
			continue
		var nom := cellules[0].strip_edges()
		if nom.is_empty() or nom == "Blank":
			continue
		var ligne := {}
		for i in entete.size():
			ligne[entete[i].strip_edges()] = cellules[i]
		lignes.append(ligne)
	return lignes


## Tous les objets du projet, indexés par nom affiché en minuscules. Le dossier du d100 passe en
## DERNIER : ses objets portent les noms du classeur, et un « Dagger » du d20 ne doit pas répondre à
## la place du sien.
static func _objets_par_nom() -> Dictionary:
	var par_nom := {}
	for chemin in _tres(DOSSIER_OBJETS) + _tres(DOSSIER_OBJETS_D100):
		var item: FicheItem = load(chemin)
		if item != null and not item.nom.is_empty():
			par_nom[item.nom.to_lower()] = item
	return par_nom


## Tous les .tres d'un dossier, sous-dossiers compris : l'auteur range ses ressources comme il veut,
## un chemin en dur se casserait.
static func _tres(dossier: String) -> PackedStringArray:
	var trouves := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dossier):
		return trouves
	for fichier in DirAccess.get_files_at(dossier):
		if fichier.ends_with(".tres"):
			trouves.append("%s/%s" % [dossier, fichier])
	for sous in DirAccess.get_directories_at(dossier):
		trouves.append_array(_tres("%s/%s" % [dossier, sous]))
	return trouves
