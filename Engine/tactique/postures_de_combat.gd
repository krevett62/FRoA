class_name PosturesDeCombat

## ⭐⭐⭐ LES TROIS POSTURES D'UNE CRÉATURE — CORPS À CORPS, RANGED, HYBRIDE (règle de l'auteur, 17 déc. 2026, mot
## pour mot) :
##
##   • CORPS À CORPS : « la créature cherche toujours à se rapprocher de ses cibles » ;
##   • RANGED       : « la créature reste le plus loin possible de ses cibles » ;
##   • HYBRIDE      : « comme lashiec, elle ne cherche pas forcément à reculer mais cherche à se placer pour inclure
##                     le maximum d'adversaire dans ses attaques de zone ».
##
## ⚠️⚠️ LA POSTURE EST CALCULÉE, PAS DÉCLARÉE : elle se lit sur le KIT de la créature, et c'est la règle de l'auteur
## du 16 déc. 2026 qui la donne — « ajouter au poids des pouvoirs leur portée et leur zone dans l'analyse que la
## créature va en faire. Rester à distance majoritairement pour les créatures dont la plupart des pouvoirs ont une
## portée supérieure à 1 case, un mix pour celles dont c'est environ 50/50, et celles qui ont une majorité d'attaques
## au corps à corps (ou zone mais avec une portée de 0) plus de tendance à s'approcher ».
##
## ⚠️⚠️ C'EST LE POIDS QUI COMPTE, PAS LE NOMBRE : une créature qui porte trois attaques de contact à poids 1
## et UN sort à distance à poids 30 est une lanceuse, pas une bretteuse.
##
## ⚠️⚠️ LA SEULE PORTÉE QUI PARLE EST `range_squares` (LA PORTÉE EN CASES). La bande `portee` (CLOSE / MOYENNE
## / LONGUE) a un DÉFAUT — LONGUE — qu'on ne peut pas distinguer d'un vrai choix : s'en servir ferait de
## TOUTE capacité non renseignée une attaque à distance ✗. Tant que `range_squares` vaut 0, la capacité
## compte donc comme du CONTACT.
##
## ⚠️ ET UNE ZONE À PORTÉE 0 EST DU CORPS À CORPS (sa règle, mot pour mot) : c'est la PORTÉE qui décide, pas
## la forme. Un cône de feu qui part du monstre se lance au contact.

## LES TROIS POSTURES. ⚠️ L'énuméré vit ICI et non dans GameConstants : il n'appartient qu'au combat tactique,
## et le fichier des constantes de l'auteur n'est pas à toucher.
enum Posture {
	AU_CORPS,   ## la majorité de son poids est au contact : ELLE CHERCHE À SE RAPPROCHER de ses cibles
	A_DISTANCE, ## la majorité de son poids porte au-delà de la case voisine : ELLE RESTE LE PLUS LOIN POSSIBLE
	HYBRIDE,    ## à peu près moitié-moitié : elle ne recule pas pour reculer, ELLE SE PLACE POUR COUVRIR
}

## Le poids, en pour cent, à partir duquel on bascule d'une posture à l'autre : 60 / 40. ⚠️ MESURÉ SUR LES 156
## MONSTRES DE L'AUTEUR (16 déc. 2026) : à 75 / 25, son « tech-user » (contact 3 / distance 6)

## sortait HYBRIDE alors qu'il l'attend, lui, À DISTANCE — « majorité » veut dire plus de la moitié, et
## « environ 50/50 » ne couvre que la bande du milieu. Entre 40 et 60 % de poids au contact, la créature est
## donc HYBRIDE ; au-delà de 60 % elle vient au corps à corps ; en deçà de 40 % elle reste à distance.
const SEUIL_DE_MAJORITE: float = 60.0


## LA PORTÉE D'UNE CAPACITÉ, EN CASES. ⚠️ 0 veut dire « l'auteur n'a rien renseigné » : on la compte comme du
## contact (voir l'en-tête). C'est ce chiffre, et lui seul, que la posture interroge.
static func portee_en_cases(capacite: FicheCapacite) -> int:
	if capacite == null:
		return 0
	if capacite.range_squares > 0:
		return capacite.range_squares
	return 1


## LA CAPACITÉ PORTE-T-ELLE AU-DELÀ DE LA CASE VOISINE ? ⚠️ C'est la portée, jamais la forme : une zone à
## portée 0 est une attaque de contact.
static func est_a_distance(capacite: FicheCapacite) -> bool:
	return portee_en_cases(capacite) > 1


## LA POSTURE D'UNE CRÉATURE, calculée sur SES POUVOIRS LANÇABLES MAINTENANT. ⚠️ On demande à la fiche ce
## qu'elle a le droit de proposer (`get_capacites_a_proposer_en_combat`) : une capacité épuisée, sans cible ou
## interdite ne pèse donc pas dans la balance — c'est ce que la créature peut faire À CET INSTANT.
## Une créature sans aucun pouvoir lançable est AU CORPS : elle n'a que ses mains.
static func posture_de(creature: FicheEntite) -> Posture:
	if creature == null:
		return Posture.AU_CORPS
	var poids_contact := 0.0
	var poids_distance := 0.0
	for capacite in creature.get_capacites_a_proposer_en_combat():
		if capacite == null:
			continue
		var poids := float(maxi(0, creature.get_poids_ia(capacite)))
		if poids <= 0.0:
			continue
		if est_a_distance(capacite):
			poids_distance += poids
		else:
			poids_contact += poids
	var total := poids_contact + poids_distance
	if total <= 0.0:
		return Posture.AU_CORPS
	return posture_des_poids(poids_contact, poids_distance)


## LA MÊME DÉCISION, SUR DES POIDS NUS — le seul endroit où le seuil est jugé, et le seul que l'essai monte
## (il ne dépend donc d'aucun catalogue, d'aucune fiche, d'aucun .tres de l'auteur).
static func posture_des_poids(poids_contact: float, poids_distance: float) -> Posture:
	var total := maxf(0.0, poids_contact) + maxf(0.0, poids_distance)
	if total <= 0.0:
		return Posture.AU_CORPS
	var part_contact := maxf(0.0, poids_contact) * 100.0 / total
	if part_contact >= SEUIL_DE_MAJORITE:
		return Posture.AU_CORPS
	if part_contact <= 100.0 - SEUIL_DE_MAJORITE:
		return Posture.A_DISTANCE
	return Posture.HYBRIDE


## ⭐⭐⭐ LA PORTÉE QUE CETTE CRÉATURE CHERCHE À TENIR, en cases : de quoi nourrir `IaTactique.case_pour_attaquer`,
## qui prend une portée MINIMALE et une MAXIMALE.
##
##   • CORPS À CORPS : 1 (la case voisine) — « elle cherche toujours à se rapprocher de ses cibles », et si la
##     voisine est hors d'atteinte, `IaTactique` la fait avancer de son mieux.
##   • RANGED : la PLUS GRANDE portée qu'elle sait utiliser (17 déc. 2026) — « elle reste le plus loin possible de
##     ses cibles ». ⚠️⚠️ C'ÉTAIT LE CONTRAIRE AVANT : cette fonction rendait la plus PETITE de ses portées à
##     distance (« assez loin pour porter sans se coller »), donc elle s'approchait à la limite basse au lieu de
##     rester loin — un « ranged » qui vient au contact dès qu'il peut, c'est exactement ce que l'auteur corrige.
##   • HYBRIDE : 1, comme le corps à corps — « elle ne cherche pas forcément à reculer ». C'est le PLACEMENT qui la
##     distingue (voir `IaTactique.case_qui_couvre_le_plus`), pas la distance qu'elle tient.
static func portee_voulue(creature: FicheEntite) -> int:
	var posture := posture_de(creature)
	if posture != Posture.A_DISTANCE:
		return portee_voulue_des_portees(posture, [] as Array[int])
	var portees: Array[int] = []
	for capacite in creature.get_capacites_a_proposer_en_combat():
		if capacite == null or not est_a_distance(capacite):
			continue
		portees.append(portee_en_cases(capacite))
	return portee_voulue_des_portees(posture, portees)


## LA MÊME DÉCISION, SUR UNE POSTURE ET DES PORTÉES NUES — le pendant de `posture_des_poids`, et le seul endroit où
## le « le plus loin possible » du RANGED est jugé. L'essai peut donc l'éprouver sans monter une seule fiche.
##
## ⚠️⚠️ LE RANGED VEUT LA PLUS GRANDE, ET C'ÉTAIT LA PLUS PETITE AVANT (17 déc. 2026). La règle disait « assez loin
## pour porter sans se coller » et l'appelait la plus petite de ses portées à distance : un « ranged » qui vient donc
## se coller à la limite basse de ce qu'il sait faire. L'auteur a dit l'inverse — « la créature reste le plus loin
## possible de ses cibles ». Le plancher de 2 est la seule chose qui reste : même sans portée déclarée, un lanceur ne
## se met pas DANS la case voisine, il tire de deux cases.
static func portee_voulue_des_portees(posture: Posture, portees_a_distance: Array[int]) -> int:
	if posture != Posture.A_DISTANCE:
		return 1
	var plus_loin := 0
	for portee in portees_a_distance:
		plus_loin = maxi(plus_loin, portee)
	return maxi(2, plus_loin)
