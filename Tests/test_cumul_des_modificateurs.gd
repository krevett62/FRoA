extends Node

## ⭐⭐ LA CUMULABILITÉ DES MODIFICATEURS — quand DEUX sources touchent la MÊME valeur, s'ajoutent-elles
## ou une seule compte-t-elle ?
##
## La règle, décidée par l'auteur :
##
##     total = la base + TOUS les modificateurs CUMULABLES + UN SEUL modificateur non cumulable
##
##  • un OBJET et un DON se cumulent par défaut — deux anneaux +1 donnent +2 ;
##  • un ÉTAT ne se cumule pas : le plus fort de la famille du DERNIER POSÉ (même sens), ou le dernier
##    tout court (sens opposés) ;
##  • chacun peut dire le contraire : `EffetCapacite.cumul` (par effet) et `FicheItem.cumulable`
##    (par pièce) — c'est le « sauf cas particuliers ».
##
## ⚠️ Chaque valeur attendue est MESURÉE sur des fiches construites ici, et la fiche de départ est nue
## (Force 10, aucun objet, aucun état) : ce qui est mesuré est ce que le MOTEUR ajoute.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite). Ce n'est pas un masque : un essai
	# qui veut un autre système le pose APRÈS cette ligne, et les valeurs figées tombent toujours.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (obtenu : %s, attendu : %s)" % [message, obtenu, attendu])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


## ⭐⭐⭐⭐⭐ LA FICHE PORTE SON TERME D'ATTAQUE (5 janv. 2027) : il ne se calcule plus d'après son ÉDITION, il se
## LIT sur la fiche puis sur sa classe. L'écrire ICI est ce que fait le jeu pour une classe de 5e, et c'est ce
## que cet essai attendait déjà (« la fiche nue part de la table de sa classe » : +2 au niveau 1) — ⚠️ mais sans
## dépendre du CATALOGUE, qui n'est pas forcément chargé quand cette suite tourne.
func _perso() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.classe = GameConstants.Classes.GUERRIER
	perso.terme_attaque = GameConstants.DD_BONUS_DE_MAITRISE
	return perso


## Un effet de modification de statistique, tel qu'un état ou une capacité le porte.
func _effet(mode: GameConstants.Effect, cible: GameConstants.EffectTarget, valeur: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = mode
	effet.cible_stat = cible
	effet.formule = str(valeur)
	return effet


## Une pièce qui donne un bonus d'attaque — un anneau, pour l'exemple de l'auteur.
func _anneau(bonus: int, cumulable: bool = true) -> FicheItem:
	var piece := FicheItem.new()
	piece.nom = "Anneau %+d" % bonus
	piece.bonus_attaque = bonus
	piece.cumulable = cumulable
	return piece


## ==============================================================================
## 1. LES OBJETS SE CUMULENT — « en général les objets », sauf décision contraire
## ==============================================================================

## ⭐ LE MALUS DU PALIER « ÉPUIÉ », LU AU CATALOGUE — jamais recopié (24 déc. 2026 : cet essai écrivait
## « −5 » en dur dans ses trois attentes, et il est tombé le jour où les paliers de fatigue ont changé de
## valeur ; Fatigue.gd les pose depuis FATIGUE_EFFET_SEUIL_1/2/3, voir `get_paliers`).
func _malus_epuise() -> float:
	return float(GameConstants.FATIGUE_EFFET_SEUIL_2)


func test_les_objets_se_cumulent() -> void:
	_debut("Deux objets s'additionnent : deux anneaux +1 donnent +2")

	var perso := _perso()
	_egal(perso.get_stat_totale("attaque"), 2, "La fiche nue part de la table de sa classe (+2)")

	perso.equipement[GameConstants.SlotType.MAIN_D] = _anneau(1)
	_egal(perso.get_stat_totale("attaque"), 3, "Le premier anneau ajoute son +1")

	perso.equipement[GameConstants.SlotType.MAIN_G] = _anneau(1)
	_egal(perso.get_stat_totale("attaque"), 4, "…et le second s'y AJOUTE (+2 en tout)")

	_fin("Un objet se cumule avec un autre objet")


## ⭐⭐ L'EXEMPLE DE L'AUTEUR, mot pour mot : « ton anneau +1 devrait rester et appliquer le −5
## ensuite ». C'est la raison d'être de toute cette mécanique.
##
## ⚠️ ET LE CONTRASTE EST TOUT AUSSI IMPORTANT : le +1 d'un OBJET reste, mais celui d'un ÉTAT (une
## bénédiction) serait REMPLACÉ par le malus — un état ne s'ajoute pas à une valeur, il y prend place.
func test_l_anneau_reste_et_le_malus_s_applique_apres() -> void:
	_debut("Un objet reste, puis le malus s'applique — un état, lui, prendrait la place")

	# 1. L'anneau est un OBJET : il se cumule, et la fatigue vient par-dessus.
	var porte := _perso()
	porte.equipement[GameConstants.SlotType.MAIN_D] = _anneau(1)
	_egal(porte.get_stat_totale("attaque"), 3, "L'anneau +1 s'ajoute à la table (+3)")
	porte.ajouter_fatigue(Fatigue.SEUIL_EPUISE)
	# ⚠️⚠️ LE MALUS N'EST PAS RECOPIÉ, ET C'EST LA LEÇON DE CET ESSAI (24 déc. 2026) : il écrivait
	# « −5 » et « = −2 », et il est tombé le jour où le palier a changé de valeur. C'est la RÈGLE du
	# palier qui parle — l'anneau, lui, RESTE, et le malus s'applique après.
	_egal(
		porte.get_stat_totale("attaque"), 2.0 + 1.0 - _malus_epuise(),
		"Épuisé : la table + l'anneau − le malus du palier — l'anneau RESTE, et le malus s'applique après"
	)

	# 2. La même chose avec une BÉNÉDICTION au lieu de l'anneau : le malus, posé après, la remplace.
	var beni := _perso()
	beni.ajouter_etat("Bénédiction", _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, 1), 1, 5)
	_egal(beni.get_stat_totale("attaque"), 3, "Une bénédiction +1 donne le même +3")
	beni.ajouter_fatigue(Fatigue.SEUIL_EPUISE)
	_egal(
		beni.get_stat_totale("attaque"), 2.0 - _malus_epuise(),
		"…mais le malus la REMPLACE : la table moins le malus du palier, la bénédiction tombe"
	)

	_fin("Un objet se cumule, un état prend la place")


## ==============================================================================
## 2. LES ÉTATS NE SE CUMULENT PAS — le meilleur, ou le dernier
## ==============================================================================

func test_deux_etats_sur_la_meme_valeur() -> void:
	_debut("Deux états sur la même valeur : le plus fort de la famille du dernier posé")

	var perso := _perso()
	perso.ajouter_etat("Petit", _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, 5), 5, 5)
	_egal(perso.get_stat_totale("attaque"), 7, "Un renfort de +5 : 2 + 5")

	# ⭐ MÊME SENS : on garde le plus fort, jamais la somme.
	perso.ajouter_etat("Grand", _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, 8), 8, 5)
	_egal(perso.get_stat_totale("attaque"), 10, "+5 puis +8 donnent +8, et non +13")

	# ⭐ SENS OPPOSÉS : le DERNIER POSÉ commande, et fait tomber la famille précédente.
	perso.ajouter_etat("Malédiction", _effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ATTAQUE, 5), 5, 5)
	_egal(perso.get_stat_totale("attaque"), -3, "Un malus de −5 posé après le +8 l'emporte : 2 − 5")

	perso.ajouter_etat("Reprise", _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, 3), 3, 5)
	_egal(perso.get_stat_totale("attaque"), 5, "…et un renfort de +3 posé après le malus l'emporte à son tour")

	_fin("Un seul état compte : le plus fort de la famille du dernier")


## ==============================================================================
## 3. LES DEUX DRAPEAUX — « sauf cas particuliers »
## ==============================================================================

func test_un_etat_qui_se_cumule() -> void:
	_debut("Un état marqué CUMULABLE s'ajoute, au lieu de prendre la place")

	var perso := _perso()
	blessure(perso)

	var benediction := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, 2)
	benediction.cumul = GameConstants.Cumul.CUMULABLE
	perso.ajouter_etat("Bénédiction qui s'ajoute", benediction, 2, 5)
	perso.ajouter_etat("Bénédiction ordinaire", _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, 3), 3, 5)

	_egal(
		perso.get_stat_totale("attaque"), 7,
		"Le cumulable ajoute ses +2, l'ordinaire prend la place avec ses +3 : 2 + 2 + 3"
	)

	# Et il s'ajoute aussi à un OBJET, évidemment : les deux sont cumulables.
	perso.equipement[GameConstants.SlotType.MAIN_D] = _anneau(1)
	_egal(perso.get_stat_totale("attaque"), 8, "…et l'anneau s'y ajoute encore (+1)")

	_fin("Un état cumulable s'ajoute vraiment")


## Un malus de −4 posé avant les renforts : de quoi voir qui l'emporte.
func blessure(perso: FicheEntite) -> void:
	perso.ajouter_etat("Blessure", _effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ATTAQUE, 4), 4, 5)


func test_un_objet_qui_ne_se_cumule_pas() -> void:
	_debut("Un objet marqué non cumulable concourt pour la place, comme un état")

	var perso := _perso()
	perso.equipement[GameConstants.SlotType.MAIN_D] = _anneau(1)                      # ordinaire : +1
	perso.equipement[GameConstants.SlotType.MAIN_G] = _anneau(2, false)               # exception : concourt
	_egal(
		perso.get_stat_totale("attaque"), 5,
		"Sans rien d'autre : le +1 s'ajoute et le +2 prend la place... donc 2 + 1 + 2 = 5"
	)

	# ⭐ Le malus vient APRÈS, et il est opposé : c'est donc lui qui occupe la place.
	perso.ajouter_fatigue(Fatigue.SEUIL_EPUISE)
	_egal(
		perso.get_stat_totale("attaque"), 2.0 + 1.0 - _malus_epuise(),
		"Épuisé : le +1 reste, la fatigue remplace le +2 de l'anneau non cumulable"
	)

	_fin("Un objet non cumulable prend la place, il ne s'y ajoute pas")


func test_le_defaut_depend_de_la_source() -> void:
	_debut("Le défaut suit la source : un don et un objet se cumulent, un état non")

	var perso := _perso()
	var effet := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, 1)
	_egal(effet.cumul, GameConstants.Cumul.SELON_LA_SOURCE, "Un effet neuf ne force rien")

	_verifier(
		perso._se_cumule({"effet": effet, "est_un_etat": false}),
		"Un DON (permanent) se cumule par défaut"
	)
	_verifier(
		not perso._se_cumule({"effet": effet, "est_un_etat": true}),
		"Un ÉTAT (temporaire) prend la place par défaut"
	)

	effet.cumul = GameConstants.Cumul.CUMULABLE
	_verifier(
		perso._se_cumule({"effet": effet, "est_un_etat": true}),
		"…sauf si l'effet dit le contraire"
	)
	effet.cumul = GameConstants.Cumul.NON_CUMULABLE
	_verifier(
		not perso._se_cumule({"effet": effet, "est_un_etat": false}),
		"…dans les deux sens"
	)

	_fin("La source donne le défaut, le drapeau tranche")
