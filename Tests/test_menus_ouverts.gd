extends Node

## ⭐⭐⭐⭐⭐ LES MENUS OUVERTS (26 déc. 2026) — la réponse aux deux questions de l'auteur sur `Statut` :
##   • « le "jet stat" d'un statut est une string, y a-t-il une raison pour que ce ne soit pas une liste ? » → il n'y
##     avait AUCUNE raison : `Statut.jet_stat` propose maintenant `GameConstants.CARACTERISTIQUES_DE_JET` ;
##   • « comment je rajoute des éléments dans la liste désormais, vu qu'avant c'était des string libres ? » → les champs
##     de TEXTE à menu sont devenus des SUGGESTIONS (`PROPERTY_HINT_ENUM_SUGGESTION`) : le catalogue propose, et le mot
##     neuf s'écrit quand même — dans l'inspecteur de Godot comme dans l'éditeur du jeu (F10, `FormulaireDeRessource`).
##
## ⚠️⚠️ CE QU'ON ÉPROUVE EST LE MÉCANISME, JAMAIS LA DONNÉE : ni combien de familles l'auteur déclare, ni comment il les
## nomme — mais que les mots qu'il déclare SONT proposés, et qu'un mot HORS LISTE passe encore (c'est ce que sa question
## demandait vraiment : le menu ne doit pas enfermer le champ).
##
## ⚠️ Le troisième cas, `EffetCapacite.categories_dispel`, est un TABLEAU : il garde ses cases à cocher (« 4/2:… »), et
## c'est vérifié ici aussi pour que la forme des tableaux n'ait pas bougé avec celle des chaînes.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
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


## LA PROPRIÉTÉ D'UN CHAMP, telle que l'inspecteur et l'éditeur du jeu la reçoivent tous les deux.
func _propriete(fiche: Object, champ: String) -> Dictionary:
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) == champ:
			return propriete
	return {}


## LES MOTS QU'UN CHAMP À MENU PROPOSE, lus sur sa propriété : « 4/2:poison,sleep » pour un tableau, « a,b » pour une
## chaîne. ⚠️ C'est ce que l'auteur voit dans son menu, donc ce que l'essai éprouve.
func _mots_proposes(fiche: Object, champ: String) -> Array[String]:
	var mots: Array[String] = []
	var indice := str(_propriete(fiche, champ).get("hint_string", ""))
	var deux_points := indice.find(":")
	if deux_points >= 0:
		indice = indice.substr(deux_points + 1)
	for mot in indice.split(",", false):
		mots.append(mot)
	return mots


## ==============================================================================
## 1. LE MÉCANISME : UNE CHAÎNE PROPOSE SANS SE FERMER, UN NOMBRE RESTE FERMÉ
## ==============================================================================

func test_une_chaine_a_menu_reste_ouverte_et_un_entier_non() -> void:
	_debut("Une chaîne à menu propose ses mots SANS se fermer — un entier, lui, reste une liste fermée")
	# ⚠️ On interroge la porte elle-même, avec une propriété FABRIQUÉE : c'est le mécanisme, pas un champ du catalogue.
	var chaine := {
		"name": "essai", "type": TYPE_STRING, "hint": PROPERTY_HINT_NONE, "hint_string": ""
	}
	MenusDeLInspecteur.completer_le_menu(chaine, ["alpha", "beta"])
	_egal(chaine["hint"], PROPERTY_HINT_ENUM_SUGGESTION,
		"⭐ Un champ de TEXTE reçoit la liste en SUGGESTION : le mot du catalogue se choisit, le sien s'écrit")
	_egal(str(chaine["hint_string"]), "alpha,beta", "…et la liste est bien celle qu'on lui a donnée")

	# ⚠️ LA FORME FERMÉE EXISTE ENCORE, et elle se demande : un champ qui n'a vraiment pas à sortir de sa liste.
	var fermee := {
		"name": "essai", "type": TYPE_STRING, "hint": PROPERTY_HINT_NONE, "hint_string": ""
	}
	MenusDeLInspecteur.completer_le_menu(fermee, ["alpha", "beta"], false)
	_egal(fermee["hint"], PROPERTY_HINT_ENUM, "…et la forme fermée se demande explicitement")

	# ⚠️ UN NOMBRE N'A PAS DE MOT LIBRE À RECEVOIR : son menu reste une énumération ordinaire.
	var nombre := {
		"name": "essai", "type": TYPE_INT, "hint": PROPERTY_HINT_NONE, "hint_string": ""
	}
	MenusDeLInspecteur.completer_le_menu(nombre, ["un", "deux"])
	_egal(nombre["hint"], PROPERTY_HINT_ENUM, "Un champ de NOMBRE garde sa liste fermée")
	_fin("Une chaîne à menu propose ses mots SANS se fermer — un entier, lui, reste une liste fermée")


## ==============================================================================
## 2. LE JET QUI LIBÈRE UN ÉTAT
## ==============================================================================

func test_le_jet_stat_propose_les_caracteristiques() -> void:
	_debut("`Statut.jet_stat` propose les caractéristiques, et reste ouvert")
	var statut := Statut.new()
	var propriete := _propriete(statut, "jet_stat")
	_verifier(not propriete.is_empty(), "Le champ existe toujours")
	_egal(int(propriete.get("hint", PROPERTY_HINT_NONE)), PROPERTY_HINT_ENUM_SUGGESTION,
		"⭐ Il se CHOISIT dans une liste, et un mot hors liste reste permis")
	_egal(_mots_proposes(statut, "jet_stat"), Array(GameConstants.CARACTERISTIQUES_DE_JET, TYPE_STRING, "", null),
		"…et la liste est celle du catalogue, dans son ordre")

	# ⚠️ Toutes les caractéristiques proposées doivent être des mots que la LECTURE connaît, et le lecteur n'est pas
	# `Statut` mais la FICHE que le jet interroge : `FicheEntite.get_stat_totale` lit son CHAMP de ce nom
	# (« total = mental »), donc un mot sans champ serait une proposition en l'air — et une liste fausse serait
	# invisible en jeu (`_string_vers_effect_target` rend une valeur neutre pour ce qu'elle ignore).
	var lecteur := FicheEntite.new()
	for mot in GameConstants.CARACTERISTIQUES_DE_JET:
		_verifier(GameConstants.CARACTERISTIQUES.has(mot),
			"⭐ « %s » est une VRAIE caractéristique du moteur" % mot)
		_verifier(not _propriete(lecteur, mot).is_empty(),
			"…et la FICHE a bien un champ « %s » à lire" % mot)
	_fin("`Statut.jet_stat` propose les caractéristiques, et reste ouvert")


## ==============================================================================
## 3. LA CATÉGORIE D'UN ÉTAT, ET LA LISTE QUE L'AUTEUR REMPLIT
## ==============================================================================

func test_la_categorie_propose_les_familles_declarees_et_reste_ouverte() -> void:
	_debut("La catégorie d'un état propose le catalogue — les familles déclarées comprises")
	var statut := Statut.new()
	var propriete := _propriete(statut, "categorie")
	_egal(int(propriete.get("hint", PROPERTY_HINT_NONE)), PROPERTY_HINT_ENUM_SUGGESTION,
		"⭐ Le champ propose sans enfermer : c'est ce qui permet d'inventer une famille")
	var proposes := _mots_proposes(statut, "categorie")

	# 1. LES QUATRE GENRES DU CODE : ce qu'un effet BOOST/CURSE/DAMAGE/HEAL donne comme catégorie.
	for mot in GameConstants.get_categories_connues():
		_verifier(proposes.has(str(mot)), "⭐ La catégorie du code « %s » est proposée" % str(mot))
	# 2. ⭐⭐⭐⭐⭐ LES FAMILLES DÉCLARÉES MAIS PAS ENCORE UTILISÉES : c'est la réponse à « comment je rajoute des éléments
	# dans la liste désormais ? ». Le catalogue les porte, donc le menu les propose — même si aucun état ne les écrit.
	for mot in GameConstants.CATEGORIES_DE_LEVEE:
		_verifier(proposes.has(mot), "⭐⭐ La famille déclarée « %s » est proposée" % mot)
	# 3. ET CELLES QUE LES ÉTATS PORTENT DÉJÀ.
	for id in Statuts.get_ids_des_fichiers():
		var autre: Statut = Statuts.get_statut(str(id))
		if autre == null:
			continue
		var categorie: String = autre.categorie.strip_edges()
		if categorie.is_empty():
			continue
		_verifier(proposes.has(categorie), "⭐⭐ La catégorie « %s » de l'état « %s » est proposée" % [categorie, str(id)])

	# ⚠️ AUCUN MOT DEUX FOIS : les trois sources se recoupent (le genre d'un effet, la liste déclarée, les états écrits).
	var vus: Array[String] = []
	for mot in proposes:
		_verifier(not vus.has(mot), "⚠️ « %s » n'est proposé qu'une fois" % mot)
		vus.append(mot)

	# ⚠️ ET LA LEVÉE D'UN EFFET PARLE TOUJOURS LA MÊME LANGUE : c'est un TABLEAU, donc ses cases à cocher.
	var effet := EffetCapacite.new()
	_egal(_mots_proposes(effet, "categories_dispel"),
		Array(Statuts.get_categories_de_levee(), TYPE_STRING, "", null),
		"Les deux champs proposent le même vocabulaire")
	_verifier(
		str(_propriete(effet, "categories_dispel").get("hint_string", "")).begins_with("4/2:"),
		"⚠️ …et un tableau garde sa forme de cases à cocher (« 4/2:… »), pas celle d'une chaîne"
	)
	_fin("La catégorie d'un état propose le catalogue — les familles déclarées comprises")


## ==============================================================================
## 4. L'ÉDITEUR DU JEU (F10) SAIT LE FAIRE AUSSI
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA MÊME LIBERTÉ DANS L'ÉDITEUR DU JEU : il lit `get_property_list()` comme l'inspecteur, donc il reçoit le
## même `hint` — et sans un contrôle pour le mot libre, il serait devenu PLUS STRICT que Godot. C'est ce qu'on mesure :
## la ligne porte une liste ET un champ, et un mot écrit dans le champ arrive dans la fiche.
func test_l_editeur_du_jeu_propose_la_liste_et_accepte_un_mot_libre() -> void:
	_debut("L'éditeur de données (F10) propose la liste ET accepte un mot neuf")
	var statut := Statut.new()
	statut.id = "essai"
	var formulaire := FormulaireDeRessource.new()
	add_child(formulaire)
	formulaire.poser(statut)

	var champ: Variant = formulaire.controles().get("categorie", null)
	_verifier(champ is HBoxContainer, "⭐ Le champ est une liste ET un champ libre, côte à côte")
	if not (champ is HBoxContainer):
		_fin("L'éditeur de données (F10) propose la liste ET accepte un mot neuf")
		return

	var menu: OptionButton = null
	var libre: LineEdit = null
	for enfant in (champ as HBoxContainer).get_children():
		if enfant is OptionButton:
			menu = enfant
		elif enfant is LineEdit:
			libre = enfant
	_verifier(menu != null, "…la liste de choix est là")
	_verifier(libre != null, "…et le champ où écrire un mot neuf aussi")
	if menu == null or libre == null:
		_fin("L'éditeur de données (F10) propose la liste ET accepte un mot neuf")
		return

	var proposes: Array[String] = []
	for i in range(menu.item_count):
		proposes.append(menu.get_item_text(i))
	for mot in GameConstants.CATEGORIES_DE_LEVEE:
		_verifier(proposes.has(mot), "…et elle propose « %s »" % mot)

	# ⚠️ LE GESTE RÉEL DE L'AUTEUR : il tape une famille que le catalogue ne connaît pas encore.
	libre.text = "famille_inventee"
	libre.text_changed.emit("famille_inventee")
	_egal(statut.categorie, "famille_inventee", "Le mot écrit à côté de la liste arrive dans la fiche")

	# ⚠️ ET LE CHAMP SE CHOISIT AUSSI : sélectionner un mot de la liste écrit la même propriété. ⚠️ On passe par
	# `selected`, qui est le geste réel — émettre le signal à la main n'appellerait rien de plus, et ne prouverait
	# pas que la liste est branchée.
	menu.selected = 0
	_verifier(menu.item_count > 0, "…la liste a au moins un mot")
	menu.item_selected.emit(menu.selected)
	_egal(statut.categorie, menu.get_item_text(menu.selected), "Une sélection dans la liste écrit, elle aussi")
	formulaire.queue_free()
	_fin("L'éditeur de données (F10) propose la liste ET accepte un mot neuf")
