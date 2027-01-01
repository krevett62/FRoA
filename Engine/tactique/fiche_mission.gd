class_name FicheMission
extends Resource

## Une mission — le style « Fire Emblem / Shining Force » : un champ de bataille, deux camps posés dessus, et un
## objectif. C'est ce que la mission apporte à l'écran tactique : le plateau, les règles, les jets, le journal et
## l'initiative sont les MÊMES (voir `GameConstants.ModeDeCombat.STRATEGIQUE` — la mission se joue sur l'écran du
## plateau, jamais sur une copie).
##
## Une mission est une RESSOURCE, déposée dans `res://Resources/Missions` : il n'y a rien à énumérer nulle part,
## comme pour les terrains de combat, les rencontres et les fiches de monstres.
##
## Elle ne contient AUCUNE RÈGLE : pas un dé, pas un dégât, pas un tour. Elle dit QUI se bat, OÙ et POUR QUOI — le
## reste appartient au moteur, à un seul endroit.

@export_group("Identité")
## L'identifiant de la mission, celui qu'une région, un donjon ou un bouton de ville citeront. C'est LUI qui
## compte, pas le nom du fichier.
@export var id: String = ""
## Le nom de la mission, tel que l'écran tactique et le journal le montrent.
@export var nom: String = ""
## Une phrase pour l'auteur : le scénario de la mission. Aucune règle ne la lit.
@export_multiline var description: String = ""

@export_group("Le champ de bataille")
## La FICHE DE TERRAIN de la mission : c'est elle qui contient tout le champ de bataille désormais — son mode
## (stratégique ou tactique), sa taille, ses murs, ses coûts, ses types de terrain et son dessin (image `fond` ou
## scène peinte, qui porte aussi les camps d'une carte stratégique — voir `CarteStrategique.mission_de`). C'est le
## lien qui remplace l'ancienne carte de niveau. Nulle = la taille d'arène du jeu, un plateau ouvert : une mission
## sans terrain se joue quand même.
@export var terrain: FicheTerrainCombat

## Le fond des combats de cette mission.
##
## Sans lui, la chaîne de l'écran prend le décor sur le TERRAIN de la mission (`FicheTerrainCombat.fond`), puis sur
## les fonds du lieu, puis sur la réserve générale — un tirage au sort parmi les captures de couloir de l'écran
## classique : d'où un couloir, tiré au hasard.
##
## Posé ici, il habille à la fois le PLATEAU et la FENÊTRE, par la même porte
## (`CombatTactique._l_image_du_decor`). Vide, la chaîne reprend son cours.
@export var fond: Texture2D

## Le script de cette mission : un tableau d'événements à jouer, chaque entrée un dictionnaire à deux clés, comme
## tous les plans de cette fiche :
##    • « declencheur » : la VALEUR de `GameConstants.DeclencheurDeMission` qui arme cette entrée (début du combat,
##      tour d'un camp, mort d'une créature, case atteinte, zone envahie, objectif changé, nombre de tours) ;
##    • « script »      : le NOM du patron à jouer (voir `PatronsDeMission`).
##
## C'est un NOM, pas un fichier, comme partout dans le projet (`FicheEntite.script_ia` porte « SC_Zio ») : un `.tres`
## ne référence jamais un `.gd`, donc un script renommé ou déplacé ne casse aucune donnée.
##
## Une mission peut jouer autant d'événements qu'elle veut, y compris plusieurs sur le même déclencheur : L'ORDRE DU
## TABLEAU EST L'ORDRE DE JEU. VIDE = mission muette.
@export var script_de_mission: Array[Dictionary] = []


## Les scripts à jouer pour ce déclencheur, dans l'ordre du tableau : LA porte de lecture des événements d'une
## mission, que l'écran de combat appellera sans connaître la forme des entrées.
##
## Elle tolère tout ce qu'un inspecteur peut écrire : un déclencheur absent ou hors énuméré, un script vide, une
## entrée qui n'est pas un dictionnaire — tout cela est IGNORÉ sans un mot. Un plan approximatif ne doit pas
## empêcher un combat de se jouer (même règle que `positions_du_groupe`).
func evenements_du_declencheur(declencheur: int) -> Array[String]:
	var scripts: Array[String] = []
	for entree in script_de_mission:
		if not (entree is Dictionary):
			continue
		var plan: Dictionary = entree
		if int(plan.get("declencheur", -1)) != declencheur:
			continue
		var script := str(plan.get("script", "")).strip_edges()
		if not script.is_empty():
			scripts.append(script)
	return scripts

@export_group("Les deux camps")
## La troupe de la partie combat-elle ici ? (défaut : oui.) Vrai, les personnages de ta partie montent au front EN
## PLUS des unités ci-dessous ; faux, la mission se joue avec SES SEULES unités.
##
## Dans les deux cas, la troupe reste la PARTIE (donc la sauvegarde) : c'est elle qui encaisse, qui progresse et qui
## part avec son équipement. Les unités de mission, elles, n'y touchent jamais.
@export var la_troupe_participe: bool = true

## Les unités du joueur pour cette mission : une mission en aligne autant qu'elle veut, et ces créatures ne touchent
## JAMAIS `equipe_joueurs`, qui EST la troupe de la partie, donc la sauvegarde. Elles vivent le temps du combat,
## comme un allié invoqué, sauf qu'elles sont là dès le premier tour et ne coûtent rien.
##
## La forme est celle de tout le jeu, `{ "fiche", "quantite", "distance" }` (voir `FicheRencontre.tirer_rencontre`),
## PLUS une clé :
##    • `positions` : `Array[Vector2i]`, OÙ chaque créature du groupe se tient (voir `positions_du_groupe`).
@export var unites: Array[Dictionary] = []

## Les groupes d'en face, même forme, même clé `positions`.
## La couleur d'une unité se lit par la porte `palette_de_l_entree`, jamais à la main : une entrée peut la porter
## elle-même (clé `palette`, ce qu'écrit une carte — voir `CarteStrategique`), et une entrée plus ancienne ne la porte
## que sur sa fiche.
@export var ennemis: Array[Dictionary] = []


## La couleur d'une unité de mission, lue dans cet ordre : la CLÉ de l'entrée quand elle est là, puis la FICHE —
## une unité née d'une carte arrive DÉJÀ COLORÉE (`UniteStrategique.unite()` applique la palette de son placement),
## tandis qu'une entrée écrite à la main dans un `.tres` de mission peut la déclarer elle-même.
##
## AUCUNE (0) veut bien dire « rien à dire » : l'unité garde alors la couleur de son modèle. Même échelle que
## `FicheEntite.palette` et `UniteStrategique.palette`.
static func palette_de_l_entree(entree: Dictionary) -> int:
	if entree.has("palette"):
		return int(entree.get("palette", 0))
	var fiche: FicheEntite = entree.get("fiche")
	return fiche.palette if fiche != null else 0

@export_group("L'objectif")
## Ce qu'il faut faire pour gagner. Le moteur n'en sait juger qu'un seul — balayer l'adversaire, la fin de combat
## du plateau — et il vaut donc pour toutes les missions. Les autres (survivre, tenir un point, protéger quelqu'un)
## s'ajouteront en fin d'énuméré le jour où l'écran saura les juger.
@export var objectif: GameConstants.ObjectifDeMission = GameConstants.ObjectifDeMission.BALAYER


## Où la troupe du joueur se pose, quand la mission le sait (la pré-disposition des nodes unite1, unite2, etc.).
##
## VIDE veut dire « je ne dis rien » : la troupe part alors dans sa bande. Fourni, la i-ème unité de la troupe se
## pose sur la i-ème case (`DeploiementTactique.placer_un_camp`, qui enchaîne les points puis la zone), et une unité
## de trop se rabat sur sa bande plutôt que de rester à la porte.
##
## Elle passe APRÈS LES MURS : une case de ce plan qui n'existe pas, qui est un mur ou qui est déjà prise est
## simplement ignorée — un plan approximatif ne doit pas empêcher un combat de se jouer.
@export var cases_de_la_troupe: Array[Vector2i] = []


## Où le joueur a le droit de poser sa troupe — LA ZONE, ET NON LES PLACES.
##
## `cases_de_la_troupe` dit d'où la troupe PART (la pré-disposition des nodes unite1, unite2…), celle-ci dit OÙ
## ELLE PEUT ALLER : le rectangle peint par le nœud « Zone de déploiement » de la carte. Les confondre donne les
## unités posées n'importe où dans la zone, ou une zone réduite à leurs propres cases.
##
## VIDE veut dire « cette mission n'en peint aucune » : l'écran de combat retombe alors sur `cases_de_la_troupe`,
## puis sur la BANDE du mode (voir `CombatTactique._cellules_du_placement`).
@export var zone_de_la_troupe: Array[Vector2i] = []


## Où le dessin de la scène peinte commence, en coordonnées de carte : c'est le décalage de tout le pont. Les cases
## de la mission (murs, places, ennemis) sont ramenées à l'origine du plateau (voir `CarteStrategique`) et le dessin
## doit l'être AUSSI, sans quoi les tuiles seraient peintes à côté de la bataille qu'elles représentent. Rempli par
## `CarteStrategique.mission_de` d'après le rectangle utilisé de la scène peinte ; une mission écrite à la main le
## laisse à zéro, comme une carte qui commence à la case (0, 0).
@export var origine_de_la_carte: Vector2i = Vector2i.ZERO


## Où le camp d'en face se déploie, quand la carte dessine sa zone.
##
## C'est le pendant exact de `cases_de_la_troupe` pour l'autre camp : la zone du joueur dit où SES unités se posent,
## celle-ci où les créatures d'en face commencent. Elle est lue sur la carte par la même règle que tout le reste — LA
## RÈGLE EST LE CAMPEMENT : une zone posée SOUS l'équipe est au joueur, une zone posée AILLEURS est à l'adversaire
## (voir `CarteStrategique`), donc aucun nom de nœud à respecter.
##
## VIDE veut dire « je ne dis rien » : chaque groupe repart alors dans sa BANDE. Fournie, elle recueille les créatures
## qui n'ont pas pu prendre leur case peinte, et la bande ne sert plus que si elle est pleine
## (`DeploiementTactique.placer_un_camp`).
@export var cases_des_ennemis: Array[Vector2i] = []


## ==============================================================================
## CE QUE LE MOTEUR LIT D'UNE MISSION
## ==============================================================================

## Où chaque créature d'un groupe se tient : la clé qui donne les deux façons de l'auteur — une zone déterminée, ou
## un placement manuel sur des points de la map.
##
## VIDE veut dire « je ne dis rien » : le déploiement par zone s'applique alors (les quatre bandes, la distance qui
## décide). Fourni, la i-ème créature du groupe se pose sur la i-ème case, et une case impossible (hors carte, mur,
## déjà prise) la renvoie à la zone (voir `DeploiementTactique`).
##
## Une position d'un autre type que `Vector2i` est IGNORÉE plutôt que de faire tomber la mission. Mais elle accepte
## tout ce qui désigne une case, et c'est indispensable : un `Dictionary` saisi à la main dans l'inspecteur porte
## souvent un `Vector2` ou un tableau compacté. Voir `_les_points_d_un_plan`, seule à savoir lire les formes.
static func positions_du_groupe(groupe: Dictionary) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for point in _les_points_d_un_plan(groupe.get("positions", null)):
		liste.append(point)
	return liste


## Les points d'un plan, quelle que soit la façon dont ils ont été écrits : un tableau (typé `Array[Vector2i]` ou
## non), un tableau compacté de cases (`PackedVector2Array`, la forme que l'inspecteur produit), ou rien du tout.
##
## Un `Vector2` devient la case la plus proche (`round`) : une position à virgule n'a aucun sens sur une grille.
static func _les_points_d_un_plan(brut: Variant) -> Array[Vector2i]:
	var points: Array[Vector2i] = []
	if brut is PackedVector2Array:
		for point in brut:
			points.append(Vector2i((point as Vector2).round()))
		return points
	if not (brut is Array):
		return points
	for emplacement in brut:
		if emplacement is Vector2i:
			points.append(emplacement)
		elif emplacement is Vector2:
			points.append(Vector2i((emplacement as Vector2).round()))
	return points


## La même lecture pour une LISTE de groupes : un plan par groupe, dans l'ordre de la liste.
static func positions_des_groupes(groupes: Array) -> Array:
	var plans: Array = []
	for groupe in groupes:
		if groupe is Dictionary:
			plans.append(positions_du_groupe(groupe))
		else:
			plans.append([] as Array[Vector2i])
	return plans


## Le plateau de cette mission (une grille neuve à ses dimensions, avec ses murs et ses coûts), ou null quand elle
## ne déclare aucune fiche de terrain. C'est le MÊME chemin que pour un étage de donjon :
## `FicheTerrainCombat.creer_plateau`, appelé ici et nulle part ailleurs.
##
## `geometrie` à -1 (le défaut) suit le MODE de la fiche de terrain (`FicheTerrainCombat.get_geometrie`) : carrée
## pour une mission stratégique, hexagonale pour une mission tactique.
func creer_plateau(geometrie: int = -1) -> PlateauTactique:
	if terrain == null:
		return null
	return terrain.creer_plateau(geometrie)


## Combien de créatures une liste de groupes aligne, au total : le nombre qu'un déploiement doit avoir la place de
## poser. On lit `quantite`, la clé de toutes les rencontres du jeu.
static func compter_les_creatures(groupes: Array) -> int:
	var total := 0
	for groupe in groupes:
		if groupe is Dictionary:
			total += maxi(0, int(groupe.get("quantite", 0)))
	return total
