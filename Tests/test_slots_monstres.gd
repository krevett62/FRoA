extends Node

## LES CINQ EMPLACEMENTS DE MONSTRES SONT INTERCHANGEABLES (voir Scenes/Battle/combat.tscn).
##
## Le moteur les pose tous de la même façon — position, taille, ancres, taille du sprite (voir
## Combat._poser_le_slot). Mais il ne peut rien contre ce que la SCÈNE garde en propre :
##   • un ordre d'enfants différent met l'étiquette SOUS les sabots au lieu d'au-dessus ;
##   • un custom_maximum_size rogne la créature qui tombe dans CET emplacement — une seule sur cinq,
##     donc un monstre plus petit que ses voisins sans qu'aucune règle ne l'explique.
##
## Les deux sont arrivés : SlotMonstre2 plafonnait son sprite à 200×200, et SlotMonstre0 et 1
## avaient le sprite avant l'étiquette. L'auteur l'a vu tout de suite : « le centaure de droite se
## trouve loin derrière », alors qu'il était au contact comme les deux autres.
##
## ⚠️ On instancie la scène SANS l'ajouter à l'arbre : un combat monté dans un arbre d'essai bloque
## (le combat attend des clics). Ici on ne lit que la structure des emplacements.

## Les emplacements, dans l'ordre de la scène.
const SLOTS := ["SlotMonstre0", "SlotMonstre1", "SlotMonstre2", "SlotMonstre3", "SlotMonstre4"]

var echecs: Array[String] = []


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


func test_les_cinq_emplacements_sont_identiques() -> void:
	var nom := "Les cinq emplacements de monstres sont interchangeables"
	_debut(nom)
	var scene: PackedScene = load("res://Scenes/Battle/combat.tscn")
	_verifier(scene != null, "La scène de combat se charge")
	if scene == null:
		_fin(nom)
		return

	var racine := scene.instantiate()
	var zone := racine.get_node_or_null("ZoneMonstres")
	_verifier(zone != null, "La zone des monstres existe")
	if zone == null:
		racine.free()
		_fin(nom)
		return

	var formes := {}
	for nom_slot in SLOTS:
		var slot := zone.get_node_or_null(nom_slot)
		_verifier(slot != null, "%s existe" % nom_slot)
		if slot == null:
			continue
		# 1. L'étiquette d'abord, le sprite ensuite : elle se tient AU-DESSUS de la créature, jamais
		#    sous ses pieds (un VBoxContainer range ses enfants dans leur ordre d'ajout).
		_egal(slot.get_child_count(), 2, "%s a exactement deux enfants" % nom_slot)
		if slot.get_child_count() < 2:
			continue
		var etiquette := slot.get_child(0)
		var sprite := slot.get_child(1)
		_egal(String(etiquette.name), "LabelInfo", "%s : l'étiquette vient en premier" % nom_slot)
		_egal(String(sprite.name), "SpriteMonstre", "%s : le sprite vient en second" % nom_slot)
		_verifier(etiquette is Label, "%s : le premier enfant est bien une étiquette" % nom_slot)
		_verifier(sprite is TextureRect, "%s : le second enfant est bien un sprite" % nom_slot)
		if not (sprite is TextureRect):
			continue
		# 2. Aucun plafond : le sprite prend la taille que le moteur lui donne.
		var texture_rect := sprite as TextureRect
		_verifier(texture_rect.custom_maximum_size.x <= 0.0 and texture_rect.custom_maximum_size.y <= 0.0,
			"%s : le sprite ne porte pas de plafond (%s)" % [nom_slot, texture_rect.custom_maximum_size])
		# 3. Et les cinq se ressemblent : mêmes classes, mêmes modes d'affichage.
		var forme := "%s/%s/%d/%d" % [etiquette.get_class(), texture_rect.get_class(),
			texture_rect.expand_mode, texture_rect.stretch_mode]
		formes[forme] = int(formes.get(forme, 0)) + 1
	_egal(formes.size(), 1, "Les cinq emplacements ont une seule et même structure : %s" % [formes])
	racine.free()
	_fin(nom)


## ==============================================================================
## 3. UN GLISSEMENT VIDE N'EST PAS UN GLISSEMENT
## ==============================================================================

## ⭐⭐ Un Tween SANS RIEN DEDANS est une ERREUR du moteur (« started with no Tweeners »), écrite en ROUGE
## dans le journal : elle revenait à CHAQUE fin de combat — le dernier monstre tombe, `places` se vide, plus
## aucun emplacement n'est posé, et le Tween créé juste avant démarrait à vide (signalé par l'auteur le
## 12 déc. 2026).
##
## La règle vit dans `Combat.a_quelque_chose_a_glisser`, et c'est ELLE qu'on éprouve ici : l'éprouver en jeu
## demanderait de monter un combat entier et de le laisser se dérouler jusqu'à la mort du dernier ennemi.
func test_on_ne_cree_pas_de_glissement_vide() -> void:
	var nom := "On ne crée pas de glissement quand il n'y a rien à glisser"
	_debut(nom)
	var combat: GDScript = preload("res://Scenes/Battle/combat.gd")

	# ⚠️ LE CAS DU DÉFAUT, exactement : la disposition est posée et la scène est dans l'arbre, mais `places`
	# est VIDE — ce que voit la mise à jour quand tous les ennemis ont été vaincus.
	_verifier(
		not combat.a_quelque_chose_a_glisser(true, true, [] as Array[Dictionary]),
		"Plus rien à poser : aucun glissement (c'est le cas du dernier monstre tombé)"
	)

	# Les deux autres conditions, chacune suffisant à elle seule à ne rien créer.
	_verifier(
		not combat.a_quelque_chose_a_glisser(false, true, [{}] as Array[Dictionary]),
		"La toute première disposition se pose d'un coup, sans glisser"
	)
	_verifier(
		not combat.a_quelque_chose_a_glisser(true, false, [{}] as Array[Dictionary]),
		"…et un Tween ne se crée pas hors de l'arbre"
	)

	# ⭐ LE CAS NORMAL : les trois conditions réunies, on glisse.
	_verifier(
		combat.a_quelque_chose_a_glisser(true, true, [{}] as Array[Dictionary]),
		"Quelque chose à poser, la disposition faite et la scène dans l'arbre : on glisse"
	)

	_fin(nom)


func test_le_sprite_compte_dans_sa_boite() -> void:
	var nom := "Le sprite d'un monstre compte bien dans sa boîte"
	_debut(nom)
	# ⚠️ On passe par la VRAIE fonction du combat : c'est elle qui fixe la taille et les modes, et
	# c'est là que le défaut s'était glissé. Un plafond NUL ne borne pas le sprite — il le fait
	# disparaître : la VBox cesse de lui réserver sa place, et les monstres s'affichent sans images.
	var combat: GDScript = preload("res://Scenes/Battle/combat.gd")
	var boite := VBoxContainer.new()
	var etiquette := Label.new()
	etiquette.text = "Centaur (1)"
	boite.add_child(etiquette)
	var sprite := TextureRect.new()
	boite.add_child(sprite)
	combat.configurer_le_sprite(sprite, Vector2(150, 240))
	var mini := boite.get_combined_minimum_size()
	_verifier(mini.y >= 240.0,
		"La boîte réserve la hauteur du sprite (%.0f px pour un sprite de 240)" % mini.y)
	_verifier(mini.x >= 150.0, "…et sa largeur (%.0f px pour 150)" % mini.x)
	_egal(sprite.custom_maximum_size, Vector2(150, 240),
		"Le plafond vaut la taille voulue, jamais zéro (%s)" % sprite.custom_maximum_size)
	boite.free()
	_fin(nom)
