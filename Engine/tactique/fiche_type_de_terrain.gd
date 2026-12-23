class_name FicheTypeDeTerrain
extends Resource

## ⭐⭐⭐⭐⭐ UN TYPE DE TERRAIN : CE QU'UNE CASE FAIT À QUI MARCHE DESSUS (23 déc. 2026).
##
## Demande de l'auteur, mot pour mot : « l'effet doit pouvoir influencer : (1) l'attaque/défense des créatures,
## (2) le coût de déplacement, (3) les classes/races autorisées à le franchir, (4) potentiellement un effet
## répétable ou non (événement, soin à chaque tour…) ».
##
## ⚠️⚠️ CE QUI EXISTAIT AVANT CE FICHIER, ET POURQUOI IL EXISTE : une case ne savait dire que DEUX choses —
## « mur » (`FicheTerrainCombat.murs`) et « prix d'entrée » (`FicheTerrainCombat.couts`, écrit à la main dans
## l'inspecteur). ⚠️ ELLE N'AVAIT PAS DE NOM. Rien dans le jeu ne pouvait donc dire « ces six cases sont un
## marais », ni « ici les chevaux passent et les gobelins non ». Ce fichier EST ce nom, et tout ce qu'il porte.
##
## ⭐⭐⭐ UN TYPE EST UNE RESSOURCE, déposée dans `res://Resources/Terrains` : l'auteur en écrit autant qu'il
## veut et n'a rien à énumérer nulle part — c'est l'`id` qui compte, jamais le nom du fichier (voir
## `TypesDeTerrain`, le catalogue qui lit le dossier, et qui est le montage exact de `TerrainsDeCombat`).
##
## ⚠️⚠️ LA RÈGLE DU ZÉRO, COMME PARTOUT DANS CE PROJET : TOUS les champs sont MUETS par défaut. Un prix à 0
## vaut le prix normal du sol (`PlateauTactique.COUT_PAR_DEFAUT`), `infranchissable` à faux ne barre rien, et
## des listes vides n'excluent personne. Un type vide ne change donc RIEN au jeu : c'est ce qui rend cette
## ouverture ADDITIVE, et un terrain qui n'en déclare aucun se joue exactement comme avant.

@export_group("Identité")
## L'identifiant du type, celui qu'une case citera. ⚠️ C'est LUI qui compte, pas le nom du fichier (même si
## les nommer pareil aide à s'y retrouver).
@export var id: String = ""
## Le nom que le joueur lira — dans l'infobulle d'une case, et plus tard dans le journal.
@export var nom: String = ""
## Une phrase pour l'auteur et pour le survol : à quoi sert ce terrain, quand il se déclenche, ce qu'il
## refuse. Elle n'est lue par aucune règle.
@export_multiline var description: String = ""
## La teinte que la carte peint sous ce terrain. ⚠️ Elle vit ICI et non dans l'écran : c'est le terrain qui
## sait de quelle couleur il se dessine, sinon chaque écran qui l'affiche aurait sa propre idée du marais.
@export var couleur: Color = GameConstants.COULEUR_DU_TERRAIN_DIFFICILE

@export_group("Le décor")
## ⭐⭐⭐⭐⭐ LE FOND DE LA FENÊTRE D'ANIMATION QUAND ON SE BAT ICI (23 déc. 2026, idée de l'auteur, mot pour mot :
## « du coup sur la fiche terrain c'est là qu'il faut spécifier le fond d'écran spécifique qu'on veut jouer pour
## l'animation (1 carte peut ainsi avoir plusieurs fonds ^^) »).
##
## ⚠️⚠️ C'EST CE QUI DONNE PLUSIEURS FONDS À UNE MÊME CARTE : le décor d'un coup n'est plus seulement celui de la
## MISSION ou de son terrain (un pour tout le champ de bataille), c'est d'abord celui du TYPE DE LA CASE où le coup
## tombe. Un marais montre son marais, une eau son eau, et le reste de la carte garde le fond général.
##
## ⭐ ELLE PASSE DONC AVANT TOUS LES AUTRES, ET C'EST VOULU : une mission qui déclare UN fond n'est pas plus précise
## qu'un type qui déclare le sien — c'est l'inverse. ⚠️ Un type qui n'en déclare aucun ne change rien (le silence) :
## la chaîne retombe sur la mission, puis sur le terrain, puis sur le lieu, puis sur la réserve.
##
## ⚠️⚠️ ET LE FORMAT COMPTE : la fenêtre du duel est bâtie sur le format des décors du jeu
## (`GameConstants.FORMAT_DECORS_DE_COMBAT`), dont elle est un multiple exact — une image d'un AUTRE format s'y fait
## ROGNER (la fenêtre cale le bas du décor et jette le reste). Prendre donc les mêmes dimensions que les décors
## existants (`Assets/Backgrounds/Battle/FE/`), ou s'attendre à un cadrage.
@export var fond: Texture2D

@export_group("Le passage")
## ⭐⭐⭐⭐⭐ LE PRIX D'ENTRER DANS UNE CASE DE CE TERRAIN, EN POINTS DE MOUVEMENT — ET C'EST UN FLOTTANT, à la
## demande de l'auteur (23 déc. 2026) : « juste le coût en float pas en int (ex cout de 1.5 cases) ».
##
## ⚠️⚠️ LA DEMI-CASE EST DÉJÀ L'UNITÉ DU DÉPLACEMENT : depuis le 15 déc. 2026, une diagonale compte 1,5
## (`PlateauTactique.distance`, et `_cout_d_un_pas` qui la paie 3 demi-cases). Un bourbier à 1,5 se paie donc
## exactement comme deux pas en coin, sans qu'aucune règle nouvelle ait à l'apprendre.
##
## ⚠️ 0 (le défaut) VEUT DIRE « je ne dis rien » : la case se traverse au prix du sol normal. Un prix écrit
## en dessous de 1 est ramené à 1 (on ne GAGNE pas de mouvement en marchant).
@export var prix_d_entree: float = 0.0
## ⭐ UNE CASE QUI NE SE FRANCHIT PAS DU TOUT : une falaise, une lave, un gouffre. ⚠️ Elle rejoint les murs du
## plateau (`obstacles`), donc elle les contourne, les barre et se dessine comme eux — le plateau n'a pas
## deux sortes d'obstacles et il n'en aura pas deux.
@export var infranchissable: bool = false

@export_group("Qui peut le franchir")
## ⭐⭐⭐⭐⭐ LES CLASSES AUTORISÉES À ENTRER DANS CE TERRAIN (`GameConstants.Classes`), et une liste VIDE
## n'exclut PERSONNE — c'est la règle du silence, et c'est le cas de tout terrain qui n'a rien à dire.
##
## ⚠️⚠️ LE VOCABULAIRE EST CELUI DU PROJET, EN ÉNUMÉRÉS COMME SUR `EffetConditionnel` : une classe
## mal orthographiée est impossible, contrairement à une catégorie SRPG qui est un mot libre. C'est le même
## choix que celui déjà fait pour « fort contre les elfes » sur un objet — ici, « franchissable par les elfes ».
##
## ⚠️ L'INTERDIT VAUT POUR LE FRANCHISSEMENT COMME POUR L'ARRÊT (c'est la demande de l'auteur : « autorisées à
## le franchir ») : on ne traverse pas un bois sacré interdit à sa race, on en fait le tour.
@export var classes_autorisees: Array[GameConstants.Classes] = []
## Les races autorisées à franchir ce terrain (`GameConstants.Races`), même règle que ci-dessus : vide =
## tout le monde.
@export var races_autorisees: Array[GameConstants.Races] = []

@export_group("Ce que la case fait à qui s'y tient")
## ⭐⭐⭐⭐⭐ LES TROIS MOMENTS D'UN TERRAIN (23 déc. 2026, ses mots) : « effet statique », « à chaque tour », et
## « événement ». ⚠️⚠️ C'EST L'ENDROIT QUI DIT LA RÉPÉTITION, et c'est pourquoi il n'y a PLUS de champ
## « répétable » : un effet qui dure tant qu'on est là va dans le premier, un effet qui revient chaque tour dans
## le deuxième, et un effet qui n'arrive QU'UNE FOIS dans le troisième. Trois listes, trois moments, et aucune
## case à cocher à tenir d'accord avec elles.
##
## ⭐⭐⭐ UN EFFET DE TERRAIN EST UN `EffetCapacite`, LE MÊME QUE LES SORTS, LES PIÈGES ET LES AUTELS, et il passe
## par le MÊME chemin (`ApplicationEffets`). L'attaque et la défense se donnent donc en visant ATTAQUE, DEGATS,
## AC ou DEFENSE, et la règle d'or du projet reste là où elle vit (`FicheEntite.get_stat_totale` — en d20 le
## bonus d'attaque touche le dé de toucher et les dégâts sont une statistique à part ; en d100 l'Attaque EST la
## statistique de dégâts). ⚠️ UN TERRAIN N'ÉCRIT DONC JAMAIS SA PROPRE FORMULE : il en aurait une deuxième.
##
## ⭐⭐⭐⭐⭐ `effet_statique` — L'EFFET DE QUI SE TIENT SUR LA CASE, ET QUI DURE TANT QU'IL Y EST. Le bonus des
## jeux de plateau (« +2 en défense sur une colline ») : il est POSÉ quand on arrive et REPRIS quand on part
## (`FicheEntite.retirer_etats_de_source`, le mécanisme de la charge et de la fatigue).
## ⚠️⚠️ UN EFFET STATIQUE S'ÉCRIT **PERMANENT** : sa fin, c'est la CASE, pas une durée. Et il lui en faut une
## pour être posé du tout — c'est la doctrine des durées —, donc un effet laissé en INSTANT ne compte qu'à
## l'instant du pas et ne sera jamais repris.
@export var effet_statique: Array[EffetCapacite] = []
## ⭐⭐⭐ `a_chaque_tour` — CE QUI REVIENT AU DÉBUT DE CHAQUE TOUR PASSÉ ICI : des dégâts, des soins (ses mots).
## ⚠️ Le projet n'a AUCUN passage « toutes les unités du plateau » (le tour est strictement par unité) : cet
## effet part donc quand UNE unité y commence son tour, ce qui donne le même résultat visible.
@export var a_chaque_tour: Array[EffetCapacite] = []
## ⭐⭐⭐⭐⭐ `script_d_evenement` — LE COMPORTEMENT ÉCRIT, JOUÉ À L'ARRIVÉE (23 déc. 2026, ses mots : « un script
## d'évenement (autre variable du coup) qui peut permettre par exemple un texte, l'arrivée d'unités sur la carte,
## etc (mais tout ça est évidemment scripté au cas par cas donc juste besoin de brancher le "si l'unité rentre
## dans cette case je lance la fonction SC_nomduscript du fichier") »).
##
## ⚠️⚠️ C'EST LE **NOM** D'UN PATRON, JAMAIS UN CHEMIN DE FICHIER : le même choix que `FicheMission.script_de_mission`
## et que `FicheEntite.script_ia`, et pour la même raison — un `.tres` ne doit pas porter l'adresse d'un fichier
## qu'on peut déplacer. Le carrefour vit dans `Engine/patrons/` (voir `PatronsDeMission`), et un nom qu'il ne
## connaît pas ne fait RIEN : l'écran le signale, jamais en silence.
##
## ⭐⭐⭐⭐⭐ ET L'ORDRE EST CELUI-CI : **LE SCRIPT D'ABORD, LES EFFETS ENSUITE** (sa consigne, mot pour mot). Ce
## qui fait arriver des unités, ce qui parle, ce qui ouvre une porte passe donc AVANT ce que la case fait à celui
## qui marche dessus — et les deux partent du MÊME déclencheur, `UNE_CREATURE_ARRIVE`.
@export var script_d_evenement: String = ""
## ⭐⭐⭐⭐⭐ `evenement` — L'EFFET UNIQUE, CELUI DE **LA PREMIÈRE UNITÉ ARRIVÉE** (ses mots : « il nous manque
## evenement pour un effet unique (première unité arrivée) »). La case s'en souvient pour tout le combat : la
## deuxième unité qui passe n'a rien, et une dalle qui tue sa victime ne tue pas la suivante.
##
## ⚠️ Le script ci-dessus et cette liste sont le MÊME événement : la case ne se déclenche qu'une fois, et le
## script passe d'abord. Une case qui n'a QU'un script (aucun effet) se déclenche donc quand même.
##
## ⭐⭐ C'EST LA CASE DE L'EXPLORATION D'UN PLATEAU : un trésor, un piège unique, une trappe, un message — ce
## qu'un scénario poserait à la main sur trois cases.
##
## ⚠️⚠️ CE COMMENTAIRE DISAIT QUE L'ÉVÉNEMENT SCRIPTÉ « RESTE À FAIRE » : C'EST FAUX — la porte existe (le champ
## `script_d_evenement` juste au-dessus de `evenement`, et `EffetsDuTerrain.script_de`, que l'écran tactique appelle
## à l'arrivée d'une unité). Il datait d'avant la pose de cette porte et ne l'a pas suivie : corrigé le 24 déc. 2026.
@export var evenement: Array[EffetCapacite] = []


## LE PRIX EFFECTIF D'UNE CASE DE CE TERRAIN : ce qu'il annonce, ramené au prix normal du sol quand il n'a
## rien à dire ou qu'il annonce moins d'une case.
##
## ⚠️ LE PLANCHER VIENT DU PLATEAU (`PlateauTactique.COUT_PAR_DEFAUT`) et n'est pas recopié ici : c'est lui
## qui sait ce que vaut une case ordinaire, et il n'y a qu'un endroit à changer si ce prix bougeait.
func prix() -> float:
	return maxf(PlateauTactique.COUT_PAR_DEFAUT, prix_d_entree)


## CE TERRAIN LAISSE-T-IL PASSER CE CORPS ? Deux questions, dans cet ordre : le terrain est-il franchissable
## du tout, et la race puis la classe du corps sont-elles de celles qu'il accepte.
##
## ⭐⭐⭐ UNE LISTE VIDE N'EXCLUT PERSONNE (la règle du silence), et c'est ce qui rend un type muet inoffensif.
## ⚠️⚠️ UNE LISTE QUI NOMME QUELQU'UN EXCLUT TOUT LE RESTE, y compris l'INCONNU : un corps dont la classe ou
## la race n'a pas été déclarée ne franchit pas un bois réservé aux elfes. Le silence ne vaut pas permission.
##
## ⚠️ ELLE EST APPELÉE PAR LE PLATEAU (`terrain_laisse_passer`), au même endroit que le test des murs, donc
## pour le FRANCHISSEMENT comme pour l'ARRÊT — et le plateau se contente de comparer des énumérés rangés
## sur les corps qu'on lui a posés : il ne connaît toujours ni fiche ni créature, c'est sa doctrine.
func laisse_passer(classe: GameConstants.Classes, race: GameConstants.Races) -> bool:
	if infranchissable:
		return false
	if not classes_autorisees.is_empty() and not classes_autorisees.has(classe):
		return false
	if not races_autorisees.is_empty() and not races_autorisees.has(race):
		return false
	return true
