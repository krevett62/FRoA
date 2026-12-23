extends Node

## LES IMAGES D'UNE CRÉATURE EN COMBAT (17 déc. 2026, standardisation demandée par l'auteur : « j'aimerais
## qu'on standardise tout ça »).
##
## La fiche porte TROIS images et DEUX jeux d'animations, et ce qui les sépare est le MODE :
##   • `icon`            — le portrait, le seul qu'on voie PARTOUT AILLEURS (vignettes, fiche, listes) ;
##   • `sprite`          — le sprite de l'écran CLASSIQUE ;
##   • `sprite_tactique` — le sprite du PLATEAU ;
##   • `animations` / `animations_tactiques` — une série par mode, de même.
##
## ⭐ LES REPLIS, dans cet ordre, et c'est la FICHE qui les tient (`get_sprite_classique()`,
## `get_sprite_tactique()` — `ReglesTactiques.image_de()` ne fait que relayer la seconde) :
##   • tactique  : `sprite_tactique` → `sprite` → portrait ;
##   • classique : `sprite` → portrait.
##
## ⚠️⚠️ LE SENS DU REPLI EST CE QUE CE TEST VERROUILLE, et non une couleur d'image : le tactique se rabat sur
## le classique, JAMAIS l'inverse (une vue de dessus posée de profil serait un mensonge), et la fin de chaîne
## est nulle quand la fiche n'a rien — un écran affiche alors son vide.
## ⚠️⚠️ LES DEUX SÉRIES D'ANIMATIONS, ELLES, NE SE REMPLACENT PAS : chacune rend son champ, jamais l'autre.
## Le test le dit aussi, pour qu'un repli ajouté par distraction le fasse rougir plutôt que de passer.
## ⚠️ AUCUNE VALEUR DU JEU N'EST RECOPIÉE : les images de l'essai sont fabriquées ici, et chaque attendue
## découle de la chaîne écrite ci-dessus — pas d'un fichier, pas d'un catalogue.

var echecs: Array[String] = []

## ⭐ LA VIGNETTE D'UN PERSONNAGE (le bandeau du donjon ET les portraits du combat) : la MÊME scène sert aux deux,
## et c'est l'appelant qui dit où il se trouve — c'est donc elle qu'on éprouve pour la règle « en combat / ailleurs ».
const CHEMIN_CARTE: String = "res://Scenes/Hub/herobattlecard.tscn"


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


func _creature(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche


func _image(couleur: Color) -> ImageTexture:
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(couleur)
	return ImageTexture.create_from_image(image)


## Une série de l'essai : les clips demandés, une image unie de `cote` pixels chacun.
## ⚠️ Un `SpriteFrames` neuf porte déjà une animation « default » VIDE : on la retire, sinon « la première
## animation de la série » serait la sienne (voir Tests/test_animations_des_creatures.gd).
func _une_serie(clips: Array[StringName], cote: int = 32) -> SpriteFrames:
	var serie := SpriteFrames.new()
	serie.remove_animation(&"default")
	for clip in clips:
		serie.add_animation(clip)
		serie.add_frame(clip, _image_de_taille(cote))
	return serie


func _image_de_taille(cote: int) -> ImageTexture:
	var image := Image.create_empty(cote, cote, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.8, 0.3, 0.3, 1.0))
	return ImageTexture.create_from_image(image)


## ⚠️⚠️ UNE IMAGE À LA TAILLE DE RÉFÉRENCE (22 déc. 2026) : depuis que l'échelle d'un combattant se calcule sur une
## FENÊTRE DE RÉFÉRENCE (`GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS`) et non plus sur la sienne, une image ne
## remplit sa place QUE si elle a cette taille-là. Les essais de géométrie — « l'image se pose juste au-dessus des
## barres » — ont donc besoin d'une image qui REMPLIT : avec un timbre-poste, ils mesureraient le vide et ne diraient
## plus rien de la règle qu'ils protègent.
## ⚠️⚠️ ET ELLE POSE SES PIEDS À LA PLACE DE LA CLASSE DE RÉFÉRENCE (22 déc. 2026) : depuis que la vignette aligne
## l'ANCRAGE du Warrior et non plus le centre de chaque fenêtre (voir `GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE`),
## une image pleine serait décalée de 7 px en largeur et 39,5 en hauteur — elle n'a ni corps ni pieds à ces places-là.
## L'essai est donc un bloc dont le CENTRE tombe là où tombe le corps du Warrior ET dont le BAS tombe sur sa ligne de
## pieds : la mesure de cette image vaut alors EXACTEMENT la référence, et elle garde la place de tout le monde.
func _image_de_reference(couleur: Color = Color(0.8, 0.3, 0.3, 1.0)) -> ImageTexture:
	var taille: Vector2 = GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS
	var image := Image.create_empty(int(taille.x), int(taille.y), false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var centre := taille.x * 0.5 - GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE.x
	var ligne_des_pieds := taille.y * 0.5 - GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE.y
	var demi := Vector2i(10, 20)
	# ⚠️ LE BAS DU BLOC EST LA DERNIÈRE LIGNE OPAQUE (`ligne_des_pieds - 1`), parce que la porte de mesure compte le BORD
	# de cette ligne : c'est ce bord qui touche le sol, pas son premier pixel.
	for x in range(int(centre) - demi.x, int(centre) + demi.x):
		for y in range(int(ligne_des_pieds) - demi.y * 2, int(ligne_des_pieds)):
			image.set_pixel(x, y, couleur)
	return ImageTexture.create_from_image(image)


## LA DEMI-HAUTEUR DE CE QUE MONTRE UNE IMAGE DE VIGNETTE (22 déc. 2026) : celle de sa texture, qu'elle soit fixe ou
## animée, et 2 px par défaut quand il n'y a rien à mesurer (une vignette vide : l'essai ne doit pas se taire pour ça).
func _demi_hauteur_de_l_image(image: Node2D) -> float:
	var texture: Texture2D = null
	if image is Sprite2D:
		texture = (image as Sprite2D).texture
	elif image is AnimatedSprite2D:
		var anime := image as AnimatedSprite2D
		if anime.sprite_frames != null:
			texture = anime.sprite_frames.get_frame_texture(anime.animation, anime.frame)
	if texture == null:
		return 2.0
	# ⭐⭐⭐⭐⭐ ON MESURE LE DESSIN, PAS LE CANEVAS (24 déc. 2026, décision de l'auteur : « tu fais deux modes d'affichage
	# dans l'appel de la battleherocard … tu mets à jour tes tests »). Depuis que le mode STANDARD tient le DESSIN du sprite
	# dans sa place — et non la fenêtre de sa planche, qui est plus large que lui (voir
	# `AnimationsDeCreature.boite_du_dessin`) —, un essai qui mesurerait la fenêtre mesurerait les MARGES TRANSPARENTES,
	# c'est-à-dire le vide laissé autour du personnage. ⚠️ Un dessin qui remplit sa fenêtre donne exactement la même
	# valeur qu'avant : cette mesure ne change rien pour les images serrées, elle répare les autres.
	var dessin := texture.get_image()
	if dessin != null:
		var utilisee := dessin.get_used_rect()
		if utilisee.size.y > 0:
			return float(utilisee.size.y) * 0.5
	return texture.get_size().y * 0.5


## ==============================================================================
## L'ÉCRAN CLASSIQUE : sprite, puis portrait — et jamais la vue de dessus
## ==============================================================================

func test_le_sprite_classique_et_ses_replis() -> void:
	var nom := "Le combat classique : le sprite d'abord, le portrait en dernier recours"
	_debut(nom)

	var portrait := _image(Color.BLUE)
	var sprite := _image(Color.RED)
	var vue_de_dessus := _image(Color.GREEN)

	var nue := _creature("Nue")
	_egal(nue.get_sprite_classique(), null, "Sans sprite ni portrait, il n'y a rien à poser")

	var sans_sprite := _creature("Sans sprite")
	sans_sprite.icon = portrait
	_egal(
		sans_sprite.get_sprite_classique(),
		portrait,
		"Le portrait prend le relais quand la créature n'a pas de sprite"
	)

	var monstre := _creature("Monstre")
	monstre.sprite = sprite
	monstre.icon = portrait
	_egal(monstre.get_sprite_classique(), sprite, "Le sprite passe avant le portrait")

	# ⚠️⚠️ C'EST LE CŒUR DE LA STANDARDISATION, et la vérification qui doit rougir si le repli s'inversait un
	# jour : ce qu'on voit de dessus sur la grille n'a rien à faire de profil sur l'écran classique.
	monstre.sprite_tactique = vue_de_dessus
	_egal(
		monstre.get_sprite_classique(),
		sprite,
		"L'écran classique ignore le sprite tactique, même quand il est le seul renseigné"
	)

	# Le cas extrême : une créature qui n'a QUE sa vue de dessus reste vide à l'écran classique.
	var dessus_seul := _creature("Vue de dessus seule")
	dessus_seul.sprite_tactique = vue_de_dessus
	_egal(
		dessus_seul.get_sprite_classique(),
		null,
		"Une créature qui n'a qu'un sprite tactique n'a rien à montrer de profil"
	)

	_fin(nom)


## ==============================================================================
## LE PLATEAU : la vue de dessus, puis le sprite (un MONSTRE seulement), puis le portrait
## ==============================================================================

func test_le_sprite_tactique_et_ses_replis() -> void:
	var nom := "Le combat tactique : la vue de dessus, puis le sprite d'un monstre, puis le portrait"
	_debut(nom)

	var portrait := _image(Color.BLUE)
	var sprite := _image(Color.RED)
	var vue_de_dessus := _image(Color.GREEN)

	var nue := _creature("Nue")
	_egal(nue.get_sprite_tactique(), null, "Sans rien, le plateau n'a rien à poser")

	var sans_sprite := _creature("Sans sprite")
	sans_sprite.icon = portrait
	_egal(
		sans_sprite.get_sprite_tactique(),
		portrait,
		"Le portrait descend jusqu'au plateau quand la créature n'a pas de sprite"
	)

	# Un monstre du classeur n'a qu'un sprite : le même se bat des deux côtés, sans qu'on lui demande rien.
	var monstre := _creature("Monstre")
	monstre.sprite = sprite
	monstre.icon = portrait
	_egal(
		monstre.get_sprite_tactique(),
		sprite,
		"Le sprite classique sert de vue de dessus tant qu'il n'y en a pas d'autre"
	)

	# Et s'il en a une, c'est elle — même quand le portrait et le sprite existent tous les deux.
	monstre.sprite_tactique = vue_de_dessus
	_egal(monstre.get_sprite_tactique(), vue_de_dessus, "La vue de dessus passe avant tout le reste")
	_verifier(monstre.est_un_monstre(), "Un monstre se reconnaît à sa RACE (voir le catalogue)")

	# ⭐⭐⭐ UN PERSONNAGE, LUI, SAUTE LE SPRITE (17 déc. 2026, demande de l'auteur : « en classique les sprites
	# des personnages sont toujours de dos donc pas utilisables en tactique contrairement aux monstres qui sont de
	# face et utilisables »). ⚠️⚠️ L'essai ne recopie pas la règle : il donne au personnage ce qui le distingue
	# dans le CATALOGUE — une race de personnage — et c'est `est_un_monstre()` qui doit répondre, seul.
	var personnage := _creature("Personnage")
	personnage.race = GameConstants.Races.HUMAIN
	personnage.sprite = sprite
	personnage.icon = portrait
	_verifier(not personnage.est_un_monstre(), "Un personnage n'est pas un monstre")
	_egal(
		personnage.get_sprite_tactique(),
		portrait,
		"⭐⭐ Un personnage montre son PORTRAIT sur la grille, jamais son sprite de dos"
	)

	# Et s'il a une vraie vue de dessus — un dessinateur peut lui en faire une — c'est elle, comme pour un monstre.
	personnage.sprite_tactique = vue_de_dessus
	_egal(personnage.get_sprite_tactique(), vue_de_dessus, "…la vue de dessus passant toujours avant tout")

	# ⚠️ ET LE SPRITE CLASSIQUE, LUI, NE CHANGE PAS DE CHAÎNE : le dos reste la bonne image de profil.
	_egal(personnage.get_sprite_classique(), sprite, "⚠️ Le combat classique garde le sprite du personnage")

	# ⚠️ Le portrait ne remonte JAMAIS au-dessus d'un sprite : il n'est que le dernier recours.
	var sans_portrait := _creature("Sans portrait")
	sans_portrait.sprite_tactique = vue_de_dessus
	sans_portrait.sprite = sprite
	_egal(sans_portrait.get_sprite_tactique(), vue_de_dessus, "L'ordre ne dépend pas de ce qui manque ailleurs")

	_fin(nom)


## ==============================================================================
## LES DEUX SÉRIES D'ANIMATIONS, CHACUNE CHEZ ELLE
## ==============================================================================

func test_les_deux_series_d_animations_ne_se_remplacent_pas() -> void:
	var nom := "Chaque mode joue sa propre série d'animations, jamais celle de l'autre"
	_debut(nom)

	var animations := SpriteFrames.new()
	var animations_tactiques := SpriteFrames.new()

	var nue := _creature("Nue")
	_egal(nue.get_animations_classiques(), null, "Sans série déclarée, l'écran classique n'anime rien")
	_egal(nue.get_animations_tactiques(), null, "…et le plateau non plus")

	nue.animations = animations
	_egal(
		nue.get_animations_classiques(),
		animations,
		"La série classique est bien celle que l'écran classique joue"
	)
	_egal(
		nue.get_animations_tactiques(),
		null,
		"⚠️ Une série vue de profil ne se joue PAS sur la grille : elles ne se remplacent pas"
	)

	# Le même verrou dans l'autre sens : la série du plateau n'anime pas l'écran classique.
	var duel := _creature("Duelliste")
	duel.animations_tactiques = animations_tactiques
	_egal(duel.get_animations_tactiques(), animations_tactiques, "Le plateau joue sa série")
	_egal(
		duel.get_animations_classiques(),
		null,
		"⚠️ Une série vue de dessus ne se joue PAS de profil"
	)

	# Les deux ensemble : chacune reste chez elle.
	var complet := _creature("Complet")
	complet.animations = animations
	complet.animations_tactiques = animations_tactiques
	_egal(complet.get_animations_classiques(), animations, "Les deux séries cohabitent, classique")
	_egal(complet.get_animations_tactiques(), animations_tactiques, "…et tactique")

	_fin(nom)


## ==============================================================================
## LE RELAIS DU PLATEAU
## ==============================================================================

func test_l_image_du_plateau_relaie_la_fiche() -> void:
	var nom := "ReglesTactiques.image_de relaie la chaîne de la fiche, sans règle à lui"
	_debut(nom)

	var portrait := _image(Color.BLUE)
	var sprite := _image(Color.RED)
	var vue_de_dessus := _image(Color.GREEN)

	_egal(ReglesTactiques.image_de(null), null, "Une créature nulle ne donne aucune image")

	var nue := _creature("Nue")
	_egal(ReglesTactiques.image_de(nue), null, "Sans rien, le plateau n'a rien à poser")

	# ⭐⭐ LA VÉRIFICATION QUI COMPTE : le relais doit dire EXACTEMENT ce que dit la fiche, sur les trois
	# étages de la chaîne. Une règle recopiée ici finirait par diverger de celle de la fiche.
	var monstre := _creature("Monstre")
	_egal(ReglesTactiques.image_de(monstre), monstre.get_sprite_tactique(), "Étage 1 : rien du tout")

	monstre.icon = portrait
	_egal(ReglesTactiques.image_de(monstre), monstre.get_sprite_tactique(), "Étage 2 : le portrait seul")
	_egal(ReglesTactiques.image_de(monstre), portrait, "…et c'est bien le portrait")

	monstre.sprite = sprite
	_egal(ReglesTactiques.image_de(monstre), monstre.get_sprite_tactique(), "Étage 3 : le portrait + le sprite")
	_egal(ReglesTactiques.image_de(monstre), sprite, "…et c'est bien le sprite")

	monstre.sprite_tactique = vue_de_dessus
	_egal(ReglesTactiques.image_de(monstre), monstre.get_sprite_tactique(), "Étage 4 : tout est renseigné")
	_egal(ReglesTactiques.image_de(monstre), vue_de_dessus, "…et c'est bien la vue de dessus")

	_fin(nom)


## ==============================================================================
## LA VIGNETTE D'UN HÉROS : LE MODE DÉCIDE DE CE QU'ELLE MONTRE
## ==============================================================================

func test_la_vignette_de_heros_suit_le_mode() -> void:
	var nom := "La vignette d'un héros montre le sprite EN COMBAT, son portrait ailleurs, et sans cadre"
	_debut(nom)

	var carte: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	var vignette := carte.find_child("Portrait", true, false) as TextureRect
	_verifier(vignette != null, "La vignette a bien son image")
	if vignette == null:
		carte.queue_free()
		_fin(nom)
		return

	# ⭐⭐ SANS CADRE (17 déc. 2026, demande de l'auteur : « on peut masquer le cadre / le rendre transparent »). Le
	# cadre venait du THÈME du projet (la case « normal » d'un Button), et il réapparaissait au survol, au clic et
	# au focus — les cinq états doivent donc être vides. ⚠️ La vignette reste un BOUTON (le ciblage du combat la
	# clique) : c'est son DESSIN qui disparaît, pas elle.
	for etat in ["normal", "hover", "pressed", "disabled", "focus"]:
		_verifier(
			carte.get_theme_stylebox(etat) is StyleBoxEmpty,
			"⭐ Le cadre est masqué pour l'état « %s »" % etat
		)

	# ⭐⭐⭐ LE NOM ET LA POSITION SE LISENT (17 déc. 2026, demande de l'auteur : « changer la couleur, le blanc se
	# voit plutôt mal ») : la couleur des héros — LA MÊME que les étiquettes du plateau, lue dans GameConstants pour
	# qu'une seule ligne règle les deux écrans — ET un contour sombre, sans lequel un texte clair ne se lit ni sur un
	# portrait ni sur la pierre du décor.
	for etiquette in [
		carte.find_child("LabelNom", true, false) as Label,
		carte.find_child("LabelPos", true, false) as Label,
	]:
		_verifier(etiquette != null, "Le nom et la position existent")
		if etiquette == null:
			continue
		_egal(
			etiquette.get_theme_color("font_color"),
			GameConstants.COULEUR_ETIQUETTE_HEROS,
			"⭐ « %s » porte la couleur des héros lue dans GameConstants" % etiquette.name
		)
		_verifier(
			etiquette.get_theme_constant("outline_size") > 0,
			"…et un contour, sans lequel il ne se lirait pas sur le décor"
		)

	var portrait := _image(Color.BLUE)
	var sprite := _image(Color.RED)

	# ⭐⭐ LE CAS DE L'AUTEUR, mot pour mot : « j'ai mis un sprite à chaz ». Sa fiche porte les DEUX images, et
	# c'est le combat qui doit montrer le sprite — dans cet écran, la vignette EST l'image du personnage.
	var heros := _creature("Chaz")
	heros.icon = portrait
	heros.sprite = sprite

	carte.actualiser(heros, 1, true)
	_egal(_texture_montree(carte), sprite, "⭐ EN COMBAT, la vignette montre le SPRITE du personnage")

	carte.actualiser(heros, 1, false)
	_egal(_texture_montree(carte), portrait, "…et PARTOUT AILLEURS (le bandeau du donjon), son portrait")

	# ⚠️ LE DÉFAUT EST LE PORTRAIT : c'est ce qui garantit qu'un appelant qui se tait — le donjon, la taverne —
	# ne se mette jamais à montrer un sprite de combat sans le vouloir.
	carte.actualiser(heros, 1)
	_egal(_texture_montree(carte), portrait, "⚠️ Un appelant qui ne dit rien obtient le portrait, pas le sprite")

	# Sans sprite, les deux modes disent la même chose : le portrait.
	var sans_sprite := _creature("Sans sprite")
	sans_sprite.icon = portrait
	carte.actualiser(sans_sprite, 1, true)
	_egal(_texture_montree(carte), portrait, "Un personnage sans sprite montre son portrait, même en combat")

	carte.queue_free()
	await get_tree().process_frame
	_fin(nom)


func test_la_vignette_de_heros_s_anime_en_combat() -> void:
	var nom := "Une vignette qui apporte une série s'anime en combat, et jamais ailleurs"
	_debut(nom)

	var carte: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	var vignette := carte.find_child("Portrait", true, false) as TextureRect
	var portrait := _image(Color.BLUE)

	var heros := _creature("Chaz")
	heros.icon = portrait
	heros.sprite = _image(Color.RED)
	heros.animations = _une_serie([&"idle", &"attack"])

	carte.actualiser(heros, 1, true)
	# ⚠️ UNE IMAGE, LE TEMPS QUE LE CONTENEUR LAISSE À LA VIGNETTE SA TAILLE : c'est elle qui donne l'échelle à
	# l'image (voir HeroBattleCard._placer_l_image), et un Control n'a pas de taille avant la pose.
	await get_tree().process_frame

	var anime := carte.find_child("ImagePerso", true, false) as AnimatedSprite2D
	_verifier(anime != null, "⭐ Une série, en combat, fait naître une animation sur la vignette")
	if anime == null:
		carte.queue_free()
		_fin(nom)
		return

	_verifier(anime.visible, "Elle se montre")
	_egal(anime.animation, &"idle", "Elle commence au repos")
	_verifier(anime.scale.x > 0.0, "…à l'échelle de la vignette (jamais réduite à rien)")
	# ⚠️⚠️ LA VIGNETTE RESTE EN PLACE, SANS SA TEXTURE : on la vide, on ne la cache JAMAIS (un Control caché ne
	# réserve plus rien dans son conteneur, et la vignette se réduirait à ses marges).
	_egal(vignette.texture, null, "La vignette rend sa texture à l'image")
	_verifier(vignette.visible, "⚠️ …mais elle reste visible : c'est elle qui garde sa place")

	# Le geste du combat (voir Combat._animer_l_entite, qui trouve la vignette d'un héros comme celle d'un groupe).
	carte.animer(&"attack")
	_egal(anime.animation, &"attack", "Une attaque demandée par le combat se joue")

	# ⚠️ HORS COMBAT, RIEN NE SE JOUE : le bandeau du donjon montre le portrait, et une série n'y a rien à faire.
	# ⚠️ LA VIGNETTE CHANGE ALORS DE NŒUD — une série hors combat n'existe pas (voir
	# `HeroBattleCard._accorder_l_image`) : l'image redevient fixe, et c'est le portrait.
	carte.actualiser(heros, 1, false)
	_egal(_texture_montree(carte), portrait, "⚠️ HORS COMBAT, l'animation s'efface et le portrait revient")
	_verifier(
		not (carte.find_child("ImagePerso", true, false) is AnimatedSprite2D),
		"…et l'image de la vignette n'est plus animée du tout"
	)

	carte.queue_free()
	await get_tree().process_frame
	_fin(nom)


## ==============================================================================
## ET ELLE SE POSE AU-DESSUS DES BARRES, CENTRÉE
## ==============================================================================

func test_l_image_de_la_vignette_se_pose_au_dessus_des_barres() -> void:
	var nom := "L'image d'une vignette se pose juste au-dessus des barres, et centrée"
	_debut(nom)

	# 17 déc. 2026, deux demandes de l'auteur : « relever le sprite/cadre juste au-dessus des barres » et « tout bien
	# recentrer (il y a toujours eu ce décalage même avec les portraits) ».
	var carte: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	var vignette := carte.find_child("Portrait", true, false) as TextureRect
	var barre_pv := carte.find_child("BarPV", true, false) as TextureProgressBar
	_verifier(vignette != null and barre_pv != null, "La vignette et sa barre de PV existent")
	if vignette == null or barre_pv == null:
		carte.queue_free()
		_fin(nom)
		return

	var heros := _creature("Chaz")
	heros.icon = _image(Color.BLUE)
	# ⚠️⚠️ À LA TAILLE DE RÉFÉRENCE, ET PAS 4 x 4 : c'est la seule façon qu'une image REMPLISSE sa place depuis que
	# l'échelle d'un combattant se calcule sur la fenêtre de référence (voir `_image_de_reference`). Avec un
	# timbre-poste, cet essai mesurerait le vide laissé au-dessus des barres au lieu de la règle qu'il protège.
	heros.sprite = _image_de_reference(Color.RED)
	carte.actualiser(heros, 1, true)
	# ⚠️ DEUX IMAGES, LE TEMPS QUE LE CONTENEUR DONNE LEUR TAILLE À LA VIGNETTE ET À SES BARRES : c'est d'elles que
	# se déduit la place de l'image (voir HeroBattleCard._place_de_l_image).
	await get_tree().process_frame
	await get_tree().process_frame

	var image := carte.find_child("ImagePerso", true, false) as Node2D
	_verifier(image != null, "La vignette a son image")
	if image == null:
		carte.queue_free()
		_fin(nom)
		return

	# ⚠️⚠️ LA VÉRIFICATION QUI COMPTE : le BAS de l'image ne descend pas sur la barre — c'est le défaut de toujours,
	# que l'auteur voyait « même avec les portraits ».
	#
	# ⚠️⚠️ ET LA DEMI-HAUTEUR SE LIT SUR L'IMAGE, ELLE NE SE SUPPOSE PLUS (22 déc. 2026) : cet essai écrivait « les
	# images de l'essai font 4 x 4 pixels : leur demi-hauteur vaut donc 2 x l'échelle ». C'était vrai tant que l'échelle
	# d'un combattant se calculait sur SA fenêtre — n'importe quelle image remplissait alors sa place. ⭐⭐⭐⭐⭐ DEPUIS LE
	# 24 DÉC. 2026, LA RÈGLE DÉPEND DU MODE (voir `HeroBattleCard.MiseEnScene`), et c'est le mode STANDARD que cet essai
	# éprouve : le DESSIN du sprite remplit tout ce qu'il reste entre le nom et les barres, et il se pose dessus
	# (voir `AnimationsDeCreature.boite_du_dessin`). ⚠️ La FENÊTRE DE RÉFÉRENCE n'appartient qu'au mode DUEL — c'est
	# l'autre essai (`test_les_pieds_se_posent_sur_le_meme_sol`) qui se place dans ce mode-là.
	# seule une image à cette taille-là la remplit : la hauteur se mesure donc au lieu de s'écrire.
	var haut_des_barres := barre_pv.global_position.y - vignette.global_position.y
	var demi_hauteur := _demi_hauteur_de_l_image(image)
	var bas_de_l_image := image.position.y + demi_hauteur * image.scale.y
	_verifier(
		bas_de_l_image <= haut_des_barres + 1.0,
		"⭐ L'image s'arrête AU-DESSUS des barres (bas %.1f px, haut des barres à %.1f px)" % [
			bas_de_l_image, haut_des_barres
		]
	)
	# ⭐ ET ELLE DESCEND JUSQU'À LEUR CONTACT, pas plus haut : c'est « juste au-dessus ».
	_verifier(
		bas_de_l_image >= haut_des_barres - 2.0,
		"…et elle les touche presque : c'est JUSTE au-dessus (bas %.1f px, barres à %.1f px)" % [
			bas_de_l_image, haut_des_barres
		]
	)
	# ⭐⭐ RECENTRÉE HORIZONTALEMENT, dans la largeur de la vignette.
	_verifier(
		is_equal_approx(image.position.x, vignette.size.x * 0.5),
		"⭐⭐ L'image est centrée dans la vignette (x %.1f pour un centre à %.1f)" % [
			image.position.x, vignette.size.x * 0.5
		]
	)

	# ⭐⭐ ET LE NOM RESTE AU-DESSUS DU SPRITE (17 déc. 2026 : « mettre le nom #position au dessus du sprite ») :
	# l'image commence SOUS la ligne du nom, elle ne la traverse plus.
	var etiquette_nom := carte.find_child("LabelNom", true, false) as Label
	_verifier(etiquette_nom != null, "La vignette a sa ligne de nom")
	if etiquette_nom != null:
		var bas_du_nom := etiquette_nom.global_position.y + etiquette_nom.size.y - vignette.global_position.y
		var haut_de_l_image := image.position.y - demi_hauteur * image.scale.y
		_verifier(
			haut_de_l_image >= bas_du_nom - 1.0,
			"⭐⭐ Le nom reste AU-DESSUS de l'image (haut de l'image %.1f px, bas du nom %.1f px)" % [
				haut_de_l_image, bas_du_nom
			]
		)

	carte.queue_free()
	await get_tree().process_frame
	_fin(nom)


## ==============================================================================
## ET LE DUEL PEUT LA GROSSIR ET LA RALENTIR
## ==============================================================================

## ⭐⭐⭐ LES DEUX RÉGLAGES DE LA FENÊTRE D'UN DUEL (22 déc. 2026, demandes de l'auteur : « c'est sûr que maintenant
## c'est très petit, peut-on mettre une proportion x2.5 » et « sur un die, ralentir animation + flash »).
##
## ⚠️⚠️ LE GROSSISSEMENT SE POSE APRÈS LE CALCUL, JAMAIS À SA PLACE : la vignette ajuste d'abord l'image à sa place,
## puis la multiplie. C'est ce qui fait qu'une image grossie DÉBORDE de sa vignette au lieu d'y être écrasée — et c'est
## ce mécanisme qu'on éprouve, pas la valeur : celle de l'écran est LUE dans `GameConstants` (jamais recopiée), et
## l'essai se contente de vérifier que le nombre demandé se retrouve dans l'échelle.
## ==============================================================================
## LE CORPS SE POSE AU CENTRE, SUR LES DEUX AXES
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'ANCRAGE D'UN COMBATTANT SE POSE SUR LES DEUX AXES, ET LES PIEDS SUR LE MÊME SOL (22 déc. 2026). Le premier
## correctif — la LARGEUR — est venu d'un retour de l'auteur : « le sprite en combat se retrouve beaucoup trop près de
## l'adversaire ». Le second, le soir même, a changé la HAUTEUR : « il faut que tu alignes les pieds, pas le centre de la
## frame. Tous les sprites sont "posés" sur le même "sol" plat donc ce sont les pieds qui doivent être alignés ».
##
## ⚠️⚠️ CE QU'ON ÉPROUVE, ET POURQUOI ON NE RELIT PAS LA FORMULE DE LA VIGNETTE : une planche de combat FE est une
## FENÊTRE qui contient tout le champ d'action de l'arme — celle du chevalier à la lance fait 267 px de large pour un
## corps de 25 —, donc centrer l'IMAGE ne pose ni le PERSONNAGE ni son SOL. L'essai fabrique deux images dont le corps
## occupe UN COIN OPPOSÉ et vérifie deux choses : celle dont le corps est en haut à gauche se pose PLUS À DROITE et PLUS
## BAS que l'autre, ET leurs DEUX LIGNES DE PIEDS tombent à la même hauteur d'écran — la demande de l'auteur, mot pour
## mot. ⚠️ Aucune constante de la vignette n'est recopiée : les deux mesures viennent des portes du jeu, et le sol est
## déduit de la même façon que la vignette le pose.
func test_les_pieds_se_posent_sur_le_meme_sol() -> void:
	var nom := "L'ancrage se pose sur les deux axes, et les deux pieds sur le même sol"
	_debut(nom)

	var carte_a: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	var carte_b: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte_a)
	add_child(carte_b)
	# ⚠️ DEUX VIGNETTES, ET PAS UNE RÉUTILISÉE : la place de l'image se calcule quand la taille des choses change, et
	# les deux images de l'essai ont EXACTEMENT la même taille — une seule vignette ne se replacerait donc pas.
	var heros_a := _creature("Coin haut-gauche")
	heros_a.sprite = _image_avec_un_corps_dans_le_coin(true)
	carte_a.actualiser(heros_a, 1, true)
	var heros_b := _creature("Coin bas-droite")
	heros_b.sprite = _image_avec_un_corps_dans_le_coin(false)
	carte_b.actualiser(heros_b, 1, true)
	# ⚠️⚠️ L'ESSAI SE PLACE DANS LE MODE QUI PORTE CETTE RÈGLE (24 déc. 2026, décision de l'auteur : « tu fais deux modes
	# d'affichage dans l'appel de la battleherocard … tu mets à jour tes tests »). L'ancrage du corps et des pieds est né
	# de la fenêtre d'un DUEL, où deux combattants de classes différentes se font face : c'est là qu'il doit être éprouvé,
	# et c'est là qu'il s'applique. ⭐ Sur le terrain (mode standard), la figure se pose simplement au centre de la place
	# qui lui reste, posée sur les barres — c'est l'autre essai qui verrouille ce mode-là
	# (`test_l_image_de_la_vignette_se_pose_au_dessus_des_barres`).
	# ⚠️ L'ÉNUMÉRATION SE LIT DANS LE SCRIPT DE LA VIGNETTE : ce fichier d'essai ne voit pas le nom de classe de la
	# carte, et une valeur recopiée en dur (0 ou 1) mentirait à la première réorganisation des modes.
	var duel: Variant = carte_a.get_script().get_script_constant_map()["MiseEnScene"]["DANS_UN_DUEL"]
	carte_a.regler_la_mise_en_scene(duel)
	carte_b.regler_la_mise_en_scene(duel)
	# DEUX IMAGES, LE TEMPS QUE LES CONTENEURS DONNENT LEUR TAILLE AUX VIGNETTES (voir `_place_de_l_image`).
	await get_tree().process_frame
	await get_tree().process_frame

	var image_a := carte_a.find_child("ImagePerso", true, false) as Node2D
	var image_b := carte_b.find_child("ImagePerso", true, false) as Node2D
	_verifier(image_a != null and image_b != null, "Les deux vignettes ont leur image")
	if image_a == null or image_b == null:
		carte_a.queue_free()
		carte_b.queue_free()
		_fin(nom)
		return

	_verifier(
		image_a.position.x - image_b.position.x > 1.0,
		"⭐ La LARGEUR suit le corps : haut-gauche %.1f px contre bas-droite %.1f px" % [
			image_a.position.x, image_b.position.x
		]
	)
	_verifier(
		image_a.position.y - image_b.position.y > 1.0,
		"⭐ Et la HAUTEUR suit les PIEDS : haut-gauche %.1f px contre bas-droite %.1f px" % [
			image_a.position.y, image_b.position.y
		]
	)
	# ⭐⭐⭐⭐⭐ LE SOL, ET C'EST LA VÉRIFICATION QUI MANQUAIT (22 déc. 2026) : les deux images ont leurs pieds à des
	# hauteurs très différentes DANS LEUR FENÊTRE, et la vignette doit les poser sur LA MÊME LIGNE. C'est ici que la
	# première version serait tombée : elle alignait le CENTRE de la silhouette, donc deux figures de tailles différentes
	# posaient leurs pieds à deux hauteurs — ce que l'auteur a vu d'un coup d'œil.
	#
	# ⚠️ LA MESURE DONNE LA DISTANCE DU CENTRE DE LA FENÊTRE AUX PIEDS : la hauteur des pieds à l'écran est donc la
	# position de l'image MOINS cette mesure, multipliée par l'échelle. Aucune constante n'est recopiée.
	var sol_a := image_a.position.y - AnimationsDeCreature.decalage_vertical_des_pieds(image_a) * image_a.scale.y
	var sol_b := image_b.position.y - AnimationsDeCreature.decalage_vertical_des_pieds(image_b) * image_b.scale.y
	_verifier(
		absf(sol_a - sol_b) < 0.01,
		"⭐⭐⭐⭐⭐ LES DEUX PIEDS SONT SUR LE MÊME SOL : %.2f px contre %.2f px" % [sol_a, sol_b]
	)

	carte_a.queue_free()
	carte_b.queue_free()
	await get_tree().process_frame
	_fin(nom)


## ⭐⭐⭐⭐⭐ LA LIGNE DE SOL QU'UNE SÉRIE PORTE (23 déc. 2026, décision de l'auteur). ⚠️⚠️ ELLE EXISTE PARCE QUE LA RÈGLE
## AUTOMATIQUE NE PEUT PAS LA DEVINER : sous les jambes, les pixels sont GRIS SOMBRES dans les deux cas — la hache du
## Warrior qui pend devant ses pieds, les bottes de fer d'un chevalier — et rien ne les sépare. La ligne vit donc avec la
## série (`metadata/ligne_des_pieds`, sauf `GameConstants.LIGNE_DES_PIEDS`) et vaut le nombre de pixels entre les semelles
## et le bas du dessin.
##
## ⚠️ CE QU'ON ÉPROUVE : que la donnée est CRUE quand elle est là, et qu'elle est IGNORÉE quand elle n'y est pas — un
## zéro est une valeur (« les semelles touchent le bas »), pas une absence.
func test_la_ligne_de_sol_dune_serie_est_honoree() -> void:
	var nom := "Une série qui donne sa ligne de sol est crue sur parole"
	_debut(nom)

	var serie := SpriteFrames.new()
	serie.add_animation(&"idle")
	serie.add_frame(&"idle", _image_avec_un_corps_dans_le_coin(false))
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = serie
	add_child(sprite)

	var automatique := AnimationsDeCreature.decalage_vertical_des_pieds(sprite)
	_verifier(
		automatique < 0.0,
		"Sans ligne donnée, la règle automatique mesure le dessin (%0.2f — les pieds sont sous le centre)" % automatique
	)

	# ⚠️ ET LA VALEUR SE RELIT PAR LA PORTE, JAMAIS EN RECOPIANT LA FORMULE : la donnée dit « 12 px entre les semelles et
	# le bas du dessin », donc la mesure doit valoir ce que donne cette phrase.
	serie.set_meta(GameConstants.LIGNE_DES_PIEDS, 12.0)
	var donnee := AnimationsDeCreature.decalage_vertical_des_pieds(sprite)
	var texture := serie.get_frame_texture(&"idle", 0)
	var attendue := texture.get_size().y * 0.5 - (float(texture.get_image().get_used_rect().end.y) - 12.0)
	_verifier(
		absf(donnee - attendue) < 0.01,
		"La ligne donnée (12 px au-dessus du bas du dessin) est honorée : %0.2f, attendu %0.2f" % [donnee, attendue]
	)
	_verifier(
		donnee > automatique,
		"Et elle REMONTE la figure : %0.2f contre %0.2f" % [donnee, automatique]
	)

	sprite.queue_free()
	_fin(nom)


## UNE IMAGE D'ESSAI DONT LE CORPS EST DANS UN COIN : un bloc de 12 x 30 px, et RIEN autour — c'est exactement ce que
## fait une planche de combat, dont la fenêtre est le champ d'action de l'arme.
## ⚠️ ELLE A LA TAILLE DE RÉFÉRENCE (voir `_image_de_reference`) : une image d'une autre taille ne remplirait pas sa
## place, et l'essai mesurerait autre chose que la règle qu'il protège.
func _image_avec_un_corps_dans_le_coin(en_haut_a_gauche: bool) -> ImageTexture:
	var taille: Vector2 = GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS
	var image := Image.create_empty(int(taille.x), int(taille.y), false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var depart := Vector2i(4, 4) if en_haut_a_gauche else Vector2i(int(taille.x) - 16, int(taille.y) - 34)
	for x in range(depart.x, depart.x + 12):
		for y in range(depart.y, depart.y + 30):
			image.set_pixel(x, y, Color(0.9, 0.2, 0.2, 1.0))
	return ImageTexture.create_from_image(image)


func test_le_grossissement_et_le_ralenti_de_l_image() -> void:
	var nom := "La vignette sait grossir son image et la ralentir, et revient à la normale"
	_debut(nom)

	var carte: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	var heros := _creature("Chaz")
	heros.icon = _image(Color.BLUE)
	heros.sprite = _image(Color.RED)
	heros.animations = _une_serie([&"idle", &"attack"])
	carte.actualiser(heros, 1, true)
	# ⚠️ UNE IMAGE, LE TEMPS QUE LA VIGNETTE AIT SA TAILLE : c'est d'elle que se déduit l'échelle ajustée.
	await get_tree().process_frame

	var anime := carte.find_child("ImagePerso", true, false) as AnimatedSprite2D
	_verifier(anime != null, "La vignette a son animation")
	if anime == null:
		carte.queue_free()
		_fin(nom)
		return
	var ajustee := anime.scale.x
	_verifier(ajustee > 0.0, "Son image est ajustée à sa place (%.3f)" % ajustee)
	# ⚠️ SANS DEMANDE, RIEN N'EST RALENTI : la vitesse est celle de la scène, comme partout ailleurs (même porte que
	# les effets, voir Tests/test_vitesse_des_effets.gd).
	_egal(anime.speed_scale, 1.0, "⚠️ Sans demande, la vitesse reste celle de la scène")

	# ⭐ LE GROSSISSEMENT EST UN MULTIPLICATEUR, POSÉ SUR L'ÉCHELLE AJUSTÉE.
	var facteur := GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL
	carte.grossir_l_image(facteur)
	_verifier(
		is_equal_approx(anime.scale.x, ajustee * facteur),
		"⭐ L'image est grossie au-delà de sa place (%.3f -> %.3f, attendu %.3f)" % [
			ajustee, anime.scale.x, ajustee * facteur
		]
	)
	# ⚠️ ET À 1, TOUT REVIENT : c'est la valeur de partout ailleurs — bandeau du donjon, taverne, écran classique.
	carte.grossir_l_image(1.0)
	_verifier(is_equal_approx(anime.scale.x, ajustee), "…et à 1, l'image reprend exactement sa place")

	# ⭐⭐ LE RALENTI D'UN MORT, PUIS LE RETOUR À LA NORMALE : la vignette d'un duel est RÉUTILISÉE d'un coup à
	# l'autre, donc une vitesse qui resterait posée ferait jouer le duel SUIVANT au ralenti.
	carte.regler_la_vitesse_de_l_image(0.5)
	_egal(anime.speed_scale, 0.5, "⭐⭐ Un mort se joue au ralenti")
	# ⚠️⚠️ ET ELLE NE SE CUMULE PAS : c'est le piège de la règle partagée, qui MULTIPLIE (`EffetsVisuels.regler_la_vitesse`).
	# Reposer la même vitesse doit donner la même chose — sans quoi chaque ouverture de la fenêtre remultiplierait la
	# précédente (0,65 puis 0,42 puis 0,27…), et le duel finirait au ralenti sans que rien ne le dise.
	for _i in range(3):
		carte.regler_la_vitesse_de_l_image(GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL)
	_verifier(
		is_equal_approx(anime.speed_scale, GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL),
		"⚠️⚠️ Reposer la même vitesse ne la cumule pas (obtenu : %f, attendu : %f)" % [
			anime.speed_scale, GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL
		]
	)
	carte.actualiser(heros, 1, true)
	await get_tree().process_frame
	_egal(
		anime.speed_scale, 1.0,
		"⚠️⚠️ …et la mise en place suivante repart à vitesse normale : la vignette ne garde pas le ralenti"
	)

	carte.queue_free()
	await get_tree().process_frame
	_fin(nom)


## ==============================================================================
## ET PAS UNE PASTILLE D'ÉTAT NE LA DÉPLACE (22 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT SIGNALÉ PAR L'AUTEUR, MOT POUR MOT : « quand un personnage utilise l'action défense, son animation
## n'est plus alignée, elle part vers le fond de la scène ».
##
## ⚠️⚠️ CE QUI SE PASSAIT, ET C'EST CE QUE CET ESSAI VERROUILLE : le bas de la place de l'image était pris sur ce qui
## est DESSINÉ le plus haut — les barres, ou les PASTILLES quand le personnage portait un état. Mesuré dans la fenêtre
## d'un duel : la place passait de 200x130 à 200x101, l'image MONTRAIT de 14,5 px (90,0 -> 75,5) et RÉTRÉCISSAIT de
## 22 pour cent (échelle 3,218 -> 2,500). Une créature qui se mettait en garde partait donc vers le fond de la scène,
## et elle ne pouvait pas se remettre en place : c'est l'existence de la pastille qui décidait.
##
## ⚠️⚠️ L'ESSAI N'ÉPROUVE PAS L'ÉTAT « DÉFENSE » MAIS LE MÉCANISME : il prend un état FAVORABLE du catalogue PAR SA
## PROPRIÉTÉ (`Statuts.get_positifs` — jamais un identifiant, jamais un fichier : les états de l'auteur évoluent, et
## un essai qui nomme le sien tomberait pour rien), l'applique, et vérifie que la vignette n'a pas bougé d'un pixel.
func test_une_pastille_d_etat_ne_deplace_pas_l_image() -> void:
	var nom := "Une pastille d'état ne déplace et ne rétrécit plus l'image de la vignette"
	_debut(nom)

	var carte: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	var heros := _creature("Chaz")
	heros.icon = _image(Color.BLUE)
	heros.sprite = _image(Color.RED)
	carte.actualiser(heros, 1, true)
	await get_tree().process_frame
	await get_tree().process_frame

	var image := carte.find_child("ImagePerso", true, false) as Node2D
	var pastilles := carte.find_child("HBoxEffets", true, false) as HBoxContainer
	var vignette := carte.find_child("Portrait", true, false) as TextureRect
	var barre_pv := carte.find_child("BarPV", true, false) as TextureProgressBar
	_verifier(
		image != null and pastilles != null and vignette != null and barre_pv != null,
		"La vignette a son image, sa bande de pastilles, sa place et ses barres"
	)
	if image == null or pastilles == null or vignette == null or barre_pv == null:
		carte.queue_free()
		_fin(nom)
		return

	_egal(pastilles.get_child_count(), 0, "Sans état, la bande de pastilles est vide")
	var position_sans_etat := image.position
	var echelle_sans_etat := image.scale

	var favorables := Statuts.get_positifs()
	_verifier(not favorables.is_empty(), "Le catalogue porte au moins un état favorable, pour éprouver la pastille")
	if favorables.is_empty():
		carte.queue_free()
		_fin(nom)
		return
	heros.appliquer_statut(favorables[0].id)
	carte.actualiser(heros, 1, true)
	await get_tree().process_frame
	await get_tree().process_frame

	_verifier(
		pastilles.get_child_count() > 0,
		"⭐ L'état en cours se voit sur la vignette : sa pastille existe bien"
	)
	_verifier(
		image.position.is_equal_approx(position_sans_etat),
		"⭐⭐ L'image ne bouge PAS : elle ne part plus vers le fond (%.1f px avant, %.1f px après)" % [
			position_sans_etat.y, image.position.y
		]
	)
	_verifier(
		image.scale.is_equal_approx(echelle_sans_etat),
		"⭐⭐ …et ne rétrécit pas non plus : la place de l'image n'a pas changé (%.3f avant, %.3f après)" % [
			echelle_sans_etat.x, image.scale.x
		]
	)
	# ⭐⭐⭐ ET LA RÈGLE DE L'AUTEUR RESTE VRAIE, pastille ou pas : « relever le sprite/cadre juste au-dessus des
	# barres ». C'est contre les BARRES que l'image se pose — une pastille est un CALQUE, elle se dessine par-dessus.
	var haut_des_barres := barre_pv.global_position.y - vignette.global_position.y
	var bas_de_l_image := image.position.y + 2.0 * image.scale.y
	_verifier(
		bas_de_l_image <= haut_des_barres + 1.0,
		"⭐⭐ L'image s'arrête toujours AU-DESSUS des barres, même avec un état (bas %.1f px, barres %.1f px)" % [
			bas_de_l_image, haut_des_barres
		]
	)

	carte.queue_free()
	await get_tree().process_frame
	_fin(nom)


## ==============================================================================
## ET LE SPRITE PEUT SE MONTRER SEUL (22 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ LA FENÊTRE D'UN DUEL NE MONTRE QUE LES SPRITES ; SES INFORMATIONS VIVENT DANS SA BANDE (22 déc. 2026, demande
## de l'auteur : « dans cette fenêtre ce serait bien d'avoir uniquement le sprite et d'afficher les infos ailleurs »).
##
## ⚠️⚠️ CE QUI COMPTE ICI, ET QUI EST LE PIÈGE DE CETTE FONCTION : cacher l'habillage NE DOIT PAS changer la taille ni la
## place de l'image — le ×2,5 du duel et le resserrement des corps à corps sont réglés dessus. Deux façons de rater, et
## l'essai les verrouille toutes les deux :
##   • retirer les barres de la mise en page fait GRANDIR l'image (elles bornaient sa place) ;
##   • un Control CACHÉ sort de la mise en page de son conteneur : sa position n'est plus calculée, la place de l'image
##     s'effondre, et le sprite DISPARAÎT de l'écran (mesuré, vu à l'écran). C'est pourquoi la vignette rend invisible
##     au lieu de cacher — et une opacité nulle posée sur le mauvais nœud (le parent `Portrait`) éteint le sprite avec
##     les informations.
func test_le_sprite_peut_se_montrer_seul() -> void:
	var nom := "La vignette sait ne montrer que son sprite, sans bouger d'un pixel"
	_debut(nom)

	var carte: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	var heros := _creature("Chaz")
	heros.icon = _image(Color.BLUE)
	heros.sprite = _image(Color.RED)
	heros.animations = _une_serie([&"idle", &"attack"])
	carte.actualiser(heros, 1, true)
	await get_tree().process_frame
	await get_tree().process_frame

	var image := carte.find_child("ImagePerso", true, false) as Node2D
	_verifier(image != null, "La vignette a son image")
	if image == null:
		carte.queue_free()
		_fin(nom)
		return

	var place_avec_infos: Rect2 = carte.call("_place_de_l_image")
	var position_avec_infos := image.position
	var echelle_avec_infos := image.scale

	carte.cacher_les_infos()
	await get_tree().process_frame
	await get_tree().process_frame

	_verifier(carte.a_les_infos_cachees(), "La vignette se souvient qu'elle ne montre plus que son image")
	_verifier(image.is_visible_in_tree(), "⭐⭐ LE SPRITE RESTE VISIBLE : c'est tout l'objet de la fonction")
	_verifier(
		(carte.call("_place_de_l_image") as Rect2).is_equal_approx(place_avec_infos),
		"⭐⭐ La place de l'image ne change pas (le ×2,5 du duel et le resserrement s'y règlent)"
	)
	_verifier(image.position.is_equal_approx(position_avec_infos), "…donc l'image ne bouge pas")
	_verifier(image.scale.is_equal_approx(echelle_avec_infos), "…et ne change pas de taille")
	# ⚠️ ET LES INFORMATIONS ONT BIEN DISPARU, chacune : le nom, la position, les deux barres et leurs deux valeurs.
	for chemin in ["LabelNom", "LabelPos", "BarPV", "BarMP", "ValeurPV", "ValeurMP"]:
		var controle := carte.find_child(chemin, true, false) as Control
		_verifier(controle != null, "La vignette a son nœud « %s »" % chemin)
		if controle != null:
			_verifier(
				is_zero_approx(controle.modulate.a),
				"⭐ « %s » ne se voit plus sur le sprite" % chemin
			)

	carte.queue_free()
	await get_tree().process_frame
	_fin(nom)


## ==============================================================================
## ET LE SPRITE PEUT DESCENDRE DANS SA VIGNETTE (23 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ LA VIGNETTE SAIT DESCENDRE SON SPRITE (23 déc. 2026, demande de l'auteur, mesurée sur une capture de la fenêtre
## d'un duel : « on peut baisser les herocard qui affichent l'animation du sprite de 24px »).
##
## ⚠️⚠️ CE QUI EST VERROUILLÉ ICI, C'EST LA NATURE DE LA VALEUR : elle se compte en PIXELS D'ÉCRAN et se pose APRÈS le
## grossissement — donc elle vaut exactement ce que l'auteur a mesuré sur sa capture. Une descente multipliée par
## l'échelle du duel (×2,5) vaudrait 60 px d'image pour 24 px demandés, et le réglage ne voudrait plus rien dire.
##
## ⚠️ L'ESSAI NE RECOPIE AUCUNE VALEUR DU JEU : il lit `GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL` là où elle vit
## et vérifie que c'est bien elle qui décide — la règle du projet pour tout ce qui est « amené à évoluer ».
func test_la_vignette_descend_son_image_sur_commande() -> void:
	var nom := "La vignette sait descendre son sprite, et zéro le remet exactement en place"
	_debut(nom)

	var carte: Variant = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	var heros := _creature("Chaz")
	heros.icon = _image(Color.BLUE)
	heros.sprite = _image(Color.RED)
	heros.animations = _une_serie([&"idle", &"attack"])
	carte.actualiser(heros, 1, true)
	# ⚠️ DANS L'ÉTAT OÙ LE DUEL LA MET : le grossissement d'abord, comme le fait `PopupDuCoup.ouvrir`. C'est là que la
	# descente doit se compter en pixels d'écran, et non en pixels d'image.
	carte.grossir_l_image(GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL)
	await get_tree().process_frame
	await get_tree().process_frame

	var image := carte.find_child("ImagePerso", true, false) as Node2D
	_verifier(image != null, "La vignette a son image")
	if image == null:
		carte.queue_free()
		_fin(nom)
		return
	var pose := image.position
	var echelle := image.scale

	var descente: float = GameConstants.DESCENTE_DES_SPRITES_DANS_LE_DUEL
	carte.descendre_l_image(descente)
	_verifier(
		is_equal_approx(image.position.y, pose.y + descente),
		"⭐⭐ La descente descend l'image d'exactement la valeur demandée (%.1f px d'écran)" % descente
	)
	_verifier(is_equal_approx(image.position.x, pose.x), "…sans la décaler d'un pixel sur le côté")
	_verifier(
		image.scale.is_equal_approx(echelle),
		"⭐⭐ …et sans toucher à sa taille : elle se pose après le grossissement, comme le décalage horizontal"
	)

	# ⭐⭐⭐ ET ELLE SURVIT À UNE RECRÉATION DE L'IMAGE — c'est le vrai piège d'un réglage posé sur le nœud au lieu d'être
	# RETENU par la vignette : `_accorder_l_image` remplace le nœud dès que la fiche change de nature (une série
	# disparaît, un portrait arrive), et une descente écrite à la main serait perdue sans rien dire.
	carte.actualiser(heros, 1, false)
	await get_tree().process_frame
	var image_reposee := carte.find_child("ImagePerso", true, false) as Node2D
	_verifier(image_reposee != null and image_reposee != image, "…et la vignette a bien recréé son image")
	if image_reposee == null:
		carte.queue_free()
		_fin(nom)
		return
	# ⚠️ MESURÉE CONTRE ZÉRO DANS LE MÊME ÉTAT DE MISE EN PAGE : c'est le seul moyen de l'isoler sans recopier la
	# formule de placement de la vignette.
	var pose_avec := image_reposee.position
	carte.descendre_l_image(0.0)
	var pose_sans := image_reposee.position
	_verifier(
		is_equal_approx(pose_avec.y - pose_sans.y, descente),
		"⭐⭐ …et la descente RETENUE se repose sur cette nouvelle image : elle survit à la recréation"
	)
	_verifier(is_equal_approx(pose_avec.x, pose_sans.x), "…sans la décaler d'un pixel sur le côté")
	# ⭐ ZÉRO REMET TOUT OÙ C'ÉTAIT, ET C'EST LA VALEUR DE TOUS LES AUTRES ÉCRANS : bandeau du donjon, taverne, combat.
	# La redemander la redescend donc EXACTEMENT au même endroit, sans dérive d'un essai à l'autre.
	carte.descendre_l_image(descente)
	_verifier(
		image_reposee.position.is_equal_approx(pose_avec),
		"⭐ …et zéro la remettait exactement où elle était"
	)

	carte.queue_free()
	await get_tree().process_frame
	_fin(nom)


## ==============================================================================
## OUTILS DE LA VIGNETTE
## ==============================================================================

## L'IMAGE QUE LA VIGNETTE MONTRE VRAIMENT : celle de son nœud posé (`ImagePerso`, voir
## `HeroBattleCard._accorder_l_image`) — et NON la texture de la vignette, qui est TOUJOURS vide depuis le
## 17 déc. 2026 : elle ne sert plus qu'à garder sa place dans le conteneur.
func _texture_montree(carte: Node) -> Texture2D:
	var image := carte.find_child("ImagePerso", true, false)
	if image == null:
		return null
	if image is AnimatedSprite2D:
		var anime := image as AnimatedSprite2D
		return anime.sprite_frames.get_frame_texture(anime.animation, 0)
	return (image as Sprite2D).texture
