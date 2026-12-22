extends Node
## ⭐⭐⭐⭐⭐ LA COULEUR DE TISSU D'UNE UNITÉ (22 déc. 2026, question de l'auteur : « godot est-il capable de changer les
## colorations d'un sprite si on lui donne je ne sais pas un paramètre sur l'unité/personnage afin d'avoir de la variété
## dans les couleurs (un peu comme le réglage "hue" dans photoshop) ? »).
##
## ⚠️⚠️ CE QUE CE TEST VERROUILLE N'EST PAS UN JOLI RENDU — le rendu se REGARDE (`Tests/vue_palettes.tscn`) —, c'est la
## MÉCANIQUE : qu'une unité sans palette ne change pas d'un pixel, que l'indice choisi arrive bien dans le matériau, et
## que la liste des couleurs reste utilisable par le shader. Le jour où l'auteur ajoute une variante, c'est ici que ça
## se dit.
##
## ⚠️ ET IL NE RECOPIE AUCUNE COULEUR : il lit `GameConstants.PALETTES_DE_TISSU` (le catalogue du CODE, qu'il a le droit
## de lire) et il fabrique lui-même les fiches dont il a besoin.

var echecs: Array[String] = []

const SHADER_ATTENDU: String = "res://Assets/Shaders/teinte_du_tissu.gdshader"


func test_le_vocabulaire_des_palettes_tient_ensemble() -> void:
	_debut("Les palettes et le menu déroulant disent la même chose, et tiennent dans le shader")
	var couleurs := GameConstants.PALETTES_DE_TISSU
	_verifier(couleurs.size() >= 8, "⭐ Au moins huit variantes (%d)" % couleurs.size())
	# ⚠️⚠️ LE NOMBRE DE NOMS DU MENU DÉROULANT DOIT ÊTRE CELUI DES COULEURS : l'annotation ne sait pas lire une constante,
	# les deux listes sont donc écrites séparément, et rien d'autre ne dirait qu'elles ont divergé.
	_egal(
		_noms_proposes().size(), couleurs.size(),
		"⭐⭐ Le menu déroulant propose autant de noms que la liste a de couleurs"
	)
	_egal(
		str(_noms_proposes()[0]), "Aucune",
		"⚠️ La première entrée est « Aucune », celle qui laisse le sprite tel quel"
	)
	# ⚠️⚠️ ET LE SHADER NE SAIT PAS TEINTER UN GRIS : il garde la saturation du pixel, donc une variante sans teinte ne
	# ferait RIEN du tout (le tissu resterait bleu). Une couleur de palette doit donc être SATURÉE — et la première,
	# « Aucune », est justement celle qui ne sert pas.
	for i in range(1, couleurs.size()):
		var couleur: Color = couleurs[i]
		_verifier(
			couleur.s > 0.0 and couleur.v > 0.0,
			"⭐⭐ La variante %d a une teinte exploitable" % i
		)


func test_une_unite_sans_palette_ne_change_rien() -> void:
	_debut("Sans palette choisie, l'image reste exactement celle du dépôt")
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))
	# 1. Une fiche neuve : `palette` vaut 0, donc AUCUN matériau — le cas de tout le catalogue d'aujourd'hui.
	AnimationsDeCreature.appliquer_la_palette(sprite, FicheEntite.new())
	_egal(sprite.material, null, "⭐ Une fiche neuve ne pose aucun matériau (le catalogue ne change pas)")
	# 2. Une fiche nulle (aucune fiche) : rien non plus, et surtout pas une erreur.
	AnimationsDeCreature.appliquer_la_palette(sprite, null)
	_egal(sprite.material, null, "…et une fiche absente non plus")
	# 3. Un sprite nul : l'appel ne doit pas planter (une vignette sans image, par exemple).
	AnimationsDeCreature.appliquer_la_palette(null, FicheEntite.new())
	# 4. ⚠️ ET UN INDICE HORS LISTE RETIRE LE MATÉRIAU au lieu d'écrire n'importe quoi : une fiche réglée sur une variante
	# qui n'existe plus (l'auteur en supprime une) ne doit pas faire tomber le jeu.
	var hors_liste := FicheEntite.new()
	hors_liste.palette = GameConstants.PALETTES_DE_TISSU.size() + 3
	AnimationsDeCreature.appliquer_la_palette(sprite, hors_liste)
	_egal(sprite.material, null, "⚠️ Un indice hors liste rend l'image d'origine, sans erreur")
	_fin("Sans palette choisie")


func test_la_palette_choisie_arrive_dans_le_materiau() -> void:
	_debut("La variante choisie sur la fiche arrive bien dans le matériau du sprite")
	var sprite := Sprite2D.new()
	var fiche := FicheEntite.new()
	fiche.palette = 3
	AnimationsDeCreature.appliquer_la_palette(sprite, fiche)
	_verifier(sprite.material is ShaderMaterial, "⭐⭐ La variante choisie pose un matériau de shader")
	if not (sprite.material is ShaderMaterial):
		return
	var materiau := sprite.material as ShaderMaterial
	_egal(
		str((materiau.shader.resource_path)), SHADER_ATTENDU,
		"…et c'est bien le shader de la teinte du tissu"
	)
	_egal(
		materiau.get_shader_parameter(&"teinte_voulue"), GameConstants.PALETTES_DE_TISSU[3],
		"⭐⭐ La couleur posée est celle de la variante %d" % fiche.palette
	)
	_egal(
		materiau.get_shader_parameter(&"teinte_du_tissu"), GameConstants.TEINTE_DU_TISSU_D_ORIGINE,
		"⚠️ La teinte cherchée dans l'image est celle du bleu d'origine (la même pour toutes les classes)"
	)
	# ⚠️⚠️ UN SPRITE PAR MATÉRIAU : deux unités de couleurs différentes ne doivent pas se voler leur couleur. Un
	# matériau partagé serait une ressource unique, donc écrite par la dernière unité montée.
	var autre := Sprite2D.new()
	var autre_fiche := FicheEntite.new()
	autre_fiche.palette = 6
	AnimationsDeCreature.appliquer_la_palette(autre, autre_fiche)
	_verifier(
		(sprite.material as ShaderMaterial).get_shader_parameter(&"teinte_voulue") !=
			(autre.material as ShaderMaterial).get_shader_parameter(&"teinte_voulue"),
		"⭐⭐⭐ Deux unités de variantes différentes gardent chacune la sienne"
	)
	# ⚠️ ON REND SES NŒUDS À LA FIN : laissés vivants, ils tiennent une texture et le moteur le dit au moment de
	# quitter (« 1 resources still in use at exit »), ce qui fait passer la suite pour rouge alors qu'elle est verte.
	sprite.free()
	autre.free()
	_fin("La variante choisie")


## LES NOMS DU MENU DÉROULANT DE `FicheEntite.palette`, lus sur la fiche elle-même — c'est-à-dire ce que l'auteur voit
## vraiment dans son inspecteur (voir la même lecture dans `Tests/test_triangle_des_armes.gd`).
func _noms_proposes() -> Array[String]:
	var liste: Array[String] = []
	for propriete in FicheEntite.new().get_property_list():
		if str(propriete["name"]) != "palette":
			continue
		for nom in str(propriete["hint_string"]).split(",", false):
			liste.append(nom)
		return liste
	return liste


func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])
