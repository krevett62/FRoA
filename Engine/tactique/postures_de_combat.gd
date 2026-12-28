class_name PosturesDeCombat

## Les trois postures d'une créature — CORPS À CORPS, RANGED, HYBRIDE :
##
##   • CORPS À CORPS : la créature cherche toujours à se rapprocher de ses cibles ;
##   • RANGED       : la créature reste le plus loin possible de ses cibles ;
##   • HYBRIDE      : elle ne recule pas forcément, elle cherche à se placer pour inclure le maximum
##                     d'adversaires dans ses attaques de zone.
##
## La posture est CALCULÉE, pas déclarée : elle se lit sur le KIT de la créature — à distance quand la plupart
## des pouvoirs portent au-delà de 1 case, un mix à environ 50/50, au contact quand la majorité des attaques y
## sont (ou sont une zone de portée 0).
##
## C'est le POIDS qui compte, pas le nombre : trois attaques de contact à poids 1 et un sort à distance à poids
## 30 font une lanceuse, pas une bretteuse.
##
## La seule portée qui parle est `range_squares` (en cases) : la bande `portee` (CLOSE / MOYENNE / LONGUE) a
## pour défaut LONGUE, indistinguable d'un vrai choix — elle ferait de toute capacité non renseignée une
## attaque à distance. Tant que `range_squares` vaut 0, la capacité compte donc comme du contact, et une zone
## à portée 0 est du corps à corps : c'est la PORTÉE qui décide, pas la forme.

## Les trois postures. L'énuméré vit ici et non dans GameConstants : il n'appartient qu'au combat tactique.
enum Posture {
	AU_CORPS,   ## la majorité de son poids est au contact : ELLE CHERCHE À SE RAPPROCHER de ses cibles
	A_DISTANCE, ## la majorité de son poids porte au-delà de la case voisine : ELLE RESTE LE PLUS LOIN POSSIBLE
	HYBRIDE,    ## à peu près moitié-moitié : elle ne recule pas pour reculer, ELLE SE PLACE POUR COUVRIR
}

## Le poids, en pour cent, au-delà duquel la posture bascule : 60 / 40. « Majorité » veut dire plus de la moitié,
## et « environ 50/50 » ne couvre que la bande du milieu — entre 40 et 60 % de poids au contact la créature est
## HYBRIDE, au-delà de 60 % elle vient au corps à corps, en deçà de 40 % elle reste à distance.
const SEUIL_DE_MAJORITE: float = 60.0


## La portée d'une capacité, en cases. 0 veut dire « rien de renseigné » : on la compte comme du contact (voir
## l'en-tête). C'est ce chiffre, et lui seul, que la posture interroge.
static func portee_en_cases(capacite: FicheCapacite) -> int:
	if capacite == null:
		return 0
	if capacite.range_squares > 0:
		return capacite.range_squares
	return 1


## La capacité porte-t-elle au-delà de la case voisine ? C'est la portée, jamais la forme : une zone à portée 0
## est une attaque de contact.
static func est_a_distance(capacite: FicheCapacite) -> bool:
	return portee_en_cases(capacite) > 1


## La posture d'une créature, calculée sur ses pouvoirs lançables maintenant. On demande à la fiche ce qu'elle a
## le droit de proposer (`get_capacites_a_proposer_en_combat`) : une capacité épuisée, sans cible ou interdite ne
## pèse donc pas dans la balance. Une créature sans aucun pouvoir lançable est AU CORPS : elle n'a que ses mains.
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


## La même décision, sur des poids nus — le seul endroit où le seuil est jugé.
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


## La portée que cette créature cherche à tenir, en cases : de quoi nourrir `IaTactique.case_pour_attaquer`, qui
## prend une portée MINIMALE et une MAXIMALE.
##
##   • CORPS À CORPS : 1 (la case voisine) — si elle est hors d'atteinte, `IaTactique` la fait avancer de son mieux.
##   • RANGED : la PLUS GRANDE portée qu'elle sait utiliser — « elle reste le plus loin possible de ses cibles ».
##   • HYBRIDE : 1, comme le corps à corps. C'est le PLACEMENT qui la distingue (voir
##     `IaTactique.case_qui_couvre_le_plus`), pas la distance qu'elle tient.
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


## La même décision, sur une posture et des portées nues — le pendant de `posture_des_poids`, et le seul endroit
## où le « le plus loin possible » du RANGED est jugé.
##
## Le RANGED veut la PLUS GRANDE de ses portées à distance. Le plancher de 2 reste : même sans portée déclarée, un
## lanceur ne se met pas DANS la case voisine, il tire de deux cases.
static func portee_voulue_des_portees(posture: Posture, portees_a_distance: Array[int]) -> int:
	if posture != Posture.A_DISTANCE:
		return 1
	var plus_loin := 0
	for portee in portees_a_distance:
		plus_loin = maxi(plus_loin, portee)
	return maxi(2, plus_loin)
