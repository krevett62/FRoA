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

## ⭐⭐⭐⭐⭐ LA SECONDE MOITIÉ — LES ARMES MAGIQUES (8 janv. 2027, demande de l'auteur : « la demiliche [...] est
## censée être immunisée aux armes non magiques (c'est le cas) et aussi RÉSISTANTE aux armes magiques »).
##
## ⚠️⚠️ C'EST UNE AUTRE PHRASE DU COMPENDIUM, et le compendium ne l'écrit que pour DEUX créatures (mesuré sur ses
## 500 monstres) : la **Demiliche** (« resist: bludgeoning, piercing, and slashing from MAGIC weapons ») et le
## **Rakshasa** (« vulnerable: piercing from magic weapons wielded by good creatures » — une FAIBLESSE, que la fiche
## porte déjà en « perforant −25 »). L'import la retirait comme l'autre, et la créature prenait donc les coups
## magiques EN ENTIER.
##
## ⭐ CE QUI EST POSÉ : une `RESISTANCE` de 50 % sur les trois types physiques, SANS CATÉGORIE (`rarete = AUCUN`).
## ⚠️⚠️ AUCUN EST ICI LA BONNE VALEUR, et pas un oubli : `rarete_perce` n'agit que si les DEUX côtés se prononcent,
## donc cette résistance n'est JAMAIS percée — c'est exactement ce que dit 5e (« le reste », comme l'écrit l'auteur :
## les armes ordinaires sont déjà arrêtées par l'immunité de niveau COMMUN posée en face, et il ne reste QUE le
## magique, qui est ici divisé par deux).
## ⭐ LES DEUX PROTECTIONS SE COMPOSENT DONC SANS AUCUNE MÉCANIQUE NOUVELLE : l'immunité COMMUN s'occupe de
## l'ordinaire, cette résistance-ci s'occupe de ce qui la traverse.
const BRIQUES_MAGIQUES: Dictionary = {
	"[0, 1, 2]:50": "res://Resources/Effects/resistance_armes_magiques.tres",
}

## ⭐⭐⭐⭐⭐ LA TROISIÈME MOITIÉ — LES MATIÈRES (10 janv. 2027, demande de l'auteur : « tu peux y adapter les ressources
## oui »).
##
## ⚠️⚠️ LE COMPENDIUM NOMME LA MATIÈRE QUI PERCE, et la passe précédente ne pouvait pas la lire : le moteur n'avait pas
## d'axe pour ça. Il l'a depuis le 10 janv. 2027 (`GameConstants.Matiere` et `GameConstants.protection_percee`), et la
## protection se lit donc enfin en entier : « resist to … from nonmagical weapons that aren't SILVERED » veut dire « non
## magique ET pas argentée », donc une arme doit être MAGIQUE **et** ARGENTÉE pour la percer (le ET de l'auteur).
##
## ⭐ CE QUI CHANGE : la brique COMMUNE déjà posée par la première moitié est REMPLACÉE par sa jumelle qui nomme la
## matière (`matiere_qui_perce`) — même catégorie, mêmes types, même pourcentage, UN champ de plus. Rien d'autre ne
## bouge dans la fiche : ni la capacité, ni sa description, ni le dictionnaire.
## Mesuré : 33 créatures (26 « argent » — les 8 lycanthropes, le Wight, les diables, et le Imp qui écrit
## « nonmagical/nonsilver weapons » — et 7 « adamantine » — les golems, la gargouille, l'horreur casquée, le xorn).
##
## ⚠️⚠️ LA CLEF EST « fichier de la brique actuelle|matière » : on ne devine pas la brique à poser à partir de la fiche,
## on la NOMME. Une combinaison absente est SIGNALÉE, jamais approchée.
##
## ⭐⭐⭐⭐⭐ LA QUATRIÈME PHASE — L'ÉTENDUE (10 janv. 2027, demande de l'auteur : « corriger les erreurs que tu
## mentionnes »). Un audit des 721 fiches du compendium qui portent une protection contre « les résistances, immunités
## et vulnérabilités » du XML en a trouvé TROIS que l'import avait RÉTRÉCIES : la Momie seigneuriale et le Rakshasa
## sont immunisés aux trois physiques « from nonmagical weapons » ET vulnérables à l'un des trois (contondant −25 pour
## la Momie, perforant −25 pour le Rakshasa) — l'import avait donc ôté ce type de l'immunité, si bien qu'un gourdin
## ordinaire leur faisait des dégâts ; le Xorn ne résistait qu'au perforant alors que le compendium écrit « piercing and
## slashing from nonmagical weapons that aren't adamantine ».
## ⭐ La phase rend à la protection l'étendue du compendium en remplaçant sa brique par la jumelle qui a le MÊME genre
## d'effet, la MÊME cible, la MÊME catégorie, la MÊME matière exigée et la MÊME formule, et qui couvre en plus les types
## manquants. La jumelle se cherche par PROPRIÉTÉS dans `Resources/Effects/` (table aucune) ; l'identifiant
## `ext_resource` de la fiche est gardé, et la phase est idempotente : une brique déjà assez large ne bouge plus.
## ⚠️ LA VULNÉRABILITÉ N'EST PAS TOUCHÉE : l'immunité est de catégorie COMMUN, donc une arme MAGIQUE la franchit et la
## faiblesse reprend son rôle (mesuré : 20 contondants magiques → 25 sur la Momie seigneuriale, 20 à l'ordinaire → 0).
## Témoin propre : `user://test_tmp/avant_etendue/`.
const BRIQUES_MATERIAUX: Dictionary = {
	"immunite_armes_non_magiques.tres|ARGENT": "res://Resources/Effects/immunite_armes_non_magiques_non_argentees.tres",
	"immunite_armes_non_magiques.tres|ADAMANTINE": "res://Resources/Effects/immunite_armes_non_magiques_non_adamantines.tres",
	"resistance_armes_non_magiques.tres|ARGENT": "res://Resources/Effects/resistance_armes_non_magiques_non_argentees.tres",
	"resistance_armes_non_magiques.tres|ADAMANTINE": "res://Resources/Effects/resistance_armes_non_magiques_non_adamantines.tres",
	"resistance_armes_non_magiques_perforant_tranchant.tres|ADAMANTINE": "res://Resources/Effects/resistance_armes_non_magiques_non_adamantines_perforant_tranchant.tres",
	# ⚠️ LE XORN AVAIT ÉTÉ RÉTRÉCI PAR L'IMPORT (perforant seul, alors que le compendium écrit « piercing and slashing
	# from nonmagical weapons that aren't adamantine »). La 4ᵉ phase rend l'étendue au compendium ; cette clef reste
	# pour le cas où la passe rencontre encore la brique étroite.
	"resistance_armes_non_magiques_perforant.tres|ADAMANTINE": "res://Resources/Effects/resistance_armes_non_magiques_non_adamantines_perforant.tres",
	"resistance_armes_non_magiques_tranchant.tres|ARGENT": "res://Resources/Effects/resistance_armes_non_magiques_non_argentees_tranchant.tres",
}

## L'identifiant de l'`[ext_resource]` que la passe ajoute, et celui de la capacité qu'elle pose : fixes et
## reconnaissables, pour qu'un lecteur du `.tres` voie d'où vient la protection.
const ID_EFFECT: String = "10_armes_non_magiques"
const ID_CAPACITE: String = "Resource_armes_non_magiques"
const ID_EFFECT_MAGIQUE: String = "11_armes_magiques"
const ID_CAPACITE_MAGIQUE: String = "Resource_armes_magiques"

## Les sauvegardes, jamais écrasées (voir `_sauvegarder`). ⚠️⚠️ CHAQUE CORRECTION A SON TÉMOIN, ET C'EST VOULU : les
## 125 fiches de la première moitié sont déjà passées, et une seule liste de témoins les aurait fait
## SAUTER — donc jamais corriger pour cette seconde moitié.
const DOSSIER_DES_SAUVEGARDES: String = "user://test_tmp/avant_armes_non_magiques"
const DOSSIER_DES_SAUVEGARDES_MAGIQUES: String = "user://test_tmp/avant_armes_magiques"
const DOSSIER_DES_SAUVEGARDES_MATERIAUX: String = "user://test_tmp/avant_materiaux"
const DOSSIER_DES_SAUVEGARDES_ETENDUE: String = "user://test_tmp/avant_etendue"

## Là où vivent les briques partagées : la 4ᵉ phase y cherche la jumelle d'une protection par ses PROPRIÉTÉS, jamais
## par son nom de fichier.
const DOSSIER_DES_BRIQUES: String = "res://Resources/Effects"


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
		"resistances_aux_armes_magiques": 0,
		"protections_avec_matiere": 0,
		"attaques_de_matiere": 0,
		"etendues_elargies": 0,
		"noms_perdus": [],
		"temoins": [],
		"temoins_magiques": [],
		"temoins_materiaux": [],
		"temoins_etendue": [],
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
			# ⭐⭐ CHAQUE MOITIÉ A SON PROPRE TÉMOIN (voir les deux dossiers de sauvegarde) : une fiche déjà passée
			# pour les armes non magiques doit pouvoir recevoir la résistance aux armes magiques sans être sautée.
			var non_magiques_faite := _deja_traitee(racine.get_file(), fichier)
			var magiques_faite := _deja_traitee_magique(racine.get_file(), fichier)
			var materiaux_faite := _deja_traitee_materiaux(racine.get_file(), fichier)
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
			if non_magiques_faite:
				rapport["deja_faites"] = int(rapport.get("deja_faites", 0)) + 1
			else:
				var visee := _types_de_la_condition(entree)
				var a_retirer: Array[int] = []
				# ⚠️ Le pourcentage est celui ÉCRIT dans la fiche (l'auteur a pu le modifier depuis l'import) : c'est
				# LUI qui choisit la brique, et deux valeurs différentes sont un obstacle plutôt qu'un choix deviné.
				var pourcent := 0
				for type_degat: int in visee:
					# ⚠️⚠️ UNE VULNÉRABILITÉ N'EST PAS UNE PROTECTION : la Momie seigneuriale porte « contondant −25 »
					# au milieu de ses immunités (c'est bien une faiblesse, et son auteur l'a écrite), et le Rakshasa
					# la même chose sur le perforant. C'est le SIGNE qui tranche : on ne déplace que ce qui PROTÈGE.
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
						var resultat := _poser_la_protection(corrige, a_retirer, str(BRIQUES[clef]),
							ID_EFFECT, ID_CAPACITE, "Armes non magiques", _description_de_la_brique(str(BRIQUES[clef])))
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

			# --- 2. LA RÉSISTANCE AUX ARMES MAGIQUES (sa propre moitié, son propre témoin) ---------------------
			# ⚠️⚠️ ELLE A JOUTE, ELLE NE DÉPLACE PAS : l'import n'a RIEN écrit pour elle (la condition était retirée
			# comme l'autre), donc il n'y a rien à retirer du dictionnaire — la créature ne prenait simplement aucune
			# réduction devant une arme magique.
			if not magiques_faite and not _protege_deja_des_armes_magiques(fiche):
				var visees := _types_des_armes_magiques(entree)
				if not visees.is_empty():
					visees.sort()
					var clef := "%s:50" % str(visees)
					if not BRIQUES_MAGIQUES.has(clef):
						_obstacle(rapport, "%s : aucun brique pour %s (armes magiques) — SIGNALÉ, non deviné" % [nom_du_fichier, clef])
					else:
						var resultat := _poser_la_protection(corrige, [], str(BRIQUES_MAGIQUES[clef]),
							ID_EFFECT_MAGIQUE, ID_CAPACITE_MAGIQUE, "Armes magiques",
							"Résiste aux dégâts des ARMES MAGIQUES (contondant, perforant, tranchant), qui sont divisés par deux. (5e : resistance to bludgeoning, piercing, and slashing from magic weapons.)")
						if not bool(resultat["ok"]):
							_obstacle(rapport, "%s : %s" % [nom_du_fichier, str(resultat["raison"])])
						else:
							corrige = str(resultat["texte"])
							fait = true
							rapport["resistances_aux_armes_magiques"] = int(rapport["resistances_aux_armes_magiques"]) + 1
							(rapport["temoins_magiques"] as Array).append("%s : %s → %s (50 %% devant le magique)" % [
								nom_du_fichier, _noms_des_types(visees), str(BRIQUES_MAGIQUES[clef]).get_file()])

			# --- 3. LES ATTAQUES MAGIQUES ---------------------------------------------------------------------
			var attaques := 0
			if bool(entree.get("magie", false)):
				var resultat := _marquer_les_attaques(corrige)
				attaques = int(resultat["nombre"])
				if attaques > 0:
					corrige = str(resultat["texte"])
					fait = true
					rapport["attaques_magiques"] = int(rapport["attaques_magiques"]) + attaques

			# --- 4. LES MATIÈRES (sa propre moitié, son propre témoin) -----------------------------------------
			# ⚠️ ELLE NE RÉÉCRIT RIEN DE CE QUE LA PREMIÈRE MOITIÉ A POSÉ : elle remplace la brique COMMUNE par sa
			# jumelle qui nomme la matière (le compendium dit « that aren't silvered / adamantine »), et marque les
			# attaques que le compendium déclare argentées ou « treated as magical and adamantine ».
			if not materiaux_faite:
				var matiere: int = int(entree.get("matiere", 0))
				if matiere != 0:
					var change := _changer_la_brique(corrige, matiere)
					if not bool(change["ok"]):
						_obstacle(rapport, "%s : %s" % [nom_du_fichier, str(change["raison"])])
					elif bool(change["change"]):
						corrige = str(change["texte"])
						fait = true
						rapport["protections_avec_matiere"] = int(rapport["protections_avec_matiere"]) + 1
						if (rapport["temoins_materiaux"] as Array).size() < 10:
							(rapport["temoins_materiaux"] as Array).append("%s : %s → %s (%s exigée)" % [
								nom_du_fichier, str(change["brique_avant"]), str(change["brique_apres"]),
								GameConstants.get_nom_matiere(matiere as GameConstants.Matiere)])
				# ⚠️ LES ATTAQUES QUE LE COMPENDIUM NOMME : « Ogremoch's slam attacks are treated as magical and
				# adamantine », « Silvered Shortsword ». C'est le NOM de l'attaque qui la désigne, et la capacité qui
				# le porte qui reçoit la marque — une autre capacité de la créature n'est pas touchée.
				var adamantine := bool(entree.get("adamantine_du_trait", false))
				for nom_attaque in (entree.get("attaques_magiques", []) as Array):
					var marque := _marquer_une_attaque(corrige, str(nom_attaque),
						int(GameConstants.Rarete.MAGIQUE),
						int(GameConstants.Matiere.ADAMANTINE) if adamantine else int(GameConstants.Matiere.AUCUNE))
					if not bool(marque["ok"]):
						_obstacle(rapport, "%s : %s" % [nom_du_fichier, str(marque["raison"])])
					elif bool(marque["change"]):
						corrige = str(marque["texte"])
						fait = true
						rapport["attaques_de_matiere"] = int(rapport["attaques_de_matiere"]) + 1
						(rapport["temoins_materiaux"] as Array).append("%s : attaque « %s » → magique%s" % [
							nom_du_fichier, str(nom_attaque), " et adamantine" if adamantine else ""])
				for nom_attaque in (entree.get("attaques_argentees", []) as Array):
					var marque_argent := _marquer_une_attaque(corrige, str(nom_attaque),
						int(GameConstants.Rarete.AUCUN), int(GameConstants.Matiere.ARGENT))
					if not bool(marque_argent["ok"]):
						_obstacle(rapport, "%s : %s" % [nom_du_fichier, str(marque_argent["raison"])])
					elif bool(marque_argent["change"]):
						corrige = str(marque_argent["texte"])
						fait = true
						rapport["attaques_de_matiere"] = int(rapport["attaques_de_matiere"]) + 1
						(rapport["temoins_materiaux"] as Array).append("%s : attaque « %s » → argentée" % [
							nom_du_fichier, str(nom_attaque)])

			# --- 5. L'ÉTENDUE DE LA PROTECTION (ce que le compendium dit, quand l'import l'a rétrécie) -------------
			# ⚠️⚠️ L'IMPORT A RÉTRÉCI TROIS PROTECTIONS (audit du 10 janv. 2027 sur les 721 fiches du compendium qui en
			# portent une) : la Momie seigneuriale et le Rakshasa sont IMMUNISÉS aux trois physiques « from nonmagical
			# weapons », mais leur fiche porte une VULNÉRABILITÉ sur l'un des trois (contondant −25, perforant −25) —
			# l'import a donc ôté ce type de l'immunité, et un gourdin ordinaire leur fait des dégâts. Le Xorn, lui, ne
			# résistait qu'au perforant quand le compendium écrit « piercing and slashing from nonmagical weapons that
			# aren't adamantine ».
			# ⭐ ON N'ÉLARGIT QUE L'ÉTENDUE : la brique jumelle a le même genre d'effet, la même cible, la même
			# catégorie, la même matière exigée et la même formule — seul l'ensemble des types grandit.
			# ⚠️ LA VULNÉRABILITÉ N'EST PAS TOUCHÉE, ET ELLE N'A PAS À L'ÊTRE : l'immunité est de niveau COMMUN, donc une
			# arme MAGIQUE la franchit et la faiblesse reprend son effet (mesuré : 20 contondants magiques → 25 sur la
			# Momie seigneuriale, et 20 contondants ordinaires → 0).
			var elargissement := _elargir_l_etendue(corrige, _types_de_la_condition(entree))
			if not bool(elargissement["ok"]):
				_obstacle(rapport, "%s : %s" % [nom_du_fichier, str(elargissement["raison"])])
			elif bool(elargissement["change"]):
				corrige = str(elargissement["texte"])
				fait = true
				rapport["etendues_elargies"] = int(rapport["etendues_elargies"]) + 1
				(rapport["temoins_etendue"] as Array).append("%s : %s → %s" % [
					nom_du_fichier, str(elargissement["brique_avant"]).get_file(),
					str(elargissement["brique_apres"]).get_file()])

			if not fait:
				continue
			rapport["a_corriger"] = int(rapport["a_corriger"]) + 1
			if a_blanc:
				continue
			var temoin_ecrit := false
			if not non_magiques_faite:
				temoin_ecrit = _sauvegarder(racine.get_file(), fichier, texte)
				rapport["sauvegardes"] = int(rapport["sauvegardes"]) + (1 if temoin_ecrit else 0)
			if not magiques_faite and _a_recu_la_resistance_magique(corrige):
				temoin_ecrit = _sauvegarder(racine.get_file(), fichier, texte, DOSSIER_DES_SAUVEGARDES_MAGIQUES) or temoin_ecrit
				rapport["sauvegardes"] = int(rapport["sauvegardes"]) + 1
			if not materiaux_faite and _a_recu_les_materiaux(corrige):
				temoin_ecrit = _sauvegarder(racine.get_file(), fichier, texte, DOSSIER_DES_SAUVEGARDES_MATERIAUX) or temoin_ecrit
				rapport["sauvegardes"] = int(rapport["sauvegardes"]) + 1
			if bool(elargissement.get("change", false)):
				temoin_ecrit = _sauvegarder(racine.get_file(), fichier, texte, DOSSIER_DES_SAUVEGARDES_ETENDUE) or temoin_ecrit
				rapport["sauvegardes"] = int(rapport["sauvegardes"]) + 1
			if not temoin_ecrit and not non_magiques_faite and not magiques_faite and not materiaux_faite \
					and not bool(elargissement.get("change", false)):
				_obstacle(rapport, "%s : sauvegarde impossible" % nom_du_fichier)
				continue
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
	var traite_re := RegEx.new()
	traite_re.compile("([a-z]+) attacks are treated as magical")
	var action_re := RegEx.new()
	action_re.compile("(?s)<action>(.*?)</action>")
	var attaque_re := RegEx.new()
	attaque_re.compile("<attack>([^|<]+)\\|")
	for m in bloc.search_all(texte):
		var corps := m.get_string(1)
		var nom := nom_re.search(corps).get_string(1).strip_edges()
		var types: Array[int] = []
		var types_magiques: Array[int] = []
		var matiere := 0
		for b in balise.search_all(corps):
			# ⚠️ UNE VULNÉRABILITÉ N'EST PAS UNE PROTECTION : le Rakshasa écrit « vulnerable: piercing from magic
			# weapons wielded by good creatures », et sa fiche porte déjà ce « perforant −25 ». On la laisse.
			if b.get_string(1) != "resist" and b.get_string(1) != "immune":
				continue
			var contenu := b.get_string(2)
			if _porte_la_condition(contenu):
				for type_degat in _types_de(contenu):
					if not types.has(type_degat):
						types.append(type_degat)
				# ⭐⭐⭐⭐⭐ LA MATIÈRE QUE CETTE BALISE NOMME (10 janv. 2027) : « that aren't silvered »,
				# « that aren't adamantine », « nonmagical/nonsilver weapons ». Elle est LUE ICI parce que c'est la
				# même phrase que la condition — et c'est l'axe que la troisième moitié sait enfin poser.
				matiere = maxi(matiere, _matiere_du_texte(contenu))
			elif _porte_la_condition_magique(contenu):
				for type_degat in _types_de(contenu):
					if not types_magiques.has(type_degat):
						types_magiques.append(type_degat)
		var magie := false
		var attaques_magiques: Array[String] = []
		var adamantine_du_trait := false
		for t in trait_re.search_all(corps):
			# ⚠️ `trait` est un MOT RÉSERVÉ de GDScript 4.7 : la variable porte donc un autre nom.
			var texte_du_trait := t.get_string(1)
			if texte_du_trait.contains("Magic Weapons") \
					or texte_du_trait.contains("weapon attacks are magical"):
				magie = true
			# ⭐⭐⭐⭐⭐ « Ogremoch's SLAM attacks are treated as magical and adamantine » — mesuré : CINQ créatures
			# écrivent cette phrase-là (Imix, Maegera, Ogremoch, Olhydra, Yan-C-Bin), et une seule nomme aussi
			# l'adamantine (Ogremoch). ⚠️ CE N'EST PAS la phrase « the X's weapon attacks are magical » : elle ne
			# nomme qu'UNE attaque (le mot juste avant « attacks »), donc elle ne peut pas se poser sur la créature
			# entière — c'est la capacité qui porte ce nom-là qui reçoit la marque.
			for trouvaille in traite_re.search_all(texte_du_trait.to_lower()):
				var attaque := trouvaille.get_string(1)
				if not attaques_magiques.has(attaque):
					attaques_magiques.append(attaque)
				if texte_du_trait.to_lower().contains("magical and adamantine"):
					adamantine_du_trait = true
		# ⭐⭐⭐⭐⭐ UNE ARME ARGENTÉE NOMMÉE DANS UNE ACTION : « <name>Silvered Shortsword</name> » portant
		# « <attack>Shortsword|7|1d6+4</attack> » (Ezmerelda d'Avenir, la SEULE du compendium — mesuré). C'est le
		# `<attack>` qui donne le nom de la capacité, l'action ne fait que dire que cette arme-là est argentée.
		var attaques_argentees: Array[String] = []
		for a in action_re.search_all(corps):
			var bloc_action := a.get_string(1)
			var nom_de_l_action := nom_re.search(bloc_action)
			if nom_de_l_action == null or not nom_de_l_action.get_string(1).to_lower().contains("silvered"):
				continue
			var attaque := attaque_re.search(bloc_action)
			if attaque != null:
				var nom_de_l_attaque := attaque.get_string(1).strip_edges()
				if not attaques_argentees.has(nom_de_l_attaque):
					attaques_argentees.append(nom_de_l_attaque)
		if types.is_empty() and types_magiques.is_empty() and not magie \
				and attaques_magiques.is_empty() and attaques_argentees.is_empty():
			continue
		types.sort()
		types_magiques.sort()
		table[_slug(nom)] = {
			"types": types,
			"types_magiques": types_magiques,
			"magie": magie,
			"matiere": matiere,
			"attaques_magiques": attaques_magiques,
			"adamantine_du_trait": adamantine_du_trait,
			"attaques_argentees": attaques_argentees,
		}
	return table


## ⭐⭐⭐ LA MATIÈRE QUE LE COMPENDIUM NOMME DANS CETTE BALISE (10 janv. 2027), ou AUCUNE quand il n'en nomme pas.
## ⚠️ TROIS ÉCRITURES, et la troisième se lit de travers si on ne cherche que « silvered » : « from nonmagical/nonsilver
## weapons » veut dire NON ARGENTÉE, donc c'est l'argent qui la perce (le Imp est le seul à l'écrire — mesuré).
static func _matiere_du_texte(contenu: String) -> int:
	var propre := contenu.to_lower()
	if propre.contains("silvered") or propre.contains("nonsilver"):
		return int(GameConstants.Matiere.ARGENT)
	if propre.contains("adamantine"):
		return int(GameConstants.Matiere.ADAMANTINE)
	return int(GameConstants.Matiere.AUCUNE)


## ⭐⭐⭐ LA CONDITION INVERSE — « from MAGIC weapons » (la Demiliche est la seule créature du compendium à l'écrire
## ainsi). ⚠️ ELLE EXCLUT « nonmagical » : les deux phrases se ressemblent mot pour mot, et les confondre poserait la
## protection de l'une à la place de l'autre.
static func _porte_la_condition_magique(contenu: String) -> bool:
	var propre := contenu.to_lower()
	if propre.contains("nonmagical") or propre.contains("non magical"):
		return false
	return propre.contains("magic weapons") or propre.contains("magical weapons")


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
	return _types_de_la_clef(entree, "types")


## Les types de la SECONDE moitié : ce que la créature résiste devant une arme MAGIQUE.
static func _types_des_armes_magiques(entree: Dictionary) -> Array[int]:
	return _types_de_la_clef(entree, "types_magiques")


static func _types_de_la_clef(entree: Dictionary, clef: String) -> Array[int]:
	var types: Array[int] = []
	for valeur in (entree.get(clef, []) as Array):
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
static func _poser_la_protection(texte: String, types: Array[int], brique: String,
		id_effect: String, id_capacite: String, nom: String, description: String) -> Dictionary:
	# 1. LE DICTIONNAIRE. Le bloc entier est relu puis réécrit dans l'ordre où il était.
	# ⚠️ UNE LISTE VIDE N'ENLÈVE RIEN : la résistance aux armes magiques s'AJOUTE (l'import ne l'avait jamais
	# écrite), là où la protection non magique se DÉPLACE.
	var corrige := texte
	if not types.is_empty():
		var sans := _dictionnaire_sans(texte, types)
		if not bool(sans["ok"]):
			return sans
		corrige = str(sans["texte"])
	# 2. LA BRIQUE, DANS L'EN-TÊTE : juste après la DERNIÈRE ligne `[ext_resource]`, pour que les ressources
	# restent groupées comme Godot les écrit.
	var position := _fin_des_ext_resources(corrige)
	if position < 0:
		return {"ok": false, "texte": texte, "raison": "en-tête introuvable (aucune ligne [ext_resource])"}
	corrige = corrige.substr(0, position) \
		+ "[ext_resource type=\"Resource\" path=\"%s\" id=\"%s\"]\n" % [brique, id_effect] \
		+ corrige.substr(position)
	# 3. LA CAPACITÉ PORTEUSE, juste avant `[resource]` (les sous-ressources se déclarent avant lui).
	# ⚠️⚠️ SANS L'IDENTIFIANT DU SCRIPT DES CAPACITÉS, ON NE POSE RIEN : une ligne `script = ` vide rend la fiche
	# ILLISIBLE (arrivé une fois, sur douze fiches : la lecture de l'en-tête ne connaissait pas la forme `uid=`, et
	# c'est ce garde-fou qui manquait).
	var script_capacite := _script_des_capacites(corrige)
	if script_capacite.is_empty():
		return {"ok": false, "texte": texte, "raison": "aucun ext_resource vers fiche_capacite.gd dans l'en-tête"}
	var bloc := "[sub_resource type=\"Resource\" id=\"%s\"]\n" % id_capacite \
		+ "script = %s\n" % script_capacite \
		+ "nom = \"%s\"\n" % nom \
		+ "description = \"%s\"\n" % description \
		+ "categorie = \"Compétence\"\n" \
		+ "type = 1\n" \
		+ "cost = 0\n" \
		+ "effets = %s([ExtResource(\"%s\")])\n" % [_tableau_des_effets(corrige), id_effect] \
		+ "\n"
	var ancre := _ligne_du_resource(corrige)
	if ancre < 0:
		return {"ok": false, "texte": texte, "raison": "section [resource] introuvable"}
	corrige = corrige.substr(0, ancre) + bloc + corrige.substr(ancre)
	# 4. SON NOM DANS LES CAPACITÉS DU MONSTRE.
	var liste := _ajouter_aux_capacites(corrige, id_capacite)
	if not bool(liste["ok"]):
		return {"ok": false, "texte": texte, "raison": str(liste["raison"])}
	return {"ok": true, "texte": str(liste["texte"]), "raison": ""}


## Remplace la brique « Armes non magiques » de l'en-tête (`id="10_armes_non_magiques"`) par sa jumelle qui NOMME la
## matière. Rend `{ "ok", "texte", "change", "brique_avant", "brique_apres", "raison" }`.
## ⚠️ La brique ne se DEVINE pas à partir de la fiche : son fichier et la matière donnent la clef de BRIQUES_MATERIAUX,
## et une clef absente est un obstacle dit à l'auteur.
static func _changer_la_brique(texte: String, matiere: int) -> Dictionary:
	# ⚠️⚠️ LA BRIQUE SE RECONNAÎT À SON CHEMIN, PAS À SON IDENTIFIANT : celle du Clay Golem, réécrite à la main, porte
	# `id="10_nonmag"` et non `10_armes_non_magiques` (mesuré : la passe la déclarait introuvable). On réécrit donc la
	# ligne **en gardant l'identifiant qu'elle a**.
	var re := RegEx.new()
	re.compile("\\[ext_resource type=\"Resource\" path=\"(res://Resources/Effects/[^\"]*armes_non_magiques[^\"]*\\.tres)\" id=\"([^\"]+)\"\\]")
	var m := re.search(texte)
	if m == null:
		return {"ok": false, "texte": texte, "change": false, "brique_avant": "", "brique_apres": "",
			"raison": "aucune brique d'armes non magiques dans l'en-tête"}
	var avant := m.get_string(1)
	var identifiant := m.get_string(2)
	var clef := "%s|%s" % [avant.get_file(), str(GameConstants.Matiere.find_key(matiere))]
	if not BRIQUES_MATERIAUX.has(clef):
		return {"ok": false, "texte": texte, "change": false, "brique_avant": avant, "brique_apres": "",
			"raison": "aucune brique de matière pour « %s » — SIGNALÉ, non deviné" % clef}
	var apres := str(BRIQUES_MATERIAUX[clef])
	if avant == apres:
		return {"ok": true, "texte": texte, "change": false, "brique_avant": avant, "brique_apres": apres, "raison": ""}
	var neuve := "[ext_resource type=\"Resource\" path=\"%s\" id=\"%s\"]" % [apres, identifiant]
	return {"ok": true,
		"texte": texte.substr(0, m.get_start()) + neuve + texte.substr(m.get_end()),
		"change": true, "brique_avant": avant, "brique_apres": apres, "raison": ""}


## Pose `rarete = N` et/ou `matiere = N` sous le `basic_attack = true` de la SEULE capacité dont le `nom` est donné
## (la comparaison ignore la casse : le compendium écrit « slam », la fiche « Slam »).
## Rend `{ "ok", "texte", "change", "raison" }` — une capacité introuvable est un obstacle, jamais un silence.
## ⭐⭐⭐⭐⭐ LA 4ᵉ PHASE — L'ÉTENDUE (10 janv. 2027, demande de l'auteur : « corriger les erreurs que tu mentionnes »).
## Rend la protection à l'étendue que le COMPENDIUM lui donne quand la fiche en couvre moins.
## ⚠️ LA JUMELLE SE CHERCHE PAR SES PROPRIÉTÉS, PAS DANS UNE TABLE : genre d'effet, cible, catégorie, matière exigée et
## formule identiques, seul l'ENSEMBLE DES TYPES grandit. Aucune jumelle → obstacle dit à l'auteur, jamais deviné.
## ⭐ IDEMPOTENTE PAR CONSTRUCTION : une brique qui couvre déjà les types voulus ne change pas (pas de témoin à
## consulter), et la ligne réécrite garde l'identifiant `ext_resource` qu'elle portait.
## Rend `{ "ok", "texte", "change", "brique_avant", "brique_apres", "raison" }`.
static func _elargir_l_etendue(texte: String, types_voulus: Array[int]) -> Dictionary:
	var rien := {"ok": true, "texte": texte, "change": false, "brique_avant": "", "brique_apres": "", "raison": ""}
	if types_voulus.is_empty():
		return rien
	var re := RegEx.new()
	re.compile("\\[ext_resource type=\"Resource\" path=\"(res://Resources/Effects/[^\"]*armes_non_magiques[^\"]*\\.tres)\" id=\"([^\"]+)\"\\]")
	var m := re.search(texte)
	if m == null:
		return {"ok": false, "texte": texte, "change": false, "brique_avant": "", "brique_apres": "",
			"raison": "aucune brique d'armes non magiques dans l'en-tête"}
	var avant := m.get_string(1)
	var identifiant := m.get_string(2)
	var brique: EffetCapacite = ResourceLoader.load(avant, "", ResourceLoader.CACHE_MODE_IGNORE)
	if brique == null:
		return {"ok": false, "texte": texte, "change": false, "brique_avant": avant, "brique_apres": "",
			"raison": "brique illisible : %s" % avant}
	var couverts: Array[int] = []
	for type_degat in brique.types_degats_proteges:
		couverts.append(int(type_degat))
	couverts.sort()
	var voulus: Array[int] = types_voulus.duplicate()
	voulus.sort()
	if _couvre(couverts, voulus):
		return {"ok": true, "texte": texte, "change": false, "brique_avant": avant, "brique_apres": avant, "raison": ""}
	var apres := ""
	for fichier in DirAccess.get_files_at(DOSSIER_DES_BRIQUES):
		if not fichier.contains("armes_non_magiques") or not fichier.ends_with(".tres"):
			continue
		var candidate: EffetCapacite = ResourceLoader.load("%s/%s" % [DOSSIER_DES_BRIQUES, fichier], "", ResourceLoader.CACHE_MODE_IGNORE)
		if candidate == null:
			continue
		if candidate.type != brique.type or candidate.cible_stat != brique.cible_stat \
				or candidate.rarete != brique.rarete or candidate.matiere_qui_perce != brique.matiere_qui_perce \
				or candidate.formule != brique.formule:
			continue
		var ses_types: Array[int] = []
		for type_degat in candidate.types_degats_proteges:
			ses_types.append(int(type_degat))
		ses_types.sort()
		if ses_types == voulus:
			apres = "%s/%s" % [DOSSIER_DES_BRIQUES, fichier]
			break
	if apres.is_empty():
		return {"ok": false, "texte": texte, "change": false, "brique_avant": avant, "brique_apres": "",
			"raison": "aucune brique pour %s avec les réglages de %s — SIGNALÉ, non deviné" % [
				_noms_des_types(voulus), avant.get_file()]}
	var neuve := "[ext_resource type=\"Resource\" path=\"%s\" id=\"%s\"]" % [apres, identifiant]
	return {"ok": true,
		"texte": texte.substr(0, m.get_start()) + neuve + texte.substr(m.get_end()),
		"change": true, "brique_avant": avant, "brique_apres": apres, "raison": ""}


## Les types protégés COUVRENT-ils tous les types voulus ? (les deux listes sont triées)
static func _couvre(couverts: Array[int], voulus: Array[int]) -> bool:
	for type_degat in voulus:
		if not couverts.has(type_degat):
			return false
	return true


static func _marquer_une_attaque(texte: String, nom_attaque: String, rarete: int, matiere: int) -> Dictionary:
	var lignes := texte.split("\n")
	var debut := -1
	for i in lignes.size():
		var ligne := lignes[i].strip_edges()
		if not ligne.begins_with("nom = \""):
			continue
		if ligne.trim_prefix("nom = \"").trim_suffix("\"").to_lower() == nom_attaque.to_lower():
			debut = i
			break
	if debut < 0:
		return {"ok": false, "texte": texte, "change": false,
			"raison": "aucune capacité nommée « %s »" % nom_attaque}
	# ⚠️ Le bloc s'arrête à la PROCHAINE section (`[…]`) : c'est là, et nulle part ailleurs, que se lisent
	# `basic_attack`, `rarete` et `matiere` de cette capacité.
	var fin := lignes.size()
	for i in range(debut + 1, lignes.size()):
		if lignes[i].begins_with("["):
			fin = i
			break
	var attaque := -1
	var a_deja_rarete := false
	var a_deja_matiere := false
	for i in range(debut + 1, fin):
		var propre := lignes[i].strip_edges()
		if propre == "basic_attack = true":
			attaque = i
		elif propre.begins_with("rarete = "):
			a_deja_rarete = true
		elif propre.begins_with("matiere = "):
			a_deja_matiere = true
	if attaque < 0:
		return {"ok": false, "texte": texte, "change": false,
			"raison": "la capacité « %s » n'est pas une attaque de base (aucun basic_attack)" % nom_attaque}
	var a_ajouter := PackedStringArray()
	if rarete > 0 and not a_deja_rarete:
		a_ajouter.append("rarete = %d" % rarete)
	if matiere > 0 and not a_deja_matiere:
		a_ajouter.append("matiere = %d" % matiere)
	if a_ajouter.is_empty():
		return {"ok": true, "texte": texte, "change": false, "raison": ""}
	var sortie := PackedStringArray()
	for i in lignes.size():
		sortie.append(lignes[i])
		if i == attaque:
			for nouvelle in a_ajouter:
				sortie.append(nouvelle)
	return {"ok": true, "texte": "\n".join(sortie), "change": true, "raison": ""}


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


## Le témoin de LA SECONDE moitié : son dossier à elle, sinon les 125 fiches déjà passées seraient sautées et la
## résistance aux armes magiques ne serait jamais posée (voir les deux constantes de sauvegarde).
static func _deja_traitee_magique(racine: String, fichier: String) -> bool:
	return FileAccess.file_exists("%s/%s/%s" % [DOSSIER_DES_SAUVEGARDES_MAGIQUES, racine, fichier])


## Le témoin de LA TROISIÈME moitié (les matières) : son propre dossier, pour la même raison que les deux autres.
static func _deja_traitee_materiaux(racine: String, fichier: String) -> bool:
	return FileAccess.file_exists("%s/%s/%s" % [DOSSIER_DES_SAUVEGARDES_MATERIAUX, racine, fichier])


## La capacité a-t-elle reçu sa matière (une brique jumelle dans l'en-tête, ou une marque sur une attaque) ?
static func _a_recu_les_materiaux(texte: String) -> bool:
	for valeur in ["_non_argentees", "_non_adamantines", "\nmatiere = "]:
		if texte.contains(valeur):
			return true
	return false


## ⚠️⚠️ LA FICHE PROTÈGE-T-ELLE DÉJÀ DU MAGIQUE ? C'est la SEULE question qui doit empêcher la seconde moitié d'agir,
## et elle ne se pose pas sur « y a-t-il une protection physique » — la réponse serait « oui » pour les 120 fiches que
## la PREMIÈRE moitié vient de protéger, et la Demiliche n'aurait jamais sa résistance (mesuré : c'était mon premier
## garde-fou, et il bloquait tout).
##
## ⭐ CE QUI COMPTE, C'EST LA CATÉGORIE : une protection de catégorie AUCUN (`rarete = 0`) n'annonce rien, donc RIEN ne
## la perce — elle arrête déjà l'arme magique, et il n'y a rien à ajouter. Une protection de niveau COMMUN, elle, est
## franchie par le magique (`rarete_perce`) : c'est justement celle de la première moitié, et c'est celle qu'il faut
## compléter. Le dictionnaire `resistances` de la fiche est dans le premier cas : sans catégorie, il tient devant tout.
static func _protege_deja_des_armes_magiques(fiche: FicheEntite) -> bool:
	for cap in fiche.get_capacites_passives():
		for eff in cap.effets:
			if eff == null or int(eff.rarete) != int(GameConstants.Rarete.AUCUN):
				continue
			if eff.type != GameConstants.Effect.IMMUNITE_TYPE_DEGATS \
					and eff.cible_stat != GameConstants.EffectTarget.RESISTANCE:
				continue
			for type_degat in eff.types_degats_proteges:
				if _est_physique(int(type_degat)):
					return true
	for type_degat in [
		GameConstants.TypeDegats.TRANCHANT, GameConstants.TypeDegats.PERFORANT, GameConstants.TypeDegats.CONTONDANT
	]:
		if int(fiche.resistances.get(int(type_degat), 0)) > 0:
			return true
	return false


static func _est_physique(type_degat: int) -> bool:
	return type_degat == int(GameConstants.TypeDegats.TRANCHANT) \
		or type_degat == int(GameConstants.TypeDegats.PERFORANT) \
		or type_degat == int(GameConstants.TypeDegats.CONTONDANT)


## La capacité de la seconde moitié a-t-elle bien été posée dans ce texte ? (le témoin à écrire ne dépend pas de la
## première moitié : deux corrections, deux témoins)
static func _a_recu_la_resistance_magique(texte: String) -> bool:
	return texte.contains(ID_CAPACITE_MAGIQUE)


static func _sauvegarder(racine: String, fichier: String, contenu: String,
		dossier_des_sauvegardes: String = DOSSIER_DES_SAUVEGARDES) -> bool:
	var dossier := "%s/%s" % [dossier_des_sauvegardes, racine]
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
	lignes.append("  RÉSISTANCES AUX ARMES MAGIQUES posées : %d" % int(rapport.get("resistances_aux_armes_magiques", 0)))
	lignes.append("  PROTECTIONS QUI EXIGENT UNE MATIÈRE : %d" % int(rapport.get("protections_avec_matiere", 0)))
	lignes.append("  ATTAQUES MARQUÉES PAR LEUR MATIÈRE : %d" % int(rapport.get("attaques_de_matiere", 0)))
	lignes.append("  PROTECTIONS ÉLARGIES (le compendium en couvre plus que la fiche) : %d" % int(rapport.get("etendues_elargies", 0)))
	lignes.append("  TEMOINS :")
	for temoin in (rapport["temoins"] as Array):
		lignes.append("    · %s" % temoin)
	if not (rapport.get("temoins_magiques", []) as Array).is_empty():
		lignes.append("  TEMOINS (armes magiques) :")
		for temoin in (rapport["temoins_magiques"] as Array):
			lignes.append("    · %s" % temoin)
	if not (rapport.get("temoins_materiaux", []) as Array).is_empty():
		lignes.append("  TEMOINS (matières) :")
		for temoin in (rapport["temoins_materiaux"] as Array):
			lignes.append("    · %s" % temoin)
	if not (rapport.get("temoins_etendue", []) as Array).is_empty():
		lignes.append("  TEMOINS (étendue) :")
		for temoin in (rapport["temoins_etendue"] as Array):
			lignes.append("    · %s" % temoin)
	var obstacles := rapport["obstacles"] as Array
	if not obstacles.is_empty():
		lignes.append("  ⚠️ OBSTACLES (%d) :" % obstacles.size())
		for element in obstacles:
			lignes.append("    · %s" % element)
	return "\n".join(lignes)
