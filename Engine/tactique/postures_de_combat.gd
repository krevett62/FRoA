class_name PosturesDeCombat

## ⭐⭐⭐ LA POSTURE D'UNE CRÉATURE : À DISTANCE, MÊLÉE, OU AU CORPS À CORPS (demande de l'auteur,
## 19 déc. 2026 : « ajouter au poids des pouvoirs leur portée et leur zone dans l'analyse que la créature
## va en faire. Rester à distance majoritairement pour les créatures dont la plupart des pouvoirs ont une
## portée supérieure à 1 case, un mix pour celles dont c'est environ 50/50, et celles qui ont une majorité
## d'attaques au corps à corps (ou zone mais avec une portée de 0) plus de tendance à s'approcher »).
##
## ⚠️⚠️ C'EST LE POIDS QUI COMPTE, PAS LE NOMBRE : une créature qui porte trois attaques de contact à poids 1
## et UN sort à distance à poids 30 est une lanceuse, pas une bretteuse. C'est la règle de l'auteur, et elle
## lui évite de régler une liste de capacités à chaque fois qu'il en ajoute une.
##
## ⚠️⚠️ LA SEULE PORTÉE QUI PARLE EST `range_squares` (LA PORTÉE EN CASES). La bande `portee` (CLOSE / MOYENNE
## / LONGUE) a un DÉFAUT — LONGUE — qu'on ne peut pas distinguer d'un vrai choix : s'en servir ferait de
## TOUTE capacité non renseignée une attaque à distance ✗. Tant que `range_squares` vaut 0, la capacité
## compte donc comme du CONTACT. L'auteur l'a annoncé lui-même (« beaucoup te sortiront CORPS À CORPS pour le
## moment ») : ce fichier restera juste tout seul, à mesure qu'il renseigne ses pouvoirs.
##
## ⚠️ ET UNE ZONE À PORTÉE 0 EST DU CORPS À CORPS (sa règle, mot pour mot) : c'est la PORTÉE qui décide, pas
## la forme. Un cône de feu qui part du monstre se lance au contact.

## LES TROIS POSTURES. ⚠️ L'énuméré vit ICI et non dans GameConstants : il n'appartient qu'au combat tactique,
## et le fichier des constantes de l'auteur n'est pas à toucher.
enum Posture {
	AU_CORPS,     ## la majorité de son poids est au contact : elle vient chercher le corps à corps
	MELANGEE,     ## à peu près moitié-moitié : elle s'approche pour ce qui porte, et lance le reste de loin
	A_DISTANCE,   ## la majorité de son poids porte au-delà de la case voisine : elle reste à distance
}

## Le poids, en pour cent, à partir duquel on bascule d'une posture à l'autre : 60 / 40. ⚠️ MESURÉ SUR LES 156
## MONSTRES DE L'AUTEUR (19 déc. 2026) : à 75 / 25, son « tech-user » (contact 3 / distance 6)

## sortait MÉLANGÉE alors qu'il l'attend, lui, À DISTANCE — « majorité » veut dire plus de la moitié, et
## « environ 50/50 » ne couvre que la bande du milieu. Entre 40 et 60 % de poids au contact, la créature est
## donc MÉLANGÉE ; au-delà de 60 % elle vient au corps à corps ; en deçà de 40 % elle reste à distance.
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
	return Posture.MELANGEE


## LA PORTÉE QUE CETTE CRÉATURE CHERCHE À TENIR, en cases : de quoi nourrir `IaTactique.case_pour_attaquer`,
## qui prend justement une portée MINIMALE et une MAXIMALE.
##   • À DISTANCE : elle veut la plus PETITE de ses portées à distance — assez loin pour porter sans se coller.
##   • AU CORPS    : 1 (la case voisine), comme avant.
##   • MÉLANGÉE    : 1 aussi — elle vient au contact, puisqu'elle a de quoi y faire mal ; c'est le CHOIX DE LA
##                   CAPACITÉ (le poids) qui décidera, pas la place où elle se tient.
static func portee_voulue(creature: FicheEntite) -> int:
	if posture_de(creature) != Posture.A_DISTANCE:
		return 1
	var plus_proche := 0
	for capacite in creature.get_capacites_a_proposer_en_combat():
		if capacite == null or not est_a_distance(capacite):
			continue
		var portee := portee_en_cases(capacite)
		if plus_proche == 0 or portee < plus_proche:
			plus_proche = portee
	return maxi(2, plus_proche)
