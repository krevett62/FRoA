extends RefCounted
class_name ClassesDesMonstresWizardry

## LA PASSE DES CLASSES DU BESTIAIRE WIZARDRY (5 janv. 2027 — demande de l'auteur : « Tu peux corriger les classes
## des monstres wizardry oui », après son signalement : « les classes du dossier d20_wizardry qui ne sont pas
## monstre ce n'est pas normal c'est toi qui as dû les fixer lors de l'import »).
##
## ⚠️⚠️ CE QU'ELLE RÉPARE : l'import Wizardry transformait le TYPE du classeur en CLASSE DE HÉROS (ninja → Ninja,
## fighter → Guerrier…). Or un HÉROS et une CRÉATURE DU BESTIAIRE ne se lisent pas de la même façon, et ça se paie
## sur DEUX nombres :
##   • sa CA se CALCULE (`10 + Dextérité`, voir FicheEntite.get_stat_totale) au lieu de garder celle du fichier —
##     mesuré : 10 au lieu de 11 à 18 sur ces fiches ;
##   • la part de sa CARACTÉRISTIQUE s'ajoute à des sauvegardes qui portent DÉJÀ leur total — un double compte.
## La table de l'outil d'import est corrigée (`CLASSES_DU_FICHIER` est désormais vide et le type n'est plus qu'un
## recensement du compte rendu) ; cette passe applique la même correction à ce qui est DÉJÀ écrit.
##
## ⭐⭐ ELLE RETIRE LA LIGNE, ELLE N'ÉCRIT PAS « MONSTRE ». Le défaut de `FicheEntite.classe` EST
## `GameConstants.Classes.MONSTRE` (fiche_entite.gd), et 118 des 176 fiches de ce dossier n'écrivent aucune classe :
## leur silence EST leur classe. Écrire `classe = 14` sur les 56 autres les figerait sur une valeur qui est déjà
## leur défaut — exactement le défaut qu'on vient de corriger pour l'édition, où la recopie de la valeur gelait la
## fiche au jour de sa création. Après la passe, les 176 fiches de `d20_wizardry` sont muettes de la même façon.
##
## ⚠️⚠️ ET ELLE NE TOUCHE PAS AUX DEUX TÉMOINS : `assassin3e.tres` et `assassin4e.tres` sont les SEULES fiches du
## projet qui déclarent leur ÉDITION (3e et 4e) dans une classe partagée — l'auteur l'a dit lui-même (« les
## assassins ce sont des essais uniquement »), et elles éprouvent la règle « la fiche l'emporte si elle l'écrit »
## (voir FicheEntite.get_edition). Elles garderont donc leur `classe = 9` : ce sont des essais, pas des donnes.
##
## ⚠️ SUBSTITUTION TEXTUELLE, JAMAIS `ResourceSaver` : on retire LA ligne `classe = …` et rien d'autre, donc aucun
## réglage écrit à la main dans ces fichiers ne peut bouger (ni `classe_armure`, ni `edition`, ni les capacités).
## Chaque fichier réécrit est d'abord copié dans `user://test_tmp/avant_classes_wizardry/`, et une sauvegarde DÉJÀ
## PRÉSENTE N'EST JAMAIS ÉCRASÉE (la première reste la référence). `appliquer(true)` ne fait que COMPTER : c'est
## le mode par défaut.

## Le dossier passé en revue : le seul bestiaire où l'import a posé des classes de héros (mesuré — `d20_custom` et
## `d20_edited` n'écrivent aucune classe du tout).
const RACINE: String = "res://Resources/Monsters/d20_wizardry"

## Les sauvegardes, jamais écrasées (voir `_sauvegarder`).
const DOSSIER_DES_SAUVEGARDES: String = "user://test_tmp/avant_classes_wizardry"

## LES DEUX FICHES QU'ON NE TOUCHE PAS, et la raison : ce sont les essais de l'auteur (voir l'en-tête).
const TEMOINS: PackedStringArray = ["assassin3e.tres", "assassin4e.tres"]


## LE GESTE. `a_blanc` (le défaut) compte sans écrire une seule ligne : c'est ainsi que se montre un compte rendu
## avant de toucher aux fichiers. Rend { "lues", "a_corriger", "ecrites", "sauvegardes", "temoin", "par_classe",
## "exemples", "obstacles" }.
##
## ⚠️ LES LISTES DU RAPPORT SONT DES `Array`, JAMAIS DES `PackedStringArray` : un PackedStringArray est un type
## VALEUR, donc `(rapport["exemples"] as PackedStringArray).append(x)` mute une copie jetée aussitôt et le rapport
## ressort vide — le compte rendu ment alors qu'il est la seule chose qu'on lit avant d'écrire (constaté le
## 5 janv. 2027, la première version de cet outil annonçait « témoins : aucun » avec 56 fiches à corriger).
static func appliquer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"lues": 0,
		"a_corriger": 0,
		"ecrites": 0,
		"sauvegardes": 0,
		"temoin": [],
		"par_classe": {},
		"exemples": [],
		"obstacles": [],
	}
	var fichiers := DirAccess.get_files_at(RACINE)
	fichiers.sort()
	for fichier in fichiers:
		if not fichier.ends_with(".tres"):
			continue
		rapport["lues"] = int(rapport["lues"]) + 1
		var chemin := "%s/%s" % [RACINE, fichier]
		var texte := FileAccess.get_file_as_string(chemin)
		if texte.is_empty():
			_obstacle(rapport, "%s : fichier illisible" % fichier)
			continue
		var corrige := _corriger(texte)
		if corrige == texte:
			continue
		var classe_ecrite := _classe_du_texte(texte)
		var par_classe: Dictionary = rapport["par_classe"]
		par_classe[classe_ecrite] = int(par_classe.get(classe_ecrite, 0)) + 1
		# ⚠️ LE TÉMOIN EST COMPTÉ, PAS RÉÉCRIT : c'est ce qui prouve que la passe l'a laissé tranquille.
		if TEMOINS.has(fichier):
			(rapport["temoin"] as Array).append("%s (%s)" % [fichier, classe_ecrite])
			continue
		rapport["a_corriger"] = int(rapport["a_corriger"]) + 1
		if (rapport["exemples"] as Array).size() < 8:
			(rapport["exemples"] as Array).append("%s : %s → (rien)" % [fichier, classe_ecrite])
		if a_blanc:
			continue
		if not _sauvegarder(fichier, texte):
			_obstacle(rapport, "%s : sauvegarde impossible" % fichier)
			continue
		rapport["sauvegardes"] = int(rapport["sauvegardes"]) + 1
		var ecriture := FileAccess.open(chemin, FileAccess.WRITE)
		if ecriture == null:
			_obstacle(rapport, "%s : écriture impossible" % fichier)
			continue
		ecriture.store_string(corrige)
		ecriture.close()
		rapport["ecrites"] = int(rapport["ecrites"]) + 1
	return rapport


## Le compte rendu, écrit pour être lu tel quel.
static func resume(rapport: Dictionary, a_blanc: bool) -> String:
	var lignes := PackedStringArray()
	lignes.append("PASSE DES CLASSES DU BESTIAIRE WIZARDRY%s" % (" (À BLANC — rien n'est écrit)" if a_blanc else ""))
	lignes.append("  fiches lues                   : %d" % int(rapport["lues"]))
	lignes.append("  fiches portant une classe     : %d" % int(rapport["a_corriger"]))
	lignes.append("  fiches réécrites              : %d" % int(rapport["ecrites"]))
	lignes.append("  sauvegardes écrites           : %d" % int(rapport["sauvegardes"]))
	var par_classe: Dictionary = rapport["par_classe"]
	for classe_ecrite in par_classe.keys():
		lignes.append("    · %-34s : %d" % [classe_ecrite, int(par_classe[classe_ecrite])])
	var temoin: Array = rapport["temoin"]
	lignes.append("  TÉMOINS LAISSÉS TELS QUELS    : %s" % (
		", ".join(PackedStringArray(temoin)) if not temoin.is_empty() else "(aucun trouvé — à vérifier !)"))
	for exemple in (rapport["exemples"] as Array):
		lignes.append("    · %s" % exemple)
	if (rapport["exemples"] as Array).size() < int(rapport["a_corriger"]):
		lignes.append("    · … et %d autres" % (int(rapport["a_corriger"]) - (rapport["exemples"] as Array).size()))
	for obstacle in (rapport["obstacles"] as Array):
		lignes.append("  ⚠️ %s" % obstacle)
	return "\n".join(lignes)


## RETIRE la ligne `classe = …` de la fiche, et rend le texte INCHANGÉ quand elle n'en écrit aucune (une fiche
## muette suit déjà le défaut, qui est MONSTRE : voir l'en-tête).
static func _corriger(texte: String) -> String:
	var lignes := texte.split("\n")
	for index in lignes.size():
		# ⚠️ `classe_armure = 14` ne commence PAS par « classe = » : la comparaison porte bien sur la bonne ligne.
		if lignes[index].begins_with("classe = "):
			lignes.remove_at(index)
			return "\n".join(lignes)
	return texte


## La classe que la fiche porte aujourd'hui, telle qu'elle est ÉCRITE, avec son NOM (pour le compte rendu).
static func _classe_du_texte(texte: String) -> String:
	for ligne in texte.split("\n"):
		if ligne.begins_with("classe = "):
			var index := ligne.strip_edges().replace("classe = ", "")
			if index.is_valid_int():
				var classe: int = int(index)
				return "classe %d (%s)" % [classe, DefinitionsPersonnage.nom_de_classe(classe)]
			return "classe %s" % index
	return "(aucune)"


## La copie de sécurité, DANS `user://` ET JAMAIS PAR-DESSUS : si une sauvegarde existe déjà, c'est la première
## qui reste (elle seule dit ce que le fichier portait AVANT toute passe).
static func _sauvegarder(fichier: String, texte: String) -> bool:
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_SAUVEGARDES)
	var chemin := "%s/%s" % [DOSSIER_DES_SAUVEGARDES, fichier]
	if FileAccess.file_exists(chemin):
		return true
	var copie := FileAccess.open(chemin, FileAccess.WRITE)
	if copie == null:
		return false
	copie.store_string(texte)
	copie.close()
	return true


static func _obstacle(rapport: Dictionary, message: String) -> void:
	(rapport["obstacles"] as Array).append(message)
