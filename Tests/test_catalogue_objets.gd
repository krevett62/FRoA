extends Node

## ⭐⭐⭐ LE CATALOGUE DES OBJETS PAR IDENTIFIANT — et la question de l'auteur (7 déc. 2026) :
## « je déplace des objets depuis d20_custom vers d20_edited, que se passe-t-il si on a deux fois le même
## nom d'objet dans le catalogue ? Je n'ai pas fait de copie, j'ai déplacé, mais si on fait un nouvel import
## par la suite il recréera les mêmes dans le dossier d20_custom ».
##
## Ce que ces tests défendent, et dans cet ordre :
##   • un identifiant connu répond, un identifiant INCONNU rend null — une table qui se trompe doit le dire
##     au lieu de recevoir un objet au hasard ;
##   • le SYSTÈME tranche entre deux objets qui portent le même identifiant (un « dagger » du d100 ne répond
##     pas à la place de celui du d20) ;
##   • le choix est DÉTERMINISTE : chemins TRIÉS, et à rang égal le dernier l'emporte — donc `d20_edited/`
##     bat `d20_custom/`, c'est-à-dire qu'un objet retouché à la main bat le même objet recréé par un import ;
##   • ⚠️ AUCUN DOUBLON AMBIGU : deux objets du MÊME dossier logique qui partagent un identifiant ne sont plus
##     une question de règle mais un DÉFAUT DE DONNÉES, et ce test refuse de le laisser passer.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## ==============================================================================
## 1. UN IDENTIFIANT RÉPOND, UN INCONNU SE TAIT
## ==============================================================================

## ==============================================================================
## 1 bis. CE QU'ON A SOUS LES YEUX, PAS SEULEMENT L'IDENTIFIANT
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur, 7 déc. 2026 : « je ne peux pas mettre un objet de mon dossier d20_edited, il me
## sort un texte objet introuvable dans le catalogue ». Le dossier n'y était pour rien : ce qu'on écrit à la
## main dans une fiche n'est pas toujours l'identifiant du fichier — c'est souvent le NOM AFFICHÉ qu'on lit
## dans la liste des objets. `CatalogueObjets.trouver` accepte l'identifiant, le chemin ET le nom ; et il
## REFUSE quand deux objets porteraient le même nom au même rang, parce que choisir au hasard serait pire.
func test_trouver_accepte_ce_qu_on_a_sous_les_yeux() -> void:
	_debut("Un objet se trouve par son identifiant, par son chemin, ou par son nom affiché")
	var tous := CatalogueObjets.get_tous()
	_verifier(not tous.is_empty(), "Le catalogue a lu des objets")
	if tous.is_empty():
		_fin("Un objet se trouve par son identifiant, par son chemin, ou par son nom affiché")
		return

	# ⚠️ ON PREND UN OBJET DU CATALOGUE, jamais un identifiant écrit ici : le catalogue est celui de l'auteur,
	# il change — et c'est la TOLÉRANCE qu'on éprouve, pas une entrée. On veut de plus un témoin dont le NOM
	# N'EST PORTÉ QUE PAR LUI, sans quoi l'assertion sur le nom éprouverait une ambiguïté, pas la recherche.
	var compte_noms: Dictionary = {}
	for item in tous:
		var cle := item.get_nom_affiche().to_lower()
		compte_noms[cle] = int(compte_noms.get(cle, 0)) + 1
	var temoin: FicheItem = null
	for item in tous:
		if int(compte_noms.get(item.get_nom_affiche().to_lower(), 0)) == 1:
			temoin = item
			break
	_verifier(temoin != null, "Le catalogue a un objet au nom unique, pour éprouver la recherche par nom")
	if temoin == null:
		_fin("Un objet se trouve par son identifiant, par son chemin, ou par son nom affiché")
		return

	var chemin := CatalogueObjets.get_chemin(temoin.id)
	_egal(CatalogueObjets.trouver(temoin.id), temoin, "L'identifiant exact répond")
	_verifier(not chemin.is_empty(), "Le témoin a un chemin (%s)" % chemin)
	if not chemin.is_empty():
		var par_chemin := CatalogueObjets.trouver(chemin)
		_verifier(
			par_chemin != null and par_chemin.id == temoin.id,
			"Le CHEMIN du fichier répond aussi : %s" % chemin
		)
		var par_fichier := CatalogueObjets.trouver(chemin.get_file())
		_verifier(
			par_fichier != null and par_fichier.id == temoin.id,
			"…et son nom de fichier AVEC l'extension aussi (%s)" % chemin.get_file()
		)
	var par_nom := CatalogueObjets.trouver(temoin.get_nom_affiche().to_upper())
	_verifier(
		par_nom != null and par_nom.id == temoin.id,
		"…et son NOM AFFICHÉ, même écrit autrement (« %s »)" % temoin.get_nom_affiche()
	)

	# ⚠️ LA PRÉMISSE : rien n'est DEVINÉ. Ce qui n'existe pas reste introuvable.
	_egal(CatalogueObjets.trouver("un_objet_qui_n_existe_pas_du_tout"), null, "Un inconnu reste inconnu")
	_egal(CatalogueObjets.trouver(""), null, "Un texte vide ne rend rien")

	_fin("Un objet se trouve par son identifiant, par son chemin, ou par son nom affiché")


func test_un_identifiant_connu_repond() -> void:
	_debut("Le catalogue répond par identifiant, et se tait sur un inconnu")
	var tous := CatalogueObjets.get_tous()
	_verifier(not tous.is_empty(), "Le catalogue a lu des objets")
	print("objets indexés : %d" % tous.size())

	# ⭐ LES OBJETS QUE NOMMENT LES ÉVÉNEMENTS DE ROUTE : si l'un d'eux disparaît du catalogue, une ligne de
	# la table de l'auteur ne donnera plus rien — c'est exactement ce que ce test doit attraper.
	for id in ["potion_of_healing", "alchemist_s_fire_flask", "acid_vial"]:
		var item := CatalogueObjets.get_par_id(id)
		_verifier(item != null, "« %s » se trouve au catalogue" % id)
		if item != null:
			_egal(item.id, id, "…et c'est bien lui qui répond")
			_verifier(not item.get_nom_affiche().is_empty(), "…et il a un nom à montrer")
			print("  %-24s → %s  (%s)" % [
				id, item.get_nom_affiche(), CatalogueObjets.get_chemin(id).trim_prefix("res://")
			])

	# Un identifiant qui n'existe pas : null, et le chemin est vide. Jamais « le premier venu ».
	_egal(CatalogueObjets.get_par_id("objet_qui_n_existe_pas"), null, "Un identifiant inconnu rend null")
	_egal(CatalogueObjets.get_chemin("objet_qui_n_existe_pas"), "", "…et n'a aucun chemin")
	_verifier(not CatalogueObjets.existe("objet_qui_n_existe_pas"), "existe() dit la même chose")
	_egal(CatalogueObjets.get_par_id(""), null, "Un identifiant vide rend null")

	# Le catalogue est trié par nom affiché : c'est ce que lisent les listes.
	var precedent := ""
	var desordre := 0
	for item in tous:
		if item.get_nom_affiche() < precedent:
			desordre += 1
		precedent = item.get_nom_affiche()
	_egal(desordre, 0, "Le catalogue est trié par nom affiché")

	_fin("Le catalogue répond par identifiant, et se tait sur un inconnu")


## ==============================================================================
## 2. LE SYSTÈME TRANCHE, ET LE CHOIX EST DÉTERMINISTE
## ==============================================================================

func test_le_systeme_tranche_et_le_choix_est_deterministe() -> void:
	_debut("Deux objets de même identifiant : le système tranche, et toujours pareil")
	var systeme := int(GameState.systeme_de_regles)
	var doublons := CatalogueObjets.get_doublons()
	print("identifiants portés par plusieurs fichiers : %d" % doublons.size())

	var tranches_par_le_systeme := 0
	for id in doublons:
		var gagnant := CatalogueObjets.get_chemin(id)
		_verifier(not gagnant.is_empty(), "« %s » a un gagnant identifié" % id)
		var systeme_du_gagnant := GameConstants.systeme_du_chemin(gagnant)
		# ⭐ LE GAGNANT EST DU SYSTÈME DE LA PARTIE (ou d'un chemin muet, qui n'appartient à personne) —
		# jamais celui d'un autre système quand un des deux est le sien.
		_verifier(
			systeme_du_gagnant == systeme or systeme_du_gagnant == -1,
			"« %s » : le gagnant appartient au système de la partie (%s)" % [
				id, gagnant.trim_prefix("res://")
			]
		)
		if doublons[id].size() > 1:
			tranches_par_le_systeme += 1
		print("  %-22s → %s" % [id, gagnant.trim_prefix("res://")])
	_verifier(tranches_par_le_systeme > 0, "Le projet a des doublons d'identifiant à trancher")

	# ⭐⭐ DÉTERMINISTE : la règle ne dépend pas de l'ordre du disque. On relit le catalogue deux fois, et le
	# même objet doit répondre — sinon « lequel gagne » changerait d'une machine à l'autre.
	var avant := {}
	for id in doublons:
		avant[id] = CatalogueObjets.get_chemin(id)
	CatalogueObjets.vider_le_cache()
	for id in doublons:
		var apres := CatalogueObjets.get_chemin(id)
		_egal(apres, avant[id], "« %s » répond encore le même fichier après relecture" % id)

	_fin("Deux objets de même identifiant : le système tranche, et toujours pareil")


## ==============================================================================
## 3. AUCUN DOUBLON AMBIGU — LE DÉFAUT DE DONNÉES
## ==============================================================================

## ⚠️⚠️ CE TEST PARLE DU CATALOGUE DE L'AUTEUR, PAS D'UNE RÈGLE DU MOTEUR. Deux objets du même dossier logique
## qui partagent un identifiant ne sont pas départageables : à ce moment-là, c'est le tri alphabétique des
## chemins qui décide — donc un fichier recopié ou mal identifié, et non une intention. Le refus est ici pour
## que cela se voie AVANT la partie, et non au moment où une table cherchera cet identifiant.
func test_aucun_doublon_ambigu() -> void:
	_debut("Aucun doublon d'identifiant ambigu (même système)")
	var ambigus := CatalogueObjets.get_doublons_ambigus()
	for id in ambigus:
		var details := PackedStringArray()
		for chemin in ambigus[id]:
			var item: FicheItem = load(chemin)
			details.append("%s (« %s »)" % [
				str(chemin).trim_prefix("res://"),
				item.get_nom_affiche() if item != null else "?"
			])
		push_error(
			"L'identifiant « %s » est porté par DEUX objets du même système : %s. " % [id, ", ".join(details)]
			+ "Le moteur ne peut pas choisir — donne à l'un des deux son propre identifiant."
		)
	_verifier(
		ambigus.is_empty(),
		"Les identifiants ambigus %s — deux objets du même dossier logique se disputent le même identifiant" % str(ambigus.keys())
	)
	if ambigus.is_empty():
		print("aucun doublon ambigu : chaque identifiant a UN propriétaire par système")
	_fin("Aucun doublon d'identifiant ambigu (même système)")


## ==============================================================================
## 4. UN GAIN QUI PORTE L'OBJET LUI-MÊME, ET NON SON NOM
## ==============================================================================

## ⭐⭐⭐ L'AUTEUR, LA SECONDE FOIS (7 déc. 2026) : « encore une fois mon objet ne passe pas ». Ce n'était pas le
## texte, cette fois : l'inspecteur de Godot accepte qu'on POSE l'objet dans le dictionnaire d'un gain, et le
## `.tres` porte alors `ExtResource("…")` — la valeur n'est plus une chaîne, c'est la RESSOURCE.
##
## Le moteur doit donc accepter LES DEUX, comme le vocabulaire des donjons (« la ressource ELLE-MÊME, ou un
## dictionnaire qui la nomme » — voir CaseDonjon.get_placeable) : c'est le seul vocabulaire du projet où l'on
## puisse poser indifféremment un texte ou un objet, et il doit se comporter pareil dans les deux cas.
func test_un_gain_qui_porte_l_objet_lui_meme_arrive_au_journal() -> void:
	_debut("Un gain qui porte l'OBJET lui-même (et non son nom) est versé comme les autres")
	var tous := CatalogueObjets.get_tous()
	_verifier(not tous.is_empty(), "Le catalogue a lu des objets")
	if tous.is_empty():
		_fin("Un gain qui porte l'OBJET lui-même (et non son nom) est versé comme les autres")
		return

	# ⚠️ L'OBJET VIENT DU CATALOGUE PAR SA LECTURE, jamais d'un identifiant écrit ici : le catalogue est celui
	# de l'auteur et il change. C'est la TOLÉRANCE qu'on éprouve, pas une entrée.
	var temoin: FicheItem = tous[0]

	var retour := {
		"logs": [] as Array[String],
		"ressources": {},
		"objets": [] as Array[FicheItem],
		"or": 0,
	}
	Voyage.appliquer_un_gain([{ "objet": temoin, "formule": "1" }], retour)

	var rendus: Array[FicheItem] = retour["objets"]
	_egal(rendus.size(), 1, "l'objet posé dans le gain est versé")
	if rendus.size() == 1:
		_egal(rendus[0].id, temoin.id, "c'est bien l'objet du gain qui arrive")
	var logs: Array[String] = retour["logs"]
	for phrase in logs:
		_verifier(
			not phrase.contains("ne connaît pas"),
			"le catalogue ne se plaint pas d'un objet qu'on lui a donné : %s" % phrase
		)

	# ⭐ ET LE TEXTE CONTINUE DE MARCHER : les deux formes se valent (voir
	# test_trouver_accepte_ce_qu_on_a_sous_les_yeux).
	var par_texte := {
		"logs": [] as Array[String],
		"ressources": {},
		"objets": [] as Array[FicheItem],
		"or": 0,
	}
	Voyage.appliquer_un_gain([{ "objet": temoin.id, "formule": "1" }], par_texte)
	_egal(
		(par_texte["objets"] as Array[FicheItem]).size(), 1,
		"l'identifiant écrit en toutes lettres continue de verser l'objet"
	)

	_fin("Un gain qui porte l'OBJET lui-même (et non son nom) est versé comme les autres")
