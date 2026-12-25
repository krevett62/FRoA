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
	_debut("Les palettes et chaque menu déroulant disent la même chose, et tiennent dans le shader")
	var couleurs := GameConstants.PALETTES_DE_TISSU
	_verifier(couleurs.size() >= 8, "⭐ Au moins huit variantes (%d)" % couleurs.size())
	# ⚠️⚠️ LE NOMBRE DE NOMS DE CHAQUE MENU DÉROULANT DOIT ÊTRE CELUI DES COULEURS, ET DANS LE MÊME ORDRE : les noms
	# vivent dans `GameConstants.NOMS_DES_PALETTES`, juste à côté des couleurs, et les deux menus SE CALCULENT depuis eux
	# depuis le 25 déc. 2026 (voir la fiche de chaque porteur, et `MenusDeLInspecteur`). ⚠️ Ce qui peut encore se casser
	# est le MÉCANISME : un `_validate_property` retiré laisserait un porteur sans menu, et c'est ici que ça se verrait.
	# ⭐⭐⭐ ET IL Y A DEUX PORTEURS : la fiche d'une créature, et l'unité posée sur une carte stratégique (22 déc. 2026).
	for porteur in [
		{"objet": FicheEntite.new() as Object, "nom": "FicheEntite"},
		{"objet": UniteStrategique.new() as Object, "nom": "UniteStrategique"},
	]:
		var noms := _noms_proposes(porteur["objet"])
		var nom: String = porteur["nom"]
		_egal(
			noms.size(), couleurs.size(),
			"⭐⭐ %s propose autant de noms que la liste a de couleurs" % nom
		)
		# ⭐⭐⭐⭐⭐ ET DANS LE MÊME ORDRE, MOT POUR MOT : c'est ce qui empêche le menu de proposer « Violet » pour un rose.
		# Les noms vivent dans `GameConstants.NOMS_DES_PALETTES`, juste à côté des couleurs, et c'est CETTE liste que le
		# menu doit rendre — pas un texte voisin qui aurait dérivé.
		_egal(
			noms, GameConstants.NOMS_DES_PALETTES,
			"⭐⭐ %s propose exactement les noms de GameConstants.NOMS_DES_PALETTES, dans l'ordre" % nom
		)
		_egal(str(noms[0]), "Aucune", "⚠️ La première entrée de %s est « Aucune »" % nom)
		if porteur["objet"] is Node:
			(porteur["objet"] as Node).free()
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


## ⭐⭐⭐⭐⭐ UNE ENTRÉE EN SCÈNE COLORÉE (22 déc. 2026, demande de l'auteur : « les ennemis de certaines missions peuvent
## changer de couleur en partant du même "monstre" en tres, comme ça sinon il me faut un tres par variante »).
##
## ⚠️⚠️ CE QUI EST VERROUILLÉ ICI N'EST PAS LA COULEUR, C'EST LA SÉPARATION : la palette d'un placement s'écrit SUR LA
## COPIE, donc deux « Warrior » de couleurs différentes tiennent dans la même mission avec un seul `.tres`, et le modèle
## du disque ne bouge pas d'un pouce. Si un jour quelqu'un la pose sur le modèle, tous les placements de ce monstre
## changeraient de couleur d'un coup — et ce test le dira.
func test_la_palette_d_un_placement_ne_touche_pas_son_modele() -> void:
	_debut("Une entrée en scène colorée garde son modèle intact, et son pion prend la couleur")
	var modele := FicheEntite.new()
	var unite := UniteStrategique.new()
	unite.modele = modele
	unite.palette = 5
	# ⚠️⚠️ LE PION EST POSÉ AVANT L'ENTRÉE DANS L'ARBRE : c'est `_ready` qui parcourt les images de l'unité, donc un
	# sprite arrivé après ne serait pas peint. Le cas réel est exactement celui-ci : la scène d'unité porte son
	# `AnimatedSprite2D` (« Sprite »), et le nœud entre en scène avec lui.
	var pion := AnimatedSprite2D.new()
	pion.name = "Sprite"
	unite.add_child(pion)
	# ⭐ C'EST L'ENTRÉE DANS L'ARBRE QUI FAIT NAÎTRE L'UNITÉ ET PEINDRE SON PION (le `_ready` du nœud) : on passe donc
	# par le vrai chemin, pas par un appel de complaisance.
	add_child(unite)
	var batailleuse: FicheEntite = unite.unite()
	_verifier(batailleuse != null, "⭐⭐ L'unité se monte à l'entrée en scène")
	if batailleuse != null:
		_egal(batailleuse.palette, 5, "⭐⭐⭐ La couleur choisie est portée par l'unité qui entre en scène")
		_egal(
			modele.palette, 0,
			"⚠️⚠️⚠️ LE MODÈLE N'EST PAS TOUCHÉ : deux placements de couleurs différentes ne se volent pas leur couleur"
		)
		_verifier(batailleuse != modele, "…et l'unité est bien une COPIE du modèle, jamais lui")
	_verifier(pion.material is ShaderMaterial, "⭐⭐ Le pion de la carte prend le matériau du tissu")
	if pion.material is ShaderMaterial:
		_egal(
			(pion.material as ShaderMaterial).get_shader_parameter(&"teinte_voulue"),
			GameConstants.PALETTES_DE_TISSU[5],
			"…avec la couleur de la variante choisie"
		)
	# ⚠️ ON REND LE NŒUD (et son pion avec lui : ils sont dans l'arbre, donc c'est le test qui les libère).
	unite.free()
	_fin("Une entrée en scène colorée")


## ⭐⭐⭐⭐⭐ LA PALETTE S'ÉTALE SUR TOUT LE CERCLE DES TEINTES (24 déc. 2026, en ajoutant sept teintes à la demande de
## l'auteur : « tu pourrais m'introduire de nouvelles nuances pour la palette de couleur des unités ? »).
##
## ⚠️⚠️ CE QUI COMPTE N'EST PAS LE NOMBRE DE VARIANTES, C'EST OÙ ELLES SE TROUVENT : le shader ne retient que la TEINTE de
## la couleur voulue, donc dix variantes serrées dans le bleu n'offrent pas dix choix — elles en offrent deux ou trois, et
## les autres sont des doublons. L'essai regarde donc la RÉPARTITION, pas la liste.
##
## ⭐⭐⭐ ET LA BORNE N'EST PAS INVENTÉE ICI : chaque QUART du cercle doit porter au moins une variante. C'est la règle qui
## tient pour n'importe quelle palette que l'auteur voudra : elle peut ajouter, retirer, renommer ce qu'elle veut, tant
## qu'un quart entier ne reste pas sans couleur. ⚠️ Avant l'ajout du 24 déc. 2026, le désert entre l'olive (0,17) et le
## vert (0,36) faisait 0,19 de large — plus large que la famille de tissu que le shader sait reconnaître (0,12).
##
## ⚠️⚠️ ET DEUX VARIANTES DE MÊME TEINTE SONT UN DOUBLON, PAS UNE VARIANTE (le shader leur donne le même tissu). L'essai
## le DIT sans échouer : la palette est une donnée que l'auteur règle, et retirer son brun n'est pas à l'essai d'en
## décider. Mesuré le 24 déc. 2026 : l'orange et le brun sont tous deux à 0,075.
func test_la_palette_s_etale_sur_le_cercle_des_teintes() -> void:
	_debut("Chaque quart du cercle des teintes porte au moins une variante")
	var couleurs := GameConstants.PALETTES_DE_TISSU
	var quarts: Array[int] = [0, 0, 0, 0]
	for i in range(1, couleurs.size()):
		var teinte: float = (couleurs[i] as Color).h
		quarts[mini(int(teinte * 4.0), 3)] += 1
	for q in range(quarts.size()):
		_verifier(
			quarts[q] > 0,
			"⚠️⚠️ Aucune variante dans le quart %.2f → %.2f du cercle : une couleur y serait introuvable" % [
				q * 0.25, (q + 1) * 0.25
			]
		)
	for i in range(1, couleurs.size()):
		for j in range(i + 1, couleurs.size()):
			var ecart: float = abs((couleurs[i] as Color).h - (couleurs[j] as Color).h)
			ecart = min(ecart, 1.0 - ecart)
			if ecart < 0.02:
				print(
					"  ⚠️ Les variantes %d et %d ont la même teinte (écart %.3f) : le shader leur donnera le même tissu"
					% [i, j, ecart]
				)
	_fin("Chaque quart du cercle des teintes porte au moins une variante")


## LES NOMS DU MENU DÉROULANT D'UN PORTEUR, lus sur lui-même — c'est-à-dire ce que l'auteur voit vraiment dans son
## inspecteur (voir la même lecture dans `Tests/test_triangle_des_armes.gd`).
func _noms_proposes(objet: Object) -> Array[String]:
	var liste: Array[String] = []
	if objet == null:
		return liste
	for propriete in objet.get_property_list():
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
