extends Node

## ⭐⭐⭐⭐⭐ LES CATÉGORIES DE NIVEAU — « UNE SOURCE DE CATÉGORIE SUPÉRIEURE IGNORE UNE PROTECTION INFÉRIEURE ».
##
## Demande de l'auteur, ses mots (7 janv. 2027) : « j'aimerais ajouter une catégorie de niveau en quelque sorte aux
## effets et armes. […] pour que si la source a une catégorie supérieure à celle d'une résistance ou d'une immunité à
## un type de dégâts, elle l'ignore […] par défaut aucune catégorie, ce qui veut dire que rien ne bypasse les
## protections actuelles ». Et ses réponses aux trois questions de conception : une catégorie est exigée DES DEUX
## CÔTÉS, elle se pose sur l'EFFET, sur l'OBJET et sur le SORT, et l'échelle est UNIQUE (celle des couleurs, avec
## « aucune » en tête).
##
## ⚠️⚠️ CE QUE CES ESSAIS ÉPROUVENT EST LE MÉCANISME, ET RIEN D'AUTRE : la règle (`GameConstants.rarete_perce`), le
## fait qu'une immunité comme une résistance s'ouvrent devant plus haut qu'elles, l'héritage de la capacité vers ses
## effets, la catégorie qui part avec un coup d'arme, et surtout le DÉFAUT — « aucun » des deux côtés — qui ne laisse
## rien passer.
## ⭐ LES CATÉGORIES EMPLOYÉES SE LISENT DANS L'ÉNUMÉRÉ, jamais écrites ici : elles disent seulement « celle-ci est
## au-dessus de celle-là », donc une valeur ajoutée demain ne fait pas tomber ces essais.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les protections sont montées ici. Rien n'est sauvé.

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


## ⭐⭐ LES DEUX CATÉGORIES DE L'ÉCHELLE QUI SERVENT ICI — la première qui SE PRONONCE et celle qui la suit, donc
## strictement AU-DESSUS. Elles sont LUES dans l'énuméré, jamais écrites : si l'échelle change de forme, ce sont
## elles qui suivent, pas l'essai.
## ⚠️ « AUCUN » EST ÉCARTÉ : c'est le défaut, le prendre pour « la plus basse » ne prouverait rien de la règle.
func _deux_categories() -> Array[int]:
	var duo: Array[int] = []
	for valeur in GameConstants.Rarete.values():
		if int(valeur) == int(GameConstants.Rarete.AUCUN):
			continue
		duo.append(int(valeur))
		if duo.size() == 2:
			break
	return duo


## Une IMMUNITÉ montée à la main et posée sur son porteur : c'est le chemin d'une protection qui SE LANCE (voir
## ApplicationEffets pour celle qui tombe d'une capacité). ⚠️ Sa catégorie et ses types sont écrits AVANT la pose,
## comme la donnée les écrit.
func _immunite(porteur: FicheEntite, categorie: int, types: Array[GameConstants.TypeDegats]) -> EffetCapacite:
	var garde := EffetCapacite.new()
	garde.type = GameConstants.Effect.IMMUNITE_TYPE_DEGATS
	garde.rarete = categorie
	garde.types_degats_proteges = types
	garde.duree_type = GameConstants.EffectDuration.PERMANENT
	porteur.poser_un_effet_durable("Immunité d'essai", garde, 0)
	return garde


## Une RÉSISTANCE montée de la même façon — un pourcentage, comme partout ailleurs (`RESISTANCE`, et non `ABSORPTION`,
## qui est la même grandeur au-dessus de 100 %).
func _resistance(porteur: FicheEntite, categorie: int, types: Array[GameConstants.TypeDegats], pourcent: int) -> EffetCapacite:
	var garde := EffetCapacite.new()
	garde.type = GameConstants.Effect.BOOST
	garde.cible_stat = GameConstants.EffectTarget.RESISTANCE
	garde.rarete = categorie
	garde.types_degats_proteges = types
	garde.formule = str(pourcent)
	garde.duree_type = GameConstants.EffectDuration.PERMANENT
	porteur.poser_un_effet_durable("Résistance d'essai", garde, pourcent)
	return garde


## ==============================================================================
## 1. LA RÈGLE, SEULE
## ==============================================================================

## La règle vit une fois, dans `GameConstants.rarete_perce`, et tout le reste la lit : la résistance, l'immunité et
## la résistance fixe d'un objet. Ce que l'auteur a tranché, et que cet essai fixe : PLUS HAUT PERCE, plus bas non,
## égalité non, et « aucun » ne perce rien — même pas une protection qui ne se prononce pas non plus.
func test_la_regle_est_la_meme_pour_tout_le_monde() -> void:
	_debut("La règle des catégories : plus haut perce, plus bas non, et « aucun » jamais")
	var duo := _deux_categories()
	_verifier(duo.size() == 2, "L'échelle porte au moins deux catégories qui se prononcent")
	if duo.size() < 2:
		_fin("La règle des catégories : plus haut perce, plus bas non, et « aucun » jamais")
		return
	var basse: int = duo[0]
	var haute: int = duo[1]

	_verifier(GameConstants.rarete_perce(haute, basse), "Une catégorie supérieure perce une inférieure")
	_verifier(not GameConstants.rarete_perce(basse, haute), "…et l'inférieure ne perce pas la supérieure")
	_verifier(not GameConstants.rarete_perce(basse, basse), "Une catégorie ne perce pas la sienne : il faut plus haut")
	_verifier(
		not GameConstants.rarete_perce(GameConstants.Rarete.AUCUN, basse),
		"« Aucun » ne perce rien, d'aucun côté"
	)
	_verifier(
		not GameConstants.rarete_perce(haute, GameConstants.Rarete.AUCUN),
		"…et rien ne perce « aucun » : c'est la promesse qui protège tout l'existant"
	)

	_fin("La règle des catégories : plus haut perce, plus bas non, et « aucun » jamais")


## ==============================================================================
## 2. UNE IMMUNITÉ DEVANT PLUS HAUT QU'ELLE
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'IMMUNITÉ EST ABSOLUE, SAUF DEVANT PLUS HAUT QU'ELLE (voir FicheEntite.est_immunise_au_type_de_degats, la
## porte, et ReglesCombat.mitiger, qui l'appelle en premier) : la même catégorie et tout ce qui est en dessous s'y
## arrêtent, la supérieure passe ENTIÈRE — la protection ne compte alors pas d'un point.
func test_une_immunite_se_perce_par_une_categorie_superieure() -> void:
	_debut("Une immunité s'ouvre devant une catégorie supérieure, et devant elle seule")
	var duo := _deux_categories()
	var basse: int = duo[0]
	var haute: int = duo[1]
	var feu: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var du_feu: Array[GameConstants.TypeDegats] = [feu]

	var cible := _fiche("Le golem", 60)
	var garde := _immunite(cible, basse, du_feu)
	_egal(garde.rarete, basse, "L'immunité porte sa catégorie")

	var muette := ReglesCombat.mitiger(20, feu, cible)
	_egal(muette.degats, 0, "Sans catégorie en face, l'immunité tient")
	_verifier(muette.immunise, "…et la fiche le dit")

	var egale := ReglesCombat.mitiger(20, feu, cible, basse)
	_egal(egale.degats, 0, "À catégorie ÉGALE, elle tient encore : il faut STRICTEMENT plus haut")
	_verifier(egale.immunise, "…et c'est toujours une immunité")

	_verifier(not cible.est_immunise_au_type_de_degats(feu, haute), "La catégorie supérieure la traverse")
	var percee := ReglesCombat.mitiger(20, feu, cible, haute)
	_egal(percee.degats, 20, "…et le feu passe entier : une protection percée ne compte pas d'un point")
	_verifier(not percee.immunise, "…car elle n'est plus une immunité pour cette source-là")

	_fin("Une immunité s'ouvre devant une catégorie supérieure, et devant elle seule")


## ==============================================================================
## 3. UNE RÉSISTANCE DEVANT PLUS HAUT QU'ELLE
## ==============================================================================

## La MÊME règle, sur l'autre grandeur défensive — et c'est le même endroit qui la lit
## (`FicheEntite.get_resistance_totale`, qui sert la mitigation, l'aperçu et l'IA).
func test_une_resistance_se_perce_par_une_categorie_superieure() -> void:
	_debut("Une résistance s'ouvre devant une catégorie supérieure, et devant elle seule")
	var duo := _deux_categories()
	var basse: int = duo[0]
	var haute: int = duo[1]
	var feu: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var du_feu: Array[GameConstants.TypeDegats] = [feu]

	var cible := _fiche("Le salamandrin", 60)
	_resistance(cible, basse, du_feu, 50)

	_egal(cible.get_resistance_totale(feu), 50, "La résistance se lit sur la fiche (50 %)")
	_egal(cible.get_resistance_totale(feu, basse), 50, "À catégorie égale, elle compte")
	_egal(cible.get_resistance_totale(feu, haute), 0, "…et une catégorie supérieure l'annule")
	_egal(ReglesCombat.mitiger(20, feu, cible).degats, 10, "Sans catégorie en face : 20 moins 50 %")
	_egal(ReglesCombat.mitiger(20, feu, cible, haute).degats, 20, "…et 20 entiers quand elle est percée")

	_fin("Une résistance s'ouvre devant une catégorie supérieure, et devant elle seule")


## ==============================================================================
## 4. LE DÉFAUT NE PERCE RIEN — DANS LES DEUX SENS
## ==============================================================================

## ⭐⭐⭐⭐⭐ C'EST LA GARANTIE DE TOUT CE QUI EXISTE AUJOURD'HUI : rien ne se prononce (le défaut est « aucun » partout),
## donc rien ne change. Et une donnée qui se prononce d'un seul côté ne perce pas davantage : il faut les DEUX.
func test_le_defaut_ne_perce_rien() -> void:
	_debut("Sans catégorie, rien ne perce rien — ni d'un côté, ni de l'autre")
	var duo := _deux_categories()
	var haute: int = duo[1]
	var froid: GameConstants.TypeDegats = GameConstants.TypeDegats.FROID
	var du_froid: Array[GameConstants.TypeDegats] = [froid]

	# ① Une protection CLASSÉE qu'aucune source ne vient percer : la source muette ne perce pas.
	var protege := _fiche("Le sage", 60)
	_immunite(protege, haute, du_froid)
	var muette := ReglesCombat.mitiger(20, froid, protege)
	_egal(muette.degats, 0, "Une source SANS catégorie ne traverse pas une protection classée")
	_verifier(muette.immunise, "…et l'immunité tient")

	# ② Une protection MUETTE qu'une source classée vient frapper : elle tient aussi — l'auteur a tranché « il faut
	# une catégorie des DEUX côtés ».
	var ordinaire := _fiche("L'ordinaire", 60)
	var sans_categorie := _immunite(ordinaire, GameConstants.Rarete.AUCUN, du_froid)
	_egal(sans_categorie.rarete, GameConstants.Rarete.AUCUN, "Le défaut d'une protection est « aucun »")
	var classe := ReglesCombat.mitiger(20, froid, ordinaire, haute)
	_egal(classe.degats, 0, "Une source classée ne traverse pas une protection qui se tait")
	_verifier(classe.immunise, "…et c'est bien le défaut qui le garantit")

	# ③ Et sur une RÉSISTANCE, la même paire : le sens importe peu, la règle est la même.
	var resistant := _fiche("Le cuirassé", 60)
	_resistance(resistant, GameConstants.Rarete.AUCUN, du_froid, 50)
	_egal(resistant.get_resistance_totale(froid, haute), 50, "Une résistance muette n'est pas percée non plus")

	_fin("Sans catégorie, rien ne perce rien — ni d'un côté, ni de l'autre")


## ==============================================================================
## 5. D'OÙ VIENT LA CATÉGORIE DE LA SOURCE
## ==============================================================================

## ⭐⭐⭐ L'HÉRITAGE DEMANDÉ PAR L'AUTEUR : un effet prend la PLUS HAUTE de la sienne et de celle de sa CAPACITÉ — un
## sort classé frappe donc en classé sans qu'on coche quoi que ce soit sur chacun de ses effets, et un effet qui se
## prononce plus haut que son sort garde sa voix (voir `EffetCapacite.categorie_de_la_source`).
func test_la_categorie_vient_de_l_effet_ou_de_la_capacite() -> void:
	_debut("La catégorie de la source est la plus haute de l'effet et de sa capacité")
	var duo := _deux_categories()
	var basse: int = duo[0]
	var haute: int = duo[1]

	var sort := FicheCapacite.new()
	sort.rarete = haute
	var effet := EffetCapacite.new()
	_egal(effet.rarete, GameConstants.Rarete.AUCUN, "Un effet neuf ne se prononce pas : c'est le défaut")
	_egal(effet.categorie_de_la_source(sort), haute, "…et il prend celle de la capacité qui le lance")

	effet.rarete = basse
	_egal(effet.categorie_de_la_source(sort), haute, "Un effet plus bas que son sort laisse parler le sort")
	_egal(effet.categorie_de_la_source(), basse, "Sans capacité, c'est la sienne qui répond")
	_egal(effet.categorie_de_la_source(null), basse, "…et une capacité absente ne change rien")

	effet.rarete = GameConstants.Rarete.DIVIN
	_egal(
		effet.categorie_de_la_source(sort), GameConstants.Rarete.DIVIN,
		"Un effet qui se prononce plus haut que son sort garde SA catégorie : c'est la plus haute qui gagne"
	)

	_fin("La catégorie de la source est la plus haute de l'effet et de sa capacité")


## ==============================================================================
## 6. LE COUP D'ARME SE PRONONCE PAR SON ARME
## ==============================================================================

## ⭐⭐⭐⭐⭐ « UNE ARME NE PRODUIT PAS FORCÉMENT UN EFFET, ELLE PEUT JUSTE ÊTRE UNE ARME » (l'auteur) : un coup d'arme
## n'a donc pas de capacité à qui demander sa catégorie — c'est l'ARME qui répond, et elle PART AVEC LE COUP
## (`attaquer_avec_arme`, la même porte que son type de dégâts, et sans rien lancer).
func test_un_coup_d_arme_annonce_la_categorie_de_son_arme() -> void:
	_debut("Le coup d'arme se prononce par son arme, et sans capacité")
	var duo := _deux_categories()
	var haute: int = duo[1]

	var frappeur := _fiche("La garde", 60)
	_egal(
		frappeur.get_categorie_de_l_attaque_de_base(), GameConstants.Rarete.AUCUN,
		"Sans arme, le coup ne se prononce pas"
	)
	_egal(
		frappeur.categorie_de_l_attaque(), GameConstants.Rarete.AUCUN,
		"…et sans capacité non plus : les deux se taisent"
	)

	var lame := FicheItem.new()
	lame.type = GameConstants.TypeItem.ARME
	lame.nom = "Lame d'essai"
	lame.rarete = haute
	lame.effet_value = "1d6"
	frappeur.equipement[GameConstants.SlotType.MAIN_D] = lame

	_egal(
		frappeur.get_categorie_de_l_attaque_de_base(), haute,
		"L'arme tenue donne sa catégorie, sans rien lancer"
	)
	_egal(
		int(frappeur.attaquer_avec_arme().get("rarete", GameConstants.Rarete.AUCUN)), haute,
		"…et elle PART AVEC LE COUP, comme son type de dégâts"
	)
	_egal(
		int(frappeur.categorie_de_l_attaque()), haute,
		"Un coup d'arme n'a pas de capacité : c'est donc son arme qui se prononce"
	)

	# ⭐⭐ Et le SORT l'emporte sur l'arme quand il y en a un : c'est SA catégorie qui frappe, pas celle de l'objet.
	var sort := FicheCapacite.new()
	sort.rarete = duo[0]
	_egal(
		frappeur.categorie_de_l_attaque(sort), duo[0],
		"Quand une capacité est lancée, c'est sa catégorie qui frappe — pas celle de l'arme tenue"
	)

	_fin("Le coup d'arme se prononce par son arme, et sans capacité")


## ==============================================================================
## 7. LA PROTECTION D'UN OBJET SE PRONONCE PAR L'OBJET
## ==============================================================================

## ⚠️⚠️ LES RÉSISTANCES FIXES D'UN OBJET NE SONT PAS UN EFFET (`FicheItem.bonus_resistances`) : leur catégorie est
## donc celle de l'OBJET, et c'est elle qui décide de ce qui les perce — sinon une armure de légende se percerait
## comme une armure de cuir.
func test_la_resistance_d_un_objet_se_perce_par_sa_categorie() -> void:
	_debut("La résistance fixe d'un objet se perce par la catégorie de l'objet")
	var duo := _deux_categories()
	var basse: int = duo[0]
	var haute: int = duo[1]
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT

	var porteur := _fiche("Le porte-bouclier", 60)
	var bouclier := FicheItem.new()
	bouclier.type = GameConstants.TypeItem.ARMURE
	bouclier.nom = "Bouclier d'essai"
	bouclier.rarete = basse
	# ⚠️ LE LITTÉRAL, PAS UNE VARIABLE : la résistance d'un objet est un dictionnaire TYPÉ (ses clés sont des types
	# de dégâts, voir `_validate_property` de FicheItem), et un dictionnaire nu ne s'y assigne pas.
	bouclier.bonus_resistances = { GameConstants.TypeDegats.TRANCHANT: 50 }
	porteur.equipement[GameConstants.SlotType.MAIN_G] = bouclier

	_egal(porteur.get_resistance_totale(tranchant), 50, "La résistance de l'objet se lit sur son porteur")
	_egal(porteur.get_resistance_totale(tranchant, basse), 50, "À catégorie égale, elle tient")
	_egal(porteur.get_resistance_totale(tranchant, haute), 0, "Une source supérieure la traverse")
	_verifier(
		porteur.get_resistance_totale(tranchant, GameConstants.Rarete.AUCUN) == 50,
		"…et une source muette ne la traverse jamais — c'est la garantie du défaut"
	)
	_egal(ReglesCombat.mitiger(20, tranchant, porteur, haute).degats, 20, "Le coup perce alors sans être réduit")

	_fin("La résistance fixe d'un objet se perce par la catégorie de l'objet")
