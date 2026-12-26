class_name ChampsDEtatVersLesEffets
extends RefCounted

## ⭐⭐⭐⭐⭐ LES CINQ CHAMPS D'ÉTAT D'UNE CAPACITÉ SONT PURGÉS — L'OUTIL DE LA PASSE, À BLANC PAR DÉFAUT.
##
## Demande de l'auteur (5 janv. 2027) : « Toutes ces variables peuvent en théorie s'exprimer dans un
## EffetCapacite aucune raison de l'avoir à la racine (la Capacité se décrit: nom, couts, utilisation,
## ciblage, categorie triangle, etc..) les EffetCapacite eux représentent ce que fait une capacité. »
##
## ⚠️⚠️ IL FAIT TROIS CHOSES, ET RIEN D'AUTRE :
##
##   1. LA LEVÉE DESCEND SUR SON EFFET (`statuts_soignes`, `statut_soigne`, `soigne_tous_les_statuts`) :
##      un `CURE_STATUT` NEUF — ou l'effet `DISPEL` que l'import du classeur avait déjà posé pour elle,
##      converti — reçoit les états dans `statuts_leves`. ⭐ L'EFFET NEUF VA DANS `effets` (la liste de
##      base), JAMAIS dans `effets_hit` : un remède ne dépend pas d'un coup qui porte, et c'est cette
##      liste-là que `FicheCapacite.get_effets_pour` fait partir d'office. ⚠️ La CONVERSION corrige au
##      passage un défaut de données : un `DISPEL` sans catégorie est UNIVERSEL, donc l'Antidote qui
##      nomme le poison levait TOUT en combat alors que le camp, lisant la fiche, ne levait que le
##      poison. Un `CURE_STATUT` ne prend que ce qu'il nomme, et les deux écrans disent enfin pareil.
##
##   2. LES IMMUNITÉS D'UN MONSTRE REMONTENT SUR SA FICHE : les 210 pseudo-capacités « Immunités » de
##      l'import de 5e confient leurs états à `FicheEntite.statuts_immunises`, où le moteur les lit
##      depuis toujours. ⚠️ LE NOM ET LA DESCRIPTION DE LA CAPACITÉ RESTENT : c'est ce que la fiche du
##      monstre MONTRE (aucun écran n'affiche le champ), et les retirer ferait disparaître du jeu une
##      information que le joueur lit. Seul le champ MÉCANIQUE s'en va, et il ne reste qu'un endroit
##      qui décide : `get_immunites()`.
##
##   3. LES LIGNES MORTES DISPARAISSENT de TOUTES les capacités — les 210 listes pleines comme les
##      4575 listes vides et les 293 `statuts_soignes` vides : les cinq propriétés n'existent plus sur
##      `FicheCapacite` (elles vivent dans l'effet), et Godot les signale une par une au chargement.
##
## ⚠️⚠️ CE QU'IL NE TOUCHE PAS, ET QUI Y VIT LÉGITIMEMENT : `niveau_effet` sur un EFFET (des effets du
## projet s'en servent), `statuts_immunises` sur une CRÉATURE ou sur une RACE, `niveau_effet` sur un
## PIÈGE (`piege.gd` a le sien), et tout bloc qui n'est pas une capacité. Le genre d'un bloc se lit sur
## le SCRIPT QU'IL DÉCLARE, jamais sur ce qu'il contient.
##
## ⚠️ RÉÉCRITURE TEXTUELLE, jamais `ResourceSaver` (règle du projet : une réécriture par l'outil
## réordonnerait les fichiers et changerait les UID). Sauvegarde de chaque fichier touché sous
## `user://test_tmp/avant_purge_des_champs/`.

const DOSSIER_BACKUP := "user://test_tmp/avant_purge_des_champs/"
const CAPACITE := "fiche_capacite.gd"
const EFFET := "effet_capacite.gd"
const ENTITE := "fiche_entite.gd"
## Les cinq champs que la fiche d'une capacité ne porte plus. ⚠️ Les valeurs sont RECOPIÉES avant que
## leur ligne ne soit retirée — c'est tout l'objet des deux premiers travaux.
const CHAMPS_MORTS := ["statuts_soignes", "statut_soigne", "soigne_tous_les_statuts",
		"statuts_immunises", "niveau_effet"]


## La passe entière sur tous les `.tres` du projet. Rend le rapport — les mêmes clés à blanc et pour de vrai.
static func executer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"levees_migrees": 0,
		"effets_neufs": 0,
		"effets_converti": 0,
		"immunites_remontees": 0,
		"lignes_mortes": 0,
		"obstacles": [],
	}
	var a_faire: Array[Dictionary] = []
	for chemin in _tous_les_tres():
		var texte := FileAccess.get_file_as_string(chemin)
		if not _porte_un_de_nos_champs(texte):
			continue
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		var nouveau := _transformer(chemin, texte, rapport)
		if nouveau != texte:
			a_faire.append({"chemin": chemin, "avant": texte, "apres": nouveau})
	_appliquer(a_faire, a_blanc, rapport)
	return rapport


static func _porte_un_de_nos_champs(texte: String) -> bool:
	for nom in CHAMPS_MORTS:
		if texte.contains(nom):
			return true
	return false


## Écrit les fichiers préparés, après les avoir sauvegardés.
static func _appliquer(a_faire: Array[Dictionary], a_blanc: bool, rapport: Dictionary) -> void:
	if not a_blanc and not a_faire.is_empty():
		DirAccess.make_dir_recursive_absolute(DOSSIER_BACKUP)
	for change in a_faire:
		if not a_blanc:
			var plat := str(change["chemin"]).trim_prefix("res://").replace("/", "__")
			var sauvegarde := FileAccess.open(DOSSIER_BACKUP + plat, FileAccess.WRITE)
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
	var travaux: Array[Dictionary] = []
	var neufs: Array = []                     # les blocs d'effet à poser, en UN SEUL ajout par fichier
	var ou_les_neufs := -1
	var identifiants: Dictionary = {}
	for ligne in lignes:
		var pris := _valeur(str(ligne), " id=\"")
		if not pris.is_empty():
			identifiants[pris] = true

	# ---- 1. CE QUE LA CRÉATURE REPREND DE SES CAPACITÉS (les immunités des monstres du bestiaire) ----
	var creature: Dictionary = {}
	for bloc in blocs:
		if str(bloc["genre"]) == ENTITE:
			creature = bloc
	var immunites := _la_liste(creature, lignes, "statuts_immunises") if not creature.is_empty() \
			else PackedStringArray()
	var a_remonter := false
	for bloc in blocs:
		if str(bloc["genre"]) != CAPACITE:
			continue
		for id in _la_liste(bloc, lignes, "statuts_immunises"):
			if not immunites.has(id):
				immunites.append(id)
				a_remonter = true
	if a_remonter:
		if creature.is_empty():
			(rapport["obstacles"] as Array).append(
				"%s : des immunités de capacité, mais AUCUNE créature dans le fichier" % chemin)
		else:
			travaux.append({"debut": int(creature["debut"]), "fin": int(creature["fin"]),
				"remplacement": _bloc_reecrit(creature, lignes, [],
					{"statuts_immunises": "statuts_immunises = PackedStringArray(%s)" % _arguments(immunites)},
					[])})
			rapport["immunites_remontees"] = int(rapport["immunites_remontees"]) + immunites.size()

	# ---- 2. LA LEVÉE DESCEND SUR SON EFFET, ET LES CINQ LIGNES S'EN VONT ----
	for bloc in blocs:
		if str(bloc["genre"]) != CAPACITE:
			continue
		var champs: Dictionary = bloc["champs"]
		var retires: Array = []
		var remplaces: Dictionary = {}
		var ajouts: Array = []
		for nom in CHAMPS_MORTS:
			if champs.has(nom):
				retires.append(nom)
		var leves := _les_etats_leves(bloc, lignes)
		if not leves.is_empty():
			var converti := _l_effet_a_convertir(bloc, blocs, lignes)
			if not converti.is_empty():
				travaux.append({"debut": int(converti["debut"]), "fin": int(converti["fin"]),
					"remplacement": _bloc_reecrit(converti, lignes, [],
						{"type": "type = %d" % int(GameConstants.Effect.CURE_STATUT)},
						["statuts_leves = PackedStringArray(%s)" % _arguments(leves)])})
				rapport["effets_converti"] = int(rapport["effets_converti"]) + 1
				rapport["levees_migrees"] = int(rapport["levees_migrees"]) + 1
			else:
				var neuf := _preparer_un_effet_de_levee(chemin, bloc, lignes, leves, identifiants,
						rapport)
				if neuf.is_empty():
					# ⚠️⚠️ SANS EFFET, ON NE RETIRE PAS LA LIGNE : la levée serait perdue sans que rien
					# ne le dise dans le fichier. C'est signalé, et l'auteur décide.
					for nom in ["statuts_soignes", "statut_soigne", "soigne_tous_les_statuts"]:
						retires.erase(nom)
				else:
					if ou_les_neufs < 0:
						ou_les_neufs = int(neuf["ou"])
					neufs.append_array(Array(neuf["bloc"]))
					if neuf.has("ligne_effets"):
						remplaces["effets"] = str(neuf["ligne_effets"])
					else:
						ajouts.append(str(neuf["ajout_effets"]))
					rapport["effets_neufs"] = int(rapport["effets_neufs"]) + 1
					rapport["levees_migrees"] = int(rapport["levees_migrees"]) + 1
		rapport["lignes_mortes"] = int(rapport["lignes_mortes"]) + retires.size()
		if not retires.is_empty() or not remplaces.is_empty() or not ajouts.is_empty():
			travaux.append({"debut": int(bloc["debut"]), "fin": int(bloc["fin"]),
				"remplacement": _bloc_reecrit(bloc, lignes, retires, remplaces, ajouts)})

	# ---- 3. LES BLOCS NEUFS SE POSENT JUSTE AVANT LA RESSOURCE PRINCIPALE ----
	if not neufs.is_empty():
		var fusionne := false
		for travail in travaux:
			if int(travail["debut"]) == ou_les_neufs:
				# ⚠️⚠️ LA CAPACITÉ QUI REÇOIT L'EFFET EST SOUVENT LA RESSOURCE PRINCIPALE : l'insertion
				# tombe alors sur sa première ligne, et deux travaux qui se chevauchent recopieraient la
				# fiche. On les FUSIONNE : le bloc neuf d'abord, la fiche réécrite ensuite.
				travail["remplacement"] = Array(neufs) + Array(travail["remplacement"])
				fusionne = true
		if not fusionne:
			travaux.append({"debut": ou_les_neufs, "fin": ou_les_neufs - 1, "remplacement": neufs})

	# ---- 4. ⚠️⚠️ DE LA FIN VERS LE DÉBUT : les index sont ceux du texte d'origine, donc une
	# modification ne décale jamais celles qui restent à faire.
	travaux.sort_custom(_du_plus_grand_au_plus_petit)
	# ⚠️ GARDE : deux travaux qui se chevauchent abîmeraient le fichier. Si cela arrive, on ne touche à
	# RIEN et on le dit — mieux vaut une passe qui n'a rien fait qu'un `.tres` recopié à moitié.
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


## Les lignes d'un bloc, réécrites : les champs nommés dans `retires` disparaissent, ceux de `remplaces`
## prennent leur nouvelle ligne, et `ajouts` se pose en fin de bloc — avant les lignes vides qui le
## séparent du suivant.
static func _bloc_reecrit(bloc: Dictionary, lignes: Array, retires: Array,
		remplaces: Dictionary, ajouts: Array) -> Array:
	var resultat: Array = []
	for i in range(int(bloc["debut"]), int(bloc["fin"]) + 1):
		var ligne := str(lignes[i])
		var nom := ligne.split("=", true, 1)[0].strip_edges() if ligne.contains("=") else ""
		if retires.has(nom):
			continue
		if remplaces.has(nom):
			resultat.append(str(remplaces[nom]))
			continue
		resultat.append(ligne)
	if not ajouts.is_empty():
		var ou := resultat.size()
		while ou > 0 and str(resultat[ou - 1]).strip_edges().is_empty():
			ou -= 1
		for ajout in ajouts:
			resultat.insert(ou, str(ajout))
			ou += 1
	return resultat


## Les états que la FICHE d'une capacité lègue à son effet : sa liste, son singulier, puis la sentinelle
## du classeur quand le drapeau « soigne tout » est posé. ⚠️ L'ORDRE est celui du fichier, pour que la
## donnée ne se réordonne pas sous les yeux de l'auteur.
static func _les_etats_leves(bloc: Dictionary, lignes: Array) -> PackedStringArray:
	var leves := _la_liste(bloc, lignes, "statuts_soignes")
	for id in _la_chaine(bloc, lignes, "statut_soigne"):
		if not leves.has(id):
			leves.append(id)
	if _le_drapeau(bloc, lignes, "soigne_tous_les_statuts"):
		var fiche: GDScript = load("res://Engine/fiches/fiche_capacite.gd")
		var sentinelle := str(fiche.TOUS_LES_STATUTS) if fiche != null else "*"
		if not leves.has(sentinelle):
			leves.append(sentinelle)
	return leves


## L'effet `DISPEL` SANS CATÉGORIE de la capacité — celui que l'import du classeur posait pour sa levée.
## ⚠️ Un Dispel QUI ANNONCE des catégories n'est PAS touché : il est universel par nature (les 83 du
## catalogue), et il n'a rien à voir avec une levée nommée.
static func _l_effet_a_convertir(capacite: Dictionary, blocs: Array, lignes: Array) -> Dictionary:
	var champs: Dictionary = capacite["champs"]
	if not champs.has("effets"):
		return {}
	for morceau in str(lignes[int(champs["effets"])]).split(","):
		if not morceau.contains("SubResource("):
			continue
		# ⚠️ L'IDENTIFIANT SE LIT JUSQU'AU GUILLEMET SUIVANT : le DERNIER élément d'une liste finit par
		# `")])` et serait sinon baptisé « Resource_x")]) ».
		var identifiant := morceau.get_slice("SubResource(\"", 1).get_slice("\"", 0)
		for bloc in blocs:
			if str(bloc["id"]) != identifiant or str(bloc["genre"]) != EFFET:
				continue
			var siens: Dictionary = bloc["champs"]
			if not siens.has("type"):
				continue
			if _la_valeur_numerique(bloc, lignes, "type") != int(GameConstants.Effect.DISPEL):
				continue
			# ⚠️ Un `PackedStringArray` vide s'écrit « null » (éditeur) ou « PackedStringArray() » (script).
			if siens.has("categories_dispel"):
				var valeur := str(lignes[int(siens["categories_dispel"])]).split("=", true, 1)[1].strip_edges()
				if valeur != "null" and not valeur.begins_with("PackedStringArray()"):
					continue
			return bloc
	return {}


## L'effet `CURE_STATUT` neuf d'une capacité qui n'en avait aucun : son bloc, et la façon de le
## référencer — la liste `effets` existe (on y ajoute) ou naît (on l'écrit en fin de fiche).
static func _preparer_un_effet_de_levee(chemin: String, capacite: Dictionary, lignes: Array,
		leves: PackedStringArray, identifiants: Dictionary, rapport: Dictionary) -> Dictionary:
	var id_script := _id_du_script(lignes, EFFET)
	if id_script.is_empty():
		(rapport["obstacles"] as Array).append(
			"%s : aucun script d'effet dans le fichier, l'effet de levée n'a pas pu naître" % chemin)
		return {}
	var identifiant := "Resource_levee_1"
	var n := 1
	while identifiants.has(identifiant):
		n += 1
		identifiant = "Resource_levee_%d" % n
	identifiants[identifiant] = true
	# ⚠️ `cible_stat` N'EST PAS ÉCRIT : son défaut est `EffectTarget.HP` (voir effet_capacite.gd), et une
	# levée ne touche aucune réserve. Moins de lignes, et aucune valeur recopiée à la main.
	var bloc: Array = [
		"[sub_resource type=\"Resource\" id=\"%s\"]" % identifiant,
		"script = ExtResource(\"%s\")" % id_script,
		"type = %d" % int(GameConstants.Effect.CURE_STATUT),
		"statuts_leves = PackedStringArray(%s)" % _arguments(leves),
		"",
	]
	var ou := lignes.size()
	for i in range(lignes.size()):
		if str(lignes[i]).begins_with("[resource]"):
			ou = i
			break
	var reference := "SubResource(\"%s\")" % identifiant
	var champs: Dictionary = capacite["champs"]
	if champs.has("effets"):
		return {"ou": ou, "bloc": bloc,
			"ligne_effets": _ligne_de_liste(str(lignes[int(champs["effets"])]), reference)}
	return {"ou": ou, "bloc": bloc,
		"ajout_effets": "effets = Array[ExtResource(\"%s\")]([%s])" % [id_script, reference]}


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


## ==============================================================================
## LECTURE DU FICHIER
## ==============================================================================

## Chaque bloc du `.tres` (une sous-ressource, la ressource principale), avec son genre reconnu par le
## script qu'il déclare — `script = ExtResource(...)` ou `metadata/_custom_type_script` (le format récent
## des fichiers écrits par l'éditeur).
static func _les_blocs(lignes: Array) -> Array[Dictionary]:
	var scripts: Dictionary = {}
	var par_uid: Dictionary = {}
	# ⚠️⚠️ LES TABLES DE SCRIPTS SE LISENT AVANT TOUT : un `[ext_resource ... Script]` vit HORS des blocs,
	# au début du fichier. Lue dans la boucle des blocs, la table restait vide, aucun genre n'était reconnu,
	# et la passe ne voyait plus une seule capacité (mesuré à blanc le 5 janv. 2027 : 1572 fichiers lus,
	# zéro travail).
	for ligne in lignes:
		var l := str(ligne)
		if not (l.begins_with("[ext_resource") and l.contains("Script")):
			continue
		scripts[_valeur(l, " id=\"")] = _valeur(l, " path=\"")
		var uid := _valeur(l, " uid=\"")
		if not uid.is_empty():
			par_uid[uid] = _valeur(l, " path=\"")
	var blocs: Array[Dictionary] = []
	var courant: Dictionary = {}
	for i in range(lignes.size() + 1):
		var ligne := str(lignes[i]) if i < lignes.size() else "["
		if ligne.begins_with("["):
			if not courant.is_empty():
				courant["fin"] = i - 1
				blocs.append(courant)
				courant = {}
			if ligne.begins_with("[resource]") or ligne.begins_with("[sub_resource"):
				if not ligne.contains("type=\"Image\"") and not ligne.contains("type=\"Gradient\"") \
						and not ligne.contains("type=\"FontFile\"") and not ligne.contains("type=\"Texture2D\""):
					courant = {"debut": i, "fin": i, "id": _valeur(ligne, " id=\""), "genre": "",
						"champs": {}}
			continue
		if courant.is_empty():
			continue
		if ligne.begins_with("script = ExtResource("):
			courant["genre"] = _genre(str(scripts.get(_valeur(ligne, "\""), "")))
			continue
		if ligne.begins_with("metadata/_custom_type_script"):
			courant["genre"] = _genre(str(par_uid.get(_valeur(ligne, "\""), "")))
			continue
		if ligne.contains("="):
			(courant["champs"] as Dictionary)[ligne.split("=", true, 1)[0].strip_edges()] = i
	return blocs


static func _genre(marqueur: String) -> String:
	for classe in [CAPACITE, EFFET, ENTITE]:
		if marqueur.contains(classe):
			return classe
	return ""


## Les valeurs d'une LISTE (`PackedStringArray("a", "b")`), nettoyées et dédoublonnées.
static func _la_liste(bloc: Dictionary, lignes: Array, nom: String) -> PackedStringArray:
	var trouve := PackedStringArray()
	var champs: Dictionary = bloc["champs"]
	if not champs.has(nom):
		return trouve
	var ligne := str(lignes[int(champs[nom])])
	if not ligne.contains("("):
		return _nettoyer(ligne.split("=", true, 1)[1] if ligne.contains("=") else "", trouve)
	return _nettoyer(ligne.get_slice("(", 1).trim_suffix(")"), trouve)


## Les valeurs d'un champ qui porte UNE chaîne (`statut_soigne = "poison"`), rendues comme une liste d'un
## élément : l'outil n'a ainsi qu'un seul chemin, et le singulier ne peut pas lui échapper.
static func _la_chaine(bloc: Dictionary, lignes: Array, nom: String) -> PackedStringArray:
	var trouve := PackedStringArray()
	var champs: Dictionary = bloc["champs"]
	if not champs.has(nom):
		return trouve
	var ligne := str(lignes[int(champs[nom])])
	return _nettoyer(ligne.split("=", true, 1)[1] if ligne.contains("=") else "", trouve)


static func _nettoyer(brut: String, trouve: PackedStringArray) -> PackedStringArray:
	for morceau in brut.split(","):
		var propre := morceau.strip_edges().trim_prefix("\"").trim_suffix("\"")
		if not propre.is_empty() and propre != "null" and not trouve.has(propre):
			trouve.append(propre)
	return trouve


static func _le_drapeau(bloc: Dictionary, lignes: Array, nom: String) -> bool:
	var champs: Dictionary = bloc["champs"]
	if not champs.has(nom):
		return false
	var ligne := str(lignes[int(champs[nom])])
	return ligne.contains("=") and ligne.split("=", true, 1)[1].strip_edges() == "true"


static func _la_valeur_numerique(bloc: Dictionary, lignes: Array, nom: String) -> int:
	var champs: Dictionary = bloc["champs"]
	if not champs.has(nom):
		return -1
	var ligne := str(lignes[int(champs[nom])])
	return ligne.split("=", true, 1)[1].strip_edges().to_int() if ligne.contains("=") else -1


static func _id_du_script(lignes: Array, chemin: String) -> String:
	for ligne in lignes:
		var l := str(ligne)
		if l.begins_with("[ext_resource") and l.contains("Script") and l.contains(chemin):
			return _valeur(l, " id=\"")
	return ""


static func _arguments(valeurs: PackedStringArray) -> String:
	var morceaux := PackedStringArray()
	for valeur in valeurs:
		morceaux.append("\"%s\"" % valeur)
	return ", ".join(morceaux)


static func _du_plus_grand_au_plus_petit(a: Dictionary, b: Dictionary) -> bool:
	return int(a["debut"]) > int(b["debut"])


## ⚠️⚠️ LE MARQUEUR PORTE SON ESPACE : `id="` se trouve AUSSI dans `uid="`, et lire `uid="..."` à la place
## de l'identifiant rend invisible tout fichier au format récent.
static func _valeur(ligne: String, marqueur: String) -> String:
	if not ligne.contains(marqueur):
		return ""
	return ligne.get_slice(marqueur, 1).get_slice("\"", 0)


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
