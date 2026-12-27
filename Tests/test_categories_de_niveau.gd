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


## Une ER POSÉE SUR SON PORTEUR, dans la catégorie qu'on lui donne : c'est la moitié « effets » de la règle ER — l'autre
## étant le champ `er` de la fiche — et elle sert à montrer que `erlevel` les emporte TOUTES LES DEUX d'un coup, comme
## `drlevel` le fait pour la DR de la fiche et de ses effets.
func _er(porteur: FicheEntite, categorie: int, valeur: int) -> EffetCapacite:
	var cape := EffetCapacite.new()
	cape.type = GameConstants.Effect.BOOST
	cape.cible_stat = GameConstants.EffectTarget.ER
	cape.rarete = categorie
	cape.duree_type = GameConstants.EffectDuration.PERMANENT
	porteur.poser_un_effet_durable("ER d'essai", cape, valeur)
	return cape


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


## ==============================================================================
## 8. L'IA JUGE AVEC LA CATÉGORIE DE SA SOURCE
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'IA JUGE UNE CIBLE AVEC LA CATÉGORIE DE SA SOURCE (7 janv. 2027 — demande de l'auteur : « tu peux câbler
## 2 »). Sans elle, elle ÉCARTAIT une cible que son pouvoir traverse, et visait donc plus bas que son dû.
##
## C'est `ReglesCombat.la_cible_repond_au_pouvoir` qui juge — le SEUL juge de l'IA, celui que les deux écrans appellent
## par leur porte `cibles_du_pouvoir` (voir `Combat.calculer_action_ia`) — et il lit la résistance À L'ÉLÉMENT DE
## TOUCHE du pouvoir, avec la catégorie de l'ATTAQUANT (sa capacité, sinon son arme).
## ⚠️ Les deux seuils employés ici viennent du jeu : celui de l'écartement se lit dans SA constante, et l'insensibilité
## (100 %) est celle que le tirage au poids écarte — aucun nombre n'est inventé par l'essai.
func test_l_ia_juge_une_cible_avec_la_categorie_de_sa_source() -> void:
	_debut("L'IA écarte une cible résistante, sauf si sa source perce sa protection")
	var duo := _deux_categories()
	var basse: int = duo[0]
	var haute: int = duo[1]
	var feu: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var du_feu: Array[GameConstants.TypeDegats] = [feu]

	var regles: ReglesCombat = ReglesD100.new()

	# ① LE JUGE DE L'IA. La cible encaisse PLUS que le seuil qui la fait écarter — un point de plus suffit, et le
	# seuil se lit dans sa constante.
	var coriace := _fiche("La coriace", 60)
	_resistance(coriace, basse, du_feu, GameConstants.RESISTANCE_QUI_ECARTE_UNE_CIBLE + 1)

	# Le pouvoir frappe par le FEU — c'est son ÉLÉMENT DE TOUCHE qui décide, et l'attaquant est une créature
	# ordinaire dont le pouvoir ne se prononce pas encore.
	var souffle := FicheCapacite.new()
	souffle.nom = "Souffle d'essai"
	var params := ParametresD100.new()
	params.element_touche = feu
	souffle.parametres_d100 = params

	var bete := _fiche("La bête", 60)
	_verifier(
		not regles.la_cible_repond_au_pouvoir(bete, souffle, coriace),
		"Sans catégorie, l'IA écarte la cible qui n'encaisse pas assez"
	)
	_egal(souffle.rarete, GameConstants.Rarete.AUCUN, "…et le pouvoir se tait, c'est le défaut")

	souffle.rarete = haute
	_verifier(
		regles.la_cible_repond_au_pouvoir(bete, souffle, coriace),
		"Un pouvoir d'une catégorie supérieure perce la protection : l'IA GARDE la cible"
	)

	souffle.rarete = basse
	_verifier(
		not regles.la_cible_repond_au_pouvoir(bete, souffle, coriace),
		"À catégorie égale, elle l'écarte comme avant — c'est la règle des deux côtés"
	)

	# ② LE TIRAGE AU POIDS DU CIBLAGE, la seconde porte de l'IA (voir IaDeMonstre.cible_ponderee_dans). Sa règle se
	# voit sur une équipe de DEUX : l'une insensible au feu (100 %, le seuil qu'il écarte), l'autre ordinaire.
	var insensible := _fiche("L'insensible", 60)
	_resistance(insensible, basse, du_feu, 100)
	var ordinaire := _fiche("L'ordinaire", 60)
	var equipe: Array[FicheEntite] = [insensible, ordinaire]

	# ⚠️ Le tirage est AU SORT : on ne peut donc pas prouver « il ne la prend pas » sur un seul appel, mais sur une
	# suite — cent appels. Jamais elle tant que la catégorie se tait, et au moins une fois dès qu'elle perce : avec
	# deux poids voisins, ne pas la voir cent fois de suite n'a pas de hasard qui l'explique.
	var pris_sans_categorie := false
	for i in 100:
		if IaDeMonstre.cible_ponderee_dans(equipe, feu, GameConstants.Rarete.AUCUN) == insensible:
			pris_sans_categorie = true
	_verifier(pris_sans_categorie == false, "Sans catégorie, le tirage ne prend JAMAIS l'insensible")

	var pris_avec_categorie := false
	for i in 100:
		if IaDeMonstre.cible_ponderee_dans(equipe, feu, haute) == insensible:
			pris_avec_categorie = true
	_verifier(pris_avec_categorie, "…et une source d'une catégorie supérieure la lui rend")

	_fin("L'IA écarte une cible résistante, sauf si sa source perce sa protection")


## ==============================================================================
## 9. LA « DR n » SE FRANCHIT À PARTIR DE `drlevel`
## ==============================================================================

## ⭐⭐⭐⭐⭐ « DR n/MAGIE » — LE CHAMP QUI ATTENDAIT DEPUIS TOUJOURS (7 janv. 2027 — demande de l'auteur : « tu pourras
## également câbler drlevel, c'est un paramètre qu'on a mais qui n'a jamais été câblé »).
##
## C'est la réduction PLATE de la fiche — des points retirés aux trois types physiques (`FicheEntite.dr`) — et
## `drlevel` NOMME LA PREMIÈRE CATÉGORIE QUI LA FRANCHIT : `MAGIQUE` s'écrit donc comme le « DR n/magie » d'un bloc
## de statistiques, et tout ce qui est au moins magique passe. ⚠️ Le seuil est INCLUSIF, et `0` — le défaut de tout
## ce qui existe — veut dire « jamais franchie ».
func test_la_dr_se_franchit_a_partir_de_drlevel() -> void:
	_debut("La « DR n » de la fiche se franchit à partir du niveau que dit drlevel")
	var duo := _deux_categories()
	var basse: int = duo[0]
	var haute: int = duo[1]
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
	var feu: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU

	var cible := _fiche("Le cuirassé", 60)
	cible.dr = 5

	# ① LE DÉFAUT : `drlevel` à zéro, la DR tient devant tout le monde — c'est ce que porte tout le catalogue.
	_egal(cible.drlevel, 0, "Le défaut de drlevel est « jamais franchie »")
	_egal(cible.get_reduction_totale(tranchant), 5, "La DR de la fiche se lit (5 points)")
	_egal(cible.get_reduction_totale(tranchant, haute), 5, "…et aucune catégorie ne la franchit tant qu'il se tait")
	_egal(
		ReglesCombat.mitiger(20, tranchant, cible, haute).degats, 15,
		"20 dégâts tranchants moins 5 de DR : la catégorie n'y change encore rien"
	)

	# ② LE SEUIL NOMME LE PREMIER NIVEAU QUI PASSE : celui-là, et tout ce qui est au-dessus.
	cible.drlevel = haute
	_egal(
		cible.get_reduction_totale(tranchant, basse), 5,
		"En dessous du niveau annoncé, la DR tient"
	)
	_egal(
		cible.get_reduction_totale(tranchant, haute), 0,
		"Au niveau annoncé, elle est franchie : le seuil est INCLUSIF, comme « DR n/magie »"
	)
	_egal(
		cible.get_reduction_totale(tranchant), 5,
		"…et une source qui ne se prononce pas reste en dessous"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, cible, haute).degats, 20,
		"20 entiers quand elle est franchie : la réduction ne compte plus d'un point"
	)
	_egal(
		ReglesCombat.mitiger(20, tranchant, cible, basse).degats, 15,
		"…et 15 quand elle ne l'est pas — la contre-épreuve du même coup"
	)

	# ③ ELLE NE COUVRE QUE LES TROIS TYPES PHYSIQUES, et cette règle-là ne bouge pas : le feu passe déjà sans elle.
	_egal(cible.get_reduction_totale(feu, haute), 0, "Le feu n'est pas un type physique : la DR ne le couvre pas")

	_fin("La « DR n » de la fiche se franchit à partir du niveau que dit drlevel")


## ==============================================================================
## 10. LA « ER n » SE FRANCHIT À PARTIR DE `erlevel`
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE PENDANT ÉLÉMENTAIRE DU BLOC PRÉCÉDENT (7 janv. 2027 — « pour er et erlevel oui on peut faire »).
##
## `FicheEntite.er` est la résistance ÉLÉMENTAIRE de la fiche : un POURCENTAGE — jamais des points, c'est la différence
## avec `dr` — sur la CATÉGORIE ER, c'est-à-dire les cinq éléments de `GameConstants.TYPES_ELEMENTAIRES` (feu, froid,
## électricité, acide, poison). `erlevel` NOMME LA PREMIÈRE CATÉGORIE QUI LA FRANCHIT, seuil INCLUSIF, et `0` — le défaut
## de tout ce qui existe — veut dire « jamais franchie ».
##
## ⚠️ LA CATÉGORIE EST LUE DANS LA CONSTANTE, jamais recopiée : l'essai éprouve le MÉCANISME (toute la catégorie est
## couverte, franchie à partir du niveau annoncé, champ et effet emportés ensemble), pas la liste du jour.
func test_l_er_se_franchit_a_partir_de_erlevel() -> void:
	_debut("La « ER n » de la fiche se franchit à partir du niveau que dit erlevel")
	var duo := _deux_categories()
	var basse: int = duo[0]
	var haute: int = duo[1]
	var feu: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT

	var cible := _fiche("Le peaussier", 60)
	cible.er = 50

	# ① TOUTE LA CATÉGORIE EST COUVERTE, ET RIEN D'AUTRE : une ER est un pourcentage, pas la réduction plate de la DR.
	_verifier(
		GameConstants.TYPES_ELEMENTAIRES.size() > 1,
		"La catégorie ER nomme PLUSIEURS types — sinon ce n'est plus une catégorie"
	)
	for element: GameConstants.TypeDegats in GameConstants.TYPES_ELEMENTAIRES:
		_egal(
			cible.get_resistance_totale(element), 50,
			"ER 50 protège de chaque élément de la catégorie (%s)" % GameConstants.get_nom_type_degats(element)
		)
	_egal(
		cible.get_resistance_totale(tranchant), 0,
		"…et un type qui n'est PAS de la catégorie n'en profite pas (le tranchant)"
	)
	_egal(cible.get_reduction_totale(feu), 0, "L'ER ne retire aucun point : c'est DR qui fait ça, sur les physiques")

	# ② LE DÉFAUT : `erlevel` à zéro, l'ER tient devant tout le monde — c'est ce que porte tout le catalogue.
	_egal(cible.erlevel, 0, "Le défaut de erlevel est « jamais franchie »")
	_egal(cible.get_resistance_totale(feu, haute), 50, "…et aucune catégorie ne la franchit tant qu'il se tait")

	# ③ LE SEUIL NOMME LE PREMIER NIVEAU QUI PASSE : celui-là, et tout ce qui est au-dessus.
	cible.erlevel = haute
	_egal(cible.get_resistance_totale(feu, basse), 50, "En dessous du niveau annoncé, l'ER tient")
	_egal(
		cible.get_resistance_totale(feu, haute), 0,
		"Au niveau annoncé, elle est franchie : le seuil est INCLUSIF, comme « ER n/magie »"
	)
	_egal(cible.get_resistance_totale(feu), 50, "…et une source qui ne se prononce pas reste en dessous")

	# ⭐ ET LE COUP LE SENT : le feu passe par `mitiger`, la seule voie des dégâts — la règle n'est donc pas qu'un total
	# qu'on lit, elle change bien ce qui arrive.
	_egal(
		ReglesCombat.mitiger(20, feu, cible, basse).degats, 10,
		"20 dégâts de feu, ER 50 % : la moitié passe (10), l'autre non"
	)
	_egal(
		ReglesCombat.mitiger(20, feu, cible, haute).degats, 20,
		"…et les 20 entiers dès que la catégorie annoncée franchit l'ER"
	)

	# ④ ELLE TIENT L'ER DE LA FICHE ENTIÈRE — le champ ET l'effet qui la donne, comme `drlevel` pour la DR.
	_er(cible, GameConstants.Rarete.AUCUN, 30)
	_egal(cible.get_resistance_totale(feu, basse), 80, "Le champ et l'effet s'additionnent (50 + 30 %)")
	_egal(cible.get_resistance_totale(feu, haute), 0, "…et une ER franchie les emporte tous les deux d'un coup")

	# ⑤ LES DEUX CATÉGORIES SONT INDÉPENDANTES : franchie à `basse` pour la DR, elle tient encore à `basse` pour l'ER.
	cible.dr = 5
	cible.drlevel = basse
	_egal(
		cible.get_reduction_totale(tranchant, basse), 0,
		"La DR est franchie à `basse`, le niveau qu'annonce `drlevel`"
	)
	_egal(
		cible.get_resistance_totale(feu, basse), 80,
		"…et l'ER, qui n'annonce rien d'aussi bas, tient encore : deux champs, deux questions"
	)

	_fin("La « ER n » de la fiche se franchit à partir du niveau que dit erlevel")
