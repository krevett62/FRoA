extends Node

## ⭐⭐⭐ CE QUE VAUT UN POUVOIR DU CLASSEUR, ET QUAND IL LE VAUT (14 déc. 2026).
##
## Cette règle vivait dans le journal de combat de l'écran ; elle est descendue dans la couche
## (ReglesD100.effet_du_classeur_s_il_porte), parce qu'un jour un piège qui lit un pouvoir du classeur devra
## lire la même vérité que l'écran. Ce que ces essais éprouvent, c'est le SEUL endroit où elle vit désormais.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : le pouvoir est monté ici, et ses paramètres sont les miens.
## ⚠️ AUCUN DÉ N'EST LANCÉ, ET C'EST LE CŒUR DE LA RÈGLE : elle REÇOIT la résolution déjà obtenue au lieu de
## relancer les dés. Un pouvoir du classeur a deux jets, et les relancer ici donnerait à la cible une seconde
## chance de résister — c'est pourquoi la résolution est FABRIQUÉE dans ces essais, jamais tirée.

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


## Un pouvoir du classeur monté pour l'essai : c'est celui de l'auteur que je MODÈLE, sans jamais le citer.
## ⚠️ `element_de_l_arme` reste faux : l'élément vient alors des paramètres, donc AUCUN équipement n'est
## nécessaire et aucun dé n'est lancé pour le savoir.
func _un_pouvoir_du_classeur(
		type_effet: GameConstants.Effect, cible_effet: GameConstants.EffectTarget
	) -> FicheCapacite:
	var params := ParametresD100.new()
	params.porte_une_valeur = true
	params.type_effet = type_effet
	params.cible_effet = cible_effet
	params.element_de_l_arme = false
	var capacite := FicheCapacite.new()
	capacite.nom = "Pouvoir d'essai"
	capacite.parametres_d100 = params
	return capacite


## Une résolution FABRIQUÉE : c'est ce que les dés auraient donné, et c'est tout ce dont la règle a besoin.
func _une_resolution(issue: ResultatAttaque.Issue, degats: int) -> ResultatAttaque:
	var resultat := ResultatAttaque.new()
	resultat.issue = issue
	resultat.degats = degats
	return resultat


func _un_lanceur() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Le lanceur"
	fiche.pv_max = 20
	fiche.pv_actuels = 20
	return fiche


func _les_regles() -> ReglesD100:
	return ReglesD100.new()


## ==============================================================================
## 1. QUAND LE COUP PORTE
## ==============================================================================

## ⭐ Un pouvoir qui SOIGNE, RENFORCE ou AFFAIBLIT n'écrit aucun effet dans sa fiche : sa valeur vient des
## colonnes de dégâts du classeur, et c'est ici qu'elle devient un effet. On vérifie donc que la VALEUR des dés
## arrive dans l'effet — sans quoi le soin vaudrait zéro — et que le TYPE suit bien le pouvoir.
func test_un_coup_qui_porte_donne_l_effet_du_classeur() -> void:
	_debut("Un coup qui porte donne l'effet du classeur, avec la valeur des dés")

	var regles := _les_regles()
	var pouvoir := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP)
	var params: ParametresD100 = pouvoir.parametres_d100

	var effet := regles.effet_du_classeur_s_il_porte(
		_un_lanceur(), pouvoir, _une_resolution(ResultatAttaque.Issue.TOUCHE, 7)
	)

	_verifier(effet != null, "Un coup qui porte produit un effet")
	if effet == null:
		_fin("Un coup qui porte donne l'effet du classeur, avec la valeur des dés")
		return
	_egal(effet.type, GameConstants.Effect.HEAL, "Le type de l'effet est celui du pouvoir")
	_egal(effet.formule, "7", "…et la valeur des dés y est, telle quelle")
	_egal(effet.type_degats, params.element, "…avec l'élément des paramètres")

	_fin("Un coup qui porte donne l'effet du classeur, avec la valeur des dés")


## ⭐⭐ UN RATÉ NE POSE RIEN : c'est la première moitié de la règle, et elle vient du classeur lui-même (« le
## classeur n'applique son effet que si le coup a VRAIMENT porté »).
func test_un_rate_ne_pose_rien() -> void:
	_debut("Un raté ne pose rien, même avec une belle valeur")

	var effet := _les_regles().effet_du_classeur_s_il_porte(
		_un_lanceur(),
		_un_pouvoir_du_classeur(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR),
		_une_resolution(ResultatAttaque.Issue.RATE, 12)
	)

	_verifier(effet == null, "Un raté ne pose aucun effet, quel que soit le chiffre des colonnes")

	_fin("Un raté ne pose rien, même avec une belle valeur")


## ⭐⭐⭐ L'EFFLEUREMENT, ET C'EST LE PIÈGE DE CETTE RÈGLE : il ne suffit QUE si le pouvoir l'annonce (le bit
## P_HALVED du classeur). Sans cette condition, une malédiction tomberait sur un coup manqué — et c'est
## exactement ce que l'écran protégeait avant que la règle ne descende ici.
func test_un_effleurement_ne_suffit_que_si_le_pouvoir_l_annonce() -> void:
	_debut("Un effleurement ne suffit que si le pouvoir l'annonce")

	var regles := _les_regles()
	var pouvoir := _un_pouvoir_du_classeur(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR)
	var params: ParametresD100 = pouvoir.parametres_d100
	var effleure := _une_resolution(ResultatAttaque.Issue.EFFLEURE, 4)

	params.demi_degats_si_effleure = false
	_verifier(
		regles.effet_du_classeur_s_il_porte(_un_lanceur(), pouvoir, effleure) == null,
		"Sans le bit P_HALVED, un effleurement ne pose rien"
	)

	params.demi_degats_si_effleure = true
	_verifier(
		regles.effet_du_classeur_s_il_porte(_un_lanceur(), pouvoir, effleure) != null,
		"Et avec lui, le même effleurement pose l'effet"
	)

	_fin("Un effleurement ne suffit que si le pouvoir l'annonce")


## ==============================================================================
## 2. QUAND IL N'Y A RIEN À POSER
## ==============================================================================

## ⭐ Un pouvoir SANS valeur (un état infligé, la mort subite, une délivrance, un simple jet) a un travail, mais
## le classeur ne lui donne aucune colonne : sa grandeur n'existe pas, et il n'y a donc rien à poser ici.
func test_un_pouvoir_sans_valeur_ne_pose_rien() -> void:
	_debut("Un pouvoir sans valeur ne pose rien, même s'il touche")

	var pouvoir := _un_pouvoir_du_classeur(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP)
	var params: ParametresD100 = pouvoir.parametres_d100
	params.porte_une_valeur = false

	var effet := _les_regles().effet_du_classeur_s_il_porte(
		_un_lanceur(), pouvoir, _une_resolution(ResultatAttaque.Issue.TOUCHE, 9)
	)

	_verifier(effet == null, "Sans valeur, le pouvoir ne produit aucun effet")

	_fin("Un pouvoir sans valeur ne pose rien, même s'il touche")


## ⭐⭐ ET UNE VALEUR NULLE NON PLUS : le pouvoir porte, mais ses colonnes n'ont rien donné — il n'y a pas de
## « soin de zéro » ni de « malédiction de zéro » à poser. C'est ce que l'écran vérifiait avant de poser.
func test_une_valeur_nulle_ne_pose_rien() -> void:
	_debut("Une valeur nulle ne pose rien")

	var effet := _les_regles().effet_du_classeur_s_il_porte(
		_un_lanceur(),
		_un_pouvoir_du_classeur(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP),
		_une_resolution(ResultatAttaque.Issue.TOUCHE, 0)
	)

	_verifier(effet == null, "Zéro n'est pas un effet : rien n'est posé")

	_fin("Une valeur nulle ne pose rien")
