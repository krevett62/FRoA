extends Node

## ⭐⭐⭐ LA VITESSE D'UN EFFET VISUEL (16 déc. 2026, demande de l'auteur : « quand un ennemi agit, j'aimerais qu'on
## ralentisse un peu la vitesse des animations (projectiles) »).
##
## ⚠️⚠️ CE QU'ON ÉPROUVE ICI, C'EST LE MÉCANISME, PAS LE RÉGLAGE : qu'une vitesse plus lente ralentisse VRAIMENT
## l'animation ET ALLONGE d'autant la vie de l'effet. Les deux vont ensemble — un effet dont on n'allonge que le
## temps de vol se fige en route, et un effet dont on n'allonge que la vie traîne après son geste. Le NOMBRE, lui,
## vit dans GameConstants (VITESSE_DES_ANIMATIONS_EN_TACTIQUE / VITESSE_DES_ANIMATIONS_EN_CLASSIQUE) et cet essai ne
## le recopie pas : il lit celui de l'écran
## (voir test_combat_tactical, qui demande à l'écran ce qu'il passerait).
##
## ⚠️ AUCUN FICHIER DE L'AUTEUR N'EST OUVERT : la scène d'effet est FABRIQUÉE ici, en quelques lignes, et sa durée
## est celle qu'on lui donne — pas une durée lue quelque part dans son catalogue.
##
## ⚠️ RIEN N'EST SAUVEGARDÉ, et cet essai ne touche ni au plateau, ni à une partie : il ne fait que poser un nœud
## dans l'arbre et regarder ce qu'il devient.

var echecs: Array[String] = []
var _monde: Node = null


func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)
	_monde = Node.new()
	_monde.name = "MondeDeL_Essai"
	add_child(_monde)


func _fin(nom_test: String) -> void:
	if _monde != null and is_instance_valid(_monde):
		_monde.queue_free()
	_monde = null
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


## ==============================================================================
## LA SCÈNE D'ESSAI
## ==============================================================================

## Une scène d'effet, montée ici : un AnimatedSprite2D qui joue son animation tout seul, comme les effets du jeu.
##
## ⚠️ LA DURÉE EST LA SOMME DES IMAGES DIVISÉE PAR LA VITESSE DE L'ANIMATION, exactement comme la lit
## `EffetsVisuels._duree_de` : c'est la même API, donc l'essai mesure la même chose que le jeu. On choisit des
## nombres RONDS (quatre images d'une unité, cinq images par seconde) pour que la durée attendue soit lisible : une
## seconde d'animation, et deux secondes si on la joue à moitié vitesse.
const IMAGES_DE_L_ESSAI: int = 4
const DUREE_D_UNE_IMAGE: float = 1.0
const IMAGES_PAR_SECONDE: float = 5.0
const DUREE_DE_L_ANIMATION: float = 0.8


func _une_scene_d_effet(boucle: bool) -> PackedScene:
	var sprite := AnimatedSprite2D.new()
	sprite.name = "EffetDeL_Essai"
	var trames := SpriteFrames.new()
	# ⚠️⚠️ UN SpriteFrames NEUF PORTE DÉJÀ UNE ANIMATION « default » VIDE, ET ELLE PASSE EN PREMIER dans
	# `get_animation_names()` — or `EffetsVisuels.jouer` joue la PREMIÈRE de la liste : l'effet ne jouerait donc
	# aucune image, et `is_playing()` serait faux (il l'est dès que l'animation jouée n'a pas une seule image).
	# On la retire : la scène de l'essai ne doit pas être un piège pour la porte qu'elle éprouve.
	if trames.has_animation("default"):
		trames.remove_animation("default")
	trames.add_animation("geste")
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 0, 0, 1))
	for _indice in range(IMAGES_DE_L_ESSAI):
		trames.add_frame("geste", ImageTexture.create_from_image(image), DUREE_D_UNE_IMAGE)
	# ⚠️⚠️ LA VITESSE ET LA BOUCLE SE POSENT APRÈS LES IMAGES : posées avant, elles ne tiennent pas — mesuré, une
	# animation sans image ne garde pas sa vitesse, et la durée relue retombait alors sur une seconde par image
	# (quatre secondes au lieu de 0,8).
	trames.set_animation_speed("geste", IMAGES_PAR_SECONDE)
	trames.set_animation_loop("geste", boucle)
	sprite.sprite_frames = trames
	sprite.animation = "geste"
	var scene := PackedScene.new()
	scene.pack(sprite)
	# ⚠️ LA SCÈNE GARDE TOUT CE QU'IL FAUT, et le nœud qui a servi à la fabriquer n'a plus rien à faire : s'il
	# restait vivant, la fin de l'essai signalerait un objet oublié (Godot compte les instances restées en mémoire).
	sprite.free()
	return scene


## ==============================================================================
## 1. LA VITESSE RALENTIT L'ANIMATION ET ALLONGE LA VIE DE L'EFFET
## ==============================================================================

## ⭐⭐⭐ L'ESSAI LE PLUS IMPORTANT : la même scène, jouée deux fois, à deux vitesses. On regarde trois choses, et
## les trois sont nécessaires :
##
##   • la vitesse POSÉE sur l'animation (c'est elle qui ralentit les images) ;
##   • l'effet VIT ENCORE après la durée normale de son clip (c'est ce qui prouve que sa vie a suivi) ;
##   • et il est BEL ET BIEN parti, une fois sa durée ralentie écoulée (sinon on aurait fabriqué une fuite).
##
## ⚠️⚠️ LA DEUXIÈME VÉRIFICATION EST CELLE QUI COMPTE : sans elle, un effet qu'on ralentit sans rallonger sa vie
## disparaîtrait au milieu de son geste — l'inverse exact de ce que l'auteur a demandé.
func test_une_vitesse_plus_lente_rallonge_l_animation_et_sa_duree() -> void:
	var nom := "Un effet joué à vitesse réduite joue plus lentement, et vit d'autant plus longtemps"
	_debut(nom)

	# LE TÉMOIN, d'abord : à vitesse d'origine, la vitesse de la scène n'est pas touchée et l'effet vit sa durée.
	var normale := EffetsVisuels.jouer(_monde, _une_scene_d_effet(false), Vector2.ZERO)
	_verifier(normale != null, "L'effet de vitesse normale a bien été posé")
	if normale is AnimatedSprite2D:
		_egal((normale as AnimatedSprite2D).speed_scale, 1.0, "À vitesse d'origine, la scène n'est pas touchée")

	var lente := EffetsVisuels.jouer(_monde, _une_scene_d_effet(false), Vector2.ZERO, Vector2.ZERO, 1.0, 0.5)
	_verifier(lente == null or lente is AnimatedSprite2D, "L'effet ralenti est du même genre que le premier")
	if lente is AnimatedSprite2D:
		_egal(
			(lente as AnimatedSprite2D).speed_scale, 0.5,
			"Une vitesse de 0,5 se pose sur l'animation elle-même"
		)

	# ⚠️⚠️ LA DURÉE SE LIT, ELLE NE SE DEVINE PAS : c'est celle que l'effet lui-même a lue sur son animation, donc
	# celle qu'il vivra. Les attentes qui suivent s'y accrochent — un nombre écrit ici ne dirait rien du jeu.
	var clip := 0.0
	if normale is AnimatedSprite2D:
		var images := normale as AnimatedSprite2D
		clip = EffetsVisuels._duree_de(images, images.animation)
	_verifier(clip > 0.0, "L'essai sait combien de temps dure le clip qu'il vient de jouer")

	# ⚠️ ON ATTEND LA DURÉE DU CLIP NORMAL, PLUS UNE MARGE : à ce moment-là, l'effet normal est parti et l'effet
	# ralenti est encore là — c'est la moitié ralentie de sa vie, celle qui manquerait s'il n'en tenait pas compte.
	await get_tree().create_timer(clip + 0.15).timeout
	# ⚠️ ON INTERROGE `is_instance_valid`, ET RIEN D'AUTRE : une référence à un objet LIBÉRÉ se compare à `null` en
	# GDScript, donc la double condition habituelle (« pas nul ET plus valide ») serait toujours fausse — l'essai
	# aurait l'air de dire que l'effet vit encore alors qu'il est bel et bien parti.
	_verifier(
		not is_instance_valid(normale),
		"L'effet de vitesse normale a fini sa vie à la durée de son clip"
	)
	_verifier(
		is_instance_valid(lente),
		"…tandis que le même effet ralenti vit toujours, à la moitié de sa course"
	)

	# ⚠️ ET IL FINIT PAR PARTIR, à sa durée ralentie (deux fois la durée du clip, ici) : sans cette seconde moitié
	# d'attente, on ne saurait pas distinguer un effet ralenti d'un effet qui ne meurt plus jamais.
	await get_tree().create_timer(clip + 0.25).timeout
	_verifier(
		not is_instance_valid(lente),
		"…et il est bel et bien parti, une fois sa durée ralentie écoulée"
	)

	_fin(nom)


## ==============================================================================
## 2. LA DURÉE DE REPLI D'UNE BOUCLE NE SE RALENTIT PAS
## ==============================================================================

## ⭐⭐⭐ LA NUANCE QUI ÉTAIT FACILE À MANQUER : une animation qui BOUCLE n'a pas de fin, donc sa « durée » n'est pas
## la longueur d'un geste — c'est une DÉCISION (« au bout de quatre secondes, on la retire »). La ralentir
## allongerait la vie d'une aura de plusieurs secondes sans rien ralentir du tout.
##
## ⚠️ ON ÉPROUVE LA RÈGLE SUR ELLE-MÊME, PAS SUR UNE ATTENTE DE QUATRE SECONDES : `_duree_a_vitesse` est la seule
## qui décide, et elle se lit sur le nombre du jeu (EffetsVisuels.DUREE_D_UNE_BOUCLE) — jamais recopié ici.
func test_la_duree_de_repli_d_une_boucle_ne_se_ralentit_pas() -> void:
	var nom := "La durée de repli d'une animation qui boucle n'est pas ralentie"
	_debut(nom)

	_egal(
		EffetsVisuels._duree_a_vitesse(EffetsVisuels.DUREE_D_UNE_BOUCLE, 0.5),
		EffetsVisuels.DUREE_D_UNE_BOUCLE,
		"Le repli d'une boucle reste ce qu'il est, quelle que soit la vitesse"
	)
	_egal(
		EffetsVisuels._duree_a_vitesse(DUREE_DE_L_ANIMATION, 0.5),
		DUREE_DE_L_ANIMATION * 2.0,
		"…tandis qu'une vraie durée d'animation, elle, double quand la vitesse est de moitié"
	)
	_egal(
		EffetsVisuels._duree_a_vitesse(DUREE_DE_L_ANIMATION, 1.0),
		DUREE_DE_L_ANIMATION,
		"Et à vitesse d'origine, rien ne bouge du tout"
	)

	_fin(nom)


## ==============================================================================
## 3. L'ÉCRAN CLASSIQUE GARDE SA VITESSE
## ==============================================================================

## ⭐⭐⭐ LA FACE QUI PROTÈGE L'AUTRE ÉCRAN : `vitesse` a une valeur par défaut, donc un appelant qui ne dit rien —
## l'écran classique, le telegraph d'une zone, tout ce qui existait avant aujourd'hui — joue EXACTEMENT comme avant.
## ⚠️ C'est ce que la suite de l'écran classique vérifie de son côté ; ici, on le vérifie au ras du mécanisme, parce
## que c'est le paramètre oublié qui casserait tout.
func test_sans_vitesse_demandee_rien_ne_change() -> void:
	var nom := "Sans vitesse demandée, un effet joue exactement comme avant"
	_debut(nom)

	var scene := _une_scene_d_effet(true)
	var effet := EffetsVisuels.jouer(_monde, scene, Vector2(10, 10))
	_verifier(effet != null, "L'effet est posé")
	if effet is AnimatedSprite2D:
		var sprite := effet as AnimatedSprite2D
		_egal(sprite.speed_scale, 1.0, "Sa vitesse reste celle de la scène")
		_verifier(sprite.is_playing(), "…et son animation est jouée, comme avant")

	# ⚠️ LA BOUCLE EST LE CAS QUI DOIT VIVRE SA DURÉE DE REPLI, et on la relit sur la constante du jeu : c'est ce
	# que fait `jouer` quand rien ne ralentit rien.
	_egal(
		EffetsVisuels._duree_a_vitesse(EffetsVisuels.DUREE_D_UNE_BOUCLE, 1.0),
		EffetsVisuels.DUREE_D_UNE_BOUCLE,
		"Une boucle vit toujours sa durée de repli"
	)

	_fin(nom)
