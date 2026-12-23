## ==============================================================================
## EXTRAIRE LES ANIMATIONS D'UNE CLASSE DEPUIS LE DÉPÔT FE-Repo
## ==============================================================================
##
## POURQUOI CET OUTIL. Les planches du dépôt Fire Emblem (FE-Repo) ne sont pas des images prêtes à poser :
## une animation de COMBAT est une suite d'images accompagnée d'un `.txt` qui décrit ses gestes, et une
## animation de MAP est une BANDE de 15 rangées qui ne dit rien d'elle-même. Les trois pièges du combat et
## les deux de la map sont mesurés ici, une fois pour toutes (voir plus bas) : cet outil les traverse et
## écrit ce que le jeu attend — les images dans `Assets/Sprites/Units/<Classe>/{battle,map}[/<arme>]/<action>/`,
## puis les DEUX SÉRIES (`SpriteFrames`) que les fiches portent.
##
## ⚠️⚠️⚠️ ON NE LE LANCE QUE SUR LA DEMANDE DE L'AUTEUR, JAMAIS DE SA PROPRE INITIATIVE : il ÉCRIT EN BLOC
## les deux `.tres` d'une classe (`<Classe>.tres` pour le combat, `<Classe>_tactique.tres` pour la map) et
## il écrase donc les réglages faits à la main. Il est RELANÇABLE et sans effet sur les images déjà écrites,
## mais les `.tres` d'avant ne se retrouvent que par git. L'auteur a réglé le Warrior à la main : lui
## demander avant de passer à une autre classe.
##
## CE QU'IL FAIT
##   • `ecrire_le_combat("Warrior")` — lit le `.txt` de la planche de combat, écrit les images découpées
##     dans `battle/<action>/`, et remplace `<Classe>.tres` (la série CLASSIQUE, vue de profil) ;
##   • `ecrire_la_map("Warrior")` — lit les deux bandes de la map, écrit les images dans `map/<action>/`
##     (repos, trois directions, geste), et remplace `<Classe>_tactique.tres` (la série du PLATEAU) ;
##   • un RAPPORT `{ecrits, erreurs, sautees}`, comme les autres outils du projet.
##
## COMMENT LE LANCER (la ligne qui va bien, dans un essai ou par `execute_script`) :
##     var outil := load("res://Outils/animations_fe_vers_series.gd")
##     print(outil.ecrire_le_combat("Warrior"))
##     print(outil.ecrire_la_map("Warrior"))
##
## ==============================================================================
## LE FORMAT DES PLANCHES DE COMBAT (décodé le 22 déc. 2026)
## ==============================================================================
## Le `.txt` décrit les gestes en sections « /// - Mode N », et chaque image sur sa ligne : « N p- Fichier.png »
## où N est une DURÉE en ticks (1 tick = 1/60 s). Les lignes « C.. » sont des ordres moteur (son, secousse de
## l'écran, déplétion des PV) et ne portent aucune image. ⚠️ L'ORDRE ET LES RÉPÉTITIONS COMPTENT : le mode 3
## rejoue la même image dix fois, c'est la hache qui tournoie.
##
## LES MODES, ET CE QU'ILS DONNENT (noms arrêtés par l'auteur, en anglais) :
##   • 1   → `attack`           — l'attaque de mêlée (celle qui touche) ;
##   • 5   → `attack_ranged`    — LA MÊME, LANCÉE (le mode 5 s'appelle « Ranged Animation ») ;
##   • 12  → `attack_missed`    — le coup qui rate (le .txt l'appelle « Attack Missed ») ;
##   • 3   → `attack_critical`  — la critique (la hache lancée, qui tournoie et revient) ;
##   • 6   → `attack_critical_ranged` — la critique LANCÉE (« Ranged Critical ») ;
##   • 7   → `dodge`            — l'esquive (le mode 8 est identique, mot pour mot) ;
##   • 10  → `idle`             — le repos (les modes 9 et 11 sont la MÊME image).
##
## ⭐⭐⭐⭐ LES DEUX MODES DE DISTANCE SONT LÀ DEPUIS LE 22 DÉC. 2026 (noms validés par l'auteur : « attack_ranged /
## attack_critical_ranged c'est parfait avec ces noms »). ⚠️⚠️ ILS EXISTENT POUR UNE RAISON PRÉCISE : la même arme ne se
## dessine pas pareil selon la DISTANCE du coup — la hache frappe au contact (mode 1) et se jette à deux cases (mode 5) —,
## et c'est la distance entre les combattants, jamais la portée de l'arme, qui choisit (voir
## `GameConstants.CASES_DU_CONTACT` et `PopupDuCoup._geste_de_l_attaquant`).
## ⚠️ TOUTES LES PLANCHES N'ONT PAS CES MODES (le `.txt` d'une classe sans arme de jet n'en porte aucun) : les clips
## correspondants sont alors simplement VIDES, ce qui ne gêne personne — la règle du jeu ignore une animation sans image
## et retombe sur le geste ordinaire.
##
## ⚠️ `hurt`, `cast` et `die` NE SE REMPLISSENT PAS : une planche FE ne contient aucune image de coup subi
## (c'est le moteur qui le joue, codes C04 et C15), aucune mort, et le Warrior n'incante pas. Ces dossiers
## restent donc vides et RÉSERVÉS.
##
## LES TROIS PIÈGES, tous mesurés sur le dossier du Warrior :
##   1. le fond est une COULEUR UNIE (168, 208, 160) qu'il faut rendre transparente ;
##   2. chaque image porte un TROUSSEAU DE PALETTE de 6 px en haut à droite (x 240..245, y 0) — sans quoi il
##      reste un point cyan en l'air dans le coin des vignettes ;
##   3. SEPT images ont un canevas de 488 px au lieu de 248 : c'est le canevas PLUS UN PANNEAU ANNEXE à droite
##      qui porte le même petit objet dans les sept (« C15 », la secousse de l'écran). On l'écarte.
## ⚠️⚠️ ET LA FENÊTRE VAUT POUR TOUTE LA CLASSE, PAS POUR UN CLIP : c'est elle qui garantit que le personnage
## ne saute pas d'un geste à l'autre (les images partagent toutes le même canevas). Elle est CALCULÉE ici
## (l'union de tous les dessins), jamais recopiée — mesurée à 126x101 pour le Warrior.
##
## ==============================================================================
## LE FORMAT DES PLANCHES DE MAP (décodé le 22 déc. 2026, CORRIGÉ le même jour)
## ==============================================================================
## ⚠️⚠️ LA BANDE DE MARCHE EST LA SEULE SOURCE UTILISÉE, ET C'EST UNE CORRECTION MESURÉE : la bande du repos
## (`-stand.png`, 16x96 = TROIS cellules de 16x32) a bien trois cellules, mais ce ne sont PAS les trois directions.
## Elles se ressemblent trop pour ça — 64 à 133 pixels d'écart entre elles, contre 64 à 133 fois plus entre les vrais
## groupes de marche (0,39 à 0,61 en écart moyen) — et l'auteur les voit TOUTES tournées vers la gauche à l'écran
## (« le idle_up regarde à gauche »). Les seules directions VÉRIFIÉES EN JEU sont donc celles de la bande de marche.
##   • `<...>-stand.png` (16x96) = trois cellules, UNE SEULE VUE (un profil tourné à gauche) → ⚠️ PLUS UTILISÉE ;
##   • `<...>-walk.png`  (32x480) = QUINZE rangées de 32x32 = trois directions de QUATRE images, puis TROIS
##     images d'un geste (l'arc de la hache) → les TROIS REPOS ORIENTÉS, les marches, et l'attaque de la map.
##
## ⚠️⚠️ L'ORDRE DES DIRECTIONS DANS LA BANDE DE MARCHE EST : PROFIL (il tourne à gauche, donc retourné pour aller à
## droite), FACE (le bas), DOS (le haut). Confirmé par l'auteur en jeu, et lisible à l'œil : la FACE montre son visage
## et ses deux bras, le DOS ne montre que son casque, le PROFIL tient sa hache en avant.
##
## ⚠️⚠️ ET LES REPOS VIENNENT DE LA, EUX AUSSI : deux sources différentes donneraient deux TAILLES de personnage (la
## cellule de repos fait 15x20, une image de marche 19x25), et la créature grandirait en se tournant. C'est la raison
## pour laquelle les trois repos sont pris dans la MÊME bande que les marches.
##
## LES NOMS DE LA MAP, et pourquoi ils ne suivent pas les dossiers :
##   • les DOSSIERS sont ceux de l'auteur — `map/move_down`, `map/move_up`, `map/move_side`, `map/idle`,
##     `map/attack` ;
##   • les CLIPS, eux, DOIVENT s'appeler `walk_down`, `walk_up`, `walk_right` : la règle cherche le mot
##     « walk » SUIVI du mot de direction (`AnimationsDeCreature.MOTS_DE_DIRECTION`), et elle RETOURNE le côté
##     droit pour aller à gauche. Il n'y a donc qu'UN SEUL profil à produire — `walk_right` —, comme l'auteur
##     l'a demandé : « pour les côtés on n'a besoin que d'un, vu qu'il y a symétrie » ;
##   • et les trois repos se demandent `idle_down`, `idle_up`, `idle_right`, plus le `idle` sans direction (la FACE),
##     qui est la pose d'avant tout geste et qui empêche la règle de tirer une direction au hasard.
##
## LES DURÉES DE LA MAP SONT UN RÉGLAGE, PAS UNE MESURE : chez FE, l'image de marche avance quand l'unité a
## parcouru 16 px, pas au chronomètre. Les trois constantes plus bas donnent un pas de 0,48 s, et c'est le
## seul endroit à tourner pour changer l'allure.
## ==============================================================================

## La racine du dépôt FE-Repo : HORS du projet, et on n'en copie que ce dont on a besoin (il est énorme).
const DEPOT: String = "E:/Download/Godot/Assets/FE-Repo-main"

## Où les images se rangent, et où vivent les séries.
const DESTINATION: String = "res://Assets/Sprites/Units"
const SERIES: String = "res://Assets/Animations"

## Les modes du `.txt` de combat et l'action qu'ils donnent (le nom du dossier ET du clip).
const MODES: Dictionary = {
	10: "idle",
	1: "attack",
	5: "attack_ranged",
	12: "attack_missed",
	3: "attack_critical",
	6: "attack_critical_ranged",
	7: "dodge",
}
## Quel clip BOUCLE (le repos) ; tous les autres sont des gestes, et c'est leur fin qui prévient l'écran.
const CLIPS_QUI_BOUCLENT: Array[String] = ["idle"]

## Le rythme des planches de combat : un tick = 1/60 s. ⚠️ C'est LÀ que le rythme FE se joue — chaque image
## garde sa durée du `.txt` (la frame du coup est tenue 8 ticks, les autres passent en 1 ou 2), et la vitesse
## de l'animation reste à 1.
const TICKS_PAR_SECONDE: float = 60.0

## ⭐⭐⭐ QUELLE IMAGE DE MARCHE SERT DE REPOS, PAR DIRECTION (0 = la première des quatre, voir `IMAGE_DE_REPOS`).
## C'est un RÉGLAGE, et il n'y a pas de meilleure réponse mesurable : sur le Warrior, les quatre images d'un cycle ont
## les pieds écartés de 12 à 17 pixels, donc toutes sont également « en foulée ». On prend la première, et c'est ce
## nombre qu'on changerait si une autre image se tenait mieux à l'œil.
## ⚠️ Il vaut pour les TROIS directions à la fois : les prendre dans des bandes ou des images différentes donnerait
## deux tailles de personnage, et la créature grandirait en se tournant.
const IMAGE_DE_REPOS: int = 0

## ⭐⭐⭐⭐⭐ LA CELLULE D'UNE IMAGE DE COMBAT, ET LE PIÈGE DES IMAGES EN DOUBLE (24 déc. 2026).
##
## MESURÉ sur les planches qui posaient problème (l'archer, le sniper, la hachette du Général) : certaines images portent
## **DEUX FOIS le même dessin**, à **240 pixels pile** l'un de l'autre, et un **trait de repère de 8 pixels** ferme chaque
## cellule (mesuré à x 240..245 puis 480..487, ligne 0, sur chaque image). D'où les deux largeurs que le dépôt emploie :
## **248** (= 240 + 8, une seule cellule) et **488** (= 2 × 240 + 8, la même cellule recopiée).
##
## ⚠️⚠️⚠️ CE QUE ÇA CASSAIT : l'outil prenait l'image entière pour UNE image de combat. La fenêtre commune s'élargissait
## donc jusqu'à la copie — et surtout, la ligne des pieds et le centre du corps se mesurant SUR LE DESSIN, la vignette
## posait le combattant **au milieu des deux bonshommes**, à 240 px du vrai. À l'écran la case sortait VIDE, parce que le
## bonhomme se retrouvait hors de la fenêtre du duel. L'auteur l'a vu le 24 déc. 2026 sur sa sonde : « archer, sniper et
## general (hachette) je n'ai rien d'affiché, tous les autres sont bien là et alignés ». ⚠️ Le Warrior, lui, n'a qu'une
## cellule — c'est ce qui a fait croire d'abord à un défaut de la sonde.
##
## ⇒ On ne garde qu'UNE cellule, et **seulement quand la seconde est la COPIE EXACTE de la première** (comparaison des
## octets, voir `_sans_la_cellule_recopiee`) : une image dont la seconde cellule porte autre chose garde tout, et l'on ne
## perd ainsi jamais un geste.
const LARGEUR_D_UNE_CELLULE_DE_COMBAT: int = 240

## Les durées de la MAP, en secondes par image — un RÉGLAGE (voir l'en-tête).
const DUREE_DU_PAS: float = 0.12
const DUREE_DU_GESTE: float = 0.13
const DUREE_DU_REPOS: float = 0.4

## La fenêtre du canvas de la map, dans la bande de 32x32 (une marge d'un pixel autour du dessin).
const FENETRE_MAP_MAX := Rect2i(0, 0, 32, 32)

## ==============================================================================
## LES CLASSES : une entrée par classe, et c'est la SEULE chose à écrire pour en ajouter une.
## ==============================================================================
##   • `combat` — le dossier de la planche de combat, SOUS « Battle Animations/ » (celui qui porte le `.txt`) ;
##   • `stand` / `walk` — les deux bandes de la map, SOUS « Map Sprites/ » ;
##   • `serie_combat` / `serie_map` — les deux `.tres` à remplacer (leur uid est CONSERVÉ, donc les fiches qui
##     les portent n'ont pas une ligne à changer).
##
## ⭐⭐⭐⭐ UNE CLASSE À PLUSIEURS ARMES REMPLACE LA CLÉ `combat` PAR UNE LISTE `armes` (22 déc. 2026, pour la prochaine
## classe de l'auteur : épée, lance, hache) : une entrée par arme, avec la CATÉGORIE que portera l'objet du catalogue
## (`FicheItem.srpg_categorie` — c'est ELLE qui range les images et qui dit au jeu quelle série jouer), le dossier de sa
## planche, et le `.tres` qu'elle remplace :
##
##     "Hero": {
##         "armes": [
##             {"categorie": "epee",  "combat": "…/1. Sword", "serie_combat": "Hero/Hero_epee.tres"},
##             {"categorie": "lance", "combat": "…/2. Lance", "serie_combat": "Hero/Hero_lance.tres"},
##             {"categorie": "hache", "combat": "…/3. Axe",   "serie_combat": "Hero/Hero_hache.tres"},
##         ],
##         "stand": "…-stand.png",
##         "walk": "…-walk.png",
##         "serie_map": "Hero/Hero_tactique.tres",
##     }
##
## ⚠️ LA MAP RESTE UNE PAR CLASSE (`stand` / `walk` / `serie_map`) : c'est le pion, et il ne change pas d'arme. Si une
## classe devait un jour changer d'allure selon ce qu'elle tient, la fiche sait déjà le dire
## (`FicheEntite.animations_tactiques_par_categorie`) — mais l'outil n'écrit pas encore ces planches-là, et il faudra
## le lui apprendre le jour où ce sera nécessaire.
##
## ⚠️ UNE CLASSE PEUT AVOIR PLUSIEURS STYLES dans le dépôt (le seul dossier des haches propose 22 entrées
## « warrior »). Celui-ci est la planche VANILLA d'Intelligent Systems, qui est aussi celle du combattant du
## catalogue (`Resources/Monsters/SRPG_FE/Warrior.tres`, créditée « Original Warrior by IS ») : le dessus et le
## profil se ressemblent donc, et c'est ce que l'auteur veut par défaut.
const CLASSES: Dictionary = {
	"Warrior": {
		# ⭐⭐⭐⭐⭐ LA HACHE, ENFIN RANGÉE COMME LES AUTRES ARMES (24 déc. 2026, décision de l'auteur : « ce qu'on avait
		# fait au départ pour le guerrier n'est pas "propre" on n'a pas créé de dossier nommé selon l'arme (hache) on a
		# mis les dossiers directs dans battle il faut corriger »). Elle passe donc à `battle/hache/<action>/`, comme
		# l'épée et la hache du chevalier.
		# ⚠️⚠️ ET ELLE GARDE SES GESTES DE LANCER (correction de l'auteur, 24 déc. 2026, après avoir vu la mesure :
		# « s'il y a un clip de lancer pour la hache alors tu peux l'intégrer aussi pour le warrior je n'étais pas sûr
		# qu'il y en avait un »). Sa planche les porte bel et bien — mode 5 « Ranged Animation », 12 images, et mode 6,
		# 20 images, MESURÉ — et ils entrent donc dans la série sous `attack_ranged` et `attack_critical_ranged`, comme
		# pour la hache du chevalier. ⭐ Les DEUX classes ont maintenant la même hache, ce qui était le but.
		# ⭐ SA SÉRIE RESTE `Warrior.tres` : réécrite sur place, elle garde son UID (donc les fiches qui la citent n'ont
		# rien à changer) et gagne les parts du coup mesurées par la planche — 0,368 au contact, 0,439 en critique, 0,529
		# et 0,758 lancées — qu'elle n'avait pas (sa métadonnée était vide).
		# ⚠️ LA CLÉ `clips` EXISTE TOUJOURS, elle n'est simplement plus utilisée ici : elle sert à restreindre les gestes
		# d'une planche (voir plus bas, quand une arme ne doit PAS garder ce que sa planche contient).
		#
		# ⭐⭐⭐⭐⭐ LA HACHETTE, ARME À PART ENTIÈRE (24 déc. 2026 : « pour le warrior il y a encore l'animation hachette à
		# extraire également en tant qu'arme à distance à mettre dans son propre dossier également »). C'est bien une
		# AUTRE ARME — un petit axe qui se jette —, et non le lancer de la hache : c'est la raison pour laquelle elle a
		# sa catégorie, son dossier et sa série, et qu'elle garde ses DEUX distances (contact 0,597, lancer 0,597,
		# critiques 0,671).
		"armes": [
			{
				"categorie": "hache",
				"combat": "Infantry - (Axe) Fighters and Warriors/[Warrior-Base] Vanilla +Magic [M]/3. Axe",
				"serie_combat": "Warrior/Warrior.tres",
				# ⚠️⚠️ 8,0 EST LA LIGNE DU WARRIOR, MESURÉE À L'ŒIL PAR L'AUTEUR (23 déc. 2026) : sa hache pend devant
				# ses pieds, donc sous ses jambes les pixels gris sont ELLE, et la règle automatique s'y trompe. C'est
				# aussi lui qui définit `ANCRAGE_DE_LA_CLASSE_DE_REFERENCE` — la ligne que toutes les autres visent.
				"ligne_des_pieds": 8.0,
				# ⭐⭐⭐⭐⭐ LA BANDE DE CARTE EST MONTÉE DANS L'ARME (24 déc. 2026, demande de l'auteur : « d'ailleurs le
				# warrior aussi je pense dans maps il manque le dossier d'arme tout est à la racine »). Ses images ont été
				# DÉPLACÉES, pas recopiées (`map/<action>/` → `map/hache/<action>/`, comme la lance du Chevalier l'avait
				# été vers `battle/lance_chain`), et son `.tres` est réécrit SUR PLACE : il garde son uid, donc les fiches
				# de `Boyd` et du monstre n'ont pas une ligne à changer. ⚠️ Le dossier s'appelle « hache », comme celui des
				# images de combat : c'est la catégorie de l'objet, la seule chose que la règle compare.
				"stand": "Infantry - (Axe) Fighters and Warriors/Warrior (M) Axe {IS}-stand.png",
				"walk": "Infantry - (Axe) Fighters and Warriors/Warrior (M) Axe {IS}-walk.png",
				"serie_map": "Warrior/Warrior_tactique.tres",
			},
			{
				"categorie": "hachette",
				"combat": "Infantry - (Axe) Fighters and Warriors/[Warrior-Base] Vanilla +Magic [M]/4. Handaxe",
				"serie_combat": "Warrior/Warrior_hachette.tres",
				# ⭐⭐⭐⭐⭐ 1,0 — LA VALEUR DE L'ŒIL DE L'AUTEUR (24 déc. 2026), après CINQ passes dans la sonde : 8,0 (la
				# valeur de la hache, reprise à tort) → 6,0 → 4,0 → 2,0 → 1,0 (« tu peux consigner 1 pour la hachette »).
				# ⚠️⚠️ LA LEÇON VAUT POUR TOUTE AUTRE CLASSE : SOUS LES PIEDS, LA BOTTINE ET L'OMBRE DU SOL SE MÉLANGENT,
				# ET MON COMPTE AUTOMATIQUE S'Y EST TROMPÉ DE QUATRE RANGÉES. Sur cette planche il s'arrêtait au dernier
				# pixel largement coloré — la rangée 43 —, mais les rangées 44 à 48 portent ELLES AUSSI la bottine, au
				# milieu de l'ombre : l'auteur pose les pieds plus bas encore, et c'est SA valeur qui vaut.
				# ⇒ C'est TOUT le sens de `GameConstants.LIGNE_DES_PIEDS` : cette ligne se DEMANDE, elle ne se devine pas.
				# ⚠️ Une valeur plus GRANDE DESCEND le dessin, une plus petite le remonte (1 px d'image ≈ 3,2 px d'écran
				# dans un duel) : c'est ainsi qu'on l'ajuste, de 1 ou 2 en 1 ou 2, sur ce que l'auteur voit.
				# ⚠️ Ce qui reste vrai, et sert de repère : la hache du même Warrior est à 8,0 (sa hache pend devant ses
				# pieds) et les chevaliers à 0,0 (leurs bottes sont le bas du dessin).
				"ligne_des_pieds": 1.0,
			},
		],
		# ⚠️⚠️ LA BANDE DE CARTE N'EST PLUS ICI, ELLE EST MONTÉE DANS L'ARME « hache » CI-DESSUS (24 déc. 2026). ⭐ Et le
		# Warrior n'a PAS de table tactique dans ses fiches, à la différence du Chevalier : le dépôt ne lui propose qu'UNE
		# bande d'homme (`Warrior (M) Axe {IS}`, les autres sont des variantes de style ou de sexe), donc sa hachette
		# porterait le même pion que sa hache. Une table qui dirait deux fois la même série ne dirait rien de plus que le
		# repli : c'est `animations_tactiques` qui répond, et c'est la bonne.
	},
	# ⭐⭐⭐⭐⭐ LE CHEVALIER (22 déc. 2026, demande de l'auteur : « Pour une nouvelle classe, j'ai créé un tres ici :
	# res://Resources/Classes/SRPG_FE/knight.tres … Tu peux commencer ici pour l'animation de la lance : …\[General-Base]
	# Vanilla +Weapons [U]\2. Lance … je n'ai pas créé le dossier pour les animations on utilise le même genre
	# d'arborescence que pour le Warrior »).
	#
	# ⚠️⚠️ IL PORTE LA FORME `armes` — une planche de combat par arme — PARCE QUE SON DOSSIER EN CONTIENT TROIS
	# (`1. Sword`, `2. Lance`, `3. Axe`). La CATÉGORIE (« lance », « epee », « hache ») est celle que portera l'objet
	# (`FicheItem.srpg_categorie`), et c'est elle qui choisit la série en jeu (voir `FicheEntite.serie_pour_l_arme`).
	#
	# ⚠️⚠️ ET LE RANGEMENT EST CELUI DE L'AUTEUR (22 déc. 2026, ses mots : « battle et map sont à la racine du dossier de
	# l'unité et les armes forment un sous-dossier chacune, sinon on se retrouvait avec un dossier arme qui contenait seul
	# un dossier battle qui contenait enfin les dossiers d'animation »). Donc `Units/Knight/battle/<arme>/<action>/` et
	# `Units/Knight/map/<arme>/<action>/` — la classe d'abord, l'arme ensuite. L'outil écrivait l'inverse ; il a été
	# corrigé le même jour, et les images déjà écrites ont suivi le déplacement de l'auteur sans rien perdre.
	#
	# ⚠️⚠️ SA LANCE MARQUE VRAIMENT SON COUP, ELLE : le mode 5 de son `.txt` n'est pas une incantation mais un vrai
	# JAVELOT (`attack_ranged`, 12 images, 0,917 s, coup à 0,327) — mesuré le 22 déc. 2026, avec les 3 autres gestes :
	# `attack` 0,367 (36 images), `attack_critical` 0,384 (85 images), `attack_critical_ranged` 0,570 (31 images).
	# ⚠️ AUCUNE NE RESSEMBLE À CELLE DU WARRIOR (0,368 / 0,439 / 0,529 / 0,758) : c'est exactement pourquoi la mesure
	# s'écrit dans la série de chaque classe au lieu de vivre dans une table au nom du clip.
	#
	# ⭐⭐⭐⭐⭐ CHAQUE ARME PORTE AUSSI SA BANDE DE CARTE (22 déc. 2026 : « pour le dossier map idem, il faut que tu
	# extrait des animations de marche avec épée et hache, tu peux prendre celles-ci elles me semble très proche de celle
	# avec la lance »). Les trois bandes sont donc déclarées DANS l'arme (`walk`/`stand`/`serie_map`), et non plus au
	# niveau de la classe : c'est ce que lit `_les_bandes_de_map`, et le pion du plateau change ainsi de dessin avec
	# l'arme tenue, comme la planche de combat.

	"Knight": {
		"armes": [
			# ⭐⭐⭐⭐⭐ LA LANCE DÉSORMAIS SANS CHAÎNE, LE JAVELOT AVEC ELLE (24 déc. 2026, demande de l'auteur :
			# « j'aimerais pour le knight que tu associes la lance à celle-ci …\2. Lance (No Chain) (Alt Range) -> elle
			# contient également le javelot en tant qu'arme à distance. L'animation de lance déjà extraite tu peux
			# renommer son dossier en "Lance (chain)" »).
			# ⚠️⚠️ CE DOSSIER PORTE LES DEUX DISTANCES, ET C'EST TOUT SON INTÉRÊT : son `.txt` a le mode 1 et le mode 3
			# (le coup au contact, dont les commentaires sont en JAPONAIS) ET les modes 5 et 6 (le JAVELOT lancé,
			# « 間接攻撃 » = attaque indirecte). Ils entrent dans la MÊME série sous leurs noms de toujours — `attack` et
			# `attack_ranged` — et c'est la DISTANCE entre les combattants qui choisit, jamais la portée de l'arme (voir
			# l'en-tête, modes 5 et 6). ⭐ IL N'Y A DONC PAS DE DOSSIER « javelot » À ÉCRIRE : le javelot EST le
			# `attack_ranged` de la lance, exactement comme la hachette EST l'`attack_ranged` du Warrior.
			{
				"categorie": "lance",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/2. Lance (No Chain) (Alt Range)",
				"serie_combat": "Knight/Knight_lance.tres",
				# ⚠️⚠️ LA LIGNE DES PIEDS DE CETTE CLASSE (mesurée à l'œil par l'auteur, 23 déc. 2026) : ZÉRO, parce que
				# les bottes de fer d'un chevalier SONT ce qu'il a de plus bas — sous elles, les pixels gris de l'ombre ne
				# se distinguent pas, et la règle automatique remonterait donc la figurine. Voir `GameConstants.LIGNE_DES_PIEDS`.
				"ligne_des_pieds": 0.0,
				# LA CARTE DE CETTE ARME : le chevalier VANILLA d'Intelligent Systems, la même main que le pion de son
				# Warrior (`Warrior (M) Axe {IS}`), donc celui qui va avec sa planche de combat.
				"stand": "Infantry - Knights, Generals, Armors/Knight (U) Lance {IS}-stand.png",
				"walk": "Infantry - Knights, Generals, Armors/Knight (U) Lance {IS}-walk.png",
				"serie_map": "Knight/Knight_tactique.tres",
			},
			# ⭐⭐⭐⭐⭐ LA LANCE À CHAÎNE, GARDÉE SOUS SON PROPRE NOM (24 déc. 2026, même demande). C'était la lance du
			# chevalier jusqu'à ce jour (`…/2. Lance`, celle dont le fer traîne une chaîne) : l'auteur la range à part
			# pour pouvoir la reprendre quand une arme du catalogue la demandera.
			# ⚠️⚠️ SON DOSSIER D'IMAGES A ÉTÉ DÉPLACÉ, PAS RECOPIÉ (`battle/lance` → `battle/lance_chain`) : ce sont les
			# MÊMES fichiers, et sa série se réécrit ici avec ses nouveaux chemins. ⚠️ Et la lance neuve n'a rien à
			# rebrancher : les fiches d'unité citent `Knight_lance.tres` PAR SON CHEMIN, et ce fichier est réécrit sur
			# place (son uid est conservé, comme à chaque réécriture).
			{
				"categorie": "lance_chain",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/2. Lance",
				"serie_combat": "Knight/Knight_lance_chain.tres",
				"ligne_des_pieds": 0.0,
			},
			# ⭐⭐⭐⭐⭐ L'ÉPÉE (22 déc. 2026, « Tu pourras faire également le 1. Sword (c'est une épée simple) »).
			# ⚠️⚠️ LA CATÉGORIE S'ÉCRIT « epee » ICI (SANS ACCENT) ET CE N'EST PAS UN OUBLI : ce mot-là ne sert qu'à
			# NOMMER LE DOSSIER DES IMAGES (`Assets/Sprites/Units/Knight/battle/epee/…`), et un chemin sans accent passe
			# partout. ⚠️ La clé de la table de la FICHE, elle, est la catégorie de l'OBJET — « épée », avec son accent,
			# comme dans `GameConstants.CATEGORIES_SRPG` — parce que c'est la valeur de `FicheItem.srpg_categorie` que le
			# jeu compare. Les deux n'ont pas à s'écrire pareil : l'une range des fichiers, l'autre décide en jeu.
			{
				"categorie": "epee",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/1. Sword",
				"serie_combat": "Knight/Knight_epee.tres",
				"ligne_des_pieds": 0.0,
				# LA CARTE DE L'ÉPÉE (22 déc. 2026, choix de l'auteur : « Knight (U) Sword {Agro} »).
				"stand": "Infantry - Knights, Generals, Armors/Knight (U) Sword {Agro}-stand.png",
				"walk": "Infantry - Knights, Generals, Armors/Knight (U) Sword {Agro}-walk.png",
				"serie_map": "Knight/Knight_tactique_epee.tres",
			},
			# ⭐⭐⭐⭐⭐ LA HACHE (22 déc. 2026 : « Pour la hache, prends "3. Axe (V2)" pour le moment une hache de base on
			# verra les autres si c'est intéressant peut être plus tard ;) »). ⚠️ C'est la V2 du dossier — il en porte
			# aussi une nue, une « (+Handaxe) » qui lance vraiment, une « (Armads) », une « (Chain) », une « (Swing) »…
			# : celle-ci est sa HACHE DE BASE, et les autres resteront disponibles sans rien déplacer.
			{
				"categorie": "hache",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/3. Axe (V2)",
				"serie_combat": "Knight/Knight_hache.tres",
				"ligne_des_pieds": 0.0,
				# LA CARTE DE LA HACHE (22 déc. 2026, choix de l'auteur : « Knight (U) Axe {Agro} »).
				"stand": "Infantry - Knights, Generals, Armors/Knight (U) Axe {Agro}-stand.png",
				"walk": "Infantry - Knights, Generals, Armors/Knight (U) Axe {Agro}-walk.png",
				"serie_map": "Knight/Knight_tactique_hache.tres",
			},
		],
		# ⚠️⚠️ LES TROIS BANDES DE CARTE (lance, épée, hache) SONT DÉCLARÉES DANS CHAQUE ARME, ci-dessus, et non plus ici :
		# la classe n'en porte plus aucune. C'est `_les_bandes_de_map` qui les ramasse, et le pion du plateau change de
		# dessin avec l'arme tenue.
	},
	# ⭐⭐⭐⭐⭐ LE CAVALIER (24 déc. 2026, demande de l'auteur : « Tu peux maintenant extraire les animations pour une
	# nouvelle classe Cavalier (j'ai créé classe + perso + monstre) …\[Cavalier-Base] [M] Vanilla +Weapons — à mettre à
	# l'échelle et aligner avec les autres puis je te donnerai les ajustements avec la scène d'alignement »).
	# C'est la PREMIÈRE CLASSE MONTÉE du jeu, et sa planche est celle du cavalier VANILLA d'Intelligent Systems, comme le
	# Warrior et le Chevalier (« Vanilla Cavalier by IS » dit son CREDITS ; les autres armes du pack sont des ajouts).
	#
	# ⚠️⚠️ SES QUATRE ARMES SONT CELLES DU CATALOGUE, VÉRIFIÉES SUR LES OBJETS ET NON SUPPOSÉES : `iron_sword` (« épée »),
	# `iron_spear` (« lance »), `iron_axe` (« hache ») et `hand_axe` (« hachette ») listent tous les quatre `83` dans leur
	# `classes_autorisees` — 83 est l'identifiant de cette classe (`Resources/Classes/SRPG_FE/cavalier.tres`) et c'est LUI
	# qui décide de ce qu'elle peut porter. ⚠️ Le catalogue n'a NI ARC NI MAGIE : les planches `5. Bow` et `6. Magic` du
	# dépôt ne servent donc à rien ici, et `2. Lance (Ranged Magic)` (une javeline MAGIQUE, de Seliost1) non plus — la
	# lance de mêlée porte déjà la sienne, son mode 5 est un vrai javelot, comme celle du Chevalier.
	#
	# ⚠️⚠️ UNE SEULE VARIANTE DE CHAQUE ARME ENTRE EN JEU, ET LE CHOIX SE VOIT : le pack ne propose la hache et la hachette
	# qu'en DEUX DESSINS CONCURRENTS — `3. Axe (Alt1)` / `(Alt2)` et `4. Handaxe (Alt1)` / `(Alt2)`, « Axe Alt1 by
	# Primefusion, Axe Alt2 by Skitty » (CREDITS du pack). C'est Alt1 qui est déclaré ici (le premier nommé). Passer à
	# Alt2 = une ligne à changer ci-dessous et l'outil relancé, mais ⚠️ la réécriture reprend la ligne des pieds DÉCLARÉE
	# ICI : si l'auteur l'a réglée à l'œil entre-temps, la reporter dans `ligne_des_pieds` AVANT de relancer.
	#
	# ⭐⭐⭐⭐⭐ SA BANDE DE MAP EST MONTÉE ET PASSE POURTANT DANS LA FENÊTRE 32x32 : mesuré le 24 déc. 2026, TOUTES les
	# bandes de cavalier du dépôt font 32x480, exactement comme celles des classes à pied — la monture est dessinée DANS la
	# cellule. Celle qui est retenue est `Cavalier (M) Lance {IS}` : le vanille d'Intelligent Systems, la même main que
	# `Warrior (M) Axe {IS}` et `Knight (U) Lance {IS}`, et l'arme que porte le monstre (`iron_spear`). ⚠️ Elle est
	# déclarée AU NIVEAU DE LA CLASSE (un seul pion, comme le Warrior) : le cavalier change de dessin de combat avec son
	# arme, mais pas de pion.
	"Cavalier": {
		"armes": [
			{
				"categorie": "epee",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Cavalier-Base] [M] Vanilla +Weapons/1. Sword",
				"serie_combat": "Cavalier/Cavalier_epee.tres",
				# ⭐⭐⭐⭐⭐ SON PION, LE BRIN {Agro} DE L'ÉPÉE (24 déc. 2026, demande de l'auteur : « pour les autres armes
				# tu peux prendre les versions {Agro} comme on a fait pour le knight »). ⚠️ Le dépôt en propose DEUX —
				# `Cavalier (M) Sword {Agro}` et `Cavalier (M) Sword (closer to vanilla) {Agro,ToGY}` : c'est le premier
				# qui entre, exactement comme pour son Chevalier (`Knight (U) Sword {Agro}`).
				"stand": "Mounted - Cavs, Paladins, Rangers/Cavalier (M) Sword {Agro}-stand.png",
				"walk": "Mounted - Cavs, Paladins, Rangers/Cavalier (M) Sword {Agro}-walk.png",
				"serie_map": "Cavalier/Cavalier_tactique_epee.tres",
				# ⚠️ ZÉRO COMME LES CHEVALIERS, en attendant la valeur de l'œil de l'auteur : sous un cheval ce sont les
				# SABOTS qui touchent le sol, et l'ombre qui les entoure est justement ce que la règle automatique prend
				# pour le bas du dessin (voir `GameConstants.LIGNE_DES_PIEDS`).
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "lance",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Cavalier-Base] [M] Vanilla +Weapons/2. Lance",
				"serie_combat": "Cavalier/Cavalier_lance.tres",
				# ⭐⭐⭐⭐⭐ SON PION : `Cavalier (M) Lance {IS}`, le vanille d'Intelligent Systems — la même main que
				# `Warrior (M) Axe {IS}` et `Knight (U) Lance {IS}`, et l'arme que porte le monstre (`iron_spear`). ⚠️ Ses
				# images ont été DÉPLACÉES, pas recopiées (`map/<action>/` → `map/lance/<action>/`, 24 déc. 2026, « il faut
				# harmoniser avec le knight ») : ce sont les MÊMES fichiers, et sa série se réécrit sur place en gardant
				# son uid — les deux fiches qui la citent n'ont donc rien à changer.
				"stand": "Mounted - Cavs, Paladins, Rangers/Cavalier (M) Lance {IS}-stand.png",
				"walk": "Mounted - Cavs, Paladins, Rangers/Cavalier (M) Lance {IS}-walk.png",
				"serie_map": "Cavalier/Cavalier_tactique.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "hache",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Cavalier-Base] [M] Vanilla +Weapons/3. Axe (Alt1)",
				"serie_combat": "Cavalier/Cavalier_hache.tres",
				# ⭐⭐⭐⭐⭐ SON PION : ⚠️⚠️ IL N'Y A **AUCUN {Agro} POUR LA HACHE** (vérifié le 24 déc. 2026 : les bandes
				# d'homme du cavalier sont {SALVAGED}, {Siuloir}, {Leo_Link} et « Bird Axe {Dutch Introvert} »). C'est
				# **{Siuloir}** qui est retenu, et c'est un choix QUI SE VOIT : à l'œil, c'est le seul dont le CAVALIER ET
				# LE CHEVAL sont ceux du vanille — même armure bleue, même robe brune, même casque — là où {SALVAGED}
				# redessine la monture et {Leo_Link} coiffe le cavalier d'un panache blanc. C'est le critère de l'auteur
				# (« comme on a fait pour le knight » : un brin au plus près du vanille). ⚠️ Changer d'avis ne coûte qu'une
				# ligne ici et un relancement : une série de carte ne porte ni mesure de coup ni ligne des pieds.
				"stand": "Mounted - Cavs, Paladins, Rangers/Cavalier (M) Axe {Siuloir}-stand.png",
				"walk": "Mounted - Cavs, Paladins, Rangers/Cavalier (M) Axe {Siuloir}-walk.png",
				"serie_map": "Cavalier/Cavalier_tactique_hache.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "hachette",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Cavalier-Base] [M] Vanilla +Weapons/4. Handaxe (Alt1)",
				"serie_combat": "Cavalier/Cavalier_hachette.tres",
				# ⚠️⚠️ AUCUNE BANDE DE CARTE À ELLE, ET CE N'EST PAS UN OUBLI : une hachette se dessine sur la MÊME monture
				# qu'une hache — le dépôt ne propose aucun pion « hachette » pour un cavalier, et Fire Emblem n'en a jamais
				# dessiné, parce que le pion du plateau ne montre pas l'arme de jet. La fiche du cavalier pointe donc
				# « hachette » sur la série de la HACHE, et l'outil n'écrit aucun dossier `map/hachette/` (la table de la
				# fiche, elle, les distingue — c'est là que ça se règle, pas dans des fichiers jumeaux).
				"ligne_des_pieds": 0.0,
			},
		],
		# ⚠️⚠️ LES BANDES DE CARTE SONT MONTÉES DANS CHAQUE ARME, CI-DESSUS (24 déc. 2026, demande de l'auteur : « les
		# animations de la map tu n'as pas créé de dossier avec le nom de l'arme correspondante il faut harmoniser avec le
		# knight »). Le pion du cavalier change donc de dessin avec l'arme tenue, exactement comme celui du Chevalier, et
		# les images vivent sous `Units/Cavalier/map/<arme>/<action>/`.
	},
	# ⭐⭐⭐⭐⭐ TREIZE CLASSES D'UN COUP (24 déc. 2026, demande de l'auteur : il donne le dossier d'`Assets` ET le chemin du
	# dépôt, « selon les mêmes méthodes »). ⚠️⚠️ AUCUNE N'EST ENCORE UNE CLASSE DU JEU (`Resources/Classes/SRPG_FE` n'a que
	# Warrior 81, Mercenary 70, Infantry 66, Knight 67 et Cavalier 83) : leurs identifiants restent donc à créer, et leurs
	# CATÉGORIES ne se lisent PAS sur les objets comme pour le Cavalier — elles viennent des réponses de l'auteur, ce jour-là.
	#
	# ⚠️⚠️ LA RÈGLE DES PLANCHES, donnée pour le Chevalier et confirmée ici : « Pour commencer les bases c'est déjà pas mal ;)
	# si on veut vraiment des variantes ce sera au coup par coup ». On prend donc la planche NUMÉROTÉE DE BASE de chaque arme
	# (`1. Sword`, `2. Lance`, `3. Axe`, `4. Handaxe`, `5. Bow`, `6. Magic`, `7. Staff`, `1. Knife`) et les variantes nommées
	# restent dans le dépôt, disponibles au coup par coup (`(Durandal)`, `(Armads)`, `(V2)`, `(Alt Range)`, `(Crossbow)`,
	# `(+Handaxe)`, `(Fixed)`, `{Yerek}`…).
	#
	# ⭐⭐⭐⭐⭐ TROIS CATÉGORIES NEUVES, NOMMÉES PAR LUI (24 déc. 2026) : **« magie »**, **« couteau »** et **« bâton »**,
	# ajoutées à `GameConstants.CATEGORIES_SRPG` et aux trois `@export_enum` qui la recopient. ⚠️⚠️ ET LES ÉLÉMENTS (feu,
	# eau, vent, terre, sacré, sombre) N'EN SONT PAS DES CATÉGORIES D'ANIMATION — ses mots : « les catégories que j'ai
	# ajoutées ne sont pas pour les armes/animations mais pour le triangle à mettre dans les capacités ». Un prêtre et un
	# mage se dessinent donc tous deux en « magie », et c'est le bâton qui soigne qui a la sienne.
	#
	# ⚠️⚠️ UNE SEULE BANDE DE CARTE PAR CLASSE, ET ELLE EST MONTÉE DANS L'ARME QU'ELLE MONTRE : `map/<arme>/<action>/`, la
	# règle posée avec le Cavalier. ⚠️ AUCUNE DE CES TREIZE N'A DE BRIN {Agro} DANS LE DÉPÔT (vérifié le 24 déc. 2026) :
	# leur pion ne peut donc pas suivre l'arme comme celui du Chevalier, et leurs fiches n'auront pas besoin de table
	# tactique — le repli sur `animations_tactiques` donne la bonne série.
	#
	# ⚠️ `ligne_des_pieds` EST POSÉE À 0,0 PARTOUT : une valeur d'ATTENTE, à corriger à l'œil dans la sonde d'alignement
	# (voir `GameConstants.LIGNE_DES_PIEDS`) — elle a été juste pour le Cavalier, monté lui aussi.
	"Berserker": {
		"armes": [
			{
				"categorie": "hache",
				"combat": "Infantry - (Axe) Brigs, Pirates, Zerkers/[Berserker-Base] Vanilla +Magic [M]/3. Axe",
				"serie_combat": "Berserker/Berserker_hache.tres",
				# ⚠️⚠️ SA PLANCHE DÉCLARE UN LANCER QUI N'EN EST PAS UN (mesuré le 24 déc. 2026) : ses modes 5 et 6 ne
				# portent QU'UNE SEULE image, là où la hache du Warrior en a douze. C'est un gabarit vide de l'auteur du
				# pack, pas un geste — ⭐ les deux clips ne sont donc PAS écrits, et le jeu retombe sur le geste ordinaire
				# (`attack`) : un lancer d'une image ne montrerait qu'un sursaut d'une image. ⚠️ La HACHETTE, elle, garde
				# les siens (cinq images, une vraie arme de jet), et c'est elle qui porte le lancer de cette famille.
				"clips": ["idle", "attack", "attack_missed", "attack_critical", "dodge"],
				"ligne_des_pieds": 0.0,
				"stand": "Infantry - (Axe) Brigs, Pirates, Zerkers/Berserker (M) Axe {IS}-stand.png",
				"walk": "Infantry - (Axe) Brigs, Pirates, Zerkers/Berserker (M) Axe {IS}-walk.png",
				"serie_map": "Berserker/Berserker_tactique.tres",
			},
			{
				"categorie": "hachette",
				"combat": "Infantry - (Axe) Brigs, Pirates, Zerkers/[Berserker-Base] Vanilla +Magic [M]/4. Handaxe",
				"serie_combat": "Berserker/Berserker_hachette.tres",
				"ligne_des_pieds": 0.0,
			},
		],
	},
	"Brigand": {
		"armes": [
			{
				"categorie": "hache",
				"combat": "Infantry - (Axe) Brigs, Pirates, Zerkers/[Brigand-Base] Vanilla +Magic Anims [M]/3. Axe",
				"serie_combat": "Brigand/Brigand_hache.tres",
				# Même gabarit vide que le Berserker : le lancer de la hache tient en UNE image, il n'est pas écrit (la
				# hachette porte le vrai lancer de la famille).
				"clips": ["idle", "attack", "attack_missed", "attack_critical", "dodge"],
				"ligne_des_pieds": 0.0,
				"stand": "Infantry - (Axe) Brigs, Pirates, Zerkers/Brigand (M) Axe {IS}-stand.png",
				"walk": "Infantry - (Axe) Brigs, Pirates, Zerkers/Brigand (M) Axe {IS}-walk.png",
				"serie_map": "Brigand/Brigand_tactique.tres",
			},
			{
				"categorie": "hachette",
				"combat": "Infantry - (Axe) Brigs, Pirates, Zerkers/[Brigand-Base] Vanilla +Magic Anims [M]/4. Handaxe",
				"serie_combat": "Brigand/Brigand_hachette.tres",
				"ligne_des_pieds": 0.0,
			},
		],
	},
	"Pirate": {
		"armes": [
			{
				"categorie": "hache",
				# ⚠️ Le pack du Pirate s'appelle « +Sword » : il porte une épée, mais l'auteur n'a demandé que hache et
				# hachette pour cette classe (réponse du 24 déc. 2026 : « Oui, c'est bon »).
				"combat": "Infantry - (Axe) Brigs, Pirates, Zerkers/[Pirate-Base] Vanilla +Sword [M] by Pimpstick/3. Axe",
				"serie_combat": "Pirate/Pirate_hache.tres",
				# Même gabarit vide que le Berserker : le lancer de la hache tient en UNE image, il n'est pas écrit (la
				# hachette porte le vrai lancer de la famille).
				"clips": ["idle", "attack", "attack_missed", "attack_critical", "dodge"],
				"ligne_des_pieds": 0.0,
				"stand": "Infantry - (Axe) Brigs, Pirates, Zerkers/Pirate (M) Axe {IS}-stand.png",
				"walk": "Infantry - (Axe) Brigs, Pirates, Zerkers/Pirate (M) Axe {IS}-walk.png",
				"serie_map": "Pirate/Pirate_tactique.tres",
			},
			{
				"categorie": "hachette",
				"combat": "Infantry - (Axe) Brigs, Pirates, Zerkers/[Pirate-Base] Vanilla +Sword [M] by Pimpstick/4. Handaxe",
				"serie_combat": "Pirate/Pirate_hachette.tres",
				"ligne_des_pieds": 0.0,
			},
		],
	},
	"Archer": {
		"armes": [
			{
				"categorie": "arc",
				"combat": "Infantry - (Bow) Archers and Hunters/[Archer-Base] Vanilla FE7 + Magic [M] by Merpin/5. Bow",
				"serie_combat": "Archer/Archer_arc.tres",
				"ligne_des_pieds": 0.0,
				"stand": "Infantry - (Bow) Archers and Hunters/Archer (M) {IS}-stand.png",
				"walk": "Infantry - (Bow) Archers and Hunters/Archer (M) {IS}-walk.png",
				"serie_map": "Archer/Archer_tactique.tres",
			},
		],
	},
	"Sniper": {
		"armes": [
			{
				"categorie": "arc",
				# ⚠️ Le pack porte aussi une ARBALÈTE (`5. Bow (Crossbow)`) : elle reste dans le dépôt (règle des bases).
				"combat": "Infantry - (Bow) Snipers and Ballistae/[Sniper-Base] Vanilla FE7 + magic [M] by Merpin/5. Bow",
				"serie_combat": "Sniper/Sniper_arc.tres",
				"ligne_des_pieds": 0.0,
				"stand": "Infantry - (Bow) Snipers and Ballistae/Sniper (M) {IS}-stand.png",
				"walk": "Infantry - (Bow) Snipers and Ballistae/Sniper (M) {IS}-walk.png",
				"serie_map": "Sniper/Sniper_tactique.tres",
			},
		],
	},
	"Soldier": {
		"armes": [
			{
				"categorie": "lance",
				# ⚠️ Le pack porte aussi une épée et un bâton (`1. Sword`, `7. Staff`) : non demandés pour cette classe.
				"combat": "Infantry - (Lnc) Soldiers, Halberdiers/[Soldier-Base] Vanilla +Weapons [M]/2. Lance",
				"serie_combat": "Soldier/Soldier_lance.tres",
				"ligne_des_pieds": 0.0,
				"stand": "Infantry - (Lnc) Soldiers, Halberdiers/Soldier (M) Lance {IS}-stand.png",
				"walk": "Infantry - (Lnc) Soldiers, Halberdiers/Soldier (M) Lance {IS}-walk.png",
				"serie_map": "Soldier/Soldier_tactique.tres",
			},
		],
	},
	"Thief": {
		"armes": [
			{
				"categorie": "epee",
				"combat": "Infantry - (Swd) Thieves, Rogues, Assassins/[Thief-Base] Vanilla FE7 Legault Repal +Knife [M]/1. Sword",
				"serie_combat": "Thief/Thief_epee.tres",
				"ligne_des_pieds": 0.0,
				"stand": "Infantry - (Swd) Thieves, Rogues, Assassins/Thief (M) {IS}-stand.png",
				"walk": "Infantry - (Swd) Thieves, Rogues, Assassins/Thief (M) {IS}-walk.png",
				"serie_map": "Thief/Thief_tactique.tres",
			},
			{
				# ⭐⭐⭐⭐⭐ LA PREMIÈRE ARME DE LA CATÉGORIE « couteau » (24 déc. 2026 : « Nouvelle catégorie "couteau" »).
				"categorie": "couteau",
				"combat": "Infantry - (Swd) Thieves, Rogues, Assassins/[Thief-Base] Vanilla FE7 Legault Repal +Knife [M]/1. Knife",
				"serie_combat": "Thief/Thief_couteau.tres",
				"ligne_des_pieds": 0.0,
			},
		],
	},
	"Priest": {
		"armes": [
			{
				# ⭐⭐⭐⭐⭐ PREMIÈRE CATÉGORIE « magie » (24 déc. 2026) : l'incantation, pour le prêtre COMME pour le mage.
				"categorie": "magie",
				"combat": "Magi - Holy-Type/[T1 Priest-Base] Vanilla Priest +Magic [M]/6. Magic",
				"serie_combat": "Priest/Priest_magie.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				# ⭐⭐⭐⭐⭐ ET LA PREMIÈRE « bâton » : le soin, qui a sa propre planche. ⚠️ C'est CELLE-CI que le pion du
				# prêtre montre (la bande vanille le dessine un bâton en main), et elle porte donc la carte de la classe.
				"categorie": "baton",
				"combat": "Magi - Holy-Type/[T1 Priest-Base] Vanilla Priest +Magic [M]/7. Staff",
				"serie_combat": "Priest/Priest_baton.tres",
				"ligne_des_pieds": 0.0,
				"stand": "Magi - Holy-Type/Priest (M) Staff {IS}-stand.png",
				"walk": "Magi - Holy-Type/Priest (M) Staff {IS}-walk.png",
				"serie_map": "Priest/Priest_tactique.tres",
			},
		],
	},
	"Mage": {
		"armes": [
			{
				"categorie": "magie",
				"combat": "Magi - Nature-Type/[Mage-Base] Vanilla FE7-8 +Fix [M] by Shin19/6. Magic",
				"serie_combat": "Mage/Mage_magie.tres",
				"ligne_des_pieds": 0.0,
				"stand": "Magi - Nature-Type/Mage (M) {IS}-stand.png",
				"walk": "Magi - Nature-Type/Mage (M) {IS}-walk.png",
				"serie_map": "Mage/Mage_tactique.tres",
			},
		],
	},
	"Paladin": {
		"armes": [
			{
				"categorie": "epee",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Paladin-Base] [M] Vanilla +Weapons/1. Sword",
				"serie_combat": "Paladin/Paladin_epee.tres",
				# ⭐⭐⭐⭐⭐ SON PION, L'ÉPÉE (24 déc. 2026, demande de l'auteur : « pour les variantes map regarde dans celles
				# qui ont des armes alternatives si tu peux en trouver une assez proche »). ⚠️⚠️ LE PALADIN MÂLE N'A QUE
				# DEUX BANDES À L'ÉPÉE DANS TOUT LE DÉPÔT : `(F) Sword {RobertFPY}` — une femme, écartée — et
				# `(M) v2 Sword {RobertFPY}`. C'est la seconde qui entre, et la HACHE vient du même auteur et du même jeu
				# « v2 » (`(M) v2 Axe {RobertFPY}`) : les deux armes neuves du paladin partagent donc une seule main, ce que
				# l'œil préfère au mélange. La lance reste le vanille `{IS}`.
				"stand": "Mounted - Cavs, Paladins, Rangers/Paladin (M) v2 Sword {RobertFPY}-stand.png",
				"walk": "Mounted - Cavs, Paladins, Rangers/Paladin (M) v2 Sword {RobertFPY}-walk.png",
				"serie_map": "Paladin/Paladin_tactique_epee.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "lance",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Paladin-Base] [M] Vanilla +Weapons/2. Lance",
				"serie_combat": "Paladin/Paladin_lance.tres",
				"ligne_des_pieds": 0.0,
				"stand": "Mounted - Cavs, Paladins, Rangers/Paladin (M) Lance {IS}-stand.png",
				"walk": "Mounted - Cavs, Paladins, Rangers/Paladin (M) Lance {IS}-walk.png",
				"serie_map": "Paladin/Paladin_tactique.tres",
			},
			{
				"categorie": "hache",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Paladin-Base] [M] Vanilla +Weapons/3. Axe",
				"serie_combat": "Paladin/Paladin_hache.tres",
				# ⭐⭐⭐⭐⭐ SON PION, LA HACHE : le même auteur et le même jeu que son épée (voir plus haut), seul couple de
				# bandes à la hache pour un paladin homme. Les bandes à la hache d'un paladin se comptent sur les doigts
				# d'une main : deux femmes (`(F) Axe {L95}`, `(U) Gendarme Axe`) et celle-ci.
				"stand": "Mounted - Cavs, Paladins, Rangers/Paladin (M) v2 Axe {RobertFPY}-stand.png",
				"walk": "Mounted - Cavs, Paladins, Rangers/Paladin (M) v2 Axe {RobertFPY}-walk.png",
				"serie_map": "Paladin/Paladin_tactique_hache.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "hachette",
				"combat": "Mounted - Cavs, Paladins, Rangers/[Paladin-Base] [M] Vanilla +Weapons/4. Handaxe",
				"serie_combat": "Paladin/Paladin_hachette.tres",
				# ⚠️⚠️ AUCUNE BANDE DE CARTE À ELLE, comme la hachette du Cavalier : le pion du plateau ne montre pas l'arme
				# de jet, et le dépôt n'a jamais dessiné un paladin à la hachette. C'est la TABLE DE LA FICHE qui règle ça —
				# « hachette » y pointe sur la série de la HACHE, et l'outil n'écrit donc aucun dossier `map/hachette/`.
				"ligne_des_pieds": 0.0,
			},
		],
	},
	"PegasusKnight": {
		"armes": [
			{
				"categorie": "epee",
				"combat": "Mounted - Pegs, Wyverns, Griffons/[Peg T1 Base] [F] Vanilla +Weapons/1. Sword",
				"serie_combat": "PegasusKnight/PegasusKnight_epee.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "lance",
				"combat": "Mounted - Pegs, Wyverns, Griffons/[Peg T1 Base] [F] Vanilla +Weapons/2. Lance",
				"serie_combat": "PegasusKnight/PegasusKnight_lance.tres",
				"ligne_des_pieds": 0.0,
				# ⚠️⚠️ LE PÉGASE N'A AUCUNE BANDE SIGNÉE {IS} NI {Agro} (vérifié : les trois du dépôt sont des reprises
				# FE4/FE5 de {Stephano, Zane} et {Stephano, Zane, Norikins}, quasi identiques à l'œil). Celle-ci est
				# retenue — un brin à deux auteurs, la plus « de base » des trois — comme {Siuloir} l'a été pour la hache
				# du Cavalier. ⚠️ Les deux autres restent dans le dépôt si l'œil de l'auteur en préfère une.
				"stand": "[AB] FE5 Map Sprites/Pegasus Knight (F) {Stephano, Zane}-stand.png",
				"walk": "[AB] FE5 Map Sprites/Pegasus Knight (F) {Stephano, Zane}-walk.png",
				"serie_map": "PegasusKnight/PegasusKnight_tactique.tres",
			},
		],
	},
	# ⭐⭐⭐⭐⭐ LE PÉGASE « B » — LA SEULE VARIANTE DE PION DEMANDÉE PAR L'AUTEUR (24 déc. 2026). Sa décision exacte : « Extrait
	# Flasuban dans un dossier "PegasusKnightB" et garde le premier, maintenant qu'il est extrait ça fait toujours des
	# variantes possibles pour des personnages particuliers, on utilisera le B pour les personnages génériques ;) ».
	#
	# ⇒ Le PÉGASE NE CHANGE PAS (voir plus haut : son pion reste le FE4/FE5 bleu foncé, pour ses DEUX armes), et la famille
	# de Flasuban — la SEULE qui porte une épée — vit ici, dans une classe à part. ⚠️⚠️ LES DEUX BANDES VONT ENSEMBLE : c'est
	# la lance de Flasuban qui va avec l'épée de Flasuban (même main, même époque, même cheval blanc), et non la bleue — une
	# classe, un cheval. ⚠️ Elle est plus pratique que la bleue pour la carte : les DEUX armes y ont leur pion, là où la
	# bleue n'a que la lance et sert le même dessin à l'épée.
	#
	# ⚠️⚠️ CETTE ENTRÉE N'A PAS DE PLANCHE DE COMBAT, ET C'EST VOULU : c'est une VARIANTE DE PION, pas une classe de plus —
	# elle joue les mêmes planches de combat que `PegasusKnight` (ses fiches les pointeront), et n'écrit donc aucun
	# `battle/`. ⇒ On ne l'appelle QU'AVEC `ecrire_la_map` : `ecrire_le_combat("PegasusKnightB")` partirait chercher un
	# dossier de planche vide (aucune clé `combat`). ⚠️ Et pas de `ligne_des_pieds` non plus : elle n'appartient qu'aux
	# séries de COMBAT, et une série de carte ne la porte pas (voir la hachette du Cavalier).
	"PegasusKnightB": {
		"armes": [
			{
				"categorie": "lance",
				"stand": "Mounted - Pegs, Wyverns, Griffons/Pegasi (F) T1 Lance (Flasuban)-stand.png",
				"walk": "Mounted - Pegs, Wyverns, Griffons/Pegasi (F) T1 Lance (Flasuban)-walk.png",
				"serie_map": "PegasusKnightB/PegasusKnightB_tactique.tres",
			},
			{
				"categorie": "epee",
				"stand": "Mounted - Pegs, Wyverns, Griffons/Pegasi (F) T1 Sword (Flasuban)-stand.png",
				"walk": "Mounted - Pegs, Wyverns, Griffons/Pegasi (F) T1 Sword (Flasuban)-walk.png",
				"serie_map": "PegasusKnightB/PegasusKnightB_tactique_epee.tres",
			},
		],
	},
	"WyvernKnight": {
		"armes": [
			{
				"categorie": "lance",
				"combat": "Mounted - Pegs, Wyverns, Griffons/[WK Base] [U] Repal +Weapons/2. Lance",
				"serie_combat": "WyvernKnight/WyvernKnight_lance.tres",
				"ligne_des_pieds": 0.0,
				# ⚠️⚠️ SA BANDE FAIT 32 x 488, PAS 32 x 480 (24 déc. 2026). Mesuré : ce sont BIEN des cellules de 32
				# rangées, le dessin occupe le bas de chacune, et les 8 rangées de trop sont à la fin — les quinze
				# cellules tiennent donc dans les 480 premières, et la fenêtre de l'outil (32x32) reste juste.
				"stand": "Mounted - Pegs, Wyverns, Griffons/Wyvern Knight (U) Lance {IS}-stand.png",
				"walk": "Mounted - Pegs, Wyverns, Griffons/Wyvern Knight (U) Lance {IS}-walk.png",
				"serie_map": "WyvernKnight/WyvernKnight_tactique.tres",
			},
			{
				"categorie": "hache",
				"combat": "Mounted - Pegs, Wyverns, Griffons/[WK Base] [U] Repal +Weapons/3. Axe",
				"serie_combat": "WyvernKnight/WyvernKnight_hache.tres",
				# Même gabarit vide que le Berserker : le lancer de la hache tient en UNE image, il n'est pas écrit (la
				# hachette porte le vrai lancer de la famille).
				"clips": ["idle", "attack", "attack_missed", "attack_critical", "dodge"],
				# ⭐⭐⭐⭐⭐ SON PION, LA HACHE (24 déc. 2026) : `(U) Axe {ArcaneEli}` — la SEULE bande à la hache d'un wyvern
				# knight non promu qui ne soit pas une femme, et, à l'œil, la même monture bleue que `(U) Lance {IS}` :
				# même corps, même aile, même selle, seule l'arme change. ⚠️ Les deux autres sont `(F) Axe {ArcaneEli,
				# Blood, Yikes!}` (une femme) et des bandes de wyvern LORD (une promotion, pas cette classe).
				"stand": "Mounted - Pegs, Wyverns, Griffons/Wyvern Knight (U) Axe {ArcaneEli}-stand.png",
				"walk": "Mounted - Pegs, Wyverns, Griffons/Wyvern Knight (U) Axe {ArcaneEli}-walk.png",
				"serie_map": "WyvernKnight/WyvernKnight_tactique_hache.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "hachette",
				"combat": "Mounted - Pegs, Wyverns, Griffons/[WK Base] [U] Repal +Weapons/4. Handaxe",
				"serie_combat": "WyvernKnight/WyvernKnight_hachette.tres",
				# ⚠️⚠️ Aucune bande à elle (voir la hachette du Cavalier) : la fiche pointe « hachette » sur la série de la
				# hache, l'outil n'écrit aucun dossier `map/hachette/`.
				"ligne_des_pieds": 0.0,
			},
		],
	},
	"General": {
		"armes": [
			{
				"categorie": "epee",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/1. Sword",
				"serie_combat": "General/General_epee.tres",
				# ⭐⭐⭐⭐⭐ SON PION, L'ÉPÉE (24 déc. 2026). ⚠️⚠️ AUCUNE BANDE D'ÉPÉE SIGNÉE {IS} N'EXISTE POUR UN GÉNÉRAL :
				# le dépôt n'en a que six, et l'œil les a toutes vues côte à côte. C'est `(U) Shield Sword {Shinkuma,
				# Nuramon}` qui est retenue : le MÊME grand bouclier que le vanille `(U) Lance {IS}` et le même bleu — les
				# autres changent de casque (`{Norikins}`), de silhouette (cape) ou d'armure (Gendarme). Une bande à l'épée
				# d'une FEMME (`(F) Sword {Norikins, Stormblight}`) a été regardée aussi : sous une armure complète la
				# différence ne se voit pas, mais rien ne justifie de la préférer.
				"stand": "Infantry - Knights, Generals, Armors/General (U) Shield Sword {Shinkuma, Nuramon}-stand.png",
				"walk": "Infantry - Knights, Generals, Armors/General (U) Shield Sword {Shinkuma, Nuramon}-walk.png",
				"serie_map": "General/General_tactique_epee.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "lance",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/2. Lance",
				"serie_combat": "General/General_lance.tres",
				"ligne_des_pieds": 0.0,
				# Même cas que le Wyvern : bande de 32 x 488, cellules de 32 rangées comme les autres.
				"stand": "Infantry - Knights, Generals, Armors/General (U) Lance {IS}-stand.png",
				"walk": "Infantry - Knights, Generals, Armors/General (U) Lance {IS}-walk.png",
				"serie_map": "General/General_tactique.tres",
			},
			{
				"categorie": "hache",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/3. Axe",
				"serie_combat": "General/General_hache.tres",
				# ⭐⭐⭐⭐⭐ SON PION, LA HACHE : `(U) Axe {IS, Blademaster}` — la SEULE bande à la hache signée {IS} pour un
				# général, donc celle de la même main que la lance déjà en service. À l'œil, c'est la même armure bleue,
				# le même bouclier, la même pose, l'arme seule change : le cas le plus net des treize.
				"stand": "Infantry - Knights, Generals, Armors/General (U) Axe {IS, Blademaster}-stand.png",
				"walk": "Infantry - Knights, Generals, Armors/General (U) Axe {IS, Blademaster}-walk.png",
				"serie_map": "General/General_tactique_hache.tres",
				"ligne_des_pieds": 0.0,
			},
			{
				"categorie": "hachette",
				"combat": "Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/4. Handaxe",
				"serie_combat": "General/General_hachette.tres",
				# ⚠️⚠️ Aucune bande à elle (voir la hachette du Cavalier) : la fiche pointe « hachette » sur la série de la
				# hache, l'outil n'écrit aucun dossier `map/hachette/`.
				"ligne_des_pieds": 0.0,
			},
		],
	},
}


## ==============================================================================
## LE COMBAT
## ==============================================================================

## Écrire la série de COMBAT d'une classe (vue de profil, celle que la fenêtre d'un coup joue).
## ⚠️ `forcer` RÉÉCRIT TOUT, images comprises : sans lui, une image déjà présente est SAUTÉE (voir le rapport).
##
## ⭐⭐⭐⭐ UNE CLASSE PEUT PORTER PLUSIEURS PLANCHES, UNE PAR ARME (22 déc. 2026, pour la prochaine classe de l'auteur,
## qui manie épée, lance ET hache). Voir `CLASSES` : la forme d'origine — une seule planche, clé `combat` — reste
## servie telle quelle, et la forme nouvelle liste ses armes dans `armes`.
##
## ⚠️⚠️ CHAQUE PLANCHE ÉCRIT SA PROPRE SÉRIE, ET LES CLIPS GARDENT LEURS NOMS (`attack`, `attack_ranged`…) : c'est la
## CATÉGORIE de l'arme, portée par l'objet du catalogue, qui dit au jeu laquelle jouer (voir
## `FicheEntite.serie_pour_l_arme`). ⚠️ Rien ne s'appelle donc `attack_epee` : des clips nommés par arme auraient
## réveillé le piège de `AnimationsDeCreature.nom_de`, qui tire une « variante » AU HASARD quand le nom de base manque.
##
## ⚠️⚠️ ET LES IMAGES SE RANGENT PAR ARME QUAND LA PLANCHE EN DÉCLARE UNE, APRÈS `battle` (`Hero/battle/epee/…`) :
## sans ce cran, l'épée et la lance écriraient leurs images dans le MÊME dossier, et la seconde planche sauterait les
## fichiers de la première (des images identiques de nom, un contenu différent). Une classe à UNE SEULE planche garde
## son rangement d'origine (`Warrior/battle/attack/…`), donc rien ne bouge pour ce qui existe. La carte suit la même
## règle, après `map` (voir `_les_bandes_de_map`).
static func ecrire_le_combat(cle: String, forcer: bool = false) -> Dictionary:
	# ⚠️⚠️ DES `Array[String]` ET NON DES `PackedStringArray` : un tableau compacté est une VALEUR, donc passé à une
	# fonction il est RECOPIÉ — le rapport reviendrait vide. Un `Array` typé est une référence, et c'est ce qu'il faut
	# pour que la planche écrive dans le rapport de son appelant.
	var ecrits: Array[String] = []
	var erreurs: Array[String] = []
	var sautees: Array[String] = []
	if not CLASSES.has(cle):
		erreurs.append("Classe inconnue : « %s » (voir CLASSES)" % cle)
		return _rapport(ecrits, erreurs, sautees)
	var donnees: Dictionary = CLASSES[cle]
	for planche in _les_planches_de_combat(donnees):
		_ecrire_une_planche_de_combat(cle, planche, forcer, ecrits, sautees, erreurs)
	return _rapport(ecrits, erreurs, sautees)


## LES PLANCHES DE COMBAT D'UNE CLASSE : la liste `armes` quand elle est déclarée, sinon la planche unique d'origine
## (la clé `combat`). C'est le seul endroit qui connaît les deux formes — tout le reste ne voit qu'une liste.
static func _les_planches_de_combat(donnees: Dictionary) -> Array:
	if donnees.has("armes"):
		return donnees["armes"]
	return [{
		"combat": donnees.get("combat", ""),
		"serie_combat": donnees.get("serie_combat", ""),
	}]


## UNE PLANCHE DE COMBAT : ses images, puis sa série. Le rapport s'écrit dans les tableaux de l'appelant (voir là-haut).
static func _ecrire_une_planche_de_combat(
	cle: String, planche: Dictionary, forcer: bool,
	ecrits: Array[String], sautees: Array[String], erreurs: Array[String]
) -> void:
	var source: String = DEPOT + "/Battle Animations/" + str(planche.get("combat", ""))
	# ⚠️⚠️ LE CRAN DE L'ARME, QUAND LA PLANCHE EN DÉCLARE UNE : il range les images, et il n'apparaît NULLE PART dans les
	# clips (ceux-ci gardent leurs noms). ⚠️⚠️ IL VIENT APRÈS `battle` (`Units/Knight/battle/epee/attack/…`) — LE RANGEMENT
	# DE L'AUTEUR, qui a réorganisé les dossiers le 22 déc. 2026 : « battle et map sont à la racine du dossier de l'unité
	# et les armes forment un sous-dossier chacune, sinon on se retrouvait avec un dossier arme qui contenait seul un
	# dossier battle qui contenait enfin les dossiers d'animation ». Vide — une classe à une seule planche —, on retombe
	# sur le rangement d'origine (`Units/Warrior/battle/attack/…`).
	var cran := ""
	var categorie := str(planche.get("categorie", "")).strip_edges()
	if not categorie.is_empty():
		cran = categorie + "/"
	var sections := _sections_du_txt(source)
	if sections.is_empty():
		erreurs.append("Aucun geste lisible : %s" % source)
		return
	# ⭐⭐⭐ LES LIGNES BRUTES AUSSI (22 déc. 2026) : `_sections_du_txt` ne garde que les images, justement pour bâtir les
	# clips — mais l'instant du coup, lui, se lit dans une COMMANDE (`C1A #Normal hit`), donc dans une ligne qu'il jette.
	var gestes_brutes := _lignes_du_txt(source)

	# Le plan : action -> les images DANS L'ORDRE du .txt, répétitions comprises.
	var plan: Dictionary = {}
	for mode in MODES:
		plan[MODES[mode]] = sections.get(mode, [])
	# La fenêtre commune, MESURÉE : l'union des dessins de toutes les images du plan, plus une marge.
	var chemins: Array[String] = []
	for action: String in plan:
		for entree: Array in plan[action]:
			var nom := str(entree[1])
			if not chemins.has(nom):
				chemins.append(nom)
	if chemins.is_empty():
		erreurs.append("Le .txt ne porte aucune image : %s" % source)
		return
	var fond := Color(0, 0, 0, 0)
	var fenetre := _fenetre_commune(source, chemins, fond)
	if fenetre.size.x <= 0:
		erreurs.append("Fenêtre introuvable (images illisibles) : %s" % source)
		return

	# ⭐⭐⭐⭐ LE DÉCOUPAGE PAR CLIPS, QUAND LA PLANCHE EN DEMANDE (24 déc. 2026, décision de l'auteur : « il n'y a pas
	# d'animation à distance avec la hache je pense »). Une planche FE porte TOUS ses gestes — la mêlée au contact
	# (modes 1, 3, 12) ET le lancer (modes 5, 6) — mais tout n'a pas à entrer dans la série : l'auteur veut une hache de
	# mêlée SANS lancer, la lance AVEC sa javeline, et la hachette à part. La clé `clips` dit lesquels garder ;
	# ⚠️ SANS ELLE, RIEN NE CHANGE : tous les gestes entrent, comme avant.
	# ⚠️⚠️ ELLE AGIT APRÈS LA FENÊTRE, ET C'EST ESSENTIEL (voir `chemins`, juste au-dessus) : la fenêtre commune est
	# mesurée sur TOUTES les images de la planche, celles qu'on écarte comprises. Sans cela, deux séries tirées de la même
	# planche — la mêlée d'un côté, le lancer de l'autre — auraient deux fenêtres différentes, et le combattant SAUTERAIT
	# de quelques pixels en passant de l'une à l'autre.
	var gardes: Array = planche.get("clips", [])
	if not gardes.is_empty():
		for action: String in plan.keys():
			if not gardes.has(action):
				plan.erase(action)
		if plan.is_empty():
			erreurs.append("Aucun des clips demandés n'existe dans cette planche : %s" % source)
			return

	# Les images, découpées et détourées, dans le dossier de leur action.
	var images: Array[String] = []
	for action: String in plan:
		var dossier := "%s/%s/battle/%s%s" % [DESTINATION, cle, cran, action]
		for entree: Array in plan[action]:
			var cible := "%s/%s" % [dossier, str(entree[1])]
			if not images.has(cible):
				images.append(cible)
			if FileAccess.file_exists(ProjectSettings.globalize_path(cible)) and not forcer:
				sautees.append(cible)
				continue
			var image := _detouree(source, str(entree[1]), fenetre, fond)
			if image == null:
				erreurs.append("Image illisible : %s/%s" % [source, entree[1]])
				continue
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dossier))
			image.save_png(ProjectSettings.globalize_path(cible))
			ecrits.append(cible)

	# Et la série, qui cite les images PAR LEUR CHEMIN (Godot les résout au chargement ; l'éditeur pose les uid
	# à la première sauvegarde depuis l'éditeur).
	#
	# ⚠️⚠️ LES IMAGES D'UN CLIP SONT CELLES DU `.txt`, DANS SON ORDRE ET AVEC SES RÉPÉTITIONS — pas les fichiers
	# du dossier. La différence n'est pas cosmétique : la critique rejoue dix fois la même image (la hache qui
	# tournoie) et l'esquive reprend la première à la fin, donc un clip bâti sur les fichiers du dossier perdrait
	# 21 de ses 75 images (mesuré) et le mouvement avec.
	var clips: Array = []
	for action: String in plan:
		var dossier := "%s/%s/battle/%s%s" % [DESTINATION, cle, cran, action]
		var liste: Array = []
		var durees: Array = []
		for entree: Array in plan[action]:
			liste.append("%s/%s" % [dossier, str(entree[1])])
			durees.append(float(entree[0]) / TICKS_PAR_SECONDE)
		clips.append({
			"nom": action,
			"images": liste,
			"durees": durees,
			"boucle": action in CLIPS_QUI_BOUCLENT,
		})
	# ⭐⭐⭐⭐⭐ ET LA MESURE QUI DIT OÙ CHAQUE COUP TOMBE, ÉCRITE DANS LA SÉRIE (22 déc. 2026) : c'est elle qui remplace la
	# table rangée par nom de clip du jeu, laquelle ne pouvait servir qu'UNE classe (deux classes ont chacune un `attack`,
	# et leurs coups n'y tombent pas au même endroit). ⚠️ Elle vient du `.txt`, qu'on lit de toute façon, et elle voyage
	# DANS la ressource : ajouter une classe ne demandera donc aucune retouche au jeu.
	#
	# ⚠️⚠️ ET ELLE N'EST PAS UNE SAISIE : une valeur écrite à la main ici serait une donnée d'équilibrage déguisée en
	# mécanique, et elle se périmerait au premier changement de planche. Ce qui s'écrit, c'est ce que le fichier DIT.
	var parties: Dictionary = {}
	for mode in MODES:
		var brut: Array = gestes_brutes.get(mode, [])
		if brut.is_empty():
			continue
		var part := _part_du_coup(brut)
		# ⚠️ Un geste SANS coup (le repos, l'esquive, un raté) ne s'écrit pas : son absence EST l'information, et la
		# relire comme un zéro ferait porter le coup à l'instant zéro du geste.
		# ⚠️ ET ON N'ÉCRIT QUE LES CLIPS GARDÉS : une mesure qui parle d'un clip absent de la série serait une donnée
		# orpheline. C'est la même liste `gardes` qui décide, jamais une seconde.
		if part > 0.0 and (gardes.is_empty() or gardes.has(MODES[mode])):
			parties[MODES[mode]] = part
	var chemin_serie := "%s/%s" % [SERIES, str(planche.get("serie_combat", ""))]
	if _ecrire_la_serie(chemin_serie, clips, erreurs, parties, float(planche.get("ligne_des_pieds", -1.0))):
		ecrits.append(chemin_serie)


## ⭐⭐⭐⭐ EXAMINER UNE CLASSE SANS RIEN ÉCRIRE, NI IMAGE NI SÉRIE (lecture seule, aucun fichier touché).
##
## À lancer AVANT d'écrire l'entrée d'une nouvelle classe : on voit d'un coup ce que chacune de ses planches SAIT FAIRE
## (la mêlée, le LANCER des modes 5 et 6, la critique, l'esquive…), la longueur de chaque geste, et — le plus utile —
## LA PART DU GESTE OÙ LE COUP PORTE, celle qui règle la fenêtre du duel (`PART_DE_IMPACT` côté jeu, et ses constantes
## `INSTANT_DU_COUP_*`). ⚠️ C'est une MESURE, pas une supposition : elle vient du commentaire du `.txt`, seul endroit
## où le dépôt dit où tombe le coup.
static func examiner(cle: String) -> void:
	if not CLASSES.has(cle):
		print("Classe inconnue : « %s » (voir CLASSES)" % cle)
		return
	var donnees: Dictionary = CLASSES[cle]
	for planche in _les_planches_de_combat(donnees):
		var source: String = DEPOT + "/Battle Animations/" + str(planche.get("combat", ""))
		var categorie := str(planche.get("categorie", "")).strip_edges()
		print("── %s%s" % [cle, "" if categorie.is_empty() else "/" + categorie])
		print("   %s" % source)
		var gestes := _lignes_du_txt(source)
		if gestes.is_empty():
			print("   !! aucun geste lisible (dossier ou .txt introuvable)")
			continue
		for mode in MODES:
			var nom: String = MODES[mode]
			if not gestes.has(mode):
				print("   %-24s — absent de ce .txt" % nom)
				continue
			var total := 0
			var images := 0
			for ligne in gestes[mode]:
				var ticks := _ticks_de_la_ligne(ligne)
				if ticks > 0:
					total += ticks
					images += 1
			var part := _part_du_coup(gestes[mode])
			print("   %-24s %3d images  %6.3f s%s" % [
				nom, images, float(total) / TICKS_PAR_SECONDE,
				"" if part < 0.0 else "   coup à %.3f" % part,
			])


## Les lignes de chaque geste, TELLES QUELLES (images ET commandes), dans l'ordre du fichier. C'est ce qu'il faut pour
## lire un commentaire — là où `_sections_du_txt` ne garde que les images, justement pour bâtir les clips.
static func _lignes_du_txt(source: String) -> Dictionary:
	var gestes: Dictionary = {}
	var chemin := _chemin_du_txt(source)
	if chemin.is_empty():
		return gestes
	var mode := -1
	for ligne in FileAccess.get_file_as_string(chemin).split("\n"):
		var l: String = ligne.strip_edges()
		if l.begins_with("/// - Mode"):
			mode = int(l.replace("/// - Mode", "").strip_edges())
			gestes[mode] = []
			continue
		if l.begins_with("/// - End"):
			mode = -1
			continue
		if mode > 0:
			gestes[mode].append(l)
	return gestes


## Les ticks portés par une ligne d'image (« 12 p-01.png »), ou 0 pour une ligne de commande.
static func _ticks_de_la_ligne(ligne: String) -> int:
	var morceaux: PackedStringArray = ligne.strip_edges().split("p-", false)
	if morceaux.size() < 2:
		return 0
	var ticks: String = morceaux[0].strip_edges()
	return int(ticks) if ticks.is_valid_int() else 0


## LA PART DU GESTE OÙ TOMBE LE COUP, mesurée sur les commentaires du `.txt` : la ligne qui l'ordonne s'appelle
## « Normal hit » ou « Critical hit » (⚠️ comparée au DÉBUT du commentaire : « Prepare HP depletion routine; needed to
## animate return to standing frame after hit » parle du coup sans l'être, et se ferait prendre par une recherche naïve).
## ⭐ À DÉFAUT, LE LANCEMENT DU SORT (voir `_commande_le_sort`).
## Rend -1.0 quand le `.txt` ne dit rien — un geste sans coup (la garde, l'esquive) n'en a pas.
static func _part_du_coup(lignes: Array) -> float:
	var avant := 0
	var total := 0
	var coup := -1
	var sort := -1
	for ligne in lignes:
		var l: String = str(ligne)
		# ⚠️ LA LIGNE SE MARQUE AVANT D'AJOUTER SES PROPRES TICKS : une ligne de commande ne dure rien, mais c'est
		# l'ordre du fichier qui dit à quel moment du geste on se trouve.
		if coup < 0 and _commande_le_coup(l):
			coup = avant
		if sort < 0 and _commande_le_sort(l):
			sort = avant
		var ticks := _ticks_de_la_ligne(l)
		total += ticks
		avant += ticks
	if total <= 0:
		return -1.0
	if coup >= 0:
		return float(coup) / float(total)
	if sort >= 0:
		return float(sort) / float(total)
	return -1.0


## ⭐⭐⭐⭐⭐ LA LIGNE QUI ORDONNE LE COUP — ELLE SE RECONNAÎT DE TROIS FAÇONS (22 déc. 2026).
##
## ⚠️⚠️ LE DÉPÔT FE COMMENTE EN ANGLAIS **OU EN JAPONAIS, SELON LE DOSSIER** — mesuré sur le chevalier : la planche
## `[General-Base] Vanilla +Weapons [U]/2. Lance` écrit `#Normal hit`, et son `3. Axe` voisin écrit
## `#ノーマルヒットのエフェクト` (effet de coup normal) et `#クリティカルヒット` (coup critique). Une règle qui ne lit
## que l'anglais fait donc TOMBER EN SILENCE toutes les planches japonaises : la part ne s'écrirait pas dans la série, et
## le jeu retomberait sur les constantes du Warrior — il frapperait à contretemps sans que rien ne le dise.
##
## D'où trois lectures, dans cet ordre — et c'est la DERNIÈRE qui est la plus sûre :
##   1. le commentaire anglais (« Normal hit » / « Critical hit ») ;
##   2. le commentaire japonais (« ノーマルヒット » = coup normal, « クリティカルヒット » = coup critique) ;
##   3. ⭐⭐⭐ LE CODE DE LA COMMANDE ELLE-MÊME — `C1A` (coup normal), `C0A` et `C08` (coup critique). C'est le LANGAGE DU
##      MOTEUR de Fire Emblem : il ne dépend d'aucune langue, ne change pas d'un auteur à l'autre, et c'est donc lui qui
##      rend la mesure vraie partout — commentaires absents compris.
##
## ⚠️⚠️ ET C'EST BIEN `C1A` QU'ON CHERCHE, PAS LE MOT « hit » : `C04` (« Prepare HP depletion routine; needed to animate
## return to standing frame after hit », en japonais « 攻撃が命中した時に、HPを減らす準備をする ») est la PRÉPARATION de
## la déplétion des PV, quelques images AVANT le coup, et elle n'entre dans aucun des trois cas ci-dessus.
static func _commande_le_coup(ligne: String) -> bool:
	var commentaire := _commentaire_de(ligne)
	if commentaire.begins_with("normal hit") or commentaire.begins_with("critical hit"):
		return true
	if commentaire.contains("ノーマルヒット") or commentaire.contains("クリティカルヒット"):
		return true
	var code := _code_de_la_ligne(ligne)
	return code == "C1A" or code == "C0A" or code == "C08"


## ⭐⭐⭐ LE LANCEMENT DU SORT : LA MESURE DE REPLI D'UN GESTE MAGIQUE (22 déc. 2026).
##
## ⚠️⚠️ LE MODE 5 DU WARRIOR NE PORTE AUCUN commentaire de coup : c'est une INCANTATION (`C05 #Call spell associated
## with equipped weapon` — la hache s'élève, puis les images refluent), et le `.txt` ne dit nulle part où le sort frappe :
## c'est le SORT qui porte le coup, dans sa propre planche.
##
## ⚠️⚠️ MAIS CE REPLI N'EST PAS UNE DEVINETTE, ET C'EST LE FICHIER LUI-MÊME QUI LE PROUVE : dans la critique du même
## Warrior (mode 6), le « Call spell » (C05) et la « Critical hit » (C08) tombent SUR LE MÊME TICK — 25 sur 33, soit
## 0,758, exactement la valeur que le commentaire mesure. Pour cette famille de gestes, l'instant où la planche appelle
## le sort EST donc celui où le coup part, et le mode 5 se lit ainsi : 9 ticks sur 17, soit 0,529.
## ⚠️ COMME LE COUP, il se reconnaît en anglais (« call spell »), en japonais (« 魔法の呼び出し ») et — surtout — À SON
## CODE `C05`, qui ne dépend d'aucune langue.
static func _commande_le_sort(ligne: String) -> bool:
	var commentaire := _commentaire_de(ligne)
	if commentaire.begins_with("call spell") or commentaire.contains("魔法の呼び出し"):
		return true
	return _code_de_la_ligne(ligne) == "C05"


## LE CODE D'UNE LIGNE DE COMMANDE : « C1A #Normal hit » -> « C1A ». Rend "" pour une ligne d'images (« 12 p- a.png »),
## qui commence par un nombre et porte donc le nom d'une image, pas une commande du moteur.
static func _code_de_la_ligne(ligne: String) -> String:
	var morceaux: PackedStringArray = ligne.strip_edges().replace("\t", " ").split(" ", false)
	if morceaux.is_empty():
		return ""
	return str(morceaux[0]).to_upper()


## Le commentaire d'une ligne du `.txt` (« C1A #Normal hit » -> « normal hit »), en minuscules, ou "".
static func _commentaire_de(ligne: String) -> String:
	if not ligne.contains("#"):
		return ""
	return ligne.substr(ligne.find("#") + 1).strip_edges().to_lower()


## LES .txt D'UN DOSSIER, DANS L'ORDRE OÙ IL FAUT LES ESSAYER (24 déc. 2026) : le `.txt` bavard d'abord — c'est LUI qui
## porte la mesure du coup (`#Normal hit`) —, les « without_comment » ensuite. ⚠️ AUCUN N'EST ÉCARTÉ D'OFFICE : c'est
## `_chemin_du_txt` qui tranche, sur ce qu'ils CONTIENNENT, jamais sur leur nom (voir là-bas).
static func _txt_du_dossier(source: String) -> Array[String]:
	var bavards: Array[String] = []
	var nus: Array[String] = []
	for f in DirAccess.get_files_at(source):
		var nom := str(f)
		if not nom.to_lower().ends_with(".txt"):
			continue
		if nom.to_lower().contains("without_comment"):
			nus.append("%s/%s" % [source, nom])
		else:
			bavards.append("%s/%s" % [source, nom])
	bavards.append_array(nus)
	return bavards


## LE `.txt` QU'ON LIT VRAIMENT : LE PREMIER CANDIDAT QUI PORTE DES GESTES, et non plus le premier venu.
##
## ⚠️⚠️ POURQUOI CE N'EST PAS UN DÉTAIL (24 déc. 2026, BLOCAGE RÉEL ET MESURÉ) : le dossier `[Peg T1 Base] [F] Vanilla
## +Weapons/1. Sword` du dépôt porte un `Sword.txt` DE SOIXANTE ET UN OCTETS — son en-tête et « #CE », rien de plus — et le
## script complet est dans `Sword_without_comment.txt`, précisément celui que l'ancienne règle écartait PAR SON NOM. La
## planche de l'épée du Pégase tombait donc sur « aucun geste lisible » et l'extraction s'arrêtait là, alors que RIEN
## n'était faux dans le chemin. ⚠️ L'ordre reste une PRÉFÉRENCE (le bavard d'abord, pour sa mesure du coup) ; c'est le
## CONTENU qui décide, et c'est ce qui rend une classe neuve sûre à extraire sans inspection préalable.
static func _chemin_du_txt(source: String) -> String:
	for chemin in _txt_du_dossier(source):
		if not _sections_du_fichier(chemin).is_empty():
			return chemin
	return ""


## UN FICHIER `.txt`, découpé en gestes : { mode: [[ticks, fichier], ...] }.
static func _sections_du_fichier(chemin: String) -> Dictionary:
	var sections: Dictionary = {}
	if not FileAccess.file_exists(chemin):
		return sections
	var mode := -1
	for ligne in FileAccess.get_file_as_string(chemin).split("\n"):
		var l: String = ligne.strip_edges()
		if l.begins_with("/// - Mode"):
			mode = int(l.replace("/// - Mode", "").strip_edges())
			sections[mode] = []
			continue
		if l.begins_with("/// - End"):
			mode = -1
			continue
		if mode <= 0:
			continue
		var morceaux: PackedStringArray = l.split("p-", false)
		if morceaux.size() < 2:
			continue
		var ticks: String = morceaux[0].strip_edges()
		if ticks.is_valid_int():
			sections[mode].append([int(ticks), morceaux[1].strip_edges()])
	return sections


## Le `.txt` du dossier, découpé en gestes. ⚠️⚠️ LE FICHIER LU EST CELUI QUE `_chemin_du_txt` A RECONNU — le premier
## candidat qui porte des gestes —, et c'est LE MÊME que celui dont `_lignes_du_txt` tire les commentaires : deux fichiers
## différents donneraient une mesure du coup qui parle d'un geste que les images ne jouent pas.
static func _sections_du_txt(source: String) -> Dictionary:
	var chemin := _chemin_du_txt(source)
	if chemin.is_empty():
		return {}
	return _sections_du_fichier(chemin)


## ⚠️⚠️ L'IMAGE RAMENÉE À UNE SEULE CELLULE QUAND LA SECONDE LA RECOPIE (voir `LARGEUR_D_UNE_CELLULE_DE_COMBAT` pour la
## mesure, le symptôme et la règle). ⚠️⚠️ ELLE S'APPLIQUE AUX **DEUX** CHEMINS — la mesure de la fenêtre commune ET
## l'écriture de chaque image —, et c'est indispensable : une fenêtre mesurée sur l'image large puis découpée dans l'image
## courte (ou l'inverse) décalerait le combattant d'un clip à l'autre.
static func _sans_la_cellule_recopiee(img: Image) -> Image:
	if img.get_width() < 2 * LARGEUR_D_UNE_CELLULE_DE_COMBAT:
		return img
	var hauteur := img.get_height()
	var premiere := img.get_region(Rect2i(0, 0, LARGEUR_D_UNE_CELLULE_DE_COMBAT, hauteur))
	var seconde := img.get_region(Rect2i(LARGEUR_D_UNE_CELLULE_DE_COMBAT, 0, LARGEUR_D_UNE_CELLULE_DE_COMBAT, hauteur))
	# ⚠️ ON COMPARE LES OCTETS, PAS LES OBJETS : deux `Image` ne sont jamais égales, deux `PackedByteArray` si.
	if premiere.get_data() != seconde.get_data():
		return img
	return premiere


## L'union des dessins de toutes ces images, plus une marge d'un pixel — la fenêtre qui vaut pour la CLASSE.
static func _fenetre_commune(source: String, noms: Array[String], fond: Color) -> Rect2i:
	var union := Rect2i()
	var premier := true
	for nom in noms:
		var img := Image.load_from_file("%s/%s" % [source, nom])
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
		img = _sans_la_cellule_recopiee(img)
		if fond.a == 0.0:
			fond = img.get_pixelv(Vector2i(0, 0))
		var boite := _boite_du_dessin(img, fond)
		if boite.size == Vector2i.ZERO:
			continue
		union = boite if premier else union.merge(boite)
		premier = false
	# ⚠️ LA MARGE NE DOIT PAS SORTIR DU CANEVAS : `get_region` avec un x ou un y négatif rogne en silence, et
	# la figure se décalerait d'un pixel d'un clip à l'autre.
	return union.grow(1).intersection(Rect2i(0, 0, 1024, 1024))


static func _boite_du_dessin(img: Image, fond: Color) -> Rect2i:
	var boite := Rect2i()
	for y in range(img.get_height()):
		# ⚠️ ON IGNORE LA PREMIÈRE COLONNE DE DROITE : c'est le trousseau de palette, et le compter étendrait
		# la fenêtre jusqu'au bord du canevas (mesuré : x 240..245, y 0 sur CHAQUE image).
		for x in range(maxi(0, img.get_width() - 12)):
			if img.get_pixel(x, y) != fond:
				boite = Rect2i(x, y, 1, 1) if boite.size == Vector2i.ZERO else boite.expand(Vector2i(x, y))
	return boite


## Une image détourée (fond uni) et découpée à la fenêtre commune.
static func _detouree(source: String, nom: String, fenetre: Rect2i, fond: Color) -> Image:
	var img := Image.load_from_file("%s/%s" % [source, nom])
	if img == null:
		return null
	img.convert(Image.FORMAT_RGBA8)
	# ⚠️ AVANT LA CLÉ DU FOND ET AVANT LA FENÊTRE, comme dans `_fenetre_commune` (voir `_sans_la_cellule_recopiee`).
	img = _sans_la_cellule_recopiee(img)
	var cle := img.get_pixelv(Vector2i(0, 0))
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y) == cle:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return img.get_region(fenetre)


## ==============================================================================
## LA MAP
## ==============================================================================

## Écrire les séries de MAP d'une classe (vue de dessus, celle que le plateau joue).
##
## ⭐⭐⭐⭐⭐ ELLE EN ÉCRIT AUTANT QUE DE BANDES DÉCLARÉES, ET CHAQUE ARME PEUT AVOIR LA SIENNE (22 déc. 2026, demande de
## l'auteur : « pour le dossier map idem, il faut que tu extrait des animations de marche avec épée et hache »). Le pion
## change donc de dessin avec l'arme qu'il tient, exactement comme la planche de combat — c'est
## `FicheEntite.animations_tactiques_par_categorie` qui les sépare en jeu, et la série sans catégorie reste le repli de
## tout le reste du bestiaire.
##
## ⚠️ `forcer` RÉÉCRIT TOUT, images comprises : sans lui, une image déjà présente est SAUTÉE (voir le rapport), et
## une correction de découpage ne prendrait donc jamais. C'est ce qui a fallu le 22 déc. 2026 pour refaire les trois
## repos orientés.
static func ecrire_la_map(cle: String, forcer: bool = false) -> Dictionary:
	var ecrits := PackedStringArray()
	var erreurs := PackedStringArray()
	var sautees := PackedStringArray()
	if not CLASSES.has(cle):
		erreurs.append("Classe inconnue : « %s » (voir CLASSES)" % cle)
		return _rapport(ecrits, erreurs, sautees)
	var bandes := _les_bandes_de_map(CLASSES[cle])
	if bandes.is_empty():
		erreurs.append("Aucune bande de marche déclarée (clé « walk ») : « %s »" % cle)
		return _rapport(ecrits, erreurs, sautees)
	for bande in bandes:
		var rapport := _ecrire_une_map(cle, bande, forcer)
		ecrits.append_array(rapport["ecrits"])
		erreurs.append_array(rapport["erreurs"])
		sautees.append_array(rapport["sautees"])
	return _rapport(ecrits, erreurs, sautees)


## LES BANDES DE MARCHE D'UNE CLASSE — le seul endroit qui connaît les deux formes : la bande au niveau de la CLASSE
## (`walk`), qui est celle du Warrior et de tout ce qui précède le 22 déc. 2026 (un seul pion pour toutes ses armes), et
## les bandes portées PAR CHAQUE ARME (`armes[].walk`), où le pion suit l'arme tenue. Les deux peuvent coexister.
static func _les_bandes_de_map(donnees: Dictionary) -> Array:
	var bandes: Array = []
	if donnees.has("walk"):
		bandes.append(donnees)
	for arme in donnees.get("armes", []):
		if (arme as Dictionary).has("walk"):
			bandes.append(arme)
	return bandes


## UNE BANDE DE MARCHE : ses images, puis sa série. `donnees` est l'entrée de `CLASSES` qui porte le `walk` — la classe
## entière, ou une arme. Le rapport sort d'ici EN VALEUR (voir l'en-tête de `ecrire_le_combat` sur les tableaux recopiés).
static func _ecrire_une_map(cle: String, donnees: Dictionary, forcer: bool = false) -> Dictionary:
	var ecrits := PackedStringArray()
	var erreurs := PackedStringArray()
	var sautees := PackedStringArray()
	# ⚠️⚠️ ON NE LIT PLUS LA BANDE DU REPOS (voir l'en-tête : elle ne contient pas les trois directions). La table
	# `CLASSES` garde quand même son chemin : c'est la trace du fichier de la source, au cas où on en aurait besoin.
	var bande_marche := _detouree_entiere("%s/Map Sprites/%s" % [DEPOT, donnees["walk"]], erreurs)
	if bande_marche == null:
		return _rapport(ecrits, erreurs, sautees)

	# Les figures, chacune avec son dossier, son nom d'image et son sens (voir l'en-tête pour l'ordre des directions).
	#
	# ⭐⭐⭐ LES TROIS REPOS ORIENTÉS (22 déc. 2026, demande de l'auteur : « nos sprites devraient avoir 3 idle orientés
	# sur la map afin de diriger leur regard dans le sens de leur dernière action »). ⚠️⚠️ ILS VIENNENT DE LA BANDE DE
	# MARCHE, comme les marches elles-mêmes : la bande du repos ne contient qu'UNE vue (un profil tourné à gauche),
	# répétée en trois cellules — l'auteur l'a vu à l'écran (« le idle_up regarde à gauche ») et c'est mesuré (les
	# trois cellules se ressemblent 64 à 133 fois plus que deux vraies directions).
	var figures: Array = []
	for i in range(4):
		figures.append({"action": "move_side", "nom": "walk_%d" % i, "img": bande_marche.get_region(Rect2i(0, i * 32, 32, 32)), "retourner": true})
	for i in range(4):
		figures.append({"action": "move_down", "nom": "walk_%d" % i, "img": bande_marche.get_region(Rect2i(0, (4 + i) * 32, 32, 32)), "retourner": false})
	for i in range(4):
		figures.append({"action": "move_up", "nom": "walk_%d" % i, "img": bande_marche.get_region(Rect2i(0, (8 + i) * 32, 32, 32)), "retourner": false})
	for i in range(3):
		figures.append({"action": "attack", "nom": "swing_%d" % i, "img": bande_marche.get_region(Rect2i(0, (12 + i) * 32, 32, 32)), "retourner": true})
	# Les trois repos : la même image de chaque direction de marche (voir `IMAGE_DE_REPOS`), la FACE d'abord (c'est
	# elle qui porte aussi le repos sans direction), puis le DOS, puis le PROFIL retourné (pour qu'il regarde à droite).
	figures.append({"action": "idle", "nom": "idle_down", "img": bande_marche.get_region(Rect2i(0, (4 + IMAGE_DE_REPOS) * 32, 32, 32)), "retourner": false})
	figures.append({"action": "idle", "nom": "idle_up", "img": bande_marche.get_region(Rect2i(0, (8 + IMAGE_DE_REPOS) * 32, 32, 32)), "retourner": false})
	figures.append({"action": "idle", "nom": "idle_right", "img": bande_marche.get_region(Rect2i(0, IMAGE_DE_REPOS * 32, 32, 32)), "retourner": true})

	# La fenêtre commune, mesurée AVANT tout retournement.
	var union := Rect2i()
	var premier := true
	for entree: Dictionary in figures:
		var boite := _boite_opaque(entree["img"] as Image)
		if boite.size == Vector2i.ZERO:
			continue
		union = boite if premier else union.merge(boite)
		premier = false
	var fenetre := union.grow(1).intersection(FENETRE_MAP_MAX)

	# Les images, retournées si la source regarde à gauche — et leur chemin retenu par (dossier, nom), parce que
	# plusieurs clips PARTAGENT le dossier `idle` (voir les clips plus bas).
	#
	# ⭐⭐⭐⭐⭐ LE CRAN DE L'ARME, QUAND LA BANDE EN DÉCLARE UNE (22 déc. 2026 : l'auteur a rangé les cartes sur le même
	# modèle que le combat — `battle` et `map` à la racine de la classe, l'arme en sous-dossier). ⚠️ Il vient de la BANDE
	# et non de la classe : une classe à une seule bande garde donc son rangement d'origine
	# (`Units/Warrior/map/idle/…`), et rien ne bouge pour ce qui existe.
	var cran := ""
	var categorie := str(donnees.get("categorie", "")).strip_edges()
	if not categorie.is_empty():
		cran = categorie + "/"
	var chemins: Dictionary = {}
	for entree: Dictionary in figures:
		var action: String = entree["action"]
		var cible := "%s/%s/map/%s%s/%s.png" % [DESTINATION, cle, cran, action, str(entree["nom"])]
		chemins["%s/%s" % [action, str(entree["nom"])]] = cible
		if FileAccess.file_exists(ProjectSettings.globalize_path(cible)) and not forcer:
			sautees.append(cible)
			continue
		var image: Image = (entree["img"] as Image).get_region(fenetre)
		if entree["retourner"]:
			var copie := Image.create_from_data(image.get_width(), image.get_height(), false, image.get_format(), image.get_data())
			copie.flip_x()
			image = copie
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cible.get_base_dir()))
		image.save_png(ProjectSettings.globalize_path(cible))
		ecrits.append(cible)

	# ⚠️⚠️ LES NOMS DES CLIPS NE SONT PAS CEUX DES DOSSIERS, et c'est la RÈGLE qui l'impose (voir l'en-tête) : les
	# marches se demandent `walk_down`/`walk_up`/`walk_right` (« walk » SUIVI du mot de direction), le geste du plateau
	# se demande `attack_map` (l'écran demande `attack`, et c'est cette variante qu'il doit trouver), et les repos
	# orientés `idle_down`/`idle_up`/`idle_right` — plus le `idle` sans direction, qui est la pose d'avant tout geste.
	var par_action: Dictionary = {}
	for entree: Dictionary in figures:
		var action: String = entree["action"]
		if not par_action.has(action):
			par_action[action] = []
		(par_action[action] as Array).append(chemins["%s/%s" % [action, str(entree["nom"])]])
	var clips: Array = [
		{"nom": "idle", "images": [chemins["idle/idle_down"]],
			"durees": _durees_identiques(1, DUREE_DU_REPOS), "boucle": true},
		{"nom": "idle_down", "images": [chemins["idle/idle_down"]],
			"durees": _durees_identiques(1, DUREE_DU_REPOS), "boucle": true},
		{"nom": "idle_up", "images": [chemins["idle/idle_up"]],
			"durees": _durees_identiques(1, DUREE_DU_REPOS), "boucle": true},
		{"nom": "idle_right", "images": [chemins["idle/idle_right"]],
			"durees": _durees_identiques(1, DUREE_DU_REPOS), "boucle": true},
		{"nom": "walk_down", "images": par_action["move_down"],
			"durees": _durees_identiques(4, DUREE_DU_PAS), "boucle": true},
		{"nom": "walk_up", "images": par_action["move_up"],
			"durees": _durees_identiques(4, DUREE_DU_PAS), "boucle": true},
		{"nom": "walk_right", "images": par_action["move_side"],
			"durees": _durees_identiques(4, DUREE_DU_PAS), "boucle": true},
		{"nom": "attack_map", "images": par_action["attack"],
			"durees": _durees_identiques(3, DUREE_DU_GESTE), "boucle": false},
	]
	var chemin_serie := "%s/%s" % [SERIES, str(donnees["serie_map"])]
	if _ecrire_la_serie(chemin_serie, clips, erreurs):
		ecrits.append(chemin_serie)
	return _rapport(ecrits, erreurs, sautees)


static func _detouree_entiere(chemin: String, erreurs: PackedStringArray) -> Image:
	var img := Image.load_from_file(chemin)
	if img == null:
		erreurs.append("Bande illisible : %s" % chemin)
		return null
	img.convert(Image.FORMAT_RGBA8)
	var fond := img.get_pixelv(Vector2i(0, 0))
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y) == fond:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return img


static func _boite_opaque(img: Image) -> Rect2i:
	var boite := Rect2i()
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.0:
				boite = Rect2i(x, y, 1, 1) if boite.size == Vector2i.ZERO else boite.expand(Vector2i(x, y))
	return boite


static func _durees_identiques(combien: int, duree: float) -> Array:
	var durees: Array = []
	for i in range(combien):
		durees.append(duree)
	return durees


## ==============================================================================
## LA SÉRIE (le `.tres`), ÉCRITE À LA MAIN
## ==============================================================================
## ⚠️⚠️ ON L'ÉCRIT EN TEXTE, ET PAS PAR `ResourceSaver` : les textures sont alors citées PAR LEUR CHEMIN, ce
## qui ne demande PAS qu'elles soient déjà importées — et un `SpriteFrames` construit en mémoire, lui, perd en
## silence toutes les images que l'écrivain n'a pas pu charger (mesuré : une série de 26 images sur 124,
## écrite pendant que les nouveaux dossiers attendaient leur import).
##
## ⚠️ L'UID DE L'ANCIEN FICHIER EST GARDÉ quand il existe : les fiches, les scènes d'unité et les rencontres
## le référencent par ce couple (uid + chemin), et le garder leur évite toute retouche.
##
## ⭐⭐⭐⭐⭐ `parties` EST LA MESURE DES COUPS, ET ELLE S'ÉCRIT DANS LA RESSOURCE (22 déc. 2026, voir `_part_du_coup`) :
## un dictionnaire { nom de clip -> part du geste }, écrit en métadonnée sous la clé que le jeu lit
## (`AnimationsDeCreature.CLE_DE_LA_PART`). ⚠️⚠️ C'est le SEUL endroit où cette mesure peut vivre sans toucher aux fiches
## de l'auteur : un `SpriteFrames` porte ses métadonnées dans son `.tres` (vérifié : écrites, puis relues). Vide, la
## ligne ne s'écrit pas du tout — une série qui n'a rien à dire (la carte, où rien ne frappe) ne dit rien.
static func _ecrire_la_serie(
	chemin: String, clips: Array, erreurs: PackedStringArray, parties: Dictionary = {},
	ligne_des_pieds: float = -1.0
) -> bool:
	var absolu := ProjectSettings.globalize_path(chemin)
	var uid := ""
	# ⭐⭐⭐⭐⭐ ET LA LIGNE DES PIEDS SE PRÉSERVE COMME L'UID (24 déc. 2026). ⚠️⚠️ ELLE EST MESURÉE À L'ŒIL PAR L'AUTEUR
	# (voir `GameConstants.LIGNE_DES_PIEDS` et la mémoire du cadrage) : une extraction qui la perd fait retomber la règle
	# sur la « dernière ligne colorée », qui passe À CÔTÉ des bottes de fer d'un chevalier et de la hache qui pend devant
	# les pieds du Warrior — c'est-à-dire un décalage vertical visible, et c'est arrivé le 24 déc. 2026 (les quatre séries
	# de la lance et de la hache, réécrites dans la journée, avaient toutes perdu la leur).
	# ⚠️ `-1` VEUT DIRE « RIEN DE DÉCLARÉ » (une valeur de 0 est une valeur : « les semelles touchent le bas du dessin »).
	# On la reprend donc du fichier, et c'est ce qui rend une réécriture INOFFENSIVE pour un réglage fait à la main.
	var ligne_gardee := -1.0
	if FileAccess.file_exists(absolu):
		var ancien := FileAccess.get_file_as_string(absolu)
		var en_tete := ancien.split("\n")[0]
		var debut := en_tete.find("uid=\"")
		if debut >= 0:
			uid = en_tete.substr(debut + 5, en_tete.find("\"", debut + 5) - debut - 5)
		var marque := ancien.find("metadata/%s" % GameConstants.LIGNE_DES_PIEDS)
		if marque >= 0:
			var apres := ancien.substr(marque)
			var egal := apres.find("=")
			if egal >= 0:
				ligne_gardee = float(apres.substr(egal + 1).split("\n")[0].strip_edges())
	if ligne_des_pieds < 0.0:
		ligne_des_pieds = ligne_gardee
	var images: Array[String] = []
	for clip: Dictionary in clips:
		for c in clip["images"]:
			if not images.has(str(c)):
				images.append(str(c))
	if images.is_empty():
		erreurs.append("Aucune image à citer pour %s" % chemin)
		return false
	var identifiants: Dictionary = {}
	var entete := "[gd_resource type=\"SpriteFrames\" load_steps=%d format=3" % (images.size() + 1)
	if not uid.is_empty():
		entete += " uid=\"%s\"" % uid
	var texte := entete + "]\n\n"
	for i in range(images.size()):
		identifiants[images[i]] = "t%d" % i
		texte += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"t%d\"]\n" % [images[i], i]
	texte += "\n[resource]\nanimations = ["
	var premier := true
	for clip: Dictionary in clips:
		var liste: Array = clip["images"]
		var durees: Array = clip["durees"]
		if liste.is_empty():
			continue
		if not premier:
			texte += ", "
		premier = false
		texte += "{\n\"frames\": ["
		for i in range(liste.size()):
			if i > 0:
				texte += ", "
			var duree: float = float(durees[i % durees.size()])
			texte += "{\n\"duration\": %s,\n\"texture\": ExtResource(\"%s\")\n}" % [str(duree), identifiants[str(liste[i])]]
		texte += "],\n\"loop\": %d,\n\"name\": &\"%s\",\n\"speed\": 1.0\n}" % [
			1 if bool(clip["boucle"]) else 0, str(clip["nom"]),
		]
	texte += "]\n"
	# ⭐⭐⭐⭐⭐ LA MESURE DES COUPS, EN MÉTADONNÉE DE LA RESSOURCE (22 déc. 2026, voir `_part_du_coup` et `_ecrire_la_serie`).
	if not parties.is_empty():
		texte += "metadata/%s = {" % AnimationsDeCreature.CLE_DE_LA_PART
		var premier_part := true
		for clip in parties:
			if not premier_part:
				texte += ","
			premier_part = false
			texte += "\n\"%s\": %s" % [str(clip), str(parties[clip])]
		texte += "\n}\n"
	# ⭐⭐⭐⭐⭐ LA LIGNE DES PIEDS, EN MÉTADONNÉE DE LA SÉRIE (voir `GameConstants.LIGNE_DES_PIEDS`) : c'est ici qu'elle
	# s'écrit, et elle est LUE par `AnimationsDeCreature._ligne_donnee`. ⚠️ Elle ne s'écrit que si elle a une valeur — ni
	# déclarée par la planche, ni reprise de l'ancien fichier —, une ligne à zéro dirait « les semelles touchent le bas ».
	if ligne_des_pieds >= 0.0:
		texte += "metadata/%s = %s\n" % [GameConstants.LIGNE_DES_PIEDS, str(ligne_des_pieds)]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(chemin).get_base_dir())
	var f := FileAccess.open(absolu, FileAccess.WRITE)
	if f == null:
		erreurs.append("Écriture impossible : %s" % chemin)
		return false
	f.store_string(texte)
	f.close()
	return true


## Le rapport, comme les autres outils du projet : `sautees` dit ce qui existait DÉJÀ et n'a pas été touché.
static func _rapport(ecrits: PackedStringArray, erreurs: PackedStringArray,
		sautees: PackedStringArray = PackedStringArray()) -> Dictionary:
	return {
		"ecrits": ecrits,
		"erreurs": erreurs,
		"sautees": sautees,
	}
