class_name EtatsDansLesEffets
extends RefCounted

## ⭐⭐⭐⭐⭐ L'ÉTAT DES CAPACITÉS DESCEND DANS LEURS EFFETS — l'outil de la passe, À BLANC PAR DÉFAUT.
##
## Demande de l'auteur (5 janv. 2027) : « dans le groupe Liste des Effets, normalement on doit pouvoir
## lister tout ce que fait une capacité dans Effets, Effets_hit, Effets_miss et le bool cible les morts.
## Tout ce qui concerne les statuts en théorie doit être gérable depuis l'effet. »
##
## ⚠️⚠️ IL FAIT DEUX CHOSES, ET RIEN D'AUTRE :
##
##   1. LES EFFETS QUI PORTENT ENCORE L'ANCIEN SINGULIER (`EffetCapacite.statut_inflige`) reçoivent leur
##      valeur dans la LISTE (`statuts_infliges`), et la ligne singulière disparaît. Le moteur lit déjà
##      la liste d'abord (`EffetCapacite.les_etats_infliges`) : la donnée devient VISIBLE là où l'auteur
##      la cherche, et RIEN ne change en jeu. C'est ce que montrait sa capture — un « Souffle (sommeil) »
##      de monstre Wizardry dont l'état vivait dans `Statut Inflige`, la liste à taille 0.
##
##   2. LES CAPACITÉS QUI PORTENT ENCORE LEUR ÉTAT le confient à un effet :
##        • s'il existe un EFFET-JUGE — le premier effet à SAUVEGARDE, celui que `get_effet_de_l_etat`
##          désigne — c'est LUI qui reçoit l'état : il garde sa sauvegarde, donc le verdict qui refusait
##          l'état le refuse encore, et la suite des tirages ne bouge pas d'un dé ;
##        • sinon un effet `STATUT` NEUF est ajouté à `effets_hit`. ⭐ IL TOMBE AINSI EN DERNIER (les
##          effets de base viennent d'abord, voir `FicheCapacite.get_effets_pour`) : c'est EXACTEMENT la
##          place de l'ancien état de la capacité, qui était posé après tous ses effets. Et « toucher est
##          la porte de l'état » est préservé — un coup MANQUÉ ne fait pas partir `effets_hit`, vérifié
##          le 5 janv. 2027 — ou `effets` pour une APTITUDE (une passive porte ses effets sur elle-même,
##          la riposte ignorant les effets d'état : voir `ApplicationEffets`).
##
## ⚠️⚠️ CE QU'IL NE FAIT PAS, ET C'EST DÉLIBÉRÉ :
##   • les pouvoirs du CLASSEUR (d100) gardent leur `statut_inflige` — leur état vit dans leur groupe
##     d100 (`ParametresD100.statut_principal`), chantier à part demandé par l'auteur. `_statut_pose_par`
##     continue donc de lire le champ comme repli, et le retirer de `FicheCapacite` serait prématuré ;
##   • une capacité qui PORTE UNE ATTAQUE et dont le juge est dans `effets` (la liste de base, qui part
##     même sur un coup manqué) est LAISSÉE INTACTE et signalée dans `a_voir` : y descendre l'état
##     changerait la règle du toucher, et c'est à l'auteur de trancher ce cas-là.
##
## ⚠️ RÉÉCRITURE TEXTUELLE, jamais `ResourceSaver` (règle du projet : une réécriture par l'outil
## réordonnerait les fichiers et changerait les UID). Sauvegarde de chaque fichier touché sous
## `user://test_tmp/avant_migration_etats/`.

const DOSSIER_BACKUP := "user://test_tmp/avant_migration_etats/"
const DOSSIER_BACKUP_D100 := "user://test_tmp/avant_migration_d100/"
const CHEMIN_FICHE := "res://Engine/fiches/fiche_capacite.gd"
const CHEMIN_EFFET := "res://Engine/fiches/effet_capacite.gd"


## Le rapport de la passe — à blanc comme réelle. `desaccords`, `a_voir` et `obstacles` sont ce qui mérite
## un œil : ce qui n'a PAS été fait, et pourquoi.
static func executer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"effets_normalises": 0,
		"capacites_migrees": 0,
		"capacites_au_classeur": 0,
		"nouveaux_effets": 0,
		"notes": [],
		"desaccords": [],
		"a_voir": [],
		"obstacles": [],
	}
	var a_faire: Array[Dictionary] = []
	for chemin in _tous_les_tres():
		var texte := FileAccess.get_file_as_string(chemin)
		if not texte.contains("statut_inflige"):
			continue
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		var nouveau := _transformer(chemin, texte, rapport)
		if nouveau != texte:
			a_faire.append({"chemin": chemin, "avant": texte, "apres": nouveau})

	_appliquer(a_faire, a_blanc, rapport, DOSSIER_BACKUP)
	return rapport


## Écrit les fichiers préparés, après les avoir sauvegardés — le geste commun aux deux passes.
static func _appliquer(a_faire: Array[Dictionary], a_blanc: bool, rapport: Dictionary,
		dossier: String) -> void:
	if not a_blanc and not a_faire.is_empty():
		DirAccess.make_dir_recursive_absolute(dossier)
	for change in a_faire:
		if not a_blanc:
			var plat := str(change["chemin"]).trim_prefix("res://").replace("/", "__")
			var sauvegarde := FileAccess.open(dossier + plat, FileAccess.WRITE)
			if sauvegarde != null:
				sauvegarde.store_string(str(change["avant"]))
				sauvegarde.close()
			var ecriture := FileAccess.open(str(change["chemin"]), FileAccess.WRITE)
			if ecriture == null:
				(rapport["obstacles"] as Array).append("ÉCRITURE IMPOSSIBLE : %s" % change["chemin"])
				continue
			ecriture.store_string(str(change["apres"]))
			ecriture.close()
		(rapport["fichiers_modifies"] as Array).append(change["chemin"])


## Un fichier de données devient sa nouvelle version. Rend le texte INCHANGÉ s'il n'y a rien à faire —
## c'est ce qui permet de comparer, et donc de n'écrire que ce qui bouge.
static func _transformer(chemin: String, texte: String, rapport: Dictionary) -> String:
	var lignes := Array(texte.split("\n"))
	var blocs := _les_blocs(lignes)
	var recus: Dictionary = {}                 # numéro de bloc -> états reçus de sa capacité
	var normalises: Array[Dictionary] = []     # blocs dont la liste d'états doit être écrite
	var a_vider: Array[Dictionary] = []        # blocs dont le singulier doit disparaître
	var ajouts: Array[Dictionary] = []         # effets neufs à poser

	# 1. LES EFFETS : leur ancien singulier passe dans la liste.
	for bloc in blocs:
		if str(bloc["genre"]) != CHEMIN_EFFET:
			continue
		var seul := _etats_du_singulier(bloc, lignes)
		if seul.is_empty():
			continue
		var liste := _etats_de_la_liste(bloc, lignes)
		if not liste.is_empty() and not _memes(seul, liste):
			(rapport["desaccords"] as Array).append(
				"%s : l'effet écrit « %s » et sa liste porte « %s » — la liste gagne, rien n'a été touché"
				% [chemin, ", ".join(seul), ", ".join(liste)])
			continue
		normalises.append(bloc)
		a_vider.append(bloc)

	# 2. LES CAPACITÉS : leur état descend dans un effet.
	# ⚠️ Les identifiants de sous-ressource du fichier, PLUS ceux que cette passe fabrique : deux effets
	# neufs d'un même fichier ne peuvent pas porter le même nom (sinon le fichier ne se charge plus).
	var identifiants_utilises: Dictionary = {}
	for ligne in lignes:
		var deja_pris := _valeur(str(ligne), " id=\"")
		if not deja_pris.is_empty():
			identifiants_utilises[deja_pris] = true
	for bloc in blocs:
		if str(bloc["genre"]) != CHEMIN_FICHE:
			continue
		var poses := _etats_du_singulier(bloc, lignes)
		if poses.is_empty():
			continue
		if _a_un_groupe_d100(bloc, lignes):
			rapport["capacites_au_classeur"] = int(rapport["capacites_au_classeur"]) + 1
			continue
		var juge := _l_effet_juge(bloc, blocs, lignes)
		if not juge.is_empty():
			# ⚠️ LE JUGE DE LA LISTE DE BASE, SUR UNE CAPACITÉ QUI PEUT RATER : l'état partirait sur un
			# coup manqué, ce qui n'est pas la règle d'aujourd'hui. On ne touche pas, et on le dit.
			if _peut_rater(bloc, lignes) and not _dans_la_liste(bloc, "effets_hit", juge, lignes):
				(rapport["a_voir"] as Array).append(
					"%s : « %s » — le juge de l'état est dans `effets` et la capacité attaque" % [
						chemin, str(_nom_du_bloc(bloc, lignes))])
				continue
			var numero := int(juge["numero"])
			var deja: PackedStringArray = recus.get(numero, PackedStringArray())
			for pose in poses:
				if not deja.has(pose):
					deja.append(pose)
			recus[numero] = deja
			if not _contient_numero(normalises, numero):
				normalises.append(juge)
				a_vider.append(juge)
		else:
			var ajout := _preparer_un_effet_d_etat(chemin, bloc, lignes, poses, rapport, identifiants_utilises)
			if ajout.is_empty():
				continue
			ajouts.append(ajout)
		a_vider.append(bloc)
		rapport["capacites_migrees"] = int(rapport["capacites_migrees"]) + 1

	# 3. ⚠️⚠️ ON APPLIQUE DE LA FIN VERS LE DÉBUT : les index sont ceux du texte d'origine, donc une
	#    modification ne décale jamais celles qui restent à faire. Deux travaux ne se chevauchent pas.
	var travaux: Array[Dictionary] = []
	for bloc in normalises:
		var poses := _etats_du_singulier(bloc, lignes)
		var recu: PackedStringArray = recus.get(int(bloc["numero"]), PackedStringArray())
		for pose in recu:
			if not poses.has(pose):
				poses.append(pose)
		travaux.append(_un_travail(bloc, lignes, poses, true))
		rapport["effets_normalises"] = int(rapport["effets_normalises"]) + 1
	for bloc in a_vider:
		# ⚠️ Une capacité qui reçoit un effet NEUF est déjà réécrite par le travail de cet effet (il retire
		# son singulier au passage) : un second travail sur le même bloc le recopierait deux fois.
		if _contient_debut(travaux, int(bloc["debut"])) or _parmi_les_ajouts(ajouts, int(bloc["debut"])):
			continue
		travaux.append(_un_travail(bloc, lignes, PackedStringArray(), true))
	for ajout in ajouts:
		var fiche := _un_travail(ajout["capacite"], lignes, PackedStringArray(), true,
			str(ajout["liste"]), str(ajout["reference"]), str(ajout["id_effet"]))
		# ⚠️⚠️ QUAND LA CAPACITÉ EST LA RESSOURCE PRINCIPALE DU FICHIER, le bloc neuf se pose JUSTE DEVANT
		# elle : l'insertion et la réécriture tombent alors sur la même ligne, et deux travaux qui se
		# chevauchent recopieraient la fiche. On les FUSIONNE en un seul.
		if int(ajout["ou"]) == int(fiche["debut"]):
			travaux.append({"debut": int(fiche["debut"]), "fin": int(fiche["fin"]),
				"remplacement": Array(ajout["bloc"]) + Array(fiche["remplacement"])})
		else:
			travaux.append({"debut": int(ajout["ou"]), "fin": int(ajout["ou"]) - 1,
				"remplacement": ajout["bloc"]})
			travaux.append(fiche)
	travaux.sort_custom(_du_plus_grand_au_plus_petit)
	# ⚠️⚠️ GARDE : deux travaux qui se chevauchent abîmeraient le fichier. Si cela arrive, on ne touche à
	# RIEN et on le dit — mieux vaut une passe qui n'a rien fait qu'un `.tres` recopié à moitié.
	for i in range(1, travaux.size()):
		# ⚠️ Les travaux sont triés du plus GRAND au plus PETIT : celui-ci (i) est donc AVANT le précédent
		# (i-1) dans le fichier. Ils se chevauchent si la FIN du premier atteint le DÉBUT du second — une
		# insertion (fin = début - 1) tombe ainsi juste après un bloc sans le toucher.
		if int(travaux[i]["fin"]) >= int(travaux[i - 1]["debut"]):
			(rapport["obstacles"] as Array).append(
				"TRAVAUX QUI SE CHEVAUCHENT (l.%d et l.%d), fichier laissé intact : %s" % [
					int(travaux[i - 1]["debut"]) + 1, int(travaux[i]["debut"]) + 1, chemin])
			return texte
	for travail in travaux:
		var debut := int(travail["debut"])
		var fin := int(travail["fin"])
		lignes = Array(lignes.slice(0, debut)) + Array(travail["remplacement"]) \
				+ Array(lignes.slice(fin + 1))
	return "\n".join(PackedStringArray(lignes))


## Un travail = remplacer les lignes [debut..fin] d'un bloc ; `fin = debut - 1` est une INSERTION pure.
static func _un_travail(bloc: Dictionary, lignes: Array, poses: PackedStringArray,
		retirer_le_singulier: bool, liste: String = "", reference: String = "",
		id_effet: String = "") -> Dictionary:
	return {
		"debut": int(bloc["debut"]), "fin": int(bloc["fin"]),
		"remplacement": _bloc_reecrit(bloc, lignes, poses, retirer_le_singulier, liste, reference, id_effet),
	}


## Les lignes d'un bloc, réécrites : sa liste d'états écrite ou complétée, son singulier retiré, et —
## pour la capacité qui reçoit un effet neuf — la référence ajoutée à sa liste d'effets.
static func _bloc_reecrit(bloc: Dictionary, lignes: Array, poses: PackedStringArray,
		retirer_le_singulier: bool, liste: String = "", reference: String = "",
		id_effet: String = "") -> Array:
	var dedans: Array = lignes.slice(int(bloc["debut"]), int(bloc["fin"]) + 1)
	var champs: Dictionary = bloc["champs"]
	var resultat: Array = []
	var ecrit := false
	for i in range(dedans.size()):
		var ligne := str(dedans[i])
		var index := int(bloc["debut"]) + i
		if retirer_le_singulier and champs.has("statut_inflige") and index == int(champs["statut_inflige"]):
			continue
		if not liste.is_empty() and champs.has(liste) and index == int(champs[liste]):
			resultat.append(_ligne_de_liste(ligne, reference))
			continue
		if ligne.begins_with("statuts_infliges"):
			if not poses.is_empty():
				resultat.append("statuts_infliges = PackedStringArray(%s)" % _arguments(poses))
				ecrit = true
			continue
		resultat.append(ligne)
	if not poses.is_empty() and not ecrit:
		# La liste se pose là où le singulier vivait : l'ordre du fichier ne bouge pas d'un cran. À défaut,
		# en fin de bloc — mais AVANT les lignes vides qui le séparent du suivant.
		var ou := resultat.size()
		if champs.has("statut_inflige"):
			ou = int(champs["statut_inflige"]) - int(bloc["debut"])
		else:
			while ou > 0 and str(resultat[ou - 1]).strip_edges().is_empty():
				ou -= 1
		resultat.insert(ou, "statuts_infliges = PackedStringArray(%s)" % _arguments(poses))
	if not liste.is_empty() and not champs.has(liste):
		# La capacité n'avait pas cette liste : elle naît en fin de fiche (c'est signalé au rapport).
		while resultat.size() > 0 and str(resultat[resultat.size() - 1]).strip_edges().is_empty():
			resultat.remove_at(resultat.size() - 1)
		resultat.append("%s = Array[ExtResource(\"%s\")]([%s])" % [liste, id_effet, reference])
	return resultat


## Une ligne `effets = Array[...]([...])` qui reçoit un effet de plus.
static func _ligne_de_liste(ligne: String, reference: String) -> String:
	var ouvre := ligne.find("([")
	var ferme := ligne.rfind("])")
	if ouvre < 0 or ferme < 0 or ferme < ouvre:
		return ligne
	var dedans := ligne.substr(ouvre + 2, ferme - ouvre - 2).strip_edges()
	if dedans.is_empty():
		return ligne.substr(0, ouvre + 2) + reference + ligne.substr(ferme)
	return ligne.substr(0, ouvre + 2) + dedans + ", " + reference + ligne.substr(ferme)


## Un effet `STATUT` neuf pour une capacité : son bloc, la liste qui doit le recevoir, et où le poser.
static func _preparer_un_effet_d_etat(chemin: String, capacite: Dictionary, lignes: Array,
		poses: PackedStringArray, rapport: Dictionary, identifiants_utilises: Dictionary) -> Dictionary:
	var champs: Dictionary = capacite["champs"]
	var liste := "effets_hit"
	if _est_une_aptitude(capacite, lignes):
		liste = "effets"
	var id_effet := _id_du_script(lignes, CHEMIN_EFFET)
	if id_effet.is_empty():
		(rapport["obstacles"] as Array).append(
			"AUCUN SCRIPT D'EFFET DANS LE FICHIER, effet neuf impossible : %s" % chemin)
		return {}
	var identifiant := "Resource_etat_1"
	var n := 1
	while identifiants_utilises.has(identifiant):
		n += 1
		identifiant = "Resource_etat_%d" % n
	identifiants_utilises[identifiant] = true
	var bloc := [
		"[sub_resource type=\"Resource\" id=\"%s\"]" % identifiant,
		"script = ExtResource(\"%s\")" % id_effet,
		"type = %d" % int(GameConstants.Effect.STATUT),
		"formule = \"0\"",
		"statuts_infliges = PackedStringArray(%s)" % _arguments(poses),
		"",
	]
	# Le bloc se pose à la fin des sous-ressources, juste avant la ressource principale.
	var ou := lignes.size()
	for i in range(lignes.size()):
		if str(lignes[i]).begins_with("[resource]"):
			ou = i
			break
	if not champs.has(liste):
		(rapport["notes"] as Array).append(
			"liste « %s » créée pour « %s » : %s" % [liste, _nom_du_bloc(capacite, lignes), chemin])
	rapport["nouveaux_effets"] = int(rapport["nouveaux_effets"]) + 1
	return {
		"ou": ou, "bloc": bloc, "capacite": capacite, "liste": liste, "id_effet": id_effet,
		"reference": "SubResource(\"%s\")" % identifiant,
	}


## ==============================================================================
## LECTURE DU FICHIER
## ==============================================================================

## Chaque bloc du `.tres` (une sous-ressource, la ressource principale), avec son genre reconnu par le
## script qu'il déclare — `script = ExtResource(...)`, `metadata/_custom_type_script` (le format récent
## des fichiers écrits par l'éditeur), ou l'en-tête `[gd_resource]` du fichier.
static func _les_blocs(lignes: Array) -> Array[Dictionary]:
	var scripts: Dictionary = {}
	var par_uid: Dictionary = {}
	var classe_du_fichier := ""
	for ligne in lignes:
		var l := str(ligne)
		if l.begins_with("[gd_resource"):
			classe_du_fichier = _genre_de(_valeur(l, " script_class=\""))
		elif l.begins_with("[ext_resource") and l.contains("Script"):
			var id := _valeur(l, " id=\"")
			var chemin := _valeur(l, " path=\"")
			scripts[id] = chemin
			var uid := _valeur(l, " uid=\"")
			if not uid.is_empty():
				par_uid[uid] = chemin
	var blocs: Array[Dictionary] = []
	var courant: Dictionary = {}
	for i in range(lignes.size() + 1):
		var ligne := str(lignes[i]) if i < lignes.size() else "["
		if ligne.begins_with("["):
			if not courant.is_empty():
				courant["fin"] = i - 1
				if str(courant["genre"]).is_empty() and bool(courant["est_le_fichier"]):
					courant["genre"] = classe_du_fichier
				blocs.append(courant)
				courant = {}
			if ligne.begins_with("[resource]") or ligne.begins_with("[sub_resource"):
				if not ligne.contains("type=\"Image\"") and not ligne.contains("type=\"Gradient\"") \
						and not ligne.contains("type=\"FontFile\"") and not ligne.contains("type=\"Texture2D\""):
					courant = {
						"numero": blocs.size(), "debut": i, "fin": i, "id": _valeur(ligne, " id=\""),
						"genre": _genre_de(ligne), "champs": {},
						"est_le_fichier": ligne.begins_with("[resource]"),
					}
			continue
		if courant.is_empty():
			continue
		if ligne.begins_with("script = ExtResource("):
			courant["genre"] = _genre_de(str(scripts.get(_valeur(ligne, "\""), "")))
			continue
		if ligne.begins_with("metadata/_custom_type_script"):
			courant["genre"] = _genre_de(str(par_uid.get(_valeur(ligne, "\""), "")))
			continue
		if ligne.contains("="):
			(courant["champs"] as Dictionary)[ligne.split("=", true, 1)[0].strip_edges()] = i
	return blocs


static func _genre_de(marqueur: String) -> String:
	if marqueur.contains("fiche_capacite.gd") or marqueur == "FicheCapacite":
		return CHEMIN_FICHE
	if marqueur.contains("effet_capacite.gd") or marqueur == "EffetCapacite":
		return CHEMIN_EFFET
	return ""


## Les états écrits par l'ANCIEN champ singulier, nettoyés. Vide si le champ est absent, vide, ou si sa
## valeur n'est pas une chaîne — Godot jette en silence une valeur du mauvais type, on ne l'invente pas.
static func _etats_du_singulier(bloc: Dictionary, lignes: Array) -> PackedStringArray:
	var poses := PackedStringArray()
	var champs: Dictionary = bloc["champs"]
	if not champs.has("statut_inflige"):
		return poses
	var ou := int(champs["statut_inflige"])
	if ou < 0 or ou >= lignes.size():
		return poses
	var morceaux := str(lignes[ou]).split("=", true, 1)
	if morceaux.size() < 2:
		return poses
	var valeur := str(morceaux[1]).strip_edges()
	if valeur.begins_with("\"") and valeur.ends_with("\"") and valeur.length() >= 2:
		valeur = valeur.substr(1, valeur.length() - 2)
	for morceau in valeur.split(","):
		var propre := morceau.strip_edges()
		if not propre.is_empty() and not poses.has(propre):
			poses.append(propre)
	return poses


static func _etats_de_la_liste(bloc: Dictionary, lignes: Array) -> PackedStringArray:
	var poses := PackedStringArray()
	for ligne in lignes.slice(int(bloc["debut"]), int(bloc["fin"]) + 1):
		var l := str(ligne)
		if not l.begins_with("statuts_infliges"):
			continue
		var dedans := l.get_slice("PackedStringArray(", 1).trim_suffix(")")
		for morceau in dedans.split(","):
			var propre := morceau.strip_edges().trim_prefix("\"").trim_suffix("\"")
			if not propre.is_empty() and not poses.has(propre):
				poses.append(propre)
	return poses


static func _effets_de_la_liste(capacite: Dictionary, nom: String, blocs: Array,
		lignes: Array) -> Array[Dictionary]:
	var trouves: Array[Dictionary] = []
	var champs: Dictionary = capacite["champs"]
	if not champs.has(nom):
		return trouves
	for morceau in str(lignes[int(champs[nom])]).split(","):
		if not morceau.contains("SubResource("):
			continue
		# ⚠️ L'IDENTIFIANT SE LIT JUSQU'AU GUILLEMET SUIVANT, jamais par un `trim_suffix` : le DERNIER
		# élément d'une liste finit par `")])` et se serait appelé « Resource_x")]) ».
		var identifiant := morceau.get_slice("SubResource(\"", 1).get_slice("\"", 0)
		for bloc in blocs:
			if str(bloc["id"]) == identifiant and str(bloc["genre"]) == CHEMIN_EFFET:
				trouves.append(bloc)
	return trouves


## Le premier effet à SAUVEGARDE de la capacité — celui que `get_effet_de_l_etat` désigne : il porte le
## verdict qui refuse l'état. Rend son bloc, ou un dictionnaire vide s'il n'y en a aucun.
static func _l_effet_juge(capacite: Dictionary, blocs: Array, lignes: Array) -> Dictionary:
	var aucune := int(GameConstants.TypeSauvegarde.AUCUNE)
	for nom in ["effets", "effets_hit"]:
		for bloc in _effets_de_la_liste(capacite, nom, blocs, lignes):
			var champs: Dictionary = bloc["champs"]
			if not champs.has("sauvegarde"):
				continue
			var valeur := str(lignes[int(champs["sauvegarde"])]).split("=", true, 1)[1].strip_edges()
			if valeur.to_int() != aucune:
				return bloc
	return {}


static func _dans_la_liste(capacite: Dictionary, nom: String, bloc: Dictionary, lignes: Array) -> bool:
	var champs: Dictionary = capacite["champs"]
	if not champs.has(nom):
		return false
	return str(lignes[int(champs[nom])]).contains("SubResource(\"%s\")" % bloc["id"])


## La capacité peut-elle RATER son coup ? Un `basic_attack` la fait passer par le classeur de touche —
## c'est LUI qui décide si `effets_hit` part ou non (voir `FicheCapacite.get_effets_pour`).
static func _peut_rater(capacite: Dictionary, lignes: Array) -> bool:
	var champs: Dictionary = capacite["champs"]
	if champs.has("basic_attack"):
		return str(lignes[int(champs["basic_attack"])]).contains("true")
	return false


## La capacité appartient-elle au CLASSEUR d100 ? Son groupe `parametres_d100` en décide — et il reste
## chez lui tant que l'auteur n'a pas traité ce chantier-là.
static func _a_un_groupe_d100(capacite: Dictionary, lignes: Array) -> bool:
	var champs: Dictionary = capacite["champs"]
	if not champs.has("parametres_d100"):
		return false
	return not str(lignes[int(champs["parametres_d100"])]).contains("null")


static func _est_une_aptitude(capacite: Dictionary, lignes: Array) -> bool:
	var champs: Dictionary = capacite["champs"]
	if not champs.has("categorie"):
		return false
	var valeur := str(lignes[int(champs["categorie"])]).split("=", true, 1)[1].strip_edges()
	var scripte: GDScript = load(CHEMIN_FICHE)
	return scripte != null and valeur.trim_prefix("\"").trim_suffix("\"") == str(scripte.CATEGORIE_APTITUDE)


static func _nom_du_bloc(bloc: Dictionary, lignes: Array) -> String:
	var champs: Dictionary = bloc["champs"]
	if not champs.has("nom"):
		return "sans nom"
	return str(lignes[int(champs["nom"])]).split("=", true, 1)[1].strip_edges().trim_prefix("\"").trim_suffix("\"")


static func _id_du_script(lignes: Array, chemin: String) -> String:
	for ligne in lignes:
		var l := str(ligne)
		if l.begins_with("[ext_resource") and l.contains("Script") and l.contains(chemin):
			return _valeur(l, " id=\"")
	return ""


static func _id_existe(lignes: Array, identifiant: String) -> bool:
	for ligne in lignes:
		if str(ligne).contains("id=\"%s\"" % identifiant):
			return true
	return false


static func _contient_numero(blocs: Array[Dictionary], numero: int) -> bool:
	for bloc in blocs:
		if int(bloc["numero"]) == numero:
			return true
	return false


static func _parmi_les_ajouts(ajouts: Array[Dictionary], debut: int) -> bool:
	for ajout in ajouts:
		if int((ajout["capacite"] as Dictionary)["debut"]) == debut:
			return true
	return false


static func _contient_debut(travaux: Array[Dictionary], debut: int) -> bool:
	for travail in travaux:
		if int(travail["debut"]) == debut:
			return true
	return false


static func _du_plus_grand_au_plus_petit(a: Dictionary, b: Dictionary) -> bool:
	return int(a["debut"]) > int(b["debut"])


static func _memes(un: PackedStringArray, autre: PackedStringArray) -> bool:
	if un.size() != autre.size():
		return false
	for valeur in un:
		if not autre.has(valeur):
			return false
	return true


static func _arguments(valeurs: PackedStringArray) -> String:
	var morceaux := PackedStringArray()
	for valeur in valeurs:
		morceaux.append("\"%s\"" % valeur)
	return ", ".join(morceaux)


## ⚠️⚠️ LE MARQUEUR PORTE SON ESPACE : `id="` se trouve AUSSI dans `uid="`, et lire `uid="..."` à la place
## de l'identifiant a rendu invisibles tous les fichiers au format récent (5 janv. 2027).
static func _valeur(ligne: String, marqueur: String) -> String:
	if not ligne.contains(marqueur):
		return ""
	return ligne.get_slice(marqueur, 1).get_slice("\"", 0)


## ⭐⭐⭐⭐⭐ LA PASSE DU CLASSEUR (d100) : L'ÉTAT QU'UNE CAPACITÉ d100 PORTE ENCORE SUR SA FICHE DESCEND
## DANS SON GROUPE — `FicheCapacite.statut_inflige` → `ParametresD100.statut_principal`.
##
## Demande de l'auteur (5 janv. 2027) : « tu peux faire la passe sur le d100, il n'y aura pas beaucoup à
## migrer vers ParametresD100 vu que la majorité y est déjà en théorie. » MESURÉ : sur 180 capacités du
## classeur, 22 portent encore le champ — 18 ont DÉJÀ le même état dans leur groupe (le champ y est de la
## donnée morte : `ActionsDeCombat._statut_pose_par` lit le groupe AVANT lui), et 4 ne l'ont que là
## (Bad smell, Needle, Paralysis attack, Poison attack — leur groupe est vide, donc aucune collision).
##
## ⚠️⚠️ POURQUOI ON ÉCRIT `statut_principal` PLUTÔT QUE DE VIDER SIMPLEMENT : ces quatre-là ont bien un
## effet secondaire du classeur qui pose le même état (`type_effet_secondaire`), MAIS il ne part que si
## SON jet réussit (`secondaire_reussi`), alors que le champ de la fiche tombe au simple TOUCHER. Recopier
## l'état dans `statut_principal` garde donc exactement la même porte qu'avant — c'est `_statut_pose_par`
## qui le rend, comme il le faisait du champ.
##
## ⚠️ CE QU'ELLE NE FAIT PAS, ET QUI EST À L'AUTEUR : les autres doublons du classeur — la LEVÉE
## (`statuts_soignes` / `soigne_tous_les_statuts` sur la fiche, `statut_leve` dans le groupe : « Anti » et
## « Antidote » disent la même chose des deux côtés, « CurePara » dit paralysis d'un côté et disease de
## l'autre) et la CIBLE DES MORTS (`cible_les_morts` sur la fiche, `affecte_les_morts` dans le groupe, les
## MÊMES six pouvoirs des deux côtés). Ils sont SIGNALÉS, jamais touchés.
static func executer_le_d100(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"deja_dans_le_groupe": 0,
		"ecrits_dans_le_groupe": 0,
		"a_voir": [],
		"obstacles": [],
	}
	var a_faire: Array[Dictionary] = []
	for chemin in _tous_les_tres():
		var texte := FileAccess.get_file_as_string(chemin)
		if not texte.contains("statut_inflige"):
			continue
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		var nouveau := _transformer_le_d100(chemin, texte, rapport)
		if nouveau != texte:
			a_faire.append({"chemin": chemin, "avant": texte, "apres": nouveau})
	_appliquer(a_faire, a_blanc, rapport, DOSSIER_BACKUP_D100)
	return rapport


static func _transformer_le_d100(chemin: String, texte: String, rapport: Dictionary) -> String:
	var lignes := Array(texte.split("\n"))
	var blocs := _les_blocs(lignes)
	var travaux: Array[Dictionary] = []
	for bloc in blocs:
		if str(bloc["genre"]) != CHEMIN_FICHE:
			continue
		var poses := _etats_du_singulier(bloc, lignes)
		if poses.is_empty():
			continue
		var nom := _nom_du_bloc(bloc, lignes)
		if poses.size() > 1:
			(rapport["obstacles"] as Array).append(
				"%s : « %s » annonce plusieurs états sur sa fiche (%s), à la main"
					% [chemin, nom, ", ".join(poses)])
			continue
		var groupe := _le_groupe_d100(bloc, blocs, lignes)
		if groupe.is_empty():
			(rapport["obstacles"] as Array).append(
				"%s : « %s » n'a pas de groupe d100 lisible dans ce fichier" % [chemin, nom])
			continue
		var valeur := _effet_du_classeur_pour(poses[0])
		if valeur < 0:
			(rapport["obstacles"] as Array).append(
				"%s : « %s » pose « %s », que le vocabulaire du classeur ne nomme pas"
					% [chemin, nom, poses[0]])
			continue
		var actuel := _valeur_numerique(groupe, "statut_principal", lignes)
		if actuel != 0 and actuel != valeur:
			# ⚠️ Le groupe dit DÉJÀ autre chose : on ne tranche pas à sa place.
			(rapport["a_voir"] as Array).append(
				"%s : « %s » — le groupe porte %d («%s») et la fiche « %s »" % [
					chemin, nom, actuel, Statuts.id_de_l_effet_du_classeur(actuel), poses[0]])
			continue
		if actuel == valeur:
			rapport["deja_dans_le_groupe"] = int(rapport["deja_dans_le_groupe"]) + 1
		else:
			rapport["ecrits_dans_le_groupe"] = int(rapport["ecrits_dans_le_groupe"]) + 1
		travaux.append({"debut": int(groupe["debut"]), "fin": int(groupe["fin"]),
			"remplacement": _le_groupe_reecrit(groupe, lignes, valeur)})
		travaux.append({"debut": int(bloc["debut"]), "fin": int(bloc["fin"]),
			"remplacement": _bloc_reecrit(bloc, lignes, PackedStringArray(), true)})
	travaux.sort_custom(_du_plus_grand_au_plus_petit)
	for i in range(1, travaux.size()):
		if int(travaux[i]["fin"]) >= int(travaux[i - 1]["debut"]):
			(rapport["obstacles"] as Array).append(
				"TRAVAUX QUI SE CHEVAUCHENT (l.%d et l.%d), fichier laissé intact : %s" % [
					int(travaux[i - 1]["debut"]) + 1, int(travaux[i]["debut"]) + 1, chemin])
			return texte
	for travail in travaux:
		var debut := int(travail["debut"])
		var fin := int(travail["fin"])
		lignes = Array(lignes.slice(0, debut)) + Array(travail["remplacement"]) \
				+ Array(lignes.slice(fin + 1))
	return "\n".join(PackedStringArray(lignes))


## Le bloc `ParametresD100` que la fiche référence — celui du fichier, jamais un autre.
static func _le_groupe_d100(capacite: Dictionary, blocs: Array, lignes: Array) -> Dictionary:
	var champs: Dictionary = capacite["champs"]
	if not champs.has("parametres_d100"):
		return {}
	var ligne := str(lignes[int(champs["parametres_d100"])])
	if not ligne.contains("SubResource("):
		return {}
	var identifiant := ligne.get_slice("SubResource(\"", 1).get_slice("\"", 0)
	for bloc in blocs:
		if str(bloc["id"]) == identifiant:
			return bloc
	return {}


## Le bloc du groupe, réécrit : sa ligne `statut_principal` prend sa valeur, ou naît en fin de bloc.
static func _le_groupe_reecrit(bloc: Dictionary, lignes: Array, valeur: int) -> Array:
	var dedans: Array = lignes.slice(int(bloc["debut"]), int(bloc["fin"]) + 1)
	var champs: Dictionary = bloc["champs"]
	var resultat: Array = []
	var ecrit := false
	for i in range(dedans.size()):
		var index := int(bloc["debut"]) + i
		if champs.has("statut_principal") and index == int(champs["statut_principal"]):
			resultat.append("statut_principal = %d" % valeur)
			ecrit = true
			continue
		resultat.append(str(dedans[i]))
	if not ecrit:
		while not resultat.is_empty() and str(resultat[resultat.size() - 1]).strip_edges().is_empty():
			resultat.remove_at(resultat.size() - 1)
		resultat.append("statut_principal = %d" % valeur)
	return resultat


## Le membre du vocabulaire du classeur qui nomme cet état — trouvé en le DEMANDANT au catalogue, jamais
## en recopiant la liste des membres : `Statuts.id_de_l_effet_du_classeur` est la porte inverse.
static func _effet_du_classeur_pour(identifiant: String) -> int:
	for candidat in range(0, 32):
		if Statuts.id_de_l_effet_du_classeur(candidat) == identifiant:
			return candidat
	return -1


static func _valeur_numerique(bloc: Dictionary, nom: String, lignes: Array) -> int:
	var champs: Dictionary = bloc["champs"]
	if not champs.has(nom):
		return 0
	return str(lignes[int(champs[nom])]).split("=", true, 1)[1].strip_edges().to_int()


static func _tous_les_tres() -> Array[String]:
	var a_parcourir: Array[String] = ["res://"]
	var fichiers: Array[String] = []
	while not a_parcourir.is_empty():
		var dossier: String = a_parcourir.pop_back()
		var d := DirAccess.open(dossier)
		if d == null:
			continue
		for sous in d.get_directories():
			if sous.begins_with(".") or sous == "addons":
				continue
			a_parcourir.append(dossier.path_join(sous))
		for f in d.get_files():
			if f.ends_with(".tres"):
				fichiers.append(dossier.path_join(f))
	return fichiers
