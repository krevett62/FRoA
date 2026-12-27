extends RefCounted
class_name PvNetteDesMonstres

## LA PASSE DES PV DU BESTIAIRE d20 — « la part de Constitution sort des fiches » (5 janv. 2027, décision de
## l'auteur : « il ne reste plus que les pv à régler pour que les monstres calculent comme tout le monde, et la
## solution est facile : on coche la case utilise la constitution dans la classe monstre et on retire la part de la
## constitution incluse dans les hd de la fiche »).
##
## ⚠️⚠️ CE QU'ELLE RÉPARE : la fiche d'une créature portait ses PV **finaux** du compendium — « 135 (18d10+36) »,
## le 135 écrit dans `pv_max`, la formule dans `hd` — et **la Constitution y était déjà comprise**. Dès que la
## classe MONSTRE coche `pv_bonus_constitution` (elle le fait désormais, comme les autres classes du d20 et comme
## le classeur du compendium, qui l'a toujours cochée), le moteur ajoute cette part À LA LECTURE
## (`FicheEntite.get_pv_de_constitution`) : la même valeur serait alors comptée DEUX fois.
##
## ⭐ LA FORMULE EST CELLE DE LA NEUTRALITÉ : on retire EXACTEMENT ce que le moteur ajoutera, ni plus ni moins.
##     part               = ce que le MOTEUR annonce (`get_pv_de_constitution`, jamais un calcul refait ici — sinon
##                          la passe et le jeu pourraient diverger le jour où la règle change)
##     nouveau pv_max     = pv_max − part
##     nouveau pv_actuels = pv_actuels − part          (une créature pleine reste pleine)
##     nouveau hd         = « NdX+M » privé de la part, LE RESTE DEMEURANT ÉCRIT
## ⭐ RÉSULTAT : AUCUNE créature ne change de PV — on change seulement l'ENDROIT où la Constitution est écrite.
##
## ⚠️⚠️ POURQUOI LA PART RETIRÉE EST CELLE DU **NIVEAU** ET NON CELLE DES **DÉS** : le moteur multiplie la
## Constitution par « le niveau + les dés de vie de la race » (voir `get_pv_de_constitution`), le compendium la
## multiplie par le NOMBRE DE DÉS (« 18d10+36 » = 18 dés × Constitution +2). Or ces deux nombres ne sont PAS égaux :
## sur les 912 fiches du bestiaire qui écrivent un `hd`, **692 ont un nombre de dés différent de leur niveau** —
## l'import a écrit le FACTEUR DE DIFFICULTÉ comme niveau (abjurer 13d8 et niveau 9, archdruid 24d8 et niveau 12,
## ambush_drake 4d6 et niveau 1). Retirer la part des DÉS ferait donc perdre des PV à 692 créatures (jusqu'à −8
## pour l'abjurer) ; retirer la part du NIVEAU les laisse toutes exactement où elles sont, et c'est la règle que
## l'auteur a demandée : « les monstres calculent comme tout le monde ».
##
## ⚠️ ET LE RESTE DU FIXE DEMEURE : « Yeenoghu 24d12+192 » (Constitution +6, niveau 24 ⇒ part 144) devient
## « 24d12+48 » — ses 48 points de robustesse, qui ne sont pas de la Constitution, restent écrits, et l'option
## « tirer les PV des ennemis » continue de donner son total. Le `hd` ne sert QU'À ce tirage (`pv_max`, lui, est ce
## que la fiche joue) : une formule que la passe ne sait pas découper proprement est SIGNALÉE, jamais devinée.
##
## ⚠️ SUBSTITUTION TEXTUELLE, JAMAIS `ResourceSaver` : on remplace LA ligne `pv_max = …`, LA ligne `pv_actuels = …`
## et LA ligne `hd = "…"`, et rien d'autre — donc aucun réglage écrit à la main ne peut bouger (ni les capacités,
## ni les sauvegardes, ni les états). ⚠️ Les lignes ABSENTES sont CRÉÉES : une fiche qui ne les écrit pas porte la
## valeur par défaut (10 PV — les sept créatures à 10 PV du bestiaire, quickling et imp compris), et sans cette
## création leur total MONTERAIT de la part. Chaque fichier réécrit est d'abord copié dans
## `user://test_tmp/avant_pv_nette/`, et une sauvegarde DÉJÀ PRÉSENTE N'EST JAMAIS ÉCRASÉE.
## `appliquer(true)` ne fait que COMPTER : c'est le mode par défaut.

## Les trois bestiaires du d20 (leur `systeme` vaut D20, mesuré : 276 + 461 + 176 fiches, toutes de classe MONSTRE).
## ⚠️ Les bestiaires du d100 (142 fiches) et du SRPG (3) n'y sont pas : leur classe ne porte pas le drapeau, la part
## du moteur y vaut donc 0 et elles ne bougeraient pas d'un point (mesuré).
const RACINES: PackedStringArray = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
	"res://Resources/Monsters/d20_wizardry",
]

## Les sauvegardes, jamais écrasées (voir `_sauvegarder`).
const DOSSIER_DES_SAUVEGARDES: String = "user://test_tmp/avant_pv_nette"


## LE GESTE. `a_blanc` (le défaut) compte sans écrire une seule ligne.
static func appliquer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"lues": 0,
		"a_corriger": 0,
		"ecrites": 0,
		"sauvegardes": 0,
		"lignes_creees": 0,
		"hd_reduits": 0,
		"gares": [],                    # les fiches sans part (Constitution +0 : rien à retirer)
		"impossibles": [],              # pv_max plus petit que la part : on ne touche PAS
		"formules_etrangeres": [],      # un hd que la passe ne sait pas découper
		"temoins": [],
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
			# retirerait une SECONDE fois (mesuré : un abjurer à 66 PV tomberait à 48). La sauvegarde est le seul
			# témoin de l'état d'AVANT : sa présence veut dire « cette fiche est déjà passée », et la passe la
			# laisse alors tranquille. ⭐ Pour la rejouer sur une fiche, il faut effacer SA sauvegarde.
			if _deja_traitee(racine.get_file(), fichier):
				rapport["deja_faites"] = int(rapport.get("deja_faites", 0)) + 1
				continue
			var chemin := "%s/%s" % [racine, fichier]
			var texte := FileAccess.get_file_as_string(chemin)
			if texte.is_empty():
				_obstacle(rapport, "%s/%s : fichier illisible" % [racine.get_file(), fichier])
				continue
			# ⚠️ ON MESURE EN CHARGEANT LA FICHE : c'est le MOTEUR qui dit de combien ses PV bougeraient, jamais un
			# calcul refait ici (sinon la passe et le jeu pourraient diverger le jour où la formule change).
			var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
			if fiche == null:
				_obstacle(rapport, "%s/%s : fiche illisible" % [racine.get_file(), fichier])
				continue
			if fiche.systeme != GameConstants.SystemeRegles.D20:
				continue
			var part := fiche.get_pv_de_constitution()
			if part == 0:
				(rapport["gares"] as Array).append("%s/%s" % [racine.get_file(), fichier])
				continue
			# ⚠️⚠️ LE PLANCHER : si la part dépasse les PV écrits, la fiche ne décrit pas la même chose que le
			# compendium (niveau élevé et petits PV). On SIGNALE au lieu d'écrire un maximum nul, qui la tuerait.
			if fiche.pv_max - part <= 0:
				(rapport["impossibles"] as Array).append("%s/%s : %d PV écrits, part de %d (Constitution %+d, niveau %d)" % [
					racine.get_file(), fichier, fiche.pv_max, part,
					fiche.get_modificateur("constitution"), fiche.level + fiche.get_niveaux_de_race()])
				continue
			rapport["a_corriger"] = int(rapport["a_corriger"]) + 1
			var nouvelle_formule := hd_sans_la_part(fiche.hd, part)
			if nouvelle_formule.is_empty() and not fiche.hd.strip_edges().is_empty():
				_formule_etrangere(rapport, racine.get_file(), fichier, fiche.hd)
			var corrige := texte
			var creees := 0
			# 1. LES DÉS DE VIE (avant les PV : c'est là que la part était écrite).
			if nouvelle_formule != "" and nouvelle_formule != fiche.hd:
				corrige = _remplacer_la_ligne(corrige, "hd = ", "hd = \"%s\"" % nouvelle_formule)
				rapport["hd_reduits"] = int(rapport["hd_reduits"]) + 1
			# 2. LES PV ACTUELS, puis LE MAXIMUM : dans l'ordre où le script les déclare (`hd`, `pv_actuels`,
			# `pv_max`), pour que le fichier reste écrit comme Godot l'écrit lui-même.
			var resultat := _poser_la_ligne(corrige, "pv_actuels = ", "pv_actuels = %d" % maxi(1, fiche.pv_actuels - part), "hd = ")
			corrige = resultat["texte"]
			creees += int(resultat["creee"])
			resultat = _poser_la_ligne(corrige, "pv_max = ", "pv_max = %d" % (fiche.pv_max - part), "pv_actuels = ")
			corrige = resultat["texte"]
			creees += int(resultat["creee"])
			if corrige == texte:
				_obstacle(rapport, "%s/%s : aucune ligne de PV à réécrire" % [racine.get_file(), fichier])
				continue
			rapport["lignes_creees"] = int(rapport["lignes_creees"]) + creees
			if (rapport["temoins"] as Array).size() < 8:
				(rapport["temoins"] as Array).append("%s/%s : %d → %d PV (part %d : Constitution %+d × %d niveaux)%s" % [
					racine.get_file(), fichier, fiche.pv_max, fiche.pv_max - part, part,
					fiche.get_modificateur("constitution"), fiche.level + fiche.get_niveaux_de_race(),
					"" if nouvelle_formule == fiche.hd else ", hd « %s » → « %s »" % [fiche.hd, nouvelle_formule]])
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
	lignes.append("PASSE DES PV DU BESTIAIRE d20%s" % (" (À BLANC — rien n'est écrit)" if a_blanc else ""))
	lignes.append("  fiches lues                   : %d" % int(rapport["lues"]))
	lignes.append("  fiches déjà traitées (sauvegarde présente : laissées TELLES QUELLES) : %d" % int(rapport.get("deja_faites", 0)))
	lignes.append("  fiches à corriger             : %d" % int(rapport["a_corriger"]))
	lignes.append("  fiches réécrites              : %d" % int(rapport["ecrites"]))
	lignes.append("  sauvegardes écrites           : %d" % int(rapport["sauvegardes"]))
	lignes.append("  dont les LIGNES de PV créées (fiche qui ne les écrivait pas) : %d" % int(rapport["lignes_creees"]))
	lignes.append("  dont les DÉS DE VIE réduits   : %d" % int(rapport["hd_reduits"]))
	lignes.append("  fiches que la passe ne touche pas (aucune part de Constitution) : %d" % (rapport["gares"] as Array).size())
	lignes.append("  TEMOINS :")
	for temoin in (rapport["temoins"] as Array):
		lignes.append("    · %s" % temoin)
	if (rapport["temoins"] as Array).size() < int(rapport["a_corriger"]):
		lignes.append("    · … et %d autres" % (int(rapport["a_corriger"]) - (rapport["temoins"] as Array).size()))
	for cle in ["impossibles", "formules_etrangeres", "obstacles"]:
		var liste := rapport[cle] as Array
		if liste.is_empty():
			continue
		lignes.append("  ⚠️ %s (%d) :" % [cle.to_upper(), liste.size()])
		for element in liste:
			lignes.append("    · %s" % element)
	return "\n".join(lignes)


## LA FORMULE PRIVÉE DE LA PART DE CONSTITUTION, LE RESTE DU FIXE DEMEURANT ÉCRIT (« 24d12+192 » et une part de
## 144 donnent « 24d12+48 »).
##
## ⭐⭐ LA MÊME PORTE SERT À L'IMPORT (`monstres_5e_vers_tres.gd`, qui écrit des fiches neuves) : la règle ne vit
## qu'ici, et une seule fois — deux copies divergeraient au premier changement.
##
## Rend :
##   • la formule RÉDUITE quand elle portait la part ;
##   • la formule TELLE QUELLE quand il n'y a rien à en retirer (pas de fixe du tout, ou part nulle) ;
##   • "" quand elle n'est pas découpable : c'est à l'appelant de la SIGNALER, jamais de la deviner.
##
## ⚠️ ON NE TOUCHE QU'UNE FORME SIMPLE — des dés (« 8d10 » ou « d8 », dont le 1 est sous-entendu), puis un fixe
## SIGNÉ optionnel (« 18d10+36 », « 1d4-1 »). Toute autre écriture (plusieurs groupes de dés, un suffixe de dé, un
## multiplicateur) appartient à la donnée de l'auteur, et le `hd` ne sert qu'au tirage des PV.
static func hd_sans_la_part(formule: String, part: int) -> String:
	var texte := formule.strip_edges().replace(" ", "")
	if texte.is_empty():
		return ""
	var position := texte.find("d")
	if position < 0:
		return ""
	var nombre := texte.substr(0, position)
	var des := 1 if nombre.is_empty() else (nombre.to_int() if nombre.is_valid_int() else -1)
	if des < 1:
		return ""
	var suite := texte.substr(position + 1)
	var coupure := -1
	for index in suite.length():
		var caractere := suite[index]
		if caractere == "+" or caractere == "-":
			coupure = index
			break
	var faces := suite if coupure < 0 else suite.substr(0, coupure)
	if faces.is_empty() or not faces.is_valid_int():
		return ""
	var fixe := 0
	if coupure >= 0:
		var queue := suite.substr(coupure)
		if not queue.is_valid_int():
			return ""
		fixe = queue.to_int()
	# ⭐ LA FORMULE EST TOUJOURS `fixe − part`, QUEL QUE SOIT LE SIGNE : c'est elle, et elle seule, qui laisse le
	# tirage des PV donner exactement ce qu'il donnait (le `hd` ne fournit plus la part, le moteur la rajoute). Un
	# fixe qui devient négatif (« 18d8+54 » avec une part de 63 donne « 18d8-9 ») est une écriture que DiceUtils lit
	# très bien — et la valeur reste celle du compendium.
	var reste := fixe - part
	if reste == fixe:
		return formule          # rien à retirer : la formule est rendue telle quelle, espaces compris
	var nouvelle := "%dd%d" % [des, faces.to_int()]
	if reste > 0:
		nouvelle += "+%d" % reste
	elif reste < 0:
		nouvelle += "%d" % reste
	return nouvelle


static func _formule_etrangere(rapport: Dictionary, dossier: String, fichier: String, formule: String) -> void:
	(rapport["formules_etrangeres"] as Array).append("%s/%s : hd « %s » laissé tel quel" % [dossier, fichier, formule])


## Remplace la PREMIÈRE ligne qui commence par `prefixe` (comparaison sur le DÉBUT de ligne, jamais sur son contenu :
## « pv_max » ne doit pas se confondre avec « bonus_pv_max », et la valeur écrite n'a pas à être connue).
static func _remplacer_la_ligne(texte: String, prefixe: String, ligne: String) -> String:
	var lignes := texte.split("\n")
	for index in lignes.size():
		if lignes[index].begins_with(prefixe):
			lignes[index] = ligne
			return "\n".join(lignes)
	return texte


## Écrit la ligne si elle existe, la CRÉE juste après l'ancre sinon (une fiche qui n'écrit pas `pv_max` porte les
## 10 PV du défaut, et sans cette création son total MONTERAIT de la part). Rend `{ texte, creee }`.
static func _poser_la_ligne(texte: String, prefixe: String, ligne: String, ancre: String) -> Dictionary:
	if texte.contains("\n%s" % prefixe) or texte.begins_with(prefixe):
		return {"texte": _remplacer_la_ligne(texte, prefixe, ligne), "creee": 0}
	var lignes := texte.split("\n")
	for index in lignes.size():
		if lignes[index].begins_with(ancre):
			lignes.insert(index + 1, ligne)
			return {"texte": "\n".join(lignes), "creee": 1}
	return {"texte": texte, "creee": 0}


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
