extends RefCounted
class_name CaracteristiquesMaitriseesDesMonstres

## LA PASSE DES SAUVEGARDES DU BESTIAIRE d20 — « champ 0 + la caractéristique maîtrisée » (5 janv. 2027, décision de
## l'auteur : « si tu passes 0 dans les 3 champs avec la maîtrise + la meilleure des 2 stats… tout ce qu'on peut
## déduire du compendium c'est les jets maîtrisés… et comme notre système n'utilise pas les 6 statistiques mais le
## meilleur de deux réparties sur 3 sauvegardes forcément là-dessus on a un écart »).
##
## ⚠️⚠️ CE QU'ELLE RÉPARE : le champ `vigueur` / `reflexe` / `volonte` d'une créature portait le TOTAL de son
## compendium moins la maîtrise, et le moteur le prenait tel quel — c'était la branche `classe == MONSTRE`. Dès que
## cette branche disparaît (une créature se calcule comme un héros), il faut décider d'où vient la part de
## caractéristique : la meilleure des deux, ou celle que le compendium MAÎTRISE ? L'auteur a tranché pour la
## seconde, et c'est `caracteristiques_maitrisees` qui la porte.
##
## ⭐ LA FORMULE EST CELLE DE LA NEUTRALITÉ, comme pour la CA : on écrit l'ÉCART que le moteur ajoutera ensuite.
##   vigueur = ancien jet − (part de la caractéristique maîtrisée + terme d'édition)
## Elle vaut donc **0** toutes les fois où le compendium suit sa propre formule, et garde le petit reste quand il ne
## la suit pas (Imix écrit « Con +13 » là où sa Constitution et sa maîtrise n'en donnent que 12 ⇒ `vigueur = 1`).
##
## ⭐⭐ LA CARACTÉRISTIQUE MAÎTRISÉE SE DÉDUIT DE LA FICHE ELLE-MÊME, sans relire le compendium : l'import a écrit
## `champ = valeur écrite − maîtrise`, et le compendium écrit `valeur = modificateur + maîtrise`. La caractéristique
## qu'il maîtrise est donc **celle dont le modificateur est le plus proche du champ**. Mesuré sur les 501 sauvegardes
## maîtrisées du bestiaire : 481 tombent juste au point près, 20 gardent le petit reste d'un trait ou d'un objet du
## bestiaire (les deux cas sont traités pareil — c'est la plus proche qui gagne).
##
## ⚠️ SUBSTITUTION TEXTUELLE, JAMAIS `ResourceSaver` : on ne touche QUE les quatre lignes concernées, donc aucun
## réglage écrit à la main ne peut bouger (ni les capacités, ni les états, ni la CA). Chaque fichier réécrit est
## d'abord copié dans `user://test_tmp/avant_maitrises_sauvegardes/`, et une sauvegarde DÉJÀ PRÉSENTE N'EST JAMAIS
## ÉCRASÉE. `appliquer(true)` ne fait que COMPTER : c'est le mode par défaut.
##
## ⚠️⚠️ TROIS GARDES : une fiche d'un autre système que le d20 est laissée telle quelle (les nombres du classeur du
## d100 sont des totaux) ; une fiche qui n'est PAS de classe MONSTRE aussi (un héros n'a rien à déduire : sa part
## vient de la meilleure de ses deux caractéristiques) ; et les deux ASSASSINS de `d20_wizardry` sont les essais de
## l'auteur — on n'y touche pas.

## Les trois bestiaires du d20 (mesuré : 276 + 461 + 176 fiches).
const RACINES: PackedStringArray = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
	"res://Resources/Monsters/d20_wizardry",
]

## Les sauvegardes, jamais écrasées (voir `_sauvegarder`).
const DOSSIER_DES_SAUVEGARDES: String = "user://test_tmp/avant_maitrises_sauvegardes"

## ⚠️ LES ESSAIS DE L'AUTEUR : leurs écarts sont CONSENTIS (l'un joue en 3e, l'autre en 4e), on n'y touche pas.
const INTACTES: PackedStringArray = ["assassin3e.tres", "assassin4e.tres"]

## Des valeurs de départ impossibles à atteindre : un modificateur de caractéristique tient dans quelques points.
const DISTANCE_IMPOSSIBLE: int = 1000000
const MODIFICATEUR_IMPOSSIBLE: int = -1000000


## LE GESTE. `a_blanc` (le défaut) compte sans écrire une seule ligne.
static func appliquer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"lues": 0,
		"a_reecrire": 0,
		"ecrites": 0,
		"sauvegardes": 0,
		"champs_vides": 0,        # les lignes RETIRÉES (l'écart tombait à 0)
		"champs_avec_reste": 0,   # les lignes qui gardent une valeur
		"caracteristiques": 0,    # les caractéristiques maîtrisées écrites
		"sauvegardes_maitrisees": 0,
		"proches_a_egalite": [],  # les sauvegardes où les deux caractéristiques étaient à la même distance
		"gares": [],              # rien à écrire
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
			# ⚠️⚠️ LA PASSE N'EST PAS IDEMPOTENTE, ET ELLE EST PIRE QUE LES AUTRES : relancée, elle relirait les
			# champs qu'elle vient d'écrire (qui ne portent plus les jets d'alors) et en déduirait de FAUSSES
			# caractéristiques maîtrisées — elle effacerait ce qu'elle a trouvé. La sauvegarde est le seul témoin de
			# l'état d'AVANT : sa présence veut dire « cette fiche est déjà passée », et la passe la laisse alors
			# tranquille. ⭐ Pour la rejouer sur une fiche, il faut effacer SA sauvegarde.
			if _deja_traitee(racine.get_file(), fichier):
				rapport["deja_faites"] = int(rapport.get("deja_faites", 0)) + 1
				continue
			var chemin := "%s/%s" % [racine, fichier]
			# ⚠️ ON MESURE EN CHARGEANT LA FICHE : c'est le MOTEUR qui dit ce que chaque sauvegarde vaut, jamais un
			# calcul refait ici (sinon la passe et le jeu divergeraient le jour où la formule change).
			var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
			if fiche == null:
				_obstacle(rapport, "%s/%s : fiche illisible" % [racine.get_file(), fichier])
				continue
			if fiche.systeme != GameConstants.SystemeRegles.D20:
				continue
			if fiche.classe != GameConstants.Classes.MONSTRE:
				continue
			if INTACTES.has(fichier):
				(rapport["gares"] as Array).append("%s/%s (essai de l'auteur, laissé tel quel)" % [racine.get_file(), fichier])
				continue
			var texte := FileAccess.get_file_as_string(chemin)
			if texte.is_empty():
				_obstacle(rapport, "%s/%s : fichier illisible" % [racine.get_file(), fichier])
				continue

			# 1. LES JETS D'AUJOURD'HUI, et la caractéristique que chaque sauvegarde maîtrisée doit prendre.
			#
			# ⚠️⚠️ ON NE DEMANDE PAS AU MOTEUR CE QUE LA FICHE JOUAIT HIER — IL EN SERAIT INCAPABLE : la branche
			# `classe == MONSTRE` a déjà disparu de `get_stat_totale`, donc le moteur ajoute DÉJÀ la part de la
			# meilleure des deux caractéristiques, et il rendrait un jet GONFLÉ (c'est le plan « champ 0 + max » que
			# l'auteur n'a pas retenu : mesuré sur 128 fiches, jusqu'à +8). On reconstitue donc le calcul d'AVANT :
			#   • un monstre jouait son champ tel quel (branche MONSTRE d'hier) ;
			#   • le terme de l'édition s'ajoutait par-dessus, comme aujourd'hui.
			# ⭐ Première version de cet outil : elle prenait `get_stat_totale`, et elle « préservait » 644 champs qui
			# n'avaient rien à être préservés — le contrôle de neutralité ne pouvait pas le voir, puisque la cible
			# était fausse dès le départ.
			var jets_avant := {}
			var choisies := {}
			for sauvegarde in GameConstants.SAUVEGARDES:
				var nom_sauvegarde := str(sauvegarde)
				jets_avant[sauvegarde] = int(fiche.get(nom_sauvegarde)) + fiche.get_terme_edition(nom_sauvegarde)
				if (fiche.sauvegardes_maitrisees as Array).has(sauvegarde):
					choisies[sauvegarde] = _caracteristique_la_plus_proche(fiche, nom_sauvegarde, rapport, fichier)
			# 2. ON POSE LA LISTE, PUIS L'ÉCART DE CHAQUE CHAMP (l'écart se calcule avec la part NOUVELLE).
			var liste: Array[String] = _liste_ordonnee(choisies)
			fiche.caracteristiques_maitrisees.assign(liste)
			for sauvegarde in GameConstants.SAUVEGARDES:
				var nom := str(sauvegarde)
				fiche.set(nom, int(jets_avant[nom]) \
						- (fiche.get_part_de_caracteristique_de_sauvegarde(nom) + fiche.get_terme_edition(nom)))
			# 3. LE CONTRÔLE QUI COMPTE : aucun jet ne doit bouger. La fiche est lue comme le jeu la lira.
			var casse := ""
			for sauvegarde in GameConstants.SAUVEGARDES:
				var nom := str(sauvegarde)
				if fiche.get_stat_totale(nom) != int(jets_avant[nom]):
					casse = "%s : %s %d → %d" % [fichier, nom, int(jets_avant[nom]), fiche.get_stat_totale(nom)]
			if not casse.is_empty():
				_obstacle(rapport, "⚠️ LE JET BOUGERAIT — %s" % casse)
				continue

			# 4. LE TEXTE : quatre lignes, et rien d'autre.
			var lignes := texte.split("\n")
			lignes = _poser_liste(lignes, "caracteristiques_maitrisees", liste)
			for sauvegarde in GameConstants.SAUVEGARDES:
				lignes = _poser_nombre(lignes, str(sauvegarde), int(fiche.get(str(sauvegarde))))
			if "\n".join(lignes) == texte:
				(rapport["gares"] as Array).append("%s/%s" % [racine.get_file(), fichier])
				continue
			rapport["a_reecrire"] = int(rapport["a_reecrire"]) + 1
			for sauvegarde in GameConstants.SAUVEGARDES:
				if int(fiche.get(str(sauvegarde))) == 0:
					rapport["champs_vides"] = int(rapport["champs_vides"]) + 1
				else:
					rapport["champs_avec_reste"] = int(rapport["champs_avec_reste"]) + 1
			rapport["caracteristiques"] = int(rapport["caracteristiques"]) + liste.size()
			rapport["sauvegardes_maitrisees"] = int(rapport["sauvegardes_maitrisees"]) \
					+ (fiche.sauvegardes_maitrisees as Array).size()
			if (rapport["exemples"] as Array).size() < 6 and liste.size() > 0:
				(rapport["exemples"] as Array).append("%s/%s : %s, champs [%d, %d, %d]" % [
					racine.get_file(), fichier, str(liste), int(fiche.get("vigueur")),
					int(fiche.get("reflexe")), int(fiche.get("volonte"))])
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
			ecriture.store_string("\n".join(lignes))
			ecriture.close()
			rapport["ecrites"] = int(rapport["ecrites"]) + 1
	return rapport


## Le compte rendu, écrit pour être lu tel quel.
static func resume(rapport: Dictionary, a_blanc: bool) -> String:
	var lignes := PackedStringArray()
	lignes.append("PASSE DES SAUVEGARDES DU BESTIAIRE d20%s" % (" (À BLANC — rien n'est écrit)" if a_blanc else ""))
	lignes.append("  fiches lues                          : %d" % int(rapport["lues"]))
	lignes.append("  fiches déjà traitées (sauvegarde présente : laissées TELLES QUELLES) : %d" % int(rapport.get("deja_faites", 0)))
	lignes.append("  fiches à réécrire                    : %d" % int(rapport["a_reecrire"]))
	lignes.append("  fiches réécrites                     : %d" % int(rapport["ecrites"]))
	lignes.append("  sauvegardes écrites                  : %d" % int(rapport["sauvegardes"]))
	lignes.append("  sauvegardes maîtrisées retrouvées    : %d" % int(rapport["sauvegardes_maitrisees"]))
	lignes.append("  caractéristiques maîtrisées écrites  : %d" % int(rapport["caracteristiques"]))
	lignes.append("  champs mis à ZÉRO (l'écart s'annule) : %d" % int(rapport["champs_vides"]))
	lignes.append("  champs qui gardent un RESTE          : %d" % int(rapport["champs_avec_reste"]))
	for exemple in (rapport["exemples"] as Array):
		lignes.append("    · %s" % exemple)
	var montrees := 0
	for ambigu in (rapport["proches_a_egalite"] as Array):
		if montrees >= 6:
			lignes.append("    ⚠️ … et %d autres sauvegardes où les deux caractéristiques sont à égale distance" % (
				(rapport["proches_a_egalite"] as Array).size() - montrees))
			break
		lignes.append("    ⚠️ les deux caractéristiques à égale distance : %s" % ambigu)
		montrees += 1
	montrees = 0
	for garde in (rapport["gares"] as Array):
		if montrees >= 6:
			lignes.append("    (laissée telle quelle) … et %d autres" % ((rapport["gares"] as Array).size() - montrees))
			break
		lignes.append("    (laissée telle quelle) %s" % garde)
		montrees += 1
	for obstacle in (rapport["obstacles"] as Array):
		lignes.append("  ⚠️ %s" % obstacle)
	return "\n".join(lignes)


## LA CARACTÉRISTIQUE QUE LE COMPENDIUM MAÎTRISE, déduite du champ : l'import a écrit `champ = valeur − maîtrise`, et
## le compendium écrit `valeur = modificateur + maîtrise` ⇒ c'est la caractéristique dont LE MODIFICATEUR EST LE PLUS
## PROCHE DU CHAMP. À égale distance, la plus forte des deux l'emporte (le choix ne déplace rien AUJOURD'HUI : l'écart
## écrit préserve le jet, il ne joue que sur les jours suivants).
static func _caracteristique_la_plus_proche(fiche: FicheEntite, sauvegarde: String, rapport: Dictionary,
		fichier: String) -> String:
	var champ: int = fiche.get(sauvegarde)
	var gagnante := ""
	var meilleure_distance := DISTANCE_IMPOSSIBLE
	var meilleur_modificateur := MODIFICATEUR_IMPOSSIBLE
	var exaequo := false
	for nom in GameConstants.get_caracteristiques_de_sauvegarde(sauvegarde):
		var modificateur: int = fiche.get_modificateur(str(nom))
		var distance: int = absi(modificateur - champ)
		if distance < meilleure_distance or (distance == meilleure_distance and modificateur > meilleur_modificateur):
			exaequo = distance == meilleure_distance
			meilleure_distance = distance
			meilleur_modificateur = modificateur
			gagnante = str(nom)
	if exaequo:
		(rapport["proches_a_egalite"] as Array).append("%s : %s (champ %+d)" % [fichier, sauvegarde, champ])
	return gagnante


## Les caractéristiques retenues, dans l'ordre du catalogue — pour que la ligne écrite soit stable et lisible.
static func _liste_ordonnee(choisies: Dictionary) -> Array[String]:
	var liste: Array[String] = []
	for nom in GameConstants.STATS_SYSTEME_D20:
		if (choisies.values() as Array).has(nom):
			liste.append(str(nom))
	return liste


## Écrit, remplace ou RETIRE la ligne d'un des trois champs. `0` retire la ligne : c'est la valeur par défaut du
## champ, et écrire un défaut le fait mentir le jour où il change.
static func _poser_nombre(lignes: PackedStringArray, nom: String, valeur: int) -> PackedStringArray:
	var prefixe := "%s = " % nom
	for index in lignes.size():
		if lignes[index].begins_with(prefixe):
			if valeur == 0:
				lignes.remove_at(index)
			else:
				lignes[index] = "%s = %d" % [nom, valeur]
			return lignes
	if valeur == 0:
		return lignes
	# La fiche n'écrit pas ce champ : on l'insère à sa place de DÉCLARATION, juste après celui qui le précède.
	for ancre in ["reflexe = ", "volonte = ", "mr = ", "classe_armure = "]:
		for index in lignes.size():
			if lignes[index].begins_with(ancre):
				if ancre == "classe_armure = ":
					lignes.insert(index + 1, "%s = %d" % [nom, valeur])
				else:
					lignes.insert(index, "%s = %d" % [nom, valeur])
				return lignes
	return lignes


## Écrit la ligne de la liste, JUSTE APRÈS `sauvegardes_maitrisees` — elles vont ensemble : une caractéristique
## maîtrisée ne se dit que d'une sauvegarde maîtrisée. ⚠️ Si l'ancre manque, on ne touche à rien : la fiche restera
## telle quelle et le rapport la nommera, plutôt que d'écrire la ligne n'importe où.
static func _poser_liste(lignes: PackedStringArray, nom: String, valeurs: Array[String]) -> PackedStringArray:
	var texte := "%s = []" % nom
	if not valeurs.is_empty():
		var morceaux := PackedStringArray()
		for valeur in valeurs:
			morceaux.append("\"%s\"" % valeur)
		texte = "%s = Array[String]([%s])" % [nom, ", ".join(morceaux)]
	for index in lignes.size():
		if lignes[index].begins_with("%s = " % nom):
			if valeurs.is_empty():
				lignes.remove_at(index)
			else:
				lignes[index] = texte
			return lignes
	if valeurs.is_empty():
		return lignes
	for index in lignes.size():
		if lignes[index].begins_with("sauvegardes_maitrisees = "):
			lignes.insert(index + 1, texte)
			return lignes
	return lignes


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
