extends Node

## ⭐⭐⭐⭐⭐ LES MATIÈRES D'ARME — LE SECOND AXE DES PROTECTIONS, À CÔTÉ DE LA CATÉGORIE DE NIVEAU.
##
## Demande de l'auteur (10 janv. 2027) : « il faut faire une catégorie en parallèle », avec cette règle-ci, qui est
## celle du ET : « si on a quelque chose de spécifié en matériau et rareté on applique un ET il faut les 2 propriétés
## pour percer ».
##
## C'est la lecture du compendium 5e : « resistance to bludgeoning, piercing, and slashing from nonmagical weapons that
## aren't SILVERED » (les lycanthropes, la plupart des diables) et « that aren't ADAMANTINE » (les golems, la
## gargouille, l'horreur casquée, le xorn, Ogremoch). La protection du bestiaire nomme donc DEUX axes — sa catégorie
## (COMMUN, contre les armes non magiques) ET sa matière — et une arme doit réunir les deux pour la percer.
##
## ⚠️⚠️ CE QUE CES ESSAIS ÉPROUVENT EST LE MÉCANISME, ET RIEN D'AUTRE : la règle (`matiere_perce`,
## `protection_percee`), le fait qu'une immunité comme une résistance les lisent, la matière qui part avec un coup
## d'arme ou avec un trait de créature, et surtout le DÉFAUT — AUCUNE des deux côtés — qui ne laisse rien changer.
## ⭐ LES VALEURS EMPLOYÉES SE LISENT DANS L'ÉNUMÉRÉ, jamais écrites ici : l'essai dit seulement « celle-ci est une
## autre matière que celle-là », donc une valeur ajoutée demain ne le fait pas tomber.
## ⚠️ AUCUNE DONNÉE DU CATALOGUE N'EST RECOPIÉE : les protections et les armes sont montées ici. Rien n'est sauvé.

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


func _fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## LES DEUX MATIÈRES QUI SE PRONONCENT — lues dans l'énuméré, jamais écrites. « AUCUNE » est écartée : c'est le
## défaut, et le prendre pour « la première matière » ne prouverait rien de la règle.
func _deux_matieres() -> Array[int]:
	var duo: Array[int] = []
	for valeur in GameConstants.Matiere.values():
		if int(valeur) == int(GameConstants.Matiere.AUCUNE):
			continue
		duo.append(int(valeur))
		if duo.size() == 2:
			break
	return duo


## LES DEUX CATÉGORIES QUI SE PRONONCENT — la première et celle qui la suit, donc strictement au-dessus (même lecture
## que `Tests/test_categories_de_niveau.gd`, dont c'est le sujet).
func _deux_categories() -> Array[int]:
	var duo: Array[int] = []
	for valeur in GameConstants.Rarete.values():
		if int(valeur) == int(GameConstants.Rarete.AUCUN):
			continue
		duo.append(int(valeur))
		if duo.size() == 2:
			break
	return duo


## La plus haute catégorie de l'échelle — pour montrer qu'une source au sommet ne remplace PAS une matière.
func _plus_haute_categorie() -> int:
	var haute := 0
	for valeur in GameConstants.Rarete.values():
		if int(valeur) == int(GameConstants.Rarete.AUCUN):
			continue
		haute = maxi(haute, int(valeur))
	return haute


## Une IMMUNITÉ montée à la main et posée sur son porteur. ⚠️ `matiere_qui_perce` a pour défaut AUCUNE : une
## protection qui ne nomme que sa rareté s'écrit donc exactement comme avant ce second axe.
func _immunite(
	porteur: FicheEntite,
	categorie: int,
	types: Array[GameConstants.TypeDegats],
	matiere_qui_perce: int = 0
) -> EffetCapacite:
	var garde := EffetCapacite.new()
	garde.type = GameConstants.Effect.IMMUNITE_TYPE_DEGATS
	garde.rarete = categorie
	garde.matiere_qui_perce = matiere_qui_perce
	garde.types_degats_proteges = types
	garde.duree_type = GameConstants.EffectDuration.PERMANENT
	porteur.poser_un_effet_durable("Immunité d'essai", garde, 0)
	return garde


## Une RÉSISTANCE montée de la même façon — un pourcentage, comme partout ailleurs.
func _resistance(
	porteur: FicheEntite,
	categorie: int,
	types: Array[GameConstants.TypeDegats],
	pourcent: int,
	matiere_qui_perce: int = 0
) -> EffetCapacite:
	var garde := EffetCapacite.new()
	garde.type = GameConstants.Effect.BOOST
	garde.cible_stat = GameConstants.EffectTarget.RESISTANCE
	garde.rarete = categorie
	garde.matiere_qui_perce = matiere_qui_perce
	garde.types_degats_proteges = types
	garde.formule = str(pourcent)
	garde.duree_type = GameConstants.EffectDuration.PERMANENT
	porteur.poser_un_effet_durable("Résistance d'essai", garde, pourcent)
	return garde


## ==============================================================================
## 1. LA RÈGLE, SEULE
## ==============================================================================

## ⚠️⚠️ UNE MATIÈRE N'EST PAS UNE ÉCHELLE : elle se RECONNAÎT, elle ne se dépasse pas. L'argent perce ce qui nomme
## l'argent, jamais ce qui nomme l'adamantine — dans aucun sens. C'est ce qui la sépare de `rarete_perce`, qui est
## une supériorité, et c'est pourquoi les deux axes ne se mélangent pas.
func test_la_regle_des_matieres_est_une_reconnaissance() -> void:
	_debut("La règle des matières : même matière perce, une autre non, « aucune » jamais")
	var duo := _deux_matieres()
	_verifier(duo.size() == 2, "L'énuméré porte au moins deux matières qui se prononcent")
	if duo.size() < 2:
		_fin("La règle des matières : même matière perce, une autre non, « aucune » jamais")
		return
	var matiere_a: int = duo[0]
	var matiere_b: int = duo[1]
	var aucune := int(GameConstants.Matiere.AUCUNE)

	_verifier(
		GameConstants.matiere_perce(matiere_a, matiere_a),
		"La même matière perce la protection qui la nomme"
	)
	_verifier(
		not GameConstants.matiere_perce(matiere_a, matiere_b),
		"Une AUTRE matière ne la perce pas — les matières ne se comparent pas"
	)
	_verifier(
		not GameConstants.matiere_perce(matiere_b, matiere_a),
		"…dans aucun sens : aucune des deux ne « dépasse » l'autre"
	)
	_verifier(
		not GameConstants.matiere_perce(aucune, matiere_a),
		"Une source sans matière ne perce rien"
	)
	_verifier(
		not GameConstants.matiere_perce(matiere_a, aucune),
		"…et une protection qui ne nomme aucune matière n'est jamais percée"
	)
	_verifier(
		not GameConstants.matiere_perce(aucune, aucune),
		"Deux silences ne percent rien, même règle que la catégorie"
	)
	_fin("La règle des matières : même matière perce, une autre non, « aucune » jamais")


## ==============================================================================
## 2. LE ET DES DEUX AXES — LA RÈGLE DE L'AUTEUR
## ==============================================================================

## ⭐⭐⭐⭐⭐ « SI ON A QUELQUE CHOSE DE SPÉCIFIÉ EN MATÉRIAU ET RARETÉ ON APPLIQUE UN ET » : chaque axe que la
## protection NOMME est une condition, et tous ceux qu'elle nomme doivent être remplis. Une protection qui ne nomme
## qu'un axe se lit exactement comme avant ce second axe (classe par sa rareté seule, ou uniquement par sa matière).
func test_les_deux_axes_exiges_ensemble() -> void:
	_debut("Une protection qui nomme sa rareté ET sa matière exige les deux — c'est le ET")
	var duo := _deux_categories()
	var matieres := _deux_matieres()
	_verifier(duo.size() >= 2 and matieres.size() >= 2, "L'énuméré des raretés et celui des matières répondent")
	if duo.size() < 2 or matieres.size() < 2:
		_fin("Une protection qui nomme sa rareté ET sa matière exige les deux — c'est le ET")
		return
	var basse: int = duo[0]
	var haute: int = duo[1]
	var matiere_a: int = matieres[0]
	var sans_categorie := int(GameConstants.Rarete.AUCUN)
	var sans_matiere := int(GameConstants.Matiere.AUCUNE)

	_verifier(
		GameConstants.protection_percee(haute, matiere_a, basse, matiere_a),
		"La bonne catégorie ET la bonne matière percent la protection"
	)
	_verifier(
		not GameConstants.protection_percee(haute, sans_matiere, basse, matiere_a),
		"La catégorie seule ne suffit pas quand la protection nomme aussi une matière : c'est le ET"
	)
	_verifier(
		not GameConstants.protection_percee(sans_categorie, matiere_a, basse, matiere_a),
		"La matière seule ne suffit pas quand la protection nomme aussi une catégorie : c'est le ET"
	)
	_verifier(
		not GameConstants.protection_percee(basse, matiere_a, basse, matiere_a),
		"À catégorie ÉGALE, elle tient encore : il faut STRICTEMENT plus haut"
	)
	_verifier(
		GameConstants.protection_percee(haute, sans_matiere, basse, sans_matiere),
		"Une protection qui ne nomme que sa rareté se lit comme avant ce second axe"
	)
	_verifier(
		not GameConstants.protection_percee(haute, matiere_a, sans_categorie, sans_matiere),
		"…et une protection qui ne se prononce sur aucun des deux axes n'est jamais percée"
	)
	_fin("Une protection qui nomme sa rareté ET sa matière exige les deux — c'est le ET")


## ==============================================================================
## 3. LES DEUX JUGES DE LA FICHE : IMMUNITÉ ET RÉSISTANCE
## ==============================================================================

## ⚠️⚠️ C'EST `FicheEntite.est_immunise_au_type_de_degats` ET `get_resistance_totale` QUI LISENT LA RÈGLE, et eux
## seuls : la preuve se prend donc sur un vrai coup, par `ReglesCombat.mitiger`, qui est le chemin de tous les dégâts.
func test_une_protection_qui_nomme_les_deux_exige_les_deux() -> void:
	_debut("Immunité et résistance : la catégorie ET la matière, sinon la protection tient")
	var duo := _deux_categories()
	var matieres := _deux_matieres()
	_verifier(duo.size() >= 2 and matieres.size() >= 2, "L'énuméré des raretés et celui des matières répondent")
	if duo.size() < 2 or matieres.size() < 2:
		_fin("Immunité et résistance : la catégorie ET la matière, sinon la protection tient")
		return
	var basse: int = duo[0]
	var haute: int = duo[1]
	var matiere_a: int = matieres[0]
	var matiere_b: int = matieres[1]
	var sans_categorie := int(GameConstants.Rarete.AUCUN)
	var sans_matiere := int(GameConstants.Matiere.AUCUNE)
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
	var du_tranchant: Array[GameConstants.TypeDegats] = [tranchant]

	# ① L'IMMUNITÉ : muette sur l'axe de la matière, elle se perce comme avant ; nommée sur les deux, elle exige les
	# deux. C'est le cas du bestiaire : « immunisé aux armes non magiques QUI NE SONT PAS de l'argent ».
	var garde := _fiche("Le garde", 60)
	_immunite(garde, basse, du_tranchant, matiere_a)
	_egal(
		ReglesCombat.mitiger(20, tranchant, garde, sans_categorie, matiere_a).degats, 0,
		"La matière seule ne franchit pas l'immunité qui nomme aussi sa catégorie"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, garde, haute, sans_matiere).degats, 0,
		"…et la catégorie seule ne la franchit pas davantage : il faut les DEUX"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, garde, haute, matiere_b).degats, 0,
		"…la bonne catégorie avec une AUTRE matière ne la franchit pas non plus"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, garde, haute, matiere_a).degats, 20,
		"Les deux réunies, l'immunité est percée et les 20 entiers passent"
	)

	# ② LA RÉSISTANCE : même règle, et la protection compte encore quand une seule des deux propriétés manque.
	var peau := _fiche("La peau", 60)
	_resistance(peau, basse, du_tranchant, 50, matiere_a)
	_egal(peau.get_resistance_totale(tranchant), 50, "La résistance se lit sur la fiche (50 %)")
	_egal(
		peau.get_resistance_totale(tranchant, haute), 50,
		"Une catégorie supérieure sans la matière ne l'annule pas"
	)
	_egal(
		peau.get_resistance_totale(tranchant, sans_categorie, matiere_a), 50,
		"…et la matière sans la catégorie non plus"
	)
	_egal(
		peau.get_resistance_totale(tranchant, haute, matiere_a), 0,
		"Les deux réunies l'annulent"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, peau, haute, matiere_b).degats, 10,
		"Devant une autre matière, les 20 dégâts restent réduits de moitié"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, peau, haute, matiere_a).degats, 20,
		"…et ils passent entiers quand les deux propriétés sont réunies"
	)
	_fin("Immunité et résistance : la catégorie ET la matière, sinon la protection tient")


## ==============================================================================
## 4. LA PROTECTION QUI NE NOMME QUE LA MATIÈRE
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'AUTRE CAS : une protection qui ne nomme QUE sa matière (sa rareté reste AUCUN). Elle tombe devant une
## arme de cette matière-là, et devant elle seule — la rareté ne la remplace pas, fût-elle la plus haute de l'échelle.
## C'est le « resistance to … from weapons that aren't silvered » d'une créature qui ne craint pas la magie.
func test_une_protection_qui_ne_nomme_que_la_matiere() -> void:
	_debut("Une protection qui ne nomme que sa matière tombe devant elle, quel que soit le niveau")
	var matieres := _deux_matieres()
	_verifier(matieres.size() >= 2, "L'énuméré porte au moins deux matières qui se prononcent")
	if matieres.size() < 2:
		_fin("Une protection qui ne nomme que sa matière tombe devant elle, quel que soit le niveau")
		return
	var matiere_a: int = matieres[0]
	var matiere_b: int = matieres[1]
	var sans_categorie := int(GameConstants.Rarete.AUCUN)
	var sans_matiere := int(GameConstants.Matiere.AUCUNE)
	var plus_haute := _plus_haute_categorie()
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
	var du_tranchant: Array[GameConstants.TypeDegats] = [tranchant]

	var bete := _fiche("La bête", 60)
	_immunite(bete, sans_categorie, du_tranchant, matiere_a)
	_egal(
		ReglesCombat.mitiger(20, tranchant, bete, sans_categorie, matiere_a).degats, 20,
		"Une lame de cette matière la perce, même ordinaire et sans le moindre niveau"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, bete, sans_categorie, matiere_b).degats, 0,
		"…une autre matière ne la perce pas"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, bete, plus_haute, sans_matiere).degats, 0,
		"Une source au plus haut de l'échelle mais SANS cette matière la trouve encore fermée"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, bete, plus_haute, matiere_a).degats, 20,
		"…et elle la perce dès qu'elle porte aussi cette matière"
	)
	_fin("Une protection qui ne nomme que sa matière tombe devant elle, quel que soit le niveau")


## ==============================================================================
## 5. LE DÉFAUT NE CHANGE RIEN
## ==============================================================================

## ⚠️⚠️ LA GARANTIE DU SECOND AXE : une protection qui ne nomme AUCUNE matière — tout ce qui existe aujourd'hui — ne
## s'ouvre pas davantage parce qu'une arme porte une matière. Elle se lit exactement comme avant.
func test_le_defaut_ne_change_rien() -> void:
	_debut("Une protection qui ne nomme qu'une rareté ignore la matière de ce qui frappe")
	var duo := _deux_categories()
	var matieres := _deux_matieres()
	_verifier(duo.size() >= 2 and matieres.size() >= 1, "L'énuméré des raretés et celui des matières répondent")
	if duo.size() < 2 or matieres.is_empty():
		_fin("Une protection qui ne nomme qu'une rareté ignore la matière de ce qui frappe")
		return
	var basse: int = duo[0]
	var haute: int = duo[1]
	var matiere_a: int = matieres[0]
	var sans_categorie := int(GameConstants.Rarete.AUCUN)
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
	var du_tranchant: Array[GameConstants.TypeDegats] = [tranchant]

	var garde := _fiche("Le garde", 60)
	var protege := _immunite(garde, basse, du_tranchant)
	_egal(
		protege.matiere_qui_perce, GameConstants.Matiere.AUCUNE,
		"Le défaut d'une protection est « aucune matière »"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, garde, sans_categorie, matiere_a).degats, 0,
		"Une matière seule ne perce pas une protection qui ne la nomme pas"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, garde, haute, matiere_a).degats, 20,
		"…et une catégorie supérieure la perce comme avant, que l'arme porte une matière ou non"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, garde, haute).degats, 20,
		"Le même coup sans matière au bout donne exactement le même résultat"
	)
	_fin("Une protection qui ne nomme qu'une rareté ignore la matière de ce qui frappe")


## ==============================================================================
## 6. D'OÙ VIENT LA MATIÈRE DE CE QUI FRAPPE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA SOURCE SE PRONONCE COMME POUR LA CATÉGORIE : l'ARME TENUE pour un coup d'arme (`FicheItem.matiere`),
## la CAPACITÉ pour un pouvoir (`FicheCapacite.matiere`, le trait d'un monstre), et rien du tout quand les deux se
## taisent. ⚠️ Le coup d'arme se lit SANS RIEN LANCER — `attaquer_avec_arme` jette les dés, et demander la matière
## d'un coup ne doit pas décaler les tirages du combat.
func test_la_matiere_vient_de_l_arme_ou_de_la_capacite() -> void:
	_debut("La matière du coup vient de l'arme tenue, celle d'un pouvoir de sa capacité")
	var matieres := _deux_matieres()
	_verifier(matieres.size() >= 2, "L'énuméré porte au moins deux matières qui se prononcent")
	if matieres.size() < 2:
		_fin("La matière du coup vient de l'arme tenue, celle d'un pouvoir de sa capacité")
		return
	var matiere_a: int = matieres[0]
	var matiere_b: int = matieres[1]

	var frappeur := _fiche("La garde", 60)
	_egal(
		frappeur.get_matiere_de_l_attaque_de_base(), GameConstants.Matiere.AUCUNE,
		"Sans arme, le coup ne se prononce sur aucune matière"
	)
	_egal(
		frappeur.matiere_de_l_attaque(), GameConstants.Matiere.AUCUNE,
		"…et sans capacité non plus : les deux se taisent"
	)

	var lame := FicheItem.new()
	lame.type = GameConstants.TypeItem.ARME
	lame.nom = "Lame d'essai"
	lame.matiere = matiere_a
	lame.effet_value = "1d6"
	frappeur.equipement[GameConstants.SlotType.MAIN_D] = lame

	_egal(
		frappeur.get_matiere_de_l_attaque_de_base(), matiere_a,
		"L'arme tenue donne sa matière, sans rien lancer"
	)
	_egal(
		int(frappeur.attaquer_avec_arme().get("matiere", GameConstants.Matiere.AUCUNE)), matiere_a,
		"…et elle PART AVEC LE COUP, comme sa rareté"
	)
	_egal(
		frappeur.matiere_de_l_attaque(), matiere_a,
		"Un coup d'arme n'a pas de capacité : c'est donc son arme qui se prononce"
	)

	# ⭐⭐ Le POUVOIR l'emporte sur l'arme quand il y en a un — et s'il n'annonce rien, c'est le silence, pas l'arme.
	var sort := FicheCapacite.new()
	sort.nom = "Trait d'essai"
	_egal(
		frappeur.matiere_de_l_attaque(sort), GameConstants.Matiere.AUCUNE,
		"Une capacité qui ne nomme aucune matière ne prend pas celle de l'arme tenue"
	)
	sort.matiere = matiere_b
	_egal(
		frappeur.matiere_de_l_attaque(sort), matiere_b,
		"Quand une capacité est lancée, c'est SA matière qui frappe"
	)
	_fin("La matière du coup vient de l'arme tenue, celle d'un pouvoir de sa capacité")


## ==============================================================================
## 7. L'IA JUGE AVEC LA MATIÈRE DE SA SOURCE
## ==============================================================================

## ⭐⭐⭐⭐⭐ SANS ELLE, L'IA ÉCARTERAIT UNE CIBLE QUE SON ARME D'ARGENT TRAVERSE — le pendant exact de la catégorie
## (voir `Tests/test_categories_de_niveau.gd`, face 8). Le juge est `ReglesCombat.la_cible_repond_au_pouvoir`, et le
## tirage au poids est la seconde porte (`IaDeMonstre.cible_ponderee_dans`).
## ⚠️ Les seuils employés viennent du jeu (sa constante, et les 100 % que le tirage écarte) : aucun n'est inventé ici.
func test_l_ia_juge_avec_la_matiere_de_sa_source() -> void:
	_debut("L'IA écarte une cible protégée, sauf si la matière de sa source la perce")
	var matieres := _deux_matieres()
	_verifier(matieres.size() >= 2, "L'énuméré porte au moins deux matières qui se prononcent")
	if matieres.size() < 2:
		_fin("L'IA écarte une cible protégée, sauf si la matière de sa source la perce")
		return
	var matiere_a: int = matieres[0]
	var matiere_b: int = matieres[1]
	var sans_categorie := int(GameConstants.Rarete.AUCUN)
	var sans_matiere := int(GameConstants.Matiere.AUCUNE)
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
	var du_tranchant: Array[GameConstants.TypeDegats] = [tranchant]
	var regles: ReglesCombat = ReglesD100.new()

	# ① LE JUGE DE L'IA : la cible encaisse PLUS que le seuil qui la fait écarter, et seule la matière nommée par sa
	# protection la perce (sa rareté est muette : c'est le cas « that aren't silvered »).
	var coriace := _fiche("La coriace", 60)
	_resistance(
		coriace, sans_categorie, du_tranchant,
		GameConstants.RESISTANCE_QUI_ECARTE_UNE_CIBLE + 1, matiere_a
	)

	var coup := FicheCapacite.new()
	coup.nom = "Coup d'essai"
	var params := ParametresD100.new()
	params.element_touche = tranchant
	coup.parametres_d100 = params

	var bete := _fiche("La bête", 60)
	_verifier(
		not regles.la_cible_repond_au_pouvoir(bete, coup, coriace),
		"Sans matière, l'IA écarte la cible que son coup ne perce pas"
	)
	_egal(coup.matiere, GameConstants.Matiere.AUCUNE, "…et le pouvoir se tait, c'est le défaut")
	coup.matiere = matiere_b
	_verifier(
		not regles.la_cible_repond_au_pouvoir(bete, coup, coriace),
		"Une AUTRE matière ne la lui rend pas"
	)
	coup.matiere = matiere_a
	_verifier(
		regles.la_cible_repond_au_pouvoir(bete, coup, coriace),
		"La matière que la protection nomme la perce : l'IA GARDE la cible"
	)

	# ② LE TIRAGE AU POIDS, cent fois : jamais la protégée quand la source se tait, au moins une fois dès qu'elle
	# porte la bonne matière — avec deux poids voisins, ne pas la voir cent fois de suite n'a pas de hasard qui
	# l'explique.
	var insensible := _fiche("L'insensible", 60)
	_resistance(insensible, sans_categorie, du_tranchant, 100, matiere_a)
	var ordinaire := _fiche("L'ordinaire", 60)
	var equipe: Array[FicheEntite] = [insensible, ordinaire]

	var pris_sans_matiere := false
	for i in 100:
		if IaDeMonstre.cible_ponderee_dans(equipe, tranchant, sans_categorie, sans_matiere) == insensible:
			pris_sans_matiere = true
	_verifier(not pris_sans_matiere, "Sans matière, le tirage ne prend JAMAIS la protégée")

	var pris_avec_matiere := false
	for i in 100:
		if IaDeMonstre.cible_ponderee_dans(equipe, tranchant, sans_categorie, matiere_a) == insensible:
			pris_avec_matiere = true
	_verifier(pris_avec_matiere, "…et la matière que sa protection nomme la lui rend")

	_fin("L'IA écarte une cible protégée, sauf si la matière de sa source la perce")


## ==============================================================================
## 8. LA « DR n » SE FRANCHE PAR LA MATIÈRE AUSSI
## ==============================================================================

## ⭐⭐⭐⭐⭐ « as-tu aussi ajouté la matière au dr ? » (10 janv. 2027). La « DR n » de la fiche a désormais DEUX axes :
## `drlevel` (la catégorie, seuil INCLUSIF, proche du « DR n/magie ») et `drmatiere` (la matière, égalité) — et le ET de
## l'auteur s'y applique comme partout : quand la DR nomme les deux, il faut les deux pour la franchir.
## ⚠️ L'ER N'Y TOUCHE PAS : la résistance élémentaire reste un pourcentage et n'a qu'un seuil de catégorie (`erlevel`),
## décision de l'auteur : « uniquement le dr évidemment rien à voir avec er cette fois ».
func test_la_dr_se_franche_par_la_matiere() -> void:
	_debut("La « DR n » de la fiche se franchit par la catégorie ET par la matière")
	var duo := _deux_categories()
	var matieres := _deux_matieres()
	_verifier(duo.size() >= 2 and matieres.size() >= 2, "L'énuméré des raretés et celui des matières répondent")
	if duo.size() < 2 or matieres.size() < 2:
		_fin("La « DR n » de la fiche se franchit par la catégorie ET par la matière")
		return
	var basse: int = duo[0]
	var haute: int = duo[1]
	var matiere_a: int = matieres[0]
	var matiere_b: int = matieres[1]
	var plus_haute := _plus_haute_categorie()
	var sans_categorie := int(GameConstants.Rarete.AUCUN)
	var sans_matiere := int(GameConstants.Matiere.AUCUNE)
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT

	var cible := _fiche("Le cuirassé", 60)
	cible.dr = 5
	_egal(cible.drmatiere, GameConstants.Matiere.AUCUNE, "Le défaut de la matière de la DR est « aucune »")
	_egal(cible.get_reduction_totale(tranchant), 5, "La DR de la fiche se lit (5 points)")
	_egal(ReglesCombat.mitiger(20, tranchant, cible).degats, 15, "20 dégâts moins 5 de DR : la DR s'applique")

	# ① LA MATIÈRE SEULE : elle franchit la DR, et rien d'autre ne la franchit — pas même une source au sommet de
	# l'échelle qui n'a pas cette matière.
	cible.drmatiere = matiere_a
	_egal(
		cible.get_reduction_totale(tranchant, sans_categorie, matiere_a), 0,
		"Une arme de cette matière franchit la DR"
	)
	_egal(
		cible.get_reduction_totale(tranchant, sans_categorie, matiere_b), 5,
		"…une autre matière ne la franchit pas"
	)
	_egal(
		cible.get_reduction_totale(tranchant, plus_haute, sans_matiere), 5,
		"…et une source au sommet de l'échelle mais SANS cette matière non plus"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, cible, sans_categorie, matiere_a).degats, 20,
		"Le coup passe alors sans être réduit"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, cible, plus_haute, sans_matiere).degats, 15,
		"…et la DR retire ses 5 points à qui ne porte pas sa matière"
	)

	# ② LES DEUX AXES : le ET de l'auteur — il faut la catégorie annoncée ET la matière annoncée.
	cible.drlevel = haute
	_egal(
		cible.get_reduction_totale(tranchant, haute, sans_matiere), 5,
		"La catégorie seule ne suffit plus quand la matière est nommée"
	)
	_egal(
		cible.get_reduction_totale(tranchant, sans_categorie, matiere_a), 5,
		"…et la matière seule ne suffit pas quand la catégorie l'est aussi"
	)
	_egal(cible.get_reduction_totale(tranchant, haute, matiere_a), 0, "Les deux réunies la franchissent")
	_egal(cible.get_reduction_totale(tranchant, basse, matiere_a), 5, "À catégorie trop basse, la DR tient encore")
	_egal(cible.get_reduction_totale(tranchant, haute, matiere_b), 5, "À mauvaise matière, elle tient aussi")
	_egal(
		ReglesCombat.mitiger(20, tranchant, cible, haute, matiere_a).degats, 20,
		"Le coup passe entier quand les deux propriétés sont réunies"
	)

	# ③ L'ER N'A PAS DE MATIÈRE : la matière de ce qui frappe ne la touche pas d'un pourcent.
	var peau := _fiche("La peau", 60)
	peau.er = 50
	_egal(
		peau.get_resistance_totale(GameConstants.TypeDegats.FEU, sans_categorie, matiere_a), 50,
		"La matière de ce qui frappe ne change rien à l'ER"
	)
	_fin("La « DR n » de la fiche se franchit par la catégorie ET par la matière")
