extends RefCounted
class_name CANetteDesMonstres

## LA PASSE DE LA CLASSE D'ARMURE DU BESTIAIRE d20 — « la valeur écrite est un SOCLE » (5 janv. 2027, décision de
## l'auteur : « on va unifier tout le monde dans la façon d'écrire la CA… l'erreur au départ c'est d'être parti lors
## de l'import sur valeur = CA totale alors qu'elle aurait dû déduire le modificateur de dextérité »).
##
## ⚠️⚠️ CE QU'ELLE RÉPARE : le champ `classe_armure` d'une créature portait la **CA TOTALE** du compendium (dragon
## 19, aboleth 17), et le moteur la prenait telle quelle — c'était la branche `classe == MONSTRE`. Dès que cette
## branche disparaît (le calcul devient celui de tout le monde : `champ + Dextérité + armure de race`), la même
## valeur donnerait la CA **plus la Dextérité** : un double compte, mesuré sur 563 fiches (jusqu'à +9 par fiche).
##
## ⭐ LA FORMULE EST CELLE DE LA NEUTRALITÉ : on retire EXACTEMENT ce que le moteur ajoutera, ni plus ni moins.
##   nouvelle valeur = champ − modificateur de Dextérité − armure naturelle de la race
##
## ⚠️ C'EST POUR CELA QU'IL N'Y A RIEN À FAIRE DU TERME D'ÉDITION : il s'ajoute APRÈS la branche, avant comme
## après la passe (il s'annule de lui-même dans l'égalité). Une créature en 4e garde donc la même CA jouée.
## ⭐ RÉSULTAT : aucune créature du bestiaire ne change de CA — on change seulement l'ENDROIT où elle est écrite.
##
## ⚠️ SUBSTITUTION TEXTUELLE, JAMAIS `ResourceSaver` : on remplace la valeur de LA ligne `classe_armure = …` et rien
## d'autre, donc aucun réglage écrit à la main ne peut bouger (ni les capacités, ni les sauvegardes, ni les états).
## Chaque fichier réécrit est d'abord copié dans `user://test_tmp/avant_ca_nette/`, et une sauvegarde DÉJÀ PRÉSENTE
## N'EST JAMAIS ÉCRASÉE. `appliquer(true)` ne fait que COMPTER : c'est le mode par défaut.

## Les trois bestiaires du d20 (leur `systeme` vaut D20, mesuré : 276 + 461 + 176 fiches).
const RACINES: PackedStringArray = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
	"res://Resources/Monsters/d20_wizardry",
]

## Les sauvegardes, jamais écrasées (voir `_sauvegarder`).
const DOSSIER_DES_SAUVEGARDES: String = "user://test_tmp/avant_ca_nette"


## LE GESTE. `a_blanc` (le défaut) compte sans écrire une seule ligne.
static func appliquer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"lues": 0,
		"a_corriger": 0,
		"ecrites": 0,
		"sauvegardes": 0,
		"lignes_creees": 0,
		"gares": [],          # les fiches dont la CA ne bouge pas (Dextérité 10 : rien à retirer)
		"exemples": [],
		"obstacles": [],
	}
	for racine in RACINES:
		var fichiers := DirAccess.get_files_at(racine)
		fichiers.sort()
		for fichier in fichiers:
			if not fichier.ends_with(".tres"):
				continue
			rapport["lues"] = int(rapport["lues"]) + 1
			# ⚠️⚠️ LA PASSE N'EST PAS IDEMPOTENTE : elle retire ce que le moteur ajoutera, donc la RELANCER le
			# retirerait une SECONDE fois. La sauvegarde est le seul témoin de l'état d'AVANT : sa présence veut
			# dire « cette fiche est déjà passée », et la passe la laisse alors tranquille. ⭐ Pour la rejouer sur
			# une fiche, il faut effacer SA sauvegarde.
			if _deja_traitee(racine.get_file(), fichier):
				rapport["deja_faites"] = int(rapport.get("deja_faites", 0)) + 1
				continue
			var chemin := "%s/%s" % [racine, fichier]
			var texte := FileAccess.get_file_as_string(chemin)
			if texte.is_empty():
				_obstacle(rapport, "%s/%s : fichier illisible" % [racine.get_file(), fichier])
				continue
			# ⚠️ ON MESURE EN CHARGANT LA FICHE : c'est le MOTEUR qui dit de combien sa CA bougerait, jamais un
			# calcul refait ici (sinon la passe et le jeu pourraient diverger le jour où la formule change).
			var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
			if fiche == null:
				_obstacle(rapport, "%s/%s : fiche illisible" % [racine.get_file(), fichier])
				continue
			if fiche.systeme != GameConstants.SystemeRegles.D20:
				continue
			var a_retirer := fiche.get_modificateur_dexterite_pour_la_ca() + fiche.get_classe_armure_de_la_race()
			if a_retirer == 0:
				(rapport["gares"] as Array).append("%s/%s" % [racine.get_file(), fichier])
				continue
			var nouvelle: int = fiche.classe_armure - a_retirer
			var corrige := _corriger(texte, fiche.classe_armure, nouvelle)
			if corrige.is_empty():
				_obstacle(rapport, "%s/%s : la ligne « classe_armure = %d » est introuvable" % [
					racine.get_file(), fichier, fiche.classe_armure])
				continue
			rapport["a_corriger"] = int(rapport["a_corriger"]) + 1
			if not _ecrit_la_ligne(texte):
				rapport["lignes_creees"] = int(rapport["lignes_creees"]) + 1
			if (rapport["exemples"] as Array).size() < 8:
				(rapport["exemples"] as Array).append("%s/%s : %d → %d (Dextérité %+d)" % [
					racine.get_file(), fichier, fiche.classe_armure, nouvelle,
					fiche.get_modificateur_dexterite_pour_la_ca()])
			if a_blanc:
				continue
			if not _sauvegarder(racine.get_file(), fichier, texte):
				_obstacle(rapport, "%s/%s : sauvegarde impossible" % [racine.get_file(), fichier])
				continue
			rapport["sauvegardes"] = int(rapport["sauvegardes"]) + 1
			var ecriture := FileAccess.open(chemin, FileAccess.WRITE)
			if ecriture == null:
				_obstacle(rapport, "%s/%s : écriture impossible" % [racine.get_file(), fichier])
				continue
			ecriture.store_string(corrige)
			ecriture.close()
			rapport["ecrites"] = int(rapport["ecrites"]) + 1
	return rapport


## Le compte rendu, écrit pour être lu tel quel.
static func resume(rapport: Dictionary, a_blanc: bool) -> String:
	var lignes := PackedStringArray()
	lignes.append("PASSE DE LA CA DU BESTIAIRE d20%s" % (" (À BLANC — rien n'est écrit)" if a_blanc else ""))
	lignes.append("  fiches lues                   : %d" % int(rapport["lues"]))
	lignes.append("  fiches déjà traitées (sauvegarde présente : laissées TELLES QUELLES) : %d" % int(rapport.get("deja_faites", 0)))
	lignes.append("  fiches à corriger             : %d" % int(rapport["a_corriger"]))
	lignes.append("  fiches réécrites              : %d" % int(rapport["ecrites"]))
	lignes.append("  sauvegardes écrites           : %d" % int(rapport["sauvegardes"]))
	lignes.append("  dont la ligne CRÉÉE (fiche qui ne l'écrivait pas) : %d" % int(rapport["lignes_creees"]))
	lignes.append("  fiches que la passe ne touche pas (Dextérité 10) : %d" % (rapport["gares"] as Array).size())
	for exemple in (rapport["exemples"] as Array):
		lignes.append("    · %s" % exemple)
	if (rapport["exemples"] as Array).size() < int(rapport["a_corriger"]):
		lignes.append("    · … et %d autres" % (int(rapport["a_corriger"]) - (rapport["exemples"] as Array).size()))
	for obstacle in (rapport["obstacles"] as Array):
		lignes.append("  ⚠️ %s" % obstacle)
	return "\n".join(lignes)


## Remplace la VALEUR de la ligne `classe_armure = …`, ou CRÉE cette ligne quand la fiche ne l'écrit pas (elle porte
## alors la valeur par défaut, et sans cette ligne sa CA changerait). Rend "" si aucune ancre n'est trouvée.
##
## ⚠️ `classe_armure = 17` NE DOIT PAS se confondre avec `classe_armure = 17.0` ni avec une autre propriété : on
## compare la LIGNE ENTIÈRE, et rien d'autre.
static func _corriger(texte: String, ancienne: int, nouvelle: int) -> String:
	var attendue := "classe_armure = %d" % ancienne
	var lignes := texte.split("\n")
	for index in lignes.size():
		if lignes[index].strip_edges() == attendue:
			lignes[index] = "classe_armure = %d" % nouvelle
			return "\n".join(lignes)
	# ⚠️ LA FICHE N'ÉCRIT PAS SON `classe_armure` (une seule dans le bestiaire : shoalar_quanderil, écrit à la main,
	# dont tous les champs de défense sont au défaut). Sa CA changerait donc de 1 : il faut CRÉER la ligne. On
	# l'insère à sa place de DÉCLARATION — juste avant la première des sauvegardes qui la suivent dans le script —
	# pour que le fichier reste écrit comme Godot l'écrit lui-même.
	for ancre in ["vigueur = ", "reflexe = ", "volonte = "]:
		for index in lignes.size():
			if lignes[index].begins_with(ancre):
				lignes.insert(index, "classe_armure = %d" % nouvelle)
				return "\n".join(lignes)
	return ""


## LA FICHE EST-ELLE DÉJÀ PASSÉE ? La sauvegarde d'une passe est le témoin de l'état d'AVANT, et elle n'est
## jamais écrasée : sa PRÉSENCE dit qu'une exécution est déjà passée par cette fiche. C'est le garde-fou de
## l'idempotence (voir `appliquer`).
static func _deja_traitee(sous_dossier: String, fichier: String) -> bool:
	return FileAccess.file_exists("%s/%s/%s" % [DOSSIER_DES_SAUVEGARDES, sous_dossier, fichier])


## La copie de sécurité, DANS `user://` ET JAMAIS PAR-DESSUS : si une sauvegarde existe déjà, c'est la première qui
## reste (elle seule dit ce que le fichier portait AVANT toute passe).
static func _sauvegarder(sous_dossier: String, fichier: String, texte: String) -> bool:
	var dossier := "%s/%s" % [DOSSIER_DES_SAUVEGARDES, sous_dossier]
	DirAccess.make_dir_recursive_absolute(dossier)
	var chemin := "%s/%s" % [dossier, fichier]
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


## ⚠️ `begins_with`, et pas `contains` : « bonus_classe_armure = … » CONTIENT « classe_armure = » sans être la ligne
## qu'on cherche.
static func _ecrit_la_ligne(texte: String) -> bool:
	for ligne in texte.split("\n"):
		if ligne.begins_with("classe_armure = "):
			return true
	return false
