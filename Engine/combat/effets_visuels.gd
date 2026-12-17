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
## ⭐⭐ LA VITESSE VIENT DE L'ÉCRAN, COMME L'ÉCHELLE (16 déc. 2026, demande de l'auteur : « quand un ennemi agit,
## j'aimerais qu'on ralentisse un peu la vitesse des animations (projectiles) »). `vitesse` est un multiplicateur —
## 1 est la vitesse d'origine, plus petit est plus lent — et il se pose sur L'ANIMATION ELLE-MÊME (les images, un
## AnimationPlayer, des particules) COMME sur la durée pendant laquelle l'effet vit : un effet ralenti ne se fige
## donc jamais au milieu de son geste. ⚠️ Les écrans DÉSIGNENT, cette porte POSE : le plateau tactique s'en sert
## pour le tour d'un monstre (voir GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE), et l'écran classique ne passe rien —
## il garde donc sa vitesse, à la seconde près, comme avant.
##
## Rend l'effet joué, ou `null` si l'écran ou la scène manquait.

## La durée de repli d'une animation QUI BOUCLE : une aura ne finit jamais, et il faut pourtant la retirer un
## jour. Quatre secondes : assez pour être vue, assez court pour ne pas s'empiler sur un long combat.
const DUREE_D_UNE_BOUCLE: float = 4.0

## ⚠️⚠️ LA SEULE VITESSE ÉCRITE DU SYSTÈME, et elle ne sert QUE de secours : un projectile dont le clip BOUCLE
## n'a pas de fin, donc son temps de vol ne peut pas être lu sur son animation. Dans tous les autres cas, c'est le
## clip qui décide (voir `lancer`). En pixels par seconde : à 64 px la case, 1400 traverse une case en 45 ms.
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

	# ⭐⭐ ON LA POSE SUR L'ÉCRAN, PAS DANS UN PORTRAIT : un effet déborde du cadre de sa cible, et un parent qui
	# découpe ses enfants le couperait. Elle passe par-dessus tout le reste (rang 100, comme la fiche).
	parent.add_child(animation)
	if animation is CanvasItem:
		(animation as CanvasItem).z_index = 100
	if animation is Node2D:
		# ⭐⭐⭐ L'ÉCHELLE VIENT DE L'ÉCRAN, ET PAS DE L'EFFET (16 déc. 2026, décision de l'auteur : « l'animation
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

	# ⭐⭐ LA VITESSE SE POSE AVANT DE JOUER (voir `_regler_la_vitesse`) : les quatre cas ci-dessous lisent ensuite la
	# durée de l'animation, et c'est `_duree_a_vitesse` qui la rallonge d'autant que le geste est ralenti.
	_regler_la_vitesse(animation, vitesse)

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

	# ⭐⭐⭐ ELLE VIT LE TEMPS DE SON ANIMATION, ET PAS UNE SECONDE DE PLUS : la durée est LUE sur le SpriteFrames
	# (la somme de ses images), pas écrite au jugé. ⚠️ Une animation qui boucle n'a pas de fin : on retombe alors
	# sur DUREE_D_UNE_BOUCLE, sans quoi l'aura ne partirait jamais.
	var arbre := parent.get_tree()
	if arbre != null:
		# ⚠️⚠️ LE TWEEN EST LIÉ À L'ANIMATION (`bind_node`), ET C'EST INDISPENSABLE — c'est la leçon que `lancer`
		# applique déjà à son projectile, et que ce chemin-ci oubliait : un `lambda` qui capture un nœud libéré fait
		# sortir une ERREUR dans la console du joueur MÊME si son corps commence par tester `is_instance_valid`
		# (c'est la CAPTURE qui est invalidée, pas le nœud qu'on lit).
		# ⚠️⚠️ ET LE CAS N'EST PAS THÉORIQUE : un effet libéré avant la fin de sa vie — la fin d'un combat, un écran
		# qui s'en va, un effet retiré par un essai — faisait crier la console. Mesuré le 16 déc. 2026 : quatre
		# « Lambda capture at index 0 was freed » d'un coup, sur deux lancers. Le tween, lui, meurt avec son nœud :
		# le rappel n'est jamais appelé, donc il n'y a rien à crier.
		var vie := arbre.create_tween()
		vie.bind_node(animation)
		vie.tween_interval(duree)
		vie.tween_callback(func() -> void:
			animation.queue_free()
		)
	return animation


## ⭐⭐⭐ UN PROJECTILE QUI PART DU LANCEUR, PUIS L'IMPACT À L'ARRIVÉE (16 déc. 2026, demande de l'auteur :
## « on peut avoir 1 animation de projectile — qui part depuis le lanceur — + 1 animation à l'impact »).
##
## ⭐⭐⭐ LE TRAJET DURE EXACTEMENT LE CLIP DU PROJECTILE, et c'est la règle que l'auteur a demandée : une boule de
## feu (clip court) file et explose, tandis qu'un SOUFFLE (clip long, dont le visuel EST le projectile) prend tout
## son temps pour atteindre sa victime. ⚠️ Aucune vitesse n'est donc écrite nulle part, sauf pour un clip qui
## BOUCLE — il n'a pas de fin, et c'est le seul cas où VITESSE_D_UN_PROJECTILE décide.
##
## ⚠️⚠️ SANS PROJECTILE, L'IMPACT SE JOUE SUR PLACE, au point d'arrivée : c'est ce qui fait qu'un pouvoir qui n'a
## qu'un `effet_visuel` (tous ceux d'aujourd'hui) continue de marcher exactement comme avant.
static func lancer(
	parent: Node,
	projectile: PackedScene,
	impact: PackedScene,
	depuis: Vector2,
	jusqu_a: Vector2,
	echelle: float = 1.0,
	vitesse: float = 1.0,
	orienter_l_impact: bool = true
) -> Node:
	if parent == null:
		return null
	# ⭐⭐ LA DIRECTION DU GESTE EST CALCULÉE ICI, UNE SEULE FOIS, POUR LE PROJECTILE : c'est lui qui part du lanceur
	# et se tourne vers sa cible, donc lui qui dit d'où vient le coup.
	# ⭐⭐⭐ ET L'IMPACT ? C'EST L'APPELANT QUI LE DIT (16 déc. 2026, demande de l'auteur : « En mode tactique appliquer
	# l'animation d'impact sans orientation (laisser l'orientation sur l'animation de projectile) » —
	# `orienter_l_impact` à FAUX pour l'impact d'un POUVOIR, qui n'a pas de geste à montrer : le projectile s'en
	# charge. ⚠️ On le GARDE à vrai pour le COUP D'ARME, et c'est l'auteur qui l'avait demandé le 16 déc. 2026 : une
	# entaille a un sens, elle doit partir du bon côté.
	# ⚠️⚠️ Cet écran est le seul à porter des projectiles : l'écran classique, lui, passe par `jouer` et garde son
	# geste orienté.
	var direction := jusqu_a - depuis
	var direction_de_l_impact := direction if orienter_l_impact else Vector2.ZERO
	# ⚠️ Rien à faire voyager (ou scène vide) : l'impact se pose là où il doit tomber.
	var vol: Node = projectile.instantiate() if projectile != null else null
	if vol == null:
		return _poser_l_impact(parent, impact, jusqu_a, direction_de_l_impact, echelle, vitesse)

	parent.add_child(vol)
	if vol is CanvasItem:
		(vol as CanvasItem).z_index = 100
	if vol is Node2D:
		var corps := vol as Node2D
		if not is_equal_approx(echelle, 1.0):
			corps.scale *= Vector2(echelle, echelle)
		corps.global_position = depuis
		# ⭐ MÊME CONVENTION QUE PARTOUT : la scène porte sa direction naturelle (droite = 0) et on AJOUTE l'angle
		# du trajet. Un projectile dessiné vers le haut n'a donc rien à écrire dans les données de l'auteur.
		if not direction.is_zero_approx():
			corps.rotation += direction.angle()

	# ⭐⭐⭐ LE TEMPS DE VOL EST LA DURÉE DU CLIP, lue sur le SpriteFrames (la même lecture que partout ailleurs).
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

	# ⭐⭐ LA VITESSE DU VOL EST CELLE DE L'ÉCRAN (voir `jouer`) : le projectile joue son clip RALENTI (posé ici sur
	# ses images) ET vole exactement le temps que ce clip dure, donc il ne se fige jamais en route — c'est la même
	# lecture d'une seule durée, divisée par le même nombre.
	_regler_la_vitesse(vol, vitesse)
	duree = _duree_a_vitesse(duree, vitesse)

	var arbre := parent.get_tree()
	if arbre == null:
		return vol
	# ⚠️ UN CLIP QUI BOUCLE N'A PAS DE FIN : DUREE_D_UNE_BOUCLE veut dire « il ne finira pas tout seul », donc
	# pour lui seul c'est la distance qui décide du temps de vol. ⚠️ Le projeté rapide se divise ici AUSSI : sinon un
	# projectile ralenti arriverait à la vitesse d'avant, mais après avoir clignoté sur place.
	if is_equal_approx(duree, DUREE_D_UNE_BOUCLE):
		duree = maxf(direction.length() / (VITESSE_D_UN_PROJECTILE * maxf(vitesse, 0.05)), 0.05)

	# ⚠️⚠️ LE TWEEN EST LIÉ AU PROJECTILE (`bind_node`), ET C'EST INDISPENSABLE : s'il meurt, le vol s'arrête avec
	# lui et le rappel n'est JAMAIS appelé. Ce n'est pas une précaution de confort : un `lambda` qui capture un
	# nœud libéré fait sortir une ERREUR dans la console du joueur (« Lambda capture at index 0 was freed »), même
	# si le corps du rappel commence par tester `is_instance_valid` — c'est la CAPTURE qui est invalidée, pas le
	# nœud qu'on lit. L'essai a vu cette erreur, et c'est exactement ce qui arrive quand un combat se termine
	# pendant qu'un projectile est en vol : l'écran s'en va, l'effet avec, et le vol mourait en criant.
	var arrivee := arbre.create_tween().bind_node(vol)
	arrivee.tween_property(vol, "global_position", jusqu_a, duree)
	# ⭐ L'IMPACT TOMBE QUAND LE PROJECTILE ARRIVE, et le projectile disparaît avec lui : c'est le même geste, à la
	# suite l'un de l'autre. ⚠️ `is_instance_valid` parce qu'un combat peut se terminer pendant le vol (l'écran
	# s'en va, l'effet avec) — un callback qui touche un nœud libéré ferait une erreur à l'écran du joueur.
	arrivee.finished.connect(func() -> void:
		if is_instance_valid(vol):
			vol.queue_free()
		# ⚠️⚠️ ET L'ÉCRAN AUSSI PEUT AVOIR DISPARU : un combat se termine souvent pendant le vol (le dernier
		# ennemi tombe, l'écran s'en va, l'effet avec). Un Tween vit dans l'arbre, pas dans le nœud : il finit sa
		# course et rappellerait une porte sur un parent libéré. Le test a vu ce cas.
		if is_instance_valid(parent):
			# ⚠️ MÊME RÈGLE QUE SANS PROJECTILE (voir `orienter_l_impact` en tête de `lancer`).
			_poser_l_impact(parent, impact, jusqu_a, direction_de_l_impact, echelle, vitesse)
	)
	return vol


## ⭐⭐⭐ L'IMPACT SE TOURNE COMME LE PROJECTILE (16 déc. 2026, demande de l'auteur : « l'animation d'impact ne
## s'oriente plus dans le sens de l'attaque, il faudrait l'orienter de la même façon que le projectile — la plupart
## des impacts sont symétriques, mais ce n'est pas toujours le cas »). ⚠️ C'est vrai : un éclat de glace ou un
## souffle ont un sens, une explosion n'en a pas — et la convention du projet est de TOUJOURS transmettre la
## direction, en laissant la scène symétrique s'en moquer toute seule.
##
## ⚠️⚠️ UN SEUL ENDROIT, PARCE QU'IL Y A DEUX CHEMINS VERS L'IMPACT : celui d'un pouvoir SANS projectile (l'impact
## se pose tout de suite) et celui d'un projectile QUI VIENT D'ARRIVER. Les deux passaient `Vector2.ZERO`, donc
## l'impact restait droit vers la droite quoi qu'il arrive — mesuré par l'essai avant correction : rotation 0,0 au
## lieu de -0,559. Les deux appellent maintenant ce seul endroit.
static func _poser_l_impact(
	parent: Node, impact: PackedScene, ou: Vector2, direction: Vector2, echelle: float, vitesse: float
) -> Node:
	return jouer(parent, impact, ou, direction, echelle, vitesse)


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


## ⭐⭐ LA VITESSE D'UN EFFET SE POSE SUR LE NŒUD QUI SAIT JOUER, QUEL QU'IL SOIT — un seul endroit, parce que ce
## projet en connaît quatre (les images d'un AnimatedSprite2D, un AnimationPlayer, et les deux sortes de particules).
## ⚠️ ON MULTIPLIE, comme l'échelle : une scène qui porterait déjà sa propre vitesse garde la sienne, et l'appelant
## normal (1.0) ne touche à RIEN du tout — c'est ce qui laisse le combat classique exactement comme il était.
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


## ⭐⭐⭐ LA VITESSE ET LA DURÉE D'UNE ANIMATION, OUVERTES À L'AUTRE ÉCRAN (17 déc. 2026, demande de l'auteur :
## « allonger un peu les animations (elles le sont déjà en tactique je crois) »).
##
## ⚠️⚠️ LE COMBAT CLASSIQUE POSE SES EFFETS LUI-MÊME (voir combat.gd, `jouer_une_animation`) : il lui faut donc la
## MÊME règle que le plateau, et pas une réécrite. Ces deux passages publics SONT cette règle — le ralentissement
## d'une animation, et l'allongement de sa durée qui va avec (« un effet ralenti vit exactement le temps de son
## geste — ni plus, ni moins »).
static func regler_la_vitesse(animation: Node, vitesse: float) -> void:
	_regler_la_vitesse(animation, vitesse)


static func duree_a_vitesse(duree: float, vitesse: float) -> float:
	return _duree_a_vitesse(duree, vitesse)


## ⭐⭐ LA DURÉE D'UNE ANIMATION RALENTIE : jouée à `vitesse`, la même animation dure `durée / vitesse`. C'est ce qui
## fait qu'un effet ralenti vit exactement le temps de son geste — ni plus (il traînerait à l'écran), ni moins (il
## disparaîtrait au milieu).
##
## ⚠️⚠️ LA DURÉE DE REPLI D'UNE ANIMATION QUI BOUCLE NE SE RALENTIT PAS : DUREE_D_UNE_BOUCLE ne dit pas la longueur
## d'un clip, elle dit « au bout de quatre secondes on la retire » — c'est une décision, pas une animation. La
## diviser allongerait la vie d'une aura sans rien ralentir du tout.
static func _duree_a_vitesse(duree: float, vitesse: float) -> float:
	if is_equal_approx(vitesse, 1.0) or is_equal_approx(duree, DUREE_D_UNE_BOUCLE):
		return duree
	return duree / maxf(vitesse, 0.05)
