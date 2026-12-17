class_name AnimationsDeCreature
extends RefCounted

## ⭐⭐⭐ QUELLE ANIMATION JOUER POUR UNE CRÉATURE (17 déc. 2026, demande de l'auteur : « je pensais que ça avait
## été branché quand les animations (le champ) avait été créé… » — le champ existait depuis le 16, rien ne le
## lisait).
##
## Ce fichier est la RÈGLE, et rien d'autre : il ne connaît aucun écran, ne crée aucun nœud, ne mesure aucun
## rectangle. Les deux écrans — le plateau (`combat_tactical.gd`) et le combat classique (`combat.gd`) — lui
## demandent seulement DEUX choses : quelle série appartient à cette créature ici, et quel CLIP jouer pour un état.
## C'est ce qui fait qu'une créature s'anime de la même façon des deux côtés, au lieu de deux ressemblances.
##
## ⚠️⚠️ LES DEUX SÉRIES NE SE REMPLACENT PAS (`serie_de`) : celle du plateau est vue de dessus, celle de l'écran
## classique de profil — jouer l'une sur l'autre serait un mensonge, exactement comme pour les sprites. Contrairement
## aux sprites, il n'y a donc AUCUN repli d'une série vers l'autre : une créature qui n'a que sa série tactique
## reste immobile en combat classique, et inversement.

## ==============================================================================
## LES FAMILLES D'ÉTATS : un nom anglais, ses synonymes français, et les variantes libres
## ==============================================================================

## ⭐⭐ LES ÉTATS SE CHERCHENT PAR LEUR NOM, avec tolérance (la règle écrite sur `FicheEntite.animations_tactiques`,
## et c'est ici qu'elle vit désormais). Chaque famille accepte les synonymes français de l'auteur :
##   • `idle` — se tenir là : `idle` / `repos`
##   • `walk` — avancer : `walk` / `marche`
##   • `attack` — frapper : `attack` / `attaque`
##   • `hurt` — encaisser : `hurt` / `touche` / `blesse`
##   • `cast` — lancer un pouvoir : `cast` / `incantation` / `sort`
##   • `die` — tomber : `die` / `mort` / `dead`
##
## ⚠️ LE PREMIER SYNONYME EST LE NOM DE BASE, celui qui passe avant tout : un clip nommé exactement `hurt` gagne
## sur `blesse`, et `idle` sur `repos`.
##
## ⭐⭐ ET L'ÉTAT SE DIT DANS LES DEUX LANGUES : demander `walk` ou `marche` cherche la MÊME famille (`_souhaits_de`),
## comme `idle` et `repos`. L'auteur écrit en français ; l'écran, lui, passe les noms anglais.
const FAMILLES: Dictionary = {
	&"idle": [&"idle", &"repos"],
	&"walk": [&"walk", &"marche"],
	&"attack": [&"attack", &"attaque"],
	&"hurt": [&"hurt", &"touche", &"blesse"],
	&"cast": [&"cast", &"incantation", &"sort"],
	&"die": [&"die", &"mort", &"dead"],
}

## L'ÉTAT OÙ UNE CRÉATURE REVIENT D'ELLE-MÊME : ce que les deux écrans rejouent quand un geste est terminé.
const REPOS: StringName = &"idle"

## LES ÉTATS QUI RETOMBENT AU REPOS une fois leur clip fini — un coup porté, un coup encaissé, un sort lancé : la
## créature ne reste pas figée dans sa posture. ⭐ `die` n'en est PAS (un mort reste tombé), et `walk` non plus (c'est
## la fin du trajet qui le ramène au repos, pas la fin du clip).
const ETATS_PASSAGERS: Array[StringName] = [&"attack", &"hurt", &"cast"]


## ==============================================================================
## CE QUE LA CRÉATURE APPORTE, ET OÙ
## ==============================================================================

## LA SÉRIE DE CETTE CRÉATURE POUR CET ÉCRAN-CI. `tactique` = vrai pour le plateau (vue de dessus), faux pour
## l'écran classique (vue de profil). Rend null quand la créature n'en a pas — et l'écran dessine alors une image
## fixe, comme avant.
static func serie_de(fiche: FicheEntite, tactique: bool) -> SpriteFrames:
	if fiche == null:
		return null
	return fiche.get_animations_tactiques() if tactique else fiche.get_animations_classiques()


## ⭐⭐ L'IMAGE QU'UN NŒUD MONTRE EN CE MOMENT, qu'il soit animé ou non : c'est elle qui donne la taille à laquelle
## poser un sprite (les deux écrans ajustent leur échelle dessus). Rend null quand il n'y a rien à montrer.
##
## ⚠️ Pour un `AnimatedSprite2D`, c'est la texture de la PREMIÈRE IMAGE DU CLIP EN COURS : deux clips d'une même
## série n'ont pas forcément la même taille, et c'est donc à chaque changement d'état que l'échelle se recalcule.
static func image_courante(sprite: Node2D) -> Texture2D:
	if sprite == null:
		return null
	if sprite is AnimatedSprite2D:
		var anime := sprite as AnimatedSprite2D
		if anime.sprite_frames == null or anime.animation == &"":
			return null
		if not anime.sprite_frames.has_animation(anime.animation):
			return null
		return anime.sprite_frames.get_frame_texture(anime.animation, 0)
	if sprite is Sprite2D:
		return (sprite as Sprite2D).texture
	return null


## ==============================================================================
## LE CHOIX DU CLIP
## ==============================================================================

## ⭐⭐⭐ QUEL CLIP JOUER POUR CET ÉTAT, dans cette série — les trois marches de la règle, dans l'ordre :
##   1. le NOM DE BASE, exactement (`hurt`, puis `touche`, puis `blesse`) — un clip précis a la priorité ;
##   2. sinon N'IMPORTE QUELLE VARIANTE de la famille, TIRÉE AU HASARD À CHAQUE FOIS (`attack2`, `attack3`,
##      `attack_griffes`…) : trois attaques déclarées font trois coups différents, sans une ligne à écrire ;
##   3. sinon LE REPOS de la série quand elle en a un (voir plus bas), puis LA PREMIÈRE ANIMATION : une créature à
##      un seul clip s'anime quand même.
##
## Rend `&""` quand il n'y a rien à jouer (série nulle ou vide) — et l'appelant laisse alors son image tranquille.
## ⚠️ `rng` n'existe que pour rendre un tirage REPRODUCTIBLE dans un test : en jeu, on ne le passe pas.
static func nom_de(serie: SpriteFrames, etat: StringName, rng: RandomNumberGenerator = null) -> StringName:
	if serie == null:
		return &""
	# ⚠️⚠️ UNE ANIMATION SANS AUCUNE IMAGE NE COMPTE PAS — et il y en a TOUJOURS une : un `SpriteFrames` neuf
	# arrive avec une animation « default » VIDE (mesuré, et c'est déjà le piège noté par Tests/test_vitesse_des_
	# effets.gd). Sans ce filtre, une série à moitié réglée ferait « jouer » le vide au lieu du seul clip réglé.
	var noms: Array[String] = []
	for animation in serie.get_animation_names():
		if serie.get_frame_count(animation) > 0:
			noms.append(animation)
	if noms.is_empty():
		return &""

	var souhaits: Array = _souhaits_de(etat)
	# 1. LE NOM DE BASE (et ses synonymes), au mot près.
	for souhait in souhaits:
		if noms.has(String(souhait)):
			return StringName(souhait)

	# 2. LES VARIANTES DE LA FAMILLE, tirées au hasard — `attack2` commence par `attack`, `marche_lente` par
	# `marche`. ⚠️ Un nom qui EST déjà le synonyme exact a été rendu plus haut : il ne peut pas se retrouver ici.
	var variantes: Array[StringName] = []
	for nom in noms:
		for souhait in souhaits:
			if nom.begins_with(String(souhait)):
				variantes.append(StringName(nom))
				break
	if not variantes.is_empty():
		# ⚠️ Le tirage ne consomme le hasard GLOBAL que lorsqu'aucun `rng` n'est fourni : un test qui passe le sien
		# ne doit pas déranger la suite du jeu.
		var tirage: int = randi_range(0, variantes.size() - 1) if rng == null else rng.randi_range(0, variantes.size() - 1)
		return variantes[tirage]

	# 3. LE REPOS DE LA SÉRIE, puis LA PREMIÈRE ANIMATION : une créature à un seul clip s'anime quand même.
	# ⭐⭐ LE REPOS PASSE AVANT (17 déc. 2026) : « la première animation de la série » ne veut PAS dire la première du
	# fichier — cette API rend les noms TRIÉS (mesuré sur la planche d'Alys : dos, face, idle, walk), donc l'ordre du
	# .tres est perdu et c'était le classement alphabétique qui décidait de la pose. Un personnage qui n'a qu'un
	# cycle de marche montrait alors sa MARCHE ARRIÈRE pour frapper ou mourir ; il montre sa pose de repos.
	if etat != REPOS:
		for souhait in FAMILLES[REPOS]:
			if noms.has(String(souhait)):
				return StringName(souhait)
	return StringName(noms[0])


## ⭐⭐⭐ LE NOM DE BASE D'UN ÉTAT, QUEL QUE SOIT LE MOT EMPLOYÉ : `FAMILLES` est rangé PAR FAMILLE (« idle »,
## « walk »…), et tout le monde n'appelle pas un état par son nom anglais — l'auteur, lui, écrit « marche ».
##
## ⚠️⚠️ SANS CETTE TABLE, DEMANDER « repos » OU « marche » NE TROUVAIT RIEN : le moteur retombait alors sur la
## première animation de la série, c'est-à-dire sur n'importe quoi (mesuré : la marche arrière pour un `die`).
static func _souhaits_de(etat: StringName) -> Array:
	for famille in FAMILLES:
		if (FAMILLES[famille] as Array).has(etat):
			return FAMILLES[famille]
	return [etat]


## ⭐⭐ METTRE UN NŒUD DANS CET ÉTAT, et dire si on l'a fait. Rend `false` quand il n'y a rien à jouer (série absente,
## ou état introuvable ET série vide) — l'appelant n'a alors rien à ajuster.
##
## ⚠️⚠️ UNE ANIMATION DÉJÀ EN COURS N'EST PAS RELANCÉE : c'est ce qui permet d'encaisser deux coups de suite sans
## que le clip de douleur reparte de zéro, et de reposer `idle` à chaque rafraîchissement sans que la créature
## sursaute. C'est l'appelant qui décide du CHANGEMENT d'état ; ici, on ne fait que le tenir.
static func jouer_sur(sprite: AnimatedSprite2D, etat: StringName, rng: RandomNumberGenerator = null) -> bool:
	if sprite == null or sprite.sprite_frames == null:
		return false
	var nom := nom_de(sprite.sprite_frames, etat, rng)
	if nom == &"":
		return false
	if sprite.animation == nom and sprite.is_playing():
		return false
	sprite.play(nom)
	return true


## CET ÉTAT RETOMBE-T-IL AU REPOS tout seul, une fois son clip fini ? (voir `ETATS_PASSAGERS`)
static func est_passager(etat: StringName) -> bool:
	return ETATS_PASSAGERS.has(etat)
