class_name ReglesArmee
extends RefCounted

## LES RÈGLES DU COMBAT D'ARMÉE — le mode TACTIQUE groupé (7 janv. 2027).
##
## Elles ne vivent nulle part ailleurs : le combat d'armée ne crée pas de règle de système, il
## ajoute à l'écran tactique des règles de MODE, lues ici. Rien n'y tire de dé : ce fichier dit ce
## qu'un groupe a le droit de faire, et l'écran applique.
##
## Les règles de groupe, plus celles des CAPACITÉS en mode armée (janv. 2027) :
##   • une RIPOSTE par défaut et par groupe, remise à neuf au début de son tour (`RIPOSTES_PAR_DEFAUT`) ;
##   • une arme À DISTANCE maniée au corps à corps divise les dégâts par deux
##     (`FACTEUR_ARME_A_DISTANCE_AU_CONTACT`) ;
##   • une CAPACITÉ SPÉCIALE annule cette pénalité (`FicheCapacite.ignore_la_penalite_de_contact`) ;
##   • une capacité de DÉGÂTS DE ZONE voit sa zone (taille ET largeur) réduite de moitié (dégâts standards, sans bonus),
##     un paquet de X lanceurs la lance X fois avec UN SEUL jet de sauvegarde par créature affectée,
##     et elle ne touche au plus que X × Y' créatures (Y' = SURFACE en cases de la zone effective) ;
##   • un BOOST ne vise que le lanceur (`self`) ;
##   • une MALÉDICTION ou un STATUT sur un paquet demande au moins 25 % de ses effectifs en lanceurs,
##     et au moins 25 % de ses effectifs doivent rater leur sauvegarde pour que TOUT le paquet soit affecté.
##
## Rien ici ne lance de dé : ces fonctions disent la règle, l'écran et `ApplicationEffets` l'appliquent.

## Le nombre de ripostes qu'un groupe a au début de son tour, tant que rien ne le règle autrement.
const RIPOSTES_PAR_DEFAUT: int = 1

## Ce que devient le coup d'une arme à distance portée au corps à corps : la moitié des dégâts.
const FACTEUR_ARME_A_DISTANCE_AU_CONTACT: float = 0.5


## L'arme tenue par cette créature SE TIRE-t-elle, plutôt qu'elle ne se manie au corps à corps ?
## C'est la DONNÉE qui répond (`FicheItem.est_de_melange`, fondée sur la propriété « À distance »),
## jamais la portée ni la caractéristique. Une main vide ou un objet qui n'est pas une arme ne tire
## pas : il frappe comme une arme de mêlée.
static func arme_a_distance(attaquant: FicheEntite) -> bool:
	if attaquant == null:
		return false
	var arme: FicheItem = attaquant.get_arme_equipee()
	if arme == null or not arme.est_une_arme():
		return false
	return not arme.est_de_melange()


## La créature porte-t-elle une capacité qui annule la pénalité du tir au contact ? On regarde
## TOUTES ses capacités connues (innées, dons, talents, objets) : une technique passive de tireur
## n'est pas différente d'un trait de race pour cette question. Un nom n'est jamais lu.
static func ignore_la_penalite_de_contact(attaquant: FicheEntite) -> bool:
	if attaquant == null:
		return false
	for capacite in attaquant.get_capacites_connues():
		if capacite != null and capacite.ignore_la_penalite_de_contact:
			return true
	return false


## Le facteur appliqué aux dégâts de CE coup, selon la distance entre les deux groupes.
##
## `facteur` vaut 1 partout où la pénalité ne s'applique pas : au-delà du contact, avec une arme de
## mêlée, ou quand une capacité spéciale l'annule. Au contact, avec une arme à distance, il vaut
## `FACTEUR_ARME_A_DISTANCE_AU_CONTACT`.
static func facteur_des_degats(attaquant: FicheEntite, distance: int) -> float:
	if attaquant == null:
		return 1.0
	if distance > GameConstants.CASES_DU_CONTACT:
		return 1.0
	if not arme_a_distance(attaquant):
		return 1.0
	if ignore_la_penalite_de_contact(attaquant):
		return 1.0
	return FACTEUR_ARME_A_DISTANCE_AU_CONTACT


## Applique ce facteur à des dégâts déjà résolus. L'arrondi est celui de tout le projet pour une
## moitié de dégâts (`int(float / 2.0)`, voir ApplicationEffets) : on tronque vers le bas.
static func appliquer_le_facteur(degats: int, facteur: float) -> int:
	if degats <= 0:
		return 0
	if is_equal_approx(facteur, 1.0):
		return degats
	return maxi(0, int(float(degats) * facteur))


## ==============================================================================
## LES CAPACITÉS EN MODE ARMÉE (paquets de créatures)
## ==============================================================================

## Les familles de capacités qui ont une règle de PAQUET propre. Une capacité d'une autre famille
## (soin, invocation, délivrance…) garde le chemin ordinaire.
enum FamilleDeCapacite {
	AUTRE,
	## Dégâts sur une cible unique : chaque créature du paquet lance, avec son jet d'attaque et ses
	## dégâts à elle, comme une attaque de groupe.
	DEGATS_CIBLE_UNIQUE,
	## Dégâts de zone : zone réduite de moitié, dégâts standards, X lancers pour X lanceurs, un seul
	## jet de sauvegarde par cible adverse et un plafond de créatures affectées (X × taille réduite).
	DEGATS_ZONE,
	## Renfort : ne vise que le lanceur (`self`) en mode tactique.
	BOOST,
	## Malédiction : un seul paquet visé, seuil de 25 % en lanceurs ET en sauvegardes ratées.
	CURSE,
	## État (paralysie, sommeil…) : un seul paquet visé, même seuil de 25 % que la malédiction.
	STATUT,
}

## La part du paquet adverse qu'il faut au moins atteindre — en lanceurs comme en sauvegardes ratées —
## pour qu'une malédiction ou un état prenne sur tout le paquet.
const SEUIL_DE_PAQUET: float = 0.25
## Ce que devient la taille d'une zone de dégâts en mode armée : la moitié (les paquets sont compacts).
const REDUCTION_DE_ZONE: float = 0.5


## La famille de cette capacité pour les règles de paquet. On lit les effets DÉCLARÉS (base et touche),
## jamais le nom ni un identifiant : une capacité du catalogue comme une capacité d'essai passent pareil.
static func famille_de_la_capacite(cap: FicheCapacite) -> int:
	if cap == null or cap.type != GameConstants.TypeCapacite.ACTIF:
		return FamilleDeCapacite.AUTRE
	var effets: Array[EffetCapacite] = []
	for element in cap.effets:
		if element != null:
			effets.append(element)
	for element in cap.effets_hit:
		if element != null:
			effets.append(element)
	var a_des_degats := false
	var a_une_zone := est_une_capacite_de_zone(cap)
	var a_une_malediction := false
	var a_un_renfort := false
	var a_un_statut := false
	for effet in effets:
		match effet.type:
			GameConstants.Effect.DAMAGE, GameConstants.Effect.WEAPON_DAMAGE:
				a_des_degats = true
			GameConstants.Effect.CURSE:
				a_une_malediction = true
			GameConstants.Effect.BOOST:
				a_un_renfort = true
			GameConstants.Effect.STATUT:
				a_un_statut = true
			_:
				pass
		if not effet.les_etats_infliges().is_empty():
			a_un_statut = true
	# Les dégâts passent avant le statut qu'ils peuvent porter en plus : une boule de feu qui brûle
	# reste une capacité de DÉGÂTS DE ZONE.
	if a_des_degats:
		return FamilleDeCapacite.DEGATS_ZONE if a_une_zone else FamilleDeCapacite.DEGATS_CIBLE_UNIQUE
	if a_une_malediction:
		return FamilleDeCapacite.CURSE
	if a_un_renfort:
		return FamilleDeCapacite.BOOST
	if a_un_statut or not cap.get_etat_pose().is_empty():
		return FamilleDeCapacite.STATUT
	return FamilleDeCapacite.AUTRE


## Ce pouvoir se pose-t-il sur une ZONE (forme autre que SINGLE et taille > 0) ? Même lecture que
## l'écran (`_le_pouvoir_vise_une_zone`), sans dépendre de lui.
static func est_une_capacite_de_zone(cap: FicheCapacite) -> bool:
	return cap != null and cap.taille_de_zone > 0 \
		and cap.forme_de_zone != GameConstants.FormeDeZone.SINGLE


## La taille EFFECTIVE d'une zone en mode armée : la moitié de celle de la fiche, au moins 1.
## Rend 0 pour une capacité qui ne vise pas de zone.
static func taille_de_zone_armee(cap: FicheCapacite) -> int:
	if not est_une_capacite_de_zone(cap):
		return 0
	return maxi(1, int(float(cap.taille_de_zone) * REDUCTION_DE_ZONE))


## La LARGEUR effective d'une zone en mode armée : la moitié de celle de la fiche, au moins 1.
## Une largeur de fiche à 0 (« valeur automatique ») reste 0 : la forme garde alors son comportement
## par défaut (1 case pour LINE et WALL, carré de la taille réduite pour BURST). Rend 0 pour une
## capacité qui ne vise pas de zone.
static func largeur_de_zone_armee(cap: FicheCapacite) -> int:
	if not est_une_capacite_de_zone(cap) or cap.largeur_de_zone <= 0:
		return 0
	return maxi(1, int(float(cap.largeur_de_zone) * REDUCTION_DE_ZONE))


## Le nombre MAXIMUM de créatures qu'une attaque de zone d'un paquet de X lanceurs peut toucher :
## X × Y', où Y' est la SURFACE EN CASES de la zone effective (la forme réduite de moitié en
## TACTIQUE, comptée en cases réellement couvertes — pas son rayon ni sa taille de fiche). Sans ce
## plafond, un mage seul pourrait faucher un millier de gobelins avec une boule de feu.
static func creatures_maximales_affectees(nombre_de_lanceurs: int, surface_de_la_zone: int) -> int:
	if nombre_de_lanceurs <= 0 or surface_de_la_zone <= 0:
		return 0
	return nombre_de_lanceurs * surface_de_la_zone


## Répartit le plafond de créatures affectées entre les paquets cibles, proportionnellement à leurs
## effectifs (méthode des quotients, déterministe). Chaque paquet non vide reçoit au moins une
## créature quand le plafond le permet ; le résultat ne dépasse jamais la taille d'un paquet.
static func repartir_les_creatures_affectees(tailles_des_paquets: Array, plafond: int) -> Array[int]:
	var parts: Array[int] = []
	var total := 0
	for taille_variant in tailles_des_paquets:
		var taille := maxi(0, int(taille_variant))
		parts.append(0)
		total += taille
	if total <= 0 or plafond <= 0:
		return parts
	var restant := mini(plafond, total)
	for i in range(parts.size()):
		if restant <= 0:
			break
		if int(tailles_des_paquets[i]) > 0:
			parts[i] = 1
			restant -= 1
	while restant > 0:
		var meilleur := -1
		var meilleur_ratio := -1.0
		for i in range(parts.size()):
			var taille := maxi(0, int(tailles_des_paquets[i]))
			if parts[i] >= taille:
				continue
			var ratio := float(taille) / float(parts[i] + 1)
			if ratio > meilleur_ratio:
				meilleur_ratio = ratio
				meilleur = i
		if meilleur < 0:
			break
		parts[meilleur] += 1
		restant -= 1
	return parts


## Le nombre de créatures du paquet adverse qu'il faut au moins atteindre : 25 % de ses effectifs,
## arrondi AU-DESSUS (101 soldats → 26 ; 25 lanceurs ne suffisent donc pas ; 100 → 25).
static func seuil_du_paquet(nombre_dans_le_paquet: int) -> int:
	if nombre_dans_le_paquet <= 0:
		return 0
	return int(ceil(float(nombre_dans_le_paquet) * SEUIL_DE_PAQUET))


## Le paquet de lanceurs est-il assez nombreux pour tenter la capacité sur ce paquet adverse ?
static func paquet_assez_nombreux(nombre_de_lanceurs: int, nombre_dans_le_paquet: int) -> bool:
	return nombre_de_lanceurs >= seuil_du_paquet(nombre_dans_le_paquet)


## L'effet qui porte la SAUVEGARDE de la capacité, ou null quand elle n'en déclare aucune (dans ce
## cas la sauvegarde échoue toujours : rien à résister).
static func effet_juge(cap: FicheCapacite) -> EffetCapacite:
	if cap == null:
		return null
	var juge := cap.get_effet_de_l_etat()
	if juge != null:
		return juge
	return null


## Un jet de sauvegarde CONTRE CETTE CAPACITÉ, par la même porte que `ApplicationEffets` : le d20
## détaille son dé (et le fallback juge les systèmes qui ne détaillent pas, comme le d100). Rend
## VRAI quand la cible RÉSISTE. Sans sauvegarde déclarée, elle ne résiste pas.
static func jet_de_sauvegarde_contre_capacite(
		regles: ReglesCombat, cible: FicheEntite, cap: FicheCapacite, lanceur: FicheEntite
) -> bool:
	if regles == null or cible == null or cap == null:
		return false
	var effet := effet_juge(cap)
	if effet == null or effet.sauvegarde == GameConstants.TypeSauvegarde.AUCUNE:
		return false
	var dd: int = effet.get_dd(lanceur, cap.niveau_slot, cap)
	var details: Dictionary = regles.details_jet_de_sauvegarde(cible, effet, dd, cap, lanceur)
	var resiste := bool(details.get("reussi", false))
	if not bool(details.get("a_sauvegarde", false)):
		resiste = regles.jet_de_sauvegarde_d_effet(cible, effet, dd, cap, lanceur)
	return resiste
