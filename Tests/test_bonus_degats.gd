extends Node

## ⭐ LE BONUS AUX DÉGÂTS (d20) : ce qu'une créature ajoute à TOUT ce qu'elle inflige.
##
## Une seule valeur, deux méthodes : le coup d'arme (FicheEntite.attaquer_avec_arme) et les sorts
## (FicheEntite.degats_augmentes, le point de passage que lit combat.gd). C'est ce que ces tests
## verrouillent — et le fait qu'un bonus de CARACTÉRISTIQUES ne le touche pas, puisqu'un bonus aux
## dégâts n'est pas un bonus à tout.
##
## Astuce : les dés de test valent « 1d1 » (un dé à une face), donc déterministes.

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


## Un personnage du d20 : la 3e ÉDITION, celle qui n'ajoute aucun terme de niveau — les totaux
## attendus restent donc ceux du livre. Dextérité 10, pour que le modificateur de l'arme soit 0.
func _creer_perso() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Testeur"
	perso.edition = GameConstants.EditionD20.EDITION_3
	perso.force = 10
	perso.dexterite = 10
	perso.pv_max = 30
	perso.pv_actuels = 30
	perso.classe_armure = 10
	perso.degats = "1d1"
	perso.portee = 1
	return perso


## Une arme déterministe : un dé à une face, caractéristique Dextérité (modificateur 0).
func _creer_arme() -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "Arme de test"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_ability = GameConstants.Abilities.DEXTERITY
	arme.effet_value = "1d1"
	arme.effet_type = GameConstants.TypeDegats.TRANCHANT
	arme.portee = 1
	return arme


## Un effet de renfort ou de malédiction sur une cible : c'est la forme que prennent un état et un
## don (« Bénédiction » sur les dégâts, « +1 partout »).
func _effet(type: GameConstants.Effect, cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible
	effet.formule = formule
	effet.duree_tours = 6
	return effet


## ==============================================================================
## 1. LA VALEUR ELLE-MÊME
## ==============================================================================

func test_le_bonus_est_une_statistique() -> void:
	_debut("Le bonus aux dégâts s'additionne comme une statistique")

	var perso := _creer_perso()
	_egal(perso.get_stat_totale("degats"), 0, "Sans rien, il n'y a aucun bonus")

	# 1. LE CHAMP DE LA FICHE est la base.
	perso.bonus_degats = 2
	_egal(perso.get_stat_totale("degats"), 2, "Le champ de la fiche est la base")

	# 2. LES OBJETS ÉQUIPÉS : l'arme magique qui frappe plus fort.
	var arme := _creer_arme()
	arme.bonus_degats = 1
	perso.equipement[GameConstants.SlotType.MAIN_D] = arme
	_egal(perso.get_stat_totale("degats"), 3, "Une arme magique en ajoute")

	# 3. LES ÉTATS : c'est là qu'une « Bénédiction » le pose.
	perso.ajouter_etat(
		"Bénédiction", _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.DEGATS, "2"), 2, 6
	)
	_egal(perso.get_stat_totale("degats"), 5, "…et une bénédiction aussi")

	# ⚠️ UN BONUS DE CARACTÉRISTIQUES NE LE TOUCHE PAS : « toutes les caractéristiques +1 » ne rend
	# pas les coups plus lourds — sinon la Bénédiction du catalogue en donnerait un par accident.
	perso.ajouter_etat(
		"Renfort", _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ALL_STATS, "1"), 1, 6
	)
	_egal(perso.get_stat_totale("degats"), 5, "« Toutes les caractéristiques » ne le touche pas")
	_egal(perso.get_stat_totale("force"), 11, "…mais elle touche bien la Force")

	# Une MALÉDICTION le retire : même mécanique, dans l'autre sens (sur une fiche neuve, sans
	# bénédiction plus forte qui l'emporterait — voir _gagnant_des_non_cumulables).
	var maudit := _creer_perso()
	maudit.bonus_degats = 3
	maudit.ajouter_etat(
		"Malédiction", _effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.DEGATS, "1"), 1, 6
	)
	_egal(maudit.get_stat_totale("degats"), 2, "Une malédiction retire")

	# Le NOM de la cible : c'est ce que lit une infobulle ou un résumé d'état.
	_egal(
		GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.DEGATS), "dégâts",
		"La cible d'effet se nomme"
	)

	_fin("Le bonus aux dégâts s'additionne comme une statistique")


## ==============================================================================
## 2. LES DEUX MÉTHODES L'EMPORTENT
## ==============================================================================

func test_le_coup_d_arme_et_le_sort() -> void:
	_debut("Le coup d'arme et le sort emportent le même bonus")

	var perso := _creer_perso()
	perso.equipement[GameConstants.SlotType.MAIN_D] = _creer_arme()
	# Arme « 1d1 » + Dextérité 10 (modificateur 0) : un point de dégâts, exactement.
	_egal(int(perso.attaquer_avec_arme().degats), 1, "Sans bonus, l'arme fait ses propres dégâts")

	perso.bonus_degats = 3
	_egal(int(perso.attaquer_avec_arme().degats), 4, "Le bonus s'ajoute au coup d'arme")

	# ⭐ LES DÉGÂTS NATURELS d'un monstre sans arme en profitent aussi.
	var monstre := _creer_perso()
	monstre.bonus_degats = 2
	_egal(int(monstre.attaquer_avec_arme().degats), 3, "Une morsure en profite aussi")

	# ⭐ ET LE SORT PASSE PAR LE MÊME POINT : `degats_augmentes` est ce que lit combat.gd.
	_egal(perso.degats_augmentes(10), 13, "Un sort de 10 dégâts en inflige 13")
	_egal(perso.degats_augmentes(0), 3, "…et il ne rend jamais de dégâts négatifs")
	_egal(_creer_perso().degats_augmentes(5), 5, "Sans bonus, un sort n'est pas touché")

	# La MAIN SECONDAIRE emporte le bonus comme la main forte : c'est le même point de passage.
	var deux_armes := _creer_perso()
	deux_armes.bonus_degats = 2
	var gauche := _creer_arme()
	gauche.emplacement = GameConstants.SlotType.MAIN_G
	deux_armes.equipement[GameConstants.SlotType.MAIN_D] = _creer_arme()
	deux_armes.equipement[GameConstants.SlotType.MAIN_G] = gauche
	_egal(int(deux_armes.attaquer_avec_arme(true).degats), 3, "La main secondaire aussi")

	_fin("Le coup d'arme et le sort emportent le même bonus")


## ==============================================================================
## 3. L'OBJET L'ANNONCE
## ==============================================================================

func test_l_objet_annonce_le_bonus() -> void:
	_debut("Une arme magique annonce ses dégâts dans ses modificateurs")

	var arme := _creer_arme()
	_verifier(
		not arme.get_bonus_texte().contains("Dégâts"),
		"Une arme ordinaire n'annonce rien : « %s »" % arme.get_bonus_texte()
	)
	arme.bonus_degats = 2
	_verifier(
		arme.get_bonus_texte().contains("Dégâts +2"),
		"…et une arme magique l'annonce : « %s »" % arme.get_bonus_texte()
	)

	_fin("Une arme magique annonce ses dégâts dans ses modificateurs")
