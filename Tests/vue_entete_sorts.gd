extends Control

## LE HARNAIS DE L'EN-TÊTE DES SORTS — pour VOIR, sur la vraie fiche, la ligne que le personnage lit
## en tête de son onglet « Sorts & Pouvoirs » : son attaque magique et son DD.
##
## ⭐ Il ouvre la fiche d'un LANCEUR et bascule sur le troisième onglet : c'est la seule façon de
## vérifier à l'œil que la ligne tient dans la largeur de l'onglet et qu'elle se lit bien, au-dessus
## d'une vraie liste de sorts.
##
## ⚠️ `CARACTERISTIQUE` est ce que la CLASSE doit porter (`caracteristique_incantation`). Elle est
## posée ici parce que les classes du catalogue ne la déclarent PAS encore : la mettre à `NONE` (sa
## valeur par défaut) montre la fiche telle qu'elle est aujourd'hui — « Attaque magique +2 »,
## « DD = 10 » —, et c'est ce que verrait un lanceur tant que sa classe reste muette.

const CHEMIN_FICHE := "res://Scenes/Hub/popup_fiche_perso.tscn"
const CLASSE := GameConstants.Classes.MAGE
const CARACTERISTIQUE := GameConstants.Abilities.INTELLIGENCE


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais en-tête des sorts"

	var perso := _un_lanceur()
	GameState.guilde_personnages.append(perso)
	var equipe := GameState.creer_equipe("Les Lanceurs")
	GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)

	var fiche: PopupFichePerso = (load(CHEMIN_FICHE) as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(perso)
	var bouton: Button = fiche.find_child("BtnOngletEtats", true, false)
	if bouton != null:
		bouton.pressed.emit()


func _un_lanceur() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Sylvain"
	perso.classe = CLASSE
	perso.level = 5
	perso.pv_max = 24
	perso.pv_actuels = 24
	perso.intelligence = 16
	perso.constitution = 14
	perso.mp_max = 30

	# ⭐ La caractéristique d'incantation de la CLASSE : c'est elle que la ligne lit (le général).
	var def_classe := perso.get_definition_classe()
	if def_classe != null and CARACTERISTIQUE != GameConstants.Abilities.NONE:
		def_classe.caracteristique_incantation = CARACTERISTIQUE

	# ⭐⭐⭐ LES EMPLACEMENTS (8 déc. 2026) : la nouvelle ligne de l'en-tête les lit, donc le lanceur du
	# harnais doit en AVOIR. Un vrai personnage les reçoit de sa classe à la création
	# (FicheEntite.appliquer_definition_classe) ; cette fiche-ci est fabriquée à la main et ne passe pas
	# par là. ⚠️ On les LIT dans la classe — une table ou la formule d'emplacements de l'auteur — et on
	# en dépense deux, pour que l'écran montre la différence : « N1 : 3/4 · N2 : 1/2 ».
	perso.spell_slots_max = def_classe.get_emplacements(perso.level)
	perso.spell_slots_actuels = perso.spell_slots_max.duplicate()
	for niveau in range(perso.spell_slots_actuels.size()):
		perso.spell_slots_actuels[niveau] = perso.get_slots_max(niveau + 1)
	if perso.spell_slots_actuels.size() >= 2:
		perso.spell_slots_actuels[0] = maxi(0, perso.spell_slots_actuels[0] - 1)
		perso.spell_slots_actuels[1] = maxi(0, perso.spell_slots_actuels[1] - 1)

	# Trois sorts, dont un à jet d'attaque et un sans emplacement : de quoi voir l'en-tête au-dessus
	# d'une vraie liste, avec ses deux sections.
	# ⭐ ET CHACUN SA DESCRIPTION : c'est elle qui s'ouvre en info-bulle quand on survole le nom — le
	# trait sous le nom est ce qui l'annonce.
	# ⚠️ LA PREMIÈRE EST EXPRÈS LONGUE ET D'UNE SEULE PHRASE, comme celles du compendium : c'est le
	# cas qui sortait de l'écran, et c'est donc celui qu'il faut regarder (voir
	# GameConstants.LARGEUR_INFO_BULLE). La troisième porte des crochets, pour voir ce qu'ils
	# deviennent dans une bulle.
	perso.grimoire_sorts.append(_un_sort(
		"Missile magique",
		1,
		"Trois fléchettes de \"force\" pure frappent sans jamais manquer leur cible, chacune infligeant "
		+ "1d4+1 points de dégâts de force à la créature visée, ou à une créature adjacente si tu le "
		+ "décides au moment du lancement."
	))
	perso.grimoire_sorts.append(_un_sort(
		"Trait de feu", 1, "Un éclair de feu jaillit du bout des doigts : 1d6 dégâts de feu par niveau du lanceur, à 36 m."
	))
	perso.grimoire_sorts.append(_un_sort(
		"Illumination", 0, "Éclaire comme une torche. Durée : 1 heure [1d4 tours]."
	))

	# ⭐⭐ ET LES DEUX MARQUES DE PRÉPARATION, SUR LA VRAIE FICHE (auteur, 10 déc. 2026) : « † » devant un sort
	# préparé, « › » devant celui qui attend le prochain repos, avec la légende sous les emplacements. Elles
	# s'ajoutent ici parce que c'est CET onglet qu'elles habitent — et parce que c'est en le regardant qu'on juge
	# si la marque se lit (voir PopupFichePerso.MARQUE_PREPARE, et le harnais des candidats
	# Tests/vue_marques_de_sorts.tscn pour le choix des glyphes).
	perso.memorisation_requise = true
	perso.sorts_memorises.append(perso.grimoire_sorts[0])
	perso.memoriser(perso.grimoire_sorts[1])
	return perso


func _un_sort(nom: String, niveau: int, description: String = "") -> FicheCapacite:
	var sort := FicheCapacite.new()
	sort.nom = nom
	sort.niveau_slot = niveau
	sort.cost = GameConstants.AbilityCost.SLOT if niveau > 0 else GameConstants.AbilityCost.ATWILL
	sort.is_spell_attack = true
	sort.description = description
	return sort