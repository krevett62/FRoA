extends Node

## ⭐⭐⭐ APPLIQUER UN EFFET À QUELQU'UN, SANS AUCUN ÉCRAN (14 déc. 2026).
##
## C'est LA règle d'application d'un effet : elle sert déjà les pièges et les placeables, et l'auteur a choisi
## qu'elle devienne la SEULE — l'écran de combat s'en servira. Ce que ces essais éprouvent, c'est justement ce
## que l'écran savait faire et qu'elle ne savait pas encore : un drainage de mana, un coup porté à un pourcentage
## des dégâts d'arme.
##
## ⚠️ AUCUN FICHIER DU CATALOGUE N'EST OUVERT : les fiches et les effets sont montés ici. Et rien n'est sauvé.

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


func _une_fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


func _un_effet(
	type: GameConstants.Effect, cible_stat: GameConstants.EffectTarget, formule: String
) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible_stat
	effet.formule = formule
	return effet


## Applique un effet à une seule cible, comme le ferait un écran : c'est le point d'entrée public du module.
func _appliquer(effet: EffetCapacite, cible: FicheEntite, lanceur: FicheEntite = null) -> Array[String]:
	var seule: Array[FicheEntite] = [cible]
	var un_seul: Array[EffetCapacite] = [effet]
	return ApplicationEffets.appliquer(
		un_seul, seule, GameState.get_regles(),
		false, 0, "", "", GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0,
		lanceur
	)


## ==============================================================================
## 1. UN DRAINAGE DE MANA NE BLESSE PAS
## ==============================================================================

## ⭐⭐⭐ C'EST LE DÉFAUT QUE CETTE BRANCHE CORRIGE : un effet qui visait une RÉSERVE (MP, SP) était traité comme
## un coup, et vidait donc les POINTS DE VIE. On vérifie les trois réserves — celle qui doit baisser, et les deux
## qui ne doivent pas bouger.
func test_un_drainage_de_mana_ne_touche_pas_les_points_de_vie() -> void:
	_debut("Un drainage de mana vide la réserve de mana, et laisse les points de vie tranquilles")

	var victime := _une_fiche("La victime", 30)
	victime.mp_actuels = 12
	victime.sp_actuels = 7

	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.MP, "3"), victime
	)

	_egal(victime.mp_actuels, 9, "Trois points de mana sont partis")
	_egal(victime.pv_actuels, 30, "…et les points de vie n'ont PAS bougé : ce n'est pas un coup")
	_egal(victime.sp_actuels, 7, "…ni la réserve d'endurance")
	_verifier(not phrases.is_empty(), "L'écran saura quoi écrire : la règle a rendu sa phrase")

	_fin("Un drainage de mana vide la réserve de mana, et laisse les points de vie tranquilles")


## ⭐⭐ ET L'ENDURANCE SE DRAINE DE LA MÊME FAÇON, par le même chemin : c'est ce qui prouve que la règle lit bien
## la CIBLE déclarée par l'effet, et non un cas particulier du mana.
func test_un_drainage_d_endurance_touche_l_endurance() -> void:
	_debut("Un drainage d'endurance vide l'endurance, et rien d'autre")

	var victime := _une_fiche("La victime", 30)
	victime.mp_actuels = 12
	victime.sp_actuels = 7

	_appliquer(_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.SP, "4"), victime)

	_egal(victime.sp_actuels, 3, "Quatre points d'endurance sont partis")
	_egal(victime.mp_actuels, 12, "…et le mana n'a pas bougé")
	_egal(victime.pv_actuels, 30, "…ni les points de vie")

	_fin("Un drainage d'endurance vide l'endurance, et rien d'autre")


## ==============================================================================
## 2. LE COUP À POURCENTAGE DES DÉGÂTS D'ARME
## ==============================================================================

## ⭐⭐⭐ ELLE EXIGE UN LANCEUR, ET C'EST TOUT L'INTÉRÊT : une dalle, un autel, un piège n'ont pas d'épée. Ce qu'ils
## faisaient avant que cette branche existe — rien du tout — ils doivent continuer de le faire.
func test_un_coup_d_arme_sans_lanceur_ne_fait_rien() -> void:
	_debut("Un coup à pourcentage d'arme ne fait rien sans lanceur : une dalle n'a pas d'épée")

	var victime := _une_fiche("Le piéton", 30)
	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.WEAPON_DAMAGE, GameConstants.EffectTarget.HP, "100"), victime
	)

	_egal(victime.pv_actuels, 30, "Sans lanceur, aucune arme ne frappe : les PV sont intacts")
	_egal(phrases.size(), 0, "…et la règle n'a rien raconté du tout")

	_fin("Un coup à pourcentage d'arme ne fait rien sans lanceur : une dalle n'a pas d'épée")


## ⭐⭐⭐ ET AVEC UN LANCEUR ARMÉ, IL FRAPPE : c'est la règle de l'écran de combat, mot pour mot — les dégâts de
## l'arme multipliés par le pourcentage de l'effet, puis amortis par les défenses de la victime.
func test_un_coup_d_arme_frappe_avec_un_lanceur() -> void:
	_debut("Un coup à pourcentage d'arme frappe quand un lanceur armé le porte")

	var frappeur := _une_fiche("Le frappeur", 30)
	var arme := FicheItem.new()
	# ⚠️ Une arme ne porte pas de dégâts en propre : ils viennent de qui la tient, et le bonus de l'arme s'y
	# ajoute (voir FicheItem.bonus_degats). C'est par lui que cet essai obtient une frappe.
	arme.bonus_degats = 6
	frappeur.equipement[GameConstants.SlotType.MAIN_D] = arme
	var victime := _une_fiche("La victime", 30)

	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.WEAPON_DAMAGE, GameConstants.EffectTarget.HP, "100"),
		victime, frappeur
	)

	# ⚠️ SI L'ARME DE L'ESSAI NE FAIT AUCUN DÉGÂT, LE TEST LE DIT : sans cela, il passerait au vert pour une
	# mauvaise raison (rien à frapper) et ne prouverait rien de la règle.
	_verifier(
		victime.pv_actuels < 30,
		"L'arme de l'essai doit frapper : PV attendus en baisse, obtenus %d" % victime.pv_actuels
	)
	_verifier(not phrases.is_empty(), "…et la règle a rendu sa phrase")

	_fin("Un coup à pourcentage d'arme frappe quand un lanceur armé le porte")
