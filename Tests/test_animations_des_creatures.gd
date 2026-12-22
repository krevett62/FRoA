extends Node

## ⭐⭐⭐ LES CRÉATURES QUI S'ANIMENT (17 déc. 2026) — le branchement du champ `animations`.
##
## L'auteur a créé le champ le 16 déc. (« on a aucun moyen d'assigner potentiellement une série d'animations au
## sprite2D »), puis le 17 : « je pensais que ça avait été branché quand les animations (le champ) avait été
## créé… ». Il ne l'était pas : rien ne lisait la série. Ce fichier éprouve les DEUX faces du branchement —
## la RÈGLE (quel clip pour quel état, `AnimationsDeCreature`) et les DEUX ÉCRANS qui la consomment.
##
## ⚠️ AUCUNE DONNÉE DE L'AUTEUR N'EST RECOPIÉE : les séries de l'essai sont FABRIQUÉES ici (quelques clips, des
## images unies), et les attendues se DÉDUISENT — la taille d'une case vient de `GameConstants`, jamais d'un « 64 »
## écrit à la main. Une créature de ces tests n'a ni fiche du catalogue ni portrait : elle est montée en code.

const COMBAT_TACTICAL: String = "res://Scenes/Battle/Tactical/combat_tactical.tscn"
const COMBAT_CLASSIQUE: String = "res://Scenes/Battle/combat.tscn"

## La graine du déploiement de l'essai : le plateau mélange ses cases au hasard (voir le harnais
## `Tests/vue_combat_tactical.gd`), et sans elle deux montages ne posent pas la troupe aux mêmes endroits.
const GRAINE_DU_DEPLOIEMENT: int = 20261217

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## UNE SÉRIE DE L'ESSAI : les clips demandés, une image unie de `cote` pixels chacun.
## ⚠️⚠️ UN `SpriteFrames` NEUF PORTE DÉJÀ UNE ANIMATION « default » VIDE (voir Tests/test_vitesse_des_effets.gd) :
## on la retire, sinon « la première animation de la série » serait la sienne et le test mentirait.
## ⭐⭐⭐ LA DIRECTION DE LA MARCHE (21 déc. 2026, légende MAP de l'auteur : « ligne 2 = déplacement vers la droite
## (en mode flip H : vers la gauche), ligne 3 = vers le haut, ligne 4 = vers le bas »).
##
## ⚠️⚠️ UNE DIRECTION N'EST PAS UNE VARIANTE, ET C'EST TOUT L'OBJET DE CET ESSAI : la règle tire les variantes AU
## HASARD, ce qui est excellent pour des coups différents — mais ferait monter une créature en jouant sa marche du
## bas une fois sur deux. La direction se DEMANDE, et elle passe avant le nom de base.
func test_la_marche_connait_sa_direction() -> void:
	_debut("la marche connaît sa direction, et la gauche est la droite retournée")
	var quatre := _une_serie([&"idle", &"walk_droite", &"walk_haut", &"walk_bas"])
	var dir := AnimationsDeCreature.Direction

	_egal(
		AnimationsDeCreature.nom_de(quatre, &"walk", null, dir.DROITE), &"walk_droite",
		"vers la droite : la marche de droite"
	)
	_egal(
		AnimationsDeCreature.nom_de(quatre, &"walk", null, dir.HAUT), &"walk_haut",
		"vers le haut : la sienne, et pas celle du bas"
	)
	_egal(
		AnimationsDeCreature.nom_de(quatre, &"walk", null, dir.BAS), &"walk_bas",
		"vers le bas : la sienne"
	)
	# ⭐⭐ LA GAUCHE EST LA DROITE RETOURNÉE : aucune planche FE ne la dessine, c'est donc le même clip, et c'est le
	# MIROIR qui fait la différence (voir `orienter`).
	_egal(
		AnimationsDeCreature.nom_de(quatre, &"walk", null, dir.GAUCHE), &"walk_droite",
		"vers la gauche : le dessin de droite, retourné par le miroir"
	)
	_verifier(not quatre.has_animation(&"walk"), "l'essai n'a même pas de marche sans direction")

	# ⚠️⚠️ SANS DIRECTION, RIEN NE CHANGE : une série à une seule marche (le cas du 17 déc.) répond comme avant, et
	# une série sans marche directionnelle se rabat sur la sienne plutôt que de ne rien jouer.
	var simple := _une_serie([&"idle", &"walk"])
	_egal(AnimationsDeCreature.nom_de(simple, &"walk"), &"walk", "sans direction, la marche de base répond")
	_egal(
		AnimationsDeCreature.nom_de(simple, &"walk", null, dir.HAUT), &"walk",
		"…et une série sans marche directionnelle retombe sur elle"
	)

	# ⭐⭐ LE MIROIR : la gauche retourne le dessin, les trois autres le remettent d'aplomb.
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = quatre
	AnimationsDeCreature.orienter(sprite, dir.GAUCHE)
	_egal(sprite.flip_h, true, "aller à gauche retourne le dessin")
	AnimationsDeCreature.orienter(sprite, dir.HAUT)
	_egal(sprite.flip_h, false, "…monter le remet d'aplomb")
	AnimationsDeCreature.orienter(sprite, dir.DROITE)
	_egal(sprite.flip_h, false, "…et aller à droite aussi")
	AnimationsDeCreature.orienter(sprite, dir.AUCUNE)
	_egal(sprite.flip_h, false, "…et une direction absente ne touche à rien")
	sprite.free()

	# ⭐⭐⭐ LA TRADUCTION D'UN PAS : +x = droite, +y = bas — la convention de toutes les grilles du projet.
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(4, 3)), dir.DROITE, "+1 en x, c'est la droite"
	)
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(2, 3)), dir.GAUCHE, "−1 en x, c'est la gauche"
	)
	_egal(AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(3, 2)), dir.HAUT, "−1 en y, c'est le haut")
	_egal(AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(3, 4)), dir.BAS, "+1 en y, c'est le bas")
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(3, 3)), dir.AUCUNE,
		"un pas sur place ne dit aucune direction"
	)
	# ⭐⭐⭐ ET UNE DIAGONALE DIT SON AXE LE PLUS FRANC (22 déc. 2026) : c'était LA CAUSE du défaut que l'auteur a vu
	# (« sur la map les sprites regardent toujours vers le bas, quel que soit leur mouvement »). Le chemin le plus court
	# d'une grille commence très souvent par une diagonale, et l'ancienne règle rendait `AUCUNE` : la marche tirait alors
	# une direction AU HASARD, et le carnet du plateau ne recevait rien — la créature retombait donc au repos de base,
	# face à l'écran, quel que soit son trajet.
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(4, 4)), dir.DROITE,
		"⭐ Un pas en diagonale dit sa direction, l'horizontal d'abord"
	)
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(2, 2)), dir.GAUCHE,
		"…et de l'autre côté, la gauche"
	)
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(2, 4)), dir.GAUCHE,
		"…une diagonale gauche-bas reste un pas de côté"
	)
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(3, 5)), dir.BAS,
		"⚠️ …mais un pas plus grand en y qu'en x descend"
	)
	_egal(
		AnimationsDeCreature.direction_du_pas(Vector2i(3, 3), Vector2i(5, 4)), dir.DROITE,
		"⚠️ …et plus grand en x qu'en y va à droite"
	)
	_fin("la marche connaît sa direction, et la gauche est la droite retournée")


## ⭐⭐⭐ LE REPOS AUSSI SE TOURNE (22 déc. 2026, demande de l'auteur : « nos sprites devraient avoir 3 idle orientés
## sur la map afin de diriger leur regard dans le sens de leur dernière action (sinon tout le monde regarde dans la même
## direction, ennemis inclus) »).
##
## ⚠️⚠️ LA DIRECTION PASSE AVANT LE NOM DE BASE, exactement comme pour la marche : `idle_haut` gagne sur `idle`, et une
## série qui n'a que le repos sans direction répond quand même — un jeu sans planches directionnelles ne perd rien.
## ⚠️⚠️ ET UN REPOS ORIENTÉ EST UN VRAI REPOS : il ne s'IMMOBILISE pas sur sa première image, contrairement au repli
## sur un clip EMPRUNTÉ (une marche qui sert de pose d'attente, voir `jouer_sur`). Sans quoi une pose d'attente dessinée
## sur plusieurs images serait clouée sur la première — et c'est le seul endroit où ces deux cas se distinguent.
func test_le_repos_connait_sa_direction() -> void:
	var nom := "Le repos se tourne aussi, et un repos orienté reste vivant"
	_debut(nom)
	var dir := AnimationsDeCreature.Direction
	var quatre := _une_serie([&"idle", &"idle_droite", &"idle_haut", &"idle_bas"])

	_egal(
		AnimationsDeCreature.nom_de(quatre, &"idle", null, dir.HAUT), &"idle_haut",
		"Un repos tourné vers le haut joue le sien"
	)
	_egal(
		AnimationsDeCreature.nom_de(quatre, &"idle", null, dir.GAUCHE), &"idle_droite",
		"…et vers la gauche, le dessin de droite : c'est le miroir qui fait la différence"
	)
	_egal(
		AnimationsDeCreature.nom_de(quatre, &"idle", null, dir.BAS), &"idle_bas",
		"…et vers le bas, le sien"
	)
	# ⚠️ SANS DIRECTION, LE REPOS DE BASE : c'est la pose d'avant tout geste, celle d'une créature qui n'a rien fait —
	# et c'est ce nom-là qui empêche la règle de TIRER UNE VARIANTE AU HASARD pour un repos.
	_egal(
		AnimationsDeCreature.nom_de(quatre, &"idle"), &"idle",
		"Sans direction, c'est le repos de base qui répond"
	)
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"idle"]), &"idle", null, dir.HAUT), &"idle",
		"⚠️ Une série sans repos directionnel se rabat sur son repos, sans rien perdre"
	)

	# ⭐⭐ LE REPOS ORIENTÉ SE JOUE SANS S'IMMOBILISER : c'est ce qui le distingue d'un clip emprunté.
	var vivant := AnimatedSprite2D.new()
	vivant.sprite_frames = _une_serie([&"idle_haut", &"attack"])
	_verifier(AnimationsDeCreature.jouer_sur(vivant, &"idle", null, dir.HAUT), "Le repos orienté se pose")
	_egal(vivant.animation, &"idle_haut", "…c'est bien lui qui joue")
	_egal(vivant.is_playing(), true, "…et il ANIME : un vrai repos ne se fige pas")
	# ⚠️ ET LE MIROIR SUIT LE CLIP, comme pour la marche : demander la gauche à une planche qui ne dessine que la droite,
	# c'est demander le même dessin retourné.
	AnimationsDeCreature.jouer_sur(vivant, &"idle", null, dir.GAUCHE)
	_egal(vivant.flip_h, true, "…et regarder à gauche retourne son dessin")
	vivant.free()

	# ⚠️ LE REPLI, LUI, RESTE IMMOBILISÉ : c'est le contrôle qui prouve que la reconnaissance par préfixe n'a pas
	# relâché ce qui existait. Un clip emprunté faute de repos (`walk` ici, qui n'est pas un mot de repos) se fige.
	var emprunte := AnimatedSprite2D.new()
	emprunte.sprite_frames = _une_serie([&"walk", &"attack"])
	AnimationsDeCreature.jouer_sur(emprunte, &"idle")
	_egal(emprunte.is_playing(), false, "⚠️ Un clip EMPRUNTÉ comme pose d'attente reste, lui, immobilisé")
	_egal(emprunte.frame, 0, "…sur sa première image")
	emprunte.free()

	_fin(nom)


func _une_serie(clips: Array[StringName], cote: int = 32) -> SpriteFrames:
	var serie := SpriteFrames.new()
	serie.remove_animation(&"default")
	for clip in clips:
		serie.add_animation(clip)
		serie.add_frame(clip, _une_image(cote))
	return serie


func _une_image(cote: int) -> ImageTexture:
	var image := Image.create_empty(cote, cote, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.8, 0.3, 0.3, 1.0))
	return ImageTexture.create_from_image(image)


func _une_creature(nom: String, pv: int = 40) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## ==============================================================================
## 1. QUEL CLIP POUR QUEL ÉTAT — LES TROIS MARCHES DE LA RÈGLE
## ==============================================================================

func test_le_choix_du_clip_d_un_etat() -> void:
	var nom := "Le clip d'un état : le nom de base, puis une variante au hasard, puis la première de la série"
	_debut(nom)

	# 1. LE NOM DE BASE PASSE AVANT TOUTE VARIANTE : c'est ce qui laisse un auteur écrire « le clip de l'attaque ».
	var exacte := _une_serie([&"idle", &"attack", &"attack2", &"attack_griffes"])
	_egal(
		AnimationsDeCreature.nom_de(exacte, &"attack"),
		&"attack",
		"Un clip nommé exactement comme l'état passe avant ses variantes"
	)
	_egal(
		AnimationsDeCreature.nom_de(exacte, &"idle"),
		&"idle",
		"…et le repos se trouve de la même façon"
	)

	# ⭐ LES SYNONYMES FRANÇAIS DE L'AUTEUR : « attaque », « blesse », « marche » — sans quoi une série écrite en
	# français ne s'animerait jamais.
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"attaque"]), &"attack"),
		&"attaque",
		"« attaque » est le synonyme français de « attack »"
	)
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"blesse"]), &"hurt"),
		&"blesse",
		"« blesse » est un synonyme de « hurt »"
	)
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"marche_lente"]), &"walk"),
		&"marche_lente",
		"Une variante française (« marche_lente ») est trouvée par son préfixe"
	)

	# ⭐⭐ LE NOM DE BASE GAGNE SUR SES SYNONYMES, quel que soit l'ordre dans la série : `hurt` avant `blesse`.
	var deux_synonymes := _une_serie([&"blesse", &"hurt"])
	_egal(
		AnimationsDeCreature.nom_de(deux_synonymes, &"hurt"),
		&"hurt",
		"Le nom de base de la famille passe avant ses synonymes"
	)

	# 2. AUCUN NOM EXACT : une VARIANTE de la famille, tirée au hasard à chaque coup. ⚠️ On ne vérifie pas « laquelle »
	# — ce serait éprouver le hasard — mais que TOUTES sortent, et que rien d'autre ne sort.
	var variantes := _une_serie([&"attack2", &"attack_griffes"])
	var tirees: Dictionary = {}
	for _i in range(60):
		tirees[AnimationsDeCreature.nom_de(variantes, &"attack")] = true
	_egal(tirees.size(), 2, "Les deux variantes d'attaque sortent, aucune n'est ignorée")
	_verifier(tirees.has(&"attack2"), "…la première variante en fait partie")
	_verifier(tirees.has(&"attack_griffes"), "…et la seconde aussi")

	# 3. RIEN DE LA FAMILLE : la PREMIÈRE animation de la série — une créature à un seul clip s'anime quand même.
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"saut"]), &"attack"),
		&"saut",
		"À défaut de tout, la première animation de la série se joue"
	)

	# ⭐⭐ MAIS LE REPOS DE LA SÉRIE PASSE AVANT ELLE (17 déc. 2026) : « la première de la série » ne veut PAS dire la
	# première du fichier — cette API rend les noms TRIÉS, donc c'était le classement alphabétique qui choisissait la
	# pose. Mesuré sur la planche d'Alys (dos, face, idle, walk) : c'est « dos » qui jouait un `die`, c'est-à-dire la
	# marche arrière. Le repos est la pose la moins fausse quand la famille demandée n'existe pas.
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"dos", &"idle", &"walk"]), &"die"),
		&"idle",
		"⭐⭐ Sans la famille demandée, c'est le REPOS de la série qui se joue"
	)
	# ⭐⭐⭐⭐⭐ ET QUAND LA SÉRIE N'A NI LA FAMILLE NI DE REPOS, UNE RÉACTION NE SE JOUE PAS — elle ne se remplace plus
	# par une autre animation (22 déc. 2026, le défaut que l'auteur a signalé QUATRE FOIS : « les deux personnages
	# jouent une animation d'attaque, ce n'est pas normal »). ⚠️ C'est ICI que la règle a changé, et la raison est
	# mesurée : sur son Warrior du catalogue, les seuls clips utilisables sont `attack` (23 images), `critique` (11) et
	# `hurt` (6) — « la première de la série » y donnait donc une ATTAQUE pour une esquive, pour une mort, ET pour le
	# repos lui-même. Une figure qui ne sait pas mimer une réaction garde sa pose : elle ne ment pas à sa place.
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"dos", &"walk"]), &"die"),
		&"",
		"⭐⭐ Une réaction que la planche ne sait pas jouer ne se joue pas du tout"
	)
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"dos", &"walk"]), &"idle"),
		&"dos",
		"⭐⭐ Au repos, une planche sans pose d'attente emprunte le premier clip de la série"
	)
	# ⭐⭐⭐⭐⭐ ET LA PORTE L'IMMOBILISE (22 déc. 2026) : c'est la réponse COMPLÈTE au défaut que l'auteur a signalé
	# quatre fois (« les deux personnages jouent une animation d'attaque »). ⚠️ Sans cette immobilisation, ce repli
	# BOUCLE un coup — un combattant au repos mimait une attaque en continu. Mesuré sur la planche-contact de son
	# Warrior, image par image : son image 0 (le premier clip de sa série, `attack`) le montre DEBOUT, hache au côté ;
	# sa dernière image est un artefact, et c'est pour ça que ce n'est PAS elle qu'on emprunte.
	var emprunte := AnimatedSprite2D.new()
	emprunte.sprite_frames = _une_serie([&"dos", &"walk"])
	_egal(AnimationsDeCreature.jouer_sur(emprunte, &"idle"), true,
		"au repos, la porte doit avoir posé quelque chose")
	_egal(emprunte.animation, &"dos", "…le premier clip de la série")
	_egal(emprunte.is_playing(), false, "…et elle doit l'avoir IMMOBILISÉ, pas laissé tourner")
	_egal(emprunte.frame, 0, "…sur sa première image, qui est la pose debout de la planche")
	# ⚠️ ET UNE PLANCHE QUI A UNE POSE D'ATTENTE CONTINUE DE VIVRE : son repos s'anime, comme avant.
	var vivante := AnimatedSprite2D.new()
	vivante.sprite_frames = _une_serie([&"idle", &"attack"])
	AnimationsDeCreature.jouer_sur(vivante, &"idle")
	_egal(vivante.animation, &"idle", "une planche qui a un repos joue SON repos")
	_egal(vivante.is_playing(), true, "…et son repos ANIME : il ne se fige pas")
	# ⭐⭐⭐⭐⭐ LE REPOS DES PLANCHES FE, C'EST `default` (22 déc. 2026) : c'est le slot que l'auteur remplit pour la pose
	# d'attente, et c'est son absence qui faisait attaquer ses deux combattants — le sien est vide, mesuré (0 image),
	# donc la règle retombait sur `attack`. Une planche qui l'a rempli se tient tranquille.
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"default", &"attack"]), &"idle"),
		&"default",
		"⭐⭐⭐ `default` EST le repos d'une planche FE, et il passe avant tout le reste"
	)

	# ⭐⭐⭐ L'ÉTAT SE DIT AUSSI EN FRANÇAIS (17 déc. 2026) : `FAMILLES` est rangé par famille anglaise, et l'auteur
	# écrit « marche » — sans la table des synonymes, demander « marche » ne trouvait RIEN et jouait n'importe quoi.
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"walk"]), &"marche"),
		&"walk",
		"⭐⭐ L'état français trouve le clip anglais"
	)
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"marche"]), &"walk"),
		&"marche",
		"…et le clip français répond à l'état anglais"
	)
	_egal(
		AnimationsDeCreature.nom_de(_une_serie([&"repos"]), &"idle"),
		&"repos",
		"Le repos français aussi"
	)

	# ⚠️ RIEN DU TOUT : une série absente ne rend PAS un nom — l'écran laisse alors son image tranquille. Et une
	# série NEUVE non plus : elle porte une animation « default » SANS AUCUNE IMAGE, qui ne compte pas (c'est le
	# piège noté par Tests/test_vitesse_des_effets.gd, et il ferait « jouer » le vide).
	_egal(AnimationsDeCreature.nom_de(null, &"idle"), &"", "Une série nulle ne donne aucun clip")
	_egal(
		AnimationsDeCreature.nom_de(SpriteFrames.new(), &"idle"),
		&"",
		"Une série sans la moindre image non plus (son animation « default » est vide)"
	)

	_fin(nom)


## ==============================================================================
## 2. LES DEUX SÉRIES NE SE REMPLACENT PAS
## ==============================================================================

func test_les_deux_series_ne_se_remplacent_pas() -> void:
	var nom := "Chaque écran lit sa propre série, et il n'y a AUCUN repli de l'une vers l'autre"
	_debut(nom)

	var tactique := _une_serie([&"idle"], 16)
	var classique := _une_serie([&"idle"], 24)

	var creature := _une_creature("Deux faces")
	creature.animations_tactiques = tactique
	creature.animations = classique

	_egal(AnimationsDeCreature.serie_de(creature, true), tactique, "Le plateau lit la série tactique")
	_egal(AnimationsDeCreature.serie_de(creature, false), classique, "Le combat classique lit la sienne")

	# ⚠️⚠️ LE POINT QUI COMPTE : une créature qui n'a QUE sa série de profil ne s'anime PAS sur le plateau, et
	# inversement — une vue de dessus jouée de profil serait un mensonge (le même que pour les sprites).
	var seulement_profil := _une_creature("Seulement de profil")
	seulement_profil.animations = classique
	_egal(
		AnimationsDeCreature.serie_de(seulement_profil, true),
		null,
		"⚠️ Une série de profil ne se joue PAS sur le plateau : elles ne se remplacent pas"
	)

	var seulement_dessus := _une_creature("Seulement de dessus")
	seulement_dessus.animations_tactiques = tactique
	_egal(
		AnimationsDeCreature.serie_de(seulement_dessus, false),
		null,
		"⚠️ …et une série vue de dessus ne se joue pas de profil"
	)

	_egal(AnimationsDeCreature.serie_de(null, true), null, "Une créature nulle n'apporte rien")

	_fin(nom)


## ==============================================================================
## 3. CE QU'UN NŒUD MONTRE, ET COMMENT ON L'Y MET
## ==============================================================================

func test_l_image_qu_un_noeud_montre() -> void:
	var nom := "L'image d'un nœud : la texture d'un Sprite2D, la première image du clip d'un AnimatedSprite2D"
	_debut(nom)

	var fixe := Sprite2D.new()
	var texture := _une_image(40)
	fixe.texture = texture
	_egal(AnimationsDeCreature.image_courante(fixe), texture, "Un Sprite2D montre sa texture")

	var serie := _une_serie([&"idle"], 32)
	var anime := AnimatedSprite2D.new()
	anime.sprite_frames = serie
	anime.play(&"idle")
	_egal(
		AnimationsDeCreature.image_courante(anime),
		serie.get_frame_texture(&"idle", 0),
		"Un AnimatedSprite2D montre la première image de son clip en cours"
	)

	# ⚠️ LES CAS QUI NE DOIVENT RIEN CASSER : un nœud sans série, un AnimatedSprite2D sans clip choisi, un nœud
	# qui n'est ni l'un ni l'autre — et un nœud nul. L'écran qui demande l'échelle reçoit alors null, et laisse
	# l'échelle d'avant (c'est exactement ce que faisait la création des images du plateau).
	var vide := AnimatedSprite2D.new()
	_egal(AnimationsDeCreature.image_courante(vide), null, "Un AnimatedSprite2D sans série ne montre rien")
	_egal(AnimationsDeCreature.image_courante(Sprite2D.new()), null, "Un Sprite2D sans texture non plus")
	_egal(AnimationsDeCreature.image_courante(Node2D.new()), null, "Un nœud qui n'affiche pas d'image non plus")
	_egal(AnimationsDeCreature.image_courante(null), null, "Et un nœud nul, rien du tout")

	fixe.free()
	anime.free()
	vide.free()

	_fin(nom)


func test_jouer_sur_ne_relance_pas_un_geste_en_cours() -> void:
	var nom := "On ne relance pas un clip déjà en cours, et un geste passager retombe au repos"
	_debut(nom)

	var anime := AnimatedSprite2D.new()
	anime.sprite_frames = _une_serie([&"idle", &"attack", &"die"])

	_verifier(AnimationsDeCreature.jouer_sur(anime, &"idle"), "Le premier état se pose")
	_egal(anime.animation, &"idle", "…et c'est bien le clip demandé")

	# ⚠️⚠️ C'EST LA RÈGLE QUI ÉVITE LE SURSAUT : un état déjà en cours n'est PAS relancé. Sans elle, chaque
	# rafraîchissement d'écran (et chaque second coup encaissé) ferait repartir le clip de zéro.
	_verifier(
		not AnimationsDeCreature.jouer_sur(anime, &"idle"),
		"Reposer le même état ne relance pas son clip"
	)
	_egal(anime.animation, &"idle", "…et l'état ne change pas")

	_verifier(AnimationsDeCreature.jouer_sur(anime, &"attack"), "Un autre état se pose")
	_egal(anime.animation, &"attack", "…et c'est bien lui qui joue")

	# ⚠️ ET RIEN DU TOUT QUAND IL N'Y A RIEN À JOUER (une créature sans série) : les écrans ne s'en aperçoivent même
	# pas, ils poursuivent leur tour.
	_verifier(not AnimationsDeCreature.jouer_sur(AnimatedSprite2D.new(), &"idle"), "Sans série, rien ne se joue")

	# ⭐⭐ LA RETOMBÉE AU REPOS : un geste PASSAGER y retourne tout seul, une mort et une marche non — la mort reste
	# tombée, et c'est la fin du trajet qui ramène la marche au repos (voir les deux écrans).
	_verifier(AnimationsDeCreature.est_passager(&"attack"), "Une attaque est passagère")
	_verifier(AnimationsDeCreature.est_passager(&"hurt"), "Une douleur aussi")
	_verifier(AnimationsDeCreature.est_passager(&"cast"), "Une incantation aussi")
	_verifier(not AnimationsDeCreature.est_passager(&"die"), "⚠️ Une mort, JAMAIS : un mort reste tombé")
	_verifier(not AnimationsDeCreature.est_passager(&"walk"), "⚠️ Une marche non plus : c'est le trajet qui décide")
	_verifier(not AnimationsDeCreature.est_passager(&"idle"), "Et le repos n'a pas à retomber sur lui-même")

	anime.free()
	_fin(nom)


## ==============================================================================
## 4. LE PLATEAU : LA CRÉATURE QUI APPORTE UNE SÉRIE S'ANIME
## ==============================================================================

func test_le_plateau_anime_ses_creatures() -> void:
	var nom := "Le plateau pose un AnimatedSprite2D pour une créature qui apporte une série tactique"
	_debut(nom)

	# ⚠️ On rend à GameState ce qu'on lui a pris : ces essais montent une partie dans le processus du test.
	var avant := {
		"equipe": GameState.equipe_active,
		"etage": GameState.etage_combat,
		"rencontre": GameState.rencontre_en_cours,
		"fonds": GameState.fonds_combat_niveau,
	}

	var animee := _une_creature("Animee")
	animee.animations_tactiques = _une_serie([&"idle", &"walk"], 32)
	animee.sprite = _une_image(16)
	var fixe := _une_creature("Fixe")
	fixe.sprite = _une_image(16)

	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux de l'essai"
	var membres: Array[FicheEntite] = [_une_creature("Alpha", 500), _une_creature("Beta", 500)]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_animations_des_creatures"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]
	GameState.rencontre_en_cours = [
		{ "fiche": animee, "quantite": 1, "distance": GameConstants.Distance.CLOSE },
		{ "fiche": fixe, "quantite": 1, "distance": GameConstants.Distance.LONG },
	]

	var ecran: Variant = (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	# ⚠️ LA GRAINE AVANT `add_child` : le déploiement se fait dans le `_ready`.
	ecran.graine_du_deploiement = GRAINE_DU_DEPLOIEMENT
	add_child(ecran)

	var posee: FicheEntite = null
	var sans_serie: FicheEntite = null
	for combattant in ecran._tous_les_combattants():
		if ecran._est_un_heros(combattant):
			continue
		if combattant.animations_tactiques != null:
			posee = combattant
		else:
			sans_serie = combattant

	_verifier(posee != null, "La créature qui apporte une série est sur le plateau")
	_verifier(sans_serie != null, "…et celle qui n'en apporte pas aussi")
	if posee != null:
		var sprite: Node2D = ecran.sprites.get(posee, null)
		_verifier(sprite is AnimatedSprite2D, "⭐ Une créature qui apporte une série s'anime sur le plateau")
		if sprite is AnimatedSprite2D:
			var image := sprite as AnimatedSprite2D
			# ⭐ ELLE COMMENCE AU REPOS, par un clip qui existe dans sa série.
			_verifier(
				image.animation == &"idle",
				"Elle commence au repos (obtenu : %s)" % str(image.animation)
			)
			_verifier(image.is_playing(), "…et son clip joue")
			# ⭐⭐ L'ÉCHELLE : l'image tient dans UNE case (son gabarit par défaut est « Moyenne »), sans la
			# dépasser. La taille d'une case se LIT dans GameConstants — jamais recopiée.
			var attendue := float(GameConstants.PIXELS_PAR_CASE) / 32.0
			_verifier(
				is_equal_approx(image.scale.x, attendue),
				"L'image est mise à l'échelle de sa case (attendu : %f, obtenu : %f)" % [attendue, image.scale.x]
			)
			# ⭐ LE GESTE : marcher se demande comme partout ailleurs, et l'image suit.
			ecran._animer(posee, &"walk")
			_egal(image.animation, &"walk", "Demander la marche pose le clip de marche")
			# ⚠️ ET UNE CRÉATURE SANS SÉRIE N'EST PAS TOUCHÉE : elle reste un Sprite2D, et rien ne casse quand on
			# lui demande un état (c'est le cas de tout le catalogue d'aujourd'hui).
			_verifier(ecran.sprites.get(sans_serie, null) is Sprite2D, "Sans série, la créature reste un Sprite2D")
			ecran._animer(sans_serie, &"walk")
			_verifier(
				not (ecran.sprites.get(sans_serie, null) is AnimatedSprite2D),
				"⚠️ Lui demander un état ne la transforme pas"
			)

	ecran.queue_free()
	await get_tree().process_frame

	GameState.equipe_active = avant["equipe"]
	GameState.etage_combat = avant["etage"]
	GameState.rencontre_en_cours = avant["rencontre"]
	GameState.fonds_combat_niveau = avant["fonds"]

	_fin(nom)


## ⭐⭐⭐ LE PLATEAU SE SOUVIENT DU SENS DE LA DERNIÈRE ACTION (22 déc. 2026, demande de l'auteur : « nos sprites
## devraient avoir 3 idle orientés sur la map afin de diriger leur regard dans le sens de leur dernière action (sinon
## tout le monde regarde dans la même direction, ennemis inclus) »).
##
## ⚠️⚠️ LA MARCHE ET L'ATTAQUE DEMANDENT LEUR DIRECTION, MAIS LE RETOUR AU REPOS NE LA DEMANDE PAS : c'est la FIN du
## trajet (`_on_mouvement_termine`) et la FIN du geste (`_sur_animation_terminee`) qui y ramènent la créature, et ni
## l'une ni l'autre ne sait dans quel sens elle était tournée. Sans carnet, tout le monde reprendrait la pose de base.
## C'est donc ce carnet qu'on éprouve ici — en demandant un repos SANS DIRECTION après une marche dirigée : le clip
## obtenu doit être celui du sens MARCHÉ.
func test_le_plateau_se_souvient_du_sens_de_la_derniere_action() -> void:
	var nom := "Le plateau repose la créature en regardant là où elle a marché"
	_debut(nom)

	# ⚠️ On rend à GameState ce qu'on lui a pris : ces essais montent une partie dans le processus du test.
	var avant := {
		"equipe": GameState.equipe_active,
		"etage": GameState.etage_combat,
		"rencontre": GameState.rencontre_en_cours,
		"fonds": GameState.fonds_combat_niveau,
	}

	var animee := _une_creature("Quatre sens")
	# ⚠️ LA SÉRIE EST FABRIQUÉE ICI, et la règle la cherche par NOMS : aucun clip du catalogue n'est recopié.
	animee.animations_tactiques = _une_serie([&"idle", &"idle_bas", &"idle_haut", &"walk_bas", &"walk_haut"], 32)
	animee.sprite = _une_image(16)

	var equipe := PartyData.new()
	equipe.nom_equipe = "Le sens de l'essai"
	var membres: Array[FicheEntite] = [_une_creature("Alpha", 500), _une_creature("Beta", 500)]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_sens_de_la_derniere_action"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]
	GameState.rencontre_en_cours = [
		{ "fiche": animee, "quantite": 1, "distance": GameConstants.Distance.CLOSE },
	]

	var ecran: Variant = (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	# ⚠️ LA GRAINE AVANT `add_child` : le déploiement se fait dans le `_ready`.
	ecran.graine_du_deploiement = GRAINE_DU_DEPLOIEMENT
	add_child(ecran)

	var posee: FicheEntite = null
	for combattant in ecran._tous_les_combattants():
		if ecran._est_un_heros(combattant):
			continue
		if combattant.animations_tactiques != null:
			posee = combattant
	_verifier(posee != null, "La créature qui apporte une série est sur le plateau")
	if posee != null:
		var image := ecran.sprites.get(posee, null) as AnimatedSprite2D
		_verifier(image != null, "…et son image s'anime")
		if image != null:
			# ⚠️ AVANT TOUT GESTE, C'EST LE REPOS DE BASE : la pose d'une créature qui n'a encore rien fait.
			_egal(image.animation, &"idle", "Elle commence au repos de base, sans direction")

			# ⭐ ELLE MARCHE VERS LE BAS…
			ecran._animer(posee, &"walk", AnimationsDeCreature.Direction.BAS)
			_egal(image.animation, &"walk_bas", "Marcher vers le bas joue la marche du bas")

			# ⭐⭐ …ET LE REPOS, DEMANDÉ SANS DIRECTION, GARDE CE SENS-LÀ : c'est tout l'objet de la demande.
			ecran._animer(posee, AnimationsDeCreature.REPOS)
			_egal(
				image.animation, &"idle_bas",
				"⭐⭐ La fin du trajet la repose EN REGARDANT OÙ ELLE A MARCHÉ (obtenu : %s)" % str(image.animation)
			)
			_verifier(not image.flip_h, "…et sans miroir : aller vers le bas ne retourne pas le dessin")

			# ⭐ LE SENS SUIT LE GESTE : une autre marche, un autre repos.
			ecran._animer(posee, &"walk", AnimationsDeCreature.Direction.HAUT)
			ecran._animer(posee, AnimationsDeCreature.REPOS)
			_egal(image.animation, &"idle_haut", "…et après une marche vers le haut, c'est le repos du haut")

			# ⚠️⚠️ UNE DIRECTION SANS DESSIN NE DOIT RIEN CASSER : aucune planche FE ne dessine la gauche (c'est le
			# MIROIR de la droite qui la fait, voir `orienter`), et la série de l'essai n'a même pas de droite. La
			# règle retombe alors sur le repos de base — mais le dessin, lui, est bien retourné.
			ecran._animer(posee, &"walk", AnimationsDeCreature.Direction.GAUCHE)
			ecran._animer(posee, AnimationsDeCreature.REPOS)
			_egal(image.flip_h, true, "⭐⭐ Aller à gauche retourne le dessin, même sans clip de gauche")

	ecran.queue_free()
	await get_tree().process_frame

	GameState.equipe_active = avant["equipe"]
	GameState.etage_combat = avant["etage"]
	GameState.rencontre_en_cours = avant["rencontre"]
	GameState.fonds_combat_niveau = avant["fonds"]

	_fin(nom)


## ==============================================================================
## 5. LE COMBAT CLASSIQUE : L'ANIMATION SE POSE PAR-DESSUS LA VIGNETTE
## ==============================================================================

func test_le_combat_classique_anime_ses_monstres() -> void:
	var nom := "L'emplacement d'un monstre reçoit une animation, posée sur le rectangle de sa vignette"
	_debut(nom)

	var scene: PackedScene = load(COMBAT_CLASSIQUE)
	_verifier(scene != null, "La scène de combat classique se charge")
	if scene == null:
		_fin(nom)
		return

	# ⚠️ ON N'AJOUTE PAS LA SCÈNE À L'ARBRE (voir Tests/test_slots_monstres.gd) : un combat monté dans un arbre
	# d'essai attend des clics et bloque l'essai. On ne fait ici que vérifier ce qu'un emplacement devient.
	var combat: Node = scene.instantiate()
	var slot: Control = combat.get_node_or_null("ZoneMonstres/SlotMonstre0") as Control
	var vignette: TextureRect = slot.get_node_or_null("SpriteMonstre") as TextureRect
	_verifier(slot != null and vignette != null, "Le premier emplacement et sa vignette existent")
	if slot == null or vignette == null:
		combat.free()
		_fin(nom)
		return

	var modele := _une_creature("Anime")
	modele.animations = _une_serie([&"idle", &"attack"], 32)
	modele.sprite = _une_image(24)
	var groupe := GroupeEnnemis.new(0, modele, 1, GameConstants.Distance.CLOSE)
	var premier := groupe.get_premier_vivant()
	_verifier(premier != null, "Le groupe de l'essai a un vivant")
	if premier == null:
		combat.free()
		_fin(nom)
		return

	# Ce que le combat pose lui-même avant d'accorder l'animation (voir Combat._maj_des_emplacements) : l'image de
	# la créature, et les deux listes qui la relient à son emplacement.
	vignette.texture = premier.get_sprite_classique()
	var slots: Array[Control] = [slot]
	var groupes: Array[GroupeEnnemis] = [groupe]
	combat.slots_visuels = slots
	combat.slot_vers_groupe = groupes

	combat._accorder_l_animation_du_slot(slot, groupe)
	var anime := slot.get_node_or_null("AnimMonstre") as AnimatedSprite2D
	_verifier(anime != null, "⭐ Un monstre qui apporte une série reçoit une animation")
	if anime == null:
		combat.free()
		_fin(nom)
		return

	# ⚠️⚠️ LA VIGNETTE RESTE VISIBLE, ET GARDE SA TEXTURE VIDE : c'est elle qui réserve la place du sprite dans la
	# boîte (un Control caché ne réserve plus rien), et c'est exactement ce que `Tests/test_slots_monstres.gd`
	# surveille. On lui RETIRE sa texture, on ne la cache pas.
	_verifier(vignette.visible, "⚠️ La vignette reste visible : elle garde la place de l'image")
	_egal(vignette.texture, null, "…mais elle rend sa texture à l'animation, qui la remplace")
	_verifier(anime.visible, "L'animation se montre")
	_egal(anime.animation, &"idle", "Elle commence au repos")

	# ⭐⭐ LA PLACE : au centre du rectangle que DispositionCombat a donné au sprite, à l'échelle qui l'y fait tenir
	# sans le déformer (la règle de la vignette qu'elle remplace, STRETCH_KEEP_ASPECT_CENTERED).
	var rect := Rect2(100.0, 100.0, 200.0, 200.0)
	var rect_sprite := Rect2(150.0, 160.0, 100.0, 80.0)
	combat.places_des_slots[slot] = { "rect": rect, "rect_sprite": rect_sprite }
	combat._placer_l_animation_du_slot(slot)
	_egal(
		anime.position,
		rect_sprite.get_center() - rect.position,
		"L'animation se pose au centre du rectangle de sa vignette, dans l'emplacement"
	)
	# 100/32 = 3,125 en largeur, 80/32 = 2,5 en hauteur : c'est la PLUS PETITE qui tient, donc 2,5.
	_verifier(
		is_equal_approx(anime.scale.y, 2.5) and is_equal_approx(anime.scale.x, 2.5),
		"…et à l'échelle qui la fait tenir entière sans la déformer (obtenu : %s)" % str(anime.scale)
	)

	# ⭐ LE GESTE PASSE PAR LA MÊME PORTE QUE LES EFFETS : on retrouve l'emplacement par la créature (c'est ce que
	# fait `_animer_l_entite`), donc un HÉROS n'a rien à animer — sa vignette est un portrait.
	combat._animer_l_entite(premier, &"attack")
	_egal(anime.animation, &"attack", "Le coup porté par la créature joue son clip d'attaque")
	_egal(combat.etats_des_slots.get(slot, &""), &"attack", "…et l'état de l'emplacement le retient")

	combat.free()
	_fin(nom)
