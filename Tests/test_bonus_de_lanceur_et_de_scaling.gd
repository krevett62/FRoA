extends Node

## ⭐⭐⭐⭐⭐ LES DEUX GRANDEURS QUE L'AUTEUR A NOMMÉES LUI-MÊME (25 déc. 2026) : le « caster level bonus » du 3e —
## « un bonus au niveau du lanceur, ce qui fait que les sorts qui scalent avec le niveau deviennent plus
## puissants » — et son pendant du 5e, le « slot scaling bonus », qui relève la PUISSANCE d'un sort.
##
## Chacune a UNE PORTE, et c'est le mécanisme que ce fichier éprouve :
##   • `FicheEntite.niveau_de_lanceur()` = le niveau du personnage + `EffectTarget.NIVEAU_DE_LANCEUR` ;
##   • `FicheEntite.slots_de_scaling(slots_en_plus)` = les paliers d'emplacement + `EffectTarget.BONUS_DE_SCALING`.
##
## ⚠️⚠️ LA DISTINCTION QUI COMPTE EST ÉPROUVÉE ICI : le second gonfle la puissance d'un sort et JAMAIS
## l'emplacement qu'il DÉPENSE. `niveau_d_emplacement_depense` garde donc le nombre brut, ce qui laisse intactes
## la marque que l'état emporte ET le seuil automatique de la levée de l'édition 5 (voir test_levee_par_edition).
##
## ⚠️ AUCUN ESSAI NE SE POSE SUR UNE VALEUR DE DONNÉE : les deux statistiques sont FABRIQUÉES ici (aucun don,
## aucun objet, aucun état du catalogue n'est lu), les croissances sont NUMÉRIQUES pour qu'aucun dé ne décide
## jamais rien, et ce qui est attendu se DÉDUIT du bonus qu'on vient de poser — jamais d'un chiffre recopié.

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


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _un_lanceur(niveau: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Lanceur"
	fiche.level = niveau
	return fiche


## Un BONUS — ou un MALUS, avec `Effect.CURSE` — sur une cible d'effet, posé comme un ÉTAT : c'est la porte d'un
## don, d'un objet et d'un état, et elle est la même pour les trois (voir FicheEntite.get_stat_totale, étape 3).
func _donner(fiche: FicheEntite, cible: GameConstants.EffectTarget, valeur: int,
		type: GameConstants.Effect = GameConstants.Effect.BOOST) -> void:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible
	effet.formule = str(valeur)
	fiche.ajouter_etat("Bonus d'essai", effet, valeur, 6)


## Un effet de dégâts NEUTRE : sa formule vaut 1, et seules ses croissances comptent dans ces essais.
func _un_effet() -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "1"
	return effet


## ==============================================================================
## 1. LE NIVEAU DE LANCEUR
## ==============================================================================

func test_le_niveau_de_lanceur_est_le_niveau_du_personnage_plus_ses_bonus() -> void:
	_debut("niveau_de_lanceur() : le niveau du personnage, plus ce qu'un effet y ajoute")
	var lanceur := _un_lanceur(5)
	_egal(lanceur.niveau_de_lanceur(), 5, "Sans bonus, c'est le niveau du personnage")

	_donner(lanceur, GameConstants.EffectTarget.NIVEAU_DE_LANCEUR, 2)
	_egal(lanceur.niveau_de_lanceur(), 7, "Un effet qui donne +2 le relève d'autant")

	# ⚠️ LE CHAMP `level` NE BOUGE PAS : un anneau ne fait pas gagner un niveau de personnage, il rend les sorts
	# plus forts. Tout ce qui compte des niveaux (l'expérience, la montée, les PV) continue donc de le lire.
	_egal(lanceur.level, 5, "Le niveau du personnage, lui, reste ce qu'il est")

	# ⚠️ Une autre fiche, pour ne pas mélanger deux états sur la MÊME statistique (le cumul des états est réglé
	# par la donnée, voir GameConstants.Cumul — ce n'est pas ce qu'on mesure ici).
	var maudit := _un_lanceur(5)
	_donner(maudit, GameConstants.EffectTarget.NIVEAU_DE_LANCEUR, 50, GameConstants.Effect.CURSE)
	_egal(maudit.niveau_de_lanceur(), 0, "…et un malus ne descend jamais sous zéro")
	_fin("niveau_de_lanceur() : le niveau du personnage, plus ce qu'un effet y ajoute")


func test_le_dd_d_un_sort_suit_le_niveau_de_lanceur() -> void:
	_debut("Le DD d'un sort suit le niveau de lanceur, bonus compris")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var effet := _un_effet()
	# La croissance de DD qui lit le niveau du lanceur (voir GameConstants.CROISSANCES_DE_DD) : la plus
	# simple, le niveau entier. ⚠️ C'est une FORMULE, pas un énuméré depuis le 5 janv. 2027.
	effet.scaling_dd = "niveau"

	var lanceur := _un_lanceur(5)
	var sans_bonus := effet.get_dd(lanceur)
	_donner(lanceur, GameConstants.EffectTarget.NIVEAU_DE_LANCEUR, 3)
	_egal(effet.get_dd(lanceur), sans_bonus + 3,
		"Un « caster level bonus » de 3 relève le DD d'autant, sans qu'aucune formule ne soit recopiée")

	GameState.systeme_de_regles = systeme_avant
	_fin("Le DD d'un sort suit le niveau de lanceur, bonus compris")


func test_une_valeur_qui_scale_suit_le_niveau_de_lanceur() -> void:
	_debut("Une valeur qui grandit avec le niveau suit `niveau_de_lanceur()`")
	var effet := _un_effet()
	# Une croissance NUMÉRIQUE (« 2 » par palier) : aucun dé n'est tiré, et la valeur attendue se déduit.
	effet.level_scaling = 1
	effet.scaling_strength = "2"

	var lanceur := _un_lanceur(5)
	var sans_bonus := lanceur.valeur_d_un_effet(effet, lanceur.niveau_de_lanceur())

	_donner(lanceur, GameConstants.EffectTarget.NIVEAU_DE_LANCEUR, 3)
	_egal(lanceur.valeur_d_un_effet(effet, lanceur.niveau_de_lanceur()), sans_bonus + 3 * 2,
		"Trois niveaux de plus valent trois paliers de « 2 » — et c'est tout ce qui a bougé")
	_fin("Une valeur qui grandit avec le niveau suit `niveau_de_lanceur()`")


## ==============================================================================
## 2. LE BONUS DE SCALING, ET LA CHOSE QU'IL NE TOUCHE PAS
## ==============================================================================

func test_le_bonus_de_scaling_gonfle_la_puissance_sans_toucher_a_l_emplacement_paye() -> void:
	_debut("Le « slot scaling bonus » gonfle les paliers d'emplacement, jamais l'emplacement payé")
	var effet := _un_effet()
	effet.slot_scaling = 1
	effet.slot_strength = "2"

	var lanceur := _un_lanceur(5)
	var capacite := FicheCapacite.new()
	capacite.nom = "Sort d'essai"
	capacite.cost = GameConstants.AbilityCost.SLOT
	capacite.niveau_slot = 3

	# Deux niveaux d'emplacement au-dessus du minimum du sort, comme un lancement surclassé.
	var paliers := 2
	var puissance_avant := DiceUtils.get_value(effet.formule_effective(0, lanceur.slots_de_scaling(paliers), 0))
	var paye_avant := lanceur.niveau_d_emplacement_depense(capacite, paliers)

	_donner(lanceur, GameConstants.EffectTarget.BONUS_DE_SCALING, 3)
	_egal(lanceur.slots_de_scaling(paliers), paliers + 3, "Le bonus s'ajoute aux paliers d'emplacement")
	_egal(
		DiceUtils.get_value(effet.formule_effective(0, lanceur.slots_de_scaling(paliers), 0)),
		puissance_avant + 3 * 2,
		"Trois paliers de plus valent trois fois « 2 » : la PUISSANCE suit, et elle seule"
	)
	# ⚠️⚠️ LE CONTRÔLE QUI COMPTE : c'est ce nombre-là que porte la marque de l'état, donc le seuil automatique de
	# la levée de l'édition 5. Un sort qui porte plus haut ne coûte pas plus cher et ne résiste pas mieux.
	_egal(lanceur.niveau_d_emplacement_depense(capacite, paliers), paye_avant,
		"…et l'emplacement PAYÉ ne bouge pas d'un cran")

	# ⚠️ Comme pour le niveau de lanceur, un malus ne descend pas sous zéro — et une autre fiche, pour la même
	# raison qu'au-dessus (le cumul de deux états sur une même statistique est une affaire de DONNÉE).
	var bride := _un_lanceur(5)
	_donner(bride, GameConstants.EffectTarget.BONUS_DE_SCALING, 50, GameConstants.Effect.CURSE)
	_egal(bride.slots_de_scaling(1), 0, "Un malus de scaling ne descend jamais sous zéro")
	_fin("Le « slot scaling bonus » gonfle les paliers d'emplacement, jamais l'emplacement payé")
