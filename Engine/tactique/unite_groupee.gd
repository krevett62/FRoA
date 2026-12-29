class_name UniteGroupee
extends RefCounted

## Une unité « d'armée » du mode TACTIQUE : PLUSIEURS créatures sous un SEUL pion.
##
## Le pion que le plateau connaît — celui qui occupe les cases, porte le sprite, l'étiquette et
## joue le tour — est le membre ACTIF (`get_actif`) : le premier membre encore vivant. Les autres
## attendent en réserve ; quand l'actif tombe, le suivant prend sa place sur la MÊME case et le
## même rang dans l'ordre du tour (`CombatTactical._remplacer_le_membre_tombe`). C'est la règle
## du groupe du combat classique (`GroupeEnnemis`) : un seul corps à la fois sur le terrain, et
## le nombre de vivants se lit sur l'étiquette du pion.
##
## Ce n'est pas `GroupeEnnemis` : celui-ci tient un emplacement du couloir (`index_slot`) et
## duplique lui-même ses fiches à la construction. Ici les membres sont déjà construits par
## l'appelant — les fiches de la troupe pour le joueur, les membres d'un `GroupeEnnemis` pour
## l'adversaire — et l'unité ne fait que les rassembler.

## Tous les membres, morts compris, dans l'ordre où ils entrent en scène.
var membres: Array[FicheEntite] = []
## Le nom du pion à l'écran : le nom du MODÈLE pour un groupe d'en face (sans la lettre « A »/« B »
## qui range ses membres, comme `GroupeEnnemis.nom_groupe`), le nom du héros pour la troupe.
var nom: String = ""
## Le camp de l'unité (`GameConstants.CampTactique.HEROS` ou `ENNEMIS`).
var camp: int = 0
## Vrai quand l'unité appartient à la troupe du joueur : c'est ce qui la range du côté des héros
## (couleur d'étiquette, journal, tour joué par le joueur). Une unité d'en face garde faux.
var est_de_la_troupe: bool = false
## La bande de distance de l'unité (`GameConstants.Distance`), lue par le déploiement pour les
## groupes d'en face. La troupe du joueur se déploie toujours dans sa propre bande.
var distance: GameConstants.Distance = GameConstants.Distance.CLOSE
## Les ripostes que le groupe peut encore porter ce tour-ci. Remises à
## `ReglesArmee.RIPOSTES_PAR_DEFAUT` au début de son tour ; une attaque reçue en consomme une.
var ripostes_restantes: int = ReglesArmee.RIPOSTES_PAR_DEFAUT


## Le nombre de créatures encore vivantes : c'est ce que l'étiquette du pion affiche.
func nombre_de_vivants() -> int:
	var nombre := 0
	for membre in membres:
		if membre != null and membre.est_vivant():
			nombre += 1
	return nombre


## Les membres vivants, dans l'ordre.
func get_vivants() -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	return vivants


## Le membre ACTIF : le premier vivant, celui que le plateau connaît et qui joue le tour du pion.
## Null quand l'unité est anéantie.
func get_actif() -> FicheEntite:
	for membre in membres:
		if membre != null and membre.est_vivant():
			return membre
	return null


## L'unité n'a plus personne debout.
func est_eliminee() -> bool:
	return get_actif() == null


## Ce membre appartient-il à cette unité ?
func contient(fiche: FicheEntite) -> bool:
	return membres.has(fiche)


## Le début du tour du groupe lui rend toutes ses ripostes.
func reinitialiser_les_ripostes() -> void:
	ripostes_restantes = ReglesArmee.RIPOSTES_PAR_DEFAUT


## Le groupe peut-il encore répondre à une attaque ? Il faut une riposte en réserve et quelqu'un
## de debout pour la porter : un groupe anéanti ne riposte pas.
func peut_riposter() -> bool:
	return ripostes_restantes > 0 and not est_eliminee()


## Consomme une riposte et rend vrai si elle a bien été prise. Rend faux — et ne débite rien —
## quand le groupe n'en a plus (ou n'est plus là).
func consommer_une_riposte() -> bool:
	if not peut_riposter():
		return false
	ripostes_restantes -= 1
	return true
