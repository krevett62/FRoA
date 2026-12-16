extends Node

## ⭐⭐⭐ LA RÉSISTANCE MAGIQUE AUX ÉTATS — le SECOND chiffre « MagicResist% » du bestiaire de Wizardry V.
##
## L'auteur l'a expliquée le 17 déc. 2026 : « les valeurs que nous avons associées à MR/DIS sont en fait
## ainsi » — la première est la RM des sorts qui FRAPPENT (déjà au moteur), la seconde celle des sorts
## qui INFLIGENT un état subi, et celle-là n'existait pas. C'est `FicheEntite.statuts_resistance`.
##
## ⚠️⚠️ LE TEST N'ÉCRIT AUCUN IDENTIFIANT D'ÉTAT NI AUCUN POURCENTAGE DU CATALOGUE : il CHERCHE ses états
## dans `Statuts` (les « subis » et les « favorables »), comme le projet le demande — les data bougent, les
## règles non. Ce qu'il éprouve est le MÉCANISME, et lui seul :
##
##   1. à 0 %, rien n'est résisté et AUCUN DÉ n'est consommé (l'ordre des tirages d'un combat) ;
##   2. le tirage, le pourcentage non borné, et la mesure du hasard ;
##   3. un état FAVORABLE ne se résiste jamais — c'est le catalogue qui le dit ;
##   4. l'IMMUNITÉ passe AVANT la résistance : « insensible » n'est pas « résiste » ;
##   5. tout ce que le moteur pose lui-même (la mort, les états de départ, un objet porté) échappe au
##      tirage : une créature ne résiste pas à sa propre mort ;
##   6. elle se lit en TOTAL : les objets et les dons s'y ajoutent (c'est ainsi qu'un sort de barrière
##      magique en donnera 100 %) ;
##   7. LE CHEMIN D'UNE VRAIE ATTAQUE la déclenche (ActionsDeCombat.appliquer_un_etat).

## Une graine fixe : c'est ce qui rend l'égalité des deux tirages EXACTE au lieu de « très probablement ».
const GRAINE := 20261217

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


## Un combattant minimal, vivant, avec la résistance qu'on lui demande.
func _combattant(nom: String, resistance: int = 0) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 40
	fiche.pv_actuels = 40
	fiche.constitution = 12
	fiche.statuts_resistance = resistance
	return fiche


## ⭐ UN ÉTAT SUBI DU CATALOGUE, trouvé PAR SA PROPRIÉTÉ (jamais par son identifiant ni son fichier : les
## data de l'auteur bougent). On en prend un qui porte au moins un effet — c'est le cas courant — et l'on
## ne dit rien de son nom : le test ne parle que du mécanisme.
func _un_etat_subi() -> Statut:
	for statut in Statuts.get_negatifs():
		if statut != null and not statut.effets.is_empty():
			return statut
	return null


## Le même, côté favorable : une bénédiction, un renfort, une potion.
func _un_etat_favorable() -> Statut:
	var tous := Statuts.get_positifs()
	return tous[0] if not tous.is_empty() else null


## Les phrases du journal disent-elles que la cible a RÉSISTÉ ? C'est la seule chose qu'un joueur voit de
## cette règle : un état qui ne se pose pas sans un mot serait un sort raté sans explication.
func _dit_qu_elle_resiste(phrases: Array[String]) -> bool:
	for phrase in phrases:
		if phrase.contains("résiste"):
			return true
	return false


## ==============================================================================
## 1. LA VALEUR NULLE, ET L'ORDRE DES DÉS
## ==============================================================================
##
## ⚠️ LA RÈGLE EST STATIQUE (ReglesCombat.resister_aux_statuts, comme `mitiger`) : l'état tombe aussi hors
## d'un combat — un piège, un événement de route —, où aucun système de règles n'est instancié. C'est donc
## la classe qui est appelée ici, jamais une instance.

func test_la_valeur_nulle_est_gratuite() -> void:
	_debut("À 0 %, rien n'est résisté — et aucun dé n'est consommé")

	var etat := _un_etat_subi()
	_verifier(etat != null, "Le catalogue porte au moins un état subi à effets")
	if etat == null:
		_fin("À 0 %, rien n'est résisté — et aucun dé n'est consommé")
		return

	for _i in 50:
		_verifier(not ReglesCombat.resister_aux_statuts(_combattant("Nu"), etat),
			"À 0 %, la cible ne résiste jamais")
	var cobaye := _combattant("Nu")
	var phrases := cobaye.appliquer_statut(etat.id, 5, "Un sort", null, false, 0, true)
	_verifier(cobaye.a_le_statut(etat.id), "…et l'état s'applique")
	_verifier(not _dit_qu_elle_resiste(phrases),
		"…sans qu'aucune phrase ne parle de résistance : %s" % str(phrases))

	# ⚠️⚠️ LE GARDE-FOU DE L'ORDRE DES DÉS (voir Tests/test_ordre_des_des) : à 0 %, la question ne prend
	# RIEN au hasard. Sans ce retour AVANT le tirage, chaque état posé décalerait la suite des dés d'un
	# combat, et les mêmes parties ne se rejoueraient plus pareil.
	seed(GRAINE)
	var sans_l_appel := DiceUtils.random_int(1, 100)
	seed(GRAINE)
	var autre := _combattant("Nu")
	autre.appliquer_statut(etat.id, 5, "Un sort", null, false, 0, true)
	var apres_l_appel := DiceUtils.random_int(1, 100)
	_egal(apres_l_appel, sans_l_appel,
		"Le tirage SUIVANT est le même : poser un état à 0 %% n'a consommé aucun dé")

	_fin("À 0 %, rien n'est résisté — et aucun dé n'est consommé")


func test_le_pourcentage_n_est_pas_borne() -> void:
	_debut("Le tirage, le pourcentage, et la mesure du hasard")

	var etat := _un_etat_subi()
	if etat == null:
		_fin("Le tirage, le pourcentage, et la mesure du hasard")
		return

	_verifier(not ReglesCombat.resister_aux_statuts(null, etat), "Une cible absente ne résiste pas")
	_verifier(not ReglesCombat.resister_aux_statuts(_combattant("Sans catalogue"), null),
		"Un état absent non plus : c'est le catalogue qui décide")
	for _i in 100:
		_verifier(ReglesCombat.resister_aux_statuts(_combattant("Intouchable", 100), etat),
			"À 100 %, elle résiste toujours")
		_verifier(ReglesCombat.resister_aux_statuts(_combattant("Au-delà", 150), etat),
			"Au-delà de 100 % aussi — le calcul n'est pas borné, comme la RM")
		_verifier(not ReglesCombat.resister_aux_statuts(_combattant("En négatif", -40), etat),
			"En dessous de 0, jamais")

	# La mesure du hasard : c'est un tirage, pas une formule. La fourchette est large EXPRÈS — une règle
	# cassée (0 % ou 100 %) tombe à coup sûr en dehors.
	var cible := _combattant("Mi-résistante", 50)
	var resistes := 0
	for _i in 2000:
		if ReglesCombat.resister_aux_statuts(cible, etat):
			resistes += 1
	_verifier(resistes >= 850 and resistes <= 1150,
		"Sur 2000 états à 50 %%, %d sont résistés (attendu : entre 850 et 1150)" % resistes)

	_fin("Le tirage, le pourcentage, et la mesure du hasard")


## ==============================================================================
## 2. CE QUI NE SE RÉSISTE PAS
## ==============================================================================

func test_un_etat_favorable_ne_se_resiste_pas() -> void:
	_debut("Un état favorable ne se résiste jamais, même à 100 %")

	var favorable := _un_etat_favorable()
	_verifier(favorable != null, "Le catalogue porte au moins un état favorable")
	if favorable == null:
		_fin("Un état favorable ne se résiste jamais, même à 100 %")
		return

	for _i in 100:
		_verifier(not ReglesCombat.resister_aux_statuts(_combattant("Intouchable", 100), favorable),
			"« %s » est favorable : sa résistance ne s'y applique pas" % favorable.nom)

	# ⭐ ET PAR LE VRAI CHEMIN : une bénédiction posée sur une cible à 100 % s'applique. C'est ce qui
	# garantit qu'un allié qui vous renforce ne se heurte pas à votre propre résistance.
	var beni := _combattant("Intouchable", 100)
	var phrases := beni.appliquer_statut(favorable.id, 5, "Un allié", null, false, 0, true)
	_verifier(beni.a_le_statut(favorable.id), "Elle s'applique malgré les 100 %% : %s" % str(phrases))
	_verifier(not _dit_qu_elle_resiste(phrases), "…et le journal n'en parle pas")

	_fin("Un état favorable ne se résiste jamais, même à 100 %")


func test_l_immunite_passe_avant() -> void:
	_debut("L'immunité passe avant la résistance : « insensible », jamais « résiste »")

	var etat := _un_etat_subi()
	if etat == null:
		_fin("L'immunité passe avant la résistance : « insensible », jamais « résiste »")
		return

	# L'immunité est une promesse ABSOLUE, la résistance un pourcentage : une cible qui porte les deux
	# n'a rien à tirer, et c'est la phrase de l'immunité qui doit sortir.
	_verifier(ReglesCombat.resister_aux_statuts(_combattant("Insensible", 100), etat),
		"Témoin : à 100 %, la résistance, elle, répondrait oui")

	var insensible := _combattant("Insensible", 100)
	insensible.statuts_immunises = PackedStringArray([etat.id])
	_verifier(insensible.est_immunise_contre(etat.id), "La fiche se dit insensible à cet état")
	var phrases := insensible.appliquer_statut(etat.id, 5, "Un sort", null, false, 0, true)
	_verifier(not insensible.a_le_statut(etat.id), "L'état n'est pas posé")
	_verifier(not _dit_qu_elle_resiste(phrases),
		"…et aucune phrase ne parle de résistance : %s" % str(phrases))

	_fin("L'immunité passe avant la résistance : « insensible », jamais « résiste »")


func test_les_etats_auto_poses_echappent_au_tirage() -> void:
	_debut("Le moteur pose ses propres états : une créature ne résiste pas à sa mort")

	var etat := _un_etat_subi()
	if etat == null:
		_fin("Le moteur pose ses propres états : une créature ne résiste pas à sa mort")
		return

	# 1. LA MORT, l'état le plus grave du catalogue, et celui que la fiche se pose à elle-même.
	var mortel := _combattant("Intouchable", 100)
	mortel.pv_actuels = 0
	mortel.tomber_si_mort(5)
	_verifier(mortel.a_le_statut("dead"), "Tombé à 0 PV, il porte bien la mort")

	# 2. LES ÉTATS DE DÉPART D'UN COMBAT donnés par la fiche (le masque d'états du classeur).
	var entree := _combattant("Intouchable", 100)
	entree.statuts_au_depart = PackedStringArray([etat.id])
	entree.appliquer_les_statuts_au_depart()
	_verifier(entree.a_le_statut(etat.id), "Son état d'entrée en combat est posé")

	# 3. UN OBJET PORTÉ qui donne un état : c'est lui qui le porte, pas un sort qu'on lui jette.
	var porteuse := _combattant("Intouchable", 100)
	var bijou := FicheItem.new()
	bijou.nom = "Bijou d'essai"
	bijou.emplacement = GameConstants.SlotType.AMULETTE
	bijou.statut_porte = etat.id
	var pose := porteuse.equiper_item(bijou)
	_verifier(bool(pose.get("succes", false)), "Le bijou se porte (%s)" % str(pose.get("message", "")))
	_verifier(porteuse.a_le_statut(etat.id), "…et son état est posé malgré les 100 %%")

	# 4. UN PATRON QUI REPOSE SON INTRIGUE à chaque tour, et tous les autres appels du moteur : ce que
	# l'appelant ne déclare pas « subi » (le dernier argument, faux par défaut) ne se tire jamais.
	var repose := _combattant("Intouchable", 100)
	repose.appliquer_statut(etat.id, 5)
	_verifier(repose.a_le_statut(etat.id),
		"Sans la déclaration d'un effet subi, l'état du moteur passe toujours")

	_fin("Le moteur pose ses propres états : une créature ne résiste pas à sa mort")


## ==============================================================================
## 3. ELLE SE LIT EN TOTAL : LES OBJETS ET LES DONS LA DONNENT
## ==============================================================================

func test_elle_se_lit_en_total() -> void:
	_debut("Elle se lit en total : l'objet et le don s'y ajoutent")

	# --- UN OBJET équipé : l'amulette qui ferme l'esprit ---
	var cible := _combattant("Protégée", 20)
	_egal(cible.get_stat_totale("statuts_resistance"), 20, "Le champ de la fiche est sa BASE")
	var amulette := FicheItem.new()
	amulette.nom = "Amulette d'essai"
	amulette.emplacement = GameConstants.SlotType.AMULETTE
	amulette.bonus_statuts_resistance = 30
	var pose := cible.equiper_item(amulette)
	_verifier(bool(pose.get("succes", false)), "L'amulette se porte (%s)" % str(pose.get("message", "")))
	_egal(cible.get_stat_totale("statuts_resistance"), 50, "L'objet s'ajoute au total")

	# --- UN DON passif : un effet qui vise EffectTarget.STATUTS_RESISTANCE ---
	var don := FicheCapacite.new()
	don.nom = "Esprit de pierre"
	don.type = GameConstants.TypeCapacite.PASSIF
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.STATUTS_RESISTANCE
	effet.formule = "20"
	don.effets.append(effet)
	cible.dons.append(don)
	_egal(cible.get_stat_totale("statuts_resistance"), 70, "…et le don aussi (50 + 20)")

	# ⭐ C'EST LE TOTAL QUI SE JETTE, pas le champ : une fiche à 0 % que quelque chose couvre entièrement
	# n'esquive plus aucun état — exactement comme la RM et la dissimulation.
	var etat := _un_etat_subi()
	if etat != null:
		var couverte := _combattant("Couverte")
		var voile := FicheItem.new()
		voile.nom = "Barrière d'essai"
		voile.emplacement = GameConstants.SlotType.AMULETTE
		voile.bonus_statuts_resistance = 100
		couverte.equiper_item(voile)
		_egal(couverte.statuts_resistance, 0, "Le champ de la fiche n'a pas bougé")
		for _i in 100:
			_verifier(ReglesCombat.resister_aux_statuts(couverte, etat),
				"Le total, lui, ferme l'esprit : aucun état ne passe")

	_fin("Elle se lit en total : l'objet et le don s'y ajoutent")


## ==============================================================================
## 4. LE CHEMIN D'UNE VRAIE ATTAQUE
## ==============================================================================

func test_le_chemin_d_une_vraie_attaque() -> void:
	_debut("Une attaque qui inflige un état se heurte vraiment à elle")

	var etat := _un_etat_subi()
	if etat == null:
		_fin("Une attaque qui inflige un état se heurte vraiment à elle")
		return

	# ⭐ C'EST LE CHEMIN RÉEL : ActionsDeCombat.appliquer_un_etat est la porte commune des pouvoirs, des
	# armes, des morsures et des pièges — c'est elle qui déclare l'état SUBI.
	var resistante := _combattant("Intouchable", 100)
	var phrase := ActionsDeCombat.appliquer_un_etat(resistante, etat.id, "Un lanceur", null, 0)
	_verifier(not resistante.a_le_statut(etat.id), "L'état n'est pas posé")
	_verifier(phrase.contains("résiste"), "…et le journal le dit : « %s »" % phrase)

	# LE TÉMOIN, sans quoi le test passerait même si la porte ne posait rien du tout.
	var ordinaire := _combattant("Ordinaire")
	var phrase_ordinaire := ActionsDeCombat.appliquer_un_etat(ordinaire, etat.id, "Un lanceur", null, 0)
	_verifier(ordinaire.a_le_statut(etat.id), "Sans résistance, l'état passe : « %s »" % phrase_ordinaire)

	_fin("Une attaque qui inflige un état se heurte vraiment à elle")
