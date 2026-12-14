class_name EffetsVisuels
extends RefCounted

## ⭐⭐⭐ JOUER UN EFFET VISUEL, ET L'ORIENTER — écrit UNE SEULE FOIS pour les écrans qui en jouent.
##
## ⚠️⚠️ POURQUOI CE FICHIER EXISTE : `Scenes/Battle/combat.gd::jouer_effet_visuel` savait déjà poser un effet
## sur une cible, et le plateau tactique, lui, n'en jouait AUCUN — les champs `anim_tactical` des fiches
## (FicheItem, FicheCapacite, FicheEntite) existaient depuis le 16 déc. 2026 sans que personne ne les lise.
## Recopier la vingtaine de lignes de l'écran classique aurait fait deux vérités, et la seconde aurait oublié la
## moitié des cas (les particules, l'AnimationPlayer, la libération). ⭐ Une seule porte, donc, comme pour les
## icônes (IconesDesActionsDeCombat) : les écrans DÉSIGNENT, cette porte POSE.
##
## ⭐⭐⭐ LA ROTATION NATURELLE VIT DANS LA SCÈNE, ET C'EST TOUT L'INTÉRÊT : un effet qui pointe à droite vaut 0
## (la convention de Godot), et on lui AJOUTE l'angle de la direction. Il n'y a donc aucune orientation à écrire
## dans les données de l'auteur — ni un champ de plus, ni une valeur à remplir sur chaque pouvoir. Et le pivot
## du pack (la POINTE d'un cône, le bord d'un souffle) fait que la rotation tourne autour de la BONNE ancre.
##
## ⚠️⚠️ ON N'ORIENTE QUE CE QUI A UNE DIRECTION : une aura d'état (`poisoned`, `blessed`) n'en a pas, et un
## appelant qui lui passerait un vecteur la coucherait par terre. C'est donc à l'appelant de décider — et le
## défaut, `Vector2.ZERO`, veut dire « ne tourne rien ».
##
## Rend l'effet joué, ou `null` si l'écran ou la scène manquait.

## La durée de repli d'une animation QUI BOUCLE : une aura ne finit jamais, et il faut pourtant la retirer un
## jour. Quatre secondes : assez pour être vue, assez court pour ne pas s'empiler sur un long combat.
const DUREE_D_UNE_BOUCLE: float = 4.0


static func jouer(
	parent: Node,
	effet: PackedScene,
	position: Vector2,
	direction: Vector2 = Vector2.ZERO,
	echelle: float = 1.0
) -> Node:
	if parent == null or effet == null:
		return null
	var animation: Node = effet.instantiate()
	if animation == null:
		return null

	# ⭐⭐ ON LA POSE SUR L'ÉCRAN, PAS DANS UN PORTRAIT : un effet déborde du cadre de sa cible, et un parent qui
	# découpe ses enfants le couperait. Elle passe par-dessus tout le reste (rang 100, comme la fiche).
	parent.add_child(animation)
	if animation is CanvasItem:
		(animation as CanvasItem).z_index = 100
	if animation is Node2D:
		# ⭐⭐⭐ L'ÉCHELLE VIENT DE L'ÉCRAN, ET PAS DE L'EFFET (18 déc. 2026, décision de l'auteur : « l'animation
		# part bien mais est un poil petite, x2 je pense »). ⚠️ C'est la règle que ses propres fiches écrivent au
		# sujet des animations : « une même morsure ne se pose ni au même endroit, ni à la même échelle » selon
		# l'écran — le plateau pose ses sprites sur des cases de 64 px, le crawler les pose sur des portraits. Un
		# `scale` écrit dans la SCÈNE mentirait donc à l'un des deux. ⚠️ ON MULTIPLIE au lieu d'écraser : une scène
		# qui porterait déjà une échelle garde la sienne.
		var noeud := animation as Node2D
		if not is_equal_approx(echelle, 1.0):
			noeud.scale *= Vector2(echelle, echelle)
		noeud.global_position = position
	elif animation is Control:
		(animation as Control).global_position = position

	# ⭐⭐⭐ L'ORIENTATION, ET RIEN DE PLUS : la rotation de la scène est sa direction NATURELLE, on y ajoute
	# celle du geste. ⚠️ `+=` et non `=`, sinon un effet qui pointe à gauche (par sa scène) repartirait à droite.
	if animation is Node2D and not direction.is_zero_approx():
		(animation as Node2D).rotation += direction.angle()

	# ⭐ ELLE SE JOUE TOUTE SEULE QUAND ELLE SAIT LE FAIRE ; sinon elle s'affiche, c'est tout. Les quatre cas sont
	# ceux de l'écran classique, pour que les mêmes scènes marchent des deux côtés.
	var duree := DUREE_D_UNE_BOUCLE
	if animation is AnimatedSprite2D:
		var images := animation as AnimatedSprite2D
		if images.sprite_frames != null:
			var noms := images.sprite_frames.get_animation_names()
			if noms.size() > 0:
				var nom_animation := noms[0]
				images.play(nom_animation)
				duree = _duree_de(images, nom_animation)
	elif animation is CPUParticles2D:
		(animation as CPUParticles2D).restart()
		duree = (animation as CPUParticles2D).lifetime + 0.2
	elif animation is GPUParticles2D:
		(animation as GPUParticles2D).restart()
		duree = (animation as GPUParticles2D).lifetime + 0.2
	elif animation is AnimationPlayer:
		var lecteur := animation as AnimationPlayer
		var animations := lecteur.get_animation_list()
		if animations.size() > 0 and not lecteur.is_playing():
			lecteur.play(animations[0])
		duree = lecteur.current_animation_length if lecteur.current_animation_length > 0.0 else DUREE_D_UNE_BOUCLE

	# ⭐⭐⭐ ELLE VIT LE TEMPS DE SON ANIMATION, ET PAS UNE SECONDE DE PLUS : la durée est LUE sur le SpriteFrames
	# (la somme de ses images), pas écrite au jugé. ⚠️ Une animation qui boucle n'a pas de fin : on retombe alors
	# sur DUREE_D_UNE_BOUCLE, sans quoi l'aura ne partirait jamais.
	var arbre := parent.get_tree()
	if arbre != null:
		var minuterie := arbre.create_timer(duree)
		minuterie.timeout.connect(func() -> void:
			if is_instance_valid(animation):
				animation.queue_free()
		)
	return animation


## La durée réelle d'une animation, en secondes : la somme de ses images. ⚠️ Une animation qui boucle rend
## DUREE_D_UNE_BOUCLE, parce qu'elle n'a pas de fin et qu'il faut pourtant la retirer un jour.
static func _duree_de(images: AnimatedSprite2D, nom_animation: String) -> float:
	if images.sprite_frames == null or not images.sprite_frames.has_animation(nom_animation):
		return DUREE_D_UNE_BOUCLE
	if images.sprite_frames.get_animation_loop(nom_animation):
		return DUREE_D_UNE_BOUCLE
	var total := 0.0
	for indice in images.sprite_frames.get_frame_count(nom_animation):
		total += images.sprite_frames.get_frame_duration(nom_animation, indice)
	# ⚠️⚠️ LA VITESSE COMPTE, ET C'EST LE PIÈGE DE CETTE API : Godot garde la durée d'une image en « unités de
	# trame », et c'est `get_animation_speed` (des trames par seconde) qui la convertit en secondes. L'importateur
	# du pack s'en sert justement (`set_animation_speed(anim, 1000 / durée_d_une_image)`) : oublier de diviser
	# donnerait 19 « secondes » pour un cône qui dure 1,3 s, et l'effet traînerait à l'écran après la fin du tour.
	var vitesse := images.sprite_frames.get_animation_speed(nom_animation)
	if vitesse <= 0.0:
		return DUREE_D_UNE_BOUCLE
	return maxf(total / vitesse, 0.1)
