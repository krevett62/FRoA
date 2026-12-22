## ==============================================================================
## EXTRAIRE LES ANIMATIONS D'UNE CLASSE DEPUIS LE DÉPÔT FE-Repo
## ==============================================================================
##
## POURQUOI CET OUTIL. Les planches du dépôt Fire Emblem (FE-Repo) ne sont pas des images prêtes à poser :
## une animation de COMBAT est une suite d'images accompagnée d'un `.txt` qui décrit ses gestes, et une
## animation de MAP est une BANDE de 15 rangées qui ne dit rien d'elle-même. Les trois pièges du combat et
## les deux de la map sont mesurés ici, une fois pour toutes (voir plus bas) : cet outil les traverse et
## écrit ce que le jeu attend — les images dans `Assets/Sprites/Units/<Classe>/{battle,map}/<action>/`,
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
##   • 12  → `attack_missed`    — le coup qui rate (le .txt l'appelle « Attack Missed ») ;
##   • 3   → `attack_critical`  — la critique (la hache lancée, qui tournoie et revient) ;
##   • 7   → `dodge`            — l'esquive (le mode 8 est identique, mot pour mot) ;
##   • 10  → `idle`             — le repos (les modes 9 et 11 sont la MÊME image).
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
	12: "attack_missed",
	3: "attack_critical",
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
## ⚠️ UNE CLASSE PEUT AVOIR PLUSIEURS STYLES dans le dépôt (le seul dossier des haches propose 22 entrées
## « warrior »). Celui-ci est la planche VANILLA d'Intelligent Systems, qui est aussi celle du combattant du
## catalogue (`Resources/Monsters/SRPG_FE/Warrior.tres`, créditée « Original Warrior by IS ») : le dessus et le
## profil se ressemblent donc, et c'est ce que l'auteur veut par défaut.
const CLASSES: Dictionary = {
	"Warrior": {
		"combat": "Infantry - (Axe) Fighters and Warriors/[Warrior-Base] Vanilla +Magic [M]/3. Axe",
		"stand": "Infantry - (Axe) Fighters and Warriors/Warrior (M) Axe {IS}-stand.png",
		"walk": "Infantry - (Axe) Fighters and Warriors/Warrior (M) Axe {IS}-walk.png",
		"serie_combat": "Warrior/Warrior.tres",
		"serie_map": "Warrior/Warrior_tactique.tres",
	},
}


## ==============================================================================
## LE COMBAT
## ==============================================================================

## Écrire la série de COMBAT d'une classe (vue de profil, celle que la fenêtre d'un coup joue).
## ⚠️ `forcer` RÉÉCRIT TOUT, images comprises : sans lui, une image déjà présente est SAUTÉE (voir le rapport).
static func ecrire_le_combat(cle: String, forcer: bool = false) -> Dictionary:
	var ecrits := PackedStringArray()
	var erreurs := PackedStringArray()
	var sautees := PackedStringArray()
	if not CLASSES.has(cle):
		erreurs.append("Classe inconnue : « %s » (voir CLASSES)" % cle)
		return _rapport(ecrits, erreurs, sautees)
	var donnees: Dictionary = CLASSES[cle]
	var source: String = DEPOT + "/Battle Animations/" + str(donnees["combat"])
	var sections := _sections_du_txt(source)
	if sections.is_empty():
		erreurs.append("Aucun geste lisible : %s" % source)
		return _rapport(ecrits, erreurs, sautees)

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
		return _rapport(ecrits, erreurs, sautees)
	var fond := Color(0, 0, 0, 0)
	var fenetre := _fenetre_commune(source, chemins, fond)
	if fenetre.size.x <= 0:
		erreurs.append("Fenêtre introuvable (images illisibles) : %s" % source)
		return _rapport(ecrits, erreurs, sautees)

	# Les images, découpées et détourées, dans le dossier de leur action.
	var images: Array[String] = []
	for action: String in plan:
		var dossier := "%s/%s/battle/%s" % [DESTINATION, cle, action]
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
		var dossier := "%s/%s/battle/%s" % [DESTINATION, cle, action]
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
	var chemin_serie := "%s/%s" % [SERIES, str(donnees["serie_combat"])]
	if _ecrire_la_serie(chemin_serie, clips, erreurs):
		ecrits.append(chemin_serie)
	return _rapport(ecrits, erreurs, sautees)


## Le `.txt` du dossier, découpé en gestes : { mode: [[ticks, fichier], ...] }.
static func _sections_du_txt(source: String) -> Dictionary:
	var sections: Dictionary = {}
	var chemin := "%s/Axe.txt" % source
	# ⚠️ LE FICHIER NE S'APPELLE PAS TOUJOURS « Axe.txt » (chaque dossier porte le nom de son arme) : on prend
	# donc le premier .txt venu plutôt qu'un nom recopié.
	var liste := DirAccess.get_files_at(source)
	for f in liste:
		if f.to_lower().ends_with(".txt") and not f.to_lower().contains("without_comment"):
			chemin = "%s/%s" % [source, f]
			break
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


## L'union des dessins de toutes ces images, plus une marge d'un pixel — la fenêtre qui vaut pour la CLASSE.
static func _fenetre_commune(source: String, noms: Array[String], fond: Color) -> Rect2i:
	var union := Rect2i()
	var premier := true
	for nom in noms:
		var img := Image.load_from_file("%s/%s" % [source, nom])
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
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
	var cle := img.get_pixelv(Vector2i(0, 0))
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y) == cle:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return img.get_region(fenetre)


## ==============================================================================
## LA MAP
## ==============================================================================

## Écrire la série de la MAP d'une classe (vue de dessus, celle que le plateau joue).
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
	var donnees: Dictionary = CLASSES[cle]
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
	var chemins: Dictionary = {}
	for entree: Dictionary in figures:
		var action: String = entree["action"]
		var cible := "%s/%s/map/%s/%s.png" % [DESTINATION, cle, action, str(entree["nom"])]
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
static func _ecrire_la_serie(chemin: String, clips: Array, erreurs: PackedStringArray) -> bool:
	var absolu := ProjectSettings.globalize_path(chemin)
	var uid := ""
	if FileAccess.file_exists(absolu):
		var en_tete := FileAccess.get_file_as_string(absolu).split("\n")[0]
		var debut := en_tete.find("uid=\"")
		if debut >= 0:
			uid = en_tete.substr(debut + 5, en_tete.find("\"", debut + 5) - debut - 5)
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
