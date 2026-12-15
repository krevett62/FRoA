extends Node

## ⭐⭐⭐ LE TYPE DE DÉGÂTS D'UN POUVOIR, LU SUR SA FICHE (15 déc. 2026).
##
## Écrit pour un plantage vu par l'auteur en plein essai tactique : l'écran cherchait `cap.type_degat`, une
## propriété qui n'existe sur AUCUNE fiche — « Invalid access to property or key 'type_degat' on a base object of
## type 'Resource (FicheCapacite)' ». Le type de dégâts d'un pouvoir ne vit pas au même endroit selon le système,
## et il fallait un lecteur pour le dire UNE fois (voir FicheCapacite.get_element_declare et
## ChoixDesPouvoirs.resiste_un_allie, qui s'en sert pour ne pas compter un allié résistant contre son camp).
##
## ⚠️⚠️ CE QUE CET ESSAI DÉFEND PAR-DESSUS TOUT, C'EST LE PROMIS DE LA FONCTION : elle LIT, elle ne TIRE JAMAIS.
## Le chemin tentant — passer par les règles du d100 (`element_effectif`) — répond la même chose, mais il appelle
## `attaquer_avec_arme()` quand le pouvoir porte l'élément de l'arme, et CETTE fonction lance les dés de dégâts.
## Une décision qui n'est pas un coup (l'IA qui cherche où poser sa zone) décalerait alors toute la suite des
## tirages. C'est éprouvé ici par la GRAINE : le même hasard, avant et après la lecture, doit donner le même dé.
##
## ⚠️ IL MONTE SES PROPRES POUVOIRS ET SA PROPRE ARME : il n'ouvre aucun .tres de l'auteur, et les éléments qu'il
## écrit (FEU, PERFORANT, ACIDE) sont des valeurs de l'énuméré du moteur, pas des données réglables.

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


## Une arme de l'essai, avec un VRAI jet de dés : sans formule, un appel à `attaquer_avec_arme()` ne consommerait
## peut-être aucun dé, et l'essai de la graine ne prouverait plus rien.
func _une_arme(element: GameConstants.TypeDegats) -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "Arme de l'essai"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_value = "2d6"
	arme.effet_type = element
	arme.portee = 1
	return arme


## Un porteur de l'essai, armé ou non.
func _un_porteur(arme: FicheItem = null) -> FicheEntite:
	var porteur := FicheEntite.new()
	porteur.nom = "Porteur de l'essai"
	porteur.pv_max = 20
	porteur.pv_actuels = 20
	if arme != null:
		porteur.equiper_item(arme)
	return porteur


## Un pouvoir du CLASSEUR (d100) : son élément vit dans ses COLONNES (voir ParametresD100).
func _un_pouvoir_d100(element: GameConstants.TypeDegats, element_de_l_arme: bool = false) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Pouvoir du classeur de l'essai"
	cap.systeme = GameConstants.SystemeRegles.D100
	var params := ParametresD100.new()
	params.element = element
	params.element_de_l_arme = element_de_l_arme
	cap.parametres_d100 = params
	return cap


## Un pouvoir ÉCRIT À LA MAIN (d20) : son élément vit sur l'EFFET qui frappe.
func _un_pouvoir_d20(type_effet: GameConstants.Effect, element: GameConstants.TypeDegats) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Pouvoir de l'essai"
	cap.systeme = GameConstants.SystemeRegles.D20
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "1d6"
	effet.type_degats = element
	cap.effets = ([effet] as Array[EffetCapacite])
	return cap


## ==============================================================================
## 1. LE d100 : L'ÉLÉMENT EST DANS LES COLONNES DU CLASSEUR
## ==============================================================================

## ⭐ Le classeur d100 ne range pas les dégâts dans un effet : ils sont dans les colonnes du pouvoir, et c'est
## `ParametresD100.element` qui les porte. Un pouvoir du classeur n'a donc AUCUN effet à interroger.
func test_le_d100_lit_ses_colonnes() -> void:
	_debut("Un pouvoir du classeur déclare son élément dans ses colonnes")

	var cap := _un_pouvoir_d100(GameConstants.TypeDegats.FEU)
	_egal(
		cap.get_element_declare(), GameConstants.TypeDegats.FEU,
		"L'élément des colonnes est celui qui répond"
	)
	_fin("Un pouvoir du classeur déclare son élément dans ses colonnes")


## ⭐⭐⭐ « Weapon » : le classeur demande que l'élément vienne de ce qui FRAPPE. C'est là que le piège se
## referme — `element_effectif` répond la même chose, mais en faisant frapper l'arme, et un jet de dés part alors
## pour une décision qui n'est pas un coup.
##
## ⚠️⚠️ LES TROIS FACES SONT ÉPROUVÉES, ET ELLES SE LISENT COMME LA RÈGLE : avec une arme tenue, c'est SON
## élément ; SANS arme, c'est celui de l'attaque NATURELLE de la créature — exactement ce que `attaquer_avec_arme`
## donnerait (`arme.effet_type`, sinon `type_effet`), et toujours sans lancer un dé ; sans PORTEUR du tout, la
## colonne du pouvoir reste la seule réponse honnête.
func test_le_mot_cle_weapon_prend_l_element_de_ce_qui_frappe() -> void:
	var nom := "Un pouvoir qui porte l'élément de l'arme suit ce qui frappe, sans jamais faire frapper"
	_debut(nom)

	var cap := _un_pouvoir_d100(GameConstants.TypeDegats.FEU, true)
	var arme := _une_arme(GameConstants.TypeDegats.PERFORANT)
	_egal(
		cap.get_element_declare(_un_porteur(arme)), GameConstants.TypeDegats.PERFORANT,
		"Avec une arme tenue, c'est SON élément qui répond"
	)
	# ⚠️ ON CHANGE l'attaque naturelle du porteur avant de le lire : c'est ce qui prouve que la réponse vient de
	# LUI, et pas d'une valeur par défaut qui tomberait juste par hasard.
	var sans_arme := _un_porteur()
	sans_arme.type_effet = GameConstants.TypeDegats.ACIDE
	_egal(
		cap.get_element_declare(sans_arme), sans_arme.type_effet,
		"…sans arme, c'est l'attaque NATURELLE de la créature (voir FicheEntite.type_effet)"
	)
	_egal(
		cap.get_element_declare(), GameConstants.TypeDegats.FEU,
		"…et sans porteur, la colonne du pouvoir reprend la main"
	)
	_fin(nom)


## ⭐⭐⭐ LA VÉRIFICATION QUI COMPTE VRAIMENT : LIRE NE TIRE RIEN. On pose la même graine de chaque côté, et le
## premier dé tiré après la lecture doit être celui qu'on aurait tiré sans elle. ⚠️ Le pouvoir de l'essai porte
## l'élément de l'arme ET une arme à dés : si quelqu'un rebranchait cette lecture sur `attaquer_avec_arme()`, les
## dés partiraient, et cet essai rougirait — c'est exactement le défaut qu'on veut empêcher de revenir.
func test_lire_l_element_ne_tire_aucun_de() -> void:
	_debut("Lire l'élément d'un pouvoir ne consomme aucun dé")

	var cap := _un_pouvoir_d100(GameConstants.TypeDegats.FEU, true)
	var porteur := _un_porteur(_une_arme(GameConstants.TypeDegats.PERFORANT))

	seed(20261215)
	var sans_lecture := randi()
	seed(20261215)
	var lu := cap.get_element_declare(porteur)
	var avec_lecture := randi()

	_egal(lu, GameConstants.TypeDegats.PERFORANT, "La lecture a bien répondu l'élément de l'arme")
	_egal(
		avec_lecture, sans_lecture,
		"…et le premier dé tiré ensuite est le MÊME : la lecture n'a rien consommé"
	)
	_fin("Lire l'élément d'un pouvoir ne consomme aucun dé")


## ==============================================================================
## 2. LE d20 : L'ÉLÉMENT EST SUR L'EFFET QUI FRAPPE
## ==============================================================================

## ⭐ Un pouvoir écrit à la main n'a pas de colonnes : ce qui décide de la résistance, c'est l'EFFET qui frappe,
## et chaque effet porte son propre élément (`EffetCapacite.type_degats`).
func test_le_d20_lit_l_effet_qui_frappe() -> void:
	_debut("Un pouvoir écrit à la main déclare son élément sur son effet de dégâts")

	var cap := _un_pouvoir_d20(GameConstants.Effect.DAMAGE, GameConstants.TypeDegats.ACIDE)
	_egal(
		cap.get_element_declare(), GameConstants.TypeDegats.ACIDE,
		"L'élément de l'effet de dégâts est celui qui répond"
	)
	_fin("Un pouvoir écrit à la main déclare son élément sur son effet de dégâts")


## ⚠️⚠️ RIEN NE FRAPPE = AUCUN ÉLÉMENT, ET C'EST LA RÉPONSE HONNÊTE : un renfort, une malédiction, un soin ne
## résistent à rien, et personne n'y résiste. Inventer un élément (le MAGIQUE par défaut d'un effet) ferait
## croire à l'IA qu'un allié résistant pèse moins, sur un pouvoir qui ne l'atteindra même pas.
##
## ⭐ LA SECONDE FACE EST CELLE QUI MORD : un pouvoir qui a un effet de SOIN **et** un effet de DÉGÂTS doit rendre
## l'élément des DÉGÂTS — c'est l'effet qui frappe qui décide, jamais le premier venu.
func test_sans_degats_il_n_y_a_pas_d_element() -> void:
	_debut("Un pouvoir qui ne frappe pas n'a pas d'élément — et c'est celui des dégâts qui parle")

	_egal(
		_un_pouvoir_d20(GameConstants.Effect.BOOST, GameConstants.TypeDegats.FEU).get_element_declare(),
		GameConstants.TypeDegats.AUCUN,
		"Un renfort ne frappe personne : aucun élément"
	)

	var mixte := _un_pouvoir_d20(GameConstants.Effect.HEAL, GameConstants.TypeDegats.FEU)
	var degats := EffetCapacite.new()
	degats.type = GameConstants.Effect.DAMAGE
	degats.cible_stat = GameConstants.EffectTarget.HP
	degats.formule = "1d4"
	degats.type_degats = GameConstants.TypeDegats.FROID
	mixte.effets.append(degats)
	_egal(
		mixte.get_element_declare(), GameConstants.TypeDegats.FROID,
		"Un soin et des dégâts ensemble : c'est l'élément des DÉGÂTS qui répond"
	)
	_fin("Un pouvoir qui ne frappe pas n'a pas d'élément — et c'est celui des dégâts qui parle")


## ==============================================================================
## 3. LA RÈGLE QUI S'EN SERT (le pont avec ChoixDesPouvoirs)
## ==============================================================================

## ⭐⭐⭐ LE BOUT DE CHAÎNE QUI MANQUAIT, ET QUI A PLANTÉ L'ÉCRAN : la résistance d'un allié se juge avec l'élément
## du pouvoir, et c'est ce couple qui décide si l'IA pose sa zone sur les siens. On éprouve donc le PONT : une
## créature qui résiste à l'élément lu ne pèse pas contre, une créature qui n'y résiste pas pèse.
func test_le_pont_avec_la_regle_des_zones() -> void:
	_debut("L'élément lu sur la fiche est celui que la règle des zones interroge")

	var cap := _un_pouvoir_d20(GameConstants.Effect.DAMAGE, GameConstants.TypeDegats.FEU)
	var resistant := _un_porteur()
	resistant.resistances = { GameConstants.TypeDegats.FEU: 50 }
	var sensible := _un_porteur()

	var element := cap.get_element_declare()
	_verifier(
		ChoixDesPouvoirs.resiste_un_allie(resistant, element),
		"Un allié qui résiste à l'élément du pouvoir est reconnu résistant"
	)
	_verifier(
		not ChoixDesPouvoirs.resiste_un_allie(sensible, element),
		"…et celui qui n'y résiste pas pèse contre, comme avant"
	)
	_verifier(
		ChoixDesPouvoirs.vaut_la_peine(1, 1, 1),
		"Un ennemi pour un allié RÉSISTANT : la zone vaut le coup (c'est la règle de l'auteur)"
	)
	_fin("L'élément lu sur la fiche est celui que la règle des zones interroge")
