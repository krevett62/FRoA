class_name EffetsVisuels
extends RefCounted

## Joue un effet visuel, et l'oriente : une seule porte pour les écrans qui en jouent, comme
## `IconesDesActionsDeCombat` pour les icônes — les écrans DÉSIGNENT, cette porte POSE.
##
## La ROTATION NATURELLE VIT DANS LA SCÈNE : un effet qui pointe à droite vaut 0 (convention de Godot) et on lui
## AJOUTE l'angle de la direction, donc rien à écrire dans les données. Le pivot du pack (la POINTE d'un cône, le
## bord d'un souffle) fait que la rotation tourne autour de la BONNE ancre.
##
## On n'oriente que ce qui a une direction : une aura d'état (`poisoned`, `blessed`) n'en a pas, et un vecteur la
## coucherait par terre. C'est à l'appelant de décider — le défaut, `Vector2.ZERO`, veut dire « ne tourne rien ».
##
## La VITESSE vient de l'écran, comme l'échelle : `vitesse` est un multiplicateur (1 = vitesse d'origine, plus
## petit = plus lent), posé sur l'ANIMATION ELLE-MÊME (images, AnimationPlayer, particules) comme sur la durée
## pendant laquelle l'effet vit — un effet ralenti ne se fige donc jamais au milieu de son geste. Le plateau
## tactique s'en sert pour le tour d'un monstre (voir GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE) ;
## l'écran classique ne passe rien et garde sa vitesse.
##
## Rend l'effet joué, ou `null` si l'écran ou la scène manquait.

## La durée de repli d'une animation QUI BOUCLE : une aura ne finit jamais, et il faut pourtant la retirer un
## jour. Quatre secondes : assez pour être vue, assez court pour ne pas s'empiler sur un long combat.
const DUREE_D_UNE_BOUCLE: float = 4.0

## La seule vitesse écrite du système, et elle ne sert que de secours : un projectile dont le clip BOUCLE n'a pas
## de fin, donc son temps de vol ne peut pas être lu sur son animation. Dans tous les autres cas c'est le clip qui
## décide (voir `lancer`). En pixels par seconde : à 64 px la case, 1400 traverse une case en 45 ms.
const VITESSE_D_UN_PROJECTILE: float = 1400.0


static func jouer(
	parent: Node,
	effet: PackedScene,
	position: Vector2,
	direction: Vector2 = Vector2.ZERO,
	echelle: float = 1.0,
	vitesse: float = 1.0
) -> Node:
	if parent == null or effet == null:
		return null
	var animation: Node = effet.instantiate()
	if animation == null:
		return null

	# On la pose sur l'ÉCRAN, pas dans un portrait : un effet déborde du cadre de sa cible, et un parent qui
	# découpe ses enfants le couperait. Elle passe par-dessus tout le reste (rang 100, comme la fiche).
	parent.add_child(animation)
	if animation is CanvasItem:
		(animation as CanvasItem).z_index = 100
	if animation is Node2D:
		# L'ÉCHELLE VIENT DE L'ÉCRAN, PAS DE L'EFFET : une même morsure ne se pose ni au même endroit, ni à la
		# même échelle selon l'écran — le plateau pose ses sprites sur des cases de 64 px, le crawler sur des
		# portraits. Un `scale` écrit dans la SCÈNE mentirait donc à l'un des deux. On MULTIPLIE au lieu
		# d'écraser : une scène qui porterait déjà une échelle garde la sienne.
		var noeud := animation as Node2D
		if not is_equal_approx(echelle, 1.0):
			noeud.scale *= Vector2(echelle, echelle)
		noeud.global_position = position
	elif animation is Control:
		(animation as Control).global_position = position

	# L'orientation, et rien de plus : la rotation de la scène est sa direction NATURELLE, on y ajoute celle du
	# geste. `+=` et non `=`, sinon un effet qui pointe à gauche (par sa scène) repartirait à droite.
	if animation is Node2D and not direction.is_zero_approx():
		(animation as Node2D).rotation += direction.angle()

	# La vitesse se pose AVANT de jouer (voir `_regler_la_vitesse`) : les quatre cas ci-dessous lisent ensuite la
	# durée de l'animation, et c'est `_duree_a_vitesse` qui la rallonge d'autant que le geste est ralenti.
	_regler_la_vitesse(animation, vitesse)

	# Elle se joue toute seule quand elle sait le faire ; sinon elle s'affiche, c'est tout. Les quatre cas sont
	# ceux de l'écran classique, pour que les mêmes scènes marchent des deux côtés.
	var duree := DUREE_D_UNE_BOUCLE
	if animation is AnimatedSprite2D:
		var images := animation as AnimatedSprite2D
		if images.sprite_frames != null:
			var noms := images.sprite_frames.get_animation_names()
			if noms.size() > 0:
				var nom_animation := noms[0]
				images.play(nom_animation)
				duree = _duree_a_vitesse(_duree_de(images, nom_animation), vitesse)
	elif animation is CPUParticles2D:
		(animation as CPUParticles2D).restart()
		duree = _duree_a_vitesse((animation as CPUParticles2D).lifetime + 0.2, vitesse)
	elif animation is GPUParticles2D:
		(animation as GPUParticles2D).restart()
		duree = _duree_a_vitesse((animation as GPUParticles2D).lifetime + 0.2, vitesse)
	elif animation is AnimationPlayer:
		var lecteur := animation as AnimationPlayer
		var animations := lecteur.get_animation_list()
		if animations.size() > 0 and not lecteur.is_playing():
			lecteur.play(animations[0])
		duree = _duree_a_vitesse(
			lecteur.current_animation_length if lecteur.current_animation_length > 0.0 else DUREE_D_UNE_BOUCLE,
			vitesse
		)

	# Elle vit le temps de son animation, et pas une seconde de plus : la durée est LUE sur le SpriteFrames (la
	# somme de ses images). Une animation qui boucle n'a pas de fin : on retombe alors sur DUREE_D_UNE_BOUCLE,
	# sans quoi l'aura ne partirait jamais.
	var arbre := parent.get_tree()
	if arbre != null:
		# Le tween est LIÉ À L'ANIMATION (`bind_node`), et c'est indispensable : un `lambda` qui capture un nœud
		# libéré fait sortir une ERREUR dans la console MÊME si son corps commence par tester
		# `is_instance_valid` (c'est la CAPTURE qui est invalidée, pas le nœud qu'on lit). Le cas arrive dès qu'un
		# effet est libéré avant la fin de sa vie : fin d'un combat, écran qui s'en va. Le tween, lui, meurt avec
		# son nœud : le rappel n'est jamais appelé.
		var vie := arbre.create_tween()
		vie.bind_node(animation)
		vie.tween_interval(duree)
		vie.tween_callback(func() -> void:
			animation.queue_free()
		)
	return animation


## Un projectile qui part du lanceur, puis l'impact à l'arrivée.
##
## Le trajet dure EXACTEMENT le clip du projectile : une boule de feu (clip court) file et explose, un SOUFFLE
## (clip long, dont le visuel EST le projectile) prend tout son temps pour atteindre sa victime. Aucune vitesse
## n'est donc écrite nulle part, sauf pour un clip qui BOUCLE — il n'a pas de fin, et c'est le seul cas où
## VITESSE_D_UN_PROJECTILE décide.
##
## Sans projectile, l'impact se joue sur place, au point d'arrivée : un pouvoir qui n'a qu'un `effet_visuel`
## continue de marcher exactement comme avant.
##
## `a_l_impact` (OPTIONNEL) : appelé UNE FOIS au moment où l'impact se pose — tout de suite s'il n'y a pas de
## projectile, à l'arrivée du vol sinon (avec ou sans scène d'impact : un pouvoir sans visuel a quand même son
## impact sonore). Le plateau s'en sert pour caler le son d'effet d'une capacité sur l'impact.
static func lancer(
	parent: Node,
	projectile: PackedScene,
	impact: PackedScene,
	depuis: Vector2,
	jusqu_a: Vector2,
	echelle: float = 1.0,
	vitesse: float = 1.0,
	orienter_l_impact: bool = true,
	a_l_impact: Callable = Callable()
) -> Node:
	if parent == null:
		return null
	# La direction du geste est calculée ici, une seule fois, pour le projectile : c'est lui qui part du lanceur
	# et se tourne vers sa cible, donc lui qui dit d'où vient le coup.
	# Pour l'impact, c'est l'appelant qui le dit : `orienter_l_impact` à FAUX pour l'impact d'un POUVOIR (le
	# projectile s'en charge), à vrai pour le COUP D'ARME — une entaille a un sens, elle doit partir du bon côté.
	# L'écran classique, lui, passe par `jouer` et garde son geste orienté.
	var direction := jusqu_a - depuis
	var direction_de_l_impact := direction if orienter_l_impact else Vector2.ZERO
	# Rien à faire voyager (ou scène vide) : l'impact se pose là où il doit tomber.
	var vol: Node = projectile.instantiate() if projectile != null else null
	if vol == null:
		return _poser_l_impact(parent, impact, jusqu_a, direction_de_l_impact, echelle, vitesse, a_l_impact)

	parent.add_child(vol)
	if vol is CanvasItem:
		(vol as CanvasItem).z_index = 100
	if vol is Node2D:
		var corps := vol as Node2D
		if not is_equal_approx(echelle, 1.0):
			corps.scale *= Vector2(echelle, echelle)
		corps.global_position = depuis
		# Même convention que partout : la scène porte sa direction naturelle (droite = 0) et on AJOUTE l'angle
		# du trajet. Un projectile dessiné vers le haut n'a donc rien à écrire dans les données.
		if not direction.is_zero_approx():
			corps.rotation += direction.angle()

	# Le temps de vol est la DURÉE DU CLIP, lue sur le SpriteFrames (la même lecture que partout ailleurs).
	var duree := DUREE_D_UNE_BOUCLE
	if vol is AnimatedSprite2D:
		var images := vol as AnimatedSprite2D
		if images.sprite_frames != null:
			var noms := images.sprite_frames.get_animation_names()
			if noms.size() > 0:
				images.play(noms[0])
				duree = _duree_de(images, noms[0])
	elif vol is AnimationPlayer:
		var lecteur := vol as AnimationPlayer
		var animations := lecteur.get_animation_list()
		if animations.size() > 0 and not lecteur.is_playing():
			lecteur.play(animations[0])
		if lecteur.current_animation_length > 0.0:
			duree = lecteur.current_animation_length

	# La vitesse du vol est celle de l'ÉCRAN (voir `jouer`) : le projectile joue son clip RALENTI (posé ici sur ses
	# images) ET vole exactement le temps que ce clip dure, donc il ne se fige jamais en route.
	_regler_la_vitesse(vol, vitesse)
	duree = _duree_a_vitesse(duree, vitesse)

	var arbre := parent.get_tree()
	if arbre == null:
		return vol
	# Un clip qui BOUCLE n'a pas de fin : DUREE_D_UNE_BOUCLE veut dire « il ne finira pas tout seul », donc pour
	# lui seul c'est la distance qui décide du temps de vol — divisée par la vitesse ici aussi, sinon un
	# projectile ralenti arriverait à la vitesse d'avant après avoir clignoté sur place.
	if is_equal_approx(duree, DUREE_D_UNE_BOUCLE):
		duree = maxf(direction.length() / (VITESSE_D_UN_PROJECTILE * maxf(vitesse, 0.05)), 0.05)

	# Le tween est LIÉ AU PROJECTILE (`bind_node`) : s'il meurt, le vol s'arrête avec lui et le rappel n'est
	# JAMAIS appelé — un `lambda` qui capture un nœud libéré fait sortir une ERREUR dans la console, même si son
	# corps teste `is_instance_valid` (c'est la CAPTURE qui est invalidée, pas le nœud qu'on lit). C'est ce qui
	# arrive quand un combat se termine pendant qu'un projectile est en vol.
	var arrivee := arbre.create_tween().bind_node(vol)
	arrivee.tween_property(vol, "global_position", jusqu_a, duree)
	# L'impact tombe quand le projectile arrive, et le projectile disparaît avec lui. `is_instance_valid` parce
	# qu'un combat peut se terminer pendant le vol.
	arrivee.finished.connect(func() -> void:
		if is_instance_valid(vol):
			vol.queue_free()
		# L'écran aussi peut avoir disparu : un Tween vit dans l'arbre, pas dans le nœud, il finit sa course et
		# rappellerait une porte sur un parent libéré.
		if is_instance_valid(parent):
			# Même règle que sans projectile (voir `orienter_l_impact` en tête de `lancer`).
			_poser_l_impact(parent, impact, jusqu_a, direction_de_l_impact, echelle, vitesse, a_l_impact)
	)
	return vol


## L'impact se tourne comme le projectile : un éclat de glace ou un souffle ont un sens, une explosion n'en a pas
## — la convention du projet est de TOUJOURS transmettre la direction, la scène symétrique s'en moquant seule.
##
## Un seul endroit, parce qu'il y a deux chemins vers l'impact : celui d'un pouvoir SANS projectile (l'impact se
## pose tout de suite) et celui d'un projectile qui vient d'arriver.
static func _poser_l_impact(
	parent: Node, impact: PackedScene, ou: Vector2, direction: Vector2, echelle: float, vitesse: float,
	a_l_impact: Callable = Callable()
) -> Node:
	var pose := jouer(parent, impact, ou, direction, echelle, vitesse)
	if a_l_impact.is_valid():
		a_l_impact.call()
	return pose


## La durée réelle d'une animation, en secondes : la somme de ses images. Une animation qui boucle rend
## DUREE_D_UNE_BOUCLE, parce qu'elle n'a pas de fin et qu'il faut pourtant la retirer un jour.
static func _duree_de(images: AnimatedSprite2D, nom_animation: String) -> float:
	if images.sprite_frames == null or not images.sprite_frames.has_animation(nom_animation):
		return DUREE_D_UNE_BOUCLE
	if images.sprite_frames.get_animation_loop(nom_animation):
		return DUREE_D_UNE_BOUCLE
	var total := 0.0
	for indice in images.sprite_frames.get_frame_count(nom_animation):
		total += images.sprite_frames.get_frame_duration(nom_animation, indice)
	# La vitesse compte, c'est le piège de cette API : Godot garde la durée d'une image en « unités de trame », et
	# c'est `get_animation_speed` (des trames par seconde) qui la convertit en secondes (l'importateur du pack
	# s'en sert : `set_animation_speed(anim, 1000 / durée_d_une_image)`). Oublier de diviser donnerait 19
	# « secondes » pour un cône qui dure 1,3 s.
	var vitesse := images.sprite_frames.get_animation_speed(nom_animation)
	if vitesse <= 0.0:
		return DUREE_D_UNE_BOUCLE
	return maxf(total / vitesse, 0.1)


## La vitesse d'un effet se pose sur le nœud qui sait jouer, quel qu'il soit (les images d'un AnimatedSprite2D, un
## AnimationPlayer, les deux sortes de particules). On MULTIPLIE, comme l'échelle : une scène qui porterait déjà
## sa propre vitesse garde la sienne, et l'appelant normal (1.0) ne touche à rien.
static func _regler_la_vitesse(animation: Node, vitesse: float) -> void:
	if animation == null or is_equal_approx(vitesse, 1.0):
		return
	if animation is AnimatedSprite2D:
		(animation as AnimatedSprite2D).speed_scale *= vitesse
	elif animation is AnimationPlayer:
		(animation as AnimationPlayer).speed_scale *= vitesse
	elif animation is CPUParticles2D:
		(animation as CPUParticles2D).time_scale *= vitesse
	elif animation is GPUParticles2D:
		(animation as GPUParticles2D).time_scale *= vitesse


## La vitesse et la durée d'une animation, ouvertes à l'autre écran : le combat classique pose ses effets
## lui-même (voir combat.gd, `jouer_une_animation`) et il lui faut la MÊME règle que le plateau, pas une réécrite.
## Ces deux passages publics SONT cette règle : le ralentissement d'une animation, et l'allongement de sa durée.
static func regler_la_vitesse(animation: Node, vitesse: float) -> void:
	_regler_la_vitesse(animation, vitesse)


static func duree_a_vitesse(duree: float, vitesse: float) -> float:
	return _duree_a_vitesse(duree, vitesse)


## La durée d'une animation ralentie : jouée à `vitesse`, la même animation dure `durée / vitesse`. Un effet
## ralenti vit ainsi exactement le temps de son geste — ni plus (il traînerait à l'écran), ni moins (il
## disparaîtrait au milieu).
##
## La durée de repli d'une animation QUI BOUCLE ne se ralentit pas : DUREE_D_UNE_BOUCLE ne dit pas la longueur
## d'un clip, elle dit « au bout de quatre secondes on la retire » — c'est une décision, pas une animation.
static func _duree_a_vitesse(duree: float, vitesse: float) -> float:
	if is_equal_approx(vitesse, 1.0) or is_equal_approx(duree, DUREE_D_UNE_BOUCLE):
		return duree
	return duree / maxf(vitesse, 0.05)
