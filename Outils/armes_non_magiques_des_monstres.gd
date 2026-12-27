extends RefCounted
class_name ArmesNonMagiquesDesMonstres

## LA PASSE DES ARMES NON MAGIQUES DU BESTIAIRE d20 (8 janv. 2027, demande de l'auteur : « les monstres ayant des
## résistances aux dégâts d'armes non magique peuvent être corrigés — actuellement ils résistent à 100 % sans
## distinction — de même pour les attaques de certains monstres qui sont "magiques" »).
##
## ⚠️⚠️ CE QU'ELLE RÉPARE : le compendium de 5e écrit « resist: cold, bludgeoning, piercing, and slashing from
## NONMAGICAL weapons » — une protection qui ne vaut que devant les armes ordinaires. L'import
## (`Outils/monstres_5e_vers_tres.gd`) RÉTIRAIT la condition et ne gardait que les trois types, à leur pourcentage :
## la créature se mettait donc à résister à TOUT, une épée magique comprise. C'est exactement ce que la CATÉGORIE DE
## NIVEAU (`GameConstants.Rarete`, 7 janv. 2027) permet enfin de dire.
##
## ⭐ CE QUI EST ÉCRIT, ET POURQUOI CETTE FORME
##   • la protection SORT du dictionnaire `resistances` — un dictionnaire n'a pas de catégorie, et une protection
##     sans catégorie tient devant tout le monde (règle mesurée : « ce qui n'est pas un effet ne se perce pas ») ;
##   • elle devient un EFFET de la FICHE, porté par une capacité PASSIVE ajoutée aux `capacites_innées` du monstre :
##     `IMMUNITE_TYPE_DEGATS` quand le compendium dit `immune` (100 %), `RESISTANCE` quand il dit `resist` (50 %) ;
##   • sa CATÉGORIE est `COMMUN` — le niveau des armes ordinaires : `rarete_perce` exige une catégorie STRICTEMENT
##     supérieure, donc AUCUN (une attaque ordinaire) et COMMUN ne la percent pas, MAGIQUE et au-dessus la percent.
##     C'est la lecture exacte de « nonmagical weapons ».
##   • les attaques des créatures dont le compendium écrit « Magic Weapons » (« the X's weapon attacks are magical »)
##     reçoivent `rarete = MAGIQUE` sur leur CAPACITÉ d'attaque — donc elles traversent les protections de niveau
##     COMMUN, les leurs comme celles des autres.
##
## ⭐⭐ LES BRIQUES SONT PARTAGÉES (`Resources/Effects/`) : la mécanique vit dans QUATRE fichiers, et les 126 monstres
## s'y réfèrent. Changer le niveau de ces protections un jour se fait donc à UN endroit, jamais dans 126 fiches.
##
## ⚠️ CE QUI EST PERDU, ET SIGNALÉ (une fois, dans le rapport) : « that aren't adamantine », « that aren't silvered »,
## « while in dim light » — le moteur n'a pas de MATIÈRE d'arme ni de condition de lumière. La distinction magique /
## non magique, elle, est bien rendue ; ces nuances-là restent à faire.
##
## ⚠️ SUBSTITUTION TEXTUELLE, JAMAIS `ResourceSaver` (doctrine de `pv_nette_des_monstres.gd`) : on retire des clés du
## dictionnaire, on ajoute une `[ext_resource]`, un `[sub_resource]` et un élément de liste, et l'on pose la ligne
## `rarete = 2` sous les `basic_attack = true` — rien d'autre ne bouge, aucun réglage écrit à la main n'est touché.
## Chaque fichier réécrit est d'abord copié dans `user://test_tmp/avant_armes_non_magiques/`, et une sauvegarde déjà
## présente N'EST JAMAIS ÉCRASÉE. `appliquer(true)` ne fait que COMPTER : c'est le mode par défaut.

## Le compendium de 5e : c'est LUI qui sait quelles protections portent la condition, et quelles créatures ont des
## attaques magiques. Le même fichier que lit l'import des monstres (`Outils/monstres_5e_vers_tres.gd`).
const COMPENDIUM: String = "res://Docs/XML/DD5_Monster.xml"

## Les deux bestiaires venus de ce compendium (mesuré : 86 monstres concernés dans `d20_edited`, 40 dans
## `d20_custom`). ⚠️ CELUI DE WIZARDRY N'Y EST PAS : ses 176 fiches viennent d'un autre jeu, aucune ne porte la
## condition, et l'y inclure ferait courir le risque d'un homonyme (une seule ligne du compendium suffit à réécrire
## une fiche qui n'en vient pas).
const RACINES: PackedStringArray = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]

## ⭐⭐⭐ LES BRIQUES PARTAGÉES, par ensemble de types et par pourcentage : la CLEF est la liste des types protégés
## (dans l'ordre de `GameConstants.TypeDegats`), la VALEUR la brique à poser. Un ensemble absent de cette table est
## SIGNALÉ, jamais deviné — c'est ainsi qu'une donnée inattendue ne se fait pas réécrire de travers.
const BRIQUES: Dictionary = {
	# 100 % (« immune ») : les trois physiques.
	"[0, 1, 2]:100": "res://Resources/Effects/immunite_armes_non_magiques.tres",
	# 50 % (« resist ») : les trois physiques, puis les deux ensembles étroits du compendium (le Xorn ne résiste
	# qu'au perforant et au tranchant, la Guerrière du Fiend qu'au tranchant).
	"[0, 1, 2]:50": "res://Resources/Effects/resistance_armes_non_magiques.tres",
	"[0, 1]:50": "res://Resources/Effects/resistance_armes_non_magiques_perforant_tranchant.tres",
	"[0]:50": "res://Resources/Effects/resistance_armes_non_magiques_tranchant.tres",
	"[1]:50": "res://Resources/Effects/resistance_armes_non_magiques_perforant.tres",
	# ⭐ LES DEUX ENSEMBLES ÉTROITS DU MUR DE PROTECTION : le Rakshasa et la Momie seigneuriale sont IMMUNISÉS au
	# tranchant et au perforant, mais VULNÉRABLES au contondant (leur donnée le dit, et la passe n'y touche pas).
	"[0, 1]:100": "res://Resources/Effects/immunite_armes_non_magiques_tranchant_perforant.tres",
	"[0, 2]:100": "res://Resources/Effects/immunite_armes_non_magiques_tranchant_contondant.tres",
}

## Les types PHYSIQUES, ceux que la condition de 5e couvre (voir `FicheEntite.get_reduction_totale` pour la liste
## jumelle de la DR : mêmes trois types, autre grandeur).
const PHYSIQUES: Dictionary = {
	"bludgeoning": GameConstants.TypeDegats.CONTONDANT,
	"piercing": GameConstants.TypeDegats.PERFORANT,
	"slashing": GameConstants.TypeDegats.TRANCHANT,
}

## L'identifiant de l'`[ext_resource]` que la passe ajoute, et celui de la capacité qu'elle pose : fixes et
## reconnaissables, pour qu'un lecteur du `.tres` voie d'où vient la protection.
const ID_EFFECT: String = "10_armes_non_magiques"
const ID_CAPACITE: String = "Resource_armes_non_magiques"

## Les sauvegardes, jamais écrasées (voir `_sauvegarder`).
const DOSSIER_DES_SAUVEGARDES: String = "user://test_tmp/avant_armes_non_magiques"


## LE GESTE. `a_blanc` (le défaut) compte sans écrire une seule ligne.
static func appliquer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"lues": 0,
		"concernes": 0,
		"a_corriger": 0,
		"ecrites": 0,
		"sauvegardes": 0,
		"protections_posees": 0,
		"attaques_magiques": 0,
		"noms_perdus": [],
		"temoins": [],
		"obstacles": [],
	}
	var table := _table_du_compendium()
	for racine in RACINES:
		var fichiers := DirAccess.get_files_at(racine)
		fichiers.sort()
		for fichier in fichiers:
			if not fichier.ends_with(".tres"):
				continue
			rapport["lues"] = int(rapport["lues"]) + 1
			var identifiant := fichier.get_basename()
			if not table.has(identifiant):
				continue
			rapport["concernes"] = int(rapport["concernes"]) + 1
			var entree: Dictionary = table[identifiant]
			# ⚠️ LA PASSE NE SE REJOUE PAS : la sauvegarde est le témoin de l'état d'AVANT. La relancer
			# reposerait une SECONDE capacité sur la même créature (et sa résistance compterait deux fois).
			if _deja_traitee(racine.get_file(), fichier):
				rapport["deja_faites"] = int(rapport.get("deja_faites", 0)) + 1
				continue
			var chemin := "%s/%s" % [racine, fichier]
			var texte := FileAccess.get_file_as_string(chemin)
			if texte.is_empty():
				_obstacle(rapport, "%s/%s : fichier illisible" % [racine.get_file(), fichier])
				continue
			# ⚠️ ON MESURE EN CHARGEANT LA FICHE : c'est le MOTEUR qui dit ce que la créature protège aujourd'hui
			# (le dictionnaire est déjà lu par lui), jamais un calcul refait ici.
			var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
			if fiche == null:
				_obstacle(rapport, "%s/%s : fiche illisible" % [racine.get_file(), fichier])
				continue
			var nom_du_fichier := "%s/%s" % [racine.get_file(), fichier]
			var corrige := texte
			var fait := false

			# --- 1. LA PROTECTION « ARMES NON MAGIQUES » ------------------------------------------------------
			var visee := _types_de_la_condition(entree)
			var a_retirer: Array[int] = []
			# ⚠️ Le pourcentage est celui ÉCRIT dans la fiche (l'auteur a pu le modifier depuis l'import) : c'est
			# LUI qui choisit la brique, et deux valeurs différentes sont un obstacle plutôt qu'un choix deviné.
			var pourcent := 0
			for type_degat: int in visee:
				# ⚠️⚠️ UNE VULNÉRABILITÉ N'EST PAS UNE PROTECTION : la Momie seigneuriale porte « contondant −25 » au
				# milieu de ses immunités (c'est bien une faiblesse, et son auteur l'a écrite), et le Rakshasa la même
				# chose sur le perforant. C'est le SIGNE qui tranche : on ne déplace que ce qui PROTÈGE.
				if fiche.resistances.has(type_degat) and int(fiche.resistances[type_degat]) > 0:
					a_retirer.append(type_degat)
			if not a_retirer.is_empty():
				pourcent = int(fiche.resistances[a_retirer[0]])
				for type_degat: int in a_retirer:
					if int(fiche.resistances[type_degat]) != pourcent:
						_obstacle(rapport, "%s : des pourcentages DIFFÉRENTS dans la protection non magique, aucun geste" % nom_du_fichier)
						a_retirer.clear()
						break
			if not a_retirer.is_empty():
				a_retirer.sort()
				var clef := "%s:%d" % [str(a_retirer), pourcent]
				if not BRIQUES.has(clef):
					_obstacle(rapport, "%s : aucun brique pour %s — SIGNALÉ, non deviné" % [nom_du_fichier, clef])
				else:
					var resultat := _poser_la_protection(corrige, a_retirer, str(BRIQUES[clef]))
					if not bool(resultat["ok"]):
						_obstacle(rapport, "%s : %s" % [nom_du_fichier, str(resultat["raison"])])
					else:
						corrige = str(resultat["texte"])
						fait = true
						rapport["protections_posees"] = int(rapport["protections_posees"]) + 1
						if (rapport["temoins"] as Array).size() < 10:
							(rapport["temoins"] as Array).append("%s : %s → %s (%d %%)" % [
								nom_du_fichier, _noms_des_types(a_retirer),
								str(BRIQUES[clef]).get_file(), pourcent])

			# --- 2. LES ATTAQUES MAGIQUES ---------------------------------------------------------------------
			var attaques := 0
			if bool(entree.get("magie", false)):
				var resultat := _marquer_les_attaques(corrige)
				attaques = int(resultat["nombre"])
				if attaques > 0:
					corrige = str(resultat["texte"])
					fait = true
					rapport["attaques_magiques"] = int(rapport["attaques_magiques"]) + attaques

			if not fait:
				continue
			rapport["a_corriger"] = int(rapport["a_corriger"]) + 1
			if a_blanc:
				continue
			if not _sauvegarder(racine.get_file(), fichier, texte):
				_obstacle(rapport, "%s : sauvegarde impossible" % nom_du_fichier)
				continue
			rapport["sauvegardes"] = int(rapport["sauvegardes"]) + 1
			var ecriture := FileAccess.open(chemin, FileAccess.WRITE)
			if ecriture == null:
				_obstacle(rapport, "%s : écriture impossible" % nom_du_fichier)
				continue
			ecriture.store_string(corrige)
			ecriture.close()
			rapport["ecrites"] = int(rapport["ecrites"]) + 1
	return rapport


## ==============================================================================
## CE QUE LE COMPENDIUM DIT — la seule source de la condition et de la magie
## ==============================================================================

## Les créatures dont le compendium porte la condition, sous la forme
## `identifiant → { "types": Array[TypeDegats], "magie": bool }`.
##
## ⚠️ LES QUATRE ÉCRITURES DE 5e SONT RECONNUES, et c'est mesuré (le même compendium les emploie toutes) :
## « from nonmagical attacks », « from nonmagical weapons », « that is nonmagical », « from nonmagical/nonsilver
## weapons », « not made with silvered weapons ». Ce qui suit le type est une CONDITION : elle est retirée ici, et
## c'est elle qui devient la catégorie.
static func _table_du_compendium() -> Dictionary:
	var table := {}
	var texte := FileAccess.get_file_as_string(COMPENDIUM)
	if texte.is_empty():
		return table
	var bloc := RegEx.new()
	bloc.compile("(?s)<monster>(.*?)</monster>")
	var nom_re := RegEx.new()
	nom_re.compile("(?s)<name>(.*?)</name>")
	var balise := RegEx.new()
	balise.compile("(?s)<(resist|immune|vulnerable)>(.*?)</\\1>")
	var trait_re := RegEx.new()
	trait_re.compile("(?s)<trait>(.*?)</trait>")
	for m in bloc.search_all(texte):
		var corps := m.get_string(1)
		var nom := nom_re.search(corps).get_string(1).strip_edges()
		var types: Array[int] = []
		for b in balise.search_all(corps):
			if b.get_string(1) == "vulnerable":
				continue
			var contenu := b.get_string(2)
			if not _porte_la_condition(contenu):
				continue
			for type_degat in _types_de(contenu):
				if not types.has(type_degat):
					types.append(type_degat)
		var magie := false
		for t in trait_re.search_all(corps):
			# ⚠️ `trait` est un MOT RÉSERVÉ de GDScript 4.7 : la variable porte donc un autre nom.
			var texte_du_trait := t.get_string(1)
			if texte_du_trait.contains("Magic Weapons") \
					or texte_du_trait.contains("weapon attacks are magical"):
				magie = true
		if types.is_empty() and not magie:
			continue
		types.sort()
		table[_slug(nom)] = {"types": types, "magie": magie}
	return table


## La condition est-elle ÉCRITE dans cette balise ? C'est la seule chose qui décide : une résistance « bludgeoning »
## toute nue n'a rien à voir avec une résistance « bludgeoning … from nonmagical weapons ».
static func _porte_la_condition(contenu: String) -> bool:
	var propre := contenu.to_lower()
	return propre.contains("nonmagical") or propre.contains("not made with silvered")


## Les types PHYSIQUES nommés AVANT la condition (« bludgeoning, piercing, and slashing from … »).
## ⚠️ 5e sépare ses types par des virgules ET par un « and » (et il écrit « piercing and slashing » sans virgule) :
## on coupe donc sur les deux, sinon le second type serait perdu.
## ⚠️⚠️ ET LA CONDITION NE COMMENCE PAS TOUJOURS PAR « from » : les seigneurs-démons écrivent « bludgeoning, piercing,
## and slashing THAT IS nonmagical ». On coupe donc sur les deux formes, sinon le DERNIER type reste collé à sa phrase
## et se perd (mesuré : Baphomet et les sept autres perdaient le tranchant).
static func _types_de(contenu: String) -> Array[int]:
	var liste: Array[int] = []
	var propre := contenu.to_lower()
	var avant := propre
	if avant.contains(" from "):
		avant = avant.split(" from ")[0]
	elif avant.contains(" that "):
		avant = avant.split(" that ")[0]
	avant = avant.replace(" and ", ",")
	for morceau in avant.split(","):
		var mot := morceau.strip_edges()
		if mot.contains("damage"):
			mot = mot.split(" damage")[0].strip_edges()
		if PHYSIQUES.has(mot) and not liste.has(int(PHYSIQUES[mot])):
			liste.append(int(PHYSIQUES[mot]))
	return liste


## L'identifiant d'un monstre : la règle de l'import (`_slug`), la même que celle des fichiers du bestiaire.
static func _slug(nom: String) -> String:
	var propre := nom.strip_edges().to_lower()
	var sortie := ""
	for i in propre.length():
		var c := propre.substr(i, 1)
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			sortie += c
		elif c == " " or c == "-" or c == "'" or c == "," or c == "/" or c == "(" or c == ")":
			sortie += "_"
	return sortie


static func _types_de_la_condition(entree: Dictionary) -> Array[int]:
	var types: Array[int] = []
	for valeur in (entree.get("types", []) as Array):
		types.append(int(valeur))
	return types


static func _noms_des_types(types: Array[int]) -> String:
	var noms := PackedStringArray()
	for type_degat: int in types:
		noms.append(GameConstants.get_nom_type_degats(type_degat as GameConstants.TypeDegats))
	return "/".join(noms)


## ==============================================================================
## LA SUBSTITUTION TEXTUELLE — aucun `ResourceSaver`, rien d'autre ne bouge
## ==============================================================================

## Retire les types protégés du dictionnaire `resistances`, puis pose la BRIQUE : une `[ext_resource]` vers l'effet
## partagé, un `[sub_resource]` de capacité PASSIVE qui la porte, et son nom dans les `capacites_innées`.
##
## Rend `{ "ok": bool, "texte": String, "raison": String }` — un obstacle est dit, jamais contourné.
static func _poser_la_protection(texte: String, types: Array[int], brique: String) -> Dictionary:
	# 1. LE DICTIONNAIRE. Le bloc entier est relu puis réécrit dans l'ordre où il était.
	var sans := _dictionnaire_sans(texte, types)
	if not bool(sans["ok"]):
		return sans
	var corrige := str(sans["texte"])
	# 2. LA BRIQUE, DANS L'EN-TÊTE : juste après la DERNIÈRE ligne `[ext_resource]`, pour que les ressources
	# restent groupées comme Godot les écrit.
	var position := _fin_des_ext_resources(corrige)
	if position < 0:
		return {"ok": false, "texte": texte, "raison": "en-tête introuvable (aucune ligne [ext_resource])"}
	corrige = corrige.substr(0, position) \
		+ "[ext_resource type=\"Resource\" path=\"%s\" id=\"%s\"]\n" % [brique, ID_EFFECT] \
		+ corrige.substr(position)
	# 3. LA CAPACITÉ PORTEUSE, juste avant `[resource]` (les sous-ressources se déclarent avant lui).
	# ⚠️⚠️ SANS L'IDENTIFIANT DU SCRIPT DES CAPACITÉS, ON NE POSE RIEN : une ligne `script = ` vide rend la fiche
	# ILLISIBLE (arrivé une fois, sur douze fiches : la lecture de l'en-tête ne connaissait pas la forme `uid=`, et
	# c'est ce garde-fou qui manquait).
	var script_capacite := _script_des_capacites(corrige)
	if script_capacite.is_empty():
		return {"ok": false, "texte": texte, "raison": "aucun ext_resource vers fiche_capacite.gd dans l'en-tête"}
	var bloc := "[sub_resource type=\"Resource\" id=\"%s\"]\n" % ID_CAPACITE \
		+ "script = %s\n" % script_capacite \
		+ "nom = \"Armes non magiques\"\n" \
		+ "description = \"%s\"\n" % _description_de_la_brique(brique) \
		+ "categorie = \"Compétence\"\n" \
		+ "type = 1\n" \
		+ "cost = 0\n" \
		+ "effets = %s([ExtResource(\"%s\")])\n" % [_tableau_des_effets(corrige), ID_EFFECT] \
		+ "\n"
	var ancre := _ligne_du_resource(corrige)
	if ancre < 0:
		return {"ok": false, "texte": texte, "raison": "section [resource] introuvable"}
	corrige = corrige.substr(0, ancre) + bloc + corrige.substr(ancre)
	# 4. SON NOM DANS LES CAPACITÉS DU MONSTRE.
	var liste := _ajouter_aux_capacites(corrige, ID_CAPACITE)
	if not bool(liste["ok"]):
		return {"ok": false, "texte": texte, "raison": str(liste["raison"])}
	return {"ok": true, "texte": str(liste["texte"]), "raison": ""}


## Le dictionnaire `resistances` privé des types donnés. ⚠️ Un dictionnaire qui se vide DISPARAÎT : la fiche porte
## alors la valeur par défaut (aucune résistance), ce qui est exactement ce qu'elle dit désormais.
static func _dictionnaire_sans(texte: String, types: Array[int]) -> Dictionary:
	var re := RegEx.new()
	re.compile("(?s)resistances = \\{(.*?)\\}")
	var m := re.search(texte)
	if m == null:
		return {"ok": false, "texte": texte, "raison": "aucun bloc `resistances` (le type est-il écrit ailleurs ?)"}
	var restes := PackedStringArray()
	for morceau in m.get_string(1).split(","):
		var propre := morceau.strip_edges()
		if propre.is_empty():
			continue
		var clef := propre.split(":")[0].strip_edges().to_int()
		if types.has(clef):
			continue
		restes.append(propre)
	var remplacement := ""
	if not restes.is_empty():
		remplacement = "resistances = {\n" + ",\n".join(restes) + "\n}"
		# ⚠️ ON AVALE LA LIGNE ENTIÈRE quand le bloc disparaît : un `resistances = {` resté seul serait une fiche
		# que Godot refuse de lire.
		return {"ok": true, "texte": texte.substr(0, m.get_start()) + remplacement + texte.substr(m.get_end()), "raison": ""}
	return {"ok": true, "texte": texte.substr(0, m.get_start()) + texte.substr(m.get_end() + 1), "raison": ""}


## La ligne `rarete = 2` sous CHAQUE `basic_attack = true` : la catégorie d'une capacité d'attaque est celle que lit
## `FicheEntite.categorie_de_l_attaque`. Rend `{ "ok": bool, "texte": String, "nombre": int }`.
static func _marquer_les_attaques(texte: String) -> Dictionary:
	var lignes := texte.split("\n")
	var sortie := PackedStringArray()
	var nombre := 0
	for i in lignes.size():
		sortie.append(lignes[i])
		if lignes[i].strip_edges() != "basic_attack = true":
			continue
		# ⚠️⚠️ SI LA CATÉGORIE Y EST DÉJÀ, ON NE LA DOUBLE PAS : une fiche corrigée à la main (ou par une passe
		# interrompue) porte la ligne juste en dessous, et deux lignes identiques dans un `.tres` sont un défaut.
		var suivante := ""
		var j := i + 1
		while j < lignes.size() and lignes[j].strip_edges().is_empty():
			j += 1
		if j < lignes.size():
			suivante = lignes[j].strip_edges()
		if suivante.begins_with("rarete = "):
			continue
		sortie.append("rarete = %d" % int(GameConstants.Rarete.MAGIQUE))
		nombre += 1
	return {"ok": true, "texte": "\n".join(sortie), "nombre": nombre}


## L'élément ajouté à `"capacites_innées"`. ⚠️ La ligne ABSENTE est CRÉÉE à la fin de la fiche (une créature sans
## capacité en a pourtant une, maintenant) : sans elle, la protection ne serait lue par personne.
static func _ajouter_aux_capacites(texte: String, identifiant: String) -> Dictionary:
	var motif := "\"capacites_innées\" = "
	var lignes := texte.split("\n")
	for i in lignes.size():
		var ligne := lignes[i]
		if not ligne.begins_with(motif):
			continue
		var fin := ligne.rfind("])")
		if fin < 0:
			return {"ok": false, "texte": texte, "raison": "la liste des capacités n'est pas sur une seule ligne"}
		var neuve := ligne.substr(0, fin) + ", SubResource(\"%s\")" % identifiant + ligne.substr(fin)
		lignes[i] = neuve
		return {"ok": true, "texte": "\n".join(lignes), "raison": ""}
	# Aucune ligne : on la pose APRÈS la dernière propriété de la fiche, dans la forme qu'écrit Godot.
	for i in range(lignes.size() - 1, -1, -1):
		if lignes[i].begins_with("[resource]"):
			var type_du_tableau := _tableau_des_capacites(texte)
			if type_du_tableau.is_empty():
				return {"ok": false, "texte": texte, "raison": "aucune capacité connue : le type du tableau est introuvable"}
			lignes.append("\"capacites_innées\" = %s([SubResource(\"%s\")])" % [type_du_tableau, identifiant])
			return {"ok": true, "texte": "\n".join(lignes), "raison": ""}
	return {"ok": false, "texte": texte, "raison": "ni la liste des capacités ni la section [resource]"}


## ==============================================================================
## OUTILS DE LECTURE DU `.tres` — l'en-tête tel que Godot l'écrit
## ==============================================================================

## La position de fin de la dernière ligne `[ext_resource …]` (donc là où l'on insère la nôtre).
static func _fin_des_ext_resources(texte: String) -> int:
	var position := -1
	var depart := 0
	while true:
		var trouve := texte.find("[ext_resource", depart)
		if trouve < 0:
			break
		var fin := texte.find("\n", trouve)
		if fin < 0:
			break
		position = fin + 1
		depart = position
	return position


static func _ligne_du_resource(texte: String) -> int:
	return texte.find("[resource]\n")


## L'identifiant de l'`ext_resource` du script `fiche_capacite.gd` (celui que porte chaque capacité du fichier).
##
## ⚠️⚠️ LA LIGNE N'EST PAS TOUJOURS LA MÊME : Godot écrit `type`, puis `uid` QUAND LE SCRIPT EN A UN, puis `path` et
## `id` — et les fiches du compendium viennent de deux générations d'écriture. La recherche ne fixe donc QUE le
## `path` cherché et lit le `id` ensuite, dans n'importe quel ordre.
static func _script_des_capacites(texte: String) -> String:
	return _id_du_script(texte, "res://Engine/fiches/fiche_capacite.gd")


static func _id_du_script(texte: String, chemin: String) -> String:
	var re := RegEx.new()
	re.compile("\\[ext_resource[^\\]]*path=\"%s\"[^\\]]*id=\"([^\"]+)\"\\]" % chemin.replace(".", "\\."))
	var m := re.search(texte)
	return "" if m == null else "ExtResource(\"%s\")" % m.get_string(1)


## Le type du tableau des EFFETS d'une capacité (`Array[ExtResource("…")]`) : c'est celui du script d'effet du
## fichier, et il vient de ses propres attaques.
static func _tableau_des_effets(texte: String) -> String:
	var re := RegEx.new()
	re.compile("effets_hit = (Array\\[ExtResource\\(\"[^\"]+\"\\)\\])")
	var m := re.search(texte)
	if m != null:
		return m.get_string(1)
	var script := _script_des_effets(texte)
	return "Array[%s]" % script if not script.is_empty() else "Array"


static func _script_des_effets(texte: String) -> String:
	return _id_du_script(texte, "res://Engine/fiches/effet_capacite.gd")


## Le type du tableau des CAPACITÉS (`Array[ExtResource("…")]`), lu sur une fiche qui en écrit déjà un.
static func _tableau_des_capacites(texte: String) -> String:
	var re := RegEx.new()
	re.compile("Array\\[ExtResource\\(\"[^\"]+\"\\)\\]\\(\\[SubResource")
	var m := re.search(texte)
	return "" if m == null else "Array[%s]" % m.get_string(0).split("(")[0].trim_prefix("Array[")


## Le texte de la description de la brique, pour que la capacité dise ce qu'elle fait dans l'inspecteur.
static func _description_de_la_brique(brique: String) -> String:
	if brique.contains("immunite"):
		return "Insensible aux dégâts des armes NON MAGIQUES (contondant, perforant, tranchant) : une attaque magique la traverse. (5e : immunity to bludgeoning, piercing, and slashing from nonmagical weapons.)"
	return "Résiste aux dégâts des armes NON MAGIQUES (contondant, perforant, tranchant) : une attaque magique la traverse. (5e : resistance to bludgeoning, piercing, and slashing from nonmagical weapons.)"


## ==============================================================================
## LES SAUVEGARDES ET LE RAPPORT — comme la passe des PV
## ==============================================================================

static func _deja_traitee(racine: String, fichier: String) -> bool:
	return FileAccess.file_exists("%s/%s/%s" % [DOSSIER_DES_SAUVEGARDES, racine, fichier])


static func _sauvegarder(racine: String, fichier: String, contenu: String) -> bool:
	var dossier := "%s/%s" % [DOSSIER_DES_SAUVEGARDES, racine]
	if not DirAccess.dir_exists_absolute(dossier):
		DirAccess.make_dir_recursive_absolute(dossier)
	var chemin := "%s/%s" % [dossier, fichier]
	if FileAccess.file_exists(chemin):
		return true
	var ecriture := FileAccess.open(chemin, FileAccess.WRITE)
	if ecriture == null:
		return false
	ecriture.store_string(contenu)
	ecriture.close()
	return true


static func _obstacle(rapport: Dictionary, message: String) -> void:
	(rapport["obstacles"] as Array).append(message)


## Le compte rendu, écrit pour être lu tel quel.
static func resume(rapport: Dictionary, a_blanc: bool) -> String:
	var lignes := PackedStringArray()
	lignes.append("PASSE DES ARMES NON MAGIQUES DU BESTIAIRE d20%s" % (" (À BLANC — rien n'est écrit)" if a_blanc else ""))
	lignes.append("  fiches lues                        : %d" % int(rapport["lues"]))
	lignes.append("  fiches concernées par le compendium : %d" % int(rapport["concernes"]))
	lignes.append("  fiches déjà traitées (sauvegarde présente : laissées TELLES QUELLES) : %d" % int(rapport.get("deja_faites", 0)))
	lignes.append("  fiches à corriger                  : %d" % int(rapport["a_corriger"]))
	lignes.append("  fiches réécrites                   : %d" % int(rapport["ecrites"]))
	lignes.append("  sauvegardes écrites                : %d" % int(rapport["sauvegardes"]))
	lignes.append("  protections posées                 : %d" % int(rapport["protections_posees"]))
	lignes.append("  attaques marquées MAGIQUES         : %d" % int(rapport["attaques_magiques"]))
	lignes.append("  TEMOINS :")
	for temoin in (rapport["temoins"] as Array):
		lignes.append("    · %s" % temoin)
	var obstacles := rapport["obstacles"] as Array
	if not obstacles.is_empty():
		lignes.append("  ⚠️ OBSTACLES (%d) :" % obstacles.size())
		for element in obstacles:
			lignes.append("    · %s" % element)
	return "\n".join(lignes)
