extends Node

## ⭐⭐⭐⭐⭐ LE VOCABULAIRE DES TYPES (demande de l'auteur, 25 déc. 2026 : « De la même façon tu pourrais passer la liste
## des types pour les jets de sauvegardes/effets en liste "fixée" pour éviter les erreurs de frappe ? On peut voir la
## liste à deux si tu veux ;) »).
##
## CE QU'IL FAUT GARDER, ET RIEN D'AUTRE : la CONSTANTE (`GameConstants.TYPES_D_EFFET`) et les CINQ menus qui la
## recopient disent la même chose — et la part qui vient du CODE doit rester alignée sur `GameConstants.TypeDegats`,
## parce que c'est le moteur qui écrit ces mots-là tout seul : un « +2 contre le feu » ne trouverait plus un sort de feu
## si les deux listes se désalignaient.
##
## ⭐⭐⭐⭐⭐ LES CINQ CHAMPS QUI PARLENT CETTE LANGUE (le cinquième arrivé le 25 déc. 2026 — remarque de l'auteur : « on
## avait aussi ce champ type dans la définition de classe (de paire avec "bonus sauvegarde contre"), mais pas dans la
## définition de race ») :
##   • `FicheCapacite.types` — les types d'une capacité, dont héritent ses effets ;
##   • `EffetCapacite.types` — ceux d'un effet précis ;
##   • `DefinitionClasse.types_sauvegarde` — contre quoi la CLASSE donne son bonus de sauvegarde ;
##   • `DefinitionRace.types_sauvegarde` — idem, du côté de l'ESPÈCE (le couple est nouveau) ;
##   • `FicheItem.types_sauvegarde` — idem, du côté d'une pièce d'ÉQUIPEMENT.
##
## ⚠️⚠️ LES IDENTIFIANTS D'ÉTATS DU CATALOGUE NE SONT PAS DANS CETTE CONSTANTE, ET CE N'EST PAS UNE PERTE : ils vivent
## dans les DONNÉES (34 aujourd'hui), donc une liste figée serait périmée dès que l'auteur en ajoute un. ⭐⭐⭐⭐⭐ ILS SONT
## POURTANT PROPOSÉS, ET C'EST LE SENS DE CET ESSAI : les cinq `@export_enum` les portent RECOPIÉS, parce que
## l'INSPECTEUR DE GODOT ne lit QUE l'annotation — un menu calculé par la fiche (`_validate_property`) y reste invisible,
## le moteur ne construisant pas d'instance d'un script sans `@tool` (mesuré et documenté le 25 déc. 2026, après le
## signalement de l'auteur : « ils n'apparaissent pas dans l'inspecteur »).
##
## ⚠️⚠️ QUAND CET ESSAI PASSE AU ROUGE APRÈS L'AJOUT D'UN ÉTAT, IL N'Y A RIEN À RÉPARER DEDANS : il faut écrire
## l'identifiant manquant dans les CINQ menus, et c'est tout — l'essai le dit en clair, prêt à coller (voir
## `_reclamer_les_mots_manquants`). C'est le prix de l'inspecteur, et l'auteur l'a accepté.
##
## ⚠️⚠️ ET IL NE JUGE JAMAIS « LE CATALOGUE VIVANT » : d'autres essais du projet FABRIQUENT des états (`fabrique_ronge`,
## `fabrique_resiste`…) qui restent dans le catalogue du processus sans qu'aucun `.tres` ne les porte (voir
## `Tests/test_statuts.gd`). La comparaison se fait donc sur `Statuts.get_ids_des_fichiers()` — les états ÉCRITS, les
## seuls qu'un menu doive proposer. Première version de cet essai : elle comparait à `get_ids()`, et tombait dès que la
## suite avait fabriqué un état avant elle.
##
## ⚠️ AUCUNE VALEUR N'EST RECOPIÉE ICI : les types de dégâts se lisent sur `GameConstants.TypeDegats`, les mots des
## menus sur les fiches elles-mêmes (`hint_string`), et les états témoins dans le catalogue.

var echecs: Array[String] = []


## ==============================================================================
## 1. LES MOTS QUE LE MOTEUR PRODUIT LUI-MÊME
## ==============================================================================

func test_la_liste_dit_ce_que_le_moteur_produit() -> void:
	_debut("Chaque type de dégâts est proposé, et la liste n'invente rien")
	var mots_de_degats: Array[String] = []
	for nom in GameConstants.TypeDegats.keys():
		mots_de_degats.append(str(nom).to_lower())
	# ⚠️ « AUCUN » N'EST PAS UN TYPE : `ReglesCombat.types_de_l_effet` l'écarte (sinon tous les sorts sans élément se
	# ressembleraient), et le proposer ferait écrire un mot qui ne correspond à rien.
	for mot in mots_de_degats:
		if mot == "aucun":
			_verifier(
				not GameConstants.TYPES_D_EFFET.has(mot),
				"« aucun » n'est PAS proposé : ce n'est pas un type"
			)
			continue
		_verifier(
			GameConstants.TYPES_D_EFFET.has(mot),
			"Le type de dégâts « %s » est proposé" % mot
		)
	# ⭐ ET LES DEUX MOTS DE CATÉGORIE, que le moteur pose lui-même selon la catégorie de la capacité d'origine.
	for mot in ["spell", "objet"]:
		_verifier(GameConstants.TYPES_D_EFFET.has(mot), "Le mot de catégorie « %s » est proposé" % mot)
	# ⚠️ ET RIEN DE PLUS : chaque mot de la liste est un type de dégâts, ou l'un des deux mots de catégorie. C'est ce
	# qui empêche la liste de se remplir d'étiquettes qu'aucun moteur ne produit.
	for mot in GameConstants.TYPES_D_EFFET:
		_verifier(
			mots_de_degats.has(mot) or mot in ["spell", "objet"],
			"Le mot « %s » est un type de dégâts connu ou un mot de catégorie" % mot
		)
	_fin("Chaque type de dégâts est proposé, et la liste n'invente rien")


## ==============================================================================
## 2. LES CINQ CHAMPS QUI PORTENT CE VOCABULAIRE — CE QUE LIT L'INSPECTEUR
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'ACCORD À TENIR EST CELUI-LÀ : les cinq champs annoncent le MÊME menu, dans le MÊME ordre, à l'inspecteur de
## Godot — c'est-à-dire la liste du moteur PUIS celle du catalogue. ⚠️ C'est ce que l'auteur voit dans son menu
## déroulant, et c'est donc ce que cet essai éprouve, champ par champ.
func test_les_cinq_menus_proposent_le_meme_vocabulaire() -> void:
	_debut("Les cinq champs qui parlent cette langue proposent le vocabulaire du catalogue")
	var attendu := Statuts.get_vocabulaire_des_types_d_effet()
	for champ in _champs_a_menu():
		var fiche: Resource = champ[0]
		var nom: String = champ[1]
		var ou := _nom_du_champ(fiche, nom)
		var propose := _vocabulaire_propose(fiche, nom)
		_egal(
			propose, attendu,
			"⭐⭐⭐ %s propose les mots du moteur PUIS ceux des états du catalogue" % ou
		)
		_reclamer_les_mots_manquants(ou, propose, attendu)
	# ⚠️ DEUX VOCABULAIRES VOISINS, JAMAIS CONFONDUS : un effet porte aussi ses familles d'ARMES, et ce sont celles de
	# `CATEGORIES_D20` — pas la même liste, et pas la même question.
	_egal(
		_vocabulaire_propose(EffetCapacite.new(), "categories"), GameConstants.CATEGORIES_D20,
		"…et ses familles d'armes restent celles de CATEGORIES_D20"
	)
	_fin("Les cinq champs qui parlent cette langue proposent le vocabulaire du catalogue")


## ==============================================================================
## 3. LES MOTS QUI VIENNENT DES DONNÉES : PROPOSÉS, ET LUS
## ==============================================================================

## ⚠️⚠️ C'EST LA RAISON D'ÊTRE DE LA RECOPIE (question de l'auteur, 25 déc. 2026 : « on ne peut pas faire ça comme les
## types d'armes? […] l'édition dans l'inspecteur est impossible pour certains types du coup (pas de statuts) »). Un
## identifiant d'état est une DONNÉE : l'annotation ne peut pas la lire, et l'inspecteur ne lit QU'ELLE — alors on
## l'écrit dans le menu, à la main, et l'état du catalogue se propose comme les autres mots.
##
## ⭐ On éprouve donc les DEUX MOITIÉS d'un même mot : il est PROPOSÉ par le menu, puis le moteur le LIT quand il est
## rangé sur un effet. ⚠️ Aucun identifiant n'est écrit en dur : on prend le premier ÉTAT ÉCRIT du catalogue (jamais un
## état qu'un autre essai a fabriqué — voir l'en-tête).
func test_un_identifiant_d_etat_est_propose_et_se_range() -> void:
	var titre := "Un identifiant d'état du catalogue est PROPOSÉ par le menu, et se range tel quel"
	_debut(titre)
	var identifiants := Statuts.get_ids_des_fichiers()
	_verifier(not identifiants.is_empty(), "⭐ Le catalogue écrit porte des états")
	if identifiants.is_empty():
		_fin(titre)
		return
	var statut := str(identifiants[0])
	_verifier(
		_vocabulaire_propose(EffetCapacite.new(), "types").has(statut),
		"⭐⭐⭐ L'inspecteur propose « %s » : c'est ce que l'annotation seule ne savait pas faire" % statut
	)
	var effet := EffetCapacite.new()
	effet.types = [statut] as Array[String]
	_egal(effet.types, [statut] as Array[String], "Le mot se range tel quel : rien ne le refuse")
	_verifier(
		ReglesCombat.types_de_l_effet(effet).has(statut.to_lower()),
		"…et le moteur le lit parmi les types de cet effet (c'est ainsi qu'un bonus de sauvegarde le retrouve)"
	)
	_fin(titre)


## ==============================================================================
## 4. LE MENU DES DEUX MOITIÉS À L'ÉCRAN DE L'ÉDITEUR, ET SON TITRE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE MENU COMPLET, DEMANDÉ EN DEUX TEMPS (25 déc. 2026) : « Oui, menu dynamique dans l'éditeur », « ici ça
## combine les 2 listes (types de dégâts et statuts) », « je suppose qu'on liste en premier types de dégats, puis
## statuts » — puis, devant l'insuffisance de l'inspecteur : « on ne peut pas faire ça comme les types d'armes? […]
## en l'état actuel, l'édition dans l'inspecteur est impossible pour certains types du coup (pas de statuts) ».
##
## ⚠️⚠️ LES DEUX SURFACES, ET L'ACCORD QU'IL FAUT TENIR : l'INSPECTEUR DE GODOT et l'ÉDITEUR DE DONNÉES lisent le
## MÊME `hint_string` — celui de l'annotation, où les deux moitiés sont recopiées —, donc les deux montrent la même
## liste, dans le même ordre (ce que l'essai nº 2 vérifie). Reste à l'ÉCRAN une chose que l'inspecteur ne sait pas faire
## pour soixante cases : poser un TITRE entre les deux moitiés. C'est ce qui est mesuré ici.
##
## ⭐⭐⭐⭐⭐ ET LE TITRE N'EST PAS PILOTÉ PAR UNE LISTE DE CHAMPS (25 déc. 2026, devant la remarque de l'auteur : « ça
## ferait deux listes de plus à maintenir et éprouver dans le test ») : l'éditeur reconnaît un menu à deux moitiés SUR CE
## QU'IL PROPOSE — il commence par les mots du moteur, dans l'ordre de la constante. ⚠️ On éprouve donc aussi le CONTRAIRE :
## un menu qui ne commence pas par eux (les familles d'armes) ne doit être coupé par AUCUN titre.
func test_l_editeur_separe_les_deux_moities_et_seulement_elles() -> void:
	var titre := "L'éditeur pose le titre entre les deux moitiés, et seulement là"
	_debut(titre)

	# 1. UN CHAMP DE CHAQUE FAMILLE DE NOM (`types`, `types_sauvegarde`) : les cases à cocher, dans l'ordre, et le titre
	#    posé juste après les mots du moteur.
	for champ in [[EffetCapacite.new(), "types"], [DefinitionRace.new(), "types_sauvegarde"]]:
		var fiche: Resource = champ[0]
		var nom: String = champ[1]
		var ou := _nom_du_champ(fiche, nom)
		var cases := _cases_du_champ(fiche, nom)
		_verifier(bool(cases["cadre"]), "⭐⭐ %s se monte en cases à cocher" % ou)
		_egal(cases["mots"], Statuts.get_vocabulaire_des_types_d_effet(),
			"⭐⭐⭐ %s montre exactement le vocabulaire du catalogue, dans l'ordre" % ou)
		_egal(
			int(cases["rang_du_titre"]), GameConstants.TYPES_D_EFFET.size(),
			"⭐⭐⭐ Le titre « %s » se pose JUSTE APRÈS les mots du moteur, dans %s"
				% [FormulaireDeRessource.TITRE_DES_MOTS_DU_CATALOGUE, ou]
		)
		# ⚠️ LE CONTRÔLE QUI VAUT POUR TOUTE LA LISTE : aucun mot deux fois. Les deux moitiés se croisent pour de vrai
		# (« poison » est un type de dégâts ET un état), et deux cases pour un même mot se contrediraient à l'écran —
		# l'une cochée, l'autre non — alors qu'elles écrivent la même valeur.
		_verifier(
			_doublons(cases["mots"]).is_empty(),
			"Aucun mot n'est proposé deux fois dans %s : %s" % [ou, str(_doublons(cases["mots"]))]
		)

	# 2. LE CONTRAIRE : les familles d'armes ne parlent pas cette langue (elles commencent par « épée »), donc leur menu
	#    est fait d'UNE moitié, et un titre au milieu d'elles serait faux.
	var familles := _cases_du_champ(EffetCapacite.new(), "categories")
	_egal(familles["mots"], GameConstants.CATEGORIES_D20, "⭐ Les familles d'armes se montrent en cases, elles aussi")
	_egal(
		int(familles["rang_du_titre"]), -1,
		"⭐⭐ Aucun titre ne coupe un menu qui ne réunit pas les deux moitiés"
	)
	_fin(titre)


## ==============================================================================
## LES OUTILS DE CET ESSAI
## ==============================================================================

## LES CINQ CHAMPS QUI PORTENT LE VOCABULAIRE, avec la fiche qui les porte. ⭐ C'est la SEULE liste que cet essai tienne :
## un sixième champ s'ajoute ici, et il est éprouvé comme les autres (menu complet, ordre, titre à l'écran).
func _champs_a_menu() -> Array:
	return [
		[FicheCapacite.new(), "types"],
		[EffetCapacite.new(), "types"],
		[DefinitionClasse.new(), "types_sauvegarde"],
		[DefinitionRace.new(), "types_sauvegarde"],
		[FicheItem.new(), "types_sauvegarde"],
	]


## Le nom lisible d'un champ d'essai (« fiche_capacite.gd.types ») : dans un rapport, c'est ce qui dit OÙ regarder.
func _nom_du_champ(fiche: Resource, champ: String) -> String:
	# ⚠️ `get_script()` REND UN Variant : le type s'écrit donc à la main, sans quoi l'avertissement d'inférence
	# (traité en erreur dans ce projet) arrête l'analyse du fichier.
	var script: Script = fiche.get_script()
	var fichier := "?"
	if script != null:
		fichier = str(script.resource_path).get_file()
	return "%s.%s" % [fichier, champ]


## LES MOTS QU'UN CHAMP À MENU PROPOSE, lus sur la fiche elle-même : son `hint_string` porte « 4/2:tranchant,feu » — le
## type des éléments, puis les mots. ⚠️ C'est ce que l'auteur voit dans son menu déroulant, donc ce que l'essai éprouve.
func _vocabulaire_propose(fiche: Object, champ: String) -> Array[String]:
	var mots: Array[String] = []
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) != champ:
			continue
		var indice := str(propriete["hint_string"])
		var deux_points := indice.find(":")
		if deux_points >= 0:
			indice = indice.substr(deux_points + 1)
		for mot in indice.split(",", false):
			mots.append(mot)
		return mots
	return mots


## ⚠️⚠️ QUAND UN MENU NE PORTE PAS TOUT LE VOCABULAIRE, L'ESSAI DIT QUOI ÉCRIRE : le seul renseignement utile est le mot
## manquant, et il n'y a rien à réparer dans cet essai (voir l'en-tête). On rend donc les mots PRÊTS À COLLER dans
## l'annotation du champ, guillemets et virgule compris.
func _reclamer_les_mots_manquants(ou: String, obtenu: Array[String], attendu: Array[String]) -> void:
	var manquants := PackedStringArray()
	for mot in attendu:
		if not obtenu.has(mot):
			manquants.append("\"%s\"," % mot)
	if manquants.is_empty():
		return
	push_error(
		"⭐⭐ À COLLER DANS L'ANNOTATION DU CHAMP %s : %s — l'inspecteur ne lit que l'annotation, et il manque %d mot(s)"
			% [ou, " ".join(manquants), manquants.size()]
	)


## LE FORMULAIRE DE L'ÉDITEUR POUR UN CHAMP : ses cases à cocher telles que l'écran les pose, et le rang du titre qui
## sépare les deux moitiés (-1 quand il n'y en a pas). ⭐ On lit le contrôle, puis on libère le formulaire : ce qui est
## rendu, ce sont les mots, pas l'écran.
func _cases_du_champ(fiche: Resource, champ: String) -> Dictionary:
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(fiche)
	var resultat := { "cadre": false, "mots": [] as Array[String], "rang_du_titre": -1 }
	var controle: Variant = formulaire.controles().get(champ, null)
	if controle is VBoxContainer:
		resultat["cadre"] = true
		var mots: Array[String] = []
		var rang_du_titre := -1
		for enfant in (controle as VBoxContainer).get_children():
			if enfant is CheckBox:
				mots.append((enfant as CheckBox).text)
			elif enfant is Label and rang_du_titre < 0:
				rang_du_titre = mots.size()
		resultat["mots"] = mots
		resultat["rang_du_titre"] = rang_du_titre
	formulaire.free()
	return resultat


func _doublons(mots: Array) -> Array[String]:
	var comptes: Dictionary = {}
	for mot in mots:
		comptes[mot] = int(comptes.get(mot, 0)) + 1
	var doubles: Array[String] = []
	for mot in comptes.keys():
		if int(comptes[mot]) > 1:
			doubles.append(str(mot))
	return doubles


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET : un fichier qui pose un autre système et se fait interrompre par
	# une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
