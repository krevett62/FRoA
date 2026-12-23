class_name FicheMission
extends Resource

## ⭐⭐⭐ UNE MISSION (21 déc. 2026) — le style « Fire Emblem / Shining Force » : un champ de bataille, deux camps
## posés dessus, et un objectif. C'est CE QUE LA MISSION APPORTE à l'écran tactique, qui n'a pas bougé d'une ligne
## pour l'accueillir : le plateau, les règles, les jets, le journal et l'initiative sont les MÊMES (voir
## `GameConstants.ModeDeCombat.STRATEGIQUE` — la mission se joue sur l'écran du plateau, jamais sur une copie).
##
## ⭐ UNE MISSION EST UNE RESSOURCE, déposée dans `res://Resources/Missions` : l'auteur en écrit autant qu'il veut,
## et n'a rien à énumérer nulle part — comme les terrains de combat, les rencontres et les fiches de monstres.
##
## ⚠️⚠️ ELLE NE CONTIENT AUCUNE RÈGLE : pas un dé, pas un dégât, pas un tour. Elle dit QUI se bat, OÙ, et POUR
## QUOI — le reste appartient au moteur, et à un seul endroit. C'est la règle du projet, et la raison pour laquelle
## deux écrans de combat ne se contredisent jamais.

@export_group("Identité")
## L'identifiant de la mission, celui qu'une région, un donjon ou un bouton de ville citeront.
## ⚠️ C'est LUI qui compte, pas le nom du fichier (même si les nommer pareil aide à s'y retrouver).
@export var id: String = ""
## Le nom de la mission, tel que l'écran tactique et le journal le montrent.
@export var nom: String = ""
## Une phrase pour l'auteur : le scénario de la mission. Aucune règle ne la lit.
@export_multiline var description: String = ""

@export_group("Le champ de bataille")
## LA CARTE DE LA MISSION : son fond dessiné, la taille du plateau, ses murs et ses terrains difficiles — le MÊME
## objet que le terrain d'un étage de donjon (voir `FicheTerrainCombat`), donc une carte de mission se règle
## exactement comme une salle. ⚠️ Nul = la taille d'arène du jeu, un plateau ouvert : une mission sans carte se joue
## quand même, c'est le zéro du projet.
@export var terrain: FicheTerrainCombat

## ⭐⭐⭐ LE FOND DES COMBATS DE CETTE MISSION (21 déc. 2026 — question de l'auteur, posée trois fois : « comment je
## fais pour assigner un fond spécifique à l'animation de combat qui se joue en mode stratégique, car là il charge
## aléatoirement un des fonds de défaut de l'écran classique (couloir) »).
##
## ⚠️⚠️ LE COULOIR S'EXPLIQUAIT PAR LA CHAÎNE DE L'ÉCRAN : il prend le décor sur le TERRAIN de la mission
## (`FicheTerrainCombat.fond`), puis sur les fonds du lieu, puis sur la réserve générale — laquelle est un TIRAGE AU
## SORT parmi les captures de couloir de l'écran classique. Une mission sans terrain, ou dont le terrain ne déclare
## aucun fond, tombait donc dans cette réserve : d'où un couloir, et tiré au hasard.
##
## ⭐ CE CHAMP EST LE RÉGLAGE DIRECT, ET IL N'Y EN A PAS DE PLUS COURT : posé ici, il habille à la fois le PLATEAU et
## la FENÊTRE D'UN COUP — les deux passent par la même porte, `CombatTactique._l_image_du_decor`. On n'a donc ni
## terrain à créer, ni image à retrouver ailleurs.
##
## ⚠️ VIDE, LA CHAÎNE D'HIER REPREND MOT POUR MOT : terrain de la mission, fonds du lieu, réserve générale. Une
## mission qui ne dit rien se joue donc exactement comme avant.
@export var fond: Texture2D

## ⭐⭐⭐ LE SCRIPT DE CETTE MISSION (21 déc. 2026, demande de l'auteur : « un éventuel script de mission qu'on pourra
## écrire comme on a fait pour les capacités et ia_specifiques — il faudra d'ailleurs rajouter cette variable je pense que
## ce sera forcément utile dès qu'on veut scripter un événement dans une mission »).
##
## ⚠️⚠️ C'EST UN NOM, PAS UN FICHIER, ET C'EST LA FORME DE TOUT LE PROJET : `FicheEntite.script_ia` porte « SC_Zio », et
## une capacité porte le nom de son PATRON. Une mission portera donc le nom de son script, et un carrefour — à écrire,
## sur le modèle de `Engine/patrons/patrons_de_capacite.gd` — dira ce que chaque nom produit. ⚠️ Un `.tres` ne référence
## jamais un `.gd` directement : un script renommé ou déplacé ne casse ainsi aucune donnée.
##
## ⚠️ VIDE = MISSION MUETTE, et c'est le cas de toutes celles d'aujourd'hui : rien ne change pour elles.
##
## ⭐⭐⭐ LES DÉCLENCHEURS QU'UNE MISSION PEUT AVOIR — écrits ici pour qu'on choisisse en connaissance de cause, sans
## qu'aucun ne soit câblé aujourd'hui, et tous à partir de moments que l'écran tactique SAIT DÉJÀ dire :
##    • LE COMBAT COMMENCE, avant le premier tour — un dialogue d'ouverture, une unité qui était cachée ;
##    • LE TOUR D'UN CAMP COMMENCE ou S'ACHÈVE — des renforts tous les N tours, une relève ;
##    • UNE CRÉATURE MEURT, des leurs ou des nôtres — un chef qui change de forme, une porte qui s'ouvre ;
##    • UNE CRÉATURE ARRIVE SUR UNE CASE : le vrai déclencheur de ce genre de jeu — atteindre un point, toucher un objet,
##      entrer dans la zone d'une embuscade ;
##    • UNE ZONE EST ENVAHIE (un camp tient toutes les cases d'un rectangle peint) — tenir un point, ouvrir une porte ;
##    • L'OBJECTIF CHANGE (voir `objectif`) — une seconde phase qui commence ;
##    • LE NOMBRE DE TOURS ATTEINT — la défense qui doit tenir dix tours.
## ⚠️ CHACUN DE CES MOMENTS EXISTE DÉJÀ DANS LE DÉROULÉ DU COMBAT : le travail d'un patron de mission est de se BRANCHER
## dessus, jamais d'inventer un second déroulé.
## ⭐⭐⭐ PLUSIEURS ÉVÉNEMENTS PAR MISSION (21 déc. 2026, demande de l'auteur : « comme on a des triggers que tu as cités,
## il faut passer la variable de la mission en dictionnaire (array[trigger, script]) — tu peux jouer plusieurs events dans
## une même mission »).
##
## ⭐ LA FORME EST CELLE DE TOUS LES PLANS DE CETTE FICHE (voir `unites`, `ennemis`) : un tableau de dictionnaires, et deux
## clés à écrire dans l'inspecteur, en français comme partout ailleurs ici :
##    • « declencheur » : la VALEUR de `GameConstants.DeclencheurDeMission` qui arme cette entrée ;
##    • « script »      : le NOM du patron à jouer (voir `PatronsDeMission`, et le paragraphe ci-dessus pour la raison
##                        d'un nom plutôt que d'un chemin de fichier).
##
## ⚠️⚠️ UNE MISSION PEUT DONC JOUER AUTANT D'ÉVÉNEMENTS QU'ELLE VEUT, y compris PLUSIEURS SUR LE MÊME DÉCLENCHEUR — deux
## renforts au même tour, deux répliques au lever du rideau. L'ORDRE DU TABLEAU EST L'ORDRE DE JEU : c'est la seule chose
## qui départage deux entrées du même déclencheur, et elle se lit dans l'inspecteur.
##
## ⚠️ VIDE = MISSION MUETTE, et c'est le cas de toutes celles d'aujourd'hui.
@export var script_de_mission: Array[Dictionary] = []


## ⭐⭐⭐ LES SCRIPTS À JOUER POUR CE DÉCLENCHEUR, DANS L'ORDRE DU TABLEAU (21 déc. 2026) : LA porte de lecture des
## événements d'une mission. L'écran de combat l'appellera chaque fois qu'un des moments de `DeclencheurDeMission` arrive,
## et n'aura jamais à connaître la forme des entrées.
##
## ⚠️⚠️ ELLE TOLÈRE TOUT CE QU'UN INSPECTEUR PEUT ÉCRIRE, et c'est indispensable : un déclencheur absent ou hors énuméré,
## un script vide, une entrée qui n'est pas un dictionnaire — tout cela est IGNORÉ sans un mot. Un plan d'auteur
## approximatif ne doit pas empêcher un combat de se jouer : c'est la règle de `positions_du_groupe`, et de toute cette
## fiche.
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
## ⭐⭐⭐ LA TROUPE DE LA PARTIE COMBAT-ELLE ICI ? (défaut : oui.) Vrai, les personnages de ta partie montent au front
## EN PLUS des unités ci-dessous — c'est la campagne, où les personnages qu'on a formés SONT l'armée. Faux, la
## mission se joue avec SES SEULES unités : un chapitre détaché, un scénario qui prête son monde, une bataille
## d'essai où l'on ne veut pas risquer sa troupe.
##
## ⚠️ DANS LES DEUX CAS, la troupe reste la PARTIE (donc la sauvegarde) : c'est elle qui encaisse, qui progresse, et
## qui part avec son équipement. Les unités de mission, elles, n'y touchent jamais (voir ci-dessous).
@export var la_troupe_participe: bool = true

## ⭐⭐⭐ LES UNITÉS DU JOUEUR POUR CETTE MISSION — et c'est ICI que « pas de limite au nombre d'unités » commence :
## une mission en aligne autant qu'elle veut, et ces créatures ne touchent JAMAIS `equipe_joueurs`, qui EST la troupe
## de la partie, donc la sauvegarde. Elles vivent le temps du combat, exactement comme un allié invoqué (voir la
## porte `allies` de l'écran tactique) — sauf qu'elles sont là dès le premier tour, et qu'elles ne coûtent rien.
##
## ⚠️⚠️ LA FORME EST CELLE DE TOUT LE JEU — celle d'une rencontre de table, `{ "fiche", "quantite", "distance" }`,
## que `TableDonjon.tirer_rencontre()` rend et que l'écran de combat lit déjà — PLUS une clé :
##    • `positions` : `Array[Vector2i]`, OÙ chaque créature du groupe se tient (voir `positions_du_groupe`).
@export var unites: Array[Dictionary] = []

## LES GROUPES D'EN FACE, même forme, même clé `positions`.
## ⭐⭐⭐ ET LA COULEUR D'UNE UNITÉ SE LIT PAR LA PORTE `palette_de_l_entree`, jamais à la main : une entrée peut la porter
## elle-même (clé `palette`, c'est ce qu'écrit une carte — voir `CarteStrategique`), et une entrée plus ancienne ne la
## porte que sur sa fiche. Les deux formes vivent, et la porte les connaît toutes les deux.
@export var ennemis: Array[Dictionary] = []


## ⭐⭐⭐⭐⭐ LA COULEUR D'UNE UNITÉ DE MISSION (22 déc. 2026). Elle se lit dans cet ordre : la CLÉ de l'entrée quand elle
## est là, puis la FICHE — parce qu'une unité née d'une carte arrive DÉJÀ COLORÉE (`UniteStrategique.unite()` applique la
## palette de son placement sur la copie qu'elle rend), tandis qu'une entrée écrite à la main dans un `.tres` de mission
## peut la déclarer elle-même.
##
## ⚠️ AUCUNE (0) VEUT BIEN DIRE « RIEN À DIRE » : l'unité garde alors la couleur de son modèle, exactement comme une
## créature sans palette. C'est la même échelle que `FicheEntite.palette` et `UniteStrategique.palette`.
static func palette_de_l_entree(entree: Dictionary) -> int:
	if entree.has("palette"):
		return int(entree.get("palette", 0))
	var fiche: FicheEntite = entree.get("fiche")
	return fiche.palette if fiche != null else 0

@export_group("L'objectif")
## ⭐ CE QU'IL FAUT FAIRE POUR GAGNER. ⚠️ AUJOURD'HUI LE MOTEUR N'EN SAIT JUGER QU'UN SEUL — balayer l'adversaire,
## la fin de combat du plateau — et il vaut donc pour toutes les missions. Les autres (survivre, tenir un point,
## protéger quelqu'un) s'ajouteront en fin d'énuméré le jour où l'écran saura les juger : le champ est déjà là pour
## qu'une mission puisse le dire, et l'écran ne prétend pas encore le tenir.
@export var objectif: GameConstants.ObjectifDeMission = GameConstants.ObjectifDeMission.BALAYER


## ⭐⭐⭐ OÙ LA TROUPE DU JOUEUR SE POSE, QUAND LA MISSION LE SAIT (21 déc. 2026). Réponse de l'auteur : « oui on peut
## faire ça, une pré-disposition des unités du joueur selon le positionnement des nodes unite1, unite2, etc. ».
##
## ⚠️⚠️ VIDE VEUT DIRE « JE NE DIS RIEN » : la troupe part alors dans sa bande, la règle d'hier, INTACTE — et c'est
## ce que fait tout le jeu d'aujourd'hui, qui n'écrit jamais ce champ. Fourni, c'est la i-ème unité de la troupe qui
## se pose sur la i-ème case (`DeploiementTactique.placer_un_camp`, qui enchaîne les points puis la zone), et une
## unité de trop dans la troupe se rabat sur sa bande plutôt que de rester à la porte.
##
## ⚠️ ELLE PASSE APRÈS LES MURS : une case de ce plan qui n'existe pas, qui est un mur, ou qui est déjà prise, est
## simplement ignorée — un plan d'auteur approximatif ne doit pas empêcher un combat de se jouer.
@export var cases_de_la_troupe: Array[Vector2i] = []


## ⭐⭐⭐ OÙ LE JOUEUR A LE DROIT DE POSER SA TROUPE — LA ZONE, ET NON LES PLACES (21 déc. 2026 ; demande de l'auteur :
## « quand la partie démarre les trois unités ne sont pas sur leurs places attitrées par défaut (les fameux points
## unite 1, unite 2, unite 3) »).
##
## ⚠️⚠️ CE SONT DEUX CHOSES, ET C'EST TOUT LE POINT : `cases_de_la_troupe` dit d'où la troupe PART (la pré-disposition
## des nodes unite1, unite2…), celle-ci dit OÙ ELLE PEUT ALLER — le rectangle peint par le nœud « Zone de déploiement »
## de la carte. ⚠️ LES CONFONDRE A DONNÉ LES DEUX DÉFAUTS SUCCESSIFS : les unités posées n'importe où dans la zone
## (mesuré), ou bien une zone réduite à leurs propres cases, avec le bleu caché sous les sprites.
##
## ⚠️ VIDE VEUT DIRE « CETTE MISSION N'EN PEINT AUCUNE » : l'écran de combat retombe alors sur `cases_de_la_troupe`, puis
## sur la BANDE du mode (voir `CombatTactique._cellules_du_placement`) — un jeu qui n'écrit rien ne voit rien changer.
@export var zone_de_la_troupe: Array[Vector2i] = []


## ⭐⭐⭐ LA CARTE DE NIVEAU DONT CETTE MISSION VIENT (21 déc. 2026, demande de l'auteur : « comme tu as dit les tuiles
## ne se dessinent pas sur la carte de combat tu peux faire »).
##
## ⚠️⚠️ LE CHEMIN, PAS LES TUILES : une carte est une SCÈNE, et une scène ne voyage pas dans une ressource. L'écran
## tactique la recharge donc pour peindre ses calques SOUS son plateau — c'est la seule façon d'avoir le dessin EXACT
## de l'auteur plutôt qu'une copie approximative. Vide, c'est une mission écrite à la main : aucun dessin à peindre, et
## l'écran garde son fond d'hier, au pixel près.
@export var carte_de_niveau: String = ""


## OÙ LE DESSIN DE CETTE CARTE COMMENCE, en coordonnées de carte. ⚠️⚠️ C'EST LE DÉCALAGE DE TOUT LE PONT : les cases
## de la mission (murs, places, ennemis) sont ramenées à l'origine du plateau — voir `CarteStrategique` — et le dessin
## doit l'être AUSSI, sans quoi les tuiles seraient peintes à côté de la bataille qu'elles représentent.
@export var origine_de_la_carte: Vector2i = Vector2i.ZERO


## ⭐⭐⭐ OÙ LE CAMP D'EN FACE SE DÉPLOIE, QUAND LA CARTE DESSINE SA ZONE (21 déc. 2026, demande de l'auteur : « mode
## stratégique : […] déploiement par zones (il faut du coup rajouter une zone ennemie comme on a fait pour la zone
## équipe) »).
##
## ⚠️⚠️ C'EST LE PENDANT EXACT DE `cases_de_la_troupe`, POUR L'AUTRE CAMP : la zone du joueur dit où SES unités se
## posent ; celle-ci dit où les créatures d'en face commencent. Elle est lue sur la carte par la même règle que tout le
## reste — LA RÈGLE EST LE CAMPEMENT : une zone posée SOUS l'équipe est au joueur, une zone posée AILLEURS est à
## l'adversaire (voir `CarteStrategique`). L'auteur range donc ses nœuds comme il veut, sans aucun nom à respecter.
##
## ⚠️ VIDE VEUT DIRE « JE NE DIS RIEN » : chaque groupe repart alors dans sa BANDE — la règle d'hier, intacte, et celle
## du mode tactique. Fournie, elle recueille les créatures qui n'ont pas pu prendre leur case peinte, dans l'ordre de
## lecture, et la bande ne sert plus que si elle est pleine (`DeploiementTactique.placer_un_camp`).
@export var cases_des_ennemis: Array[Vector2i] = []


## ==============================================================================
## CE QUE LE MOTEUR LIT D'UNE MISSION
## ==============================================================================

## ⭐⭐⭐ OÙ CHAQUE CRÉATURE D'UN GROUPE SE TIENT (21 déc. 2026). C'est LA clé qui donne les deux façons de l'auteur :
## « soit une zone déterminée, soit un placement déjà manuel (pour les ennemis) sur des points de la map ».
##
## ⚠️⚠️ VIDE VEUT DIRE « JE NE DIS RIEN » : le déploiement par zone s'applique alors (les quatre bandes, la distance
## qui décide) — la règle d'aujourd'hui, intacte. Fourni, c'est la i-ème créature du groupe qui se pose sur la
## i-ème case, et une case impossible (hors carte, mur, déjà prise) la renvoie à la zone plutôt que de la laisser à
## la porte (voir `DeploiementTactique`).
##
## ⚠️ Une position d'un autre type que `Vector2i` est IGNORÉE plutôt que de faire tomber la mission : un plan
## d'auteur mal recopié ne doit pas empêcher un combat de se jouer.
##
## ⚠️⚠️ MAIS ELLE ACCEPTE TOUT CE QUI DÉSIGNE UNE CASE, ET C'EST INDISPENSABLE : un `Dictionary` saisi à la main dans
## l'inspecteur porte très souvent un `Vector2` (l'éditeur ne propose pas toujours `Vector2i`) ou un tableau compacté
## — et c'est la différence entre une mission qui se pose et un plan qui ne fait rien SANS LE DIRE. Voir
## `_les_points_d_un_plan`, qui est la seule à savoir lire les formes.
static func positions_du_groupe(groupe: Dictionary) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for point in _les_points_d_un_plan(groupe.get("positions", null)):
		liste.append(point)
	return liste


## LES POINTS D'UN PLAN, QUELLE QUE SOIT LA FAÇON DONT ILS ONT ÉTÉ ÉCRITS : un tableau (typé `Array[Vector2i]` ou
## non), un tableau compacté de cases (`PackedVector2Array`, la forme que l'inspecteur produit), ou rien du tout.
##
## ⚠️ UN `Vector2` DEVIENT LA CASE LA PLUS PROCHE (`round`) : un éditeur écrit des coordonnées à virgule quand il ne
## sait pas viser une case, et une position à virgule n'a aucun sens sur une grille. C'est le seul arrondi de tout le
## chantier, et il vaut mieux qu'un plan muet.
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


## LE PLATEAU DE CETTE MISSION (une grille neuve, à ses dimensions, avec ses murs et ses coûts), ou null quand elle
## ne déclare aucune carte. ⚠️ C'est le MÊME chemin que pour un étage de donjon : `FicheTerrainCombat.creer_plateau`,
## appelé ici et nulle part ailleurs — une carte de mission et une salle se règlent donc de la même façon.
func creer_plateau() -> PlateauTactique:
	if terrain == null:
		return null
	return terrain.creer_plateau()


## COMBIEN DE CRÉATURES UNE LISTE DE GROUPES ALIGNE, au total : c'est le nombre qu'un écran d'essai affichera, et
## celui qu'un déploiement doit avoir la place de poser. ⚠️ On lit `quantite`, la clé de toutes les rencontres du
## jeu, et l'on ne compte jamais un groupe incomplet deux fois.
static func compter_les_creatures(groupes: Array) -> int:
	var total := 0
	for groupe in groupes:
		if groupe is Dictionary:
			total += maxi(0, int(groupe.get("quantite", 0)))
	return total
